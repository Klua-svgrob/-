local ui=Library:Create({Columns=3})
local baseline=liveConnections()
check(ui.ScreenGui.Parent==hui,'gethui mount')
check(ui.ActualColumns==3,'desktop has three columns')
local panels={}
for index=1,7 do
    local panel=ui:CreatePanel({Title='Window '..index})
    for _=1,index%3+1 do panel:AddButton({Text='Button'}) end
    panels[index]=panel
end
ui:Finish()
local function noOverlap()
    for index,a in ipairs(ui.Panels) do
        if a.Visible then
            for other=index+1,#ui.Panels do
                local b=ui.Panels[other]
                if b.Visible then
                    check(a.X+a.Width<=b.X or b.X+b.Width<=a.X or a.Y+a.Height<=b.Y or b.Y+b.Height<=a.Y,'masonry windows do not overlap')
                end
            end
        end
    end
end
noOverlap()
check(panels[4].X==panels[3].X,'next window uses the shortest column')
local before=ui.Board.CanvasSize.Y.Offset
panels[1]:SetCollapsed(true)
check(panels[1].Height==32 and not panels[1].Body.Visible,'collapse hides body and reduces height')
check(ui.Board.CanvasSize.Y.Offset<=before,'collapse compacts canvas')
noOverlap()
panels[1]:SetVisible(false); check(not panels[1].Frame.Visible,'close hides panel')
ui:RestoreAll(); check(panels[1].Frame.Visible,'restore recovers panel'); noOverlap()
ui:ExpandAll(); check(panels[1].Body.Visible,'expand restores body')
camera.ViewportSize=vec(390,740); camera.changed:Fire()
check(ui.ActualColumns==1,'phone viewport uses one column'); noOverlap()
for _,panel in ipairs(panels) do check(panel.X>=0 and panel.X+panel.Width<=390,'narrow windows fit horizontally') end
camera.ViewportSize=vec(1600,900); ui:SetColumns(4)
check(ui.ActualColumns==4,'wide viewport allows four columns'); noOverlap()
ui:SetColumns(0/0); ui:SetGap(math.huge)
check(ui.Columns==6 and ui.Gap==14,'invalid layout values have finite defaults')
ui:SetColumns(3)

local panel=panels[1]
local handle=panel.Frame:FindFirstChild('DragHandle')
local down={UserInputType=Enum.UserInputType.MouseButton1,Position=vec(200,150)}
local oldX,oldY=panel.X,panel.Y
handle.InputBegan:Fire(down)
input.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=vec(225,170)})
check(panel.X==oldX+25 and panel.Y==oldY+20 and not ui.AutoLayout,'drag preserves pointer offset and enters free mode')
input.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement,Position=vec(99999,99999)})
check(panel.X+panel.Width<=ui.Viewport.X and panel.Y+32<=ui.BoardHeight,'drag keeps title reachable')
input.InputEnded:Fire(down)
check(not ui.Interaction and ui.Board.ScrollingEnabled,'mouse release ends drag')
local pinnedX,pinnedY=panel.X,panel.Y
panels[2]:SetCollapsed(true)
check(panel.X==pinnedX and panel.Y==pinnedY,'other changes preserve freely positioned windows')
ui:Reflow(true); check(ui.AutoLayout,'arrange restores automatic mode'); noOverlap()
local touch={UserInputType=Enum.UserInputType.Touch,Position=vec(200,150)}
handle.InputBegan:Fire(touch)
local startX=panel.X
input.InputChanged:Fire({UserInputType=Enum.UserInputType.Touch,Position=vec(300,300)})
check(panel.X==startX,'second touch cannot hijack an active drag')
touch.Position=vec(220,170); input.InputChanged:Fire(touch)
check(panel.X==startX+20,'same touch moves the window')
input.WindowFocusReleased:Fire()
check(not ui.Interaction and ui.Board.ScrollingEnabled,'focus loss ends pointer interaction')

