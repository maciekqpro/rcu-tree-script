--[[
    ================================================================
    TTD MACRO v4 — PURE REMOTE EDITION (PC Xeno + Telefon Alpha/Delta)
    ================================================================
    - 100% BEZPOŚREDNIE REMOTE'Y (DataRemote + sha512_256 IdentifiersContainer):
      * Stawianie:    TryPlaceTroop (ZERO myszki, ZERO kamery, dokładne XYZ + rot!)
      * Ulepszanie:   UpgradeTroop  (natychmiastowe, bez otwierania UnitManager!)
      * Sprzedaż:     SellTroop
      * Target:       ChangeTargetting
      * Auto-Skip:    VoteSkipWave
      * Auto-Vote:    VoteMap
      * Auto-Replay:  PlayMatchAgain (+ Auto-Attach & Auto-Start po teleporcie)
      * Auto-Speed:   MatchSpeedControl (domyślnie 2x / 1.5x / OFF)
    - 5 trwałych profili na dysku: Tymczasowe, Easy, Medium, Hard, Nightmare
      + Kopiuj + Import JSON (przenoszenie makr między PC a telefonem!)
    - Responsywne GUI pod PC i telefon (przycisk "–" minimalizuje do pigułki)
    - Skróty PC: [Right Ctrl] = Ukryj/Pokaż  |  [End] = Wyłącz (Kill)
]]

if _G.__TTD_MACRO_RUNNING then
    pcall(function()
        if type(_G.__TTD_MACRO_SHUTDOWN) == "function" then
            _G.__TTD_MACRO_SHUTDOWN(true)
        end
    end)
    task.wait(0.15)
end
_G.__TTD_MACRO_RUNNING = true

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local GuiService        = game:GetService("GuiService")
local HttpService       = game:GetService("HttpService")
local StarterGui        = game:GetService("StarterGui")
local CoreGui           = game:GetService("CoreGui")

local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PG = LP:WaitForChild("PlayerGui", 30)

local ScriptActive = true
local Conns = {}
local function addConn(c)
    if c then table.insert(Conns, c) end
    return c
end

local function notify(title, text, dur)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = tostring(title or "TTD Macro"),
            Text = tostring(text or ""),
            Duration = dur or 4,
        })
    end)
end

-- ====================================================================
-- STAŁE HASHE SHA512_256 (IDENTYCZNE NA PC I TELEFONIE!)
-- ====================================================================
local REMOTE_HASHES = {
    TryPlaceTroop    = "61be1b53ca512c4feac6a8c0555080b92dfbeb030726e473dc1b130ef5d2463b",
    UpgradeTroop     = "807555be05f1ec173b4f88d8fddb49136c981240ee14f40e28b3d696c929aab3",
    SellTroop        = "a0351b315c12b46fd2d7b8c2b008e19700201495f63ae407434e027d735cbcff",
    VoteSkipWave     = "f8ee0dbd9752ddf23ffe5d090ae2798a97f10fcbfb4c5935d8cc7a2b4556116a",
    VoteMap          = "d86c8563b85f2c459fd18b9a35d3a74fb127e4bd224aaa73d4ffce93f52ca88a",
    PlayMatchAgain   = "0c911ec31911c72ec93be71925e7ff69e60553031e1efce16eb50ac8271853e5",
    ChangeTargetting = "433d96e3dc2a439bffc917480803b33406144607b819ca26ecc392a7326e7367",
}

local RESUME_FILE = "TTD_Macro_AutoResume.json"
local MACRO_SLOTS = { "Tymczasowe", "Easy", "Medium", "Hard", "Nightmare" }
local SLOT_COLORS = {
    Tymczasowe = Color3.fromRGB(50, 120, 175),
    Easy       = Color3.fromRGB(45, 145, 75),
    Medium     = Color3.fromRGB(185, 130, 35),
    Hard       = Color3.fromRGB(185, 60, 50),
    Nightmare  = Color3.fromRGB(125, 50, 175),
}

local State = {
    Recording      = false,
    Playing        = false,
    AutoSkip       = true,
    AutoSpeed      = 2, -- 2 = 2x (domyślne), 1.5 = 1.5x, 0 = OFF
    AutoReplay     = true,
    AutoVote       = true,
    SpeedLocked    = false,
    ActiveSlot     = "Tymczasowe",
    PlaceFormat    = nil, -- auto-kalibracja: 1=CFrame/name, 2=Vec3/name, 3=CFrame/uuid, 4=Vec3/uuid
    Status         = "Gotowy (Pure Remote). Nagraj lub wczytaj makro.",
    StepIndex      = 0,
    LoopCount      = 0,
    TeleportQueued = false,
    Macro          = {
        mapId      = "",
        difficulty = "",
        steps      = {},
    },
}
local SlotCounts = { Tymczasowe = 0, Easy = 0, Medium = 0, Hard = 0, Nightmare = 0 }

local RecState = {
    nextUid       = 0,
    modelToUid    = {},
    troopIdToUid  = {},
    uidLastLevel  = {},
    uidLastTarget = {},
    hookedModels  = {},
    conns         = {},
}
local PlayState = {
    uidToModel   = {},
    uidToCard    = {},
    uidToTroopId = {},
    uidToPos     = {},
    uidToName    = {},
}
local TimerState = {
    lastSec   = 0,
    lastClock = os.clock(),
    hooked    = false,
}

-- ====================================================================
-- WARSTWA SIECIOWA: 100% BEZPOŚREDNI REMOTE (OMIJANIE IsValid!)
-- ====================================================================
local DirectFireServer = nil -- opcjonalny wewnętrzny fireServer (na Alpha/Delta itp.)
pcall(function()
    local dbg = debug or {}
    if type(getsenv) == "function" and type(dbg.getupvalue) == "function" then
        local mfF = PG:FindFirstChild("MainFrames")
        local sh = mfF and mfF:FindFirstChild("BottomBar")
            and mfF.BottomBar:FindFirstChild("Troops")
            and mfF.BottomBar.Troops:FindFirstChild("SelectorHandler")
        local env = sh and getsenv(sh)
        if env and type(env.Changed) == "function" then
            for i = 1, 20 do
                local ok, v = pcall(dbg.getupvalue, env.Changed, i)
                if not ok then break end
                if type(v) == "table" and rawget(v, "Network") and type(v.Network.Fire) == "function" then
                    -- upval[2] to wewnętrzne fireServer — pomija IsValid ("please ban me")!
                    local okF, fs = pcall(dbg.getupvalue, v.Network.Fire, 2)
                    if okF and type(fs) == "function" then
                        DirectFireServer = fs
                    end
                    break
                end
            end
        end
    end
end)

local function getDataRemote()
    local nc = ReplicatedStorage:FindFirstChild("NetworkingContainer")
    local dr = nc and nc:FindFirstChild("DataRemote")
    if dr and dr:IsA("RemoteEvent") then return dr end
    return nil
end

local function getRemoteOpcode(name)
    local h = REMOTE_HASHES[name]
    if not h then return nil end
    local ic = ReplicatedStorage:FindFirstChild("IdentifiersContainer")
    if not ic then return nil end
    local sv = ic:FindFirstChild("RE_" .. h)
    if sv and sv:IsA("StringValue") and #sv.Value > 0 then
        return sv.Value
    end
    return nil
end

local function getNilIdentifier()
    local ic = ReplicatedStorage:FindFirstChild("IdentifiersContainer")
    local sv = ic and ic:FindFirstChild("NilIdentifier")
    return (sv and sv:IsA("StringValue")) and sv.Value or nil
end

local function sendRemote(name, ...)
    -- Metoda 0 (telefon Alpha/Delta): prawdziwy wewnętrzny fireServer gry — 100% poprawny format paczki.
    -- Musi iść PIERWSZY, bo dr:FireServer nigdy nie rzuca błędu (fallback nigdy by się nie odpalił).
    if type(DirectFireServer) == "function" then
        local packed = table.pack(...)
        local ok = pcall(function()
            DirectFireServer(name, table.unpack(packed, 1, packed.n))
        end)
        if ok then return true end
    end

    -- Metoda 1 (PC Xeno): ręczna paczka na DataRemote — shortcut: format niepotwierdzony spy'em OUT
    local dr = getDataRemote()
    local op = getRemoteOpcode(name)
    if dr and op then
        local args = table.pack(...)
        local nilId = getNilIdentifier()
        local packet = { op }
        for i = 1, args.n do
            local val = args[i]
            if val == nil and nilId then
                packet[i + 1] = nilId
            else
                packet[i + 1] = val
            end
        end
        local ok = pcall(function()
            dr:FireServer({ packet })
        end)
        if ok then return true end
    end

    -- Metoda 2 (wewnętrzny executor jak Alpha/Delta, gdy opcode jeszcze nie zarejestrowany):
    -- wywołuje bezpośrednio fireServer (upval[2]), omijając IsValid!
    if type(DirectFireServer) == "function" then
        local packed = table.pack(...)
        local ok = pcall(function()
            DirectFireServer(name, table.unpack(packed, 1, packed.n))
        end)
        if ok then return true end
    end

    return false
