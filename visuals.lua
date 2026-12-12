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
