-- Bee Swarm Simulator — Auto Farm (Field Drawer) + Auto Convert (Hive)
if _G.__BSS_SCRIPT_RUNNING then
    pcall(function()
        if type(_G.__BSS_SCRIPT_SHUTDOWN) == "function" then
            _G.__BSS_SCRIPT_SHUTDOWN()
        end
    end)
    task.wait(0.15)
end
_G.__BSS_SCRIPT_RUNNING = true

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local CoreGui           = game:GetService("CoreGui")
local VirtualUser       = nil
pcall(function() VirtualUser = game:GetService("VirtualUser") end)
local VirtualInputMgr   = nil
pcall(function() VirtualInputMgr = game:GetService("VirtualInputManager") end)

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PG = LP:WaitForChild("PlayerGui", 20)

local Events          = ReplicatedStorage:WaitForChild("Events", 15)
local ToolCollect     = Events and Events:FindFirstChild("ToolCollect")
local HiveCommand     = Events and Events:FindFirstChild("PlayerHiveCommand")
local ClaimHiveEv     = Events and Events:FindFirstChild("ClaimHive")
local RetrieveStatsRF = Events and Events:FindFirstChild("RetrievePlayerStats")
local GiveQuestEv     = Events and Events:FindFirstChild("GiveQuest")
local GivePoolEv      = Events and Events:FindFirstChild("GiveQuestFromPool")
local CompleteQuestEv = Events and Events:FindFirstChild("CompleteQuest")
local CompletePoolEv  = Events and Events:FindFirstChild("CompleteQuestFromPool")
local ToyEventEv      = Events and Events:FindFirstChild("ToyEvent")

local Active = true
local Conns = {}
local function addConn(c)
    if c then table.insert(Conns, c) end
    return c
end

-- All 17 main-map FlowerZones ordered cleanly by area/tier
local FIELDS = {
    { name = "Sunflower Field",    tag = "0🐝"  },
    { name = "Dandelion Field",    tag = "0🐝"  },
    { name = "Mushroom Field",     tag = "0🐝"  },
    { name = "Blue Flower Field",  tag = "0🐝"  },
    { name = "Clover Field",       tag = "0🐝"  },
    { name = "Spider Field",       tag = "5🐝"  },
    { name = "Strawberry Field",   tag = "5🐝"  },
    { name = "Bamboo Field",       tag = "5🐝"  },
    { name = "Pineapple Patch",    tag = "10🐝" },
    { name = "Stump Field",        tag = "10🐝" },
    { name = "Cactus Field",       tag = "15🐝" },
    { name = "Pumpkin Patch",      tag = "15🐝" },
    { name = "Pine Tree Forest",   tag = "15🐝" },
    { name = "Rose Field",         tag = "15🐝" },
    { name = "Mountain Top Field", tag = "25🐝" },
    { name = "Coconut Field",      tag = "35🐝" },
    { name = "Pepper Patch",       tag = "35🐝" },
}

local State = {
    AutoFarm         = true,
    AutoConvert      = true,
    CollectTokens    = true,
    AllTokens        = false,
    AutoWealthClock  = false,
    AutoQuest        = false,
    AutoCollectQuest = false,
    AutoGetQuest     = false,
    AutoAttach       = true,
    AutoClaimHive    = true,
    Minimized        = false,
    SelectedField = "Pepper Patch",
    SavedField = "Pepper Patch",
    DrawerOpen       = false,
    ForceConvert     = false,
    Converting       = false,
    Status           = "Gotowy. Wybierz krainę z szuflady i włącz Auto Farm.",
    QuestStatus      = "Questy: Wyłączone (wszystkie 3 opcje OFF)",
    ConvertedRuns    = 0,
    QuestsDone       = 0,
    QuestsTaken      = 0,
}
local RecentlyTouchedTokens = {} -- [BasePart] = os.clock()

local HttpService = game:GetService("HttpService")
local CONFIG_FILE = "BSS_AutoFarm_Config.json"

local function isValidFieldName(fname)
    for _, f in ipairs(FIELDS) do
        if f.name == fname then return true end
    end
    return false
end

local function saveConfig(activeFlag)
    if type(writefile) ~= "function" then return end
    pcall(function()
        local payload = {
            selectedField    = State.SavedField or State.SelectedField,
            autoFarm         = State.AutoFarm == true,
            autoConvert      = State.AutoConvert == true,
            collectTokens    = State.CollectTokens == true,
            allTokens        = State.AllTokens == true,
            autoWealthClock  = State.AutoWealthClock == true,
            autoQuest        = State.AutoQuest == true,
            autoCollectQuest = State.AutoCollectQuest == true,
            autoGetQuest     = State.AutoGetQuest == true,
            autoAttach       = State.AutoAttach == true,
            autoClaimHive    = State.AutoClaimHive == true,
            minimized        = State.Minimized == true,
            activeSession    = (activeFlag ~= false),
            ts               = os.time(),
        }
        writefile(CONFIG_FILE, HttpService:JSONEncode(payload))
    end)
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
    if not isfile(CONFIG_FILE) then return end
    local ok, dec = pcall(function()
        return HttpService:JSONDecode(readfile(CONFIG_FILE))
    end)
    if not (ok and type(dec) == "table") then return end

    if type(dec.selectedField) == "string" and isValidFieldName(dec.selectedField) then
        State.SavedField = dec.selectedField
        State.SelectedField = dec.selectedField
    end
    if type(dec.autoConvert) == "boolean" then State.AutoConvert = dec.autoConvert end
    if type(dec.collectTokens) == "boolean" then State.CollectTokens = dec.collectTokens end
    if type(dec.allTokens) == "boolean" then State.AllTokens = dec.allTokens end
    if type(dec.autoWealthClock) == "boolean" then State.AutoWealthClock = dec.autoWealthClock end
    if type(dec.autoAttach) == "boolean" then State.AutoAttach = dec.autoAttach end
    if type(dec.autoClaimHive) == "boolean" then State.AutoClaimHive = dec.autoClaimHive end
    if type(dec.minimized) == "boolean" then State.Minimized = dec.minimized end

    local fresh = (os.time() - (tonumber(dec.ts) or 0)) < 7200
    if dec.activeSession == true and fresh then
        if type(dec.autoFarm) == "boolean" then State.AutoFarm = dec.autoFarm end
        if type(dec.autoQuest) == "boolean" then State.AutoQuest = dec.autoQuest end
        if type(dec.autoCollectQuest) == "boolean" then State.AutoCollectQuest = dec.autoCollectQuest end
        if type(dec.autoGetQuest) == "boolean" then State.AutoGetQuest = dec.autoGetQuest end
        if State.AutoFarm or State.AutoQuest or State.AutoCollectQuest or State.AutoGetQuest then
            State.Status = "🔄 Auto-Attach: wznowiono (" .. State.SelectedField .. ")"
            if State.AutoQuest then
                State.QuestStatus = "📜 Wznowiono Auto Quest po rejoinie..."
            end
        end
    end
    State.AutoFarm = true
    State.SelectedField = "Pepper Patch"
    State.SavedField = "Pepper Patch"
end

loadConfig()
saveConfig(true)

local ClaimingHiveNow = false

local function isFarmingActive()
    return State.AutoFarm or State.AutoQuest
end

local function isAnyLoopActive()
    return State.AutoFarm or State.ForceConvert or State.AutoQuest or State.AutoCollectQuest or State.AutoGetQuest or State.AutoWealthClock or ClaimingHiveNow
end

-- ============================================================================
-- STATS, FIELD & HIVE HELPERS
-- ============================================================================
local function getCoreStats()
    local cs = LP:FindFirstChild("CoreStats")
    if not cs then return 0, 1, 0 end
    local pol = cs:FindFirstChild("Pollen")
    local cap = cs:FindFirstChild("Capacity")
    local hon = cs:FindFirstChild("Honey")
    return (pol and pol.Value or 0), math.max(1, (cap and cap.Value or 1)), (hon and hon.Value or 0)
end

local function formatNum(n)
    n = math.floor(tonumber(n) or 0)
    if n >= 1e9 then return string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then return string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then return string.format("%.1fK", n / 1e3)
    end
    return tostring(n)
end

local function getCharParts()
    local ch = LP.Character
    if not ch then return nil, nil end
    return ch:FindFirstChild("HumanoidRootPart"), ch:FindFirstChildOfClass("Humanoid")
end

local function getFieldBounds(fieldName)
    local fz = workspace:FindFirstChild("FlowerZones")
    local part = fz and fz:FindFirstChild(fieldName)
    if not part then return nil, nil end
    if part:IsA("BasePart") then
        return part.Position, part.Size
    end
    local ok, cf, sz = pcall(function() return part:GetBoundingBox() end)
    if ok and cf then return cf.Position, sz end
    return nil, nil
end

local function findMyHive()
    local hc = workspace:FindFirstChild("Honeycombs")
    if not hc then return nil, nil end
    for _, hive in ipairs(hc:GetChildren()) do
        local owner = hive:FindFirstChild("Owner")
        if owner and owner:IsA("ObjectValue") and owner.Value == LP then
            local sp = hive:FindFirstChild("SpawnPos")
            local pos = (sp and sp:IsA("CFrameValue")) and sp.Value.Position or nil
            if not pos then
                local plat = hive:FindFirstChild("Platform")
                if plat and plat:IsA("ObjectValue") and plat.Value and plat.Value:IsA("BasePart") then
                    pos = plat.Value.Position
                end
            end
            return hive, pos
        end
    end
    -- Fallback: LP.SpawnPos if valid (not -100000)
    local lpsp = LP:FindFirstChild("SpawnPos")
    if lpsp and lpsp:IsA("CFrameValue") and lpsp.Value.Position.Y > -1000 then
        return nil, lpsp.Value.Position
    end
    return nil, nil
end

local function setCharNoclip(enable)
    local ch = LP.Character
    if not ch then return end
    for _, d in ipairs(ch:GetDescendants()) do
        if d:IsA("BasePart") then
            if enable then
                d.CanCollide = false
            elseif d.Name == "Torso" or d.Name == "UpperTorso" or d.Name == "LowerTorso" or d.Name == "HumanoidRootPart" then
                d.CanCollide = true
            end
        end
    end
end

local function zeroVel(root)
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

-- Smooth anti-stuck glide between Hive and Field (or inside map)
local function glideToPos(targetPos, speedStuds, stopIfFn)
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then return false end

    local dest = Vector3.new(targetPos.X, targetPos.Y + 3.2, targetPos.Z)
    local cur = root.Position
    local totalDist = (dest - cur).Magnitude
    if totalDist <= 5 then
        root.CFrame = CFrame.new(dest)
        zeroVel(root)
        return true
    end

    local spd = math.max(80, tonumber(speedStuds) or 165)
    local highY = math.max(cur.Y, dest.Y) + (totalDist > 90 and 18 or 4)
    local prevT = os.clock()
    local maxEnd = prevT + math.clamp(totalDist / spd + 4.0, 2.0, 35.0)
    local phase = (totalDist > 90) and 1 or 2 -- 1=climb, 2=cruise horizontally, 3=drop

    while Active and isAnyLoopActive() and os.clock() < maxEnd do
        if stopIfFn and stopIfFn() then
            setCharNoclip(false)
            return false
        end
        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then
            setCharNoclip(false)
            return false
        end

        setCharNoclip(true)
        local now = os.clock()
        local dt = math.min(now - prevT, 0.05)
        prevT = now

        local nextTarget = dest
        if phase == 1 then
            nextTarget = Vector3.new(cur.X, highY, cur.Z)
            if math.abs(highY - cur.Y) <= 3 then phase = 2 end
        elseif phase == 2 then
            nextTarget = Vector3.new(dest.X, highY, dest.Z)
            local horiz = Vector2.new(dest.X - cur.X, dest.Z - cur.Z).Magnitude
            if horiz <= 4 then phase = 3 end
        end

        local diff = nextTarget - cur
        local rem = diff.Magnitude
        local step = spd * dt
        if rem <= step then
            cur = nextTarget
            if phase == 3 or (cur - dest).Magnitude < 4 then
                root.CFrame = CFrame.new(dest)
                zeroVel(root)
                setCharNoclip(false)
                return true
            end
        else
            cur = cur + diff.Unit * step
        end

        root.CFrame = CFrame.new(cur)
        zeroVel(root)
        RunService.Heartbeat:Wait()
    end

    setCharNoclip(false)
    root = select(1, getCharParts())
    if root then
        root.CFrame = CFrame.new(dest)
        zeroVel(root)
    end
    return true
end