end

-- Pomocniczy klik GUI tylko jako awaryjny fallback dla VoteMap / PlayMatchAgain
local function clickGuiFallback(obj)
    if not (obj and obj.Parent and obj:IsA("GuiObject") and obj.Visible) then return false end
    if type(firesignal) == "function" and obj:IsA("GuiButton") then
        local ok = pcall(firesignal, obj.Activated)
        if ok then return true end
    end
    if VIM then
        local sz = obj.AbsoluteSize
        if sz.X >= 4 and sz.Y >= 4 then
            local inset = Vector2.zero
            pcall(function() inset = GuiService:GetGuiInset() end)
            local cx = math.floor(obj.AbsolutePosition.X + sz.X * 0.5 + inset.X + 0.5)
            local cy = math.floor(obj.AbsolutePosition.Y + sz.Y * 0.5 + inset.Y + 0.5)
            local ok = pcall(function()
                VIM:SendMouseMoveEvent(cx, cy, game)
                task.wait(0.025)
                VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                task.wait(0.03)
                VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
            end)
            if ok then return true end
        end
    end
    return false
end

-- ====================================================================
-- POMOCNIKI GRY (MATCHDATA, TIMER MS, MONEY, TROOPS, HOTBAR)
-- ====================================================================
local function isLobby()
    local v = ReplicatedStorage:FindFirstChild("IsLobby")
    return v and v:IsA("BoolValue") and v.Value == true
end

local function parseMoneyValue(v)
    if type(v) == "number" then return v end
    local s = tostring(v or ""):gsub("<[^>]->", ""):gsub(",", "")
    local num, suf = s:match("(%d+%.?%d*)%s*([KkMmBb]?)")
    local n = tonumber(num) or 0
    suf = (suf or ""):upper()
    if suf == "K" then
        n = n * 1000
    elseif suf == "M" then
        n = n * 1000000
    elseif suf == "B" then
        n = n * 1000000000
    end
    return math.floor(n + 0.5)
end

local function getMoney()
    local best = 0
    pcall(function()
        local ls = LP and LP:FindFirstChild("leaderstats")
        local m = ls and ls:FindFirstChild("Money")
        if m then
            local v = parseMoneyValue(m.Value)
            if v > best then best = v end
        end
    end)
    if best == 0 then
        pcall(function()
            local mGui = PG and PG:FindFirstChild("Match")
            local mf = mGui and mGui:FindFirstChild("MoneyFrame")
            local gm = mf and mf:FindFirstChild("GameMoney")
            if gm and (gm:IsA("TextLabel") or gm:IsA("TextButton")) then
                local v = parseMoneyValue(gm.Text)
                if v > best then best = v end
            end
        end)
    end
    return best
end

local function getMatchVal(name, default)
    local md = ReplicatedStorage:FindFirstChild("MatchData")
    local v = md and md:FindFirstChild(name)
    if v and v:IsA("ValueBase") then return v.Value end
    return default
end

local function getCurrentWave() return tonumber(getMatchVal("CurrentWave", 0)) or 0 end
local function getVotingSeconds() return tonumber(getMatchVal("Voting", 0)) or 0 end

local function getMapId()
    local m = tostring(getMatchVal("MapId", ""))
    if m == "" then m = tostring(workspace:GetAttribute("CurrentMapId") or "") end
    return m
end

local function getDifficultyId() return tostring(getMatchVal("DifficultyId", "")) end

local function hookMatchTimer()
    if TimerState.hooked then return end
    local md = ReplicatedStorage:FindFirstChild("MatchData")
    local mt = md and md:FindFirstChild("MatchTimer")
    if mt and mt:IsA("ValueBase") then
        TimerState.hooked = true
        TimerState.lastSec = tonumber(mt.Value) or 0
        TimerState.lastClock = os.clock()
        addConn(mt.Changed:Connect(function(v)
            TimerState.lastSec = tonumber(v) or 0
            TimerState.lastClock = os.clock()
        end))
    end
end
hookMatchTimer()

local function getMatchTimeMs()
    if not TimerState.hooked then hookMatchTimer() end
    local sec = tonumber(getMatchVal("MatchTimer", 0)) or 0
    if sec ~= TimerState.lastSec then
        TimerState.lastSec = sec
        TimerState.lastClock = os.clock()
    end
    if sec <= 0 then return 0 end
    local sub = math.clamp(os.clock() - TimerState.lastClock, 0, 0.999)
    return math.floor(sec * 1000 + sub * 1000 + 0.5)
end

local function formatTimeMs(ms)
    ms = math.max(0, math.floor(tonumber(ms) or 0))
    local totalSec = math.floor(ms / 1000)
    return string.format("%02d:%02d.%03d", math.floor(totalSec / 60), totalSec % 60, ms % 1000)
end

local function isMatchFinished()
    local ok, vis = pcall(function()
        local f = PG:FindFirstChild("FinishUI")
        local mf = f and f:FindFirstChild("MatchFinish")
        return mf and mf.Visible == true
    end)
    return ok and vis == true
end

local function canSkipWave()
    local ok, val = pcall(function()
        local md = ReplicatedStorage:FindFirstChild("MatchData")
        local sk = md and md:FindFirstChild("Skip")
        local cs = sk and sk:FindFirstChild("CanSkip")
        return cs and cs.Value == true
    end)
    return ok and val == true
end

local function hasVotedSkip()
    local ok, val = pcall(function()
        local md = ReplicatedStorage:FindFirstChild("MatchData")
        local sk = md and md:FindFirstChild("Skip")
        local vp = sk and sk:FindFirstChild("VotedPlayers")
        return vp and vp:FindFirstChild(tostring(LP.UserId)) ~= nil
    end)
    return ok and val == true
end

local function getCurrentMatchSpeed()
    local sm = ReplicatedStorage:FindFirstChild("SpeedMultiplier")
    return (sm and sm:IsA("ValueBase")) and (tonumber(sm.Value) or 1) or 1
end

local function getModelYawDeg(model)
    local ok, cf = pcall(function() return model:GetPivot() end)
    if not ok or typeof(cf) ~= "CFrame" then return 0 end
    local _, ry, _ = cf:ToOrientation()
    -- Zaokrąglij do 45° (8 kątów Placement.Rotate: 0, 45, 90, 135, 180, 225, 270, 315)
    local deg = math.deg(ry) % 360
    return (math.floor((deg + 22.5) / 45) * 45) % 360
end

local function resolveGroundPos(worldPos)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local excl = {}
    if LP.Character then table.insert(excl, LP.Character) end
    local tf = workspace:FindFirstChild("Troops")
    if tf then table.insert(excl, tf) end
    local af = workspace:FindFirstChild("Attackers")
    if af then table.insert(excl, af) end
    rp.FilterDescendantsInstances = excl

    local hit = workspace:Raycast(Vector3.new(worldPos.X, worldPos.Y + 6, worldPos.Z), Vector3.new(0, -45, 0), rp)
    if hit then
        return Vector3.new(worldPos.X, hit.Position.Y, worldPos.Z)
    end
    return worldPos
end

local function getHotbarSlots()
    local slots = {}
    pcall(function()
        local mf = PG:FindFirstChild("MainFrames")
        local bb = mf and mf:FindFirstChild("BottomBar")
        local tr = bb and bb:FindFirstChild("Troops")
        if not tr then return end
        for i = 1, 9 do
            local container = tr:FindFirstChild("Troop" .. i)
            if container and container.Visible then
                for _, ch in ipairs(container:GetChildren()) do
                    if ch:IsA("Frame") and ch:FindFirstChild("InteractiveButton") then
                        local uName = tostring(ch:GetAttribute("UnitName") or "")
                        local priceLbl = ch:FindFirstChild("Price")
                        local price = priceLbl and parseMoneyValue(priceLbl.Text) or 0
                        slots[i] = {
                            slot = i,
                            unit = uName,
                            uuid = ch.Name,
                            price = price,
                        }
                        break
                    end
                end
            end
        end
    end)
    return slots
end

local function findHotbarSlotForUnit(unitName)
    local slots = getHotbarSlots()
    local want = tostring(unitName or "")
    if want == "" then return nil end
    local wantLow = want:lower()
    for _, s in pairs(slots) do
        if s.unit ~= "" and (s.unit == want or s.unit:lower() == wantLow) then
            return s
        end
    end
    return nil
end

