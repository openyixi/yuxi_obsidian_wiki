-- Three-finger horizontal swipes while a Windows Barrier screen is active.
-- Returns to unmodified macOS gesture behavior when the pointer returns to Mac.
local M = {}
local log = hs.logger.new('BarrierGesture', 'info')
local base = os.getenv('HOME') .. '/barrier-gestures/'
local barrierLog = os.getenv('HOME') .. '/barrier-repair-20261114/barrier.log'
local windows = {zhangyuxi=true, zyx=true}
local remote = false
local activeScreen = 'unknown'
local enabled = hs.settings.get("barrierWindowsGesturesEnabled") == true
local sequence = nil
local lastLog = nil
local task = nil
local tapsSeen, triplesSeen = 0, 0
local diagnostics={types={},touchCounts={},remoteEvents=0,dispatches=0,lastTouch=nil,lastExit=nil,lastError=nil}
local menu = hs.menubar.new()
local gestureTypes = hs.eventtap.event.types

local function notify(s)
    log.i(s)
    hs.alert.show(s, 1.5)
end
local shortcutState=nil
local shortcutTask=nil
local function syncShortcuts(on)
    local value=on and 1 or 0
    if value==shortcutState then return end
    shortcutState=value
    shortcutTask=hs.task.new('/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli',function(code,stdout,stderr)
        diagnostics.shortcutSyncExit=code
        if code~=0 then shortcutState=nil;diagnostics.shortcutSyncError=stderr end
    end,{'--set-variables','{"barrier_windows_shortcuts":'..value..'}'})
    shortcutTask:start()
end
local function refreshState()
    local f=io.open(barrierLog,'r')
    if not f then remote=false; activeScreen='log unavailable';syncShortcuts(false);return end
    local size=f:seek('end')
    f:seek('set',math.max(0,size-65536))
    local text=f:read('*a');f:close()
    if text==lastLog then syncShortcuts(remote);return end
    lastLog=text
    local target='unknown'
    for line in text:gmatch('[^\r\n]+') do
        local nextScreen=line:match('switch from ".-" to "(.-)"')
        if nextScreen then target=nextScreen end
        if line:find('started server',1,true) or line:find('stopped server',1,true)
          or line:find('disconnected',1,true) or line:find('ERROR:',1,true) then
            target='unknown'
        end
        if line:find('entering screen',1,true) then target='ZhangMacBook-Pro.local' end
    end
    activeScreen=target
    remote=windows[target]==true
    syncShortcuts(remote)
end
local function sendDesktop(direction)
    local dispatchStarted=hs.timer.secondsSinceEpoch()
    refreshState()
    if not (enabled and remote) then return end
    if task and task:isRunning() then return end
    task=hs.task.new(base..'barrier-desktop-key',function(code,stdout,stderr)
        diagnostics.lastExit=code;diagnostics.lastError=stderr
        diagnostics.lastKeyTaskMs=math.floor((hs.timer.secondsSinceEpoch()-dispatchStarted)*1000)
        if code~=0 then notify('Windows shortcut failed: '..tostring(stderr)) end
    end,{direction})
    if not task:start() then notify('Cannot start Windows shortcut helper') end
    diagnostics.dispatches=diagnostics.dispatches+1
    log.i('desktop '..direction..' -> '..activeScreen)
