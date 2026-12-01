repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer and game.Players.LocalPlayer:FindFirstChild("DataLoaded")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Player = Players.LocalPlayer
local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")
local previous = getgenv().DwacTrackNotifier
if previous and previous.Stop then previous.Stop() end
local Runtime = {Running = true, Version = "2026.12.01-fruit-swords", Revision = 5, JobId = game.JobId, Threads = {}, Connections = {}, DeadBosses = {}, Stable = {}, Candidates = {}, ScanErrors = {}, SentCount = 0}
getgenv().DwacTrackNotifier = Runtime
local Config = getgenv().DwacNotifyConfig or {}
getgenv().DwacNotifyConfig = Config
for key, value in pairs({Url = "https://nf.quachlehuyy.workers.dev/notify", Token = "", ScanSeconds = 1,
    HeartbeatSeconds = 20, IdleHeartbeatSeconds = 60, ChangeDebounceSeconds = 3, DryRun = false, AutoResume = true}) do
    if Config[key] == nil then Config[key] = value end
end
Runtime.Source = getgenv().DwacNotifySource
getgenv().DwacNotifySource = nil
function Runtime.PrepareResume()
    if Config.AutoResume == false or Runtime.Queued then return Runtime.Queued == true end
    local queue = queue_on_teleport or queueonteleport
        or type(syn) == "table" and syn.queue_on_teleport
        or type(fluxus) == "table" and fluxus.queue_on_teleport
    if type(queue) ~= "function" or type(Runtime.Source) ~= "string" then
        Runtime.ResumeError = "Notify resume requires the bundled loader and queue_on_teleport"
        return false
    end
    local encoded,saved = pcall(HttpService.JSONEncode,HttpService,Config)
    if not encoded then Runtime.ResumeError="Could not save notifier configuration";return false end
    local boot = "repeat task.wait() until game:IsLoaded() and game.Players.LocalPlayer and game.Players.LocalPlayer:FindFirstChild('DataLoaded')\n"
        .. "local old=getgenv().DwacTrackNotifier\n"
        .. "if old and old.Running and old.Version=='2026.12.01-fruit-swords' and (old.Revision or 0)>=5 and old.JobId==game.JobId then return end\n"
        .. "getgenv().DwacNotifySource=" .. string.format("%q",Runtime.Source) .. "\n"
        .. "getgenv().DwacNotifyConfig=game:GetService('HttpService'):JSONDecode(" .. string.format("%q",saved) .. ")\n"
        .. "local run,message=loadstring(getgenv().DwacNotifySource);if run then run()else warn('[Dwac Track] '..tostring(message))end"
    local ok = pcall(queue,boot)
    Runtime.Queued = ok
    Runtime.ResumeError = not ok and "Could not queue notifier after teleport" or nil
    return ok
end
table.insert(Runtime.Connections,Player.OnTeleport:Connect(function(state)
    if Runtime.Running and state == Enum.TeleportState.Started then Runtime.PrepareResume()end
end))
-- Register before teleport starts; some executors close their queue during Started.
Runtime.PrepareResume()
local Sea = ({[2753915549]=1,[85211729168715]=1,[4442272183]=2,[79091703265657]=2,[7449423635]=3,[100117331123089]=3})[game.PlaceId] or 0
local BossSea = {["rip_indra True Form"]=3,["Dough King"]=3,["Cake Prince"]=3,["Soul Reaper"]=3,["Cake Queen"]=3,
    ["Darkbeard"]=2,["Cursed Captain"]=2,["Tyrant of the Skies"]=3}
local LegendarySwords = {Shisui=true,Saddi=true,Wando=true}
local BossWatches = setmetatable({}, {__mode = "k"})
local SeenDeaths = setmetatable({}, {__mode = "k"})
local DeathTimes = {}
local function RememberDeath(model, name)
    if not SeenDeaths[model] then
        SeenDeaths[model],Runtime.DeadBosses[name],DeathTimes[name] = true,true,os.clock()
    end