local function getMyTroops()
    local out = {}
    local tf = workspace:FindFirstChild("Troops")
    if not tf then return out end
    for _, m in ipairs(tf:GetChildren()) do
        if m:IsA("Model") then
            local owner = m:FindFirstChild("TroopOwner")
            if owner and owner.Value == LP then
                table.insert(out, m)
            end
        end
    end
    return out
end

local function getUnitManagerCardPrice(model, uid)
    local price = 0
    local isMax = false
    pcall(function()
        local umGui = PG:FindFirstChild("UnitManager")
        local um = umGui and umGui:FindFirstChild("UnitManager")
        local list = um and um:FindFirstChild("List")
        if not list then return end
        local card = uid and PlayState.uidToCard[uid]
        if not (card and card.Parent == list) then
            local cards = {}
            for _, ch in ipairs(list:GetChildren()) do
                if ch:IsA("GuiObject") and ch.Name == model.Name and ch:FindFirstChild("Card") then
                    table.insert(cards, ch)
                end
            end
            table.sort(cards, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
            local lvl = model:FindFirstChild("TroopLevel") and model.TroopLevel.Value or 1
            for _, c in ipairs(cards) do
                local cf = c:FindFirstChild("Card")
                local cl = cf and cf:FindFirstChild("CurrentLevel")
                if cl and cl.Text == ("Level " .. tostring(lvl)) then
                    card = c
                    break
                end
            end
            card = card or cards[1]
            if card and uid then PlayState.uidToCard[uid] = card end
        end
        if card and card:FindFirstChild("Card") then
            local upgBtn = card.Card:FindFirstChild("UpgradeButton")
            if upgBtn then
                local t = upgBtn:FindFirstChild("Title")
                if t and t.Text == "MAX" then isMax = true end
                local p = upgBtn:FindFirstChild("Price")
                if p and p.Visible then price = parseMoneyValue(p.Text) end
            end
        end
    end)
    return price, isMax
end

-- ====================================================================
-- ZAPIS / ODCZYT / KOPIOWANIE / IMPORT 5 PROFILI MAKR
-- ====================================================================
local function getSlotFilename(slotName)
    local clean = tostring(slotName or State.ActiveSlot or "Tymczasowe"):gsub("[^%w_%-]", "_")
    return "TTD_Macro_Slot_" .. clean .. ".json"
end

local function readSlotData(slotName)
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return nil end
    local fname = getSlotFilename(slotName)
    local okE, exists = pcall(isfile, fname)
    if not (okE and exists) then return nil end
    local okR, raw = pcall(readfile, fname)
    if not (okR and type(raw) == "string" and #raw > 0) then return nil end
    local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
    if okD and type(dec) == "table" and type(dec.steps) == "table" then return dec end
    return nil
end

local function refreshSlotCounts()
    for _, slotName in ipairs(MACRO_SLOTS) do
        local dec = readSlotData(slotName)
        SlotCounts[slotName] = dec and #dec.steps or 0
    end
end

local function saveMacroToSlot(slotName)
    slotName = slotName or State.ActiveSlot or "Tymczasowe"
    if type(writefile) ~= "function" then
        notify("TTD Macro", "Brak writefile w executorze!", 4)
        return false
    end
    if State.Macro.mapId == "" then State.Macro.mapId = getMapId() end
    if State.Macro.difficulty == "" then
        local d = getDifficultyId()
        State.Macro.difficulty = (d ~= "" and d) or slotName
    end
    State.ActiveSlot = slotName
    local ok, encoded = pcall(function() return HttpService:JSONEncode(State.Macro) end)
    if not ok then return false end
    local okW = pcall(writefile, getSlotFilename(slotName), encoded)
    if okW then
        SlotCounts[slotName] = #State.Macro.steps
        State.Status = string.format("💾 Zapisano [%s]: %d kroków", slotName, #State.Macro.steps)
    end
    return okW
end

local function loadMacroFromSlot(slotName)
    slotName = slotName or State.ActiveSlot or "Tymczasowe"
    local dec = readSlotData(slotName)
    if dec and #dec.steps > 0 then
        State.Macro = dec
        State.ActiveSlot = slotName
        State.StepIndex = 0
        SlotCounts[slotName] = #dec.steps
        State.Status = string.format("📂 Wczytano [%s]: %d kroków (%s)", slotName, #dec.steps, tostring(dec.difficulty or slotName))
        return true
    end
    State.Status = "⚠️ Profil [" .. slotName .. "] jest pusty!"
    return false
end

local function copyMacroFromSlot(slotName)
    slotName = slotName or State.ActiveSlot or "Tymczasowe"
    if State.Recording or State.Playing then
        notify("TTD Macro", "Najpierw zatrzymaj nagrywanie/odtwarzanie!", 3)
        return false
    end
    local dec = readSlotData(slotName)
    if not (dec and #dec.steps > 0) then
        if State.ActiveSlot == slotName and #State.Macro.steps > 0 then
            dec = State.Macro
        else
            State.Status = "⚠️ Profil [" .. slotName .. "] jest pusty!"
            return false
        end
    end
    local okE, encoded = pcall(function() return HttpService:JSONEncode(dec) end)
    if not okE then return false end
    local okD, cloned = pcall(function() return HttpService:JSONDecode(encoded) end)
    if not (okD and type(cloned) == "table") then return false end

    State.Macro = cloned
    State.StepIndex = 0
    local clipFn = setclipboard or toclipboard
    if type(clipFn) == "function" then pcall(clipFn, encoded) end
    State.Status = string.format("📋 Skopiowano [%s] (%d kr.) -> kliknij Zapisz na innym slocie!", slotName, #cloned.steps)
    notify("TTD Macro", "Skopiowano do bufora i schowka! Kliknij Zapisz na wybranym profilu.", 4)
    return true
end

local function importMacroJson(rawJson)
    if type(rawJson) ~= "string" or #rawJson < 10 then
        State.Status = "⚠️ Wklej poprawny JSON makra!"
        return false
    end
    local okD, dec = pcall(function() return HttpService:JSONDecode(rawJson) end)
    if okD and type(dec) == "table" and type(dec.steps) == "table" and #dec.steps > 0 then
        State.Macro = dec
        State.ActiveSlot = "Tymczasowe"
        State.StepIndex = 0
        saveMacroToSlot("Tymczasowe")
        State.Status = string.format("📥 Zaimportowano %d kroków do [Tymczasowe]!", #dec.steps)
        return true
    end
    State.Status = "❌ Błędny format JSON makra!"
    return false
end

local function clearMacroSlot(slotName)
    slotName = slotName or State.ActiveSlot or "Tymczasowe"
    if State.Recording or State.Playing then
        notify("TTD Macro", "Zatrzymaj nagrywanie/odtwarzanie!", 3)
        return
    end
    local fname = getSlotFilename(slotName)
    local deleted = false
    if type(delfile) == "function" and type(isfile) == "function" then
        local okE, ex = pcall(isfile, fname)
        if okE and ex then deleted = pcall(delfile, fname) end
    end
    if not deleted and type(writefile) == "function" then
        pcall(writefile, fname, HttpService:JSONEncode({ mapId = "", difficulty = slotName, steps = {} }))
    end
    SlotCounts[slotName] = 0
    if State.ActiveSlot == slotName then
        State.Macro.steps = {}
        State.StepIndex = 0
    end
    State.Status = "🗑️ Wyczyszczono profil [" .. slotName .. "]."
end

local function saveAutoResume(activeFlag, nextLoopCount)
    if type(writefile) ~= "function" then return end
    local payload = {
        active     = activeFlag == true,
        activeSlot = State.ActiveSlot,
        autoSkip   = State.AutoSkip,
        autoSpeed  = State.AutoSpeed,
        autoReplay = State.AutoReplay,
        autoVote   = State.AutoVote,
        mapId      = State.Macro.mapId ~= "" and State.Macro.mapId or getMapId(),
        difficulty = State.Macro.difficulty,
        loopCount  = nextLoopCount or State.LoopCount,
        ts         = os.time(),
    }
    pcall(function() writefile(RESUME_FILE, HttpService:JSONEncode(payload)) end)
end

local function readAutoResume()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
    local okE, ex = pcall(isfile, RESUME_FILE)
    if not (okE and ex) then return nil end
    local okR, raw = pcall(readfile, RESUME_FILE)
    if not (okR and type(raw) == "string" and #raw > 0) then return nil end
    local okD, dec = pcall(function() return HttpService:JSONDecode(raw) end)
    return (okD and type(dec) == "table") and dec or nil
end

local function queueAutoAttachForTeleport()
    if State.TeleportQueued then return end
    local qot = queue_on_teleport or queueonteleport
    if type(qot) ~= "function" then return end
    State.TeleportQueued = true
    local loader = [[
        task.spawn(function()
            if not game:IsLoaded() then game.Loaded:Wait() end
            task.wait(1.5)
            if _G.__TTD_MACRO_RUNNING then return end
            if type(isfile) == "function" and type(readfile) == "function" and isfile("TTD_Macro.lua") then
                local fn = loadstring(readfile("TTD_Macro.lua"))
                if fn then fn() end
            end
        end)
    ]]
    pcall(qot, loader)
end

-- ====================================================================
-- NAGRYWANIE MAKRA (DOKŁADNA MILISEKUNDA + XYZ PODŁOGI + ROTACJA + DEDUP)
-- ====================================================================
local function clearRecConns()
    for _, c in ipairs(RecState.conns) do pcall(function() c:Disconnect() end) end
    table.clear(RecState.conns)
end

local function attachUnitRecorder(model, uid)
    if RecState.hookedModels[model] then return end
    RecState.hookedModels[model] = true

    local lvlVal = model:WaitForChild("TroopLevel", 5)
    if lvlVal and lvlVal:IsA("ValueBase") then
        local initLvl = tonumber(lvlVal.Value) or 1
        if not RecState.uidLastLevel[uid] or initLvl > RecState.uidLastLevel[uid] then
            RecState.uidLastLevel[uid] = initLvl
        end
        table.insert(RecState.conns, lvlVal.Changed:Connect(function(newLvl)
            if not (ScriptActive and State.Recording) then return end
            local lv = tonumber(newLvl) or 2
            if lv <= (RecState.uidLastLevel[uid] or 1) then return end
            RecState.uidLastLevel[uid] = lv
            local tMs = getMatchTimeMs()
            table.insert(State.Macro.steps, {
                type = "upgrade",
                timeMs = tMs,
                wave = getCurrentWave(),
                uid = uid,
                unit = model.Name,
                targetLevel = lv,
            })
            State.Status = string.format("🔴 [%s] Upgrade #%d %s -> Lv%d", formatTimeMs(tMs), uid, model.Name, lv)
        end))
    end

    local tgtVal = model:WaitForChild("TroopTarget", 5)
    if tgtVal and tgtVal:IsA("ValueBase") then
        if not RecState.uidLastTarget[uid] then
            RecState.uidLastTarget[uid] = tostring(tgtVal.Value)
        end
        table.insert(RecState.conns, tgtVal.Changed:Connect(function(newTgt)
            if not (ScriptActive and State.Recording) then return end
            local tgtStr = tostring(newTgt)
            if RecState.uidLastTarget[uid] == tgtStr then return end
            RecState.uidLastTarget[uid] = tgtStr
            local tMs = getMatchTimeMs()
            table.insert(State.Macro.steps, {
                type = "target",
                timeMs = tMs,
                wave = getCurrentWave(),
                uid = uid,
                unit = model.Name,
                target = tgtStr,
            })
            State.Status = string.format("🔴 [%s] Target #%d -> %s", formatTimeMs(tMs), uid, tgtStr)
        end))
    end
end

local function findRecentRecordedUnitAt(unitName, x, z)
    for _, s in ipairs(State.Macro.steps) do
        if s.type == "place" and s.unit == unitName then
            local d = math.sqrt((s.x - x)^2 + (s.z - z)^2)
            if d <= 0.8 then
                return s.uid
            end
        end
    end
    return nil
end

local function startRecording()
    if State.Playing then
        notify("TTD Macro", "Najpierw zatrzymaj odtwarzanie!", 3)
        return
    end
    clearRecConns()
    RecState.nextUid = 0
    table.clear(RecState.modelToUid)
    table.clear(RecState.troopIdToUid)
    table.clear(RecState.uidLastLevel)
    table.clear(RecState.uidLastTarget)
    table.clear(RecState.hookedModels)
    State.Macro = {
        mapId = getMapId(),
        difficulty = getDifficultyId(),
        steps = {},
    }
    State.Recording = true
    State.Status = "🔴 NAGRYWANIE! Stawiaj i ulepszaj jednostki..."

    local troopsFolder = workspace:WaitForChild("Troops", 15)
    if not troopsFolder then
        State.Recording = false
        State.Status = "❌ Brak Workspace.Troops (wejdź do meczu)"
        return
    end

    local md = ReplicatedStorage:FindFirstChild("MatchData")
    local diffVal = md and md:FindFirstChild("DifficultyId")
    if diffVal and diffVal:IsA("StringValue") then
        table.insert(RecState.conns, diffVal.Changed:Connect(function(v)
            if State.Recording and tostring(v) ~= "" then
                State.Macro.difficulty = tostring(v)
            end
        end))
    end

    table.insert(RecState.conns, troopsFolder.ChildAdded:Connect(function(child)
        if not (ScriptActive and State.Recording and child:IsA("Model")) then return end
        local tMs = getMatchTimeMs()
        task.spawn(function()
            local owner = child:WaitForChild("TroopOwner", 4)
            if not (owner and owner.Value == LP) then return end
            task.wait(0.05)
            if not (State.Recording and child.Parent) then return end

            local pos = Vector3.zero
            pcall(function() pos = child:GetPivot().Position end)
            local gPos = resolveGroundPos(pos)
            local gx = math.floor(gPos.X * 1000 + 0.5) / 1000
            local gy = math.floor(gPos.Y * 1000 + 0.5) / 1000
            local gz = math.floor(gPos.Z * 1000 + 0.5) / 1000

            -- Deduplikacja po TroopId ORAZ po pozycji (bossy zamrażają/respawnują unita na 3-20s!)
            local tid = child:GetAttribute("TroopId")
            local existingUid = (tid and RecState.troopIdToUid[tid]) or findRecentRecordedUnitAt(child.Name, gx, gz)
            if existingUid then
                RecState.modelToUid[child] = existingUid
                if tid then RecState.troopIdToUid[tid] = existingUid end
                attachUnitRecorder(child, existingUid)
                return
            end

            RecState.nextUid = RecState.nextUid + 1
            local uid = RecState.nextUid
            RecState.modelToUid[child] = uid
            if tid then RecState.troopIdToUid[tid] = uid end

            local yawDeg = getModelYawDeg(child)
            local slotInfo = findHotbarSlotForUnit(child.Name)

            table.insert(State.Macro.steps, {
                type = "place",
                timeMs = tMs,
                wave = getCurrentWave(),
                uid = uid,
                unit = child.Name,
                slot = slotInfo and slotInfo.slot or 1,
                x = gx,
                y = gy,
                z = gz,
                rot = yawDeg,
            })
            State.Status = string.format("🔴 [%s] Postaw #%d %s (rot %d°)", formatTimeMs(tMs), uid, child.Name, yawDeg)
            attachUnitRecorder(child, uid)
        end)
    end))

    table.insert(RecState.conns, troopsFolder.ChildRemoved:Connect(function(child)
        if not (ScriptActive and State.Recording) then return end
        local uid = RecState.modelToUid[child]
        if not uid then return end
        local moneyBefore = getMoney()
        local tid = child:GetAttribute("TroopId")
        local uName = child.Name
        local tMs = getMatchTimeMs()
        RecState.modelToUid[child] = nil
        RecState.hookedModels[child] = nil

        -- Prawdziwa sprzedaż podnosi Money natychmiast; zamrożenie bossa NIE daje pieniędzy!
        task.delay(0.35, function()
            if not (ScriptActive and State.Recording) or isMatchFinished() or getCurrentWave() <= 0 then return end
            if getMoney() <= moneyBefore then
                return -- Boss freeze / reparent, nie sprzedaż!
            end
            if tid then RecState.troopIdToUid[tid] = nil end
            table.insert(State.Macro.steps, {
                type = "sell",
                timeMs = tMs,
                wave = getCurrentWave(),
                uid = uid,
                unit = uName,
            })
            State.Status = string.format("🔴 [%s] Sprzedaj #%d %s", formatTimeMs(tMs), uid, uName)
        end)
    end))
end

local function stopRecording()
    if not State.Recording then return end
    State.Recording = false
    clearRecConns()
    if State.Macro.difficulty == "" then State.Macro.difficulty = getDifficultyId() end
    State.ActiveSlot = "Tymczasowe"
    saveMacroToSlot("Tymczasowe")
    notify("TTD Macro", string.format("Zapisano w [Tymczasowe] (%d kroków)!", #State.Macro.steps), 4)
end

-- ====================================================================
-- CZYSTE AKCJE REMOTE (ZERO MYSZKI, ZERO KAMERY, ZERO KLIKANIA!)
-- ====================================================================
local function buildPlacePayload(fmt, unitName, unitUuid, posVec, rotDeg)
    local idArg = (fmt == 3 or fmt == 4) and (unitUuid ~= "" and unitUuid or unitName) or unitName
    local posArg = (fmt == 1 or fmt == 3)
        and (CFrame.new(posVec.X, posVec.Y, posVec.Z) * CFrame.Angles(0, math.rad(tonumber(rotDeg) or 0), 0))
        or posVec
    return {
        troopId = idArg,
        pos     = posArg,
        time    = os.clock(),
    }
end

local function waitSpawnedUnit(unitName, beforeSet, timeoutSec)
    local wEnd = os.clock() + (timeoutSec or 0.45)
    while ScriptActive and State.Playing and os.clock() < wEnd do
        for _, m in ipairs(getMyTroops()) do
            if not beforeSet[m] and m.Name == unitName then
                return m
            end
        end
        task.wait(0.03)
    end
    return nil
end

local function executePlaceStep(step)
    local slotInfo = findHotbarSlotForUnit(step.unit)
    if not slotInfo then
        State.Status = "❌ Brak jednostki na pasku: " .. tostring(step.unit)
        task.wait(0.8)
        return false
    end

    -- Czekaj aż skończy się głosowanie i będzie wystarczająco kasy
    while ScriptActive and State.Playing and not isMatchFinished() do
        if getVotingSeconds() > 0 then
            State.Status = "🗳️ Czekam na koniec głosowania..."
            task.wait(0.2)
        else
            local curSlot = findHotbarSlotForUnit(step.unit)
            if curSlot then slotInfo = curSlot end
            local needPrice = slotInfo.price or 0
            if getMoney() >= needPrice then break end
            State.Status = string.format("💰 Czekam na $%d (mam $%d) | %s", needPrice, getMoney(), step.unit)
            task.wait(0.12)
        end
    end
    if not (ScriptActive and State.Playing) or isMatchFinished() then return false end

    local basePos = resolveGroundPos(Vector3.new(step.x, step.y, step.z))
    local offsets = {
        Vector3.new(0, 0, 0),
        Vector3.new(0.3, 0, 0),
        Vector3.new(-0.3, 0, 0),
        Vector3.new(0, 0, 0.3),
        Vector3.new(0, 0, -0.3),
    }

    local beforeSet = {}
    for _, m in ipairs(getMyTroops()) do beforeSet[m] = true end

    local placedModel = nil
    local formatsToTry = State.PlaceFormat and { State.PlaceFormat } or { 2, 1, 4, 3 }

    for oi = 1, #offsets do
        if not (ScriptActive and State.Playing) or isMatchFinished() then break end
        local tryPos = basePos + offsets[oi]
        for _, fmt in ipairs(formatsToTry) do
            if not (ScriptActive and State.Playing) or isMatchFinished() then break end
            local payload = buildPlacePayload(fmt, step.unit, slotInfo.uuid or "", tryPos, step.rot)
            sendRemote("TryPlaceTroop", payload)
            placedModel = waitSpawnedUnit(step.unit, beforeSet, 0.45)
            if placedModel then
                State.PlaceFormat = fmt
                break
            end
        end
        if placedModel then break end
        task.wait(0.08)
    end

    if placedModel then
        PlayState.uidToModel[step.uid] = placedModel
        PlayState.uidToPos[step.uid] = basePos
        PlayState.uidToName[step.uid] = step.unit
        local tid = placedModel:GetAttribute("TroopId")
        if tid then PlayState.uidToTroopId[step.uid] = tid end
        State.Status = string.format("✅ [%s] Postawiono #%d %s (remote)", formatTimeMs(getMatchTimeMs()), step.uid, step.unit)
        return true
    end

    State.Status = "⚠️ TryPlaceTroop nie postawił: " .. tostring(step.unit) .. " (ponawiam)"
    return false
end

local function findPlayModelOnce(uid, expectedUnit)
    local model = PlayState.uidToModel[uid]
    if model and model.Parent then return model end
    local tid = PlayState.uidToTroopId[uid]
    if tid then
        for _, m in ipairs(getMyTroops()) do
            if m:GetAttribute("TroopId") == tid then
                PlayState.uidToModel[uid] = m
                PlayState.uidToCard[uid] = nil
                return m
            end
        end
    end
    local refPos = PlayState.uidToPos[uid]
    local refName = expectedUnit or PlayState.uidToName[uid]
    if refPos and refName then
        local bestM, bestD = nil, 2.8
        for _, m in ipairs(getMyTroops()) do
            if m.Name == refName then
                local okP, mp = pcall(function() return m:GetPivot().Position end)
                if okP and mp then
                    local d = math.sqrt((mp.X - refPos.X)^2 + (mp.Z - refPos.Z)^2)
                    if d < bestD then bestD = d; bestM = m end
                end
            end
        end
        if bestM then
            PlayState.uidToModel[uid] = bestM
            PlayState.uidToCard[uid] = nil
            local newTid = bestM:GetAttribute("TroopId")
            if newTid then PlayState.uidToTroopId[uid] = newTid end
            return bestM
        end
    end
    return nil
end

local function resolvePlayModel(uid, expectedUnit)
    local m = findPlayModelOnce(uid, expectedUnit)
    if m then return m end
    local waitEnd = os.clock() + 14.0
    while ScriptActive and State.Playing and not isMatchFinished() and os.clock() < waitEnd do
        State.Status = string.format("❄️ Czekam na odmrożenie #%d %s...", tonumber(uid) or 0, tostring(expectedUnit or ""))
        task.wait(0.35)
        m = findPlayModelOnce(uid, expectedUnit)
        if m then return m end
    end
    return nil
end

local function executeUpgradeStep(step)
    local model = resolvePlayModel(step.uid, step.unit)
    if not model then
        State.Status = "⚠️ Pominięto upgrade (brak modelu #" .. tostring(step.uid) .. ")"
        return true
    end

    local targetLvl = tonumber(step.targetLevel) or 2
    while ScriptActive and State.Playing and not isMatchFinished() do
        if not model.Parent then
            model = resolvePlayModel(step.uid, step.unit)
            if not model then return true end
        end
        local lvlVal = model:FindFirstChild("TroopLevel")
        if lvlVal and lvlVal.Value >= targetLvl then
            State.Status = string.format("✅ [%s] Ulepszono #%d %s -> Lv%d", formatTimeMs(getMatchTimeMs()), step.uid, step.unit, lvlVal.Value)
            return true
        end

        local needPrice, isMax = getUnitManagerCardPrice(model, step.uid)
        if isMax then return true end

        local curMoney = getMoney()
        if curMoney >= needPrice then
            sendRemote("UpgradeTroop", model)
            local wEnd = os.clock() + 0.35
            while os.clock() < wEnd do
                if lvlVal and lvlVal.Value >= targetLvl then break end
                task.wait(0.03)
            end
        else
            State.Status = string.format("💰 Czekam na $%d (mam $%d) | Upg #%d %s -> Lv%d", needPrice, curMoney, step.uid, step.unit, targetLvl)
            task.wait(0.15)
        end
    end
    return false
end

local function executeTargetStep(step)
    local model = resolvePlayModel(step.uid, step.unit)
    if not model then return true end
    local tgtVal = model:FindFirstChild("TroopTarget")
    if tgtVal and tostring(tgtVal.Value) == tostring(step.target) then return true end

    for _ = 1, 8 do
        if not (ScriptActive and State.Playing and model.Parent) then break end
        if tgtVal and tostring(tgtVal.Value) == tostring(step.target) then break end
        sendRemote("ChangeTargetting", model)
        task.wait(0.15)
    end
    return true
end

local function executeSellStep(step)
    local model = resolvePlayModel(step.uid, step.unit)
    if not model then return true end
    sendRemote("SellTroop", model)
    task.wait(0.2)
    PlayState.uidToModel[step.uid] = nil
    PlayState.uidToCard[step.uid] = nil
    PlayState.uidToTroopId[step.uid] = nil
    State.Status = string.format("💸 Sprzedano #%d %s", step.uid, step.unit)
    return true
end

-- ====================================================================
-- AUTO-SKIP, AUTO-SPEED (2x/1.5x), AUTO-VOTE, AUTO-REPLAY (PURE REMOTE)
-- ====================================================================
local function tryAutoSkipWave()
    if not State.AutoSkip or isMatchFinished() or isLobby() then return end
    if canSkipWave() and not hasVotedSkip() then
        sendRemote("VoteSkipWave")
    end
end

local function tryAutoSpeed()
    local target = tonumber(State.AutoSpeed) or 0
    if target <= 0 or isMatchFinished() or isLobby() or getVotingSeconds() > 0 then return end
    local mode = workspace:GetAttribute("SpeedControlMode")
    if mode == "Normal" then
        if target ~= 1.5 and target ~= 2 then return end
    elseif mode == "Endless" then
        if target ~= 2 and target ~= 3 then return end
    else
        return
    end
    if math.abs(getCurrentMatchSpeed() - target) < 0.05 then return end
    if State.SpeedLocked then return end
    local mf = PG:FindFirstChild("MainFrames")
    local unlockF = mf and mf:FindFirstChild("SpeedUnlockFrame")
    if unlockF and unlockF.Visible then
        State.SpeedLocked = true
        return
    end
    local msc = ReplicatedStorage:FindFirstChild("MatchSpeedControl")
    if msc and msc:IsA("RemoteEvent") then
        pcall(function() msc:FireServer("SetSpeed", target) end)
    end
end

local function tryAutoVoteDifficulty()
    if not State.AutoVote or isMatchFinished() or isLobby() then return end
    local diff = State.Macro.difficulty
    if not diff or diff == "" then return end
    local vf = ReplicatedStorage:FindFirstChild("VotingFolder")
    if not vf then return end
    local plrs = vf:FindFirstChild("Players")
    if plrs and plrs:FindFirstChild("Player_" .. LP.UserId) then return end

    if sendRemote("VoteMap", diff) then
        State.Status = "🗳️ Zagłosowano na: " .. diff
        return
    end
    -- Fallback GUI jeśli opcode VoteMap nie jest w IdentifiersContainer
    pcall(function()
        local vui = PG:FindFirstChild("VotingUI")
        local vframe = vui and vui:FindFirstChild("VoteFrame")
        if not (vframe and vframe.Visible) then return end
        local mainF = vframe:FindFirstChild("VoteMainFrame") and vframe.VoteMainFrame:FindFirstChild("MainFrame")
        local card = mainF and mainF:FindFirstChild(diff)
        local inner = card and (card:FindFirstChild("Card") or card)
        local voteBtn = inner and inner:FindFirstChild("Vote") and inner.Vote:FindFirstChild("Vote")
        if voteBtn then clickGuiFallback(voteBtn) end
    end)
end

local function tryAutoReplay()
    if not (State.AutoReplay and isMatchFinished()) then return false end
    local f = PG:FindFirstChild("FinishUI")
    local btn = f and f:FindFirstChild("MatchFinish")
        and f.MatchFinish:FindFirstChild("MatchFinishFrame")
        and f.MatchFinish.MatchFinishFrame:FindFirstChild("EndOptions")
        and f.MatchFinish.MatchFinishFrame.EndOptions:FindFirstChild("PlayAgain")
        and f.MatchFinish.MatchFinishFrame.EndOptions.PlayAgain:FindFirstChild("ButtonFrame")
        and f.MatchFinish.MatchFinishFrame.EndOptions.PlayAgain.ButtonFrame:FindFirstChild("PlayAgainButton")
    if btn and btn.Text ~= "Play Again" then return true end -- już kliknięte!

    saveAutoResume(State.Playing, State.LoopCount + 1)
    queueAutoAttachForTeleport()

    if sendRemote("PlayMatchAgain") then
        return true
    end
    if btn then
        return clickGuiFallback(btn)
    end
    return false
end

-- ====================================================================
-- WĄTKI W TLE: AUTO-POMOCNIKI + ODTWARZANIE CO DO MILISEKUNDY
-- ====================================================================
task.spawn(function()
    local lastSkip, lastSpd, lastVote, lastRep = 0, 0, 0, 0
    while ScriptActive do
        local now = os.clock()
        if not isMatchFinished() then
            if State.AutoSkip and (now - lastSkip) >= 0.8 then lastSkip = now; tryAutoSkipWave() end
            if (tonumber(State.AutoSpeed) or 0) > 0 and (now - lastSpd) >= 1.2 then lastSpd = now; tryAutoSpeed() end
            if State.AutoVote and (now - lastVote) >= 1.0 then lastVote = now; tryAutoVoteDifficulty() end
        else
            State.SpeedLocked = false
            if State.AutoReplay and (now - lastRep) >= 1.8 then
                lastRep = now
                if tryAutoReplay() then
                    State.Status = "🔁 Play Again wysłany! Czekam na teleport..."
                end
            end
        end
        task.wait(0.2)
    end
end)

task.spawn(function()
    while ScriptActive do
        if not State.Playing then
            task.wait(0.2)
        elseif #State.Macro.steps == 0 then
            State.Status = "⚠️ Makro jest puste! Nagraj, wczytaj lub zaimportuj."
            State.Playing = false
            saveAutoResume(false, State.LoopCount)
        else
            table.clear(PlayState.uidToModel)
            table.clear(PlayState.uidToCard)
            table.clear(PlayState.uidToTroopId)
            table.clear(PlayState.uidToPos)
            table.clear(PlayState.uidToName)
            State.StepIndex = 0
            local steps = State.Macro.steps

            for i = 1, #steps do
                if not (ScriptActive and State.Playing) or isMatchFinished() then break end

                State.StepIndex = i
                local step = steps[i]
                local targetMs = tonumber(step.timeMs)

                if targetMs then
                    while ScriptActive and State.Playing and not isMatchFinished() do
                        local curMs = getMatchTimeMs()
                        local rem = targetMs - curMs
                        if rem <= 0 and (targetMs > 0 or getVotingSeconds() <= 0) then break end
                        State.Status = string.format(
                            "⏳ %d/%d [%s] -> %s (%s)",
                            i, #steps, formatTimeMs(targetMs), tostring(step.unit or step.type), formatTimeMs(curMs)
                        )
                        if rem > 250 or getVotingSeconds() > 0 then
                            task.wait(0.05)
                        else
                            RunService.Heartbeat:Wait()
                        end
                    end
                else
                    local needWave = tonumber(step.wave) or 1
                    while ScriptActive and State.Playing and not isMatchFinished() and getCurrentWave() < needWave do
                        State.Status = string.format("⏳ Krok %d/%d: Wave %d (teraz %d)", i, #steps, needWave, getCurrentWave())
                        task.wait(0.2)
                    end
                end
                if not (ScriptActive and State.Playing) or isMatchFinished() then break end

                local done = false
                local tries = 0
                while ScriptActive and State.Playing and not isMatchFinished() and not done and tries < 5 do
                    tries = tries + 1
                    if step.type == "place" then
                        done = executePlaceStep(step)
                    elseif step.type == "upgrade" then
                        done = executeUpgradeStep(step)
                    elseif step.type == "target" then
                        done = executeTargetStep(step)
                    elseif step.type == "sell" then
                        done = executeSellStep(step)
                    else
                        done = true
                    end
                    if not done then task.wait(0.25) end
                end
                RunService.Heartbeat:Wait()
            end

            if ScriptActive and State.Playing then
                State.Status = string.format("✅ Makro wykonane (%d/%d). Czekam na koniec meczu...", #steps, #steps)
                while ScriptActive and State.Playing and not isMatchFinished() do
                    task.wait(0.5)
                end

                if ScriptActive and State.Playing and isMatchFinished() then
                    if State.AutoReplay then
                        State.Status = "🔁 Koniec meczu! Play Again + Auto-Attach..."
                        saveAutoResume(true, State.LoopCount + 1)
                        queueAutoAttachForTeleport()
                        task.wait(1.2)
                        local waitEnd = os.clock() + 45.0
                        while ScriptActive and State.Playing and isMatchFinished() and os.clock() < waitEnd do
                            tryAutoReplay()
                            task.wait(1.5)
                        end
                        if ScriptActive and State.Playing and not isMatchFinished() then
                            State.LoopCount = State.LoopCount + 1
                            State.TeleportQueued = false
                            task.wait(1.0)
                        end
                    else
                        State.Status = "🏁 Mecz zakończony (Auto Replay WYŁ)."
                        State.Playing = false
                        saveAutoResume(false, State.LoopCount)
                    end
                end
            end
        end
    end
end)

-- ====================================================================
-- RESPONSYWNE GUI (PC + TELEFON: SKALOWANIE + MINIMALIZACJA + IMPORT)
-- ====================================================================
local guiParent = nil
pcall(function() if type(gethui) == "function" then guiParent = gethui() end end)
if not guiParent then
    local okC = pcall(function() local _ = CoreGui.Name end)
    guiParent = okC and CoreGui or PG
end
pcall(function()
    local old = guiParent:FindFirstChild("TTD_MacroGui")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "TTD_MacroGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = guiParent

-- Pływająca pigułka po zminimalizowaniu (idealna na telefon!)
local Pill = Instance.new("TextButton")
Pill.Size = UDim2.new(0, 88, 0, 32)
Pill.Position = UDim2.new(0, 12, 0, 68)
Pill.Text = "🚽 TTD v4"
Pill.TextColor3 = Color3.fromRGB(255, 220, 95)
Pill.TextSize = 12
Pill.Font = Enum.Font.GothamBold
Pill.BackgroundColor3 = Color3.fromRGB(20, 26, 40)
Pill.BorderSizePixel = 0
Pill.Active = true
Pill.Draggable = true
Pill.Visible = false
Pill.Parent = gui
Instance.new("UICorner", Pill).CornerRadius = UDim.new(0, 16)
local pillStroke = Instance.new("UIStroke", Pill)
pillStroke.Color = Color3.fromRGB(65, 130, 210)
pillStroke.Thickness = 1.5

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 376, 0, 476)
Main.Position = UDim2.new(0, 12, 0, 60)
Main.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 10)
local stroke = Instance.new("UIStroke", Main)
stroke.Color = Color3.fromRGB(55, 130, 200)
stroke.Thickness = 1.5

-- Auto-skalowanie pod ekrany telefonów (żeby okno nigdy nie wyszło poza ekran)
local MainScale = Instance.new("UIScale", Main)
local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vy = cam.ViewportSize.Y
    if vy > 0 and vy < 560 then
        MainScale.Scale = math.clamp(vy / 540, 0.58, 0.95)
    else
        MainScale.Scale = 1
    end
end
updateScale()

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 32)
TopBar.BackgroundColor3 = Color3.fromRGB(24, 32, 48)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -68, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.Text = "🚽 TTD MACRO v4 (PURE REMOTE)"
Title.TextColor3 = Color3.fromRGB(115, 255, 155)
Title.TextSize = 12
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.BackgroundTransparency = 1
Title.Parent = TopBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 22)
MinBtn.Position = UDim2.new(1, -58, 0, 5)
MinBtn.Text = "–"
MinBtn.TextColor3 = Color3.new(1, 1, 1)
MinBtn.TextSize = 14
MinBtn.Font = Enum.Font.GothamBold
MinBtn.BackgroundColor3 = Color3.fromRGB(55, 85, 135)
MinBtn.BorderSizePixel = 0
MinBtn.Parent = TopBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 5)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 24, 0, 22)
CloseBtn.Position = UDim2.new(1, -30, 0, 5)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.TextSize = 11
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 5)

local InfoLbl = Instance.new("TextLabel")
InfoLbl.Size = UDim2.new(1, -20, 0, 34)
InfoLbl.Position = UDim2.new(0, 10, 0, 36)
InfoLbl.Text = "Czas: 00:00.000 | W:0 | $0"
InfoLbl.TextColor3 = Color3.fromRGB(190, 210, 235)
InfoLbl.TextSize = 10
InfoLbl.Font = Enum.Font.GothamMedium
InfoLbl.TextXAlignment = Enum.TextXAlignment.Left
InfoLbl.TextYAlignment = Enum.TextYAlignment.Top
InfoLbl.BackgroundTransparency = 1
InfoLbl.Parent = Main

local StatusBox = Instance.new("TextLabel")
StatusBox.Size = UDim2.new(1, -20, 0, 34)
StatusBox.Position = UDim2.new(0, 10, 0, 72)
StatusBox.Text = State.Status
StatusBox.TextColor3 = Color3.fromRGB(255, 230, 130)
StatusBox.TextSize = 10
StatusBox.Font = Enum.Font.GothamBold
StatusBox.TextWrapped = true
StatusBox.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
StatusBox.BorderSizePixel = 0
StatusBox.Parent = Main
Instance.new("UICorner", StatusBox).CornerRadius = UDim.new(0, 6)

local function makeBtn(text, pos, size, color)
    local b = Instance.new("TextButton")
    b.Position = pos
    b.Size = size
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.BackgroundColor3 = color
    b.BorderSizePixel = 0
    b.Parent = Main
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end

local RecBtn    = makeBtn("🔴 NAGRYWAJ", UDim2.new(0, 10, 0, 112), UDim2.new(0.5, -14, 0, 34), Color3.fromRGB(165, 45, 55))
local PlayBtn   = makeBtn("▶️ START MAKRO", UDim2.new(0.5, 4, 0, 112), UDim2.new(0.5, -14, 0, 34), Color3.fromRGB(35, 135, 65))

local SkipBtn   = makeBtn("⏩ AUTO SKIP: ON", UDim2.new(0, 10, 0, 152), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(35, 115, 70))
local SpeedBtn  = makeBtn("⚡ AUTO 2x: ON", UDim2.new(0.5, 4, 0, 152), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(35, 130, 80))

local ReplayBtn = makeBtn("🔁 REPLAY: ON", UDim2.new(0, 10, 0, 184), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(35, 115, 70))
local VoteBtn   = makeBtn("🗳️ VOTE: ON", UDim2.new(0.5, 4, 0, 184), UDim2.new(0.5, -14, 0, 26), Color3.fromRGB(45, 100, 155))

local DiffLbl   = makeBtn("📁 PROFILE MAKR  •  Auto-Vote: brak", UDim2.new(0, 10, 0, 216), UDim2.new(1, -20, 0, 22), Color3.fromRGB(28, 36, 52))
DiffLbl.AutoButtonColor = false
DiffLbl.TextSize = 10
DiffLbl.TextColor3 = Color3.fromRGB(180, 205, 240)

local SlotRows = {}
for idx, slotName in ipairs(MACRO_SLOTS) do
    local yPos = 244 + (idx - 1) * 34
    local badge = makeBtn(slotName .. " (0)", UDim2.new(0, 10, 0, yPos), UDim2.new(0, 118, 0, 28), SLOT_COLORS[slotName])
    badge.TextSize = 10
    local badgeStroke = Instance.new("UIStroke", badge)
    badgeStroke.Color = Color3.fromRGB(255, 225, 95)
    badgeStroke.Thickness = 0

    local bSave  = makeBtn("Zapisz",  UDim2.new(0, 132, 0, yPos), UDim2.new(0, 54, 0, 28), Color3.fromRGB(45, 95, 165))
    local bLoad  = makeBtn("Wczytaj", UDim2.new(0, 190, 0, yPos), UDim2.new(0, 58, 0, 28), Color3.fromRGB(65, 95, 135))
    local bCopy  = makeBtn("Kopiuj",  UDim2.new(0, 252, 0, yPos), UDim2.new(0, 54, 0, 28), Color3.fromRGB(115, 85, 165))
    local bClear = makeBtn("Czyść",   UDim2.new(0, 310, 0, yPos), UDim2.new(0, 56, 0, 28), Color3.fromRGB(135, 50, 50))
    bSave.TextSize = 10
    bLoad.TextSize = 10
    bCopy.TextSize = 10
    bClear.TextSize = 10

    SlotRows[slotName] = { badge = badge, stroke = badgeStroke, save = bSave, load = bLoad, copy = bCopy, clear = bClear }
end

-- Pasek importu JSON (przenoszenie makra z PC na telefon 1 kliknięciem!)
local ImportBox = Instance.new("TextBox")
ImportBox.Size = UDim2.new(0, 258, 0, 26)
ImportBox.Position = UDim2.new(0, 10, 0, 418)
ImportBox.PlaceholderText = "Wklej JSON z PC (Kopiuj) -> kliknij IMPORT"
ImportBox.Text = ""
ImportBox.ClearTextOnFocus = false
ImportBox.TextColor3 = Color3.new(1, 1, 1)
ImportBox.PlaceholderColor3 = Color3.fromRGB(135, 150, 175)
ImportBox.TextSize = 10
ImportBox.Font = Enum.Font.Gotham
ImportBox.TextXAlignment = Enum.TextXAlignment.Left
ImportBox.ClipsDescendants = true
ImportBox.BackgroundColor3 = Color3.fromRGB(24, 30, 44)
ImportBox.BorderSizePixel = 0
ImportBox.Parent = Main
Instance.new("UICorner", ImportBox).CornerRadius = UDim.new(0, 6)

local ImportBtn = makeBtn("📥 IMPORT", UDim2.new(0, 272, 0, 418), UDim2.new(0, 94, 0, 26), Color3.fromRGB(45, 130, 145))
ImportBtn.TextSize = 10

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -20, 0, 18)
Footer.Position = UDim2.new(0, 10, 1, -22)
Footer.Text = "[–] Minimalizuj  •  [End] Kill  •  [Right Ctrl] Ukryj/Pokaż"
Footer.TextColor3 = Color3.fromRGB(120, 135, 160)
Footer.TextSize = 9
Footer.Font = Enum.Font.Gotham
Footer.BackgroundTransparency = 1
Footer.Parent = Main

local function refreshUI()
    local mapDisp = getMapId()
    if mapDisp == "" then mapDisp = "..." end
    InfoLbl.Text = string.format(
        "Czas: %s | W:%d | $%d | %s\nProfil: [%s] | Kroki: %d (%d) | Pętle: %d",
        formatTimeMs(getMatchTimeMs()), getCurrentWave(), getMoney(), mapDisp,
        tostring(State.ActiveSlot), #State.Macro.steps, State.StepIndex, State.LoopCount
    )
    StatusBox.Text = State.Status

    RecBtn.Text = State.Recording and "⏹️ STOP NAGRYW." or "🔴 NAGRYWAJ"
    RecBtn.BackgroundColor3 = State.Recording and Color3.fromRGB(210, 120, 25) or Color3.fromRGB(165, 45, 55)

    PlayBtn.Text = State.Playing and "⏸️ STOP MAKRO" or "▶️ START MAKRO"
    PlayBtn.BackgroundColor3 = State.Playing and Color3.fromRGB(185, 65, 45) or Color3.fromRGB(35, 135, 65)

    SkipBtn.Text = State.AutoSkip and "⏩ AUTO SKIP: ON" or "⏩ AUTO SKIP: OFF"
    SkipBtn.BackgroundColor3 = State.AutoSkip and Color3.fromRGB(35, 115, 70) or Color3.fromRGB(70, 75, 90)

    if State.AutoSpeed == 2 then
        SpeedBtn.Text = "⚡ AUTO 2x: ON"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(35, 130, 80)
    elseif State.AutoSpeed == 1.5 then
        SpeedBtn.Text = "⚡ AUTO 1.5x: ON"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(35, 115, 115)
    else
        SpeedBtn.Text = "⚡ AUTO SPEED: OFF"
        SpeedBtn.BackgroundColor3 = Color3.fromRGB(70, 75, 90)
    end

    ReplayBtn.Text = State.AutoReplay and "🔁 REPLAY: ON" or "🔁 REPLAY: OFF"
    ReplayBtn.BackgroundColor3 = State.AutoReplay and Color3.fromRGB(35, 115, 70) or Color3.fromRGB(70, 75, 90)

    local dName = (State.Macro.difficulty ~= "" and State.Macro.difficulty) or "brak"
    VoteBtn.Text = State.AutoVote and "🗳️ VOTE: ON" or "🗳️ VOTE: OFF"
    VoteBtn.BackgroundColor3 = State.AutoVote and Color3.fromRGB(45, 100, 155) or Color3.fromRGB(70, 75, 90)
    DiffLbl.Text = string.format("📁 PROFILE MAKR  •  Auto-Vote: %s", dName)

    for _, slotName in ipairs(MACRO_SLOTS) do
        local r = SlotRows[slotName]
        if r then
            local isAct = (State.ActiveSlot == slotName)
            local cnt = SlotCounts[slotName] or 0
            r.badge.Text = (isAct and "▶ " or "") .. string.format("%s (%d)", slotName, cnt)
            r.stroke.Thickness = isAct and 2 or 0
        end
    end
end

local function shutdownAll(keepResume)
    ScriptActive = false
    State.Recording = false
    State.Playing = false
    if not keepResume then saveAutoResume(false, State.LoopCount) end
    clearRecConns()
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if gui and gui.Parent then gui:Destroy() end
    _G.__TTD_MACRO_RUNNING = false
end
_G.__TTD_MACRO_SHUTDOWN = shutdownAll

MinBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
    Pill.Visible = true
end)
Pill.MouseButton1Click:Connect(function()
    Pill.Visible = false
    Main.Visible = true
end)
CloseBtn.MouseButton1Click:Connect(function() shutdownAll(false) end)

RecBtn.MouseButton1Click:Connect(function()
    if State.Recording then stopRecording() else startRecording() end
    refreshUI()
end)
PlayBtn.MouseButton1Click:Connect(function()
    if State.Recording then
        notify("TTD Macro", "Najpierw zatrzymaj nagrywanie!", 3)
        return
    end
    State.Playing = not State.Playing
    if not State.Playing then
        saveAutoResume(false, State.LoopCount)
        State.Status = "⏸️ Makro zatrzymane."
    else
        saveAutoResume(true, State.LoopCount)
        queueAutoAttachForTeleport()
        State.Status = "▶️ Uruchamiam makro (Pure Remote)..."
    end
    refreshUI()
end)
SkipBtn.MouseButton1Click:Connect(function() State.AutoSkip = not State.AutoSkip; refreshUI() end)
SpeedBtn.MouseButton1Click:Connect(function()
    if State.AutoSpeed == 2 then State.AutoSpeed = 1.5
    elseif State.AutoSpeed == 1.5 then State.AutoSpeed = 0
    else State.AutoSpeed = 2 end
    State.SpeedLocked = false
    refreshUI()
end)
ReplayBtn.MouseButton1Click:Connect(function() State.AutoReplay = not State.AutoReplay; refreshUI() end)
VoteBtn.MouseButton1Click:Connect(function() State.AutoVote = not State.AutoVote; refreshUI() end)

ImportBtn.MouseButton1Click:Connect(function()
    if State.Recording or State.Playing then
        notify("TTD Macro", "Najpierw zatrzymaj nagrywanie/odtwarzanie!", 3)
        return
    end
    if importMacroJson(ImportBox.Text) then
        ImportBox.Text = ""
    end
    refreshUI()
end)

for _, slotName in ipairs(MACRO_SLOTS) do
    local r = SlotRows[slotName]
    if r then
        r.badge.MouseButton1Click:Connect(function()
            if State.Recording or State.Playing then return end
            State.ActiveSlot = slotName
            if (SlotCounts[slotName] or 0) > 0 then
                loadMacroFromSlot(slotName)
            else
                State.Status = "Wybrano profil [" .. slotName .. "] (pusty)."
            end
            refreshUI()
        end)
        r.save.MouseButton1Click:Connect(function() saveMacroToSlot(slotName); refreshUI() end)
        r.load.MouseButton1Click:Connect(function()
            if State.Recording or State.Playing then
                notify("TTD Macro", "Najpierw zatrzymaj nagrywanie/odtwarzanie!", 3)
                return
            end
            loadMacroFromSlot(slotName)
            refreshUI()
        end)
        r.copy.MouseButton1Click:Connect(function() copyMacroFromSlot(slotName); refreshUI() end)
        r.clear.MouseButton1Click:Connect(function() clearMacroSlot(slotName); refreshUI() end)
    end
end

addConn(UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.End then
        shutdownAll(false)
    elseif inp.KeyCode == Enum.KeyCode.RightControl then
        if Main and Main.Parent then
            Main.Visible = not Main.Visible
            Pill.Visible = not Main.Visible
        end
    end
end))

addConn(LP.OnTeleport:Connect(function()
    if State.Playing then
        saveAutoResume(true, State.LoopCount + 1)
        queueAutoAttachForTeleport()
    end
end))

-- ====================================================================
-- STARTUP: AUTO-WCZYTANIE + AUTO-START PO TELEPORCIE
-- ====================================================================
task.spawn(function()
    local waitEnd = os.clock() + 20.0
    while ScriptActive and getMapId() == "" and not isLobby() and os.clock() < waitEnd do
        task.wait(0.2)
    end
    hookMatchTimer()
    PG:WaitForChild("MainFrames", 15)

    refreshSlotCounts()
    local resume = readAutoResume()
    if resume and resume.activeSlot and SLOT_COLORS[resume.activeSlot] then
        State.ActiveSlot = resume.activeSlot
    end

    if not loadMacroFromSlot(State.ActiveSlot) then
        for _, slotName in ipairs(MACRO_SLOTS) do
            if (SlotCounts[slotName] or 0) > 0 then
                loadMacroFromSlot(slotName)
                break
            end
        end
    end

    local age = resume and (os.time() - (tonumber(resume.ts) or 0)) or 999999
    if resume and resume.active == true and not isLobby() and age < 1800 then
        State.AutoSkip = resume.autoSkip ~= false
        State.AutoSpeed = (resume.autoSpeed ~= nil) and (tonumber(resume.autoSpeed) or 0) or 2
        State.AutoReplay = resume.autoReplay ~= false
        State.AutoVote = resume.autoVote ~= false
        State.LoopCount = tonumber(resume.loopCount) or 0
        if resume.activeSlot and SLOT_COLORS[resume.activeSlot] then
            loadMacroFromSlot(resume.activeSlot)
        end
        if State.Macro.difficulty == "" and resume.difficulty then
            State.Macro.difficulty = tostring(resume.difficulty)
        end
        if #State.Macro.steps > 0 then
            saveAutoResume(true, State.LoopCount)
            queueAutoAttachForTeleport()
            State.Playing = true
            State.Status = string.format("🔄 Auto-Start [%s] (Pętla #%d, %d kr.)!", State.ActiveSlot, State.LoopCount, #State.Macro.steps)
            notify("TTD MACRO v4", "Auto-Start Pure Remote! Profil [" .. State.ActiveSlot .. "] (Pętla #" .. State.LoopCount .. ").", 5)
        end
    end
    refreshUI()
end)

task.spawn(function()
    while ScriptActive do
        pcall(refreshUI)
        pcall(updateScale)
        task.wait(0.15)
    end
end)

notify("TTD MACRO v4 (PURE REMOTE)", "Gotowe! Zero myszki i kamery — działa na PC (Xeno) i telefonie (Alpha)!", 5)