local function ensureClaimedHive()
    if ClaimingHiveNow then return findMyHive() end
    local hive, pos = findMyHive()
    if pos then return hive, pos end

    ClaimingHiveNow = true
    -- Wait for character & Honeycombs to finish spawning after server rejoin
    local waitUntil = os.clock() + 12.0
    while Active and os.clock() < waitUntil do
        local root, hum = getCharParts()
        local hcCheck = workspace:FindFirstChild("Honeycombs")
        if root and hum and hum.Health > 0 and hcCheck and #hcCheck:GetChildren() > 0 then
            break
        end
        State.Status = "⏳ Ładuję postać i ule po wejściu..."
        task.wait(0.3)
    end

    hive, pos = findMyHive()
    if pos then
        ClaimingHiveNow = false
        return hive, pos
    end

    local hc = workspace:FindFirstChild("Honeycombs")
    if not hc then
        ClaimingHiveNow = false
        return nil, nil
    end

    local freeHives = {}
    for _, h in ipairs(hc:GetChildren()) do
        local owner = h:FindFirstChild("Owner")
        local hid = h:FindFirstChild("HiveID")
        local sp = h:FindFirstChild("SpawnPos")
        if owner and owner.Value == nil and hid and sp and sp:IsA("CFrameValue") then
            table.insert(freeHives, { model = h, owner = owner, hid = hid.Value, pos = sp.Value.Position })
        end
    end
    table.sort(freeHives, function(a, b) return a.hid < b.hid end)

    for _, fh in ipairs(freeHives) do
        if not Active then break end
        if fh.owner.Value == nil then
            State.Status = "🏠 Lecę zająć wolny ul #" .. tostring(fh.hid) .. "..."
            glideToPos(fh.pos, 165)
            task.wait(0.3)
            if ClaimHiveEv then
                pcall(function() ClaimHiveEv:FireServer(fh.hid) end)
            end
            task.wait(0.45)
            hive, pos = findMyHive()
            if not pos then
                -- Fallback: press E / click ActivateButton while standing on hive pad (PC & phone)
                if VirtualInputMgr then
                    pcall(function()
                        VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                        task.wait(0.06)
                        VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                    end)
                end
                pcall(function()
                    local sg = PG and PG:FindFirstChild("ScreenGui")
                    local ab = sg and sg:FindFirstChild("ActivateButton")
                    if ab and ab.Visible then
                        if type(firesignal) == "function" then
                            pcall(firesignal, ab.MouseButton1Click)
                            pcall(firesignal, ab.Activated)
                        end
                        if VirtualInputMgr then
                            local p = ab.AbsolutePosition + ab.AbsoluteSize * 0.5
                            local cx, cy = math.floor(p.X), math.floor(p.Y)
                            if cx > 0 and cy > 0 then
                                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                                task.wait(0.04)
                                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                            end
                        end
                    end
                end)
                task.wait(0.5)
                hive, pos = findMyHive()
            end
            if pos then
                State.Status = "✅ Zajęto ul #" .. tostring(fh.hid) .. "! Budzę pszczoły..."
                task.wait(0.9)
                ClaimingHiveNow = false
                return hive, pos
            end
        end
    end

    ClaimingHiveNow = false
    return nil, nil
end

-- ============================================================================
-- FAST TOKEN & FIELD HELPERS (STRICTLY INSIDE SELECTED FIELD, ZERO WAIT)
-- ============================================================================
local function getFieldStandY(fieldPos, fieldSize)
    return fieldPos.Y + ((fieldSize and fieldSize.Y or 1) * 0.5) + 2.8
end

local function isInsideField(pos, fieldPos, fieldSize, margin)
    local m = margin or 0.48
    return math.abs(pos.X - fieldPos.X) <= (fieldSize.X * m)
        and math.abs(pos.Z - fieldPos.Z) <= (fieldSize.Z * m)
        and math.abs(pos.Y - fieldPos.Y) <= 20
end

local function findNearestFieldToken(fieldPos, fieldSize, myPos)
    local coll = workspace:FindFirstChild("Collectibles")
    if not coll then return nil, nil end

    local now = os.clock()
    for part, t in pairs(RecentlyTouchedTokens) do
        if (now - t) > 0.55 or not part.Parent then
            RecentlyTouchedTokens[part] = nil
        end
    end

    local halfX = fieldSize.X * 0.47
    local halfZ = fieldSize.Z * 0.47
    local bestTok, bestPos, bestDist = nil, nil, 99999

    for _, tok in ipairs(coll:GetChildren()) do
        if tok:IsA("BasePart") and tok.Transparency < 0.7 and not RecentlyTouchedTokens[tok] then
            local tp = tok.Position
            if math.abs(tp.X - fieldPos.X) <= halfX
                and math.abs(tp.Z - fieldPos.Z) <= halfZ
                and math.abs(tp.Y - fieldPos.Y) <= 18 then
                local dx = tp.X - myPos.X
                local dz = tp.Z - myPos.Z
                local d = math.sqrt(dx * dx + dz * dz)
                if d < bestDist then
                    bestDist = d
                    bestTok = tok
                    bestPos = tp
                end
            end
        end
    end
    return bestTok, bestPos
end

-- Blazing-fast smooth glide directly to a token inside the active field (zero artificial pause!)
local function dashToFieldToken(tok, fieldPos, fieldSize)
    if not (tok and tok.Parent) then return end
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then return end

    local speed = 215
    local prevT = os.clock()
    local endT = prevT + 1.25

    while Active and isFarmingActive() and not State.ForceConvert and os.clock() < endT do
        if not tok.Parent or tok.Transparency >= 0.7 then break end
        local tp = tok.Position
        if not isInsideField(tp, fieldPos, fieldSize, 0.49) then break end

        local pol, cap = getCoreStats()
        if State.AutoConvert and cap > 0 and pol >= cap * 0.99 then break end

        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        local standY = getFieldStandY(fieldPos, fieldSize)
        local dest = Vector3.new(tp.X, standY, tp.Z)
        local cur = root.Position
        local flatDist = math.sqrt((dest.X - cur.X)^2 + (dest.Z - cur.Z)^2)
        if flatDist <= 3.8 then
            RecentlyTouchedTokens[tok] = os.clock()
            break
        end

        local now = os.clock()
        local dt = math.min(now - prevT, 0.05)
        prevT = now

        local diff = dest - cur
        local step = speed * dt
        local nextPos = (diff.Magnitude <= step) and dest or (cur + diff.Unit * step)
        -- Clamp strictly inside field bounds
        nextPos = Vector3.new(
            math.clamp(nextPos.X, fieldPos.X - fieldSize.X * 0.47, fieldPos.X + fieldSize.X * 0.47),
            standY,
            math.clamp(nextPos.Z, fieldPos.Z - fieldSize.Z * 0.47, fieldPos.Z + fieldSize.Z * 0.47)
        )
        root.CFrame = CFrame.new(nextPos)
        zeroVel(root)
        RunService.Heartbeat:Wait()
    end

    RecentlyTouchedTokens[tok] = os.clock()
end

-- Nearest token anywhere around the player (ignores field boundaries)
local function findNearestAnyToken(myPos, maxDist)
    local coll = workspace:FindFirstChild("Collectibles")
    if not coll then return nil, nil end

    local now = os.clock()
    for part, t in pairs(RecentlyTouchedTokens) do
        if (now - t) > 0.55 or not part.Parent then
            RecentlyTouchedTokens[part] = nil
        end
    end

    local limit = maxDist or 150
    local bestTok, bestPos, bestDist = nil, nil, limit

    for _, tok in ipairs(coll:GetChildren()) do
        if tok:IsA("BasePart") and tok.Transparency < 0.7 and not RecentlyTouchedTokens[tok] then
            local tp = tok.Position
            if math.abs(tp.Y - myPos.Y) <= 45 then
                local dx = tp.X - myPos.X
                local dz = tp.Z - myPos.Z
                local d = math.sqrt(dx * dx + dz * dz)
                if d < bestDist then
                    bestDist = d
                    bestTok = tok
                    bestPos = tp
                end
            end
        end
    end
    return bestTok, bestPos
end

local function dashToAnyToken(tok)
    if not (tok and tok.Parent) then return end
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then return end

    local speed = 215
    local prevT = os.clock()
    local endT = prevT + 1.35

    while Active and (State.AllTokens or isFarmingActive()) and not State.ForceConvert and not BusyWithQuestAction and os.clock() < endT do
        if not tok.Parent or tok.Transparency >= 0.7 then break end
        local tp = tok.Position

        local pol, cap = getCoreStats()
        if isFarmingActive() and State.AutoConvert and cap > 0 and pol >= cap * 0.99 then break end

        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        local dest = Vector3.new(tp.X, tp.Y + 2.5, tp.Z)
        local cur = root.Position
        local flatDist = math.sqrt((dest.X - cur.X)^2 + (dest.Z - cur.Z)^2)
        if flatDist <= 3.8 then
            RecentlyTouchedTokens[tok] = os.clock()
            break
        end

        local now = os.clock()
        local dt = math.min(now - prevT, 0.05)
        prevT = now

        local diff = dest - cur
        local step = speed * dt
        local nextPos = (diff.Magnitude <= step) and dest or (cur + diff.Unit * step)
        root.CFrame = CFrame.new(nextPos)
        zeroVel(root)
        RunService.Heartbeat:Wait()
    end

    RecentlyTouchedTokens[tok] = os.clock()
end

local function getActivateButtonText()
    local txt = ""
    local vis = false
    local abRef = nil
    pcall(function()
        local sg = PG and PG:FindFirstChild("ScreenGui")
        local ab = sg and sg:FindFirstChild("ActivateButton")
        if ab and ab.Visible then
            vis = true
            abRef = ab
            if (ab:IsA("TextButton") or ab:IsA("TextLabel")) and tostring(ab.Text or "") ~= "" then
                txt = tostring(ab.Text)
            else
                for _, d in ipairs(ab:GetDescendants()) do
                    if (d:IsA("TextLabel") or d:IsA("TextButton")) and tostring(d.Text or "") ~= "" then
                        txt = tostring(d.Text)
                        break
                    end
                end
            end
        end
    end)
    return vis, txt, abRef
end

local function convertAtHive()
    local hive, hivePos = ensureClaimedHive()
    if not hivePos then
        State.Status = "❌ Brak wolnego ula! Podejdź i zajmij ul."
        task.wait(1.5)
        return false
    end

    State.Converting = true
    State.Status = "🍯 Wracam do ula (pełny plecak)..."
    glideToPos(hivePos, 170, function() return not (isFarmingActive() or State.ForceConvert) end)
    if not (Active and (isFarmingActive() or State.ForceConvert)) then
        State.Converting = false
        return false
    end

    task.wait(0.45)

    -- Trigger conversion safely (check hive.Phase + ActivateButton + 5s grace period so bees never get canceled!)
    local lastPollen, _, _ = getCoreStats()
    local lastDropAt = os.clock() - 5.0
    local startToggleAt = 0
    local toggleAttempt = 0
    local phaseVal = hive and hive:FindFirstChild("Phase")

    while Active and (isFarmingActive() or State.ForceConvert) do
        local pol, cap = getCoreStats()
        if pol <= 0 then
            break
        end

        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then
            task.wait(0.5)
        else
            if (Vector2.new(root.Position.X - hivePos.X, root.Position.Z - hivePos.Z)).Magnitude > 7 then
                glideToPos(hivePos, 130)
                task.wait(0.25)
            end

            if pol < lastPollen then
                lastPollen = pol
                lastDropAt = os.clock()
            end

            local vis, btnTxt, ab = getActivateButtonText()
            local lowTxt = btnTxt:lower()
            local hiveMaking = phaseVal and tostring(phaseVal.Value) ~= "Idle"
            local btnStop = vis and (lowTxt:find("stop") ~= nil or lowTxt:find("cancel") ~= nil)
            local isMaking = hiveMaking or btnStop

            if not isMaking and (os.clock() - lastDropAt) >= 4.5 and (os.clock() - startToggleAt) >= 5.0 then
                startToggleAt = os.clock()
                toggleAttempt = toggleAttempt + 1
                if toggleAttempt % 2 == 1 and VirtualInputMgr then
                    pcall(function()
                        VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                        task.delay(0.06, function()
                            if VirtualInputMgr then
                                pcall(function() VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game) end)
                            end
                        end)
                    end)
                elseif ab and vis and (lowTxt:find("make") or lowTxt:find("honey") or lowTxt:find("convert")) and type(firesignal) == "function" then
                    pcall(firesignal, ab.MouseButton1Click)
                    pcall(firesignal, ab.Activated)
                elseif HiveCommand then
                    pcall(function() HiveCommand:FireServer("ToggleHoneyMaking") end)
                end
            end

            State.Status = string.format("🍯 Konwertuję miód: %s / %s", formatNum(pol), formatNum(cap))
            task.wait(0.35)
        end
    end

    local finalPol = select(1, getCoreStats())
    if finalPol <= 0 then
        State.ConvertedRuns = State.ConvertedRuns + 1
        local finishWaitEnd = os.clock() + 7.0
        while Active and (isFarmingActive() or State.ForceConvert) and os.clock() < finishWaitEnd do
            local remSec = math.max(0, math.ceil(finishWaitEnd - os.clock()))
            State.Status = string.format("✅ Plecak pusty! Pszczoły kończą miód (%ds)...", remSec)
            task.wait(0.25)
        end
        State.Status = "✅ Miód przerobiony! Wracam na pole..."
    end

    State.Converting = false
    State.ForceConvert = false
    return true
