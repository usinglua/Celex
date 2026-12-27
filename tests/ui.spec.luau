-- UI only: never execute the original hooks, remotes or game loops.
local checks = 0
local function check(condition, message)
    assert(condition, message)
    checks += 1
end
local allConnections = {}
local function signal()
    local event = {listeners = {}}
    function event:Connect(fn)
        local connection = {Connected = true, fn = fn}
        function connection:Disconnect() self.Connected = false end
        table.insert(self.listeners, connection)
        table.insert(allConnections, connection)
        return connection
    end
    function event:Fire(...)
        for _, connection in ipairs(table.clone(self.listeners)) do
            if connection.Connected then connection.fn(...) end
        end
    end
    return event
end
local function connectionCount()
    local count = 0
    for _, connection in ipairs(allConnections) do if connection.Connected then count += 1 end end
    return count
end
local vectorMeta = {}
function vectorMeta.__sub(a, b) return setmetatable({X = a.X-b.X, Y = a.Y-b.Y, Magnitude = math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2)}, vectorMeta) end
local Vector2 = {new = function(x, y) return setmetatable({X=x or 0, Y=y or 0}, vectorMeta) end}
Vector2.zero = Vector2.new()
local UDim = {new = function(scale, offset) return {Scale=scale, Offset=offset} end}
local UDim2 = {new = function(xs, xo, ys, yo) return {X=UDim.new(xs or 0,xo or 0), Y=UDim.new(ys or 0,yo or 0)} end}
function UDim2.fromScale(x, y) return UDim2.new(x,0,y,0) end
function UDim2.fromOffset(x, y) return UDim2.new(0,x,0,y) end
local Color3 = {}
function Color3.fromRGB(r, g, b) return {R=r/255,G=g/255,B=b/255,__type="Color3"} end
local ColorSequence = {new=function(a,b) return {a,b} end}
local nativeTypeof = typeof
local function typeof(value) return type(value)=="table" and value.__type or nativeTypeof(value) end
local Enum = setmetatable({}, {__index = function(t, category)
    local values = setmetatable({}, {__index = function(e, key)
        local item = {Name=key}; rawset(e,key,item); return item
    end})
    rawset(t,category,values); return values
end})
function Enum.KeyCode:GetEnumItems()
    return {self.Unknown,self.C,self.Q,self.X,self.G,self.O,self.T,self.H,self.K,self.Equals,self.RightShift,self.F2,self.Return}
end
local Instance = {}
function Instance.new(class)
    local object = {ClassName=class, Name=class, children={}, events={}, Parent=nil,
        AbsoluteSize=Vector2.new(800,600), Position=UDim2.new(), Visible=true, Text=""}
    function object:IsA(name) return self.ClassName==name end
    function object:IsFocused() return self.focused or false end
    function object:WaitForChild(name) return assert(self:FindFirstChild(name), name) end
    function object:GetChildren()
        local result={}
        for _,child in ipairs(self.children) do if not child.destroyed then table.insert(result,child) end end
        return result
    end
    function object:FindFirstChild(name)
        for _, child in ipairs(self.children) do if child.Name==name and not child.destroyed then return child end end
    end
    function object:GetPropertyChangedSignal(name)
        if not self.events[name] then self.events[name]=signal() end
        return self.events[name]
    end
    for _, name in ipairs({"Activated","FocusLost","InputBegan","InputChanged","InputEnded","Destroying"}) do object[name]=signal() end
    function object:Destroy()
        if self.destroyed then return end
        self.destroyed = true
        self.Destroying:Fire()
        for _, child in ipairs(table.clone(self.children)) do child:Destroy() end
        for _, value in pairs(self) do
            if type(value)=="table" and value.listeners then
                for _, conn in ipairs(value.listeners) do conn:Disconnect() end
            end
        end
    end
    -- Parent is stored separately so reparenting goes through __newindex every time.
    return setmetatable(object, {
        __index=function(t,key) if key=="Parent" then return rawget(t,"_parent") end end,
        __newindex=function(t,key,value)
            if key=="Parent" then
                local old=rawget(t,"_parent")
                if old then local index=table.find(old.children,t); if index then table.remove(old.children,index) end end
                rawset(t,"_parent",value)
                if value then table.insert(value.children,t) end
            else rawset(t,key,value) end
        end,
    })
