-- FLOAT · 水影风格 ClickGUI · 多悬浮窗瀑布布局 · 原生 Luau
local Library = (function()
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
-- Category/module names demonstrate a ClickGUI; callbacks here only edit UI.
local ui=Library:Create({Title="FLOAT / ClickGUI",Columns=6,Gap=14,Theme="水影蓝"})

local combat=ui:CreatePanel({Id="combat",Title="Combat"})
local aura=combat:AddModule({Text="KillAura",Description="战斗分类 · 模块行与参数展开示例"})
aura:AddDropdown({Text="Target mode",Values={"Single","Switch","Multi"},Default="Switch"})
aura:AddSlider({Text="Range",Min=1,Max=6,Step=0.1,Default=3.2,Format="%.1f"})
aura:AddToggle({Text="Rotation",Default=true})
local clicker=combat:AddModule({Text="AutoClicker"})
clicker:AddSlider({Text="CPS",Min=1,Max=20,Default=12})
clicker:AddToggle({Text="Only on target",Default=true})
local velocity=combat:AddModule({Text="Velocity"})
velocity:AddSlider({Text="Horizontal",Min=0,Max=100,Default=100,Format="%d%%"})
combat:AddModule({Text="Criticals"})
combat:AddModule({Text="Reach"})
combat:AddModule({Text="AimAssist"})

local movement=ui:CreatePanel({Id="movement",Title="Movement"})
local fly=movement:AddModule({Text="Fly"})
fly:AddDropdown({Text="Mode",Values={"Vanilla","Smooth","Custom"},Default="Vanilla"})
fly:AddSlider({Text="Speed",Min=1,Max=10,Step=0.1,Default=1,Format="%.1f"})
local speed=movement:AddModule({Text="Speed"})
speed:AddDropdown({Text="Mode",Values={"Vanilla","Strafe","Custom"},Default="Strafe"})
speed:AddSlider({Text="Multiplier",Min=1,Max=5,Step=0.1,Default=1,Format="%.1f"})
movement:AddModule({Text="Sprint"})
movement:AddModule({Text="Step"})
movement:AddModule({Text="InventoryMove"})
movement:AddModule({Text="NoSlow"})
movement:AddModule({Text="AutoJump"})

local player=ui:CreatePanel({Id="player",Title="Player"})
player:AddModule({Text="AutoTool"})
local place=player:AddModule({Text="FastPlace"})
place:AddSlider({Text="Delay",Min=0,Max=10,Default=4})
player:AddModule({Text="AutoArmor"})
player:AddModule({Text="ChestStealer"})
player:AddModule({Text="InventoryCleaner"})

local render=ui:CreatePanel({Id="render",Title="Render"})
local esp=render:AddModule({Text="ESP"})
esp:AddDropdown({Text="Style",Values={"Box","Outline","Corner"},Default="Box"})
esp:AddToggle({Text="Names",Default=true})
esp:AddToggle({Text="Health",Default=true})
render:AddModule({Text="Fullbright"})
render:AddModule({Text="Tracers"})
local hud=render:AddModule({Text="HUD",Default=true,Callback=function(value) ui.Status.Visible=value end})
hud:AddToggle({Text="Show hints",Default=true,Callback=function(value) ui.HintsEnabled=value; ui.Hint.Visible=value and ui.Visible end})
render:AddModule({Text="Animations"})
local interface=render:AddModule({Text="ClickGUI",Default=true,Description="界面设置 · 左键切换展示状态，右键展开设置"})
interface:AddDropdown({Text="Theme",Values={"水影蓝","紫罗兰","石墨","雾白"},Default="水影蓝",Callback=function(value) ui:SetTheme(value) end})
interface:AddSlider({Text="Opacity",Min=55,Max=100,Default=88,Format="%d%%",Callback=function(value) ui:SetTransparency(1-value/100) end})
interface:AddSlider({Text="Columns",Min=1,Max=8,Default=6,Callback=function(value) ui:SetColumns(value) end})
interface:AddSlider({Text="Spacing",Min=8,Max=36,Default=14,Format="%d px",Callback=function(value) ui:SetGap(value) end})
interface:SetExpanded(true)

local world=ui:CreatePanel({Id="world",Title="World"})
local scaffold=world:AddModule({Text="Scaffold"})
scaffold:AddDropdown({Text="Mode",Values={"Normal","Expand"},Default="Normal"})
scaffold:AddToggle({Text="Safe walk",Default=true})
world:AddModule({Text="Tower"})
world:AddModule({Text="Timer"})
world:AddModule({Text="NoFall"})
world:AddModule({Text="Nuker"})
world:AddModule({Text="AntiFire"})

local misc=ui:CreatePanel({Id="misc",Title="Misc"})
misc:AddModule({Text="Notifications",Default=true})
misc:AddModule({Text="MiddleClick"})
misc:AddModule({Text="AutoDisable"})
local targets=misc:AddModule({Text="Targets"})
targets:AddToggle({Text="Players",Default=true})
targets:AddToggle({Text="Friends",Default=false})
local workspace=misc:AddModule({Text="Workspace"})
workspace:AddButton({Text="Reset panel positions",Callback=function() ui:Reflow(true) end})
workspace:AddButton({Text="Restore all panels",Callback=function() ui:RestoreAll() end})
workspace:AddButton({Text="Hide ClickGUI",Callback=function() ui:SetVisible(false) end})

return ui:Finish()