end

-- ============================================================================
-- ADVANCED QUEST ENGINE (DEFINITION CACHE + PROGRESS + EASIEST SCORER + NPCS)
-- ============================================================================
local QUEST_NPCS = {
    { name = "Black Bear",   pools = { "Black Bear 2", "Black Bear" } },
    { name = "Brown Bear",   pools = { "Brown Bear 2", "Brown Bear" } },
    { name = "Polar Bear",   pools = { "Polar Bear" } },
    { name = "Panda Bear",   pools = {} },
    { name = "Science Bear", pools = {} },
    { name = "Mother Bear",  pools = {} },
    { name = "Spirit Bear",  pools = {} },
    { name = "Onett",        pools = {} },
    { name = "Dapper Bear",  pools = {} },
    { name = "Honey Bee",    pools = { "Honey Bee" } },
    { name = "Bucko Bee",    pools = { "Bucko Bee" } },
    { name = "Riley Bee",    pools = { "Riley Bee" } },
}

local UNSAFE_OR_BOSS_MOBS = {
    ["Coconut Crab"] = true, ["Stump Snail"] = true, ["Tunnel Bear"] = true,
    ["King Beetle"] = true, ["Commando Chick"] = true, ["Vicious Bee"] = true,
    ["Gifted Vicious Bee"] = true, ["Windy Bee"] = true, ["Wild Windy Bee"] = true,
    ["Mondo Chick"] = true, ["Giant Ant"] = true, ["Ant"] = true, ["Fire Ant"] = true,
    ["Army Ant"] = true, ["Flying Ant"] = true, ["Cave Monster"] = true, ["Stick Bug"] = true,
}

local QuestDefs = {}       -- [questName] = { name=..., npc=..., pool=..., tasks={...} }
local ParsedModules = {}   -- [Instance] = true
local SpawnerCooldowns = {} -- [spawnerName] = os.clock() until ready
local NpcVisitCooldown = {} -- [npcName] = os.clock() until next visit allowed
local BusyWithQuestAction = false
local ActiveQuestTarget = nil -- { questName, npc, pool, task, pct, estSec }
local QuestBoxSnapTime = 0
local CachedBoxQuests = nil
local LastTotalsSnapshot = nil

