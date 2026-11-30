. "$PSScriptRoot\TaskbarFixture.ps1"
function Order {$t.FindAll(4,[Windows.Automation.PropertyCondition]::new([Windows.Automation.AutomationElement]::ClassNameProperty,'Taskbar.TaskListButtonAutomationPeer')) | Sort-Object {$_.Current.BoundingRectangle.X} | % {$_.Current.AutomationId}}
function DragTo($other){
$a=(Button).Current.BoundingRectangle
$b=(Find $t ([Windows.Automation.AutomationElement]::NameProperty) $other 4).Current.BoundingRectangle
$x=[int]($a.X+$a.Width/2);$y=[int]($a.Y+$a.Height/2);$end=[int]($b.X+$b.Width/2+[Math]::Sign($b.X-$a.X)*16)
[void][InputTest]::SetCursorPos($x,$y)
Start-Sleep -Milliseconds 200
[InputTest]::mouse_event(2,0,0,0,0)
Start-Sleep -Milliseconds 155
$screen=[Windows.Forms.Screen]::PrimaryScreen.Bounds
for($i=1;$i -le 24;$i++){
[InputTest]::mouse_event(32769,[int](65535*($x+($end-$x)*$i/24)/($screen.Width-1)),[int](65535*$y/($screen.Height-1)),0,0)
Start-Sleep -Milliseconds 20
}
Start-Sleep -Milliseconds 350
[InputTest]::mouse_event(4,0,0,0,0)
Start-Sleep -Milliseconds 600
}
$old=[Windows.Forms.Cursor]::Position
$before=@(Order)
try {
if((Button).Current.Name -ne 'Settings pinned'){throw 'Settings must be closed'}
DragTo 'Apple TV pinned'
$after=@(Order)
$id=(Button).Current.AutomationId
"Moved: $([array]::IndexOf($before,$id)) -> $([array]::IndexOf($after,$id))"
if(($before -join '|') -ne ($after -join '|')){DragTo 'Apple TV pinned'}
if (($before -join '|') -eq ($after -join '|')) {throw 'Drag did not move the pin'}
"Order restored: $(($before -join '|') -eq (@(Order) -join '|'))"
"Settings state: $((Button).Current.Name)"
}finally{[Windows.Forms.Cursor]::Position=$old}
