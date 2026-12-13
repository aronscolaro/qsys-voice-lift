-- Exercise the same room API used by a browser and inspect the resulting DSP controls.
local runtime, equal, contains = ...
local function connect(inputs,zones,restored)
    local env,c,dsp,sockets,set=runtime(inputs,zones,restored)
    local json=env.require("rapidjson")
    set("RoomServer","Boolean",true)
    assert(env.roomListener and env.roomListener.port==54825,c.RoomMessage.String)
    local token=assert(c.RoomURL.String:match("#(%x+)$"))
    local function request(verb,path,value,authorized)
        local body=value and json.encode(value) or ""
        local sock={buffer="",BufferLength=0,written=""}
        function sock:Read(n) local out=self.buffer:sub(1,n);self.buffer=self.buffer:sub(n+1);self.BufferLength=#self.buffer;return out end
        function sock:Write(raw) self.written=self.written..raw end
        function sock:Disconnect() self.closed=true end
        env.roomListener.EventHandler(sock)
        local raw=verb.." "..path.." HTTP/1.1\r\nHost: localhost\r\nAuthorization: Bearer "..(authorized==false and "" or token)..
            "\r\nContent-Type: application/json\r\nContent-Length: "..#body.."\r\n\r\n"..body
        local split=math.max(1,#raw-3)
        for _,part in ipairs({raw:sub(1,split),raw:sub(split+1)}) do
            sock.buffer=sock.buffer..part;sock.BufferLength=#sock.buffer;sock.EventHandler(sock,env.TcpSocket.Events.Data)
        end
        sock.EventHandler(sock,env.TcpSocket.Events.Closed)
        local code=tonumber(sock.written:match("^HTTP/1.1 (%d+)"))
        local response=sock.written:match("\r\n\r\n(.*)$")
        equal(#response,tonumber(sock.written:match("Content%-Length: (%d+)")))
        return code,path=="/" and response or json.decode(response)
    end
    return env,c,dsp,sockets,set,request,json
end
-- Native integer knobs arrive as floating-point values in Designer.
do
    local _,c,_,_,set=runtime(8,4,{RoomSlot={Value=1.0}})
    contains(c.RoomMessage.String,"Open the room editor")
    for n=1,8 do
        set("RoomSlot","Value",n+0.0)
        equal(c.RoomRecall.IsDisabled,true)
        c.RoomPresetName.String="Position "..n
        set("RoomSave")
        contains(c.RoomMessage.String,"Saved Position "..n)
        contains(c["RoomPresetData"..n].String,"Position "..n)
        set("RoomRecall")
        contains(c.RoomMessage.String,"Recalled Position "..n)
        equal(c.Master.Boolean,false)
    end
end
local e,c,dsp,sockets,set,req,json=connect(4,3)
local code,page=req("GET","/");equal(code,200);contains(page,'data-core="true"')
equal(req("GET","/state",nil,false),403)
local _,state=req("GET","/state")
local a,h=state.layout,state.hardware
a.speakers={{x=1,y=4,zone=1},{x=6,y=4,zone=2},{x=11,y=4,zone=3},{x=1.2,y=3.8,zone=1}}
a.desk.x,a.desk.y,a.desk.w,a.desk.h=3,4,4,2
a.mics[1].x,a.mics[1].y,a.mics[1].attached,a.mics[1].radius=2,4,true,1
a.mics[2].x,a.mics[2].y,a.mics[2].follow,a.mics[2].radius=6,6,true,0
h.sources[1].profile,h.sources[2].profile="Boundary","MXA925 / Automix"
h.ips[1]="192.0.2.25"
for _,z in ipairs(h.outputs) do z.automix=true end
local function command(action,slot,name,layout,hardware,revision)
    return req("POST","/edit",{action=action,slot=slot,name=name,layout=layout,hardware=hardware,revision=revision or state.revision})
end
local old=state.revision
code,state=command("save",1,"Boardroom",a,h);equal(code,200,state.error)
contains(c.RoomPresetData1.String,"Boardroom");equal(c.Covered1_1.Boolean,true);equal(c.Send1_3.Boolean,true)
set("Master","Boolean",true);equal(dsp["input.1.output.1.mute"].Boolean,true);equal(dsp["input.1.output.3.mute"].Boolean,false)
equal(dsp["input.2.output.3.mute"].Boolean,true);contains(c.Status.String,"Check MXA area")
a=state.layout;a.desk.x,a.desk.angle=9,90;a.mics[1].x,a.mics[1].y=9,3
set("InputTrim1","Value",-7);set("Level1_2","Value",-16)
code,state=command("save",2,"Presentation",a,state.hardware);equal(code,200,state.error)
equal(c.Master.Boolean,false);equal(c.Covered1_3.Boolean,true);equal(c.Covered1_1.Boolean,false)
equal(c.Level1_2.Value,-16);equal(c.InputTrim1.Value,-7);equal(c.Send1_1.Boolean,true)
local before=c.RoomLayoutData.String
local bad=json.decode(json.encode(a));bad.desk.x=-10
equal(command("apply",nil,nil,bad,h),400);equal(command("apply",nil,nil,a,h,old),409);equal(c.RoomLayoutData.String,before)
set("ActiveMXA","String","MXA 1");set("Address","String","192.0.2.26")
set("RoomSlot","Value",1);set("RoomRecall")
equal(c.IP1.String,"192.0.2.26");equal(c.Covered1_1.Boolean,true);equal(c.Covered1_3.Boolean,false)
equal(json.decode(c.RoomLayoutData.String).desk.angle,0);equal(c.Master.Boolean,false)
set("ReadMic");local mic=sockets[#sockets];mic:connected();mic:reply("MODEL MXA925");mic:reply("AUTO_COVERAGE ON");mic:reply("VAB 4")
mic:reply("01 CA_MUTE OFF");mic:reply("01 CA_DYNAMIC 1224 1724 1824 1324");local n=#mic.sent
set("TableDraft");equal(c.Xmin.Value,-5);equal(c.Xmax.Value,-1);equal(c.Ymin.Value,-3);equal(c.Ymax.Value,-1);equal(#mic.sent,n)
set("ApplyArea");mic:last("SET 01 CA_DYNAMIC 1024 1424 1424 1224")
mic:reply("01 CA_DYNAMIC 1024 1424 1424 1224");mic:last("GET 01 CA_DYNAMIC");mic:reply("01 CA_DYNAMIC 1024 1424 1424 1224")
set("Master","Boolean",true);equal(dsp["input.2.output.3.mute"].Boolean,false)
set("RoomSlot","Value",2);set("RoomRecall");equal(dsp["input.2.output.1.mute"].Boolean,true);contains(c.Status.String,"Check MXA area")
local durable={RoomLayoutData={String=c.RoomLayoutData.String},RoomPresetData1={String=c.RoomPresetData1.String},RoomPresetData2={String=c.RoomPresetData2.String},RoomSlot={Value=2}}
local _,cc,_,_,ss,request=connect(5,2,durable);ss("RoomRecall");local _,rest=request("GET","/state");equal(rest.presets[2],"Presentation")
equal(rest.layout.desk.angle,90);equal(#rest.layout.mics,5);equal(rest.layout.zones,2);equal(cc.Master.Boolean,false)
set("RoomServer","Boolean",false);equal(c.RoomURL.String,"");equal(e.roomListener.closed,true)
print("PASS: room transport, geometry, multiple speakers, routing, presets, persistence, hardware identity and MXA table readback")
