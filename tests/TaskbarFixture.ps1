$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class InputTest {
public delegate bool EnumProc(IntPtr w,IntPtr x);
[DllImport("user32")] public static extern bool EnumChildWindows(IntPtr w,EnumProc p,IntPtr x);
[DllImport("user32",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr w,System.Text.StringBuilder b,int n);
public static IntPtr Site(){IntPtr found=IntPtr.Zero;EnumChildWindows(FindWindow("Shell_TrayWnd",null),(w,x)=>{var b=new System.Text.StringBuilder(100);GetClassName(w,b,100);if(b.ToString()=="Windows.UI.Input.InputSite.WindowClass"){found=w;return false;}return true;},IntPtr.Zero);return found;}
[DllImport("user32",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr h, IntPtr after,string cls,string name);
[DllImport("user32",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls,string name);
[DllImport("user32")] public static extern bool PostMessage(IntPtr h,uint msg,IntPtr w,IntPtr l);
[DllImport("user32")] public static extern bool SetProcessDpiAwarenessContext(IntPtr c);
[DllImport("user32")] public static extern bool SetCursorPos(int x,int y);
[DllImport("user32")] public static extern void mouse_event(uint f,int x,int y,uint d,IntPtr tag);
[DllImport("user32")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32")] public static extern bool IsIconic(IntPtr h);
}
"@
[void][InputTest]::SetProcessDpiAwarenessContext([intptr](-4))
$r=[Windows.Automation.AutomationElement]::RootElement
function Find($root,$prop,$value,$scope){$root.FindFirst($scope,[Windows.Automation.PropertyCondition]::new($prop,$value))}
$t=[Windows.Automation.AutomationElement]::FromHandle([InputTest]::Site())
function Button {Find $t ([Windows.Automation.AutomationElement]::AutomationIdProperty) 'Appid: windows.immersivecontrolpanel_cw5n1h2txyewy!microsoft.windows.immersivecontrolpanel' 4}
function Click {[InputTest]::mouse_event(2,0,0,0,0); Start-Sleep -Milliseconds 45; [InputTest]::mouse_event(4,0,0,0,0)}