end
local deferred = {}
local spawned = {}
local task = {wait=function() coroutine.yield() end, defer=function(fn) table.insert(deferred,fn) end}
function task.spawn(fn)
    local thread = coroutine.create(fn)
    table.insert(spawned, thread)
    local ok, err = coroutine.resume(thread)
    assert(ok, err)
    return thread
end
local function flush() for _, fn in ipairs(deferred) do fn() end; table.clear(deferred) end
local playerGui = Instance.new("PlayerGui")
local Players = {LocalPlayer={WaitForChild=function() return playerGui end}}
local UserInputService = {InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),GetFocusedTextBox=function() return nil end,IsKeyDown=function() return false end}
local SilentAimCircle, AimAssistCircle, TargetDot, TargetLine = {}, {}, {}, {}
local target = {Name="TestTarget"}
local Celex = {Locals={Macro=false,Noclip_Macro=false,Sorting=false,HideVisuals=false,IsD360=false}}
function Celex:GetClosestTarget(options, mode)
    check(type(options.HitParts)=="table", "target selection receives full settings")
    check(mode=="Silent" or mode=="Assist", "valid target mode")
    return target
end
function Celex:SortInventory() self.sorted=(self.sorted or 0)+1 end
local game = {GetService=function() return {SetCore=function() end,Heartbeat={wait=task.wait}} end}
local pressed, released = {}, {}
local function keypress(key) table.insert(pressed,key) end
local function keyrelease(key) table.insert(released,key) end
local Network = {IncomingReplicationLag=0}
local Client = {Character=nil}

-- INSERT IMPLEMENTATION HERE

local ui = CreateCelexUI(Settings)
local safe = ui.gui:FindFirstChild("SafeArea")
local window = safe:FindFirstChild("Window")
local launcher = safe:FindFirstChild("OpenCelex")
check(not window.Visible, "menu starts closed")
launcher.Activated:Fire()
check(window.Visible, "touch opens menu")
window:FindFirstChild("Header"):FindFirstChild("Close").Activated:Fire()
check(not window.Visible, "close button")
UserInputService.InputBegan:Fire({KeyCode=Enum.KeyCode.RightShift}, false)
check(window.Visible, "desktop shortcut")

local groups = {Aimbot={"Silent","Assist","Universal","Checks"},Visuals={"ESP","FOV_Settings"},Misc={"Speed","Mobile","Misc","Macro","Sorting","FakeSpike","Safety","Preload"}}
local covered = {}
local function cover(source, path)
    for key, value in pairs(source) do
        local full = path .. "/" .. key
        if typeof(value)=="table" and key~="HitParts" then cover(value,full)
        else check(ui.editors[full]~=nil,"Missing control: "..full); covered[full]=true end
    end
end
for tab, sections in pairs(groups) do
    ui.showTab(tab)
    for _, section in ipairs(sections) do ui.showSection(section); cover(Settings[section],section) end
end
local roots=0
for root in pairs(Settings) do
    local found=false
    for _, sections in pairs(groups) do if table.find(sections,root) then found=true end end
    check(found,"Unmapped root: "..root); roots+=1
