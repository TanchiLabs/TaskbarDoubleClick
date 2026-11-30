@echo off
setlocal
cd /d "%~dp0"
for /f "usebackq tokens=*" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%i"
call "%VSROOT%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
if not exist build mkdir build
rc /nologo /fo build\app.res src\app.rc || exit /b 1
cl /nologo /O1 /GL /MT /W4 /guard:cf /DUNICODE /D_UNICODE src\TaskbarDoubleClick.cpp /Fobuild\app.obj /Febuild\TaskbarDoubleClick.exe build\app.res user32.lib ole32.lib oleaut32.lib uuid.lib delayimp.lib /link /DEPENDENTLOADFLAG:0x800 /DELAYLOAD:ole32.dll /DELAYLOAD:oleaut32.dll /LTCG /OPT:REF /OPT:ICF /DYNAMICBASE /NXCOMPAT /GUARD:CF /SUBSYSTEM:WINDOWS
