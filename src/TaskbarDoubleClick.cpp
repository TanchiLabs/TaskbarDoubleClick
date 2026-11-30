#define NOMINMAX
#include <windows.h>
#include <UIAutomation.h>
#include <wchar.h>
#include <stdlib.h>

// A short-lived child hosts UI Automation so its DLLs leave memory after use.
// Shared results are consumed only for the exact request that produced them.
struct Target { WCHAR id[512]; DWORD pid; };
struct Exchange { volatile LONG request, completed; POINT point; DWORD pid; Target result; };
static HANDLE requestEvent, readyEvent, mapping, child;
static Exchange* shared;
static POINT origin, previous;
static Target pending, last;
static DWORD pressTime, lastPress;
static bool holding;
static const ULONG_PTR replayTag = 0x54444331;
static DWORD taskbarAt(POINT p) {
    HWND root = GetAncestor(WindowFromPoint(p), GA_ROOT);
    WCHAR cls[64]{};
    GetClassNameW(root, cls, 64);
    if (wcscmp(cls,L"Shell_TrayWnd") && wcscmp(cls,L"Shell_SecondaryTrayWnd")) return 0;
    DWORD pid=0, shell=0;
    GetWindowThreadProcessId(root,&pid);
    GetWindowThreadProcessId(GetShellWindow(),&shell);
    return pid==shell ? pid : 0;
}

static Target classify(IUIAutomationElement* e,POINT p,DWORD pid) {
    Target out{};
    BSTR cls=nullptr,id=nullptr,name=nullptr;
    int owner=0; CONTROLTYPEID type=0; BOOL enabled=FALSE,offscreen=TRUE;
    RECT rect{};
    if (SUCCEEDED(e->get_CachedProcessId(&owner)) && DWORD(owner)==pid &&
        SUCCEEDED(e->get_CachedControlType(&type)) && type==UIA_ButtonControlTypeId &&
        SUCCEEDED(e->get_CachedIsEnabled(&enabled)) && enabled &&
        SUCCEEDED(e->get_CachedIsOffscreen(&offscreen)) && !offscreen &&
        SUCCEEDED(e->get_CachedBoundingRectangle(&rect)) && PtInRect(&rect,p) &&
        SUCCEEDED(e->get_CachedClassName(&cls)) && cls && !wcscmp(cls,L"Taskbar.TaskListButtonAutomationPeer") &&
        SUCCEEDED(e->get_CachedAutomationId(&id)) && id && !wcsncmp(id,L"Appid: ",7) && id[7] && wcslen(id)<512 &&
        SUCCEEDED(e->get_CachedName(&name)) && name) {
        size_t n=wcslen(name);
        if (n>7 && !wcscmp(name+n-7,L" pinned") && !wcsstr(name,L" - ") && !wcsstr(name,L"running window")) {
            wcscpy_s(out.id,id); out.pid=pid;
        }
    }
    SysFreeString(cls); SysFreeString(id); SysFreeString(name);
    return out;
}