local function safeDecompile(inst)
    if not (inst and type(decompile) == "function") then return nil end
    local ok, src = pcall(decompile, inst)
    return (ok and type(src) == "string" and #src > 0) and src or nil
end

local function extractBalancedBraces(str, openPos)
    if not openPos or str:sub(openPos, openPos) ~= "{" then return nil, openPos end
    local depth = 0
    local inStr = nil
    local i = openPos
    local n = #str
    while i <= n do
        local c = str:sub(i, i)
        if inStr then
            if c == "\\" then
                i = i + 1
            elseif c == inStr then
                inStr = nil
            end
        else
            if c == '"' or c == "'" then
                inStr = c
            elseif c == "{" then
                depth = depth + 1
            elseif c == "}" then
                depth = depth - 1
                if depth == 0 then
                    return str:sub(openPos, i), i
                end
            end
        end
        i = i + 1
    end
    return nil, n
end

local function parseTaskTableBlock(tStr)
    local t = {
        Type        = tStr:match('Type%s*=%s*"([^"]+)"'),
        Zone        = tStr:match('Zone%s*=%s*"([^"]+)"'),
        Color       = tStr:match('Color%s*=%s*"([^"]+)"'),
        MonsterType = tStr:match('MonsterType%s*=%s*"([^"]+)"'),
        Tag         = tStr:match('Tag%s*=%s*"([^"]+)"'),
        Token       = tStr:match('Token%s*=%s*"([^"]+)"'),
        Item        = tStr:match('Item%s*=%s*"([^"]+)"'),
        Challenge   = tStr:match('Challenge%s*=%s*"([^"]+)"'),
        Level       = tonumber(tStr:match('Level%s*=%s*(%d+)')),
        Amount      = tonumber(tStr:match('Amount%s*=%s*([%d%.eE%+%-]+)')),
        Base        = tonumber(tStr:match('Base%s*=%s*([%d%.eE%+%-]+)')),
        Inc         = tonumber(tStr:match('Inc%s*=%s*([%d%.eE%+%-]+)')),
        Max         = tonumber(tStr:match('Max%s*=%s*([%d%.eE%+%-]+)')),
        MaxAt       = tonumber(tStr:match('MaxAt%s*=%s*([%d%.eE%+%-]+)')),
        Resolution  = tonumber(tStr:match('Resolution%s*=%s*([%d%.eE%+%-]+)')),
    }
    local mTypesBlock = tStr:match('MonsterTypes%s*=%s*(%b{})')
    if mTypesBlock then
        t.MonsterTypes = {}
        for m in mTypesBlock:gmatch('"([^"]+)"') do
            table.insert(t.MonsterTypes, m)
        end
    end
    return t
end

local function inferFieldFromQuestName(qName)
    local low = tostring(qName or ""):lower()
    if low:find("sunflower") then return "Sunflower Field"
    elseif low:find("dandelion") then return "Dandelion Field"
    elseif low:find("mushroom") then return "Mushroom Field"
    elseif low:find("blue flower") or low:find(":bfb") then return "Blue Flower Field"
    elseif low:find("clover") or low:find("clove") then return "Clover Field"
    elseif low:find("spider") then return "Spider Field"
    elseif low:find("strawberry") then return "Strawberry Field"
    elseif low:find("bamboo") then return "Bamboo Field"
    elseif low:find("pineapple") then return "Pineapple Patch"
    elseif low:find("stump") then return "Stump Field"
    elseif low:find("cactus") or low:find("cact") then return "Cactus Field"
    elseif low:find("pumpkin") then return "Pumpkin Patch"
    elseif low:find("pine tree") then return "Pine Tree Forest"
    elseif low:find("rose") then return "Rose Field"
    elseif low:find("mountain") or low:find("mount") then return "Mountain Top Field"
    elseif low:find("coconut") or low:find("coco") then return "Coconut Field"
    elseif low:find("pepper") then return "Pepper Patch"
    end
    return nil
end

local function inferNpcFromQuest(qName, srcHint)
    local low = tostring(qName or ""):lower()
    if low:find("black bear") or low:find("blkb:") then return "Black Bear"
    elseif low:find("brown bear") then return "Brown Bear"
    elseif low:find("polar bear") then return "Polar Bear"
    elseif low:find("honey bee") then return "Honey Bee"
    elseif low:find("bucko") then return "Bucko Bee"
    elseif low:find("riley") then return "Riley Bee"
    elseif low:find("panda") then return "Panda Bear"
    elseif low:find("science") then return "Science Bear"
    elseif low:find("mother") then return "Mother Bear"
    elseif low:find("spirit") then return "Spirit Bear"
    elseif low:find("dapper") then return "Dapper Bear"
    elseif low:find("onett") then return "Onett"
    end
    if srcHint then
        local h = srcHint:lower()
        for _, info in ipairs(QUEST_NPCS) do
            local compact = info.name:gsub(" ", ""):lower()
            if h:find(compact) then return info.name end
        end
    end
    return nil
end

local function parseQuestFromSource(qName, src, defaultNpc, defaultPool)
    if not src then return nil end
    local needle = 'Name = "' .. qName .. '"'
    local idx = src:find(needle, 1, true)
    if not idx then return nil end

    local winStart = math.max(1, idx - 80)
    local winEnd = math.min(#src, idx + 2400)
    local block = src:sub(winStart, winEnd)

    local npc = block:match('NPC%s*=%s*"([^"]+)"') or defaultNpc or inferNpcFromQuest(qName)
    local pool = block:match('Pool%s*=%s*"([^"]+)"') or defaultPool
    local hidden = block:match('Hidden%s*=%s*true') ~= nil
    local hasExp = block:match('Expiration%s*=') ~= nil
    local tasks = {}

    local tPos = block:find("Tasks%s*=%s*{")
    if tPos then
        local bracePos = block:find("{", tPos)
        local tasksStr = bracePos and extractBalancedBraces(block, bracePos)
        if tasksStr then
            local cur = 2
            local len = #tasksStr
            while cur < len do
                local nextOpen = tasksStr:find("{", cur, true)
                if not nextOpen then break end
                local subBlock, closePos = extractBalancedBraces(tasksStr, nextOpen)
                if not subBlock then break end
                local parsed = parseTaskTableBlock(subBlock)
                if parsed.Type then
                    table.insert(tasks, parsed)
                end
                cur = closePos + 1
            end
        end
    end

    -- Fallback for dynamic function-based quests (e.g. Brown Bear 2)
    if #tasks == 0 then
        local zone = inferFieldFromQuestName(qName)
        if zone then
            table.insert(tasks, { Type = "Collect Pollen", Zone = zone, Amount = nil, IsFallback = true })
        end
    end

    return { name = qName, npc = npc, pool = pool, tasks = tasks, hidden = hidden, hasExp = hasExp }
end

local function ensureQuestDefsForActive(activeList)
    if not activeList then return end
    local missing = {}
    for _, q in ipairs(activeList) do
        if q.Name and not QuestDefs[q.Name] then
            missing[q.Name] = true
        end
    end
    if not next(missing) then return end

    local function scanContainer(container, isRepeatPool)
        if not container then return end
        for _, m in ipairs(container:GetChildren()) do
            if m:IsA("ModuleScript") and not ParsedModules[m] then
                local stillNeed = false
                for _ in pairs(missing) do stillNeed = true; break end
                if not stillNeed then break end

                local src = safeDecompile(m)
                ParsedModules[m] = true
                if src then
                    local defNpc = inferNpcFromQuest("", m.Name)
                    local defPool = isRepeatPool and m.Name or nil
                    for qn in pairs(missing) do
                        local def = parseQuestFromSource(qn, src, defNpc, defPool)
                        if def then
                            QuestDefs[qn] = def
                            missing[qn] = nil
                        end
                    end
                end
            end
        end
    end

    -- 1. RepeatQuests (Black Bear, Brown Bear 2, Polar Bear, Honey Bee, Bucko/Riley)
    scanContainer(ReplicatedStorage:FindFirstChild("RepeatQuests"), true)
    -- 2. NPCs.*Init (Science Bear, Mother Bear, Panda Bear, Spirit Bear, Onett, Dapper Bear, etc.)
    scanContainer(ReplicatedStorage:FindFirstChild("NPCs"), false)
    -- 3. Quests.Quests (Single quests) & other Quests submodules
    local qRoot = ReplicatedStorage:FindFirstChild("Quests")
    if qRoot and next(missing) then
        local qSub = qRoot:FindFirstChild("Quests")
        if qSub then
            for qn in pairs(missing) do
                local m = qSub:FindFirstChild(qn)
                if m then
                    local src = safeDecompile(m)
                    local def = parseQuestFromSource(qn, src, inferNpcFromQuest(qn), nil)
                    if def then
                        QuestDefs[qn] = def
                        missing[qn] = nil
                    end
                end
            end
        end
    end

    -- Fallback heuristic for any unparsed quest (e.g. dynamic Brown Bear 2 pool)
    for qn in pairs(missing) do
        local zone = inferFieldFromQuestName(qn)
        local npc = inferNpcFromQuest(qn)
        local pool = nil
        if npc == "Brown Bear" then pool = "Brown Bear 2"
        elseif npc == "Black Bear" then pool = qn:find("BlkB:") and "Black Bear 2" or "Black Bear"
        elseif npc == "Polar Bear" or npc == "Honey Bee" or npc == "Bucko Bee" or npc == "Riley Bee" then pool = npc end
        local tasks = {}
        if zone then
            table.insert(tasks, { Type = "Collect Pollen", Zone = zone, Amount = nil, IsFallback = true })
        end
        QuestDefs[qn] = { name = qn, npc = npc, pool = pool, tasks = tasks }
    end
end

local CachedStats = nil
local LastStatsFetchAt = 0
local function fetchPlayerStatsSafe(force)
    local now = os.clock()
    if not force and CachedStats and (now - LastStatsFetchAt) < 1.5 then
        return CachedStats
    end
    if not (RetrieveStatsRF and RetrieveStatsRF:IsA("RemoteFunction")) then return CachedStats end
    local ok, res = pcall(function() return RetrieveStatsRF:InvokeServer() end)
    if ok and type(res) == "table" then
        CachedStats = res
        LastStatsFetchAt = os.clock()
        return res
    end
    return CachedStats
end

local function computeDynamicPoolAmount(task, poolName, stats)
    if task.Amount then return task.Amount end
    local counts = stats and stats.Totals and stats.Totals.QuestPoolCounts
    local numComp = (counts and poolName and counts[poolName]) or 0
    if task.Base and task.Inc then
        if task.Max then
            local v1 = task.MaxAt or 1000
            local v2 = task.Base + numComp * task.Inc
            local v3 = numComp / v1
            local v4 = (v3 < 1) and (v3 ^ 4) or (v3 ^ 2)
            local v5 = v2 + (task.Max - v2) * v4
            local v9 = 10 ^ math.max(1, math.floor(math.log10(math.max(1, v5))) - 1)
            return math.floor(v5 / v9 + 0.5) * v9
        else
            local v2 = task.Base + task.Inc * numComp
            if task.Resolution then
                v2 = math.floor(v2 / task.Resolution) * task.Resolution
            end
            return math.floor(v2 + 0.5)
        end
    end
    return nil
end

local function getCurrentTaskStat(task, stats)
    local totals = stats and stats.Totals
    if not totals then return 0 end
    local tt = task.Type

    if tt == "Collect Pollen" then
        local p = totals.Pollen
        if not p then return 0 end
        if task.Zone and task.Color then
            return (p.ZoneColors and p.ZoneColors[task.Zone] and p.ZoneColors[task.Zone][task.Color]) or 0
        elseif task.Zone then
            return (p.Zones and p.Zones[task.Zone]) or 0
        elseif task.Color then
            return (p.Colors and p.Colors[task.Color]) or 0
        else
            return p.All or 0
        end
    elseif tt == "Collect Goo" then
        local g = totals.Goo
        if not g then return 0 end
        if task.Zone then return (g.Zones and g.Zones[task.Zone]) or 0
        elseif task.Color then return (g.Colors and g.Colors[task.Color]) or 0
        else return g.All or 0 end
    elseif tt == "Defeat Monsters" then
        local kills = totals.Kills
        if not kills then return 0 end
        if task.MonsterTypes then
            local sum = 0
            for _, m in ipairs(task.MonsterTypes) do sum = sum + (kills[m] or 0) end
            return sum
        elseif task.MonsterType then
            return kills[task.MonsterType] or 0
        end
        return 0
    elseif tt == "Collect Tokens" then
        local coll = totals.Collectibles
        if not coll then return 0 end
        local key = task.Token or task.Tag or "All"
        return coll[key] or 0
    elseif tt == "Convert Pollen" then
        return (totals.Pollen and totals.Pollen.Converted) or 0
    elseif tt == "Make Honey" then
        return totals.Honey or 0
    elseif tt == "Pop Bubbles" then
        return (totals.Happenings and totals.Happenings.PoppedBubbles) or 0
    elseif tt == "Spawn Flames" then
        return totals.FlamesSpawned or 0
    elseif tt == "Use Items" then
        return (totals.EggUses and task.Item and totals.EggUses[task.Item]) or 0
    elseif tt == "Have Bees" then
        local hc = stats.Honeycomb
        local cnt = 0
        if type(hc) == "table" then
            local needLvl = task.Level or 1
            for _, col in pairs(hc) do
                if type(col) == "table" then
                    if col.Type and (tonumber(col.Lvl) or 1) >= needLvl then
                        cnt = cnt + 1
                    else
                        for _, cell in pairs(col) do
                            if type(cell) == "table" and cell.Type and (tonumber(cell.Lvl) or 1) >= needLvl then
                                cnt = cnt + 1
                            end
                        end
                    end
                end
            end
        end
        return cnt
    end
    return 0
end

local function isMonsterSpawnerReady(spawner)
    if not spawner then return false end
    if SpawnerCooldowns[spawner.Name] and os.clock() < SpawnerCooldowns[spawner.Name] then
        return false
    end
    for _, d in ipairs(spawner:GetDescendants()) do
        if d:IsA("TextLabel") and d.Visible and #d.Text > 0 then
            if d.Text:match("%d+:%d+") or d.Text:lower():find("respawn") then
                return false
            end
        end
    end
    return true
end

local function findMonsterSpawners(mobName)
    local ms = workspace:FindFirstChild("MonsterSpawners")
    if not ms or not mobName then return {} end
    local out = {}
    for _, sp in ipairs(ms:GetChildren()) do
        local mt = sp:FindFirstChild("MonsterType")
        if mt and tostring(mt.Value) == mobName then
            table.insert(out, sp)
        end
    end
    return out
end

local function getFieldForColor(color, unlockedCells)
    local cells = tonumber(unlockedCells) or 0
    if color == "Red" then
        if cells >= 35 then return "Pepper Patch"
        elseif cells >= 15 then return "Rose Field"
        elseif cells >= 5 then return "Strawberry Field"
        else return "Mushroom Field" end
    elseif color == "Blue" then
        if cells >= 15 then return "Pine Tree Forest"
        elseif cells >= 5 then return "Bamboo Field"
        else return "Blue Flower Field" end
    elseif color == "White" then
        if cells >= 10 then return "Pineapple Patch"
        elseif cells >= 5 then return "Spider Field"
        else return "Dandelion Field" end
    end
    if cells >= 35 then return "Pepper Patch" end
    if cells >= 10 then return "Pineapple Patch" end
    return "Clover Field"
end

local function getFieldUnlockRequirement(zoneName)
    for _, f in ipairs(FIELDS) do
        if f.name == zoneName then
            return tonumber(f.tag:match("(%d+)")) or 0
        end
    end
    return 0
end

local function estimateTaskSeconds(task, remaining, stats)
    if remaining <= 0 then return 0 end
    local unlocked = tonumber(stats and stats.UnlockedCells) or 35
    local tt = task.Type

    if tt == "Collect Pollen" then
        if task.Zone and getFieldUnlockRequirement(task.Zone) > unlocked then
            return 1e9
        end
        local rate = 32000 -- conservative ~32k pollen/sec for mid-game 35-bee setup
        if task.Color == "White" then rate = 42000
        elseif task.Color == "Red" then rate = 38000
        elseif task.Color == "Blue" then rate = 24000 end
        return remaining / rate
    elseif tt == "Defeat Monsters" then
        local mob = task.MonsterType or (task.MonsterTypes and task.MonsterTypes[1]) or ""
        if UNSAFE_OR_BOSS_MOBS[mob] then
            return 1e9
        end
        local spawners = findMonsterSpawners(mob)
        if #spawners == 0 then return 1e9 end
        local readyCount = 0
        for _, sp in ipairs(spawners) do
            if isMonsterSpawnerReady(sp) then readyCount = readyCount + 1 end
        end
        if readyCount == 0 then
            return 1e8 -- wait for respawns only if nothing else faster exists
        end
        return remaining * 7 -- ~7s per field bug kill!
    elseif tt == "Collect Tokens" then
        local tok = tostring(task.Token or task.Tag or "")
        if tok == "Sparkles" or tok == "Bean Bug" or tok == "Festive Gift" or tok == "Aphid" then
            return 1e9
        end
        return remaining * 1.4
    elseif tt == "Convert Pollen" or tt == "Make Honey" then
        return remaining / 32000
    elseif tt == "Pop Bubbles" or tt == "Spawn Flames" then
        return remaining * 1.6
    elseif tt == "Collect Goo" then
        return remaining / 600
    end
    return 1e9 -- un-automatable tasks (Craft, Use Items, Have Bees, Ant Score, RBC, etc.)
end

local function getClosestFieldToPos(pos)
    local bestName, bestDist = nil, 999999
    for _, f in ipairs(FIELDS) do
        local fPos = select(1, getFieldBounds(f.name))
        if fPos then
            local d = (Vector2.new(fPos.X - pos.X, fPos.Z - pos.Z)).Magnitude
            if d < bestDist then
                bestDist = d
                bestName = f.name
            end
        end
    end
    return bestName
end

local function singularizeMob(s)
    local clean = tostring(s or ""):gsub("[%.,!]+$", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local low = clean:lower()
    if low == "ladybugs" then return "Ladybug"
    elseif low == "rhino beetles" then return "Rhino Beetle"
    elseif low == "spiders" then return "Spider"
    elseif low == "mantises" then return "Mantis"
    elseif low == "scorpions" then return "Scorpion"
    elseif low == "werewolves" then return "Werewolf"
    elseif low == "giant ants" then return "Giant Ant"
    elseif low == "fire ants" then return "Fire Ant"
    elseif low == "army ants" then return "Army Ant"
    elseif low == "flying ants" then return "Flying Ant"
    elseif low == "vicious bees" then return "Vicious Bee"
    elseif low == "ants" then return "Ant"
    end
    return clean:gsub("s$", "")
end

local function parseNumWithCommas(str)
    if not str then return nil end
    local clean = tostring(str):gsub(",", "")
    return tonumber(clean)
end

-- Parse exact rendered QuestBoxes from PlayerGui.ScreenGui.Menus.Children.Quests
local function getQuestsMenuFrame()
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local menus = sg and sg:FindFirstChild("Menus")
    local ch = menus and menus:FindFirstChild("Children")
    return ch and ch:FindFirstChild("Quests"), menus
end

local function countQuestBoxes(qMenu)
    if not qMenu then return 0 end
    local n = 0
    for _, d in ipairs(qMenu:GetDescendants()) do
        if d.Name == "QuestBox" then n = n + 1 end
    end
    return n
end

local function openQuestsTabBrieflyIfEmpty()
    local qMenu, menus = getQuestsMenuFrame()
    if not (qMenu and menus) then return end
    if countQuestBoxes(qMenu) > 0 then return end

    local tabs = menus:FindFirstChild("ChildTabs")
    if not tabs then return end
    local qBtn = tabs:FindFirstChild("Quests Tab")
    if not qBtn then
        for _, ch in ipairs(tabs:GetChildren()) do
            if ch:IsA("GuiButton") and ch.Name:lower():find("quest") then
                qBtn = ch
                break
            end
        end
    end
    if not qBtn then return end

    local function toggleCloseWithFiresignal(sig)
        if type(firesignal) ~= "function" then return false end
        pcall(firesignal, sig)
        task.wait(0.28)
        if countQuestBoxes(qMenu) > 0 then
            pcall(firesignal, sig)
            task.wait(0.12)
            return true
        end
        return false
    end

    if toggleCloseWithFiresignal(qBtn.MouseButton1Click) then return end
    if toggleCloseWithFiresignal(qBtn.Activated) then return end

    if VirtualInputMgr then
        local pos = qBtn.AbsolutePosition + qBtn.AbsoluteSize * 0.5
        local cx, cy = math.floor(pos.X), math.floor(pos.Y)
        if cx > 0 and cy > 0 then
            pcall(function()
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                task.wait(0.05)
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
            end)
            task.wait(0.32)
            if countQuestBoxes(qMenu) > 0 then
                pcall(function()
                    VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                    task.wait(0.05)
                    VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
                end)
                task.wait(0.12)
            end
        end
    end
end

local function parseTaskTextToObj(descText)
    local txt = tostring(descText or ""):gsub("\n", " ")
    local low = txt:lower()

    -- Extract progress "cur/goal" (last match handles numbers cleanly)
    local cur, goal = nil, nil
    for cStr, gStr in txt:gmatch("([%d,]+)%s*/%s*([%d,]+)") do
        cur = parseNumWithCommas(cStr)
        goal = parseNumWithCommas(gStr)
    end

    local isDone = low:find("complete!") ~= nil
    local talkNpc = txt:match("Talk to ([^%.!]+)%.?")
    if talkNpc then
        talkNpc = talkNpc:gsub("^%s+", ""):gsub("%s+$", "")
    end

    -- Identify Zone from known 17 fields
    local zone = nil
    for _, f in ipairs(FIELDS) do
        if low:find(f.name:lower(), 1, true) then
            zone = f.name
            break
        end
    end

    -- Identify Color
    local color = nil
    if low:find("white pollen") or low:find("white flowers") then color = "White"
    elseif low:find("red pollen") or low:find("red flowers") then color = "Red"
    elseif low:find("blue pollen") or low:find("blue flowers") then color = "Blue" end

    -- Classify Task Type
    local taskObj = { Type = "Other", Zone = zone, Color = color, Raw = txt }

    if low:find("sticker%-seeker") or low:find("spark staff") or low:find("nectar") or low:find("planter")
        or low:find("fireflies") or low:find("portal") or low:find("booster") or low:find("wind shrine")
        or low:find("craft ") or low:find("blender") or low:find("obtain ") or low:find("feed ")
        or low:find("raise ") or low:find("discover ") or low:find("use ") or low:find("donate ")
        or low:find("ant challenge") or low:find("get a score") or low:find("sticker") or low:find("chased")
        or low:find("total ") or low:find("reach ") then
        taskObj.Type = "Manual"
    elseif low:find("goo") then
        taskObj.Type = "Collect Goo"
    elseif low:find("defeat") then
        local mobPart = txt:match("[Dd]efeat%s+[%d,]+%s+([^%.|]+)")
        taskObj.Type = "Defeat Monsters"
        taskObj.MonsterType = singularizeMob(mobPart or "")
    elseif low:find("pollen") then
        taskObj.Type = "Collect Pollen"
    elseif low:find("tokens") then
        taskObj.Type = "Collect Tokens"
        local tokPart = txt:match("[Cc]ollect%s+[%d,]+%s+([^%.|]+)%s+[Tt]okens")
        taskObj.Token = tokPart
    elseif low:find("convert") then
        taskObj.Type = "Convert Pollen"
    elseif low:find("honey") then
        taskObj.Type = "Make Honey"
    end

    return taskObj, cur, goal, isDone, talkNpc
end

local function readLiveQuestBoxes(stats)
    openQuestsTabBrieflyIfEmpty()
    local qMenu = select(1, getQuestsMenuFrame())
    if not qMenu then return nil end

    local boxes = {}
    for _, d in ipairs(qMenu:GetDescendants()) do
        if d.Name == "QuestBox" then
            local tb = d:FindFirstChild("TitleBarBG") and d.TitleBarBG:FindFirstChild("TitleBar")
            local title = tb and tostring(tb.Text or "") or ""
            if title ~= "" then
                local tasks = {}
                local allDone = true
                local talkNpc = inferNpcFromQuest(title)

                for _, ch in ipairs(d:GetChildren()) do
                    if ch.Name == "TaskBar" then
                        local desc = ch:FindFirstChild("Description")
                        local fill = ch:FindFirstChild("FillBar")
                        local fillScale = fill and fill.Size.X.Scale or 0
                        local descTxt = desc and tostring(desc.Text or "") or ""
                        local tObj, cur, goal, isDone, tNpc = parseTaskTextToObj(descTxt)
                        if tNpc then talkNpc = tNpc end
                        if fillScale >= 0.999 then isDone = true end
                        if not isDone then allDone = false end

                        -- Read exact live cur/goal directly from QuestBox
                        local rem = 0
                        if not isDone then
                            if cur and goal then
                                rem = math.max(0, goal - cur)
                                if rem <= 0 then isDone = true end
                            else
                                rem = 1
                            end
                        end

                        table.insert(tasks, {
                            task = tObj,
                            cur = cur or (isDone and 1 or 0),
                            goal = goal or 1,
                            remaining = rem,
                            pct = isDone and 1 or ((goal and goal > 0) and math.clamp((cur or 0) / goal, 0, 1) or fillScale),
                            isDone = isDone,
                        })
                    end
                end

                -- Re-evaluate allDone after delta
                allDone = (#tasks > 0)
                for _, ti in ipairs(tasks) do
                    if not ti.isDone then allDone = false; break end
                end

                table.insert(boxes, {
                    name = title,
                    npc = talkNpc,
                    tasks = tasks,
                    allDone = allDone,
                })
            end
        end
    end

    if #boxes > 0 then
        if qMenu.Visible and stats and stats.Totals then
            LastTotalsSnapshot = stats.Totals
            QuestBoxSnapTime = os.clock()
        elseif not LastTotalsSnapshot and stats and stats.Totals then
            LastTotalsSnapshot = stats.Totals
            QuestBoxSnapTime = os.clock()
        end
        CachedBoxQuests = boxes
    end
    return boxes
end

local function evaluateQuests(stats)
    local readyTurnIns = {}
    local candidates = {}

    local boxes = readLiveQuestBoxes(stats)
    if boxes and #boxes > 0 then
        -- Count field overlaps across quests for synergy bonus (e.g. Clover Field finishes 4 quests at once!)
        local fieldOverlaps = {}
        for _, qb in ipairs(boxes) do
            if not qb.allDone then
                for _, ti in ipairs(qb.tasks) do
                    if not ti.isDone and ti.task.Type == "Collect Pollen" and ti.task.Zone then
                        fieldOverlaps[ti.task.Zone] = (fieldOverlaps[ti.task.Zone] or 0) + 1
                    end
                end
            end
        end

        for _, qb in ipairs(boxes) do
            if qb.allDone and qb.npc then
                table.insert(readyTurnIns, { name = qb.name, npc = qb.npc, pool = nil })
            else
                local totalEstSec = 0
                local bestTask = nil
                local bestTaskSec = 1e10
                local sumPct = 0
                local automatableCount = 0

                for _, ti in ipairs(qb.tasks) do
                    sumPct = sumPct + ti.pct
                    if not ti.isDone then
                        local sec = estimateTaskSeconds(ti.task, ti.remaining, stats)
                        if sec < 1e8 then
                            automatableCount = automatableCount + 1
                            if ti.task.Type == "Collect Pollen" and ti.task.Zone and (fieldOverlaps[ti.task.Zone] or 0) > 1 then
                                sec = sec / (1 + 0.25 * (fieldOverlaps[ti.task.Zone] - 1))
                            end
                            totalEstSec = totalEstSec + sec
                            if sec < bestTaskSec then
                                bestTaskSec = sec
                                bestTask = {
                                    task = ti.task,
                                    done = ti.cur,
                                    goal = ti.goal,
                                    remaining = ti.remaining,
                                    pct = ti.pct,
                                    estSec = sec,
                                }
                            end
                        else
                            -- Un-automatable task in same quest: add penalty so fully completable quests win first!
                            totalEstSec = totalEstSec + 100000
                        end
                    end
                end

                if bestTask and automatableCount > 0 then
                    table.insert(candidates, {
                        name = qb.name,
                        npc = qb.npc,
                        pool = nil,
                        taskInfo = bestTask,
                        avgPct = sumPct / math.max(1, #qb.tasks),
                        totalEstSec = totalEstSec,
                    })
                end
            end
        end

        table.sort(candidates, function(a, b)
            return a.totalEstSec < b.totalEstSec
        end)
        return readyTurnIns, candidates[1]
    end

    -- Clean fallback if QuestBoxes haven't rendered yet: inspect stats.Quests.Active skipping hidden/expired quests
    if stats and stats.Quests and stats.Quests.Active then
        ensureQuestDefsForActive(stats.Quests.Active)
        local npcsW = workspace:FindFirstChild("NPCs")
        for _, aq in ipairs(stats.Quests.Active) do
            local def = aq.Name and QuestDefs[aq.Name]
            if def and not def.hidden and not def.hasExp and #(def.tasks or {}) > 0 then
                local startVals = aq.StartValues or {}
                local allDone = true
                local totalEstSec = 0
                local bestTask = nil
                local bestTaskSec = 1e10
                local sumPct = 0
                local automatableCount = 0

                for i, t in ipairs(def.tasks) do
                    local goal = computeDynamicPoolAmount(t, def.pool, stats)
                    local done, pct = 0, 0
                    if goal and goal > 0 then
                        local nowVal = getCurrentTaskStat(t, stats)
                        if t.Type == "Have Bees" then
                            done = nowVal
                        else
                            done = math.max(0, nowVal - (tonumber(startVals[i]) or 0))
                        end
                        pct = math.clamp(done / goal, 0, 1)
                    end
                    sumPct = sumPct + pct
                    if pct < 0.999 then
                        allDone = false
                        local rem = goal and math.max(0, goal - done) or 1
                        local sec = estimateTaskSeconds(t, rem, stats)
                        if sec < 1e8 then
                            automatableCount = automatableCount + 1
                            totalEstSec = totalEstSec + sec
                            if sec < bestTaskSec then
                                bestTaskSec = sec
                                bestTask = {
                                    task = t,
                                    done = done,
                                    goal = goal or 1,
                                    remaining = rem,
                                    pct = pct,
                                    estSec = sec,
                                }
                            end
                        else
                            totalEstSec = totalEstSec + 100000
                        end
                    end
                end

                if allDone and def.npc then
                    local npcM = npcsW and npcsW:FindFirstChild(def.npc)
                    if npcM and (npcM:FindFirstChild("Platform") and npcM.Platform:FindFirstChild("AlertPos") and npcM.Platform.AlertPos:FindFirstChild("AlertGui") and npcM.Platform.AlertPos.AlertGui:FindFirstChild("ImageLabel") and npcM.Platform.AlertPos.AlertGui.ImageLabel.ImageTransparency < 0.5) then
                        table.insert(readyTurnIns, { name = def.name, npc = def.npc, pool = def.pool })
                    end
                elseif bestTask and automatableCount > 0 then
                    table.insert(candidates, {
                        name = def.name,
                        npc = def.npc,
                        pool = def.pool,
                        taskInfo = bestTask,
                        avgPct = sumPct / math.max(1, #def.tasks),
                        totalEstSec = totalEstSec,
                    })
                end
            end
        end
        table.sort(candidates, function(a, b) return a.totalEstSec < b.totalEstSec end)
        return readyTurnIns, candidates[1]
    end

    return {}, nil
end

-- ============================================================================
-- NPC INTERACTION (AUTO COLLECT QUEST & AUTO GET QUEST)
-- ============================================================================
local function getNpcAlertVisible(npcModel)
    local plat = npcModel and npcModel:FindFirstChild("Platform")
    local ap = plat and plat:FindFirstChild("AlertPos")
    local ag = ap and ap:FindFirstChild("AlertGui")
    local img = ag and ag:FindFirstChild("ImageLabel")
    return img and img.ImageTransparency < 0.5
end

local function getNpcCirclePos(npcModel)
    if not npcModel then return nil end
    local circle = npcModel:FindFirstChild("Circle")
    if circle and circle:IsA("BasePart") then
        return circle.Position
    end
    local ok, cf = pcall(function() return npcModel:GetPivot() end)
    return (ok and cf) and cf.Position or nil
end

local function clickButtonSafe(btn)
    if not btn then return false end
    if type(firesignal) == "function" then
        local ok1 = pcall(firesignal, btn.MouseButton1Click)
        local ok2 = pcall(firesignal, btn.Activated)
        if ok1 or ok2 then return true end
    end
    if VirtualInputMgr then
        local okV = pcall(function()
            local pos = btn.AbsolutePosition + btn.AbsoluteSize * 0.5
            local cx, cy = math.floor(pos.X), math.floor(pos.Y)
            if cx > 0 and cy > 0 then
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                task.wait(0.04)
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
            end
        end)
        if okV then return true end
    end
    return false
end

local function finishNpcDialogueIfOpen()
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local npcGui = sg and sg:FindFirstChild("NPC")
    if not (npcGui and npcGui.Visible) then return false end

    local overlay = npcGui:FindFirstChild("ButtonOverlay")
    local optFrame = npcGui:FindFirstChild("OptionFrame")
    local tEnd = os.clock() + 8.0
    while Active and npcGui.Visible and os.clock() < tEnd do
        if optFrame and optFrame.Visible then
            local opt1 = optFrame:FindFirstChild("Option1")
            if opt1 and opt1.Visible then
                clickButtonSafe(opt1)
                task.wait(0.18)
            end
        end
        if overlay then
            clickButtonSafe(overlay)
        end
        task.wait(0.11)
    end
    return true
end

local function interactWithNpc(npcName, actionKind, questName, poolName)
    local npcsW = workspace:FindFirstChild("NPCs")
    local npcModel = npcsW and npcsW:FindFirstChild(npcName)
    local pos = getNpcCirclePos(npcModel)
    if not pos then return false end

    BusyWithQuestAction = true
    State.Status = string.format("🐻 Lecę do %s (%s)...", npcName, actionKind == "collect" and "odbiór" or "nowy quest")
    local okMove = glideToPos(pos, 180)
    if not okMove then
        BusyWithQuestAction = false
        return false
    end
    task.wait(0.3)

    -- 1. Try direct server remote cleanly while standing on NPC Circle
    if actionKind == "collect" then
        if poolName and CompletePoolEv then
            pcall(function() CompletePoolEv:FireServer(poolName) end)
        elseif questName and CompleteQuestEv then
            pcall(function() CompleteQuestEv:FireServer(questName) end)
        end
    else
        if poolName and GivePoolEv then
            pcall(function() GivePoolEv:FireServer(poolName) end)
        elseif questName and GiveQuestEv then
            pcall(function() GiveQuestEv:FireServer(questName) end)
        end
    end
    task.wait(0.35)

    -- 2. If NPC still shows Alert (!) or needs dialogue (storyline quests / dialog-gated rewards), talk cleanly via ActivateButton!
    if getNpcAlertVisible(npcModel) then
        local sg = PG and PG:FindFirstChild("ScreenGui")
        local ab = sg and sg:FindFirstChild("ActivateButton")
        if ab and ab.Visible then
            local _, txt = getActivateButtonText()
            if txt:lower():find("talk") or txt:lower():find(npcName:lower():sub(1, 4)) then
                clickButtonSafe(ab)
                task.wait(0.25)
                finishNpcDialogueIfOpen()
                task.wait(0.35)
            end
        end
    end

    NpcVisitCooldown[npcName] = os.clock() + 18.0
    BusyWithQuestAction = false
    return true
end

-- ============================================================================
-- BACKGROUND AUTO-DIG (VIRTUALINPUTMANAGER LMB HOLD + ANIM/REMOTE FALLBACK)
-- ============================================================================
local CollectorSwinging = false
local VimMouseHeld = false
local LastSwingKickAt = 0
local LastScoopSeenAt = 0
local ScoopAnimObj = Instance.new("Animation")
ScoopAnimObj.AnimationId = "http://www.roblox.com/asset/?id=522635514"

local function isScoopAnimPlaying(hum)
    if not hum then return false end
    for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do
        local aid = tr.Animation and tostring(tr.Animation.AnimationId) or ""
        if aid:find("522635514") then
            return true
        end
    end
    return false
end

local function getSafeClickPos()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local sx = math.clamp(math.floor(vp.X * 0.78), 10, math.max(10, math.floor(vp.X - 10)))
    return sx, math.floor(vp.Y * 0.50)
end

local function releaseVimMouse()
    if VimMouseHeld and VirtualInputMgr then
        VimMouseHeld = false
        local sx, sy = getSafeClickPos()
        pcall(function()
            VirtualInputMgr:SendMouseButtonEvent(sx, sy, 0, false, game, 0)
        end)
    end
end

local function setCollectorActive(wantOn, hum)
    if wantOn then
        local now = os.clock()
        if hum and isScoopAnimPlaying(hum) then
            LastScoopSeenAt = now
        end

        if not CollectorSwinging then
            CollectorSwinging = true
            LastSwingKickAt = now
            if VirtualInputMgr then
                local sx, sy = getSafeClickPos()
                VimMouseHeld = true
                pcall(function() VirtualInputMgr:SendMouseButtonEvent(sx, sy, 0, true, game, 0) end)
            end
        end

        -- Every 0.68s: if real ClickManager swing isn't active, re-hold LMB via VIM + anim/remote fallback
        if (now - LastSwingKickAt) >= 0.68 then
            if (now - LastScoopSeenAt) >= 0.85 then
                LastSwingKickAt = now
                if VirtualInputMgr then
                    local sx, sy = getSafeClickPos()
                    pcall(function() VirtualInputMgr:SendMouseButtonEvent(sx, sy, 0, false, game, 0) end)
                    task.delay(0.03, function()
                        if Active and CollectorSwinging and VirtualInputMgr then
                            VimMouseHeld = true
                            pcall(function() VirtualInputMgr:SendMouseButtonEvent(sx, sy, 0, true, game, 0) end)
                        end
                    end)
                end
                if hum and not isScoopAnimPlaying(hum) then
                    pcall(function() hum:LoadAnimation(ScoopAnimObj):Play() end)
                end
                if ToolCollect then
                    pcall(function() ToolCollect:FireServer() end)
                end
            end
        end
    else
        if CollectorSwinging then
            CollectorSwinging = false
        end
        releaseVimMouse()
    end
end

task.spawn(function()
    while Active do
        if isFarmingActive() and not State.Converting and not State.ForceConvert and not BusyWithQuestAction then
            local fPos, fSize = getFieldBounds(State.SelectedField)
            local root, hum = getCharParts()
            if fPos and fSize and root and hum and hum.Health > 0 and isInsideField(root.Position, fPos, fSize, 0.62) then
                setCollectorActive(true, hum)
            else
                setCollectorActive(false)
            end
        else
            setCollectorActive(false)
        end
        task.wait(0.15)
    end
    setCollectorActive(false)
end)

-- ============================================================================
-- FARMING / MONSTER HUNTING / QUEST ORCHESTRATOR LOOP
-- ============================================================================
local function farmOneCycleOnField(fieldName, statusPrefix)
    State.SelectedField = fieldName
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then
        State.Status = "❌ Nie znaleziono pola: " .. tostring(fieldName)
        task.wait(0.5)
        return
    end
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then
        State.Status = "⏳ Czekam na respawn..."
        task.wait(0.5)
        return
    end

    if not isInsideField(root.Position, fPos, fSize, 0.56) then
        setCollectorActive(false)
        State.Status = "🏃 Lecę na pole: " .. fieldName
        glideToPos(fPos, 185, function()
            return (not isFarmingActive()) or State.ForceConvert or BusyWithQuestAction
        end)
        return
    end

    setCollectorActive(true, hum)
    local pol, cap = getCoreStats()
    local anyTok = State.AllTokens and select(1, findNearestAnyToken(root.Position, 150)) or nil
    if anyTok then
        State.Status = string.format("🧲 %s%s | All Tokens (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        dashToAnyToken(anyTok)
        return
    end
    local tok = State.CollectTokens and select(1, findNearestFieldToken(fPos, fSize, root.Position)) or nil
    if tok then
        State.Status = string.format("⚡ %s%s | Tokeny (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        dashToFieldToken(tok, fPos, fSize)
    else
        local t = os.clock() * 2.2
        local rx = math.max(8, fSize.X * 0.34)
        local rz = math.max(8, fSize.Z * 0.34)
        local standY = getFieldStandY(fPos, fSize)
        local orbitPt = Vector3.new(fPos.X + math.cos(t) * rx, standY, fPos.Z + math.sin(t) * rz)
        State.Status = string.format("🌾 %s%s (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        local prevT = os.clock()
        local stepEnd = prevT + 0.16
        while Active and isFarmingActive() and not State.ForceConvert and not BusyWithQuestAction and os.clock() < stepEnd do
            if State.CollectTokens and findNearestFieldToken(fPos, fSize, root.Position) then break end
            local rNow = select(1, getCharParts())
            if not rNow then break end
            local now = os.clock()
            local dt = math.min(now - prevT, 0.05)
            prevT = now
            local dVec = orbitPt - rNow.Position
            if dVec.Magnitude > 2 then
                rNow.CFrame = CFrame.new(rNow.Position + dVec.Unit * math.min(dVec.Magnitude, 95 * dt))
                zeroVel(rNow)
            end
            RunService.Heartbeat:Wait()
        end
    end
end

local function executeMonsterTask(taskObj)
    local mobName = taskObj.MonsterType or (taskObj.MonsterTypes and taskObj.MonsterTypes[1])
    local spawners = findMonsterSpawners(mobName)
    for _, sp in ipairs(spawners) do
        if not (Active and State.AutoQuest) or BusyWithQuestAction then break end
        if isMonsterSpawnerReady(sp) then
            local terr = sp:FindFirstChild("Territory")
            local targetPos = (terr and terr.Value and terr.Value:IsA("BasePart")) and terr.Value.Position or sp.Position
            local terrName = terr and terr.Value and tostring(terr.Value) or nil
            local fieldName = (terrName and getFieldBounds(terrName)) and terrName or getClosestFieldToPos(targetPos)
            if fieldName then
                State.SelectedField = fieldName
            end
            State.Status = string.format("⚔️ Szukam %s (%s)...", tostring(mobName), tostring(fieldName or sp.Name))
            glideToPos(targetPos, 180, function() return not State.AutoQuest or BusyWithQuestAction end)

            local beforeKills = 0
            local st0 = fetchPlayerStatsSafe()
            if st0 and st0.Totals and st0.Totals.Kills then
                beforeKills = st0.Totals.Kills[mobName] or 0
            end

            local waitEnd = os.clock() + 8.0
            local killed = false
            while Active and State.AutoQuest and not State.ForceConvert and not BusyWithQuestAction and os.clock() < waitEnd do
                farmOneCycleOnField(fieldName or State.SelectedField, "⚔️ " .. tostring(mobName) .. " | ")
                local st1 = fetchPlayerStatsSafe()
                if st1 and st1.Totals and st1.Totals.Kills and (st1.Totals.Kills[mobName] or 0) > beforeKills then
                    killed = true
                    break
                end
            end
            if not killed then
                SpawnerCooldowns[sp.Name] = os.clock() + 180
            else
                return true
            end
        end
    end
    return false
end

local LastWealthAttemptAt = 0
local function collectWealthClockIfReady()
    local toys = workspace:FindFirstChild("Toys")
    local wc = toys and toys:FindFirstChild("Wealth Clock")
    if not wc then return false end

    local cdObj = wc:FindFirstChild("Cooldown")
    local cdSec = (cdObj and cdObj:IsA("NumberValue")) and cdObj.Value or 3600
    local stats = fetchPlayerStatsSafe()
    if not stats then return false end

    local lastUse = (stats.ToyTimes and tonumber(stats.ToyTimes["Wealth Clock"])) or 0
    local srvNow = workspace:GetServerTimeNow()
    if (srvNow - lastUse) < cdSec then
        return false
    end
    if (os.clock() - LastWealthAttemptAt) < 35.0 then
        return false
    end

    local plat = wc:FindFirstChild("Platform")
    local circle = plat and plat:FindFirstChild("Circle")
    local padPos = (circle and circle:IsA("BasePart")) and circle.Position
        or (plat and plat:IsA("BasePart") and plat.Position)
    if not padPos then return false end

    LastWealthAttemptAt = os.clock()
    BusyWithQuestAction = true
    setCollectorActive(false)
    State.Status = "⏰ Lecę odebrać Wealth Clock..."

    local okRun, errRun = pcall(function()
        local okMove = glideToPos(padPos, 175)
        if not okMove then return end

        task.wait(0.35)
        if ToyEventEv then
            pcall(function() ToyEventEv:FireServer("Wealth Clock") end)
        end
        task.wait(0.55)

        local stAfter = fetchPlayerStatsSafe(true)
        local lastAfter = (stAfter and stAfter.ToyTimes and tonumber(stAfter.ToyTimes["Wealth Clock"])) or lastUse
        if (workspace:GetServerTimeNow() - lastAfter) < cdSec then
            State.Status = "✅ Odebrano Wealth Clock! Wracam do pracy..."
            task.wait(0.3)
            return
        end

        if VirtualInputMgr then
            pcall(function()
                VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.06)
                VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        local _, _, ab = getActivateButtonText()
        if ab then clickButtonSafe(ab) end
        task.wait(0.5)
        State.Status = "✅ Wealth Clock sprawdzony! Wracam do pracy..."
    end)

    BusyWithQuestAction = false
    setCharNoclip(false)
    if not okRun then
        warn("[BSS WealthClock err]:", errRun)
    end
    return okRun
end

task.spawn(function()
    local lastQuestScan = 0
    local lastNpcScan = 0
    local lastWealthScan = 0
    while Active do
        local okTick, errTick = pcall(function()
            -- 0. Priority: Wealth Clock (temporarily pauses other actions, then immediately resumes!)
            if State.AutoWealthClock and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not (State.AutoClaimHive and not findMyHive()) and (os.clock() - lastWealthScan) >= 8.0 then
                lastWealthScan = os.clock()
                collectWealthClockIfReady()
            end

            -- 1. Priority: Auto Collect Quest & Auto Get Quest checks (wait until hive claimed if AutoClaimHive ON)
            if (State.AutoCollectQuest or State.AutoGetQuest) and not State.Converting and not State.ForceConvert and not (State.AutoClaimHive and not findMyHive()) and (os.clock() - lastNpcScan) >= 6.0 then
                lastNpcScan = os.clock()
                local stats = fetchPlayerStatsSafe()
                if stats then
                    local readyList = evaluateQuests(stats)
                    local readyNpcSet = {}
                    for _, rq in ipairs(readyList) do
                        if rq.npc then readyNpcSet[rq.npc] = true end
                    end

                    local npcsW = workspace:FindFirstChild("NPCs")
                    local now = os.clock()

                    -- Auto Collect Quest: ONLY fly when NPC actually shows Alert (!) AND is marked Finish/Ready!
                    if State.AutoCollectQuest and npcsW then
                        for _, info in ipairs(QUEST_NPCS) do
                            if not (Active and State.AutoCollectQuest) then break end
                            local npcM = npcsW:FindFirstChild(info.name)
                            local onCd = NpcVisitCooldown[info.name] and now < NpcVisitCooldown[info.name]
                            local npcState = stats.NPCs and stats.NPCs[info.name]
                            local isFinish = readyNpcSet[info.name] or (npcState and npcState.Phase == "Finish")
                            if npcM and not onCd and getNpcAlertVisible(npcM) and isFinish then
                                local matchQ = nil
                                for _, rq in ipairs(readyList) do
                                    if rq.npc == info.name then matchQ = rq; break end
                                end
                                interactWithNpc(info.name, "collect", matchQ and matchQ.name or nil, (matchQ and matchQ.pool) or info.pools[1])
                                State.QuestsDone = State.QuestsDone + 1
                                lastQuestScan = 0
                            end
                        end
                    end

                    -- Auto Get Quest: ONLY fly when NPC actually shows Alert (!) AND is NOT waiting for turn-in!
                    if State.AutoGetQuest and npcsW then
                        for _, info in ipairs(QUEST_NPCS) do
                            if not (Active and State.AutoGetQuest) then break end
                            local npcM = npcsW:FindFirstChild(info.name)
                            local onCd = NpcVisitCooldown[info.name] and now < NpcVisitCooldown[info.name]
                            local npcState = stats.NPCs and stats.NPCs[info.name]
                            local isFinish = readyNpcSet[info.name] or (npcState and npcState.Phase == "Finish")
                            if npcM and not onCd and getNpcAlertVisible(npcM) and not isFinish then
                                interactWithNpc(info.name, "get", nil, info.pools[1])
                                State.QuestsTaken = State.QuestsTaken + 1
                                lastQuestScan = 0
                            end
                        end
                    end
                end
            end

            -- 2. Main Farm / Convert / Auto Quest loop (claim free hive FIRST after join!)
            if not isFarmingActive() and not State.ForceConvert then
                if State.AllTokens and not BusyWithQuestAction then
                    local root, hum = getCharParts()
                    if root and hum and hum.Health > 0 then
                        local anyTok = select(1, findNearestAnyToken(root.Position, 150))
                        if anyTok then
                            State.Status = "🧲 All Tokens (szukam najbliższych)..."
                            dashToAnyToken(anyTok)
                        else
                            task.wait(0.15)
                        end
                    else
                        task.wait(0.18)
                    end
                else
                    task.wait(0.18)
                end
            elseif State.AutoClaimHive and not findMyHive() then
                local _, claimedPos = ensureClaimedHive()
                if not claimedPos then
                    State.Status = "⏳ Brak wolnego ula — czekam przed farmieniem..."
                    task.wait(2.0)
                end
            else
                local pol, cap = getCoreStats()
                if State.ForceConvert or (State.AutoConvert and cap > 0 and pol >= cap * 0.99) then
                    convertAtHive()
                elseif State.AutoQuest then
                    if (os.clock() - lastQuestScan) >= 4.0 or not ActiveQuestTarget then
                        lastQuestScan = os.clock()
                        local stats = fetchPlayerStatsSafe()
                        if stats then
                            local _, best = evaluateQuests(stats)
                            ActiveQuestTarget = best
                            if best then
                                State.QuestStatus = string.format("📜 %s (%.0f%% | ~%ds)",
                                    best.name, best.avgPct * 100, math.floor(best.totalEstSec))
                            else
                                State.QuestStatus = "📜 Brak prostych questów (zbieram na najlepszym polu)"
                            end
                        end
                    end

                    if ActiveQuestTarget and ActiveQuestTarget.taskInfo then
                        local tObj = ActiveQuestTarget.taskInfo.task
                        if tObj.Type == "Defeat Monsters" then
                            if not executeMonsterTask(tObj) then
                                farmOneCycleOnField(State.SelectedField, "📜 ")
                            end
                        else
                            local statsNow = fetchPlayerStatsSafe()
                            local unlocked = statsNow and statsNow.UnlockedCells or 35
                            local targetField = tObj.Zone or getFieldForColor(tObj.Color, unlocked)
                            farmOneCycleOnField(targetField, "📜 ")
                        end
                    else
                        farmOneCycleOnField(State.SelectedField, "")
                    end
                else
                    farmOneCycleOnField(State.SelectedField, "")
                end
            end
        end)
        if not okTick then
            warn("[BSS MainLoop err]:", errTick)
            BusyWithQuestAction = false
            State.Converting = false
            setCollectorActive(false)
            setCharNoclip(false)
            task.wait(0.5)
        end
    end
end)

-- Anti-AFK (passive, safe)
if VirtualUser then
    addConn(LP.Idled:Connect(function()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end))
end

-- Auto-Rejoin on Session-Lock / Disconnect (e.g. "This file is loaded into a different session (Code 2)" / Error 267)
local RejoinStarted = false
local function triggerSafeRejoin(reasonMsg)
    if RejoinStarted or not Active or not State.AutoAttach then return end
    RejoinStarted = true
    saveConfig(true)
    local msg = tostring(reasonMsg or ""):lower()
    -- Wait 10s on Code 2 session lock so old server finishes releasing DataStore session before rejoin!
    local delaySec = (msg:find("different session") or msg:find("code 2")) and 10.0 or 5.0
    State.Status = string.format("🔄 Kick (%s) — rejoin za %ds...", msg:sub(1, 28), math.floor(delaySec))
    task.spawn(function()
        saveConfig(true)
        local qFn = (type(queue_on_teleport) == "function" and queue_on_teleport)
            or (type(queueonteleport) == "function" and queueonteleport)
            or (syn and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
            or (fluxus and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
        if qFn then
            pcall(function()
                if type(isfile) == "function" and type(readfile) == "function" and isfile("BSS_AutoFarm.lua") then
                    qFn("task.wait(3); loadstring(readfile('BSS_AutoFarm.lua'))()")
                elseif type(_G.__BSS_SCRIPT_URL) == "string" and #_G.__BSS_SCRIPT_URL > 0 then
                    qFn(string.format("task.wait(3); loadstring(game:HttpGet(%q))()", _G.__BSS_SCRIPT_URL))
                end
            end)
        end
        task.wait(delaySec)
        local okTS, ts = pcall(function() return game:GetService("TeleportService") end)
        if okTS and ts then
            for _ = 1, 6 do
                local okTp = pcall(function() ts:Teleport(game.PlaceId, LP) end)
                if okTp then break end
                task.wait(10.0)
            end
        end
    end)
end

pcall(function()
    local GuiService = game:GetService("GuiService")
    addConn(GuiService.ErrorMessageChanged:Connect(function(msg)
        if type(msg) == "string" and #msg > 0 then
            triggerSafeRejoin(msg)
        end
    end))
    local pgPrompt = CoreGui:FindFirstChild("RobloxPromptGui")
    local overlay = pgPrompt and pgPrompt:FindFirstChild("promptOverlay")
    if overlay then
        addConn(overlay.ChildAdded:Connect(function(ch)
            if ch.Name == "ErrorPrompt" then
                local msgText = "ErrorPrompt"
                pcall(function()
                    for _, d in ipairs(ch:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Name == "ErrorMessage" then
                            msgText = d.Text
                            break
                        end
                    end
                end)
                triggerSafeRejoin(msgText)
            end
        end))
    end
end)

-- ============================================================================
-- GUI WITH FIELD DRAWER + AUTO FARM + AUTO CONVERT + 3 QUEST OPTIONS (ALL OFF)
-- ============================================================================
local guiParent = nil
pcall(function() if type(gethui) == "function" then guiParent = gethui() end end)
if not guiParent then
    local okC = pcall(function() local _ = CoreGui.Name end)
    guiParent = okC and CoreGui or PG
end
pcall(function()
    local old = guiParent:FindFirstChild("BSS_AutoFarmGui")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "BSS_AutoFarmGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = guiParent

local Pill = Instance.new("TextButton")
Pill.Size = UDim2.new(0, 88, 0, 30)
Pill.Position = UDim2.new(0, 12, 0, 68)
Pill.Text = "🐝 BSS"
Pill.TextColor3 = Color3.fromRGB(255, 220, 85)
Pill.TextSize = 12
Pill.Font = Enum.Font.GothamBold
Pill.BackgroundColor3 = Color3.fromRGB(24, 24, 34)
Pill.BorderSizePixel = 0
Pill.Active = true
Pill.Draggable = true
Pill.Visible = false
Pill.Parent = gui
Instance.new("UICorner", Pill).CornerRadius = UDim.new(0, 15)

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 356, 0, 428)
Main.Position = UDim2.new(0, 16, 0, 56)
Main.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.ClipsDescendants = false
Main.Parent = gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)
local mainStroke = Instance.new("UIStroke", Main)
mainStroke.Color = Color3.fromRGB(235, 180, 45)
mainStroke.Thickness = 1.5

local MainScale = Instance.new("UIScale", Main)
local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local vy, vx = vp.Y, vp.X
    if vy > 0 and vy < 560 then
        MainScale.Scale = math.clamp((vy - 34) / 445, 0.48, 0.94)
    elseif vx > 0 and vx < 420 then
        MainScale.Scale = math.clamp((vx - 20) / 370, 0.58, 0.94)
    else
        MainScale.Scale = 1
    end
end
updateScale()
pcall(function()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.Y > 0 and cam.ViewportSize.Y < 520 then
        Main.Position = UDim2.new(0, 12, 0, 22)
    end
    if State.Minimized then
        Main.Visible = false
        Pill.Visible = true
    end
end)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 30)
TopBar.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -66, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.Text = "🐝 BEE SWARM • FARM & QUESTS"
Title.TextColor3 = Color3.fromRGB(255, 215, 90)
Title.TextSize = 12
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.BackgroundTransparency = 1
Title.Parent = TopBar

local function makeBtn(parent, text, pos, size, color)
    local b = Instance.new("TextButton")
    b.Position = pos
    b.Size = size
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local MinBtn   = makeBtn(TopBar, "–", UDim2.new(1, -56, 0, 4), UDim2.new(0, 24, 0, 22), Color3.fromRGB(55, 85, 135))
local CloseBtn = makeBtn(TopBar, "X", UDim2.new(1, -28, 0, 4), UDim2.new(0, 24, 0, 22), Color3.fromRGB(165, 45, 45))

local StatsLbl = Instance.new("TextLabel")
StatsLbl.Size = UDim2.new(1, -20, 0, 18)
StatsLbl.Position = UDim2.new(0, 10, 0, 34)
StatsLbl.Text = "Plecak: 0 / 0 (0%) | Miód: 0"
StatsLbl.TextColor3 = Color3.fromRGB(215, 225, 245)
StatsLbl.TextSize = 10
StatsLbl.Font = Enum.Font.GothamMedium
StatsLbl.TextXAlignment = Enum.TextXAlignment.Left
StatsLbl.BackgroundTransparency = 1
StatsLbl.Parent = Main

local StatusBox = Instance.new("TextLabel")
StatusBox.Size = UDim2.new(1, -20, 0, 30)
StatusBox.Position = UDim2.new(0, 10, 0, 54)
StatusBox.Text = State.Status
StatusBox.TextColor3 = Color3.fromRGB(255, 225, 120)
StatusBox.TextSize = 10
StatusBox.Font = Enum.Font.GothamBold
StatusBox.TextWrapped = true
StatusBox.BackgroundColor3 = Color3.fromRGB(26, 28, 40)
StatusBox.BorderSizePixel = 0
StatusBox.Parent = Main
Instance.new("UICorner", StatusBox).CornerRadius = UDim.new(0, 6)

local DrawerBtn = makeBtn(Main, "🗺️ Kraina: Pine Tree Forest  ▼", UDim2.new(0, 10, 0, 90), UDim2.new(1, -20, 0, 28), Color3.fromRGB(45, 75, 125))
DrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
local dPad = Instance.new("UIPadding", DrawerBtn)
dPad.PaddingLeft = UDim.new(0, 8)

local DrawerFrame = Instance.new("ScrollingFrame")
DrawerFrame.Size = UDim2.new(1, -20, 0, 200)
DrawerFrame.Position = UDim2.new(0, 10, 0, 120)
DrawerFrame.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
DrawerFrame.BorderSizePixel = 0
DrawerFrame.ScrollBarThickness = 5
DrawerFrame.CanvasSize = UDim2.new(0, 0, 0, #FIELDS * 28 + 8)
DrawerFrame.Visible = false
DrawerFrame.Active = true
DrawerFrame.ZIndex = 10
DrawerFrame.Parent = Main
Instance.new("UICorner", DrawerFrame).CornerRadius = UDim.new(0, 8)
local dStroke = Instance.new("UIStroke", DrawerFrame)
dStroke.Color = Color3.fromRGB(90, 145, 225)
dStroke.Thickness = 1.2

local FieldBtns = {}
for i, f in ipairs(FIELDS) do
    local b = makeBtn(DrawerFrame, string.format("  [%s] %s", f.tag, f.name), UDim2.new(0, 6, 0, 4 + (i - 1) * 28), UDim2.new(1, -16, 0, 24), Color3.fromRGB(38, 44, 58))
    b.TextSize = 10
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.ZIndex = 11
    FieldBtns[f.name] = { btn = b, tag = f.tag }
end

local FarmBtn    = makeBtn(Main, "🌾 AUTO FARM: OFF",         UDim2.new(0, 10, 0, 124), UDim2.new(1, -20, 0, 32), Color3.fromRGB(45, 140, 65))
local ConvBtn    = makeBtn(Main, "🍯 AUTO CONVERT: ON",       UDim2.new(0, 10, 0, 162), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(185, 125, 30))
local TokBtn     = makeBtn(Main, "🪙 TOKENY: ON",             UDim2.new(0.5, 4, 0, 162), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(45, 115, 155))
local NowConvBtn = makeBtn(Main, "🏠 KONWERTUJ TERAZ W ULU",    UDim2.new(0, 10, 0, 194), UDim2.new(1, -20, 0, 26), Color3.fromRGB(115, 75, 155))

-- Quest Section (3 options, ALL OFF by default)
local QuestLbl = Instance.new("TextLabel")
QuestLbl.Size = UDim2.new(1, -20, 0, 26)
QuestLbl.Position = UDim2.new(0, 10, 0, 228)
QuestLbl.Text = State.QuestStatus
QuestLbl.TextColor3 = Color3.fromRGB(170, 230, 255)
QuestLbl.TextSize = 10
QuestLbl.Font = Enum.Font.GothamBold
QuestLbl.TextWrapped = true
QuestLbl.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
QuestLbl.BorderSizePixel = 0
QuestLbl.Parent = Main
Instance.new("UICorner", QuestLbl).CornerRadius = UDim.new(0, 6)

local QuestBtn        = makeBtn(Main, "📜 AUTO QUEST (NAJŁATWIEJSZY): OFF", UDim2.new(0, 10, 0, 260), UDim2.new(1, -20, 0, 32), Color3.fromRGB(65, 70, 85))
local CollectQuestBtn = makeBtn(Main, "🎁 AUTO COLLECT: OFF",                UDim2.new(0, 10, 0, 298), UDim2.new(0.5, -14, 0, 28), Color3.fromRGB(65, 70, 85))
local GetQuestBtn     = makeBtn(Main, "📋 AUTO GET QUEST: OFF",              UDim2.new(0.5, 4, 0, 298), UDim2.new(0.5, -14, 0, 28), Color3.fromRGB(65, 70, 85))
CollectQuestBtn.TextSize = 10; GetQuestBtn.TextSize = 10
local AttachBtn       = makeBtn(Main, "🔄 AUTO ATTACH: ON",    UDim2.new(0, 10, 0, 332), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(40, 125, 115))
local ClaimHiveBtn    = makeBtn(Main, "🏠 CLAIM HIVE: ON",     UDim2.new(0.5, 4, 0, 332), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(50, 130, 85))
local AllTokensBtn    = makeBtn(Main, "🧲 ALL TOKENS: OFF",    UDim2.new(0, 10, 0, 364), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(65, 70, 85))
local WealthClockBtn  = makeBtn(Main, "⏰ WEALTH CLOCK: OFF",  UDim2.new(0.5, 4, 0, 364), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(65, 70, 85))
AttachBtn.TextSize = 10; ClaimHiveBtn.TextSize = 10; AllTokensBtn.TextSize = 10; WealthClockBtn.TextSize = 10

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -20, 0, 18)
Footer.Position = UDim2.new(0, 10, 1, -22)
Footer.Text = "[–] Minimalizuj • [End] Wyłącz • [Right Ctrl] Ukryj"
Footer.TextColor3 = Color3.fromRGB(130, 140, 165)
Footer.TextSize = 9
Footer.Font = Enum.Font.Gotham
Footer.BackgroundTransparency = 1
Footer.Parent = Main

local function refreshUI()
    local pol, cap, hon = getCoreStats()
    local pct = math.floor((pol / math.max(1, cap)) * 100 + 0.5)
    StatsLbl.Text = string.format("Plecak: %s / %s (%d%%) | Miód: %s | Oddane Q: %d",
        formatNum(pol), formatNum(cap), pct, formatNum(hon), State.QuestsDone)
    StatusBox.Text = State.Status
    QuestLbl.Text = State.QuestStatus

    DrawerBtn.Text = string.format("🗺️ Kraina: %s  %s", State.SelectedField, State.DrawerOpen and "▲" or "▼")
    DrawerFrame.Visible = State.DrawerOpen

    for name, info in pairs(FieldBtns) do
        local sel = (State.SelectedField == name)
        info.btn.Text = string.format(" %s [%s] %s", sel and "▶" or " ", info.tag, name)
        info.btn.BackgroundColor3 = sel and Color3.fromRGB(50, 130, 85) or Color3.fromRGB(38, 44, 58)
    end

    FarmBtn.Text = State.AutoFarm and "⏸️ AUTO FARM: ON" or "🌾 AUTO FARM: OFF"
    FarmBtn.BackgroundColor3 = State.AutoFarm and Color3.fromRGB(185, 65, 45) or Color3.fromRGB(45, 140, 65)

    ConvBtn.Text = State.AutoConvert and "🍯 AUTO CONVERT: ON" or "🍯 AUTO CONVERT: OFF"
    ConvBtn.BackgroundColor3 = State.AutoConvert and Color3.fromRGB(185, 125, 30) or Color3.fromRGB(65, 70, 85)

    TokBtn.Text = State.CollectTokens and "🪙 TOKENY: ON" or "🪙 TOKENY: OFF"
    TokBtn.BackgroundColor3 = State.CollectTokens and Color3.fromRGB(45, 115, 155) or Color3.fromRGB(65, 70, 85)

    QuestBtn.Text = State.AutoQuest and "📜 AUTO QUEST: ON" or "📜 AUTO QUEST (NAJŁATWIEJSZY): OFF"
    QuestBtn.BackgroundColor3 = State.AutoQuest and Color3.fromRGB(45, 130, 185) or Color3.fromRGB(65, 70, 85)

    CollectQuestBtn.Text = State.AutoCollectQuest and "🎁 AUTO COLLECT: ON" or "🎁 AUTO COLLECT: OFF"
    CollectQuestBtn.BackgroundColor3 = State.AutoCollectQuest and Color3.fromRGB(45, 140, 85) or Color3.fromRGB(65, 70, 85)

    GetQuestBtn.Text = State.AutoGetQuest and "📋 AUTO GET QUEST: ON" or "📋 AUTO GET QUEST: OFF"
    GetQuestBtn.BackgroundColor3 = State.AutoGetQuest and Color3.fromRGB(125, 85, 175) or Color3.fromRGB(65, 70, 85)

    AttachBtn.Text = State.AutoAttach and "🔄 AUTO ATTACH: ON" or "🔄 AUTO ATTACH: OFF"
    AttachBtn.BackgroundColor3 = State.AutoAttach and Color3.fromRGB(40, 125, 115) or Color3.fromRGB(65, 70, 85)

    ClaimHiveBtn.Text = State.AutoClaimHive and "🏠 CLAIM HIVE: ON" or "🏠 CLAIM HIVE: OFF"
    ClaimHiveBtn.BackgroundColor3 = State.AutoClaimHive and Color3.fromRGB(50, 130, 85) or Color3.fromRGB(65, 70, 85)

    AllTokensBtn.Text = State.AllTokens and "🧲 ALL TOKENS: ON" or "🧲 ALL TOKENS: OFF"
    AllTokensBtn.BackgroundColor3 = State.AllTokens and Color3.fromRGB(165, 105, 35) or Color3.fromRGB(65, 70, 85)

    WealthClockBtn.Text = State.AutoWealthClock and "⏰ WEALTH CLOCK: ON" or "⏰ WEALTH CLOCK: OFF"
    WealthClockBtn.BackgroundColor3 = State.AutoWealthClock and Color3.fromRGB(155, 130, 35) or Color3.fromRGB(65, 70, 85)
end

local function shutdownAll()
    saveConfig(false)
    Active = false
    State.AutoFarm = false
    State.AutoQuest = false
    State.AutoCollectQuest = false
    State.AutoGetQuest = false
    State.ForceConvert = false
    setCollectorActive(false)
    setCharNoclip(false)
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if gui and gui.Parent then gui:Destroy() end
    _G.__BSS_SCRIPT_RUNNING = false
end
_G.__BSS_SCRIPT_SHUTDOWN = shutdownAll

MinBtn.MouseButton1Click:Connect(function() Main.Visible = false; Pill.Visible = true; State.Minimized = true; saveConfig(true) end)
Pill.MouseButton1Click:Connect(function() Pill.Visible = false; Main.Visible = true; State.Minimized = false; saveConfig(true) end)
CloseBtn.MouseButton1Click:Connect(shutdownAll)

DrawerBtn.MouseButton1Click:Connect(function()
    State.DrawerOpen = not State.DrawerOpen
    refreshUI()
end)

for name, info in pairs(FieldBtns) do
    info.btn.MouseButton1Click:Connect(function()
        State.SavedField = name
        State.SelectedField = name
        State.DrawerOpen = false
        State.Status = "🗺️ Wybrano krainę: " .. name
        saveConfig(true)
        refreshUI()
    end)
end

FarmBtn.MouseButton1Click:Connect(function()
    State.AutoFarm = not State.AutoFarm
    if State.AutoFarm then
        State.SelectedField = State.SavedField or State.SelectedField
        State.Status = "▶️ Start Auto Farm -> " .. State.SelectedField
    else
        setCharNoclip(false)
        State.Status = "⏸️ Zatrzymano Auto Farm."
    end
    saveConfig(true)
    refreshUI()
end)

ConvBtn.MouseButton1Click:Connect(function() State.AutoConvert = not State.AutoConvert; saveConfig(true); refreshUI() end)
TokBtn.MouseButton1Click:Connect(function() State.CollectTokens = not State.CollectTokens; saveConfig(true); refreshUI() end)

NowConvBtn.MouseButton1Click:Connect(function()
    if getCoreStats() <= 0 then
        State.Status = "ℹ️ Plecak jest już pusty!"
    else
        State.ForceConvert = true
        State.Status = "🏠 Idę konwertować do ula..."
    end
    refreshUI()
end)

QuestBtn.MouseButton1Click:Connect(function()
    State.AutoQuest = not State.AutoQuest
    ActiveQuestTarget = nil
    if State.AutoQuest then
        State.QuestStatus = "📜 Skanuję questy i szukam najłatwiejszego..."
    else
        setCharNoclip(false)
        State.QuestStatus = "📜 Auto Quest wyłączony."
    end
    saveConfig(true)
    refreshUI()
end)

CollectQuestBtn.MouseButton1Click:Connect(function()
    State.AutoCollectQuest = not State.AutoCollectQuest
    saveConfig(true)
    refreshUI()
end)

GetQuestBtn.MouseButton1Click:Connect(function()
    State.AutoGetQuest = not State.AutoGetQuest
    saveConfig(true)
    refreshUI()
end)

AttachBtn.MouseButton1Click:Connect(function()
    State.AutoAttach = not State.AutoAttach
    saveConfig(true)
    refreshUI()
end)

ClaimHiveBtn.MouseButton1Click:Connect(function()
    State.AutoClaimHive = not State.AutoClaimHive
    saveConfig(true)
    refreshUI()
end)

AllTokensBtn.MouseButton1Click:Connect(function()
    State.AllTokens = not State.AllTokens
    saveConfig(true)
    refreshUI()
end)

WealthClockBtn.MouseButton1Click:Connect(function()
    State.AutoWealthClock = not State.AutoWealthClock
    saveConfig(true)
    refreshUI()
end)

-- If joined without a hive and AutoClaimHive is ON (even before toggling farm), claim a free hive automatically
task.spawn(function()
    task.wait(0.8)
    if Active and State.AutoClaimHive and not isFarmingActive() and not findMyHive() then
        ensureClaimedHive()
    end
end)

addConn(UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.End then
        shutdownAll()
    elseif inp.KeyCode == Enum.KeyCode.RightControl then
        if Main and Main.Parent then
            Main.Visible = not Main.Visible
            Pill.Visible = not Main.Visible
            State.Minimized = not Main.Visible
            saveConfig(true)
        end
    end
end))

pcall(refreshUI)
local lastCfgPing = os.clock()
task.spawn(function()
    while Active do
        pcall(refreshUI)
        pcall(updateScale)
        if (os.clock() - lastCfgPing) >= 15.0 then
            lastCfgPing = os.clock()
            saveConfig(true)
        end
        task.wait(0.2)
    end
end)
