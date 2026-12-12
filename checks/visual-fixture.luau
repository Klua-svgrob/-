-- Engine-facing fixtures: real property names, explicit projections and signals.
spec.Model={properties={ClassName=true,Name=true,Parent=true},events={Destroying=true},ancestors={Model=true,Instance=true}}
spec.Part={properties={ClassName=true,Name=true,Parent=true,Position=true},events={Destroying=true},ancestors={Part=true,BasePart=true,Instance=true}}
spec.Humanoid={properties={ClassName=true,Name=true,Parent=true,Health=true,MaxHealth=true},events={Destroying=true},ancestors={Humanoid=true,Instance=true}}
spec.Player={properties={ClassName=true,Name=true,DisplayName=true,Parent=true,Character=true,Team=true,Neutral=true},events={Destroying=true},ancestors={Player=true,Instance=true}}
spec.Highlight={properties={ClassName=true,Name=true,Parent=true,Enabled=true,Adornee=true,FillColor=true,OutlineColor=true,FillTransparency=true,OutlineTransparency=true,DepthMode=true},events={Destroying=true},ancestors={Highlight=true,Instance=true}}
spec.Attachment={properties={ClassName=true,Name=true,Parent=true,Position=true},events={Destroying=true},ancestors={Attachment=true,Instance=true}}
spec.Trail={properties={ClassName=true,Name=true,Parent=true,Attachment0=true,Attachment1=true,FaceCamera=true,LightEmission=true,MinLength=true,Enabled=true,Lifetime=true,MaxLength=true,Color=true,Transparency=true,WidthScale=true},events={Destroying=true},ancestors={Trail=true,Instance=true}}
function methods:Clear() assert(self.ClassName=='Trail'); rawset(self,'ClearCount',(rawget(self,'ClearCount') or 0)+1) end
local v3mt={}
local function v3(x,y,z) return setmetatable({X=x,Y=y,Z=z,__type='Vector3'},v3mt) end
function v3mt.__sub(a,b) return v3(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function v3mt.__index(a,key) if key=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end end
local Vector3={new=v3}
local originals={}
for key,value in pairs({Brightness=1.5,GlobalShadows=true,ClockTime=10,Ambient=rgb(0.2,0.2,0.2),OutdoorAmbient=rgb(0.3,0.3,0.3),FogEnd=500}) do
    lighting[key]=value; originals[key]=value
end
-- The old native-member fixture doesn't emit property changes automatically.
local originalLightingMT=getmetatable(lighting)
setmetatable(lighting,{__index=originalLightingMT.__index,__newindex=function(self,key,value)
    local before=rawget(self,'_data')[key]
    originalLightingMT.__newindex(self,key,value)
    if before~=value then local event=rawget(self,'_events')['property:'..key]; if event then event:Fire() end end
end})
local function makeCamera(fov)
    local values={FieldOfView=fov,ViewportSize=vec(1280,720),CFrame={Position=v3(0,0,0)},CameraType=Enum.CameraType.Custom}
    local changes={FieldOfView=signal(),ViewportSize=signal(),CameraType=signal(),CameraSubject=signal()}
    local object={}
    function object:GetPropertyChangedSignal(key) return changes[key] end
    function object:WorldToViewportPoint(point)
        return v3(640+point.X*10,360-point.Y*10,point.Z),true
    end
    setmetatable(object,{__index=function(_,key) return values[key] end,__newindex=function(_,key,value)
        local before=values[key]; values[key]=value
        if changes[key] and before~=value then changes[key]:Fire() end
    end})
    return object
end
local visualCamera=makeCamera(70)
workspace.CurrentCamera=visualCamera
local playerList={}
function services.Players:GetPlayers() return table.clone(playerList) end
services.Lighting=lighting
local function entity(name,health,z)
    local player=Instance.new('Player'); player.Name=name; player.DisplayName=name; player.Team='other'; player.Neutral=false
    local character=Instance.new('Model'); character.Name=name; character.Parent=hui
    local root=Instance.new('Part'); root.Name='HumanoidRootPart'; root.Position=v3(0,0,z or 30); root.Parent=character
    local humanoid=Instance.new('Humanoid'); humanoid.Health=health or 75; humanoid.MaxHealth=100; humanoid.Parent=character
    player.Character=character
    local cf={}
    function cf:PointToWorldSpace(point) return v3(point.X,point.Y,root.Position.Z+point.Z) end
    rawset(character,'GetBoundingBox',function() return cf,v3(4,6,2) end)
    return player,character,humanoid,root
end