end
local rawCount,lastRawAt=0,0
local rawSequence=nil
local readerBuffer=''
diagnostics.rawFrames=0;diagnostics.rawMaxFingers=0;diagnostics.rawTriples=0
local function onRaw(frame)
    diagnostics.rawFrames=diagnostics.rawFrames+1
    diagnostics.rawMaxFingers=math.max(diagnostics.rawMaxFingers,frame.count or 0)
    diagnostics.lastRaw=frame
    if frame.wall then
        diagnostics.lastTransportMs=math.floor(math.max(0,hs.timer.secondsSinceEpoch()-frame.wall)*1000)
        diagnostics.maxTransportMs=math.max(diagnostics.maxTransportMs or 0,diagnostics.lastTransportMs)
    end
    rawCount=frame.count or 0;lastRawAt=hs.timer.secondsSinceEpoch()
    if rawCount~=3 then rawSequence=nil;return end
    diagnostics.rawTriples=diagnostics.rawTriples+1
    if not(enabled and remote) then rawSequence=nil;return end
    if not rawSequence then rawSequence={x=frame.x,y=frame.y,fired=false,started=hs.timer.secondsSinceEpoch()} end
    local dx,dy=frame.x-rawSequence.x,frame.y-rawSequence.y
    if not rawSequence.fired and math.abs(dx)>=0.05 and math.abs(dx)>math.abs(dy)*1.5 then
        rawSequence.fired=true
        diagnostics.lastRecognitionMs=math.floor((hs.timer.secondsSinceEpoch()-rawSequence.started)*1000)
        triplesSeen=triplesSeen+1
        sendDesktop(dx<0 and 'right' or 'left')
    end
end
local function onGesture(event)
    tapsSeen=tapsSeen+1
    local t=event:getType(true)
    diagnostics.types[t]=(diagnostics.types[t] or 0)+1
    if remote then diagnostics.remoteEvents=diagnostics.remoteEvents+1 end
    return enabled and remote and rawCount>=3 and hs.timer.secondsSinceEpoch()-lastRawAt<0.3
end
M.reader=hs.task.new(base..'trackpad-frames',function(code,stdout,stderr)
    diagnostics.readerExit=code;diagnostics.readerError=stderr
end,function(task,stdout,stderr)
    if stderr and #stderr>0 then diagnostics.readerMessage=stderr end
    readerBuffer=readerBuffer..(stdout or '')
    while true do
        local pos=readerBuffer:find('\n',1,true)
        if not pos then break end
        local line=readerBuffer:sub(1,pos-1);readerBuffer=readerBuffer:sub(pos+1)
        local ok,frame=pcall(hs.json.decode,line)
        if ok and frame and frame.count then onRaw(frame) end
    end
    return true
end,{})
M.reader:start()
M.tap=hs.eventtap.new({gestureTypes.gesture},onGesture)
M.timer=hs.timer.doEvery(0.1,function()
    refreshState()
    if enabled and hs.accessibilityState() and not M.tap:isEnabled() then M.tap:start() end
end)
refreshState()
M.tap:start()
if menu then
    menu:setTitle('↔︎')
    menu:setTooltip('Barrier Windows desktop gestures (test)')
    menu:setMenu(function()
        refreshState()
        return {
            {title='Windows gestures: '..(enabled and 'ON' or 'OFF'),checked=enabled,fn=function()
                enabled=not enabled;sequence=nil
                hs.settings.set("barrierWindowsGesturesEnabled",enabled)
                notify('Windows gestures '..(enabled and 'ON' or 'OFF'))
            end},
            {title='Current screen: '..activeScreen,disabled=true},
            {title='Gesture events: '..tapsSeen..' / three fingers: '..triplesSeen,disabled=true},
            {title='Test previous desktop',fn=function() sendDesktop('left') end},
            {title='Test next desktop',fn=function() sendDesktop('right') end},
            {title='Stop gesture bridge',fn=function() M.stop() end}
        }
    end)
end
function M.enable(value)
    enabled=value==true;sequence=nil
    hs.settings.set("barrierWindowsGesturesEnabled",enabled)
    return enabled
end
function M.status() return {enabled=enabled,remote=remote,screen=activeScreen,events=tapsSeen,triples=triplesSeen,diagnostics=diagnostics} end
function M.test(direction) sendDesktop(direction) end
function M.stop()
    enabled=false
    M.tap:stop();M.timer:stop()
    if M.reader and M.reader:isRunning() then M.reader:terminate() end
    if menu then menu:delete();menu=nil end
    notify('Barrier gesture bridge stopped')
end
hs.shutdownCallback=function()
    if M.reader and M.reader:isRunning() then M.reader:terminate() end
    hs.execute("'/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli' --set-variables '{\"barrier_windows_shortcuts\":0}'")
end
log.i('Loaded with Windows gestures '..(enabled and 'ON' or 'OFF'))
return M