local calls=0
local toggle=panel:AddToggle({Text='Toggle',Default=true,Callback=function() calls+=1 end})
check(calls==0,'initial state does not call user callback')
toggle.Object.Activated:Fire(); check(not toggle.Value and calls==1,'toggle updates value and callback')
toggle:Set(true,true); check(calls==1,'silent set does not call callback')
local slider=panel:AddSlider({Text='Slider',Min=0,Max=1,Step=0.3,Default=0})
slider:Set(1); check(slider.Value==1,'slider can reach max even when step does not divide range')
slider:Set(-50); check(slider.Value==0,'slider clamps low values')
slider.Object.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position=vec(100,10)})
check(slider.Value>=0 and slider.Value<=1,'slider maps native pointer coordinates')
input.WindowFocusReleased:Fire()
local dropdown=panel:AddDropdown({Text='Options',Values={'A','B','C'}})
local compact=panel.Height
dropdown.Object.Activated:Fire(); check(dropdown.Open and panel.Height>compact,'inline dropdown expands panel')
dropdown:Set('C'); check(dropdown.Value=='C' and not dropdown.Open,'dropdown selection closes list')
dropdown:Set('missing'); check(dropdown.Value=='C','dropdown rejects invalid selection')
local box=panel:AddTextBox({Text='Note',Multiline=true,Default='start'})
focusedTextBox=box.Object; box.Object.Text='committed'; box.Object.FocusLost:Fire()
check(box.Value=='committed','textbox commits on focus loss')
focusedTextBox=box.Object
input.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift},false)
check(ui.Visible,'toggle key ignored while typing')
render(); check(input.MouseBehavior==Enum.MouseBehavior.Default and input.MouseIconEnabled,'visible UI releases mouse')
ui:SetVisible(false)
check(not ui.Visible and ui.Launcher==nil and focusedTextBox==nil,'hide leaves no launcher button and releases own text focus')
for _,child in ipairs(ui.ScreenGui:GetChildren()) do check(not child:IsA('GuiObject') or child.Visible==false,'hiding ClickGUI leaves no visible recovery control') end
check(input.MouseBehavior==Enum.MouseBehavior.LockCenter and not input.MouseIconEnabled,'hide restores original cursor')
input.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift},false)
check(ui.Visible,'toggle key restores workspace')
input.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift},false)
check(not ui.Visible,'RightShift hides workspace again')
input.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift},false)
check(ui.Visible,'RightShift alone reopens workspace repeatedly')
input.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift},true)
check(ui.Visible,'processed key does not toggle workspace')
ui:SetTheme('石墨'); check(ui.ThemeName=='石墨','theme switches all windows')
ui:SetTransparency(0.2); check(panel.Frame.BackgroundTransparency==0.2,'transparency applies to windows')
local connectionsBefore=liveConnections(); check(connectionsBefore>baseline,'controls register input connections')
local moduleCalls=0
local module=panel:AddModule({Text='Example',Default=false,Callback=function() moduleCalls+=1 end})
module:AddSlider({Text='Value',Min=1,Max=10,Default=3})
local nestedToggle=module:AddToggle({Text='Flag',Default=true})
check(module.Settings.Items[2].Height==42 and nestedToggle.Value,'module methods delegate to the correct settings controls')
local nestedSlider=module.Settings.Items[2].Frame:GetChildren()[3]
nestedSlider.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position=vec(70,10)})
check(ui.Interaction and ui.Interaction.Kind=='slider','nested slider focuses the root panel and accepts input')
input.WindowFocusReleased:Fire()
local closedHeight=panel.Height
module.Object.MouseButton2Click:Fire()
check(module.Expanded and module.Container.Visible and panel.Height>closedHeight,'right click expands module settings inline')
check(not module.Value and moduleCalls==0,'opening settings does not enable module or call callback')
module.Object.Activated:Fire()
check(module.Value and moduleCalls==1,'left click toggles module')
check(module.Object.BackgroundColor3==ui.Theme.Accent,'enabled module is highlighted across the row')
module.SettingsButton.Activated:Fire()
check(not module.Expanded and panel.Height==closedHeight,'settings arrow collapses to original height')
module.Object.MouseEnter:Fire(); check(ui.Hint.Text:find('Example',1,true)~=nil,'hover describes the current module')
module.Object.MouseLeave:Fire(); check(ui.Hint.Text==ui.DefaultHint,'hover exit restores help')
module:Set(true,true); check(moduleCalls==1,'module silent set does not call callback')
module:AddTextBox({Text='Nested input'})
local innerBox=ui.TextBoxes[#ui.TextBoxes].Object
module:SetExpanded(true); focusedTextBox=innerBox; module:SetExpanded(false)
check(focusedTextBox==nil,'closing module settings releases text focus')
module:SetExpanded(true); focusedTextBox=innerBox; panel:SetCollapsed(true)
check(focusedTextBox==nil,'collapsing category releases nested text focus')
panel:SetCollapsed(false)
local empty=panel:AddModule({Text='WithoutSettings',Keybind=false})
empty.Object.MouseButton2Click:Fire(); check(not empty.Expanded,'module without settings and binding does not open empty content')
local bindModule=panel:AddModule({Text='BindTest'})
bindModule.Object.MouseButton2Click:Fire()
check(bindModule.Expanded and bindModule.Keybind~=nil,'every normal module exposes Bind in right-click settings')
bindModule.Keybind:BeginCapture()
local captureInput={KeyCode=Enum.KeyCode.K,UserInputType=Enum.UserInputType.Keyboard}
input.InputBegan:Fire(captureInput,false)
check(bindModule.Keybind.Value=='K' and not ui.KeyCapture and not bindModule.Value,'capture assigns key without triggering module')
input.InputEnded:Fire(captureInput)
input.InputBegan:Fire(captureInput,false)
check(bindModule.Value,'Toggle key activates module')
input.InputBegan:Fire(captureInput,false); check(bindModule.Value,'repeated press while held does not toggle twice')
input.InputEnded:Fire(captureInput); input.InputBegan:Fire(captureInput,false); input.InputEnded:Fire(captureInput)
check(not bindModule.Value,'next physical key press toggles module off')
bindModule.Keybind:SetMode('Hold')
input.InputBegan:Fire(captureInput,false); check(bindModule.Value and bindModule.Keybind:GetState(),'Hold press activates')
input.InputEnded:Fire(captureInput); check(not bindModule.Value,'Hold release restores previous off state')
bindModule:Set(true,true); input.InputBegan:Fire(captureInput,false); input.WindowFocusReleased:Fire()
check(bindModule.Value,'Hold preserves a previously enabled module when focus is lost')
bindModule:Set(false,true); bindModule.Keybind:BeginCapture()
input.InputBegan:Fire({KeyCode=Enum.KeyCode.Escape,UserInputType=Enum.UserInputType.Keyboard},false)
check(bindModule.Keybind.Value=='K' and not ui.KeyCapture,'Escape cancels capture without changing binding')
bindModule.Keybind:BeginCapture()
input.InputBegan:Fire({KeyCode=Enum.KeyCode.Backspace,UserInputType=Enum.UserInputType.Keyboard},false)
check(bindModule.Keybind.Value=='None','Backspace clears binding')
bindModule.Keybind:Set('K'); bindModule.Keybind:SetMode('Always')
check(bindModule.Value and bindModule.Keybind:GetState(),'Always activates module without requiring a key')
bindModule.Keybind:SetMode('Toggle'); bindModule:Set(false,true)
ui:SetVisible(false); input.InputBegan:Fire(captureInput,false); input.InputEnded:Fire(captureInput)
check(bindModule.Value,'module hotkeys work while menu is hidden')
ui:SetVisible(true)
local color=panel:AddColorPicker({Text='Color',Default=Color3.fromRGB(10,20,30)})
color.Object.Text='#FF0080'; color.Object.FocusLost:Fire()
check(color.Value.R==1 and color.Value.G==0,'HEX color input updates native Color3 value')
local retained=color.Value; color.Object.Text='invalid'; color.Object.FocusLost:Fire()
check(color.Value==retained,'invalid HEX input preserves prior color')
dropdown:SetValues({'D','E'},true); check(dropdown.Value=='D','dynamic dropdown refresh preserves only valid options')
local wasCollapsed=panel.Collapsed
handle.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton2})
check(panel.Collapsed~=wasCollapsed,'right click category header collapses the panel')
ui:Destroy(); check(liveConnections()==0 and next(renderBindings)==nil,'destroy releases all signals and render bindings')
check(environment.__FloatingWaterfallUI==nil and ui.ScreenGui.Parent==nil,'destroy removes GUI and own registry')

local savedHui=gethui
gethui=function() error('unsupported') end
local fallback=Library:Create(); check(fallback.ScreenGui.Parent==coreGui,'gethui failure falls back to CoreGui'); fallback:Destroy()
local savedCore=services.CoreGui; services.CoreGui=nil
fallback=Library:Create(); check(fallback.ScreenGui.Parent==playerGui,'CoreGui failure falls back to PlayerGui'); fallback:Destroy()
services.CoreGui=savedCore; gethui=savedHui
local first=demo(Library)
check(#first.Panels==6,'standalone demo creates six independent panels')
check(first.ActualColumns==6 and #first.Modules>=30,'ClickGUI shows six compact categories and module lists')
check(first.ThemeName=='水影蓝','demo defaults to Liquid-style blue')
local second=demo(Library)
check(not first.Alive and second.Alive,'reexecution cleans up previous instance')
second.ScreenGui:Destroy()
check(not second.Alive and liveConnections()==0 and next(renderBindings)==nil,'external destruction releases controller')
print('PASS: '..assertions..' layout, responsive sizing, mouse/touch input, controls, focus, fallback and cleanup checks')