static Target identify(IUIAutomation* ui,IUIAutomationCacheRequest* cache,POINT p,DWORD pid) {
    Target result{};
    if(taskbarAt(p)!=pid) return result;
    HWND root=GetAncestor(WindowFromPoint(p),GA_ROOT);
    HWND site=nullptr;
    EnumChildWindows(root,[](HWND h,LPARAM arg)->BOOL {
        WCHAR cls[80]{};
        GetClassNameW(h,cls,80);
        if(wcscmp(cls,L"Windows.UI.Input.InputSite.WindowClass")) return TRUE;
        *reinterpret_cast<HWND*>(arg)=h; return FALSE;
    },reinterpret_cast<LPARAM>(&site));
    IUIAutomationElement* frame=nullptr;
    if(!site || FAILED(ui->ElementFromHandle(site,&frame)) || !frame) return result;
    VARIANT role{}; role.vt=VT_I4; role.lVal=UIA_ButtonControlTypeId;
    IUIAutomationCondition* button=nullptr;
    IUIAutomationElementArray* buttons=nullptr;
    if(SUCCEEDED(ui->CreatePropertyCondition(UIA_ControlTypePropertyId,role,&button)) &&
       SUCCEEDED(frame->FindAllBuildCache(TreeScope_Descendants,button,cache,&buttons)) && buttons) {
        int count=0; buttons->get_Length(&count);
        for(int i=0;i<count;++i) {
            IUIAutomationElement* e=nullptr;
            if(FAILED(buttons->GetElement(i,&e)) || !e) continue;
            result=classify(e,p,pid); e->Release();
            if(result.pid) break;
        }
        buttons->Release();
    }
    if(button) button->Release();
    frame->Release();
    return result;
}
static int worker(PWSTR args) {
    unsigned long long mapValue=0, requestValue=0, readyValue=0;
    if(swscanf_s(args,L"/lookup %llu %llu %llu",&mapValue,&requestValue,&readyValue)!=3) return 1;
    auto* data=static_cast<Exchange*>(MapViewOfFile(reinterpret_cast<HANDLE>(mapValue),FILE_MAP_WRITE,0,0,sizeof(Exchange)));
    if(!data || FAILED(CoInitializeEx(nullptr,COINIT_MULTITHREADED))) return 1;
    IUIAutomation* ui=nullptr; IUIAutomationCacheRequest* cache=nullptr;
    if (FAILED(CoCreateInstance(CLSID_CUIAutomation,nullptr,CLSCTX_INPROC_SERVER,IID_PPV_ARGS(&ui))) ||
        FAILED(ui->CreateCacheRequest(&cache))) return 1;
    PROPERTYID props[]={UIA_ProcessIdPropertyId,UIA_ControlTypePropertyId,UIA_IsEnabledPropertyId,
        UIA_IsOffscreenPropertyId,UIA_BoundingRectanglePropertyId,UIA_ClassNamePropertyId,
        UIA_AutomationIdPropertyId,UIA_NamePropertyId};
    for(auto prop:props) if(FAILED(cache->AddProperty(prop))) return 1;
    while(WaitForSingleObject(reinterpret_cast<HANDLE>(requestValue),3000)==WAIT_OBJECT_0) {
        LONG ticket=InterlockedCompareExchange(&data->request,0,0);
        POINT p=data->point; DWORD pid=data->pid;
        Target t=identify(ui,cache,p,pid);
        data->result=t;
        InterlockedExchange(&data->completed,ticket);
        SetEvent(reinterpret_cast<HANDLE>(readyValue));
    }
    cache->Release(); ui->Release(); CoUninitialize();
    return 0;
}

static bool ensureChild() {
    if(child && WaitForSingleObject(child,0)==WAIT_TIMEOUT) return true;
    if(child){CloseHandle(child);child=nullptr;}
    WCHAR path[MAX_PATH], args[MAX_PATH+100];
    DWORD len=GetModuleFileNameW(nullptr,path,MAX_PATH);
    if(!len || len>=MAX_PATH) return false;
    swprintf_s(args,L"\"%s\" /lookup %llu %llu %llu",path,
        (unsigned long long)mapping,(unsigned long long)requestEvent,(unsigned long long)readyEvent);
    STARTUPINFOW startup{sizeof(startup)};
    PROCESS_INFORMATION process{};
    if(!CreateProcessW(path,args,nullptr,nullptr,TRUE,CREATE_NO_WINDOW,nullptr,nullptr,&startup,&process)) return false;
    CloseHandle(process.hThread); child=process.hProcess;
    return true;
}

