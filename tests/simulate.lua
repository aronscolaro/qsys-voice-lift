-- Run from the plugin directory with Lua 5.3 and dkjson (or rapidjson).
local file = "Voice Lift by Zone.qplug"
local function equal(actual, expected, message)
    assert(actual == expected, (message or "unexpected value") .. ": got " .. tostring(actual) .. ", expected " .. tostring(expected))
end
local function contains(s, part) assert(s:find(part, 1, true), s .. " (missing " .. part .. ")") end
local credit = "Developed by Aron Scolaro - aronscolaro.com  |  GPLv3"

local function designer(inputs, zones)
    local env = setmetatable({}, { __index = _G })
    assert(loadfile(file, "t", env))()
    local p = {}
    for _, property in ipairs(env.GetProperties()) do p[property.Name] = property end
    p = env.RectifyProperties(p)
    local visible = {}
    for name, property in pairs(p) do
        if not property.IsHidden then visible[#visible + 1] = name end
    end
    table.sort(visible)
    equal(table.concat(visible, ","), "Inputs,Zones")
    equal(p.Inputs.Value, 8) equal(p.Zones.Value, 4)
    p.Inputs.Value, p.Zones.Value = inputs, zones
    equal(env.GetPrettyName(), "Voice Lift by Zone")
    local defs = {}
    for _, d in ipairs(env.GetControls(p)) do assert(not defs[d.Name], d.Name) defs[d.Name] = d end
    local seen = {}
    local pages = env.GetPages(p)
    local pageNames = {}
    for _, page in ipairs(pages) do pageNames[#pageNames + 1] = page.name end
    local expected = "Room planner|Sources|Sends|Zones|MXA925"
    if inputs > 8 then
        local lastBank = "9–" .. inputs
        expected = "Room planner|Sources 1–8|Sources " .. lastBank .. "|Sends 1–8|Sends " .. lastBank .. "|Zones|MXA925"
    end
    equal(table.concat(pageNames, "|"), expected)
    for page = 1, #pages do
        p.page_index = { Value = page }
        local layout, graphics = env.GetControlLayout(p)
        local width, height = table.unpack(graphics[1].Size)
        local credits, layers = 0, {}
        for _, item in ipairs(graphics) do
            if item.ZOrder and item.ZOrder ~= 0 then
                assert(not layers[item.ZOrder], "duplicate graphic order")
                layers[item.ZOrder] = true
            end
            if item.Text == credit then
                credits = credits + 1
                equal(item.Type, "Label")
                local x, y = table.unpack(item.Position)
                assert(y >= layout.Status.Position[2] + layout.Status.Size[2])
                assert(x >= 0 and x + item.Size[1] <= width and y + item.Size[2] <= height)
            end
        end
        equal(credits, 1, pages[page].name)
        for id, item in pairs(layout) do
            assert(defs[id], id)
            local x, y = table.unpack(item.Position)
            assert(x >= 0 and y >= 0 and x + item.Size[1] <= width and y + item.Size[2] <= height, id)
            seen[id] = true
        end
    end
    for id in pairs(defs) do
        assert(seen[id] or id:match("^IP%d+$") or id:match("^RoomPresetData%d+$") or id=="RoomLayoutData", "missing UI " .. id)
    end
    local components, pins, wires = env.GetComponents(p), env.GetPins(p), env.GetWiring(p)
    equal(#components, 1)
    local props = components[1].Properties
    equal(components[1].Type, "mixer") equal(props.crosspoint_mute, true)
    equal(props.n_inputs, inputs) equal(props.n_outputs, zones + 1)
    equal(#pins, inputs + zones) equal(#wires, #pins + 1)
    for i = 1, inputs do
        equal(pins[i].Direction, "input") equal(wires[i][1], pins[i].Name) equal(wires[i][2], "LiftMatrix Input " .. i)
    end
    for z = 1, zones do
        equal(pins[inputs + z].Direction, "output") equal(wires[inputs + z][1], "LiftMatrix Output " .. z)
        equal(pins[inputs + z].Name, "Zone " .. z) equal(wires[inputs + z][2], pins[inputs + z].Name)
    end
    equal(#wires[#wires], 1) equal(wires[#wires][1], "LiftMatrix Output " .. (zones + 1))
    return env, p, defs
end

local function runtime(inputs, zones, restored, missing)
    local env, p, defs = designer(inputs, zones)
    local c, dsp, sockets = {}, {}, {}
    for name, d in pairs(defs) do
        c[name] = { String = type(d.DefaultValue) == "string" and d.DefaultValue or "",
            Boolean = d.DefaultValue == true, Value = type(d.DefaultValue) == "number" and d.DefaultValue or 0 }
        if restored and restored[name] then
            for k, v in pairs(restored[name]) do c[name][k] = v end
        end
    end
    local function pair(prefix)
        dsp[prefix .. ".mute"], dsp[prefix .. ".gain"] = { Boolean = false }, { Value = 0 }
    end
    for i = 1, inputs do
        pair("input." .. i)
        for z = 1, zones do pair("input." .. i .. ".output." .. z) end
    end
    for z = 1, zones do pair("output." .. z) end
    if missing then dsp[missing] = nil end
    local events = { Connected = 1, Data = 2, Closed = 3, Error = 4, Timeout = 5 }
    env.TcpSocket = { Events = events, New = function()
        local socket = { sent = {}, data = "", BufferLength = 0, IsConnected = false }
        function socket:Connect(ip, port) self.addr, self.port = ip, port end
        function socket:connected()
            self.IsConnected = true
            self.EventHandler(self, events.Connected)
        end
        function socket:Disconnect() self.IsConnected = false end
        function socket:Write(data) assert(self.IsConnected) self.sent[#self.sent + 1] = data end
        function socket:Read(n)
            local part = self.data:sub(1, n)
            self.data = self.data:sub(n + 1)
            self.BufferLength = #self.data
            return part
        end
        function socket:feed(data)
            self.data = self.data .. data
            self.BufferLength = #self.data
            self.EventHandler(self, events.Data)
        end
        function socket:last(command) equal(self.sent[#self.sent], "< " .. command .. " >") end
        function socket:reply(body) self:feed("< REP " .. body .. " >") end
        sockets[#sockets + 1] = socket
        return socket
    end }
    env.Timer = { New = function()
        return { Stop = function(t) t.running = false end, Start = function(t, wait) assert(wait > 0) t.running = true end }
    end }
    env.Crypto = { Base64Encode = function(svg)
        contains(svg, "<svg") contains(svg, "</svg>") env.lastSVG = svg
        return "c3Zn"
    end }
    env.Crypto.GetRandomBytes = function(n) return string.rep("q", n) end
    env.Network = { Interfaces = function() return {{Interface="LAN A", Address="127.0.0.1"}} end }
    env.TcpSocketServer = { New = function()
        local server = { Listen = function(self, port) self.port = port end, Close = function(self) self.closed = true end }
        env.roomListener = server
        return server
    end }
    env.require = function(module)
        equal(module, "rapidjson")
        local ok, lib = pcall(require, "rapidjson")
        if ok then return lib end
        local dk = require("dkjson")
        local order = {"v","width","depth","zones","desk","mics","speakers","x","y","w","h","angle","radius","attached","follow","extra","zone","sources","ips","outputs","name","profile","device","automix","layout","hardware","revision","presets","issues","slot"}
        return { encode=function(v) return dk.encode(v,{keyorder=order}) end, decode=dk.decode }
    end
    env.Controls, env.Properties, env.LiftMatrix = c, p, dsp
    assert(loadfile(file, "t", env))()
    local function set(name, key, value)
        local ctl = assert(c[name], name)
        if key then ctl[key] = value end
        if ctl.EventHandler then ctl.EventHandler(ctl) else assert(key, "missing action " .. name) end
    end
    return env, c, dsp, sockets, set
end

for _, size in ipairs({ { 1, 2 }, { 8, 4 }, { 9, 2 }, { 16, 8 } }) do
    local _, c, dsp = runtime(size[1], size[2])
    contains(c.Status.String, "Voice lift muted")
    for z = 1, size[2] do equal(dsp["output." .. z .. ".mute"].Boolean, true) end
end
-- Earlier designs can carry both the original dimension keys and the old menu choices.
do
    local design, props = designer(8, 4)
    props.Entradas.Value, props.Zonas.Value = 11, 6
    equal(#design.GetPins(props), 17)
    props = design.RectifyProperties(props)
    equal(props.Inputs.Value, 11) equal(props.Zones.Value, 6)
    props.Inputs.Value = 3
    equal(#design.GetPins(design.RectifyProperties(props)), 9)
    local _, controls, _, _, set = runtime(2, 2, {
        Profile1 = { String = "Sem uso" }, Scope = { String = "Todas as zonas" },
        SourceName1 = { String = "Mesa central" }, ZoneName2 = { String = "Fundo" }
    })
    equal(controls.Profile1.String, "Unused") equal(controls.Scope.String, "All zones")
    equal(controls.SourceName1.String, "Mesa central") equal(controls.ZoneName2.String, "Fundo")
    set("Profile1", "String", "Boundary") set("Profile1", "String", "Sem uso")
    set("Scope", "String", "Z1") set("Scope", "String", "Todas as zonas")
    equal(controls.Profile1.String, "Unused") equal(controls.Scope.String, "All zones")
end
local env, c, dsp, sockets, set = runtime(4, 3)
local function source(profile, input, origin)
    set("Profile" .. input, "String", profile)
    set("Covered" .. input .. "_" .. origin, "Boolean", true)
end
local function on() set("Master", "Boolean", true) end
local function listen(input, zone)
    local net = "input." .. input .. ".output." .. zone
    if dsp["input." .. input .. ".mute"].Boolean or dsp[net .. ".mute"].Boolean or dsp["output." .. zone .. ".mute"].Boolean then return 0 end
    local db = dsp["input." .. input .. ".gain"].Value + dsp[net .. ".gain"].Value + dsp["output." .. zone .. ".gain"].Value
    return 10 ^ (db / 20)
end
source("Boundary", 1, 1)
equal(c.Address.IsInvisible, true) equal(c.Device1.IsInvisible, true) equal(#sockets, 0)
on() equal(listen(1, 1), 0) equal(listen(1, 2), 10 ^ (-24 / 20))
set("Level1_2", "Value", -18) set("InputTrim1", "Value", -2) set("OutputTrim2", "Value", -4)
equal(listen(1, 2), 10 ^ (-24 / 20))
set("Send1_2", "Boolean", false) equal(listen(1, 2), 0) assert(listen(1, 3) > 0)
set("Scope", "String", "Z3") equal(listen(1, 2), 0) assert(listen(1, 3) > 0)
set("Covered1_3", "Boolean", true) equal(c.Master.Boolean, false)
on() equal(c.Master.Boolean, false)
set("Covered1_3", "Boolean", false) set("Scope", "String", "All zones")

source("MXA925 / Automix", 2, 1)
equal(c.Address.IsInvisible, false) equal(c.ActiveMXA.String, "MXA 1") contains(c.IPLabel.String, "required")
set("Address", "String", "10.0.0.256") contains(c.Status.String, "Invalid IP")
set("Address", "String", "192.0.2.10") equal(c.IP1.String, "192.0.2.10")
set("Covered2_2", "Boolean", true)
on() equal(listen(2, 3), 0)
set("Remote3", "Boolean", true) on()
equal(listen(2, 1), 0) equal(listen(2, 2), 0) assert(listen(2, 3) > 0)
set("Remote1", "Boolean", true) on() equal(listen(2, 1), 0)

source("MXA925 / L2", 3, 2)
contains(c.Status.String, "Mode conflict")
set("Device3", "String", "MXA 2") equal(c.ActiveMXA.String, "MXA 2") equal(c.Address.String, "")
set("Address", "String", "192.0.2.10") contains(c.Status.String, "Duplicate IP")
set("Address", "String", "192.0.2.11")
source("MXA925 / L3", 4, 3) set("Device4", "String", "MXA 2")
equal(c.Address.String, "192.0.2.11") equal(#sockets, 0)
on() equal(listen(3, 2), 0) assert(listen(3, 1) > 0)
equal(listen(4, 3), 0) assert(listen(4, 2) > 0)
set("Profile4", "String", "MXA925 / L2")
contains(c.Status.String, "Duplicate feed") on() equal(listen(3, 1), 0) equal(listen(4, 2), 0)
set("Profile4", "String", "MXA925 / L3")

local function openMic(which, expectedIP)
    set("ActiveMXA", "String", "MXA " .. which) set("ReadMic")
    local s = sockets[#sockets]
    equal(s.addr, expectedIP) equal(s.port, 2202)
    equal(#s.sent, 0) s:connected() s:last("GET MODEL")
    s:feed("noise< REP MOD") s:feed('EL {MXA925W-S                      } >< REP UNKNOWN 42 >')
    s:last("GET AUTO_COVERAGE")
    return s
end
local function readAuto(s, n)
    s:reply("AUTO_COVERAGE ON") s:last("GET VAB")
    s:reply("VAB 10") s:last("GET " .. n .. " CA_MUTE")
    s:reply(n .. " CA_MUTE OFF") s:last("GET " .. n .. " CA_DYNAMIC")
    s:reply(n .. " CA_DYNAMIC 1067 1981 1981 1067")
end
local function verifySet(s, cmd, rep, get)
    s:last(cmd) s:reply(rep) s:last(get) s:reply(rep)
end
local s = openMic(1, "192.0.2.10")
readAuto(s, "01")
equal(c.Xmin.Value, -4.57) equal(c.Ymax.Value, 4.57)
contains(c.AreaState.String, "9.14 × 9.14") equal(c.ApplyArea.IsDisabled, false)
for _, cmd in ipairs(s.sent) do assert(not cmd:find("SET", 1, true)) end
local before = #s.sent
set("Xmin", "Value", 4.5) equal(c.ApplyArea.IsDisabled, true)
set("ApplyArea") equal(#s.sent, before)
set("Xmin", "Value", 7) set("Xmax", "Value", 9) equal(c.ApplyArea.IsDisabled, true)
contains(c.EditInfo.String, "center")
set("Xmin", "Value", -2) set("Xmax", "Value", 3) set("Ymin", "Value", -1) set("Ymax", "Value", 2)
equal(#s.sent, before) contains(c.EditInfo.String, "5.00 × 3.00") contains(env.lastSVG, "stroke-dasharray")
contains(env.lastSVG, ">MXA readback</text>") contains(env.lastSVG, ">Draft</text>")
set("ApplyArea") equal(c.Master.Boolean, false) on() equal(c.Master.Boolean, false)
s:reply("02 CA_DYNAMIC 1067 1981 1981 1067")
verifySet(s, "SET 01 CA_DYNAMIC 1324 1724 1824 1424", "01 CA_DYNAMIC 1324 1724 1824 1424", "GET 01 CA_DYNAMIC")
contains(c.NetState.String, "confirmed")
set("Vab", "Value", 14) set("ApplyVab")
verifySet(s, "SET VAB 14", "VAB 014", "GET VAB") contains(c.VabState.String, "14")
set("ChangeMute"); verifySet(s, "SET 01 CA_MUTE ON", "01 CA_MUTE ON", "GET 01 CA_MUTE")
contains(c.AreaState.String, "muted")
set("AreaIndex", "Value", 2)
local newer = sockets[#sockets]
assert(s ~= newer) equal(s.IsConnected, false)
s:reply("01 CA_MUTE OFF") equal(c.ApplyArea.IsDisabled, true)
newer:connected() newer:reply("MODEL MXA925") newer:reply("AUTO_COVERAGE ON") newer:reply("VAB 007")
newer:reply("02 CA_MUTE OFF") newer:reply("ERR") newer:last("GET 02 CA_DEDICATED")
newer:reply("02 CA_DEDICATED 1432 1616 1616 1432")
equal(c.ApplyArea.IsDisabled, true) contains(c.AreaState.String, "dedicated")
set("ChangeMute"); verifySet(newer, "SET 02 CA_MUTE ON", "02 CA_MUTE ON", "GET 02 CA_MUTE")

s = openMic(2, "192.0.2.11") s:reply("AUTO_COVERAGE ON") s:reply("VAB 002")
s:reply("02 CA_MUTE ON") s:reply("02 CA_DYNAMIC 1067 1981 1981 1067")
contains(c.Status.String, "Mode mismatch") on() equal(listen(3, 1), 0)
set("SetMode") verifySet(s, "SET AUTO_COVERAGE OFF", "AUTO_COVERAGE OFF", "GET AUTO_COVERAGE")
s:last("GET AUTO_COVERAGE") s:reply("AUTO_COVERAGE OFF") equal(c.SetMode.IsDisabled, true)
on() assert(listen(3, 1) > 0)
s:reply("AUTO_COVERAGE ON") equal(c.Master.Boolean, false) contains(c.NetState.String, "changed")

s = openMic(1, "192.0.2.10") readAuto(s, "02")
set("ApplyArea") s:reply("02 CA_DYNAMIC 1067 1981 1981 1067") s:reply("02 CA_DYNAMIC 1200 1800 1800 1200")
contains(c.NetState.String, "differs") contains(c.Status.String, "Reread MXA")
s = openMic(1, "192.0.2.10") readAuto(s, "02") set("ApplyVab")
env.MXACoverageTimer.EventHandler() equal(s.IsConnected, false) contains(c.Status.String, "Reread MXA")
s = openMic(1, "192.0.2.10") readAuto(s, "02") set("ApplyArea") s:reply("ERR")
contains(c.NetState.String, "rejected")
set("ReadMic") s = sockets[#sockets] s:connected() s:reply('MODEL "MXA920"')
assert(c.ReadMic.IsDisabled == false and c.ApplyArea.IsDisabled) contains(c.Status.String, "Wrong model")
set("Profile2", "String", "Boundary") equal(c.ActiveMXA.String, "MXA 2") equal(c.Address.String, "192.0.2.11")
set("Profile3", "String", "Boundary") set("Profile4", "String", "Boundary") equal(c.Address.IsInvisible, true)

local _, saved, restoredDSP = runtime(2, 2, {
    Master = { Boolean = true }, Profile1 = { String = "MXA925 / L1" }, Covered1_1 = { Boolean = true },
    IP1 = { String = "192.0.2.10" }, Level1_2 = { Value = -16 }
})
equal(saved.Master.Boolean, false) equal(saved.Address.String, "192.0.2.10")
equal(restoredDSP["input.1.output.2.gain"].Value, -16) equal(restoredDSP["output.2.mute"].Boolean, true)
local _, broken, failedDSP = runtime(2, 2, nil, "input.1.output.1.gain")
contains(broken.Status.String, "Matrix setup failed") equal(failedDSP["output.2.mute"].Boolean, true) equal(broken.Master.Boolean, false)
print("PASS: design, DSP mix-minus, IP registry, TCP state, mode, rectangle, VAB, mutes and recovery")

assert(loadfile("tests/room.lua"))(runtime, equal, contains)
