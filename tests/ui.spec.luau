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
local task = {spawn=function() end, wait=function() end, defer=function(fn) table.insert(deferred,fn) end}
local function flush() for _, fn in ipairs(deferred) do fn() end; table.clear(deferred) end
local playerGui = Instance.new("PlayerGui")
local Players = {LocalPlayer={WaitForChild=function() return playerGui end}}
local UserInputService = {InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),GetFocusedTextBox=function() return nil end}
local SilentAimCircle, AimAssistCircle, TargetDot, TargetLine = {}, {}, {}, {}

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

local groups = {Aimbot={"Silent","Assist","Universal","Checks"},Visuals={"ESP","FOV_Settings"},Misc={"Misc","Macro","Sorting","FakeSpike","Safety","Preload"}}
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
check(launcher.Position.X.Offset<=844-76 and launcher.Position.Y.Offset<=350-44,"launcher clamped")
launcher.Activated:Fire()
check(window.Visible~=before,"tap after drag works")
ui.showTab("Visuals")
local baseline=connectionCount()
for _=1,20 do ui.showTab("Misc"); ui.showTab("Aimbot"); ui.showTab("Visuals") end
check(connectionCount()==baseline,"tab switching does not leak connections")
local replacement=CreateCelexUI(Settings)
check(not ui.alive and ui.gui.destroyed,"reinjection cleans previous UI")
replacement:Destroy(); replacement:Destroy()
check(connectionCount()==0,"unload disconnects all handlers")
local leaves=0
for _ in pairs(covered) do leaves+=1 end
print(string.format("PASS: %d UI checks, %d setting controls across %d roots",checks,leaves,roots))
