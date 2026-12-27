-- Reuse Instance/signals from the UI harness. Simulate geometry and character lifecycle only.
local Vec3Meta = {}
local Vector3 = {}
function Vector3.new(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},Vec3Meta) end
function Vec3Meta.__add(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
function Vec3Meta.__sub(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
function Vec3Meta.__div(a,b) return Vector3.new(a.X/b,a.Y/b,a.Z/b) end
function Vec3Meta.__mul(a,b) return Vector3.new(a.X*b,a.Y*b,a.Z*b) end
function Vec3Meta.__index(a,key)
    if key=="Magnitude" then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
end
function vectorMeta.__add(a,b) return Vector2.new(a.X+b.X,a.Y+b.Y) end
function vectorMeta.__div(a,b) return Vector2.new(a.X/b,a.Y/b) end
local CFrame = {}
local CFMeta = {}
function CFrame.new(x,y,z,yaw)
    if type(x)=="table" then return setmetatable({Position=x,lookAt=y,yaw=0},CFMeta) end
    return setmetatable({Position=Vector3.new(x,y,z),yaw=yaw or 0},CFMeta)
end
function CFrame.Angles(_,y,_) return CFrame.new(0,0,0,y) end
function CFMeta.__index(cf,key)
    if key=="p" then return cf.Position end
    if key=="Lerp" then return function(_,target) check(target~=nil,"camera lerp receives defined target");return target end end
    if key=="PointToObjectSpace" then return function(self,p)
        local relative=p-self.Position
        return Vector3.new(relative.X*math.cos(self.yaw)+relative.Z*math.sin(self.yaw),relative.Y,
            -relative.X*math.sin(self.yaw)+relative.Z*math.cos(self.yaw))
    end end
    if key=="PointToWorldSpace" then return function(self,p)
        return Vector3.new(p.X*math.cos(self.yaw)-p.Z*math.sin(self.yaw),p.Y,
            p.X*math.sin(self.yaw)+p.Z*math.cos(self.yaw))+self.Position
    end end
end
function CFMeta.__mul(a,b) return CFrame.new(a.Position.X,a.Position.Y,a.Position.Z,a.yaw+b.yaw) end
local Visuals={Bases={},Base={}}
local Math={RoundVector=function(_,v) return Vector2.new(math.round(v.X),math.round(v.Y)) end,
    Conversion=function(_,v) return v,"st",math.round(v) end}
local Color={Lerp=function(_,ratio,a,b) return Color3.fromRGB((b.R+(a.R-b.R)*ratio)*255,(b.G+(a.G-b.G)*ratio)*255,(b.B+(a.B-b.B)*ratio)*255) end}
function Color3.new(r,g,b)
    local value=Color3.fromRGB((r or 0)*255,(g or 0)*255,(b or 0)*255)
    function value:ToHSV() return 0,0,0 end
    return value
end
local Clamp,Floor,Round,Abs,Insert,Find=math.clamp,math.floor,math.round,math.abs,table.insert,table.find
local Vector2new=Vector2.new
local GunsTable={}
local teamsDiffer=true
local DefaultHitboxes={"Head","Torso","Arms","Legs"}
local now=0
local function tick() return now end
local logged={}
local function warn(message) table.insert(logged,message) end
local cap,capWrites=75,0
local function setfpscap(value) cap=value;capWrites+=1 end
local function getfpscap() return cap end
local Client=Instance.new("Player")
Client.Name="LocalPlayer"
function Client:WaitForChild(name) if name=="PlayerGui" then return playerGui end; return self:FindFirstChild(name) end
function Client:FindFirstChildOfClass(name)
    for _,child in ipairs(self.children) do if child.ClassName==name then return child end end
end
local camera={CFrame=CFrame.new(0,0,0),ViewportSize=Vector2.new(800,600)}
function camera:WorldToViewportPoint(p)
    return Vector3.new(400+p.X*10,300-p.Y*10,p.Z),p.Z>0 and math.abs(p.X)<40 and math.abs(p.Y)<30
end
function camera:ViewportPointToRay() return {Origin=Vector3.new(),Direction=Vector3.new(0,0,1)} end
local Workspace={CurrentCamera=camera,FindFirstChild=function() return nil end}
local RunService={Heartbeat=signal()}
function Celex:ImportConnection(event,fn) return event:Connect(fn) end
Celex.Resolver={Connect={},Previous={},Velocities={}}
function Celex:GetCharacter(player) return player.Character end
function Celex:GetObject(player)
    local model=player.Character
    return model,model and model.humanoid,model and model.root
end
function Celex:GetHealth(_,_,humanoid) return humanoid.Health,humanoid.MaxHealth end
function Celex:GetArmor() return 80,200 end
function Celex:RayCast() return true end
function Celex:ClientAlive(_,_,humanoid) return humanoid.Health>0 end
function Celex:GetVelocity() return Vector3.new(10,20,30) end
function Celex:GetClosestPartToTarget(player,mode)
    local parts=self:GetBodyParts(player.Character,player.Character.root,false,environment and environment.Celex[mode].HitParts)
    return parts[1]
end
function Celex:ApplyPrediction(hit) return hit end
function Celex:ClampString(value) return value end
function Celex:MousePosition() return Vector2.new(400,300) end
function Celex:ViewportPoint(point) local p,visible=camera:WorldToViewportPoint(point);return Vector2.new(p.X,p.Y),visible end
function Celex:CheckFriend() return false end
function Celex:CheckCrew() return false end
function Celex:TeamCheck() return teamsDiffer end
function Celex:GetEquippedWeaponName() return nil end
function Celex:TargetInAir() return false end
Celex.Knocked=function() return false end
function Celex:CreateConnectionTool(tool) self.boundTool=tool;self.toolBindings=(self.toolBindings or 0)+1 end
local function part(name,x,y,z,sx,sy,sz,yaw)
    return {Name=name,Position=Vector3.new(x,y,z),Size=Vector3.new(sx,sy,sz),CFrame=CFrame.new(x,y,z,yaw),
        Parent=true,Transparency=0,Velocity=Vector3.new(),AssemblyLinearVelocity=Vector3.new(),
        IsA=function(_,kind) return kind=="BasePart" end}
end
local function character(parts)
    local model={Parent=true,Name="Target",parts=parts,ChildAdded=signal(),humanoid={Health=100,MaxHealth=100,WalkSpeed=16,Parent=true}}
    model.root=part("HumanoidRootPart",0,0,10,2,2,1)
    function model:FindFirstChild(name)
        if name=="HumanoidRootPart" then return self.root end
        for _,p in ipairs(self.parts) do if p.Name==name then return p end end
    end
    function model:GetChildren() return self.parts end
    function model:FindFirstChildOfClass(class) if class=="Humanoid" then return self.humanoid end end
    function model:FindFirstChildWhichIsA() return nil end
    function model.humanoid:UnequipTools() end
    return model
end

-- INSERT IMPLEMENTATION HERE

-- Speed captures/restores the actual current Humanoid and survives death/respawn.
Client.Character=character({})
local humanoid=Client.Character.humanoid
Settings.Speed.Enabled,Settings.Speed.Value=true,48
Celex:UpdateSpeed()
check(humanoid.WalkSpeed==48,"Speed applies configured value")
Settings.Speed.Value=72;Celex:UpdateSpeed()
check(humanoid.WalkSpeed==72,"live Speed adjustment")
Settings.Speed.Enabled=false;Celex:UpdateSpeed()
check(humanoid.WalkSpeed==16,"Speed restores original value")
Settings.Speed.Enabled=true;Celex:UpdateSpeed()
humanoid.Health=0;Celex:UpdateSpeed()
check(humanoid.WalkSpeed==16 and Celex.Locals.SpeedState==nil,"Speed cleans up on death")
Client.Character=character({});Celex:UpdateSpeed()
check(Client.Character.humanoid.WalkSpeed==72,"Speed reapplies after respawn")
Client.Character.humanoid.WalkSpeed=20;Settings.Speed.Enabled=false;Celex:UpdateSpeed()
check(Client.Character.humanoid.WalkSpeed==20,"Speed preserves newer external WalkSpeed")
Settings.Speed.Value=math.huge;Settings.Speed.Enabled=true;Celex:UpdateSpeed()
check(Client.Character.humanoid.WalkSpeed==32,"nonfinite speed falls back safely")
Celex:RestoreSpeed();Settings.Speed.Enabled=false

-- Bounding projection is derived from actual limbs, rather than root-position guesses.
local r6={part("Head",0,3,10,2,1,1),part("Torso",0,1.5,10,2,2,1),
    part("Left Arm",-1.5,1.5,10,1,2,1),part("Right Arm",1.5,1.5,10,1,2,1),
    part("Left Leg",-.5,-.5,10,1,2,1),part("Right Leg",.5,-.5,10,1,2,1)}
local pos,size=Celex:GetScreenBounds(r6)
check(pos.X==380 and pos.Y==265 and size.X==40 and size.Y==50,"R6 bounds enclose head and feet exactly")
local r15={part("Head",0,4,10,1,1,1),part("UpperTorso",0,2.5,10,3,2,1),
    part("LowerTorso",0,1,10,2,1,1),part("LeftFoot",-.75,-2,10,1,1,2),part("RightFoot",.75,-2,10,1,1,2)}
pos,size=Celex:GetScreenBounds(r15)
check(pos.X==385 and pos.Y==255 and size.X==30 and size.Y==70,"scaled R15 bounds use real head/feet positions")
local rotated={part("Torso",0,0,10,4,2,2,math.pi/2)}
pos,size=Celex:GetScreenBounds(rotated)
check(size.X==20 and size.Y==20,"rotated body corners projected correctly")
check(Celex:GetScreenBounds({})==nil,"empty character has no stale box")
check(Celex:GetScreenBounds({part("Head",100,0,10,2,2,2)})==nil,"offscreen geometry rejected")
check(Celex:GetScreenBounds({part("Head",0,0,0,2,2,2)})==nil,"near-plane crossing rejected")

-- Native ESP overlays use the same origin as WorldToViewportPoint, including mobile safe areas.
local square=Visuals:NewESPVisual("Square")
square.Position=Vector2.new(380,265);square.Size=Vector2.new(40,50);square.Visible=true
square.Filled=true;square.Transparency=.5
check(Visuals.ESPGui.IgnoreGuiInset and Visuals.ESPGui.ScreenInsets==Enum.ScreenInsets.None,"ESP explicitly ignores topbar and device safe-area insets")
check(square.Object.Position.X.Offset==380 and square.Object.Position.Y.Offset==265,"native ESP applies no hidden Y offset")
check(square.Object.BackgroundTransparency==.5,"Drawing opacity maps to GUI transparency")
square.Filled=false
check(square.Object.BackgroundTransparency==1 and square.Object:FindFirstChild("UIStroke").Enabled,"outline and fill remain independent")
local text=Visuals:NewESPVisual("Text")
text.Text=nil;text.Center=true;text.Size=13;text.Outline=true;text.Transparency=.4
check(text.Object.Text=="" and text.Object.AnchorPoint.X==.5,"native label handles empty flags and centering")
check(text.Object.TextTransparency==.6 and text.Object.TextStrokeTransparency==.6,"native text fades with outline")
square:Remove();square:Remove();check(square.Object.destroyed,"native renderer removal is idempotent")

-- Exercise the full original ESP update with the new renderer and geometry.
Settings.ESP.Main.Enabled,Settings.ESP.Main.Box.Enabled=true,true
for key in pairs(Settings.Checks.ESP) do Settings.Checks.ESP[key]=false end
local enemy={Name="Target",DisplayName="Display",Parent=true,Character=character(r15)}
local visual=Visuals:Create({Player=enemy})
visual:Update()
check(visual.Renders.BoxInline.Visible,"full ESP renders box")
check(visual.Renders.BoxInline.Position.Y==255,"full ESP stays at real head height")
check(visual.Renders.Name.Position.Y<255,"name appears above actual head")
Settings.ESP.Main.Flags.Enabled=true
Settings.ESP.Main.Flags['Display Name'],Settings.ESP.Main.Flags.Moving,Settings.ESP.Main.Flags.Jumping=false,false,false
visual:Update()
check(visual.Renders.Flags.Text=="","empty flags do not crash ESP")
Celex.Locals.HideVisuals=true;visual:Update()
check(not visual.Renders.BoxInline.Visible,"hide visuals is immediate")
Celex.Locals.HideVisuals=false;visual:Update()
enemy.Character=nil;now=.2;visual:Update()
check(visual.Renders.BoxInline.Visible and visual.Renders.BoxInline.Transparency>.4 and visual.Renders.BoxInline.Transparency<.6,"ESP fades smoothly after character loss")
now=1;visual:Update()
check(not visual.Renders.BoxInline.Visible,"expired ESP geometry is hidden")
enemy.Parent=nil;visual:Update()
check(Visuals.Bases[enemy]==nil,"departed player releases ESP objects")

-- Deterministic sorting with duplicates, missing slots and slot zero: no fake Tools.
local backpack=Instance.new("Backpack");backpack.Parent=Client
local function tool(name) local value=Instance.new("Tool");value.Name=name;value.Parent=backpack;return value end
local cookie=tool("Cookie");local rev=tool("Revolver");local shotgun=tool("Shotgun");local other=tool("Other");local cookie2=tool("Cookie");local katana=tool("Katana")
for i=0,9 do Settings.Sorting["Slot "..i]="" end
Settings.Sorting['Slot 1'],Settings.Sorting['Slot 2'],Settings.Sorting['Slot 3'],Settings.Sorting['Slot 4'],Settings.Sorting['Slot 0']="Shotgun","Missing","Cookie","Cookie","Katana"
Celex:SortInventory()
local sorted=backpack.children
check(#sorted==6 and sorted[1]==shotgun and sorted[2]==cookie and sorted[3]==cookie2 and sorted[4]==katana,"sort respects deterministic slot order and duplicates")
check(sorted[5]==rev and sorted[6]==other,"sort preserves unselected tools")
check(not Celex.Locals.Sorting and not Client:FindFirstChild("CelexInventorySort"),"sort cleans temporary state")

-- 360 uses one render state, with no accumulated Heartbeat subscriptions.
local count=connectionCount()
Celex:StartSpin();local stop=Celex.Locals.SpinStop;Celex:StartSpin()
check(Celex.Locals.SpinStop==stop,"repeated 360 taps do not duplicate work")
for _=1,7 do Celex:UpdateSpin(.05) end
check(not Celex.Locals.IsD360 and connectionCount()==count,"360 finishes without leaking connections")
Celex:StartSpin();Celex.Locals.SpinStop()
check(not Celex.Locals.IsD360,"360 cleanup works during unload")

Settings.Misc['FPS Boost']=true;Celex:UpdateFPSBoost();Celex:UpdateFPSBoost()
check(cap==144 and capWrites==1,"FPS boost caps once without console spam")
Settings.Misc['FPS Boost']=false;Celex:UpdateFPSBoost()
check(cap==75 and capWrites==2,"FPS cap restores prior value")
check(not Celex:RunChecked("broken",function() error("test failure",0) end),"one failing feature isolated")
Celex:RunChecked("broken",function() error("test failure",0) end)
check(#logged==1 and Celex.Locals.LastFeatureError.feature=="broken","feature failures recorded without repeated warning spam")
check(Celex:RunChecked("working",function() end),"other features continue after failure")

-- Resolver uses accumulated Heartbeat delta, never waits within the event callback.
local model=character({});Celex:CharacterEvent(model)
RunService.Heartbeat:Fire(.04)
model.root.Position=Vector3.new(2,0,10);RunService.Heartbeat:Fire(.04)
check(math.abs(Celex.Resolver.Velocities.Target.X-50)<.0001,"resolver samples real elapsed time")
Settings.Universal.Resolver.Enabled=true;Settings.Universal.Resolver['Always On']=true
check(Celex:IsUsingAntiAim({Name="Target",Character=model}),"resolver Always On respected")
Settings.Universal.Resolver.Enabled=false
check(not Celex:IsUsingAntiAim({Name="Target",Character=model}),"resolver Enabled respected")
local resolverCount=connectionCount();Celex:CharacterEvent(model)
check(connectionCount()==resolverCount,"replacing character resolver does not leak old connection")
model.Parent=nil;RunService.Heartbeat:Fire(.04)
check(Celex.Resolver.Connect.Target==nil,"resolver disconnects removed character")

local gunConfig=Settings.Misc['Gun Settings']
gunConfig.Enabled,gunConfig['Change FOV'],gunConfig['Change Prediction']=true,true,true
gunConfig.Revolver['Silent FOV']=27
gunConfig.Revolver['Prediction Horizontal']=.25
Celex:ApplyGunProfile("Revolver")
check(Settings.FOV_Settings.Silent.Radius==27 and Settings.Silent['Prediction Horizontal']==.25,"live gun profile updates actual settings")
gunConfig.Revolver['Silent FOV']=32;Celex:ApplyGunProfile("Revolver")
check(Settings.FOV_Settings.Silent.Radius==32,"editing an equipped profile updates without re-equip")
local equipped=Instance.new("Tool");equipped.Name="[Revolver]";equipped.Parent=Client
local equippedModel=character({equipped})
Celex:CharacterAddedEvent(equippedModel)
check(Celex.boundTool==equipped and Celex.toolBindings==1,"already-equipped Tool is bound at startup")
local oldModel=equippedModel;equippedModel=character({});Celex:CharacterAddedEvent(equippedModel)
oldModel.ChildAdded:Fire(equipped)
check(Celex.toolBindings==1,"old character no longer binds Tools after respawn")
equippedModel.ChildAdded:Fire(equipped)
check(Celex.toolBindings==2,"new character binds Tools without requiring a Script")

-- Target parts, nearest point, missing Head/Reload and Shake regressions.
local torso=part("Torso",2,0,10,2,2,2)
local head=part("Head",0,4,10,2,1,1)
local aimModel=character({head,torso})
local aimTarget={Name="AimTarget",Character=aimModel}
Celex.Locals.SilentAim_Targ,Celex.Locals.AimAssist_Targ=aimTarget,aimTarget
Settings.Silent.HitParts={"Torso"};Settings.Silent.HitPartType="Nearest Part"
Settings.Silent['Predict Movement']=false
local hit=Celex:GetHitPosition("Silent")
check(hit==torso.Position,"Silent respects selected parts even if Head is closer")
Settings.Assist.HitParts={"Torso"};Settings.Assist['Predict Movement']=false
hit=Celex:GetHitPosition("Assist")
check(hit==torso.Position,"Assist respects selected parts")
Settings.Silent.HitPartType="Nearest Point"
hit=Celex:GetHitPosition("Silent")
check(hit.X>=1 and hit.X<=3 and hit.Y>=-1 and hit.Y<=1 and hit.Z>=9 and hit.Z<=11,"Nearest Point stays inside chosen part")
aimModel.parts={torso};Settings.Silent.HitPartType="Head"
check(Celex:GetHitPosition("Silent")==aimModel.root.Position,"missing Head falls back without a crash")
for key in pairs(Settings.Checks.Assist) do Settings.Checks.Assist[key]=false end
Settings.Checks.Assist.Team=true;Settings.Assist.Shake.Enabled=true
Settings.Assist['Disable When Reloading']=true;Celex.Locals.SmoothingEnabled=true
camera.CFrame=CFrame.new(0,0,0)
Celex:AimAssist()
check(camera.CFrame.lookAt~=nil,"Shake and missing Reload do not crash Assist")
teamsDiffer=false;camera.CFrame=CFrame.new(0,0,0);Celex:AimAssist()
check(camera.CFrame.lookAt==nil,"Assist team check excludes allies")
teamsDiffer=true
print(string.format("PASS: %d runtime checks (ESP, Speed, sorting, lifecycle, resolver, 360, FPS)",checks))
