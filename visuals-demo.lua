-- FLOAT · 可选视觉扩展示例 · 所有视觉功能默认关闭
local Library=(function()
-- FLOAT 1.5 · native Roblox / Luau ClickGUI, inspired by LiquidBounce.
-- No dependencies, HTTP requests, hooks or external assets.
local Library = {Version = "1.5.0"}
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")
local actionAvailable,Actions=pcall(function() return game:GetService("ContextActionService") end)
if not actionAvailable then Actions=nil end
local Environment = type(getgenv) == "function" and getgenv() or _G
local FONT = Enum.Font.SourceSans
local BOLD = Enum.Font.SourceSansBold
local HEADER, PADDING = 32, 5
-- New callback coroutines are created by this factory in the context which
-- loaded the library, rather than inside an engine input callback.
local CallbackFactory=coroutine.create(function()
    while true do
        local callback=coroutine.yield()
        local thread=coroutine.create(callback)
        coroutine.yield(thread)
    end
end)
assert(coroutine.resume(CallbackFactory))
local Events={ModuleChanged=true,ModuleRegistered=true,ThemeChanged=true,VisibilityChanged=true,Destroying=true}
local Themes = {
    ["水影蓝"] = {Surface=Color3.fromRGB(20,23,29), Field=Color3.fromRGB(34,39,49), Header=Color3.fromRGB(27,32,42),
        Text=Color3.fromRGB(231,235,243), Muted=Color3.fromRGB(145,156,176), Line=Color3.fromRGB(55,63,79),
        Accent=Color3.fromRGB(69,139,246), Soft=Color3.fromRGB(26,32,43), On=Color3.fromRGB(255,255,255)},
    ["紫罗兰"] = {Surface=Color3.fromRGB(23,21,30), Field=Color3.fromRGB(40,35,51), Header=Color3.fromRGB(31,28,42),
        Text=Color3.fromRGB(239,233,249), Muted=Color3.fromRGB(161,149,181), Line=Color3.fromRGB(66,57,83),
        Accent=Color3.fromRGB(144,105,235), Soft=Color3.fromRGB(33,28,46), On=Color3.fromRGB(255,255,255)},
    ["雾白"] = {Surface=Color3.fromRGB(251,252,251), Field=Color3.fromRGB(240,243,241), Header=Color3.fromRGB(237,242,239),
        Text=Color3.fromRGB(35,44,41), Muted=Color3.fromRGB(124,136,129), Line=Color3.fromRGB(221,228,223),
        Accent=Color3.fromRGB(48,130,102), Soft=Color3.fromRGB(228,241,232), On=Color3.fromRGB(255,255,255)},
    ["石墨"] = {Surface=Color3.fromRGB(28,31,36), Field=Color3.fromRGB(40,44,51), Header=Color3.fromRGB(33,37,44),
        Text=Color3.fromRGB(234,241,236), Muted=Color3.fromRGB(151,166,156), Line=Color3.fromRGB(62,74,66),
        Accent=Color3.fromRGB(125,202,154), Soft=Color3.fromRGB(48,72,57), On=Color3.fromRGB(22,42,29)},
}
local function finite(value, fallback)
    value = tonumber(value)
    return value and value == value and math.abs(value) < math.huge and value or fallback
end
local function create(class, properties, parent)
    local object = Instance.new(class)
    if object:IsA("GuiObject") then object.BorderSizePixel = 0 end
    for key, value in pairs(properties or {}) do object[key] = value end
    object.Parent = parent
    return object
end
local function rounded(object, radius)
    create("UICorner", {CornerRadius=UDim.new(0,radius or 2)}, object)
end
local function mount(screen)
    local attempts = {}
    if type(gethui) == "function" then attempts[#attempts+1] = function() return gethui() end end
    attempts[#attempts+1] = function() return game:GetService("CoreGui") end
    attempts[#attempts+1] = function()
        local player = Players.LocalPlayer
        return player and (player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui",5))
    end
    for _, attempt in ipairs(attempts) do
        local ok, parent = pcall(attempt)
        if ok and typeof(parent) == "Instance" then
            local attached = pcall(function() screen.Parent = parent end)
            if attached and screen.Parent == parent then return end
        end
    end
    screen:Destroy()
    error("FLOAT：无法挂载 UI。gethui、CoreGui 和 PlayerGui 均不可用。",2)
end

local UI = {}; UI.__index = UI
local Panel = {}; Panel.__index = Panel
function UI:_connect(signal, callback)
    local connection = signal:Connect(function(...)
        if self.Alive then callback(...) end
    end)
    self.Connections[#self.Connections+1] = connection
    return connection
end
function UI:_bind(object, property, token)
    self.Bindings[#self.Bindings+1] = {object,property,token}
    object[property] = self.Theme[token]
end
function UI:_text(parent, text, size, bold)
    local label = create("TextLabel", {BackgroundTransparency=1,Text=tostring(text or ""),
        TextSize=size or 12,Font=bold and BOLD or FONT,TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd}, parent)
    self:_bind(label,"TextColor3","Text")
    return label
end
function UI:_outline(object)
    local stroke = create("UIStroke",{Thickness=1,Transparency=0.18,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},object)
    self:_bind(stroke,"Color","Line")
end
function UI:_button(parent, text)
    local button = create("TextButton",{AutoButtonColor=false,Text=text,Font=FONT,TextSize=12},parent)
    self:_bind(button,"BackgroundColor3","Field"); self:_bind(button,"TextColor3","Text")
    rounded(button,2)
    return button
end
function UI:_call(callback, ...)
    if type(callback) ~= "function" or not self.Alive then return end
    local arguments = table.pack(...)
    local ok,thread=coroutine.resume(CallbackFactory,function()
        if not self.Alive then return end
        local ok, reason = xpcall(function() callback(table.unpack(arguments,1,arguments.n)) end,debug.traceback)
        if not ok then warn("FLOAT callback: "..tostring(reason)) end
    end)
    assert(ok,thread)
    assert(coroutine.resume(CallbackFactory))
    task.spawn(thread)
end
function UI:Dispatch(callback, ...)
    assert(type(callback)=="function","Dispatch expects a function")
    self:_call(callback,...)
end
function UI:On(event, callback)
    assert(Events[event],"Unknown FLOAT event: "..tostring(event))
    assert(self.Alive and type(callback)=="function","On requires a live UI and callback")
    local connection={Connected=true,Callback=callback}
    function connection:Disconnect() self.Connected=false; self.Callback=nil end
    self.Listeners[event]=self.Listeners[event] or {}
    table.insert(self.Listeners[event],connection)
    return connection
end
function UI:_emit(event,...)
    local listeners=self.Listeners[event]
    if not listeners then return end
    for _, listener in ipairs(table.clone(listeners)) do
        if listener.Connected then
            local ok,reason=pcall(listener.Callback,...)
            if not ok then warn("FLOAT event: "..tostring(reason)) end
        end
    end
    for index=#listeners,1,-1 do if not listeners[index].Connected then table.remove(listeners,index) end end
end
function UI:GetTheme()
    return self.ThemeName,table.clone(self.Theme)
end
function UI:GetModules()
    local result={}
    for _, module in ipairs(self.Modules) do
        result[#result+1]={Id=module.Id,Name=module.Name,Enabled=module.Value,Category=module.Parent.Id}
    end
    return result
end
function UI:GetModule(id) return self.ModuleIds[id] end
function UI:CreateLayer(name, displayOrder)
    assert(self.Alive,"Cannot create a layer on a destroyed UI")
    local layer=create("ScreenGui",{Name=tostring(name or "FLOAT_Overlay"),ResetOnSpawn=false,IgnoreGuiInset=true,
        DisplayOrder=displayOrder or self.ScreenGui.DisplayOrder-1,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},self.ScreenGui.Parent)
    self.Layers[layer]=true
    return layer
end
function UI:RemoveLayer(layer)
    if self.Layers[layer] then self.Layers[layer]=nil; layer:Destroy() end
end
function UI:_status()
    local count = 0
    for _, panel in ipairs(self.Panels) do if panel.Visible then count += 1 end end
    local enabled=0
    for _, module in ipairs(self.Modules) do if module.Value then enabled+=1 end end
    self.Status.Text = string.format("%d panels / %d enabled / %s",count,enabled,self.AutoLayout and "auto" or "free")
end
function UI:_canvasHeight()
    local bottom = self.BoardHeight
    for _, panel in ipairs(self.Panels) do
        if panel.Visible then bottom = math.max(bottom,panel.Y+panel.Height+24) end
    end
    self.Board.CanvasSize = UDim2.fromOffset(0,math.ceil(bottom))
    self:_status()
end
function UI:_measure()
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(1280,720)
    local width, height = math.max(180,viewport.X), math.max(240,viewport.Y)
    local ok, inset = pcall(function() return GuiService:GetGuiInset() end)
    local top = (ok and math.clamp(inset.Y,0,100) or 0)+12
    self.Viewport = Vector2.new(width,height)
    self.BoardHeight = math.max(120,height-top-80)
    self.Board.Position = UDim2.fromOffset(0,top+4)
    self.Board.Size = UDim2.new(1,0,0,self.BoardHeight)
    self.Toolbar.Position = UDim2.fromOffset(12,height-12)
    self.Toolbar.Size = UDim2.fromOffset(math.min(620,width-24),38)
    self.Hint.Position=UDim2.fromOffset(14,height-72)
    self.Hint.Size=UDim2.new(1,-28,0,16)
    local available = math.max(140,width-40)
    local columns = math.min(self.Columns,math.max(1,math.floor((available+self.Gap)/(190+self.Gap))))
    self.ActualColumns = columns
    self.CardWidth = math.floor(math.min(210,(available-self.Gap*(columns-1))/columns))
    self.Left = math.floor((width-(self.CardWidth*columns+self.Gap*(columns-1)))/2)
    for _, panel in ipairs(self.Panels) do
        panel.Width = self.CardWidth
        panel:_resize()
    end
end
function UI:Reflow(force)
    if not self.Alive then return end
    if force then self.AutoLayout = true; self.Board.CanvasPosition = Vector2.new(0,0) end
    self:_measure()
    local heights = table.create(self.ActualColumns,8)
    for _, panel in ipairs(self.Panels) do
        if panel.Visible then
            if self.AutoLayout then
                local column = 1
                for index = 2,#heights do if heights[index] < heights[column] then column = index end end
                panel.X = self.Left+(column-1)*(self.CardWidth+self.Gap)
                panel.Y = heights[column]
                heights[column] += panel.Height+self.Gap
            else
                panel.X = math.clamp(panel.X or self.Left,8,math.max(8,self.Viewport.X-self.CardWidth-8))
                panel.Y = math.max(0,panel.Y or 8)
            end
            panel.Frame.Position = UDim2.fromOffset(panel.X,panel.Y)
        end
    end
    self:_canvasHeight()
end
function UI:SetColumns(columns)
    self.Columns = math.clamp(math.floor(finite(columns,6)),1,8)
    self:Reflow(true)
end
function UI:SetGap(gap)
    self.Gap = math.clamp(math.floor(finite(gap,14)),8,36)
    self:Reflow(true)
end
function UI:SetTheme(name)
    if not Themes[name] then return end
    self.Theme, self.ThemeName = Themes[name], name
    for _, binding in ipairs(self.Bindings) do binding[1][binding[2]] = self.Theme[binding[3]] end
    for _, update in ipairs(self.Renderers) do update() end
    self:_emit("ThemeChanged",self:GetTheme())
end
function UI:SetTransparency(value)
    self.Transparency = math.clamp(finite(value,0.04),0,0.6)
    for _, panel in ipairs(self.Panels) do panel.Frame.BackgroundTransparency = self.Transparency end
end
function UI:RestoreAll()
    for _, panel in ipairs(self.Panels) do panel.Visible=true; panel.Frame.Visible=true end
    self:Reflow(true)
end
function UI:ExpandAll()
    for _, panel in ipairs(self.Panels) do panel.Collapsed=false; panel:_resize() end
    self:Reflow(true)
end
function UI:_stopInteraction()
    self.Interaction = nil
    self.Board.ScrollingEnabled = true
end
function UI:_releaseText(panel)
    local focused=Input:GetFocusedTextBox()
    if not focused then return end
    for _, item in ipairs(self.TextBoxes) do
        if item.Object==focused and (not panel or item.Panel==panel or item.Panel.RootPanel==panel) then focused:ReleaseFocus(); break end
    end
end
local function inputKey(input)
    if input.UserInputType==Enum.UserInputType.Keyboard then return input.KeyCode.Name end
    for _,name in ipairs({"MouseButton1","MouseButton2","MouseButton3"}) do if input.UserInputType==Enum.UserInputType[name] then return name end end
end
local function isMouseButton(input)
    return input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.MouseButton2 or input.UserInputType==Enum.UserInputType.MouseButton3
end
local function validKey(value)
    if typeof(value)=="EnumItem" then value=value.Name end
    if value==nil or value=="" or value=="None" then return "None" end
    assert(type(value)=="string","Key must be an Enum.KeyCode or key name")
    if value=="MouseButton1" or value=="MouseButton2" or value=="MouseButton3" then return value end
    local ok,key=pcall(function() return Enum.KeyCode[value] end)
    assert(ok and key and value~="Unknown","Unknown key: "..value)
    return value
end
function UI:_releaseKeys()
    self.KeysDown={}
    self.PressEvents=setmetatable({},{__mode="k"})
    for _,binding in ipairs(self.Keybinds) do binding:_release() end
end
function UI:_cancelCapture()
    local capture=self.KeyCapture
    if not capture then return end
    self.KeyCapture=nil
    if Environment.__FloatKeyCapture==capture then Environment.__FloatKeyCapture=nil end
    capture:_render()
    self:_refreshActions()
end
function UI:_ownsInput(input)
    return self.ActionInputs[input.KeyCode]==true or self.ActionInputs[input.UserInputType]==true
end
function UI:IsInputReserved(input)
    if not self.Alive or not self.ExclusiveKeys then return false end
    if self.KeyCapture then return inputKey(input)~=nil end
    return not Input:GetFocusedTextBox() and not (self.Visible and isMouseButton(input)) and self:_ownsInput(input)
end
function UI:_beginInput(input,processed,fromAction)
    local record=self.PressEvents[input]
    if record and record.Down then
        if record.Consumed or not fromAction then return record.Consumed end
    else record={Down=true,Consumed=false}; self.PressEvents[input]=record end
    local consumed=false
    if self.KeyCapture then consumed=self:_keyInput(input,processed)
    elseif not Input:GetFocusedTextBox() and not (self.Visible and isMouseButton(input)) then
        if input.KeyCode==self.ToggleKey then
            if not self.MenuPress then
                self.MenuPress=input.KeyCode
                Environment.__FloatConsumedInput=input
                self:Dispatch(function() self:SetVisible(not self.Visible) end)
            end
            consumed=true
        else consumed=self:_keyInput(input,fromAction and false or processed) end
    end
    record.Consumed=record.Consumed or consumed
    return record.Consumed
end
function UI:_endInput(input)
    local record=self.PressEvents[input]
    if record and record.Ended then return record.Consumed end
    if record then record.Down=false; record.Ended=true end
    if input.KeyCode==self.MenuPress then self.MenuPress=nil end
    local key=inputKey(input)
    if key then
        self.KeysDown[key]=nil
        for _,binding in ipairs(self.Keybinds) do if binding.Value==key then binding:_release() end end
    end
    return record and record.Consumed or false
end
function UI:_refreshActions()
    if not self.Alive or not self.ExclusiveKeys or not Actions then
        if self.ActionBound and Actions then pcall(function() Actions:UnbindAction(self.ActionName) end) end
        self.ActionBound=false; self.ActionSignature=nil; self.ActionInputs={}
        self.ActionError=self.ExclusiveKeys and not Actions and "ContextActionService unavailable; only UI input routing is active" or nil
        return
    end
    local inputs,signature={},{}
    local function add(value,label) if not inputs[value] then inputs[value]=true; signature[#signature+1]={Value=value,Label=label} end end
    add(self.ToggleKey,"key:"..self.ToggleKey.Name)
    for _,binding in ipairs(self.Keybinds) do
        if binding.Value~="None" and not binding.Passive and binding.Mode~="Always" and binding.Consume then
            local value
            if binding.Value:match("^MouseButton%d$") then value=Enum.UserInputType[binding.Value] else value=Enum.KeyCode[binding.Value] end
            add(value,"bind:"..binding.Value)
        end
    end
    if self.KeyCapture then
        for _,name in ipairs({"Keyboard","MouseButton1","MouseButton2","MouseButton3"}) do add(Enum.UserInputType[name],"capture:"..name) end
    end
    table.sort(signature,function(a,b) return a.Label<b.Label end)
    local labels,values={},{}
    for _,item in ipairs(signature) do labels[#labels+1]=item.Label; values[#values+1]=item.Value end
    local key=table.concat(labels,"|")
    if self.ActionSignature==key and self.ActionBound then return end
    -- Keep the signature and ownership set ready before BindAction can cancel
    -- the previous mapping. UIS and CAS share one physical-input state table.
    self.ActionInputs=inputs
    local ok,reason=pcall(function()
        Actions:BindActionAtPriority(self.ActionName,function(_,state,input)
            if not self.Alive or not self.ExclusiveKeys then return Enum.ContextActionResult.Pass end
            local previous=self.PressEvents[input]
            local owned=previous and (state~=Enum.UserInputState.Begin or previous.Down) and previous.Consumed
                or (not Input:GetFocusedTextBox() and not (self.Visible and isMouseButton(input)) and self:_ownsInput(input))
            if self.KeyCapture then owned=true end
            if state==Enum.UserInputState.Begin then
                self:_beginInput(input,false,true)
            elseif state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then self:_endInput(input) end
            return owned and Enum.ContextActionResult.Sink or Enum.ContextActionResult.Pass
        end,false,self.InputPriority,table.unpack(values))
    end)
    self.ActionBound=ok; self.ActionSignature=ok and key or nil
    self.ActionError=not ok and tostring(reason) or nil
    if not ok then pcall(function() Actions:UnbindAction(self.ActionName) end); self.ActionInputs={} end
end
function UI:SetExclusiveKeys(value)
    assert(type(value)=="boolean","ExclusiveKeys must be boolean")
    self.ExclusiveKeys=value; self:_releaseKeys(); self:_refreshActions()
    return self
end
function UI:SetToggleKey(value)
    if type(value)=="string" then value=Enum.KeyCode[value] end
    assert(typeof(value)=="EnumItem" and value.EnumType==Enum.KeyCode,"ToggleKey must be Enum.KeyCode")
    self.ToggleKey=value; self.MenuPress=nil; self:_refreshActions()
    return self
end
function UI:GetInputRoutingState()
    return {Enabled=self.ExclusiveKeys,Bound=self.ActionBound==true,Priority=self.InputPriority,Error=self.ActionError}
end
function UI:_keyInput(input,processed)
    local key=inputKey(input)
    if not key then return false end
    if self.KeyCapture then
        local binding=self.KeyCapture
        Environment.__FloatConsumedInput=input
        if key=="Escape" then self:_cancelCapture()
        elseif key=="Backspace" or key=="Delete" then binding:Set("None")
        elseif key~=self.ToggleKey.Name or binding.AllowMenuKey then binding:Set(key) end
        return true
    end
    if processed or Input:GetFocusedTextBox() or self.KeysDown[key] then return false end
    self.KeysDown[key]=true
    local consumed=false
    for _,binding in ipairs(self.Keybinds) do
        if binding.Value==key and binding.Mode~="Always" and not binding.Passive then
            consumed=true
            if binding.Mode=="Hold" then
                binding.Held=true; binding.BeforeHold=binding.Target and binding.Target.Value or false
                binding:_activate(true)
            else binding:_activate(not binding:GetState()) end
        end
    end
    if consumed then Environment.__FloatConsumedInput=input end
    return consumed
end
function Panel:AddKeybind(options)
    options=options or {}
    local ui,item=self.UI,self:_item(28)
    local label=ui:_text(item.Frame,options.Text or "Bind",11); label.Size=UDim2.new(1,-118,1,0)
    local keyButton=ui:_button(item.Frame,""); keyButton.Position=UDim2.new(1,-118,0,2); keyButton.Size=UDim2.fromOffset(64,24)
    local modeButton=ui:_button(item.Frame,""); modeButton.Position=UDim2.new(1,-50,0,2); modeButton.Size=UDim2.fromOffset(50,24)
    local binding={UI=ui,Target=options.Target,Value=validKey(options.Default),Mode="Toggle",Held=false,Active=false,
        Object=keyButton,ModeButton=modeButton,AllowMenuKey=options.AllowMenuKey==true,Passive=options.Passive==true,Consume=options.Consume~=false}
    function binding:_render()
        keyButton.Text=ui.KeyCapture==self and "…" or self.Value
        modeButton.Text=self.Mode
    end
    function binding:GetValue() return self.Value end
    function binding:GetMode() return self.Mode end
    function binding:GetState()
        if self.Mode=="Always" then return true end
        if self.Mode=="Hold" then return self.Held end
        if self.Target then return self.Target.Value end
        return self.Active
    end
    function binding:_activate(value)
        self.Active=value==true
        if self.Target then self.Target:Set(self.Active) end
        ui:_call(options.OnState,self.Active)
    end
    function binding:_release()
        if not self.Held then return end
        self.Held=false
        self:_activate(self.BeforeHold==true)
    end
    function binding:Set(value,silent)
        value=validKey(value)
        assert(value=="None" or value~=ui.ToggleKey.Name or self.AllowMenuKey,"Menu key is reserved")
        self:_release(); self.Value=value; ui:_cancelCapture(); self:_render()
        ui:_refreshActions()
        if not silent then ui:_call(options.Callback,self.Value,self.Mode) end
    end
    binding.SetValue=binding.Set
    function binding:SetMode(mode,silent)
        assert(mode=="Toggle" or mode=="Hold" or mode=="Always","Unknown keybind mode")
        self:_release(); self.Mode=mode; self:_render()
        if mode=="Always" and self.Target then self:_activate(true) end
        ui:_refreshActions()
        if not silent then ui:_call(options.Callback,self.Value,self.Mode) end
    end
    function binding:SetConsume(value)
        assert(type(value)=="boolean","Consume must be boolean")
        self.Consume=value; ui:_refreshActions(); return self
    end
    function binding:BeginCapture()
        ui:_cancelCapture(); ui.KeyCapture=self; Environment.__FloatKeyCapture=self; self:_render(); ui:_refreshActions()
    end
    binding:SetMode(options.Mode or "Toggle",true)
    binding:_render(); ui.Keybinds[#ui.Keybinds+1]=binding; ui:_refreshActions()
    ui:_connect(keyButton.Activated,function() binding:BeginCapture() end)
    local function cycle()
        local modes={"Toggle","Hold","Always"}; binding:SetMode(modes[table.find(modes,binding.Mode)%3+1])
    end
    ui:_connect(modeButton.Activated,cycle); ui:_connect(keyButton.MouseButton2Click,cycle)
    self:_changed(); return binding
end
function UI:_mouse(enabled)
    if enabled and not self.MouseSaved then
        self.MouseSaved = {Input.MouseBehavior,Input.MouseIconEnabled}
        Run:BindToRenderStep(self.MouseBinding,Enum.RenderPriority.Last.Value+1,function()
            if self.Alive and self.Visible then
                if Input.MouseBehavior ~= Enum.MouseBehavior.Default then Input.MouseBehavior=Enum.MouseBehavior.Default end
                if not Input.MouseIconEnabled then Input.MouseIconEnabled=true end
            end
        end)
    elseif not enabled and self.MouseSaved then
        Run:UnbindFromRenderStep(self.MouseBinding)
        Input.MouseBehavior,Input.MouseIconEnabled = self.MouseSaved[1],self.MouseSaved[2]
        self.MouseSaved = nil
    end
end
function UI:SetVisible(visible)
    if not self.Alive then return end
    self.Visible = visible == true
    self.Board.Visible, self.Toolbar.Visible = self.Visible,self.Visible
    self.Hint.Visible=self.Visible and self.HintsEnabled
    if not self.Visible then self:_stopInteraction(); self:_releaseText() end
    if not self.Visible then self:_cancelCapture() end
    self:_mouse(self.Visible)
    self:_emit("VisibilityChanged",self.Visible)
end
function UI:Destroy(fromGui)
    if not self.Alive then return end
    self.Alive = false
    self:_refreshActions()
    self:_cancelCapture(); self:_releaseKeys()
    self:_emit("Destroying")
    self.Interaction = nil
    self:_releaseText()
    self:_mouse(false)
    if self.CameraConnection then self.CameraConnection:Disconnect() end
    for _, connection in ipairs(self.Connections) do connection:Disconnect() end
    self.Connections = {}
    for _, listeners in pairs(self.Listeners) do for _, connection in ipairs(listeners) do connection:Disconnect() end end
    self.Listeners={}
    for layer in pairs(self.Layers) do layer:Destroy() end
    self.Layers={}
    if not fromGui then self.ScreenGui:Destroy() end
    if Environment.__FloatingWaterfallUI == self then Environment.__FloatingWaterfallUI = nil end
end
function UI:_focus(panel)
    self.Front += 1
    (panel.RootPanel or panel).Frame.ZIndex = self.Front
end
function Panel:_resize()
    local y, width = 0,self.Width-PADDING*2
    for index=#self.Items,1,-1 do if self.Items[index].Removed then table.remove(self.Items,index) end end
    for _, item in ipairs(self.Items) do
        if item.Measure then item.Height = item.Measure(width) end
        item.Frame.Position = UDim2.fromOffset(0,y)
        item.Frame.Size = UDim2.new(1,0,0,item.Height)
        y += item.Height+(item.Gap or 5)
    end
    local trailing=#self.Items>0 and (self.Items[#self.Items].Gap or 5) or 0
    self.Height = self.Collapsed and HEADER or HEADER+PADDING+math.max(0,y-trailing)+PADDING
    self.Body.Visible = not self.Collapsed
    self.Collapse.Text = self.Collapsed and "+" or "−"
    if self.Count then self.Count.Text=tostring(#self.Items) end
    self.Frame.Size = UDim2.fromOffset(self.Width,self.Height)
    self.Body.Size = UDim2.new(1,-PADDING*2,0,math.max(0,y))
end
function Panel:_item(height)
    local item = {Height=height,Frame=create("Frame",{BackgroundTransparency=1},self.Body)}
    self.Items[#self.Items+1] = item
    self.UI:_connect(item.Frame.Destroying,function() item.Removed=true; self:_changed() end)
    return item
end
function Panel:_changed()
    self:_resize()
    if not self.UI.Building then self.UI:Reflow(false) end
end
function Panel:SetCollapsed(value)
    self.Collapsed = value == true
    if self.Collapsed then self.UI:_releaseText(self); self.UI:_stopInteraction() end
    self:_changed()
end
function Panel:SetVisible(value)
    self.Visible = value == true; self.Frame.Visible = self.Visible
    if not self.Visible then self.UI:_releaseText(self); self.UI:_stopInteraction() end
    self.UI:Reflow(false)
end
function Panel:AddLabel(options)
    options = type(options) == "table" and options or {Text=options}
    local ui, item = self.UI,self:_item(32)
    local label = ui:_text(item.Frame,options.Text,options.Size or 12,options.Bold)
    label.TextWrapped=true; label.TextYAlignment=Enum.TextYAlignment.Top
    label.Size=UDim2.fromScale(1,1)
    if not options.Bold then ui:_bind(label,"TextColor3","Muted") end
    item.Measure = function(width)
        local ok, bounds = pcall(function() return TextService:GetTextSize(label.Text,label.TextSize,label.Font,Vector2.new(math.max(1,width),2000)) end)
        return math.max(label.TextSize+2,math.min(240,ok and bounds.Y+6 or 42))
    end
    local handle = {Object=label}
    function handle:Set(text) label.Text=tostring(text); self.Panel:_changed() end
    handle.Panel=self; self:_changed()
    return handle
end
function Panel:AddSection(title)
    local item = self:_item(19)
    local label = self.UI:_text(item.Frame,title,10,true)
    label.Size=UDim2.new(1,0,1,0); self.UI:_bind(label,"TextColor3","Accent")
    self:_changed()
end
function Panel:AddButton(options)
    local ui, item = self.UI,self:_item(26)
    local button=ui:_button(item.Frame,options.Text or "按钮")
    button.Size=UDim2.fromScale(1,1); ui:_outline(button)
    ui:_connect(button.Activated,function() ui:_call(options.Callback) end)
    self:_changed()
    return {Object=button,SetText=function(_,text) button.Text=tostring(text) end}
end
function Panel:AddToggle(options)
    local ui, item = self.UI,self:_item(27)
    local hit=ui:_button(item.Frame,""); hit.Size=UDim2.fromScale(1,1); hit.BackgroundTransparency=1
    local label=ui:_text(hit,options.Text or "开关",12)
    label.Size=UDim2.new(1,-20,1,0)
    local track=create("Frame",{Size=UDim2.fromOffset(11,11),Position=UDim2.new(1,-13,0.5,-5)},hit); rounded(track,1)
    local dot=create("Frame",{Size=UDim2.fromOffset(5,5),Position=UDim2.fromOffset(3,3)},track); rounded(dot,1)
    local control={Value=options.Default==true,Object=hit}
    local function render()
        track.BackgroundColor3=control.Value and ui.Theme.Accent or ui.Theme.Line
        dot.BackgroundColor3=control.Value and ui.Theme.On or ui.Theme.Field
    end
    function control:Set(value,silent)
        value=value==true; local changed=value~=self.Value
        self.Value=value; render()
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    ui.Renderers[#ui.Renderers+1]=render; render()
    ui:_connect(hit.Activated,function() control:Set(not control.Value) end)
    self:_changed(); return control
end
function Panel:AddSlider(options)
    local ui, item = self.UI,self:_item(42)
    local min=finite(options.Min,0); local max=math.max(min+0.0001,finite(options.Max,100))
    local step=math.max(0.0001,finite(options.Step,1))
    local label=ui:_text(item.Frame,options.Text or "滑块",12); label.Size=UDim2.new(1,-58,0,20)
    local valueLabel=ui:_text(item.Frame,"",11,true); valueLabel.TextXAlignment=Enum.TextXAlignment.Right
    valueLabel.Position=UDim2.new(1,-58,0,0); valueLabel.Size=UDim2.fromOffset(58,20)
    local rail=ui:_button(item.Frame,""); rail.Position=UDim2.fromOffset(0,21); rail.Size=UDim2.new(1,0,0,21); rail.BackgroundTransparency=1
    local track=create("Frame",{Position=UDim2.new(0,0,0.5,-2),Size=UDim2.new(1,0,0,4)},rail); rounded(track,2); ui:_bind(track,"BackgroundColor3","Line")
    local fill=create("Frame",{Size=UDim2.fromScale(0,1)},track); rounded(fill,2); ui:_bind(fill,"BackgroundColor3","Accent")
    local knob=create("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(6,10),Position=UDim2.new(0,0,0.5,0)},track)
    rounded(knob,1); ui:_bind(knob,"BackgroundColor3","Accent")
    local control={Value=min,Object=rail}
    function control:Set(value,silent)
        value=math.clamp(finite(value,min),min,max)
        if value>min and value<max then value=math.clamp(min+math.floor((value-min)/step+0.5)*step,min,max) end
        value=math.floor(value*10000+0.5)/10000
        local changed=value~=self.Value; self.Value=value
        local ratio=(value-min)/(max-min)
        fill.Size=UDim2.new(ratio,0,1,0); knob.Position=UDim2.new(ratio,0,0.5,0)
        valueLabel.Text=options.Format and string.format(options.Format,value) or tostring(value)
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    local function update(x)
        local width=rail.AbsoluteSize.X
        if width>0 then control:Set(min+(max-min)*math.clamp((x-rail.AbsolutePosition.X)/width,0,1)) end
    end
    control:Set(options.Default or min,true)
    ui:_connect(rail.InputBegan,function(input)
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        ui:_stopInteraction(); ui:_focus(self)
        ui.Interaction={Kind="slider",Input=input,Update=update}; ui.Board.ScrollingEnabled=false
        update(input.Position.X)
    end)
    self:_changed(); return control
end
function Panel:AddDropdown(options)
    local ui, item = self.UI,self:_item(45)
    local values = options.Values or {"默认"}
    assert(#values>0,"Dropdown.Values must not be empty")
    local label=ui:_text(item.Frame,options.Text or "选项",12); label.Size=UDim2.new(1,0,0,18)
    local button=ui:_button(item.Frame,""); button.TextXAlignment=Enum.TextXAlignment.Left
    button.Position=UDim2.fromOffset(0,21); button.Size=UDim2.new(1,0,0,24)
    create("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},button)
    local list=create("Frame",{Position=UDim2.fromOffset(0,49),Size=UDim2.new(1,0,0,#values*25),Visible=false},item.Frame)
    ui:_bind(list,"BackgroundColor3","Field"); rounded(list,2)
    local control={Value=values[1],Object=button,Open=false}
    local function open(value)
        control.Open=value; list.Visible=value; item.Height=value and 53+#values*25 or 45
        button.Text="  "..tostring(control.Value)..(value and "     −" or "     +")
        self:_changed()
    end
    function control:Set(value,silent)
        if not table.find(values,value) then return end
        local changed=value~=self.Value; self.Value=value; open(false)
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    local optionConnections={}
    local function rebuild()
        for _,connection in ipairs(optionConnections) do connection:Disconnect() end
        optionConnections={}
        for _,child in ipairs(list:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
        list.Size=UDim2.new(1,0,0,#values*25)
        for index,value in ipairs(values) do
            local option=ui:_button(list,tostring(value)); option.BackgroundTransparency=1
            option.Position=UDim2.fromOffset(6,(index-1)*25); option.Size=UDim2.new(1,-12,0,25)
            optionConnections[#optionConnections+1]=ui:_connect(option.Activated,function() control:Set(value) end)
        end
    end
    function control:SetValues(nextValues,silent)
        assert(type(nextValues)=="table","Dropdown values must be a table")
        values=table.clone(nextValues)
        local before=self.Value
        if not table.find(values,self.Value) then self.Value=values[1] end
        rebuild(); open(false)
        if before~=self.Value and not silent then ui:_call(options.Callback,self.Value) end
    end
    rebuild()
    ui:_connect(button.Activated,function() ui:_focus(self); open(not control.Open) end)
    control:Set(options.Default or values[1],true); return control
end
function Panel:AddTextBox(options)
    local ui, item = self.UI,self:_item(options.Multiline and 90 or 55)
    local label=ui:_text(item.Frame,options.Text or "输入",12); label.Size=UDim2.new(1,0,0,22)
    local box=create("TextBox",{Position=UDim2.fromOffset(0,28),Size=UDim2.new(1,0,1,-28),
        Font=FONT,TextSize=12,Text=tostring(options.Default or ""),PlaceholderText=options.Placeholder or "在这里输入…",
        ClearTextOnFocus=false,MultiLine=options.Multiline==true,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=options.Multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center},item.Frame)
    rounded(box,2); ui:_bind(box,"BackgroundColor3","Field"); ui:_bind(box,"TextColor3","Text"); ui:_bind(box,"PlaceholderColor3","Muted")
    create("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8)},box)
    local control={Value=box.Text,Object=box}
    ui.TextBoxes[#ui.TextBoxes+1]={Object=box,Panel=self}
    function control:Set(value,silent)
        value=tostring(value or ""); local changed=value~=self.Value
        self.Value=value; box.Text=value
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    ui:_connect(box.FocusLost,function() control:Set(box.Text) end)
    self:_changed(); return control
end
function Panel:AddColorPicker(options)
    local ui,item=self.UI,self:_item(49)
    local label=ui:_text(item.Frame,options.Text or "Color",12); label.Size=UDim2.new(1,0,0,20)
    local swatch=create("Frame",{Position=UDim2.fromOffset(0,24),Size=UDim2.fromOffset(26,23)},item.Frame); rounded(swatch,2)
    local box=create("TextBox",{Position=UDim2.fromOffset(32,24),Size=UDim2.new(1,-32,0,23),ClearTextOnFocus=false,
        Text="",Font=FONT,TextSize=12},item.Frame)
    ui:_bind(box,"BackgroundColor3","Field"); ui:_bind(box,"TextColor3","Text"); rounded(box,2)
    ui.TextBoxes[#ui.TextBoxes+1]={Object=box,Panel=self}
    local control={Object=box,Value=options.Default or Color3.fromRGB(255,255,255)}
    function control:Set(value,silent)
        assert(typeof(value)=="Color3","ColorPicker expects Color3")
        local changed=self.Value~=value; self.Value=value; swatch.BackgroundColor3=value
        box.Text=string.format("#%02X%02X%02X",math.floor(value.R*255+0.5),math.floor(value.G*255+0.5),math.floor(value.B*255+0.5))
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    ui:_connect(box.FocusLost,function()
        local hex=box.Text:match("^#?(%x%x%x%x%x%x)$")
        if hex then control:Set(Color3.fromRGB(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))) else control:Set(control.Value,true) end
    end)
    control:Set(control.Value,true); self:_changed(); return control
end
function Panel:AddModule(options)
    options=options or {}
    local id=options.Id or (self.Id.."/"..tostring(#self.UI.Modules+1))
    assert(type(id)=="string" and #id>0 and not self.UI.ModuleIds[id],"Module Id must be a unique nonempty string")
    local ui,item=self.UI,self:_item(27)
    item.Gap=0
    local row=ui:_button(item.Frame,""); row.Name="ModuleRow"; row.Size=UDim2.new(1,0,0,27)
    local label=ui:_text(row,options.Text or "Module",13)
    label.Position=UDim2.fromOffset(8,0); label.Size=UDim2.new(1,-34,1,0)
    local arrow=ui:_button(item.Frame,"+"); arrow.Name="ModuleSettings"; arrow.BackgroundTransparency=1
    arrow.Position=UDim2.new(1,-25,0,0); arrow.Size=UDim2.fromOffset(25,27); arrow.Visible=false
    local container=create("Frame",{Name="Settings",Position=UDim2.fromOffset(0,27),Size=UDim2.new(1,0,0,0),Visible=false},item.Frame)
    ui:_bind(container,"BackgroundColor3","Soft")
    local line=create("Frame",{Size=UDim2.new(0,2,1,0)},container); ui:_bind(line,"BackgroundColor3","Accent")
    local body=create("Frame",{BackgroundTransparency=1,Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-18,0,0)},container)
    local settings=setmetatable({UI=ui,Items={},Body=body,Width=self.Width-10,Inline=true,RootPanel=self.RootPanel or self},Panel)
    local control={Id=id,Value=options.Default==true,Expanded=false,Object=row,SettingsButton=arrow,Settings=settings,Container=container,Name=options.Text or "Module"}
    local hovered=false
    local function render()
        row.BackgroundColor3=control.Value and ui.Theme.Accent or ui.Theme.Field
        row.BackgroundTransparency=control.Value and 0.08 or (hovered and 0.15 or 1)
        label.TextColor3=control.Value and ui.Theme.On or ui.Theme.Text
        arrow.TextColor3=control.Value and ui.Theme.On or ui.Theme.Muted
        arrow.Text=control.Expanded and "−" or "+"
    end
    function settings:_resize()
        local y=0
        for index=#self.Items,1,-1 do if self.Items[index].Removed then table.remove(self.Items,index) end end
        for _, child in ipairs(self.Items) do
            if child.Measure then child.Height=child.Measure(math.max(1,self.Width-18)) end
            child.Frame.Position=UDim2.fromOffset(0,y)
            child.Frame.Size=UDim2.new(1,0,0,child.Height)
            y+=child.Height+4
        end
        self.Height=math.max(0,y-4)+12
        self.Body.Size=UDim2.new(1,-18,0,math.max(0,y))
        container.Size=UDim2.new(1,0,0,self.Height)
        return self.Height
    end
    function settings:_changed()
        arrow.Visible=#self.Items>0
        self:_resize()
        control.Parent:_changed()
    end
    item.Measure=function(width)
        settings.Width=width
        local height=settings:_resize()
        return 27+(control.Expanded and #settings.Items>0 and height or 0)
    end
    control.Parent=self
    function control:Set(value,silent)
        value=value==true; local changed=value~=self.Value
        self.Value=value; render(); ui:_status()
        if changed then ui:_emit("ModuleChanged",self,value) end
        if changed and not silent then ui:_call(options.Callback,value) end
    end
    function control:SetExpanded(value)
        if #settings.Items==0 then return end
        self.Expanded=value==true
        container.Visible=self.Expanded
        if not self.Expanded then ui:_releaseText(settings); ui:_stopInteraction() end
        render(); self.Parent:_changed()
    end
    for _, method in ipairs({"AddToggle","AddSlider","AddDropdown","AddTextBox","AddButton","AddLabel","AddSection","AddKeybind","AddColorPicker"}) do
        control[method]=function(_,...) return settings[method](settings,...) end
    end
    ui.Modules[#ui.Modules+1]=control
    ui.ModuleIds[id]=control
    if options.Keybind~=false then
        control.Keybind=settings:AddKeybind({Text="Bind",Default=type(options.Keybind)=="string" and options.Keybind or "None",Target=control})
        function control:SetKeybind(value,mode)
            self.Keybind:Set(value)
            if mode then self.Keybind:SetMode(mode) end
            return self
        end
    end
    ui.Renderers[#ui.Renderers+1]=render; render()
    ui:_connect(row.Activated,function() control:Set(not control.Value) end)
    ui:_connect(row.MouseButton2Click,function() control:SetExpanded(not control.Expanded) end)
    ui:_connect(arrow.Activated,function() control:SetExpanded(not control.Expanded) end)
    ui:_connect(row.MouseEnter,function()
        hovered=true; render()
        ui.Hint.Text=options.Description or (control.Name.."  ·  左键开关 / 右键设置")
    end)
    ui:_connect(row.MouseLeave,function() hovered=false; render(); ui.Hint.Text=ui.DefaultHint end)
    self:_changed()
    ui:_emit("ModuleRegistered",control)
    return control
end
function UI:CreatePanel(options)
    options=options or {}
    local panel=setmetatable({UI=self,Id=options.Id or ("category-"..tostring(#self.Panels+1)),Items={},Visible=true,Collapsed=false,Width=self.CardWidth or 290,X=0,Y=8},Panel)
    panel.Frame=create("Frame",{Name=options.Id or ("Panel"..tostring(#self.Panels+1)),Active=true,ClipsDescendants=true,
        Size=UDim2.fromOffset(panel.Width,100),BackgroundTransparency=self.Transparency,ZIndex=#self.Panels+2},self.Board)
    rounded(panel.Frame,2); self:_bind(panel.Frame,"BackgroundColor3","Surface"); self:_outline(panel.Frame)
    local header=create("Frame",{Name="CategoryHeader",Size=UDim2.new(1,0,0,HEADER)},panel.Frame); self:_bind(header,"BackgroundColor3","Header")
    local strip=create("Frame",{Size=UDim2.new(1,0,0,2)},header); self:_bind(strip,"BackgroundColor3","Accent")
    local handle=create("Frame",{Name="DragHandle",BackgroundTransparency=1,Active=true,Size=UDim2.new(1,-49,0,HEADER)},panel.Frame)
    local title=self:_text(handle,options.Title or "Category",15,true); title.Position=UDim2.fromOffset(10,1); title.Size=UDim2.new(1,-41,1,-1)
    panel.Count=self:_text(header,"0",10); panel.Count.TextXAlignment=Enum.TextXAlignment.Right
    panel.Count.Position=UDim2.new(1,-79,0,0); panel.Count.Size=UDim2.fromOffset(24,HEADER); self:_bind(panel.Count,"TextColor3","Muted")
    panel.Collapse=self:_button(panel.Frame,"−"); panel.Collapse.Position=UDim2.new(1,-48,0,5); panel.Collapse.Size=UDim2.fromOffset(20,23); panel.Collapse.BackgroundTransparency=1
    local close=self:_button(panel.Frame,"×"); close.Position=UDim2.new(1,-25,0,5); close.Size=UDim2.fromOffset(20,23); close.BackgroundTransparency=1
    panel.Body=create("Frame",{Name="Content",Position=UDim2.fromOffset(PADDING,HEADER+PADDING),BackgroundTransparency=1,Size=UDim2.new(1,-PADDING*2,0,1)},panel.Frame)
    self:_connect(panel.Collapse.Activated,function() panel:SetCollapsed(not panel.Collapsed) end)
    self:_connect(close.Activated,function() panel:SetVisible(false) end)
    self:_connect(panel.Frame.InputBegan,function() self:_focus(panel) end)
    self:_connect(handle.InputBegan,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton2 then panel:SetCollapsed(not panel.Collapsed); return end
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        self:_stopInteraction(); self:_focus(panel); self.AutoLayout=false; self:_status()
        self.Interaction={Kind="drag",Input=input,Panel=panel,X=panel.X,Y=panel.Y,
            Start=input.Position,Canvas=self.Board.CanvasPosition.Y}
        self.Board.ScrollingEnabled=false
    end)
    self.Panels[#self.Panels+1]=panel
    panel:_changed(); return panel
end
function Library:Create(options)
    options=options or {}
    local old=Environment.__FloatingWaterfallUI
    if type(old)=="table" and type(old.Destroy)=="function" then old:Destroy() end
    Environment.__FloatInputSerial=(tonumber(Environment.__FloatInputSerial) or 0)+1
    local self=setmetatable({Alive=true,Visible=true,Building=true,Version=Library.Version,Panels={},Modules={},ModuleIds={},Listeners={},Layers={},Connections={},Bindings={},Renderers={},TextBoxes={},Keybinds={},KeysDown={},
        PressEvents=setmetatable({},{__mode="k"}),ExclusiveKeys=options.ExclusiveKeys~=false,InputPriority=10000,ActionInputs={},ActionName="FLOAT_ExclusiveKeys_"..Environment.__FloatInputSerial,
        Columns=math.clamp(math.floor(finite(options.Columns,6)),1,8),Gap=math.clamp(finite(options.Gap,14),8,36),
        Theme=Themes[options.Theme] or Themes["水影蓝"],ThemeName=Themes[options.Theme] and options.Theme or "水影蓝",
        Transparency=0.12,AutoLayout=true,Front=20,HintsEnabled=true,MouseBinding="FLOAT_Waterfall_Mouse",
        DefaultHint="左键：切换模块   /   右键：展开设置   /   拖动分类标题移动   /   RightShift：显示与隐藏",
        ToggleKey=options.ToggleKey or Enum.KeyCode.RightShift},UI)
    self.ScreenGui=create("ScreenGui",{Name="FloatingWaterfallUI",ResetOnSpawn=false,IgnoreGuiInset=true,
        DisplayOrder=120,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    mount(self.ScreenGui)
    self.Board=create("ScrollingFrame",{Name="WindowCanvas",BackgroundTransparency=1,BorderSizePixel=0,
        Active=false,ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.fromOffset(0,0),
        CanvasPosition=Vector2.new(0,0),ScrollBarThickness=3,ScrollingEnabled=true,ClipsDescendants=true},self.ScreenGui)
    self:_bind(self.Board,"ScrollBarImageColor3","Accent")
    self.Toolbar=create("Frame",{Name="Toolbar",AnchorPoint=Vector2.new(0,1),Size=UDim2.fromOffset(620,38),BackgroundTransparency=0.12,ZIndex=10000},self.ScreenGui)
    rounded(self.Toolbar,2); self:_bind(self.Toolbar,"BackgroundColor3","Surface"); self:_outline(self.Toolbar)
    local title=self:_text(self.Toolbar,options.Title or "FLOAT / ClickGUI",13,true); title.Position=UDim2.fromOffset(10,3); title.Size=UDim2.new(1,-186,0,17); self:_bind(title,"TextColor3","Accent")
    self.Status=self:_text(self.Toolbar,"",10); self.Status.Position=UDim2.fromOffset(10,20); self.Status.Size=UDim2.new(1,-186,0,14); self:_bind(self.Status,"TextColor3","Muted")
    local arrange=self:_button(self.Toolbar,"排布"); arrange.Position=UDim2.new(1,-170,0,6); arrange.Size=UDim2.fromOffset(44,26)
    local restore=self:_button(self.Toolbar,"恢复"); restore.Position=UDim2.new(1,-122,0,6); restore.Size=UDim2.fromOffset(44,26)
    local hide=self:_button(self.Toolbar,"—"); hide.Position=UDim2.new(1,-74,0,6); hide.Size=UDim2.fromOffset(28,26)
    local close=self:_button(self.Toolbar,"×"); close.Position=UDim2.new(1,-42,0,6); close.Size=UDim2.fromOffset(28,26)
    self.Hint=self:_text(self.ScreenGui,self.DefaultHint,11); self.Hint.ZIndex=10000; self:_bind(self.Hint,"TextColor3","Muted")
    self:_connect(arrange.Activated,function() self:Reflow(true) end)
    self:_connect(restore.Activated,function() self:RestoreAll() end)
    self:_connect(hide.Activated,function() self:SetVisible(false) end)
    self:_connect(close.Activated,function() self:Destroy() end)
    self:_connect(Input.InputBegan,function(input,processed)
        self:_beginInput(input,processed,false)
    end)
    self:_connect(Input.InputChanged,function(input)
        local action=self.Interaction
        if not action then return end
        if action.Input.UserInputType==Enum.UserInputType.Touch then
            if input~=action.Input then return end
        elseif input.UserInputType~=Enum.UserInputType.MouseMovement then return end
        if action.Kind=="slider" then action.Update(input.Position.X)
        else
            local panel=action.Panel
            panel.X=math.clamp(action.X+input.Position.X-action.Start.X,8,math.max(8,self.Viewport.X-panel.Width-8))
            panel.Y=math.clamp(action.Y+input.Position.Y-action.Start.Y+self.Board.CanvasPosition.Y-action.Canvas,0,
                math.max(0,self.Board.CanvasPosition.Y+self.BoardHeight-HEADER))
            panel.Frame.Position=UDim2.fromOffset(panel.X,panel.Y); self:_canvasHeight()
        end
    end)
    self:_connect(Input.InputEnded,function(input)
        self:_endInput(input)
        local action=self.Interaction
        if action and (action.Input==input or action.Input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType==Enum.UserInputType.MouseButton1) then self:_stopInteraction() end
    end)
    self:_connect(Input.WindowFocusReleased,function() self.MenuPress=nil; self:_stopInteraction(); self:_releaseKeys(); self:_cancelCapture() end)
    local function cameraChanged()
        if self.CameraConnection then self.CameraConnection:Disconnect() end
        local camera=Workspace.CurrentCamera
        if camera then self.CameraConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(function() if self.Alive then self:Reflow(false) end end) end
        self:Reflow(false)
    end
    self:_connect(Workspace:GetPropertyChangedSignal("CurrentCamera"),cameraChanged)
    self:_connect(self.ScreenGui.Destroying,function() self:Destroy(true) end)
    Environment.__FloatingWaterfallUI=self
    self:_refreshActions(); self:_mouse(true); cameraChanged()
    return self
end
function UI:Finish()
    self.Building=false; self:Reflow(true)
    return self
end
return Library

end)()
local Visuals=(function()
-- FLOAT Visuals 1.3.0. Optional client visuals; importing this file changes nothing.
local Visuals={Version="1.3.0"}
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local Lighting=game:GetService("Lighting")
local Input=game:GetService("UserInputService")
local TextService=game:GetService("TextService")
local FONT=Enum.Font.SourceSans
local ORDER={"Watermark","ArrayList","Notifications","TargetHUD","Keystrokes","Crosshair","ESP","NameTags","Tracers","Chams","Breadcrumbs","RemoteView","Fullbright","Ambience","FOV"}
local DEFAULTS={
    Watermark={Label="FLOAT",Position=UDim2.fromOffset(16,70)},
    ArrayList={MaxRows=24,Position=UDim2.new(1,-16,0,70)},
    Notifications={Duration=3},
    TargetHUD={Position=UDim2.new(0.5,0,1,-48)},
    Keystrokes={ShowCPS=true,Position=UDim2.new(0,16,1,-16)},
    Crosshair={Size=7,Gap=4,Thickness=2,UseTheme=true,Color=Color3.fromRGB(69,139,246)},
    ESP={Style="Box",HealthBar=true,MaxDistance=1000,EnemiesOnly=true,UseTheme=true,Color=Color3.fromRGB(69,139,246)},
    NameTags={ShowDistance=true,ShowHealth=true,MaxDistance=1000,EnemiesOnly=true},
    Tracers={Origin="Bottom",MaxDistance=1000,EnemiesOnly=true,UseTheme=true,Color=Color3.fromRGB(69,139,246)},
    Chams={ThroughWalls=false,FillTransparency=0.7,MaxDistance=1000,EnemiesOnly=true,UseTheme=true,Color=Color3.fromRGB(69,139,246)},
    Breadcrumbs={Lifetime=5,Width=0.18,Offset=-2.5,MaxLength=100,Transparency=0.15,UseTheme=true,Color=Color3.fromRGB(69,139,246)},
    RemoteView={},
    Fullbright={Brightness=3},
    Ambience={ClockTime=14,Ambient=Color3.fromRGB(145,155,180),OutdoorAmbient=Color3.fromRGB(160,170,195),FogEnd=100000},
    FOV={Value=90},
}
local BOUNDS={MaxRows={1,32},Duration={0.5,10},Size={1,30},Gap={0,30},Thickness={1,5},MaxDistance={10,10000},
    FillTransparency={0,1},Brightness={0,10},ClockTime={0,24},FogEnd={1,1000000},Value={30,120},
    Lifetime={0.1,20},Width={0.02,2},Offset={-10,10},MaxLength={1,1000},Transparency={0,1}}
local attached=setmetatable({},{__mode="k"})
local Controller={}; Controller.__index=Controller
local function finite(value) return type(value)=="number" and value==value and math.abs(value)<math.huge end
local function destroy(object) if object then pcall(function() object:Destroy() end) end end
local function make(class, properties, parent)
    local object=Instance.new(class)
    if object:IsA("GuiObject") then object.BorderSizePixel=0; object.Active=false end
    for key,value in pairs(properties or {}) do object[key]=value end
    object.Parent=parent
    return object
end
local function frame(parent,w,h)
    return make("Frame",{Size=UDim2.fromOffset(w,h),BackgroundTransparency=0.2},parent)
end
local function text(parent,value,size,bold)
    return make("TextLabel",{BackgroundTransparency=1,Text=tostring(value or ""),TextSize=size or 13,
        Font=bold and Enum.Font.SourceSansBold or FONT,TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,RichText=false,Size=UDim2.fromScale(1,1)},parent)
end
local function boundedString(value,limit) return tostring(value or ""):sub(1,limit) end
local function validate(name,key,value)
    local original=DEFAULTS[name][key]
    assert(original~=nil,"Unknown visual option: "..name.."."..tostring(key))
    if key=="Position" then assert(typeof(value)=="UDim2","Position must be UDim2")
    elseif typeof(original)=="Color3" then assert(typeof(value)=="Color3","Color must be Color3")
    elseif type(original)=="boolean" then assert(type(value)=="boolean",key.." must be boolean")
    elseif type(original)=="number" then
        local bounds=BOUNDS[key]
        assert(finite(value) and (not bounds or value>=bounds[1] and value<=bounds[2]),key.." is out of range")
        if key=="MaxRows" then assert(value%1==0,"MaxRows must be an integer") end
    elseif type(original)=="string" then
        assert(type(value)=="string" and #value<=120,key.." must be a short string")
        if key=="Style" then assert(value=="Box" or value=="Corner","Style must be Box or Corner") end
        if key=="Origin" then assert(value=="Bottom" or value=="Center" or value=="Mouse","Unknown tracer origin") end
    end
    return value
end
local function targetData(target)
    if not target or typeof(target)~="Instance" then return nil end
    local model,name
    if target:IsA("Player") then model=target.Character; name=target.DisplayName or target.Name
    elseif target:IsA("Model") then model=target; name=target.Name
    elseif target:IsA("BasePart") and target.Parent and target.Parent:IsA("Model") then model=target.Parent; name=model.Name end
    if not model or not model.Parent then return nil end
    local humanoid=model:FindFirstChildOfClass("Humanoid")
    local root=model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
    return model,name or model.Name,humanoid,root
end
function Visuals:GetFeatures() return table.clone(ORDER) end
function Controller:_color(name)
    local options=self.Options[name]
    return options and options.Color and not options.UseTheme and options.Color or self.Palette.Accent
end
function Controller:_dispatch(callback)
    self.UI:Dispatch(function()
        if not self.Alive then return end
        local ok,reason=pcall(callback)
        if not ok then self.LastError=tostring(reason) end
    end)
end
function Controller:_hasEntities()
    return self.Enabled.ESP or self.Enabled.NameTags or self.Enabled.Tracers or self.Enabled.Chams
end
function Controller:_needsLayer()
    for _,name in ipairs({"Watermark","ArrayList","TargetHUD","Keystrokes","Crosshair","ESP","NameTags","Tracers"}) do
        if self.Enabled[name] then return true end
    end
    return self.Enabled.Notifications and #self.Notices>0
end
function Controller:_ensureRoot()
    if self.Layer or self.PendingRoot or not self:_needsLayer() then return end
    self.PendingRoot=true
    self:_dispatch(function()
        local ok,reason=pcall(function()
            if not self:_needsLayer() then return end
            self.Layer=self.UI:CreateLayer("FLOAT_Visuals")
            local watermark=frame(self.Layer,270,27)
            self.Watermark={Frame=watermark,Label=text(watermark,"FLOAT",14,true)}
            self.Watermark.Label.Position=UDim2.fromOffset(8,0); self.Watermark.Label.Size=UDim2.new(1,-16,1,0)
            self.ArrayFrame=frame(self.Layer,240,32*22); self.ArrayFrame.BackgroundTransparency=1; self.ArrayFrame.AnchorPoint=Vector2.new(1,0)
            self.ArrayRows={}
            for index=1,32 do
                local row=frame(self.ArrayFrame,100,22); row.AnchorPoint=Vector2.new(1,0); row.Position=UDim2.new(1,0,0,(index-1)*22); row.Visible=false
                local label=text(row,"",14); label.TextXAlignment=Enum.TextXAlignment.Right
                label.Position=UDim2.fromOffset(5,0); label.Size=UDim2.new(1,-13,1,0)
                local bar=frame(row,2,22); bar.Position=UDim2.new(1,-2,0,0); bar.BackgroundTransparency=0
                self.ArrayRows[index]={Frame=row,Label=label,Bar=bar}
            end
            self.NoticeRows={}
            for index=1,4 do
                local row=frame(self.Layer,260,52); row.AnchorPoint=Vector2.new(1,1); row.Position=UDim2.new(1,-16,1,-16-(index-1)*58); row.Visible=false
                local title=text(row,"",14,true); title.Position=UDim2.fromOffset(10,4); title.Size=UDim2.new(1,-20,0,20)
                local body=text(row,"",12); body.Position=UDim2.fromOffset(10,25); body.Size=UDim2.new(1,-20,0,20)
                local progress=frame(row,260,2); progress.Position=UDim2.new(0,0,1,-2); progress.BackgroundTransparency=0
                self.NoticeRows[index]={Frame=row,Title=title,Body=body,Progress=progress}
            end
            local target=frame(self.Layer,244,76); target.AnchorPoint=Vector2.new(0.5,1)
            local name=text(target,"未指定目标",15,true); name.Position=UDim2.fromOffset(12,8); name.Size=UDim2.new(1,-24,0,23)
            local health=text(target,"SetTarget(player / model)",12); health.Position=UDim2.fromOffset(12,34); health.Size=UDim2.new(1,-24,0,17)
            local back=frame(target,220,5); back.Position=UDim2.fromOffset(12,60); back.BackgroundTransparency=0
            local fill=frame(back,0,5); fill.BackgroundTransparency=0
            self.TargetHUD={Frame=target,Name=name,Health=health,Back=back,Fill=fill}
            local keys=frame(self.Layer,122,144); keys.AnchorPoint=Vector2.new(0,1); keys.BackgroundTransparency=1
            self.KeyFrames={}
            for _, item in ipairs({{"W",42,0,38,30},{"A",0,34,38,30},{"S",42,34,38,30},{"D",84,34,38,30},{"Space",0,68,122,26},{"LMB",0,98,59,26},{"RMB",63,98,59,26}}) do
                local key=frame(keys,item[4],item[5]); key.Position=UDim2.fromOffset(item[2],item[3])
                local label=text(key,item[1]=="Space" and "SPACE" or item[1],12,true); label.TextXAlignment=Enum.TextXAlignment.Center
                self.KeyFrames[item[1]]={Frame=key,Label=label}
            end
            self.KeysFrame=keys; self.CPSLabel=text(keys,"0 CPS",10); self.CPSLabel.Position=UDim2.fromOffset(0,127); self.CPSLabel.Size=UDim2.new(1,0,0,17); self.CPSLabel.TextXAlignment=Enum.TextXAlignment.Center
            self.CrosshairFrame=frame(self.Layer,0,0); self.CrosshairFrame.BackgroundTransparency=1; self.CrosshairFrame.Size=UDim2.fromScale(1,1)
            self.CrosshairLines={}; for index=1,4 do self.CrosshairLines[index]=frame(self.CrosshairFrame,1,1); self.CrosshairLines[index].BackgroundTransparency=0 end
            self.ListDirty=true
            self:_drawHUD()
        end)
        self.PendingRoot=false
        if not ok then
            self.LastError=tostring(reason)
            if self.Layer then self.UI:RemoveLayer(self.Layer); self.Layer=nil end
        end
    end)
end
function Controller:_drawArray()
    if not self.Enabled.ArrayList then return end
    if self.ListDirty then
        local list={}
        for _, module in ipairs(self.UI:GetModules()) do
            if module.Enabled then
                local name=boundedString(module.Name,80)
                local size=TextService:GetTextSize(name,14,FONT,Vector2.new(400,22))
                list[#list+1]={Name=name,Width=math.min(230,size.X+20),Id=module.Id}
            end
        end
        table.sort(list,function(a,b) return a.Width>b.Width or a.Width==b.Width and a.Id<b.Id end)
        self.SortedModules=list; self.ListDirty=false
    end
    for index,row in ipairs(self.ArrayRows) do
        local item=index<=self.Options.ArrayList.MaxRows and self.SortedModules[index]
        row.Frame.Visible=item~=nil and item~=false
        if item then
            row.Frame.Size=UDim2.fromOffset(item.Width,22); row.Frame.BackgroundColor3=self.Palette.Surface
            row.Label.Text=item.Name; row.Label.TextColor3=self.Palette.Accent; row.Bar.BackgroundColor3=self.Palette.Accent
        end
    end
end
function Controller:_drawHUD()
    if not self.Layer then return end
    self.Layer.Enabled=self:_needsLayer()
    local palette=self.Palette
    self.Watermark.Frame.Visible=self.Enabled.Watermark
    self.Watermark.Frame.Position=self.Options.Watermark.Position
    self.Watermark.Frame.BackgroundColor3=palette.Surface
    self.Watermark.Label.Text=string.format("%s  |  %d FPS  |  FLOAT",self.Options.Watermark.Label,self.FPS)
    self.Watermark.Label.TextColor3=palette.Accent
    self.ArrayFrame.Visible=self.Enabled.ArrayList; self.ArrayFrame.Position=self.Options.ArrayList.Position
    self:_drawArray()
    for index,row in ipairs(self.NoticeRows) do
        local notice=self.Enabled.Notifications and self.Notices[index]
        row.Frame.Visible=notice~=nil and notice~=false
        if notice then
            row.Frame.BackgroundColor3=palette.Surface; row.Title.Text=notice.Title; row.Title.TextColor3=palette.Text
            row.Body.Text=notice.Body; row.Body.TextColor3=palette.Muted; row.Progress.BackgroundColor3=notice.Color or palette.Accent
            row.Progress.Size=UDim2.new(math.clamp(1-(self.Time-notice.At)/notice.Duration,0,1),0,0,2)
        end
    end
    local target=self.TargetHUD; target.Frame.Visible=self.Enabled.TargetHUD; target.Frame.Position=self.Options.TargetHUD.Position
    target.Frame.BackgroundColor3=palette.Surface; target.Name.TextColor3=palette.Text; target.Health.TextColor3=palette.Muted
    target.Back.BackgroundColor3=palette.Line; target.Fill.BackgroundColor3=palette.Accent
    if self.Enabled.TargetHUD then
        local model,name,humanoid=targetData(self.Target)
        local health=humanoid and math.max(0,humanoid.Health) or 0
        local max=humanoid and math.max(1,humanoid.MaxHealth) or 1
        target.Name.Text=model and name or "未指定目标"
        target.Health.Text=humanoid and string.format("%d / %d HP",math.floor(health),math.floor(max)) or "SetTarget(player / model)"
        target.Fill.Size=UDim2.new(math.clamp(health/max,0,1),0,1,0)
    end
    self.KeysFrame.Visible=self.Enabled.Keystrokes; self.KeysFrame.Position=self.Options.Keystrokes.Position
    for key,item in pairs(self.KeyFrames) do
        item.Frame.BackgroundColor3=self.Down[key] and palette.Accent or palette.Surface
        item.Label.TextColor3=self.Down[key] and palette.On or palette.Text
    end
    self.CPSLabel.Visible=self.Options.Keystrokes.ShowCPS; self.CPSLabel.Text=tostring(#self.Clicks).." CPS"; self.CPSLabel.TextColor3=palette.Muted
    self.CrosshairFrame.Visible=self.Enabled.Crosshair
    local c=self.Options.Crosshair
    local geometry={{-c.Gap-c.Size,-c.Thickness/2,c.Size,c.Thickness},{c.Gap,-c.Thickness/2,c.Size,c.Thickness},
        {-c.Thickness/2,-c.Gap-c.Size,c.Thickness,c.Size},{-c.Thickness/2,c.Gap,c.Thickness,c.Size}}
    for index,line in ipairs(self.CrosshairLines) do
        local g=geometry[index]; line.Position=UDim2.new(0.5,g[1],0.5,g[2]); line.Size=UDim2.fromOffset(g[3],g[4]); line.BackgroundColor3=self:_color("Crosshair")
    end
end
function Controller:_lightingDesired()
    local desired={}
    if self.Enabled.Fullbright then
        desired.Brightness=self.Options.Fullbright.Brightness; desired.GlobalShadows=false
        desired.Ambient=Color3.fromRGB(255,255,255); desired.OutdoorAmbient=Color3.fromRGB(255,255,255); desired.ClockTime=14
    end
    if self.Enabled.Ambience then
        for _, key in ipairs({"Ambient","OutdoorAmbient","ClockTime","FogEnd"}) do desired[key]=self.Options.Ambience[key] end
    end
    return desired
end
function Controller:_refreshLighting()
    local desired=self:_lightingDesired()
    for property,record in pairs(self.LightingRecords) do
        if desired[property]==nil then
            record.Connection:Disconnect(); self.LightingRecords[property]=nil
            if Lighting[property]==record.Applied then pcall(function() Lighting[property]=record.Restore end) end
        end
    end
    for property,value in pairs(desired) do
        local record=self.LightingRecords[property]
        if not record then
            record={Restore=Lighting[property]}; self.LightingRecords[property]=record
            record.Connection=Lighting:GetPropertyChangedSignal(property):Connect(function()
                if not self.Alive or self.LightingRecords[property]~=record then return end
                local current=Lighting[property]
                if current~=record.Applied then
                    record.Restore=current
                    pcall(function() Lighting[property]=record.Applied end)
                end
            end)
        end
        record.Applied=value
        if Lighting[property]~=value then pcall(function() Lighting[property]=value end) end
    end
end
function Controller:_restoreCamera()
    local record=self.CameraRecord
    if not record then return end
    record.Connection:Disconnect(); self.CameraRecord=nil
    if record.Camera.FieldOfView==record.Applied then pcall(function() record.Camera.FieldOfView=record.Restore end) end
end
function Controller:_refreshFOV()
    local camera=Workspace.CurrentCamera
    if self.CameraRecord and (not self.Enabled.FOV or self.CameraRecord.Camera~=camera) then self:_restoreCamera() end
    if self.Enabled.FOV and camera then
        if not self.CameraRecord then
            local record={Camera=camera,Restore=camera.FieldOfView,Applied=self.Options.FOV.Value}
            self.CameraRecord=record
            record.Connection=camera:GetPropertyChangedSignal("FieldOfView"):Connect(function()
                if not self.Alive or self.CameraRecord~=record then return end
                if camera.FieldOfView~=record.Applied then record.Restore=camera.FieldOfView; camera.FieldOfView=record.Applied end
            end)
        end
        self.CameraRecord.Applied=self.Options.FOV.Value; camera.FieldOfView=self.Options.FOV.Value
    end
    if (self.Enabled.FOV or self.Enabled.RemoteView) and not self.CameraConnection then
        self.CameraConnection=Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() self:_refreshFOV(); self:_refreshView() end)
    elseif not self.Enabled.FOV and not self.Enabled.RemoteView and self.CameraConnection then self.CameraConnection:Disconnect(); self.CameraConnection=nil end
end
function Controller:_clearBreadcrumbs()
    local record=self.BreadcrumbRecord
    self.BreadcrumbRecord=nil
    if record then destroy(record.Trail); destroy(record.Left); destroy(record.Right) end
end
function Controller:ClearBreadcrumbs()
    assert(self.Alive,"Visual controller has been destroyed")
    if self.BreadcrumbRecord and self.BreadcrumbRecord.Trail then self.BreadcrumbRecord.Trail:Clear() end
    return self
end
function Controller:_refreshBreadcrumbs()
    local player=Players.LocalPlayer
    local character=player and player.Character
    local root=character and character.Parent and character:FindFirstChild("HumanoidRootPart")
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health<=0 then root=nil end
    if not self.Enabled.Breadcrumbs or not root then self:_clearBreadcrumbs(); return end
    if self.BreadcrumbRecord and self.BreadcrumbRecord.Root~=root then self:_clearBreadcrumbs() end
    if self.BreadcrumbRecord and self.BreadcrumbRecord.Trail and
        (self.BreadcrumbRecord.Trail.Parent~=root or self.BreadcrumbRecord.Left.Parent~=root or self.BreadcrumbRecord.Right.Parent~=root) then self:_clearBreadcrumbs() end
    local record=self.BreadcrumbRecord
    if not record then
        record={Root=root,Pending=true}; self.BreadcrumbRecord=record
        self:_dispatch(function()
            if not self.Enabled.Breadcrumbs or self.BreadcrumbRecord~=record or not root.Parent then return end
            local ok,reason=pcall(function()
                record.Left=make("Attachment",{Name="FLOAT_TrailLeft"},root)
                record.Right=make("Attachment",{Name="FLOAT_TrailRight"},root)
                record.Trail=make("Trail",{Name="FLOAT_Breadcrumbs",Attachment0=record.Left,Attachment1=record.Right,
                    FaceCamera=true,LightEmission=0.8,MinLength=0.05,Enabled=false},root)
                record.Pending=false
                self:_refreshBreadcrumbs()
            end)
            if not ok then self.LastError=tostring(reason); if self.BreadcrumbRecord==record then self:_clearBreadcrumbs() end end
        end)
        return
    end
    if not record.Trail then return end
    local options=self.Options.Breadcrumbs
    local color=self:_color("Breadcrumbs")
    if record.Options~=options or record.Color~=color then
        record.Left.Position=Vector3.new(-options.Width/2,options.Offset,0)
        record.Right.Position=Vector3.new(options.Width/2,options.Offset,0)
        record.Trail.Lifetime=options.Lifetime; record.Trail.MaxLength=options.MaxLength
        record.Trail.Color=ColorSequence.new(color)
        record.Trail.Transparency=NumberSequence.new(options.Transparency,1)
        record.Trail.WidthScale=NumberSequence.new(1,0)
        record.Trail.Enabled=true; record.Options=options; record.Color=color
    end
end
local function subjectAlive(subject)
    return typeof(subject)=="Instance" and subject.Parent~=nil
end
function Controller:_restoreView()
    local record=self.ViewRecord
    if not record then return end
    self.ViewRecord=nil
    for _,connection in ipairs(record.Connections) do connection:Disconnect() end
    for _,key in ipairs({"CameraType","CameraSubject"}) do
        if record.Camera[key]==record.Applied[key] then
            local value=record.Restore[key]
            if key=="CameraSubject" and not subjectAlive(value) then
                local player=Players.LocalPlayer
                value=player and player.Character and (player.Character:FindFirstChildOfClass("Humanoid") or player.Character:FindFirstChild("HumanoidRootPart"))
            end
            pcall(function() record.Camera[key]=value end)
        end
    end
end
function Controller:_refreshView()
    local camera=Workspace.CurrentCamera
    if self.ViewTarget and self.ViewTarget:IsA("Player") and not table.find(Players:GetPlayers(),self.ViewTarget) then
        self.ViewTarget=nil
        if self.ViewLabel then self.ViewLabel:Set("No view target") end
    end
    local model,_,humanoid,root=targetData(self.ViewTarget)
    local subject=model and (humanoid or root)
    if self.ViewTarget and self.ViewTarget:IsA("BasePart") then subject=self.ViewTarget end
    if humanoid and humanoid.Health<=0 then subject=nil end
    if not subjectAlive(subject) then subject=nil end
    if self.ViewRecord and (not self.Enabled.RemoteView or not camera or not subject or self.ViewRecord.Camera~=camera) then self:_restoreView() end
    if self.Enabled.RemoteView and camera and subject then
        local record=self.ViewRecord
        if not record then
            record={Camera=camera,Restore={CameraType=camera.CameraType,CameraSubject=camera.CameraSubject},
                Applied={},Connections={},Applying=false}
            self.ViewRecord=record
            for _,key in ipairs({"CameraType","CameraSubject"}) do
                record.Connections[#record.Connections+1]=camera:GetPropertyChangedSignal(key):Connect(function()
                    if not self.Alive or self.ViewRecord~=record or record.Applying then return end
                    if camera[key]~=record.Applied[key] then
                        record.Restore[key]=camera[key]; record.Applying=true
                        pcall(function() camera[key]=record.Applied[key] end)
                        record.Applying=false
                    end
                end)
            end
        end
        record.Applied.CameraSubject=subject; record.Applied.CameraType=Enum.CameraType.Custom
        record.Applying=true
        pcall(function() camera.CameraType=record.Applied.CameraType; camera.CameraSubject=subject end)
        record.Applying=false
    end
end
function Controller:SetViewTarget(target)
    assert(self.Alive,"Visual controller has been destroyed")
    assert(target==nil or typeof(target)=="Instance" and (target:IsA("Player") or target:IsA("Model") or target:IsA("BasePart")),"View target must be a Player, Model, BasePart or nil")
    self.ViewTarget=target
    if self.ViewLabel then self.ViewLabel:Set(target and (target:IsA("Player") and target.DisplayName or target.Name) or "No view target") end
    self:_refreshView()
    return self
end
function Controller:GetViewTarget() return self.ViewTarget end
function Controller:CycleViewTarget(direction)
    assert(self.Alive and (direction==nil or direction==1 or direction==-1),"Direction must be 1 or -1")
    local candidates={}
    for _,player in ipairs(Players:GetPlayers()) do
        local model,_,humanoid,root=targetData(player)
        if player~=Players.LocalPlayer and model and (humanoid or root) and (not humanoid or humanoid.Health>0) then candidates[#candidates+1]=player end
    end
    table.sort(candidates,function(a,b) return a.Name<b.Name end)
    if #candidates==0 then self:SetViewTarget(nil); return nil end
    local index=table.find(candidates,self.ViewTarget)
    index=index and (index-1+(direction or 1))%#candidates+1 or (direction==-1 and #candidates or 1)
    self:SetViewTarget(candidates[index])
    return candidates[index]
end
function Controller:_allowed(player,name,distance)
    if not self.Enabled[name] then return false end
    local options=self.Options[name]
    local localPlayer=Players.LocalPlayer
    if options.EnemiesOnly and localPlayer and localPlayer.Team~=nil and player.Team==localPlayer.Team and not player.Neutral then return false end
    return distance<=options.MaxDistance
end
function Controller:_dropEntity(player)
    local record=self.Entities[player]
    if not record then return end
    destroy(record.Group); destroy(record.Highlight); self.Entities[player]=nil
end
function Controller:_clearEntities()
    for player in pairs(self.Entities) do self:_dropEntity(player) end
end
function Controller:_ensureEntity(record)
    if record.Group or record.Pending or not self.Layer then return end
    record.Pending=true
    self:_dispatch(function()
        local ok,reason=pcall(function()
            if self.Entities[record.Player]~=record or not self:_needsLayer() then return end
            local group=frame(self.Layer,0,0); group.BackgroundTransparency=1; group.Size=UDim2.fromScale(1,1)
            record.Group=group; record.Lines={}
            for index=1,8 do record.Lines[index]=frame(group,1,1); record.Lines[index].BackgroundTransparency=0; record.Lines[index].Visible=false end
            record.Name=text(group,"",13,true); record.Name.AnchorPoint=Vector2.new(0.5,1); record.Name.Size=UDim2.fromOffset(240,19); record.Name.TextXAlignment=Enum.TextXAlignment.Center; record.Name.Visible=false
            record.HealthBack=frame(group,3,1); record.HealthBack.BackgroundColor3=Color3.fromRGB(20,20,20); record.HealthBack.BackgroundTransparency=0; record.HealthBack.Visible=false
            record.HealthFill=frame(record.HealthBack,3,1); record.HealthFill.AnchorPoint=Vector2.new(0,1); record.HealthFill.Position=UDim2.fromScale(0,1); record.HealthFill.BackgroundTransparency=0
            record.Tracer=frame(group,1,1); record.Tracer.AnchorPoint=Vector2.new(0.5,0.5); record.Tracer.BackgroundTransparency=0; record.Tracer.Visible=false
        end)
        record.Pending=false; if not ok then self.LastError=tostring(reason) end
    end)
end
function Controller:_reconcile()
    if not self:_hasEntities() then self:_clearEntities(); return end
    local live={}; local count=0
    for _, player in ipairs(Players:GetPlayers()) do
        if player~=Players.LocalPlayer and count<self.MaxEntities then
            live[player]=true; count+=1
            if not self.Entities[player] then self.Entities[player]={Player=player} end
            if self:_needsLayer() then self:_ensureEntity(self.Entities[player]) end
        end
    end
    for player in pairs(self.Entities) do if not live[player] then self:_dropEntity(player) end end
end
function Controller:_highlight(record,model,visible)
    if record.Highlight and record.Highlight.Adornee~=model then destroy(record.Highlight); record.Highlight=nil end
    if not visible then if record.Highlight then record.Highlight.Enabled=false end; return end
    if not record.Highlight and not record.PendingHighlight then
        record.PendingHighlight=true
        self:_dispatch(function()
            local ok,reason=pcall(function()
                if self.Entities[record.Player]~=record or not self.Enabled.Chams or record.Player.Character~=model then return end
                record.Highlight=make("Highlight",{Name="FLOAT_Chams",Adornee=model,Enabled=true,
                    FillColor=self:_color("Chams"),OutlineColor=self:_color("Chams"),
                    FillTransparency=self.Options.Chams.FillTransparency,OutlineTransparency=0,
                    DepthMode=self.Options.Chams.ThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded},model)
            end)
            record.PendingHighlight=false; if not ok then self.LastError=tostring(reason) end
        end)
    end
    if record.Highlight then
        record.Highlight.Enabled=true; record.Highlight.FillColor=self:_color("Chams"); record.Highlight.OutlineColor=self:_color("Chams")
        record.Highlight.FillTransparency=self.Options.Chams.FillTransparency; record.Highlight.OutlineTransparency=0
        record.Highlight.DepthMode=self.Options.Chams.ThroughWalls and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
    end
end
local function projectedBounds(camera,model)
    local ok,cf,size=pcall(function() return model:GetBoundingBox() end)
    if not ok then return nil end
    local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
    for _,x in ipairs({-0.5,0.5}) do for _,y in ipairs({-0.5,0.5}) do for _,z in ipairs({-0.5,0.5}) do
        local point=camera:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(size.X*x,size.Y*y,size.Z*z)))
        if point.Z<=0.1 then return nil end
        minX,minY,maxX,maxY=math.min(minX,point.X),math.min(minY,point.Y),math.max(maxX,point.X),math.max(maxY,point.Y)
    end end end
    local viewport=camera.ViewportSize
    if maxX<0 or maxY<0 or minX>viewport.X or minY>viewport.Y then return nil end
    minX,minY,maxX,maxY=math.max(4,minX),math.max(22,minY),math.min(viewport.X-4,maxX),math.min(viewport.Y-4,maxY)
    if maxX-minX<2 or maxY-minY<2 then return nil end
    return minX,minY,maxX-minX,maxY-minY
end
function Controller:_drawEntities()
    local camera=Workspace.CurrentCamera
    if not camera then return end
    for _, record in pairs(self.Entities) do
        if record.Group then record.Group.Visible=false end
        local model,name,humanoid,root=targetData(record.Player)
        local valid=model and root and (not humanoid or humanoid.Health>0)
        local distance=valid and (root.Position-camera.CFrame.Position).Magnitude or math.huge
        self:_highlight(record,model,valid and self:_allowed(record.Player,"Chams",distance))
        local box=valid and self:_allowed(record.Player,"ESP",distance)
        local tags=valid and self:_allowed(record.Player,"NameTags",distance)
        local traces=valid and self:_allowed(record.Player,"Tracers",distance)
        if record.Group and (box or tags or traces) then
            local x,y,w,h=projectedBounds(camera,model)
            if x then
                record.Group.Visible=true
                local segments
                if self.Options.ESP.Style=="Corner" then
                    local c=math.min(w,h)*0.25
                    segments={{x,y,c,1},{x,y,1,c},{x+w-c,y,c,1},{x+w-1,y,1,c},{x,y+h-1,c,1},{x,y+h-c,1,c},{x+w-c,y+h-1,c,1},{x+w-1,y+h-c,1,c}}
                else segments={{x,y,w,1},{x,y+h-1,w,1},{x,y,1,h},{x+w-1,y,1,h}} end
                for index,line in ipairs(record.Lines) do
                    local s=box and segments[index]; line.Visible=s~=nil and s~=false
                    if s then line.Position=UDim2.fromOffset(s[1],s[2]); line.Size=UDim2.fromOffset(s[3],s[4]); line.BackgroundColor3=self:_color("ESP") end
                end
                record.Name.Visible=tags
                if tags then
                    local suffix=self.Options.NameTags.ShowDistance and string.format(" [%d studs]",math.floor(distance)) or ""
                    if self.Options.NameTags.ShowHealth and humanoid then suffix..=string.format(" %dHP",math.floor(math.max(0,humanoid.Health))) end
                    record.Name.Text=boundedString(name,80)..suffix; record.Name.Position=UDim2.fromOffset(math.clamp(x+w/2,120,math.max(120,camera.ViewportSize.X-120)),y-2); record.Name.TextColor3=self.Palette.Text
                end
                record.HealthBack.Visible=box and self.Options.ESP.HealthBar and humanoid~=nil
                if record.HealthBack.Visible then
                    local ratio=math.clamp(humanoid.Health/math.max(1,humanoid.MaxHealth),0,1)
                    record.HealthBack.Position=UDim2.fromOffset(x-4,y); record.HealthBack.Size=UDim2.fromOffset(3,h)
                    record.HealthFill.Size=UDim2.new(1,0,ratio,0); record.HealthFill.BackgroundColor3=Color3.fromRGB(math.floor(255*(1-ratio)),math.floor(225*ratio),65)
                end
                record.Tracer.Visible=traces
                if traces then
                    local viewport=camera.ViewportSize
                    local start=self.Options.Tracers.Origin=="Mouse" and Input:GetMouseLocation() or Vector2.new(viewport.X/2,self.Options.Tracers.Origin=="Center" and viewport.Y/2 or viewport.Y)
                    local dx,dy=x+w/2-start.X,y+h-start.Y
                    record.Tracer.Position=UDim2.fromOffset(start.X+dx/2,start.Y+dy/2); record.Tracer.Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),1)
                    record.Tracer.Rotation=math.deg(math.atan2(dy,dx)); record.Tracer.BackgroundColor3=self:_color("Tracers")
                end
            end
        end
    end
end
function Controller:_needsLoop()
    return self.Enabled.Watermark or self.Enabled.ArrayList or self.Enabled.TargetHUD or self.Enabled.Keystrokes or self.Enabled.Crosshair
        or self.Enabled.Breadcrumbs or self.Enabled.RemoteView or self:_hasEntities() or self.Enabled.Notifications and #self.Notices>0
end
function Controller:_loop()
    if self:_needsLoop() and not self.RenderConnection then
        self.RenderConnection=Run.RenderStepped:Connect(function(delta)
            if not self.Alive then return end
            local ok,reason=pcall(function() self:_step(delta) end)
            if not ok then self.LastError=tostring(reason) end
        end)
    elseif not self:_needsLoop() and self.RenderConnection then self.RenderConnection:Disconnect(); self.RenderConnection=nil end
end
function Controller:_step(delta)
    delta=finite(delta) and math.max(0,delta) or 1/60
    self.Time+=delta; self.SampleTime+=delta; self.Frames+=1
    if self.SampleTime>=0.25 then self.FPS=math.floor(self.Frames/self.SampleTime+0.5); self.SampleTime=0; self.Frames=0 end
    for index=#self.Notices,1,-1 do if self.Time-self.Notices[index].At>=self.Notices[index].Duration then table.remove(self.Notices,index) end end
    for index=#self.Clicks,1,-1 do if self.Time-self.Clicks[index]>1 then table.remove(self.Clicks,index) end end
    self.HUDTimer+=delta; self.EntityTimer+=delta; self.RosterTimer+=delta
    if self.HUDTimer>=0.05 then self.HUDTimer=0; self:_drawHUD() end
    if self:_hasEntities() then
        if self.RosterTimer>=0.5 then self.RosterTimer=0; self:_reconcile() end
    end
    if self.EntityTimer>=0.05 then
        self.EntityTimer=0
        if self:_hasEntities() then self:_drawEntities() end
        if self.Enabled.Breadcrumbs then self:_refreshBreadcrumbs() end
        if self.Enabled.RemoteView then self:_refreshView() end
    end
    self:_loop()
end
function Controller:_input(enabled)
    if enabled and #self.InputConnections==0 then
        local function name(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 then return "LMB" end
            if input.UserInputType==Enum.UserInputType.MouseButton2 then return "RMB" end
            local key=input.KeyCode and input.KeyCode.Name
            if key=="W" or key=="A" or key=="S" or key=="D" or key=="Space" then return key end
        end
        self.InputConnections={Input.InputBegan:Connect(function(input)
            if Input:GetFocusedTextBox() then return end
            local key=name(input)
            if key then self.Down[key]=true; if key=="LMB" and #self.Clicks<100 then self.Clicks[#self.Clicks+1]=self.Time end end
        end),Input.InputEnded:Connect(function(input) local key=name(input); if key then self.Down[key]=nil end end),
            Input.WindowFocusReleased:Connect(function() self.Down={} end)}
    elseif not enabled then
        for _, connection in ipairs(self.InputConnections) do connection:Disconnect() end
        self.InputConnections={}; self.Down={}; self.Clicks={}
    end
end
function Controller:_sync()
    self:_ensureRoot(); self:_refreshLighting(); self:_refreshFOV(); self:_refreshView(); self:_refreshBreadcrumbs(); self:_input(self.Enabled.Keystrokes)
    if not self:_hasEntities() then self:_clearEntities() else self:_reconcile() end
    if not self.Enabled.Chams then for _,record in pairs(self.Entities) do destroy(record.Highlight); record.Highlight=nil end end
    self.ListDirty=true; self:_drawHUD(); self:_loop()
end
function Controller:IsEnabled(name)
    assert(DEFAULTS[name],"Unknown visual feature: "..tostring(name))
    return self.Alive and self.Enabled[name] or false
end
function Controller:SetEnabled(name,value)
    assert(self.Alive,"Visual controller has been destroyed")
    assert(DEFAULTS[name] and type(value)=="boolean","SetEnabled expects a known feature and boolean")
    if self.Enabled[name]==value then return self end
    self.Enabled[name]=value; self.LastError=nil
    if name=="Notifications" and not value then self.Notices={} end
    if self.Controls[name] then self.Controls[name]:Set(value,true) end
    self:_sync()
    return self
end
function Controller:Configure(name,values)
    assert(self.Alive and DEFAULTS[name] and type(values)=="table","Configure expects a known feature and options table")
    local nextOptions=table.clone(self.Options[name])
    for key,value in pairs(values) do nextOptions[key]=validate(name,key,value) end
    if values.Color and nextOptions.UseTheme~=nil and values.UseTheme==nil then nextOptions.UseTheme=false end
    self.Options[name]=nextOptions
    self.LastError=nil
    self:_sync()
    return self
end
function Controller:GetState()
    local enabled,options={},{}
    for _,name in ipairs(ORDER) do enabled[name]=self.Enabled[name]; options[name]=table.clone(self.Options[name]) end
    return {Enabled=enabled,Options=options,MaxEntities=self.MaxEntities,LastError=self.LastError}
end
function Controller:SetTarget(target)
    assert(self.Alive,"Visual controller has been destroyed")
    assert(target==nil or typeof(target)=="Instance" and (target:IsA("Player") or target:IsA("Model") or target:IsA("BasePart")),"Target must be a Player, Model, BasePart or nil")
    self.Target=target; return self
end
function Controller:Notify(title,body,options)
    if not self.Alive or not self.Enabled.Notifications then return false end
    options=options or {}
    local duration=options.Duration or self.Options.Notifications.Duration
    assert(finite(duration) and duration>=0.5 and duration<=10,"Notification duration must be 0.5–10 seconds")
    assert(options.Color==nil or typeof(options.Color)=="Color3","Notification color must be Color3")
    table.insert(self.Notices,1,{Title=boundedString(title,120),Body=boundedString(body,240),Duration=duration,At=self.Time,Color=options.Color})
    while #self.Notices>4 do table.remove(self.Notices) end
    self:_ensureRoot(); self:_drawHUD(); self:_loop()
    return true
end
function Controller:Destroy()
    if not self.Alive then return end
    self.Alive=false
    for _,connection in ipairs(self.Connections) do connection:Disconnect() end
    if self.RenderConnection then self.RenderConnection:Disconnect(); self.RenderConnection=nil end
    self:_input(false)
    for _,name in ipairs(ORDER) do self.Enabled[name]=false; if self.UI.Alive and self.Controls[name] then self.Controls[name]:Set(false,true) end end
    self:_refreshLighting(); self:_restoreCamera(); self:_restoreView(); self:_clearBreadcrumbs()
    if self.CameraConnection then self.CameraConnection:Disconnect(); self.CameraConnection=nil end
    self:_clearEntities()
    if self.Layer then self.UI:RemoveLayer(self.Layer); self.Layer=nil end
    if attached[self.UI]==self then attached[self.UI]=nil end
    self.Notices={}; self.Connections={}; self.Target=nil; self.ViewTarget=nil
end
function Visuals:Attach(ui,options)
    assert(type(ui)=="table" and ui.Alive and type(ui.On)=="function" and type(ui.CreateLayer)=="function" and type(ui.Dispatch)=="function","FLOAT UI 1.2+ required")
    if attached[ui] and attached[ui].Alive then return attached[ui] end
    options=options or {}
    local max=options.MaxEntities or 48
    assert(finite(max) and max%1==0 and max>=1 and max<=128,"MaxEntities must be an integer from 1 to 128")
    local self=setmetatable({UI=ui,Alive=true,Enabled={},Options={},Connections={},InputConnections={},Controls={},Entities={},LightingRecords={},
        Notices={},Down={},Clicks={},Time=0,Frames=0,FPS=0,SampleTime=0,HUDTimer=0,EntityTimer=0,RosterTimer=0,MaxEntities=max,ListDirty=true,SortedModules={}},Controller)
    for _,name in ipairs(ORDER) do self.Enabled[name]=false; self.Options[name]=table.clone(DEFAULTS[name]) end
    for name,values in pairs(options.Options or {}) do
        assert(DEFAULTS[name] and type(values)=="table","Unknown initial visual options")
        for key,value in pairs(values) do self.Options[name][key]=validate(name,key,value) end
        if values.Color and self.Options[name].UseTheme~=nil and values.UseTheme==nil then self.Options[name].UseTheme=false end
    end
    for name,value in pairs(options.Enabled or {}) do assert(DEFAULTS[name] and type(value)=="boolean","Unknown enabled visual feature") end
    local _,palette=ui:GetTheme(); self.Palette=palette
    self.Connections={ui:On("Destroying",function() self:Destroy() end),ui:On("ModuleChanged",function(module,value)
        self.ListDirty=true
        if self.Enabled.Notifications then self:Notify(module.Name,value and "Enabled" or "Disabled") end
    end),ui:On("ModuleRegistered",function() self.ListDirty=true end),ui:On("ThemeChanged",function(_,colors)
        self.Palette=colors; self.ListDirty=true; self:_drawHUD()
        if self.Enabled.Breadcrumbs then self:_refreshBreadcrumbs() end
    end)}
    attached[ui]=self
    for name,value in pairs(options.Enabled or {}) do if value then self:SetEnabled(name,true) end end
    return self
end
function Controller:CreateControls(panel,options)
    assert(self.Alive and type(panel)=="table" and type(panel.AddModule)=="function","CreateControls requires a FLOAT panel")
    assert(next(self.Controls)==nil,"Controls already created for this controller")
    local prefix=options and options.Prefix or "visuals"
    for _,name in ipairs(ORDER) do assert(not self.UI:GetModule(prefix.."/"..name),"Visual control Id already exists: "..prefix.."/"..name) end
    local function slider(module,name,key,min,max,step)
        module:AddSlider({Text=key,Min=min,Max=max,Step=step or 1,Default=self.Options[name][key],Callback=function(value) if self.Alive then self:Configure(name,{[key]=value}) end end})
    end
    local function toggle(module,name,key)
        module:AddToggle({Text=key,Default=self.Options[name][key],Callback=function(value) if self.Alive then self:Configure(name,{[key]=value}) end end})
    end
    for _,name in ipairs(ORDER) do
        local module=panel:AddModule({Id=prefix.."/"..name,Text=name,Default=self.Enabled[name],Callback=function(value) if self.Alive then self:SetEnabled(name,value) end end})
        self.Controls[name]=module
        if name=="Watermark" then module:AddTextBox({Text="Label",Default=self.Options[name].Label,Callback=function(value) if self.Alive then self:Configure(name,{Label=value:sub(1,120)}) end end})
        elseif name=="ArrayList" then slider(module,name,"MaxRows",1,32)
        elseif name=="Notifications" then slider(module,name,"Duration",0.5,10,0.5)
        elseif name=="Keystrokes" then toggle(module,name,"ShowCPS")
        elseif name=="Crosshair" then slider(module,name,"Size",1,30); slider(module,name,"Gap",0,30); slider(module,name,"Thickness",1,5)
        elseif name=="ESP" then
            module:AddDropdown({Text="Style",Values={"Box","Corner"},Default=self.Options[name].Style,Callback=function(value) if self.Alive then self:Configure(name,{Style=value}) end end})
            toggle(module,name,"HealthBar")
        elseif name=="NameTags" then toggle(module,name,"ShowDistance"); toggle(module,name,"ShowHealth")
        elseif name=="Tracers" then module:AddDropdown({Text="Origin",Values={"Bottom","Center","Mouse"},Default=self.Options[name].Origin,Callback=function(value) if self.Alive then self:Configure(name,{Origin=value}) end end})
        elseif name=="Chams" then toggle(module,name,"ThroughWalls"); slider(module,name,"FillTransparency",0,1,0.05)
        elseif name=="Breadcrumbs" then
            slider(module,name,"Lifetime",0.1,20,0.1); slider(module,name,"Width",0.02,2,0.02)
            slider(module,name,"MaxLength",1,1000); slider(module,name,"Transparency",0,1,0.05)
            module:AddButton({Text="Clear trail",Callback=function() if self.Alive then self:ClearBreadcrumbs() end end})
        elseif name=="RemoteView" then
            self.ViewLabel=module:AddLabel("No view target")
            module:AddButton({Text="Next player",Callback=function() if self.Alive then self:CycleViewTarget(1) end end})
            module:AddButton({Text="Previous player",Callback=function() if self.Alive then self:CycleViewTarget(-1) end end})
            module:AddButton({Text="Local view",Callback=function() if self.Alive then self:SetViewTarget(nil) end end})
        elseif name=="Fullbright" then slider(module,name,"Brightness",0,10,0.1)
        elseif name=="Ambience" then slider(module,name,"ClockTime",0,24,0.25)
        elseif name=="FOV" then slider(module,name,"Value",30,120) end
        if self.Options[name].MaxDistance then slider(module,name,"MaxDistance",10,10000,10); toggle(module,name,"EnemiesOnly") end
    end
    return self.Controls
end
return Visuals

end)()
local ui=Library:Create({Title="FLOAT / Optional Visuals",Columns=3,Theme="水影蓝"})
local render=ui:CreatePanel({Id="visuals",Title="Render"})
local visuals=Visuals:Attach(ui)
visuals:CreateControls(render)
local client=ui:CreatePanel({Id="client",Title="Client"})
client:AddModule({Id="demo-feature",Text="ExampleModule",Description="仅供展示模块列表，无游戏逻辑"})
local help=client:AddModule({Id="visual-help",Text="Visuals help"})
help:AddLabel("视觉扩展默认全部关闭。左键选择开启，右键设置参数。")
help:AddButton({Text="Send test notification",Callback=function()
    visuals:Notify("FLOAT","Only shown when Notifications is enabled")
end})
help:AddButton({Text="TargetHUD: local player",Callback=function() visuals:SetTarget(game:GetService("Players").LocalPlayer) end})
help:AddButton({Text="RemoteView: next player",Callback=function() visuals:CycleViewTarget(1) end})
help:AddLabel("RemoteView 右键设置可切换观察玩家；Breadcrumbs 显示自己的移动轨迹。")
help:SetExpanded(true)
local settings=ui:CreatePanel({Id="settings",Title="Interface"})
settings:AddDropdown({Text="Theme",Values={"水影蓝","紫罗兰","石墨","雾白"},Callback=function(value) ui:SetTheme(value) end})
settings:AddButton({Text="Unload visual extension",Callback=function() visuals:Destroy() end})
ui:Finish()
return {UI=ui,Visuals=visuals}
