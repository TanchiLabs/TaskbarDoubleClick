. "$PSScriptRoot\TaskbarFixture.ps1"
$b=Button
if ($b.Current.Name -ne 'Settings pinned'){throw $b.Current.Name}
$p=$b.Current.BoundingRectangle
$old=[Windows.Forms.Cursor]::Position
try {
[void][InputTest]::SetCursorPos([int]($p.X+$p.Width/2),[int]($p.Y+$p.Height/2))
Start-Sleep -Milliseconds 250
Click
Start-Sleep -Seconds 2
"Single: $((Button).Current.Name)"
if((Button).Current.Name -ne 'Settings pinned'){throw 'Single launched Settings'}
Click
Start-Sleep -Milliseconds 100
Click
Start-Sleep -Seconds 3
"Double: $((Button).Current.Name)"
$settings=Find $r ([Windows.Automation.AutomationElement]::NameProperty) Settings 2
if(!$settings -or $settings.Current.ClassName -ne 'ApplicationFrameWindow'){throw 'No Settings window'}
$hwnd=[intptr]$settings.Current.NativeWindowHandle
if((Button).Current.Name -notlike "*running window*"){throw "Running label missing"}
$beforeIconic=[InputTest]::IsIconic($hwnd)
$beforeForeground=[InputTest]::GetForegroundWindow()
"Before foreground=$beforeForeground Settings=$hwnd"
Start-Sleep -Milliseconds 600
"Before running click iconic: $([InputTest]::IsIconic($hwnd))"
Click
Start-Sleep -Milliseconds 500
"After running click iconic: $([InputTest]::IsIconic($hwnd))"
"After foreground=$([InputTest]::GetForegroundWindow())"
$changed=($beforeIconic -ne [InputTest]::IsIconic($hwnd)) -or ($beforeForeground -ne $hwnd -and [InputTest]::GetForegroundWindow() -eq $hwnd)
if([InputTest]::IsIconic($hwnd)){
    Click
    Start-Sleep -Milliseconds 500
    if([InputTest]::IsIconic($hwnd)){throw 'Running click did not restore Settings'}
    'Restored Settings'
}
[void][InputTest]::PostMessage($hwnd,16,0,0)
if(!$changed){throw "No foreground or minimized transition"}
} finally {[Windows.Forms.Cursor]::Position=$old}