end
ui.showTab("Visuals")
local enabled=ui.editors["ESP/Main/Enabled"].control
enabled.Activated:Fire()
check(Settings.ESP.Main.Enabled,"toggle updates actual config")
local color=ui.editors["ESP/Main/Box/BoxColor"].control
color.Text="#0088FF"; color.FocusLost:Fire()
check(Settings.ESP.Main.Box.BoxColor.B==1 and Settings.ESP.Main.Box.BoxColor.G==136/255,"HEX color")
color.Text="#ZZZZZZ"; color.FocusLost:Fire()
check(Settings.ESP.Main.Box.BoxColor.B==1,"invalid color retained")
ui.showSection("FOV_Settings")
ui.editors["FOV_Settings/Silent/Filled"].control.Activated:Fire()
check(SilentAimCircle.Filled==Settings.FOV_Settings.Silent.Filled,"cached drawings update")
ui.showTab("Aimbot")
local number=ui.editors["Silent/Prediction Horizontal"].control
number.Text="0.2345"; number.FocusLost:Fire()
check(Settings.Silent["Prediction Horizontal"]==0.2345,"precise numeric entry")
for _, bad in ipairs({"bad","-5","1e9999"}) do number.Text=bad; number.FocusLost:Fire() end
check(Settings.Silent["Prediction Horizontal"]==0.2345,"invalid numbers retained")
local chance=ui.editors["Silent/Hit Chance"].control
chance.Text="101"; chance.FocusLost:Fire()
check(Settings.Silent["Hit Chance"]==100,"hit chance bounded")
local key=ui.editors["Silent/Keybind"].control
key.Text="f2"; key.FocusLost:Fire()
check(Settings.Silent.Keybind=="F2","key names normalized")
key.Text="no such key"; key.FocusLost:Fire()
check(Settings.Silent.Keybind=="F2","invalid key retained")
ui.editors["Silent/Mode"].control.Activated:Fire()
check(Settings.Silent.Mode=="FOV","choice cycles")
local parts=ui.editors["Silent/HitParts"].control
for _, child in ipairs(parts.children) do if child.ClassName=="TextButton" then child.Activated:Fire() end end
check(#Settings.Silent.HitParts==1,"multi select never empty")
ui.showSection("Universal")
local x=ui.editors["Universal/Cursor Offset/X"].control
x.Text="-20"; x.FocusLost:Fire()
check(Settings.Universal["Cursor Offset"].X==-20,"signed cursor offset")
local minimum=ui.editors["Universal/Memory Spoofer/MinimumRange"].control
minimum.Text="1000"; minimum.FocusLost:Fire()
check(Settings.Universal["Memory Spoofer"].MinimumRange==700,"range ordering")

safe.AbsoluteSize=Vector2.new(390,760); ui.layout()
local content=window:FindFirstChild("Settings")
check(window.Size.X.Offset==374,"phone safe margin")
check(not content:FindFirstChild("Modifiers").Visible,"portrait single column")
safe.AbsoluteSize=Vector2.new(844,350); ui.layout()
check(window.Size.Y.Offset==334,"landscape fits height")
check(content:FindFirstChild("Modifiers").Visible,"landscape two columns")

local before=window.Visible
local touch={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(20,100)}
launcher.InputBegan:Fire(touch)
touch.Position=Vector2.new(5000,5000)
UserInputService.InputChanged:Fire(touch)
UserInputService.InputEnded:Fire(touch)
launcher.Activated:Fire(); flush()
check(window.Visible==before,"drag does not toggle menu")
check(launcher.Position.X.Offset<=844-56 and launcher.Position.Y.Offset<=350-56,"launcher clamped")
launcher.Activated:Fire()
check(window.Visible~=before,"tap after drag works")
ui.showTab("Visuals")
-- Mobile action dispatch uses the actual input handler, including overlapping keybinds.
Settings.Silent['Notify On Lock'] = false
Settings.Universal['Use One Key For Silent & Assist'] = true
Settings.Silent.Enabled, Settings.Assist.Enabled, Settings.Silent.Mode = true, true, "Target"
Celex:ActivateMobile("Lock")
check(Celex.Locals.SilentAim_Targ==target and Celex.Locals.AimAssist_Targ==target,"shared mobile lock")
Celex:ActivateMobile("Lock")
check(Celex.Locals.SilentAim_Targ==nil and Celex.Locals.AimAssist_Targ==nil,"shared unlock")
Celex.Locals.AimAssist_Targ=target
Celex:ActivateMobile("Lock")
check(not Celex.Locals.SilentAim_Targ and not Celex.Locals.AimAssist_Targ,"partial shared lock releases both")
Settings.Universal['Use One Key For Silent & Assist'] = false
Settings.Silent.Keybind, Settings.Assist.Keybind = "C", "C"
Celex:ActivateMobile("Assist")
check(Celex.Locals.AimAssist_Targ==target and not Celex.Locals.SilentAim_Targ,"named assist ignores key collision")
Celex:ActivateMobile("Lock")
check(Celex.Locals.SilentAim_Targ==target,"independent lock")
Settings.Silent.Enabled = false
Celex.Locals.SilentAim_Targ = nil
check(Celex:ActivateMobile("Lock")=="DISABLED" and not Celex.Locals.SilentAim_Targ,"disabled lock is inert")
Settings.Silent.Enabled = true
local savedTarget = target
target = nil
Celex:ActivateMobile("Lock")
check(not Celex.Locals.SilentAim_Targ,"no target handled")
target = savedTarget
local espBefore=Settings.ESP.Main.Enabled
Celex:ActivateMobile("ESP")
check(Settings.ESP.Main.Enabled~=espBefore,"quick ESP toggle")
Celex:ActivateMobile("Visuals")
check(Celex.Locals.HideVisuals,"quick hide visuals")
Settings.Sorting.Enabled = true
Celex:ActivateMobile("Sort")
check(Celex.sorted==1,"sort action")
Settings.FakeSpike.Enabled = true
local spikeThread=task.spawn(function() Celex:ActivateMobile("Spike") end)
check(Network.IncomingReplicationLag==Settings.FakeSpike.Ammount,"spike starts")
local _,spiking=Celex:GetMobileActionState("Spike")
check(spiking,"spike status active")
check(coroutine.resume(spikeThread),"spike completes")
check(Network.IncomingReplicationLag==0 and not Celex.Locals.MobileSpike,"spike resets")
Settings.Macro.Enabled=true
local macroThread=task.spawn(function() Celex:ActivateMobile("Macro") end)
check(Celex.Locals.Macro,"macro starts on tap")
Celex:ActivateMobile("Macro")
check(not Celex.Locals.Macro,"macro stops on second tap")
for _=1,5 do if coroutine.status(macroThread)~="dead" then check(coroutine.resume(macroThread),"macro pending cycle exits") end end
check(coroutine.status(macroThread)=="dead" and #pressed==#released,"macro releases held keys")
Settings.Macro.Enabled=false

if not window.Visible then launcher.Activated:Fire() end
ui:BindActions(Celex)
local quickLock=safe:FindFirstChild("Action_Lock")
check(safe:FindFirstChild("QuickActions")==nil,"shared panel removed")
check(not quickLock.Visible,"floating actions hidden while settings open")
check(window:FindFirstChild("UICorner")~=nil,"rounded main menu")
window:FindFirstChild("Header"):FindFirstChild("Close").Activated:Fire()
check(quickLock.Visible,"floating actions available with menu closed")
check(quickLock.Size.X.Offset==60 and quickLock.Size.Y.Offset==60,"square mobile buttons")
check(quickLock:FindFirstChild("UICorner")~=nil,"rounded button corners")
check(quickLock:FindFirstChild("Caption").Text=="CELEX" and quickLock:FindFirstChild("Logo").Text=="C","aim button branding")
check(quickLock:FindFirstChild("UIGradient")~=nil,"button shading")
for _,name in ipairs({"Lock","Speed","Assist","ESP","Visuals","Macro","Noclip","Sort","Spike","360"}) do
    local button=safe:FindFirstChild("Action_"..name)
    check(button~=nil and button.Parent==safe and button.Visible,"separate on-screen button: "..name)
end
local quickSpeed=safe:FindFirstChild("Action_Speed")
quickSpeed.Activated:Fire()
check(Settings.Speed.Enabled,"Speed touch enables module")
quickSpeed.Activated:Fire()
check(not Settings.Speed.Enabled,"Speed touch disables module")
quickLock.Activated:Fire()
check(Celex.Locals.SilentAim_Targ==target,"Lock touch invokes actual action")
check(quickLock:FindFirstChild("UIStroke").Thickness==1.5,"lock highlight follows action")
quickLock.Activated:Fire()
check(not Celex.Locals.SilentAim_Targ and quickLock:FindFirstChild("UIStroke").Thickness==1,"Lock touch releases target")
local quickESP=safe:FindFirstChild("Action_ESP")
local quickBefore=Settings.ESP.Main.Enabled
quickESP.Activated:Fire()
check(Settings.ESP.Main.Enabled~=quickBefore,"ESP touch wired")
Settings.Universal['Use One Key For Silent & Assist']=true
Settings.Macro.Noclip_Macro.Enabled=true
ui.refreshActions()
check(safe:FindFirstChild("Action_Assist"):FindFirstChild("Status").Text=="LINKED","shared assist indicates linked mode")
check(safe:FindFirstChild("Action_Noclip").Visible,"individual noclip action remains available")
Settings.Mobile['Button Size']=72
ui.refreshActions()
check(quickLock.Size.X.Offset==72,"configurable touch size")
Settings.Mobile['Show Buttons']=false
ui.refreshActions()
check(not quickLock.Visible and not quickESP.Visible,"all-buttons visibility setting")
Settings.Mobile['Show Buttons']=true
Settings.Mobile.Buttons.Spike=false
ui.refreshActions()
check(not safe:FindFirstChild("Action_Spike").Visible and quickLock.Visible,"per-module visibility setting")
Settings.Mobile.Buttons.Spike=true
safe.AbsoluteSize=Vector2.new(390,760); ui.layout()
Celex.Locals.SilentAim_Targ,Celex.Locals.AimAssist_Targ=nil,nil
local espX,espY=quickESP.Position.X.Offset,quickESP.Position.Y.Offset
local buttonTouch={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(100,100)}
quickLock.InputBegan:Fire(buttonTouch)
buttonTouch.Position=Vector2.new(-5000,5000)
UserInputService.InputChanged:Fire(buttonTouch)
UserInputService.InputEnded:Fire(buttonTouch)
quickLock.Activated:Fire()
check(not Celex.Locals.SilentAim_Targ,"dragging aim does not activate lock")
check(quickLock.Position.X.Offset==8,"individual button drag clamps left")
check(quickLock.Position.Y.Offset+quickLock.Size.Y.Offset<=760-8,"individual button drag clamps bottom")
check(quickESP.Position.X.Offset==espX and quickESP.Position.Y.Offset==espY,"moving aim leaves ESP in place")
local lockX,lockY=quickLock.Position.X.Offset,quickLock.Position.Y.Offset
ui.refreshActions()
check(quickLock.Position.X.Offset==lockX and quickLock.Position.Y.Offset==lockY,"refresh retains independent position")
local tap={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(10,700)}
quickLock.InputBegan:Fire(tap);UserInputService.InputEnded:Fire(tap);quickLock.Activated:Fire()
check(Celex.Locals.SilentAim_Targ==target,"tap after independent drag works")
Celex.Locals.SilentAim_Targ,Celex.Locals.AimAssist_Targ=nil,nil

local visuals=safe:FindFirstChild("Action_Visuals")
local first={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(100,100)}
local second={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(200,100)}
quickESP.InputBegan:Fire(first);visuals.InputBegan:Fire(second)
first.Position=Vector2.new(150,180);UserInputService.InputChanged:Fire(first)
local movedESP=quickESP.Position.X.Offset
second.Position=Vector2.new(250,220);UserInputService.InputChanged:Fire(second)
check(quickESP.Position.X.Offset==movedESP,"second finger does not move another button")
UserInputService.InputEnded:Fire(first);UserInputService.InputEnded:Fire(second)
safe.AbsoluteSize=Vector2.new(640,280); ui.layout()
for _,child in ipairs(safe.children) do
    if child.Name:match("^Action_") then
        check(child.Position.X.Offset>=8 and child.Position.X.Offset+child.Size.X.Offset<=640-8,"rotation keeps button within screen width")
        check(child.Position.Y.Offset>=8 and child.Position.Y.Offset+child.Size.Y.Offset<=280-8,"rotation keeps button within screen height")
    end
end
launcher.Activated:Fire()
check(window.Visible and not quickLock.Visible,"opening settings hides floating buttons")
Celex.Locals.Unloaded=true
check(Celex:ActivateMobile("Lock")=="DISABLED","unloaded controller is inert")
Celex.Locals.Unloaded=false

local baseline=connectionCount()
for _=1,20 do ui.showTab("Misc"); ui.showTab("Aimbot"); ui.showTab("Visuals") end
check(connectionCount()==baseline,"tab switching does not leak connections")
local oldConfig=table.clone(Settings)
oldConfig.Mobile=nil
local replacement=CreateCelexUI(oldConfig)
check(oldConfig.Mobile['Show Buttons']==true and oldConfig.Mobile['Button Size']==60,"older config gains mobile defaults")
check(not ui.alive and ui.gui.destroyed,"reinjection cleans previous UI")
replacement:Destroy(); replacement:Destroy()
check(connectionCount()==0,"unload disconnects all handlers")
local leaves=0
for _ in pairs(covered) do leaves+=1 end
print(string.format("PASS: %d UI checks, %d setting controls across %d roots",checks,leaves,roots))