end
local function Spawn(callback)
    local thread = task.spawn(function()
        local ok, err = pcall(callback)
        if not ok and Runtime.Running then Runtime.LastError = tostring(err); warn("[Dwac Track] " .. tostring(err)) end
    end)
    Runtime.Threads[thread] = true
    return thread
end
function Runtime.Stop()
    Runtime.Running = false
    for _, connection in ipairs(Runtime.Connections) do pcall(function() connection:Disconnect() end) end
    for thread in pairs(Runtime.Threads) do if thread~=coroutine.running()and coroutine.status(thread)~="dead"then pcall(task.cancel,thread)end end
end
local function Night(hour) return hour >= 18 or hour < 5 end
local function BossName(name) return name:gsub("%s*%[.*$", ""):gsub("%s+$", "") end
local function Alive(model)
    local hum = model:IsA("Model") and model:FindFirstChildOfClass("Humanoid")
    return hum and hum.Health > 0 and model:FindFirstChild("HumanoidRootPart") ~= nil
end
local function WatchBoss(model, name)
    if BossWatches[model] then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local connection = hum.Died:Connect(function()
        if Runtime.Running then RememberDeath(model,name) end
    end)
    BossWatches[model] = connection
    table.insert(Runtime.Connections, connection)
end
local function ScanBosses()
    local events, seen = {}, {}
    -- EnemySpawns contains spawn points, not proof that a boss exists.
    for _, folder in pairs({Workspace:FindFirstChild("Enemies"), ReplicatedStorage}) do
        for _, model in ipairs(folder:GetChildren()) do
            local name = BossName(model.Name)
            if BossSea[name] == Sea and model:IsA("Model") then
                local hum = model:FindFirstChildOfClass("Humanoid")
                if Alive(model) then
                    WatchBoss(model, name)
                    if DeathTimes[name] and os.clock()-DeathTimes[name]>20 then Runtime.DeadBosses[name] = nil end
                    if not seen[name] and not Runtime.DeadBosses[name] then
                        seen[name] = true
                        events[#events+1] = {Name=name,Confirmed=true,Evidence="Alive"}
                    end
                elseif hum and hum.Health <= 0 then RememberDeath(model,name) end
            end
        end
    end
    return events
end
local function ReadMoonMessage(text,createdAt)
    if not Runtime.Running or type(text)~="string"then return false end
    local normalized=text:gsub("<.->",""):gsub("%s+"," "):match("^%s*(.-)%s*$"):lower()
    local active
    if normalized=="the light of a full moon peaks through the clouds."
        or normalized=="the light of a full moon peeks through the clouds."then active=true
    elseif normalized=="the full moon ends."then active=false
    else return false end
    local now=os.clock()
    createdAt=tonumber(createdAt)or now
    if createdAt>now+1 or now-createdAt>900 then return false end
    local old=Runtime.MoonSignal
    if old and createdAt<=old.At then return false end
    Runtime.MoonSignal={Active=active,At=createdAt,ExpiresAt=createdAt+900,JobId=game.JobId}
    Runtime.LastMoonMessage={Text=normalized,Active=active,Age=now-createdAt}
    return true
end
local function BindMoonMessages()
    local controllers=ReplicatedStorage:FindFirstChild("Controllers")
    local ui=controllers and controllers:FindFirstChild("UI")
    local module=ui and ui:FindFirstChild("NotificationFeed")
    if not module then return false end
    local ok,feed=pcall(require,module)
    if not ok or type(feed)~="table"or feed.IsInitialized~=true then return false end
    local signal=feed._OnEntriesChanged
    if not(signal and type(signal.Connect)=="function")then return false end
    if Runtime.MoonFeedSignal==signal then return true end
    if Runtime.MoonFeedConnection then Runtime.MoonFeedConnection:Disconnect()end
    Runtime.MoonFeedSignal=signal
    local lastId=0
    local function scan()
        if not Runtime.Running then return end
        for _,entry in ipairs(feed._Entries or {})do
            local id=tonumber(entry.Id)or 0
            if id>lastId then
                local notice=entry.Notification
                if type(notice)=="table"then ReadMoonMessage(notice.Text,entry.CreatedAt)end
                lastId=math.max(lastId,id)
            end
        end
    end
    Runtime.MoonFeedConnection=signal:Connect(function()
        local success,err=pcall(scan)
        if not success then Runtime.ScanErrors.MoonMessages=tostring(err)end
    end)
    table.insert(Runtime.Connections,Runtime.MoonFeedConnection)
    scan()
    return true
end
Runtime.ReadMoonMessage=ReadMoonMessage
Runtime.BindMoonMessages=BindMoonMessages

local function ScanMoon()
    local signal=Runtime.MoonSignal
    if signal and signal.JobId==game.JobId and os.clock()<signal.ExpiresAt then
        if signal.Active and Night(Lighting.ClockTime)then
            return {{MoonPhase="Full Moon",Confirmed=true,Evidence="ServerNotification"}}
        end
        if not signal.Active then return {}end
    end
    local phase = tonumber(Lighting:GetAttribute("MoonPhase"))
    local sky = Lighting:FindFirstChild("Sky") or Lighting:FindFirstChild("FantasySky")
    local texture = sky and tostring(sky.MoonTextureId):match("(%d+)$")
    local validPhase=phase and phase%1==0 and phase>=1 and phase<=8
    local full = validPhase and phase==5 or not validPhase and texture=="9709149431"
    local nextNight = phase == 4
    if full then
        if Night(Lighting.ClockTime) then return {{MoonPhase="Full Moon",Confirmed=true,Evidence="MoonPhase"}} end
        if Lighting.ClockTime >= 12 then return {{MoonPhase="Next Night",Confirmed=true,Evidence="MoonPhase"}} end
        return {}
    end
    if nextNight then return {{MoonPhase="Next Night",Confirmed=true,Evidence="MoonPhase"}} end
    if phase or texture then return {} end
end
local function ScanIsland(name, markerName)
    local map = Workspace:FindFirstChild("Map")
    if not map then return nil end
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local locations = origin and origin:FindFirstChild("Locations")
    if map:FindFirstChild(name) or (locations and locations:FindFirstChild(markerName)) then
        return {{Confirmed=true,Evidence="IslandModel"}}
    end
    return {}
end
local function FindCastleRaidMob(world)
    local enemies=world:FindFirstChild("Enemies")
    if not enemies then return nil end
    local names={["Pirate Millionaire"]=true,["Pistol Billionaire"]=true,["Dragon Crew Warrior"]=true,["Dragon Crew Archer"]=true}
    for _,mob in ipairs(enemies:GetChildren())do
        local name=BossName(mob.Name)
        local humanoid=mob:IsA("Model")and mob:FindFirstChildOfClass("Humanoid")
        local root=mob:FindFirstChild("HumanoidRootPart")
        local marked=mob:GetAttribute("CastleRaid")==true or mob:GetAttribute("IsCastleRaid")==true
        if (names[name]or marked)and humanoid and humanoid.Health>0 and root
            and not mob.Name:lower():find("boss",1,true) and not BossSea[name]
            and not name:lower():find("friend",1,true) and not name:lower():find("wraith",1,true)
            and not mob:FindFirstChild("Raid Client") then
            local delta=root.Position-Vector3.new(-5543,313,-2964)
            if math.abs(delta.Y)<140 and Vector3.new(delta.X,0,delta.Z).Magnitude<1000 then return mob end
        end
    end
end

local function ScanCastle()
    if Sea ~= 3 then return {} end
    if not Workspace:FindFirstChild("Enemies") then return nil end
    local mob=FindCastleRaidMob(Workspace)
    if not mob then return {} end
    local p=mob.HumanoidRootPart.Position
    return {{Name=BossName(mob.Name),Position={X=p.X,Y=p.Y,Z=p.Z},
        RaidMarked=mob:GetAttribute("CastleRaid")==true or mob:GetAttribute("IsCastleRaid")==true,
        Confirmed=true,Evidence="CastleRaidMob"}}
end
Runtime.ScanCastle=ScanCastle
Runtime.ScanMoon=ScanMoon

local function FruitLabel(value)
    if type(value) ~= "string" then return nil end
    local name=value:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+[Ff]ruit$", "")
    local half=(#name-1)/2
    if half%1==0 and name:sub(half+1,half+1)=="-" and name:sub(1,half)==name:sub(half+2) then
        name=name:sub(1,half)
    end
    if #name<2 or #name>64 or name=="Fruit" or not name:match("^[%w '%-()]+$") then return nil end
    return name
end
local function ScanFruits()
    local counts={}
    for _,item in ipairs(Workspace:GetChildren())do
        if item:IsA("Tool")or item:IsA("Model")then
            local original=item:GetAttribute("OriginalName")
            local handle=item:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart")and (original or item.Name:find("Fruit",1,true))then
                local name=FruitLabel(original)or FruitLabel(item.Name)
                if name then counts[name]=(counts[name]or 0)+1 end
            end
        end
    end
    local names={}
    for name in pairs(counts)do names[#names+1]=name end
    table.sort(names)
    local events={}
    for index=1,math.min(32,#names)do
        local name=names[index]
        events[#events+1]={Fruit=name,Count=counts[name],Confirmed=true,Evidence="WorldFruit"}
    end
    return events
end
local function ScanLegendarySword()
    if Sea~=2 then return {} end
    local ok,value=pcall(CommF.InvokeServer,CommF,"LegendarySwordDealer","1")
    if not ok then error("Legendary Sword Dealer query failed") end
    if value==nil or value==false or type(value)=="number"then return {}end
    if type(value)=="string"then
        local name=value:match("^%s*(.-)%s*$")
        if LegendarySwords[name]then return {{Sword=name,Confirmed=true,Evidence="LegendarySwordDealer"}}end
    end
    error("Unknown Legendary Sword Dealer response")
end
Runtime.ScanFruits=ScanFruits
Runtime.ScanLegendarySword=ScanLegendarySword

local function SortEvents(events)
    table.sort(events, function(a,b) return (a.Name or a.Haki or a.Sword or a.Fruit or a.MoonPhase or "") < (b.Name or b.Haki or b.Sword or b.Fruit or b.MoonPhase or "") end)
end
local function EventSignature(events)
    local stable={}
    for index,event in ipairs(events)do
        local value=table.clone(event)
        value.Position=nil
        stable[index]=value
    end
    return HttpService:JSONEncode(stable)
end
local function Observe(kind, callback)
    local ok, events = pcall(callback)
    if not ok or type(events) ~= "table" then
        Runtime.ScanErrors[kind] = not ok and tostring(events) or "Event data unavailable"
        return
    end
    Runtime.ScanErrors[kind] = nil
    SortEvents(events)
    local signature = EventSignature(events)
    local candidate = Runtime.Candidates[kind]
    if not candidate or candidate.Hash ~= signature then
        candidate = {Hash=signature,Since=os.clock(),Events=events}
        Runtime.Candidates[kind] = candidate
    end
    if not Runtime.Stable[kind] or os.clock()-candidate.Since >= Config.ChangeDebounceSeconds then
        -- Initial empty observations are safe; initial positives need the same debounce as changes.
        if #events == 0 or os.clock()-candidate.Since >= Config.ChangeDebounceSeconds then
            Runtime.Stable[kind] = {Hash=signature,Events=events,KnownAt=os.clock()}
        end
    elseif Runtime.Stable[kind].Hash == signature then Runtime.Stable[kind].KnownAt = os.clock() end
    local stable = Runtime.Stable[kind]
    if stable and stable.Hash == signature then stable.KnownAt = os.clock() end
end
local function Snapshot()
    local observations, hasEvents, hashParts, capturedDeaths = {}, false, {}, {}
    for _, kind in ipairs({"Rare Boss","Moon","Mirage","Castle","Island","Legendary","Fruit","Legendary Sword"}) do
        local stable = Runtime.Stable[kind]
        local knownFor = (kind == "Legendary" or kind == "Legendary Sword") and 45 or 5
        if stable and os.clock()-stable.KnownAt <= knownFor and (kind ~= "Legendary" or Runtime.HakiKnown) then
            local events = table.clone(stable.Events)
            if kind == "Rare Boss" then
                for name in pairs(Runtime.DeadBosses) do
                    events[#events+1] = {Name=name,Active=false,Confirmed=true,Evidence="Dead"}
                    capturedDeaths[name] = true
                end
                for index=#events,1,-1 do
                    if events[index].Active ~= false and Runtime.DeadBosses[events[index].Name] then table.remove(events,index) end
                end
            end
            SortEvents(events)
            observations[#observations+1] = {Type=kind,Events=events}
            hasEvents = hasEvents or #events > 0
            hashParts[#hashParts+1] = kind .. EventSignature(events)
        end
    end
    return observations,table.concat(hashParts,"|"),hasEvents,capturedDeaths
end
local function RequestFunction()
    if type(syn) == "table" and type(syn.request) == "function" then return syn.request end
    if type(http_request) == "function" then return http_request end
    if type(request) == "function" then return request end
    if type(http) == "table" and type(http.request) == "function" then return http.request end
    if type(fluxus) == "table" and type(fluxus.request) == "function" then return fluxus.request end
end
local session, sequence = HttpService:GenerateGUID(false), 0
local nextSend, lastSuccess, lastHash, failures, pending = 0, -math.huge, nil, 0, nil
Spawn(function()
    while Runtime.Running do
        Observe("Fruit",ScanFruits)
        if Sea == 2 or Sea == 3 then Observe("Rare Boss",ScanBosses) end
        if Sea == 3 then
            local connected,err=pcall(BindMoonMessages)
            if not connected then Runtime.ScanErrors.MoonMessages=tostring(err)end
            Observe("Moon",ScanMoon)
            Observe("Mirage",function() return ScanIsland("MysticIsland","Mirage Island") end)
            Observe("Island",function() return ScanIsland("PrehistoricIsland","Prehistoric Island") end)
            Observe("Castle",ScanCastle)
        end
        task.wait(math.max(0.5,tonumber(Config.ScanSeconds) or 1))
    end
end)
Spawn(function()
    while Runtime.Running and Sea==2 do
        local ok,events=pcall(ScanLegendarySword)
        if ok then
            Runtime.ScanErrors["Legendary Sword"]=nil
            Runtime.Stable["Legendary Sword"]={Hash=HttpService:JSONEncode(events),Events=events,KnownAt=os.clock()}
        else
            Runtime.ScanErrors["Legendary Sword"]=tostring(events)
        end
        task.wait(30)
    end
end)
Spawn(function()
    while Runtime.Running and (Sea == 2 or Sea == 3) do
        local ok, value = pcall(CommF.InvokeServer,CommF,"ColorsDealer","1")
        Runtime.HakiKnown = ok and (value == nil or value == false or type(value) == "number" or type(value) == "string")
        if Runtime.HakiKnown then
            local events = {}
            if type(value) == "string" and #value >= 3 and #value <= 72 and not tonumber(value)
                and not value:find("[<>\n\r]") and not value:lower():find("not available",1,true)
                and not value:lower():find("come back",1,true) and not value:lower():find("don't",1,true) then
                events[1] = {Haki=value,Confirmed=true,Evidence="ColorsDealer"}
            end
            SortEvents(events)
            Runtime.Stable.Legendary = {Hash=HttpService:JSONEncode(events),Events=events,KnownAt=os.clock()}
        end
        task.wait(30)
    end
end)
Spawn(function()
    while Runtime.Running do
        task.wait(0.25)
        if Sea == 0 or game.JobId == "" or os.clock() < nextSend then continue end
        local observations, hash, active, deaths = Snapshot()
        local heartbeat = active and Config.HeartbeatSeconds or Config.IdleHeartbeatSeconds
        if not pending and hash == lastHash and os.clock()-lastSuccess < heartbeat then continue end
        if pending and os.clock()-pending.CreatedAt > 40 then pending = nil end
        if not pending then
            sequence += 1
            pending = {CreatedAt=os.clock(),Hash=hash,Deaths=deaths,Body={Version=2,JobId=game.JobId,PlaceId=game.PlaceId,
                ReporterId=tostring(Player.UserId),SessionId=session,Sequence=sequence,SentAt=DateTime.now().UnixTimestampMillis,
                Players={Count=Players.NumPlayers,Max=Players.MaxPlayers},ClockTime=Lighting.ClockTime,Observations=observations}}
        end
        local captured = pending
        if Config.DryRun then
            Runtime.LastPayload, Runtime.LastError = captured.Body, nil
            lastHash,lastSuccess,pending,nextSend = captured.Hash,os.clock(),nil,os.clock()+3
            for name in pairs(captured.Deaths) do Runtime.DeadBosses[name] = nil end
            continue
        end
        local requestFunc = RequestFunction()
        if not requestFunc then Runtime.LastError="HTTP request function unavailable"; nextSend=os.clock()+60; continue end
        local headers = {["Content-Type"]="application/json"}
        if Config.Token ~= "" then headers["X-Dwac-Notify-Key"] = Config.Token end
        Runtime.LastAttemptAt = os.clock()
        local ok, response = pcall(requestFunc,{Url=Config.Url,Method="POST",Headers=headers,Body=HttpService:JSONEncode(captured.Body),Timeout=10})
        local status = ok and type(response) == "table" and tonumber(response.StatusCode or response.Status)
        local decoded
        if status and type(response.Body) == "string" then
            local parsed, data = pcall(HttpService.JSONDecode,HttpService,response.Body or "")
            if parsed and type(data) == "table" then decoded=data end
        end
        Runtime.LastResponse = {Status=status,Ok=decoded and decoded.ok==true,
            Schema=decoded and decoded.schemaVersion,NotificationsQueued=decoded and decoded.notificationsQueued,
            Duplicate=decoded and decoded.duplicate,Error=decoded and decoded.error}
        if status and status>=200 and status<300 and decoded and decoded.ok==true and decoded.schemaVersion==2 then
            Runtime.LastPayload,Runtime.LastError = captured.Body,nil
            Runtime.LastSuccessAt,Runtime.SentCount = os.clock(),Runtime.SentCount+1
            lastHash,lastSuccess,pending,failures,nextSend = captured.Hash,os.clock(),nil,0,os.clock()+3
            for name in pairs(captured.Deaths) do Runtime.DeadBosses[name] = nil end
        else
            failures = math.min(failures+1,5)
            Runtime.LastError = "Notify rejected: " .. tostring(status or "network error")
                .. (decoded and type(decoded.error)=="string" and " - "..decoded.error or "")
            local retry = math.min(60,3*2^failures)
            if status == 400 or status == 401 or status == 403 then pending=nil; retry=60 end
            if status == 429 then
                local h = response.Headers or {}
                retry = math.clamp(tonumber(h["Retry-After"] or h["retry-after"]) or retry,3,60)
            end
            nextSend = os.clock()+retry
        end
    end
end)