static Target lookup(POINT p,DWORD pid) {
    Target result{};
    if(!ensureChild()) return result;
    ResetEvent(readyEvent);
    shared->point=p; shared->pid=pid;
    LONG ticket=InterlockedIncrement(&shared->request);
    SetEvent(requestEvent);
    HANDLE waits[]={readyEvent,child};
    ULONGLONG deadline=GetTickCount64()+100;
    for(;;) {
        ULONGLONG now=GetTickCount64();
        if(now>=deadline || WaitForMultipleObjects(2,waits,FALSE,DWORD(deadline-now))!=WAIT_OBJECT_0) break;
        if(InterlockedCompareExchange(&shared->completed,0,0)==ticket){result=shared->result;break;}
    }
    return result;
}static void replayDown(POINT now) {
    holding=false; last={};

    INPUT input[3]{};
    for(auto& i:input){i.type=INPUT_MOUSE;i.mi.dwExtraInfo=replayTag;}
    int index=0;
    auto move=[&](POINT p){
        MOUSEINPUT& m=input[index++].mi;
        m.dx=LONG(((p.x-GetSystemMetrics(SM_XVIRTUALSCREEN))*65536LL+32768)/GetSystemMetrics(SM_CXVIRTUALSCREEN));
        m.dy=LONG(((p.y-GetSystemMetrics(SM_YVIRTUALSCREEN))*65536LL+32768)/GetSystemMetrics(SM_CYVIRTUALSCREEN));
        m.dwFlags=MOUSEEVENTF_MOVE|MOUSEEVENTF_ABSOLUTE|MOUSEEVENTF_VIRTUALDESK;
    };
    bool moved=now.x!=origin.x || now.y!=origin.y;
    if(moved) move(origin);
    input[index++].mi.dwFlags=MOUSEEVENTF_LEFTDOWN;
    if(moved) move(now);
    SendInput(index,input,sizeof(INPUT));
}
static LRESULT CALLBACK mouse(int code,WPARAM msg,LPARAM data) {
    if(code!=HC_ACTION) return CallNextHookEx(nullptr,code,msg,data);
    const auto& m=*reinterpret_cast<MSLLHOOKSTRUCT*>(data);
    if(m.dwExtraInfo!=replayTag) {
        if(holding && msg==WM_LBUTTONUP) {
            holding=false; last=pending; lastPress=pressTime; previous=origin; return 1;
        }
        if(holding && (msg!=WM_MOUSEMOVE || abs(m.pt.x-origin.x)>=GetSystemMetrics(SM_CXDRAG) ||
                       abs(m.pt.y-origin.y)>=GetSystemMetrics(SM_CYDRAG))) replayDown(m.pt);
        if(msg==WM_LBUTTONDOWN) {
            Target prior=last; last={};
            DWORD pid=taskbarAt(m.pt);
            if(pid && !GetSystemMetrics(SM_SWAPBUTTON) &&
                !(GetAsyncKeyState(VK_SHIFT)&0x8000) && !(GetAsyncKeyState(VK_CONTROL)&0x8000) &&
                !(GetAsyncKeyState(VK_MENU)&0x8000) && !(GetAsyncKeyState(VK_LWIN)&0x8000) &&
                !(GetAsyncKeyState(VK_RWIN)&0x8000) && !(GetAsyncKeyState(VK_RBUTTON)&0x8000) &&
                !(GetAsyncKeyState(VK_MBUTTON)&0x8000)) {
                Target t=lookup(m.pt,pid);
                bool second=t.pid && prior.pid==t.pid && !wcscmp(prior.id,t.id) &&
                    m.time-lastPress<=GetDoubleClickTime() &&
                    abs(m.pt.x-previous.x)<=GetSystemMetrics(SM_CXDOUBLECLK)/2 &&
                    abs(m.pt.y-previous.y)<=GetSystemMetrics(SM_CYDOUBLECLK)/2;
                if(t.pid && !second && taskbarAt(m.pt)==pid) {
                    origin=m.pt; pending=t;
                    pressTime=m.time; holding=true; return 1;
                }
            }
        } else if(msg!=WM_MOUSEMOVE && msg!=WM_LBUTTONUP) last={};
    }
    return CallNextHookEx(nullptr,code,msg,data);
}
int WINAPI wWinMain(HINSTANCE module,HINSTANCE,PWSTR args,int) {
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    if(!wcsncmp(args,L"/lookup ",8)) return worker(args);
    HANDLE singleton=CreateMutexW(nullptr,FALSE,L"Local\\TaskbarDoubleClick-58BDCE30");
    if(!singleton || GetLastError()==ERROR_ALREADY_EXISTS) return 0;
    SECURITY_ATTRIBUTES inherit{sizeof(inherit),nullptr,TRUE};
    requestEvent=CreateEventW(&inherit,FALSE,FALSE,nullptr);
    readyEvent=CreateEventW(&inherit,FALSE,FALSE,nullptr);
    mapping=CreateFileMappingW(INVALID_HANDLE_VALUE,&inherit,PAGE_READWRITE,0,sizeof(Exchange),nullptr);
    shared=static_cast<Exchange*>(MapViewOfFile(mapping,FILE_MAP_WRITE,0,0,sizeof(Exchange)));
    if(!shared || !requestEvent || !readyEvent) return 1;
    HHOOK hook=SetWindowsHookExW(WH_MOUSE_LL,mouse,module,0);
    if(!hook) return 2;
    MSG msg{};
    while(GetMessageW(&msg,nullptr,0,0)>0) DispatchMessageW(&msg);
    UnhookWindowsHookEx(hook);
    return 0;
}
