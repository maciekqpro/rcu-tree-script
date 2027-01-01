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
local PlanterCollectEv = Events and Events:FindFirstChild("PlanterModelCollect")
local PlayerActivesEv  = Events and Events:FindFirstChild("PlayerActivesCommand")

local Active = true
local Conns = {}
local function addConn(c)
    if c then table.insert(Conns, c) end
    return c
end

local Theme = {
    _ts = game:GetService("TweenService"),
    -- Palette (Dark Violet-Black Glassmorphism)
    BgStart        = Color3.fromRGB(11, 10, 16),    -- #0B0A10
    BgMid          = Color3.fromRGB(20, 15, 36),    -- #140F24
    BgEnd          = Color3.fromRGB(30, 20, 56),    -- #1E1438
    GlowViolet     = Color3.fromRGB(109, 74, 255),  -- #6D4AFF
    GlowMagenta    = Color3.fromRGB(91, 33, 94),    -- #5B215E
    GlassCard      = Color3.fromRGB(22, 19, 33),    -- #161321
    GlassTopBar    = Color3.fromRGB(18, 15, 30),    -- #120F1E
    GlassDrawer    = Color3.fromRGB(20, 17, 32),    -- #141120
    GlassStatus    = Color3.fromRGB(28, 24, 44),    -- #1C182C
    CardStroke     = Color3.fromRGB(167, 139, 250), -- #A78BFA
    BtnBase        = Color3.fromRGB(42, 35, 66),    -- #2A2342
    BtnHover       = Color3.fromRGB(58, 49, 90),    -- #3A315A
    AccentViolet   = Color3.fromRGB(139, 92, 246),  -- #8B5CF6
    AccentHover    = Color3.fromRGB(154, 112, 250), -- #9A70FA
    StatusMint     = Color3.fromRGB(52, 211, 153),  -- #34D399
    StatusMintDark = Color3.fromRGB(22, 54, 46),    -- #16362E
    StatusAmber    = Color3.fromRGB(251, 191, 36),  -- #FBBF24
    StatusDanger   = Color3.fromRGB(220, 58, 68),   -- #DC3A44
    StatusRose     = Color3.fromRGB(244, 114, 182), -- #F472B6
    TextPrimary    = Color3.fromRGB(255, 255, 255), -- #FFFFFF
    TextMuted      = Color3.fromRGB(180, 174, 201), -- #B4AEC9
    -- Transparencies
    WindowTrans    = 0.06,
    CardTrans      = 0.28,
    CardAltTrans   = 0.32,
    TopBarTrans    = 0.16,
    DrawerTrans    = 0.05,
    PillTrans      = 0.16,
    StrokeTrans    = 0.68,
    BtnStrokeTrans = 0.65,
    BtnTrans       = 0.10,
    -- Corners & Spacing
    RadiusWindow   = 16,
    RadiusCard     = 14,
    RadiusControl  = 9,
    RadiusPill     = 15,
    CardGap        = 12,
    CardPad        = 12,
    -- Tween Timings
    TweenFast      = 0.16,
    TweenMed       = 0.22,
    TweenStyle     = Enum.EasingStyle.Quad,
    TweenDir       = Enum.EasingDirection.Out,
}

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

local QUEST_BEARS = {
    { name = "Black Bear",   tag = "0🐝",  note = "75 + powtarz." },
    { name = "Brown Bear",   tag = "0🐝",  note = "powtarz. (4h)" },
    { name = "Mother Bear",  tag = "0🐝",  note = "14 questów"    },
    { name = "Panda Bear",   tag = "5🐝",  note = "28 questów"    },
    { name = "Science Bear", tag = "10🐝", note = "31 questów"    },
    { name = "Dapper Bear",  tag = "10🐝", note = "17 questów"    },
    { name = "Polar Bear",   tag = "15🐝", note = "20 losowych"   },
    { name = "Spirit Bear",  tag = "35🐝", note = "30 questów"    },
}

local State = {
    AutoFarm          = true,
    AutoConvert       = true,
    CollectTokens     = true,
    AllTokens         = false,
    AutoWealthClock   = true,
    AutoPlanters      = true,
    AutoSprout        = true,
    AutoSpecSprout    = true,
    AutoPuffshroom    = false,
    AutoMeteor        = false,
    AutoFireflies     = false,
    AutoVicious       = false,
    AutoWindy         = false,
    AutoRunes         = false,
    AutoBooster       = true,
    AutoMemoryMatch   = true,
    AutoBeesmas       = false,
    AutoSprinkler     = true,
    SelectedBooster   = "Wszystkie Boostery",
    BoosterDrawerOpen = false,
    BeesmasDrawerOpen = false,
    AutoBloom         = false,
    BloomsOnField     = false,
    SelectedBloomColor = "Any",
    BloomDrawerOpen   = false,
    AutoQuest         = false,
    SelectedQuestBear = "Black Bear",
    BearDrawerOpen    = false,
    AutoAttach        = true,
    AutoClaimHive     = true,
    SpeedHaste        = false,
    LowFpsOpt         = false,
    Minimized         = false,
    MainField         = "Pine Tree Forest",
    MainFieldDrawerOpen = false,
    SelectedField     = "Pine Tree Forest",
    SavedField        = "Pine Tree Forest",
    DrawerOpen        = false,
    ForceConvert      = false,
    Converting        = false,
    Status            = "Gotowy. Uruchamiam domyślne moduły...",
    QuestStatus       = "Questy: Wyłączone (wybierz misia z szuflady)",
    PlanterStatus     = "Plantery: Skanuję...",
    SproutStatus      = "Sprouty: Szukam...",
    SpecSproutStatus  = "Summon: Skanuję...",
    PuffStatus        = "Puffshroom: OFF",
    MeteorStatus      = "Meteor: OFF",
    FireflyStatus     = "Fireflies: OFF",
    ViciousStatus     = "Vicious: OFF",
    WindyStatus       = "Windy: OFF",
    RunesStatus       = "Runes: OFF",
    MemoryStatus      = "Memory: Skanuję...",
    BoosterStatus     = "Booster: Skanuję...",
    BeesmasStatus     = "Beesmas: OFF",
    BloomStatus       = "Bloom: OFF",
    BloomsOnFieldStatus = "Blooms Field: OFF",
    ConvertedRuns     = 0,
    QuestsDone        = 0,
    QuestsTaken       = 0,
}
local RecentlyTouchedTokens = setmetatable({}, { __mode = "k" }) -- [BasePart] = os.clock() (weak keys prevent 2h RAM leak)

State._bloomColors = {
    { name = "Any",        label = "Any (Wszystkie)", rgb = nil },
    { name = "White",      label = "White (Biały)",   rgb = Color3.fromRGB(245, 245, 245) },
    { name = "Red",        label = "Red (Czerwony)",  rgb = Color3.fromRGB(249, 34, 34) },
    { name = "Blue",       label = "Blue (Niebieski)",rgb = Color3.fromRGB(33, 66, 249) },
    { name = "Yellow",     label = "Yellow (Żółty)",  rgb = Color3.fromRGB(238, 204, 79) },
    { name = "Green",      label = "Green (Zielony)", rgb = Color3.fromRGB(35, 232, 5) },
    { name = "Pink",       label = "Pink (Różowy)",   rgb = Color3.fromRGB(255, 130, 205) },
    { name = "Cyan",       label = "Cyan (Błękitny)", rgb = Color3.fromRGB(55, 230, 245) },
    { name = "Violet",     label = "Violet (Fiolet)", rgb = Color3.fromRGB(165, 75, 245) },
    { name = "Marigold",   label = "Marigold (Złoty)",rgb = Color3.fromRGB(248, 155, 25) },
    { name = "Grey",       label = "Grey (Szary)",    rgb = Color3.fromRGB(140, 140, 145) },
    { name = "Periwinkle", label = "Periwinkle",      rgb = Color3.fromRGB(140, 155, 250) },
    { name = "Black",      label = "Black (Czarny)",  rgb = Color3.fromRGB(11, 11, 11) },
    { name = "Scarlet",    label = "Scarlet (Szkarł.)",rgb = Color3.fromRGB(175, 20, 40) },
}
State._bloom = { busy = false, mode = "global", model = nil, field = nil, pos = nil, sweepPos = nil, sweepUntil = 0 }
State._meteor = { busy = false, target = nil, targetPos = nil, field = nil, waitStart = 0, lootUntil = 0, lootPos = nil, hits = 0, ignored = setmetatable({}, { __mode = "k" }), summonBusy = false, summonUsed = 0, summonLastScanAt = 0, summonRetryAt = 0, summonToyName = nil }
State._firefly = { busy = false, field = nil, lootUntil = 0, touchedCount = 0, touched = setmetatable({}, { __mode = "k" }), lastTouchAt = 0 }
State._vicious = { busy = false, field = nil, targetPos = nil, isThorn = false, kills = 0, lastScanAt = 0, lootUntil = 0, wasFighting = false, model = nil }
State._windy = { busy = false, field = nil, targetPos = nil, prevPos = nil, isCloud = false, levels = 0, lastHp = nil, lastMaxHp = nil, lootUntil = 0, lootPos = nil, lootField = nil, wasFighting = false, model = nil }
State._runes = { busy = false, grabbingTop = false, completed = 0 }
State._booster = {
    busy = false,
    used = 0,
    lastScanAt = 0,
    retryAt = {},
    options = {
        { name = "Wszystkie Boostery", short = "Wszystkie", toy = nil },
        { name = "Field Booster",      short = "Field",     toy = "Field Booster" },
        { name = "Red Field Booster",  short = "Red HQ",    toy = "Red Field Booster" },
        { name = "Blue Field Booster", short = "Blue HQ",   toy = "Blue Field Booster" },
    },
}
State._specSprout = {
    busy = false,
    used = 0,
    lastScanAt = 0,
    retryAt = 0,
    toyName = nil,
}
State._sprinkler = {
    busy = false,
    placedOnce = false,
    lastField = nil,
    placedAt = 0,
    count = 0,
}
State._memory = {
    busy = false,
    played = 0,
    lastScanAt = 0,
    retryAt = {},
    targets = {
        { name = "Extreme Memory Match", short = "Extreme (25M)", cost = 25000000, minBees = 35, nightOnly = false },
        { name = "Night Memory Match",   short = "Night (5M)",    cost = 5000000,  minBees = 30, nightOnly = true },
    },
}
State._beesmas = {
    busy = false,
    used = 0,
    lastScanAt = 0,
    retryAt = {},
    items = {
        { name = "Stockings",         label = "Skarpety (Brown Bear)",       dropsTokens = true },
        { name = "Honey Wreath",      label = "Wieniec (Black / Honey Bee)", dropsTokens = true },
        { name = "Samovar",           label = "Samowar (Dapper Bear)",       dropsTokens = true },
        { name = "Honeyday Candles",  label = "Świece (Riley Bee)",          dropsTokens = true },
        { name = "Beesmas Feast",     label = "Uczta (Polar Bear)",          dropsTokens = true },
        { name = "Onett's Lid Art",   label = "Lid Art (Onett)",             dropsTokens = true },
        { name = "Robo Party",        label = "Robo Party (Robo Bear)",      dropsTokens = true },
        { name = "Gummy Beacon",      label = "Gummy Beacon (Gummy Bear)",   dropsTokens = true },
        { name = "Gingerbread House", label = "Piernikowy Dom (Mother Bear)",dropsTokens = false },
        { name = "Snow Machine",      label = "Maszyna Śnieżna (Bucko Bee)", dropsTokens = false },
        { name = "Nectar Condenser",  label = "Nectar Condenser",            dropsTokens = false },
    },
}
State.BeesmasSelected = {}
for _, bmItem in ipairs(State._beesmas.items) do
    State.BeesmasSelected[bmItem.name] = true
end
State._tokPrio = {
    ready = false,
    builtAt = 0,
    lastHasteAt = 0,
    hasteIds = {
        ["1629649299"] = true, -- Haste ability token
        ["65867881"]   = true, -- Haste classic icon
    },
    tokCache = setmetatable({}, { __mode = "k" }),
    fails = setmetatable({}, { __mode = "k" }),
    byId = {
        ["1472135114"] = 4, -- Honey Token (lowest priority)
        ["2028574353"] = 4, -- Treat (lowest priority, same as Honey Token)
        ["1674871631"] = 2, -- Ticket
        ["1629547638"] = 1, -- Token Link (Tier 1, same as Diamond Egg etc.)
        ["6087969886"] = 3, -- Snowflake (Tier 3, one tier above Honey/Treat)
    },
    tiers = {
        -- Tier 1: Critical / Rarest (always collected first)
        ["star egg"]            = 1,
        ["star treat"]          = 1,
        ["gifted diamond egg"]  = 1,
        ["gifted gold egg"]     = 1,
        ["gifted silver egg"]   = 1,
        ["gifted bronze egg"]   = 1,
        ["mythic egg"]          = 1,
        ["diamond egg"]         = 1,
        ["gold egg"]            = 1,
        ["silver egg"]          = 1,
        ["bronze egg"]          = 1,
        ["super smoothie"]      = 1,
        ["atomic treat"]        = 1,
        ["purple potion"]       = 1,
        ["caustic wax"]         = 1,
        ["swirled wax"]         = 1,
        ["hard wax"]            = 1,
        ["magic bean"]          = 1,
        ["stinger"]             = 1,
        ["cloud vial"]          = 1,
        ["night bell"]          = 1,
        -- Tier 2: High Priority
        ["star jelly"]          = 2,
        ["glitter"]             = 2,
        ["moon charm"]          = 2,
        ["neonberry"]           = 2,
        ["bitterberry"]         = 2,
        ["enzymes"]             = 2,
        ["oil"]                 = 2,
        ["glue"]                = 2,
        ["red extract"]         = 2,
        ["blue extract"]        = 2,
        ["royal jelly"]         = 2,
        ["ticket"]              = 2,
        -- Tier 3: Above Honey/Treat (explicitly mapped in case present in Eggs)
        ["snowflake"]           = 3,
        -- Tier 4: Lowest Priority (collected last, same as Honey Token)
        ["treat"]               = 4,
    },
}
State._tokPrio.extractId = function(tex)
    if not tex or tex == "" then return nil end
    return tostring(tex):match("(%d+)")
end
State._tokPrio.buildMap = function()
    local tp = State._tokPrio
    local now = os.clock()
    if tp.builtAt > 0 and (now - tp.builtAt) < (tp.ready and 120.0 or 15.0) then return end
    tp.builtAt = now
    local count = 0
    pcall(function()
        local sg = PG and PG:FindFirstChild("ScreenGui")
        local menus = sg and sg:FindFirstChild("Menus")
        local ch = menus and menus:FindFirstChild("Children")
        local eggs = ch and ch:FindFirstChild("Eggs")
        if not eggs then return end
        for _, row in ipairs(eggs:GetDescendants()) do
            if row.Name == "EggRow" then
                local tn = row:FindFirstChild("TypeName", true)
                if tn and tn:IsA("TextLabel") and #tn.Text > 0 then
                    local low = tn.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
                    local tier = tp.tiers[low]
                    if tier then
                        for _, img in ipairs(row:GetDescendants()) do
                            if img:IsA("ImageLabel") and img.Image ~= "" then
                                local id = tp.extractId(img.Image)
                                if id and not tp.byId[id] then
                                    tp.byId[id] = tier
                                    count = count + 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
    if count > 0 then
        tp.ready = true
        table.clear(tp.tokCache)
    end
end
State._tokPrio.getTier = function(tok)
    local tp = State._tokPrio
    local cached = tp.tokCache[tok]
    if cached ~= nil then
        return cached
    end
    if not tp.ready then tp.buildMap() end
    local tex = nil
    local fd = tok:FindFirstChild("FrontDecal") or tok:FindFirstChild("BackDecal") or tok:FindFirstChildWhichIsA("Decal")
    if fd and fd:IsA("Decal") then
        tex = fd.Texture
    end
    local id = tp.extractId(tex)
    local tier = (id and tp.byId[id]) or 3
    tp.tokCache[tok] = tier
    return tier
end
State._tokPrio.touchOnce = function(root, tok)
    if type(firetouchinterest) ~= "function" or not (root and tok and tok.Parent) then return end
    pcall(firetouchinterest, root, tok, 0)
    pcall(firetouchinterest, root, tok, 1)
    local ch = root.Parent
    local torso = ch and (ch:FindFirstChild("LowerTorso") or ch:FindFirstChild("Torso"))
    if torso and torso:IsA("BasePart") then
        pcall(firetouchinterest, torso, tok, 0)
        pcall(firetouchinterest, torso, tok, 1)
    end
end
-- Server-synced movement: NEVER inflate WalkSpeed beyond server-allowed speed (prevents server hitbox lag & missed tokens when without real Haste x10!)
State._tokPrio.stepMove = function(root, hum, nextPos, dest, speed)
    if not (root and root.Parent and dest) then return end
    local cur = root.Position
    local dy = math.abs(dest.Y - cur.Y)
    if hum and hum.Parent and dy <= 6.5 then
        if State.SpeedHaste and State._speed and State._speed.getTarget then
            local targetWS = State._speed.getTarget(hum)
            if hum.WalkSpeed < targetWS then
                if not State._tokPrio._savedWS then State._tokPrio._savedWS = hum.WalkSpeed end
                pcall(function() hum.WalkSpeed = targetWS end)
            end
        end
        pcall(function() hum:MoveTo(dest) end)
        State._setWalkAnim(hum, true, 1.5)
        return
    end
    local lookVec = Vector3.new(dest.X - cur.X, 0, dest.Z - cur.Z)
    if lookVec.Magnitude > 0.12 and nextPos then
        local lookAt = Vector3.new(nextPos.X + lookVec.X, nextPos.Y, nextPos.Z + lookVec.Z)
        root.CFrame = CFrame.lookAt(nextPos, lookAt)
        local dir = lookVec.Unit
        local spd = speed or 92
        pcall(function() root.AssemblyLinearVelocity = Vector3.new(dir.X * spd, 0, dir.Z * spd) end)
    elseif nextPos then
        root.CFrame = CFrame.new(nextPos)
    end
    if hum and hum.Parent then
        pcall(function() hum:MoveTo(dest) end)
        State._setWalkAnim(hum, true, 1.8)
    end
end
State._tokPrio.restoreWS = function(hum)
    local saved = State._tokPrio._savedWS
    State._tokPrio._savedWS = nil
    if saved and not State.SpeedHaste and hum and hum.Parent and hum.Health > 0 and hum.WalkSpeed > saved then
        pcall(function() hum.WalkSpeed = saved end)
    end
end
State._tokPrio.isHasteToken = function(tok)
    if not (tok and tok.Parent) then return false end
    local fd = tok:FindFirstChild("FrontDecal") or tok:FindFirstChild("BackDecal") or tok:FindFirstChildWhichIsA("Decal")
    if not (fd and fd:IsA("Decal")) then return false end
    local id = State._tokPrio.extractId(fd.Texture)
    return (id and State._tokPrio.hasteIds and State._tokPrio.hasteIds[id]) == true
end
State._tokPrio.getPenalty = function(tok, tier, now)
    if State._tokPrio.isHasteToken(tok) then
        local age = (now or os.clock()) - (State._tokPrio.lastHasteAt or 0)
        -- Haste refreshes to 20s: low priority right after grabbing, rises smoothly as timer runs out!
        if age >= 14.0 then return -12 end -- < 6s left: urgent, save x10 stack!
        if age >= 10.0 then return 2 end   -- 6-10s left: high priority
        if age >= 5.0  then return 14 end  -- 10-15s left: medium priority
        return 32                          -- 15-20s left: just refreshed, grab other tokens
    end
    return (tier == 1) and 0 or ((tier == 2) and 14 or 26)
end
-- Instant pass-through touch (no CFrame snap, no freeze — lets native server replication sweep cleanly)
State._tokPrio.collectTouch = function(root, hum, tok, dest, _maxDwell)
    if not (root and root.Parent and tok and tok.Parent) then return false end
    if State._tokPrio.isHasteToken(tok) then
        State._tokPrio.lastHasteAt = os.clock()
    end
    if hum and hum.Parent and dest then
        pcall(function() hum:MoveTo(dest) end)
    end
    State._tokPrio.touchOnce(root, tok)
    if not tok.Parent or tok.Transparency >= 0.88 then
        State._tokPrio.fails[tok] = nil
        RecentlyTouchedTokens[tok] = nil
        return true
    end
    local f = (State._tokPrio.fails[tok] or 0) + 1
    State._tokPrio.fails[tok] = f
    -- Short retry (0.55s -> 1.05s -> 2.9s) so lagging server tokens get re-swept without hovering
    RecentlyTouchedTokens[tok] = os.clock() + ((f >= 3) and 2.5 or ((f == 2) and 0.65 or 0.15))
    return false
end
State._bloomUI = {}
State._ui = { btnMeta = {}, tabs = {}, pages = {} }
State._planterCache = { owned = setmetatable({}, { __mode = "k" }), foreign = setmetatable({}, { __mode = "k" }) }
State._perf = {
    tab = "farm",
    ready = false,
    startedAt = os.clock(),
    prevHoney = nil,
    earnedHoney = 0,
    prevItems = {},
    gainedItems = {},
    lastStatsAt = 0,
    fetching = false,
    ui = {},
    rowMap = {},
}
State._watchdog = {
    armed = false,
    lastActAt = 0,
    anchorPos = nil,
    prevPol = nil,
    polGain = 0,
    prevKills = nil,
    lastStatsAt = 0,
    resets = 0,
}

local HttpService = game:GetService("HttpService")
local CONFIG_FILE = "BSS_AutoFarm_Config.json"

local function isValidFieldName(fname)
    for _, f in ipairs(FIELDS) do
        if f.name == fname then return true end
    end
    return false
end

local function isValidBearName(bname)
    for _, b in ipairs(QUEST_BEARS) do
        if b.name == bname then return true end
    end
    return false
end

local function saveConfig(activeFlag)
    if type(writefile) ~= "function" then return end
    pcall(function()
        local payload = {
            mainField         = State.MainField or "Pine Tree Forest",
            selectedField     = State.SavedField or State.SelectedField,
            autoFarm          = State.AutoFarm == true,
            autoConvert       = State.AutoConvert == true,
            collectTokens     = State.CollectTokens == true,
            allTokens         = State.AllTokens == true,
            autoWealthClock   = State.AutoWealthClock == true,
            autoPlanters      = State.AutoPlanters == true,
            autoSprout        = State.AutoSprout == true,
            autoSpecSprout    = State.AutoSpecSprout == true,
            autoPuffshroom    = State.AutoPuffshroom == true,
            autoMeteor        = State.AutoMeteor == true,
            autoFireflies     = State.AutoFireflies == true,
            autoVicious       = State.AutoVicious == true,
            autoWindy         = State.AutoWindy == true,
            autoRunes         = State.AutoRunes == true,
            autoBooster       = State.AutoBooster == true,
            autoMemoryMatch   = State.AutoMemoryMatch == true,
            autoBeesmas       = State.AutoBeesmas == true,
            beesmasSelected   = State.BeesmasSelected,
            autoSprinkler     = State.AutoSprinkler == true,
            selectedBooster   = State.SelectedBooster,
            autoBloom         = State.AutoBloom == true,
            bloomsOnField     = State.BloomsOnField == true,
            selectedBloomColor = State.SelectedBloomColor,
            autoQuest         = State.AutoQuest == true,
            selectedQuestBear = State.SelectedQuestBear,
            autoAttach        = State.AutoAttach == true,
            autoClaimHive     = State.AutoClaimHive == true,
            speedHaste        = State.SpeedHaste == true,
            lowFpsOpt         = State.LowFpsOpt == true,
            minimized         = State.Minimized == true,
            activeSession     = (activeFlag ~= false),
            ts                = os.time(),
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

    if type(dec.mainField) == "string" and isValidFieldName(dec.mainField) then
        State.MainField = dec.mainField
    end
    if type(dec.selectedField) == "string" and isValidFieldName(dec.selectedField) then
        State.SavedField = dec.selectedField
        State.SelectedField = dec.selectedField
    else
        State.SavedField = State.MainField or "Pine Tree Forest"
        State.SelectedField = State.SavedField
    end
    if type(dec.selectedQuestBear) == "string" and isValidBearName(dec.selectedQuestBear) then
        State.SelectedQuestBear = dec.selectedQuestBear
    end
    if type(dec.autoConvert) == "boolean" then State.AutoConvert = dec.autoConvert end
    if type(dec.collectTokens) == "boolean" then State.CollectTokens = dec.collectTokens end
    if type(dec.allTokens) == "boolean" then State.AllTokens = dec.allTokens end
    if type(dec.autoWealthClock) == "boolean" then State.AutoWealthClock = dec.autoWealthClock end
    if type(dec.autoPlanters) == "boolean" then State.AutoPlanters = dec.autoPlanters end
    if type(dec.autoSprout) == "boolean" then State.AutoSprout = dec.autoSprout end
    if type(dec.autoSpecSprout) == "boolean" then State.AutoSpecSprout = dec.autoSpecSprout end
    if type(dec.autoPuffshroom) == "boolean" then State.AutoPuffshroom = dec.autoPuffshroom end
    if type(dec.autoMeteor) == "boolean" then State.AutoMeteor = dec.autoMeteor end
    if type(dec.autoFireflies) == "boolean" then State.AutoFireflies = dec.autoFireflies end
    if type(dec.autoVicious) == "boolean" then State.AutoVicious = dec.autoVicious end
    if type(dec.autoWindy) == "boolean" then State.AutoWindy = dec.autoWindy end
    if type(dec.autoRunes) == "boolean" then State.AutoRunes = dec.autoRunes end
    if type(dec.autoBooster) == "boolean" then State.AutoBooster = dec.autoBooster end
    if type(dec.autoMemoryMatch) == "boolean" then State.AutoMemoryMatch = dec.autoMemoryMatch end
    if type(dec.autoBeesmas) == "boolean" then State.AutoBeesmas = dec.autoBeesmas end
    if type(dec.beesmasSelected) == "table" then
        for _, bmItem in ipairs(State._beesmas.items) do
            if type(dec.beesmasSelected[bmItem.name]) == "boolean" then
                State.BeesmasSelected[bmItem.name] = dec.beesmasSelected[bmItem.name]
            end
        end
    end
    if type(dec.autoSprinkler) == "boolean" then State.AutoSprinkler = dec.autoSprinkler end
    if type(dec.selectedBooster) == "string" then
        for _, opt in ipairs(State._booster.options) do
            if opt.name == dec.selectedBooster then
                State.SelectedBooster = dec.selectedBooster
                break
            end
        end
    end
    if type(dec.autoBloom) == "boolean" then State.AutoBloom = dec.autoBloom end
    if type(dec.bloomsOnField) == "boolean" then State.BloomsOnField = dec.bloomsOnField end
    if type(dec.selectedBloomColor) == "string" then
        for _, cInfo in ipairs(State._bloomColors) do
            if cInfo.name == dec.selectedBloomColor then
                State.SelectedBloomColor = dec.selectedBloomColor
                break
            end
        end
    end
    if type(dec.autoAttach) == "boolean" then State.AutoAttach = dec.autoAttach end
    if type(dec.autoClaimHive) == "boolean" then State.AutoClaimHive = dec.autoClaimHive end
    if type(dec.speedHaste) == "boolean" then State.SpeedHaste = dec.speedHaste end
    if type(dec.lowFpsOpt) == "boolean" then State.LowFpsOpt = dec.lowFpsOpt end
    if type(dec.minimized) == "boolean" then State.Minimized = dec.minimized end

    local fresh = (os.time() - (tonumber(dec.ts) or 0)) < 7200
    if dec.activeSession == true and fresh then
        if type(dec.autoFarm) == "boolean" then State.AutoFarm = dec.autoFarm end
        if type(dec.autoQuest) == "boolean" then State.AutoQuest = dec.autoQuest end
        if State.AutoFarm or State.AutoQuest then
            State.Status = "🔄 Auto-Attach: wznowiono (" .. State.SelectedField .. ")"
            if State.AutoQuest then
                State.QuestStatus = "📜 Wznowiono Auto Quest (" .. State.SelectedQuestBear .. ")..."
            end
        end
    end
end

loadConfig()
saveConfig(true)

local ClaimingHiveNow = false
local BusyWithQuestAction = false
local BusyWithPlanter = false
local BusyWithSprout = false
local SproutState = { model = nil, field = nil, lootUntil = 0 }
local PuffState = { busy = false, model = nil, field = nil, pos = nil, lootUntil = 0 }
local GuiBusy = false
local PlanterInterruptAt = 0
local setCollectorActive = function() end

local function isFarmingActive()
    return State.AutoFarm or State.AutoQuest or BusyWithSprout or PuffState.busy or State._meteor.busy or State._firefly.busy or State._vicious.busy or State._windy.busy or State._runes.busy or State._bloom.busy
end

local function isAnyLoopActive()
    return State.AutoFarm or State.ForceConvert or State.AutoQuest or State.AutoWealthClock or State.AutoPlanters or State.AutoSprout or State.AutoSpecSprout or State.AutoPuffshroom or State.AutoMeteor or State.AutoFireflies or State.AutoVicious or State.AutoWindy or State.AutoRunes or State.AutoBooster or State.AutoMemoryMatch or State.AutoBeesmas or State.AutoBloom or State.BloomsOnField or BusyWithPlanter or BusyWithSprout or PuffState.busy or State._meteor.busy or State._firefly.busy or State._vicious.busy or State._windy.busy or State._runes.busy or State._booster.busy or State._memory.busy or State._beesmas.busy or State._specSprout.busy or State._bloom.busy or ClaimingHiveNow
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
            elseif d.Name == "Torso" or d.Name == "UpperTorso" or d.Name == "LowerTorso" then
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

-- Visual client-side walking animation + anti-kick clamped CFrame step
State._walkTrack = nil
State._walkHum = nil
State._setWalkAnim = function(hum, moving, speedMult)
    if not moving or not hum or not hum.Parent or hum.Health <= 0 then
        if State._walkTrack then
            pcall(function() State._walkTrack:Stop(0.12) end)
        end
        if hum and hum.Parent then
            pcall(function() hum:Move(Vector3.zero, false) end)
        end
        return
    end

    if State._walkHum ~= hum or not State._walkTrack or not State._walkTrack.IsPlaying then
        if State._walkHum ~= hum and State._walkTrack then
            pcall(function() State._walkTrack:Stop(0) end)
            pcall(function() State._walkTrack:Destroy() end)
            State._walkTrack = nil
        end
        State._walkHum = hum
        if not State._walkTrack then
            local animObj = nil
            local char = hum.Parent
            local animate = char and char:FindFirstChild("Animate")
            local runFolder = animate and (animate:FindFirstChild("run") or animate:FindFirstChild("walk"))
            if runFolder then
                animObj = runFolder:FindFirstChildWhichIsA("Animation")
            end
            local fallbackAnim = nil
            if not animObj then
                fallbackAnim = Instance.new("Animation")
                fallbackAnim.AnimationId = (hum.RigType == Enum.HumanoidRigType.R6)
                    and "rbxassetid://180426354"
                    or "rbxassetid://913376220"
                animObj = fallbackAnim
            end
            local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
            local okLoad, tr = pcall(function() return animator:LoadAnimation(animObj) end)
            if fallbackAnim then fallbackAnim:Destroy() end
            if okLoad and tr then
                tr.Priority = Enum.AnimationPriority.Action
                tr.Looped = true
                State._walkTrack = tr
            end
        end
        if State._walkTrack and not State._walkTrack.IsPlaying then
            pcall(function() State._walkTrack:Play(0.1) end)
        end
    end
    if State._walkTrack then
        pcall(function() State._walkTrack:AdjustSpeed(speedMult or 1.35) end)
    end
end

State._setPlatformStand = function(hum, on)
    if hum and hum.Parent then
        pcall(function() hum.PlatformStand = on == true end)
    end
end

State._stepTo = function(root, hum, targetPos, lookPos, maxStepStuds)
    if not (root and root.Parent and targetPos) then return end
    if targetPos.X ~= targetPos.X or targetPos.Y ~= targetPos.Y or targetPos.Z ~= targetPos.Z then return end
    local cur = root.Position
    if cur.X ~= cur.X or cur.Y ~= cur.Y or cur.Z ~= cur.Z then return end
    local diff = targetPos - cur
    local capStep = maxStepStuds or 5.0
    local nextPos = (diff.Magnitude > capStep and diff.Magnitude > 0.001)
        and (cur + diff.Unit * capStep)
        or targetPos
    -- Hard anti-sky guard: never step far above the actual target height
    local maxSafeY = targetPos.Y + 35
    if nextPos.Y > maxSafeY then
        nextPos = Vector3.new(nextPos.X, targetPos.Y + 6, nextPos.Z)
    end

    local movedDist = (nextPos - cur).Magnitude
    local lookVec = Vector3.new((lookPos or nextPos).X - cur.X, 0, (lookPos or nextPos).Z - cur.Z)
    if lookVec.Magnitude > 0.15 then
        local lookAt = Vector3.new(nextPos.X + lookVec.X, nextPos.Y, nextPos.Z + lookVec.Z)
        root.CFrame = CFrame.lookAt(nextPos, lookAt)
    else
        root.CFrame = CFrame.new(nextPos)
    end
    zeroVel(root)
    if hum then
        State._setWalkAnim(hum, movedDist > 0.25, 1.4)
    end
end

-- Smooth anti-stuck glide between Hive and Field (strictly anti-sky on mobile & PC)
local function glideToPos(targetPos, speedStuds, stopIfFn)
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0 and targetPos) then return false end
    if targetPos.X ~= targetPos.X or targetPos.Y ~= targetPos.Y or targetPos.Z ~= targetPos.Z then return false end

    local dest = Vector3.new(targetPos.X, math.clamp(targetPos.Y + 3.2, -20, 420), targetPos.Z)
    local startPos = root.Position
    local totalDist = (dest - startPos).Magnitude
    if totalDist <= 5 then
        State._stepTo(root, hum, dest, dest, 5.5)
        State._setWalkAnim(hum, false)
        State._setPlatformStand(hum, false)
        return true
    end

    local spd = math.clamp(tonumber(speedStuds) or 140, 75, 145)
    local horizStart = Vector2.new(dest.X - startPos.X, dest.Z - startPos.Z).Magnitude
    local cruiseY = math.clamp(math.max(dest.Y + 14, math.min(startPos.Y, dest.Y + 32)), dest.Y + 8, 440)
    local prevT = os.clock()
    local maxEnd = prevT + math.clamp(totalDist / spd + 8.0, 4.0, 35.0)
    -- Direct glide when close (<= 85 studs) — never climb vertically into the sky
    local directMode = (horizStart <= 85)
    local arrived = false

    while Active and isAnyLoopActive() and os.clock() < maxEnd do
        if stopIfFn and stopIfFn() then break end
        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        setCharNoclip(true)
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now

        local cur = root.Position
        -- If character somehow got flung high up (mobile glitch / slope / mob knockback), snap Y back down
        if cur.Y > cruiseY + 25 or cur.Y > 460 then
            cur = Vector3.new(cur.X, cruiseY, cur.Z)
            root.CFrame = CFrame.new(cur)
            zeroVel(root)
        end

        local horiz = Vector2.new(dest.X - cur.X, dest.Z - cur.Z).Magnitude
        local nextTarget = (directMode or horiz <= 22)
            and dest
            or Vector3.new(dest.X, cruiseY, dest.Z)

        local diff = nextTarget - cur
        local step = math.min(spd * dt, 4.6)
        if (dest - cur).Magnitude <= 5.2 then
            root.CFrame = CFrame.new(dest)
            zeroVel(root)
            arrived = true
            break
        elseif diff.Magnitude <= step then
            State._stepTo(root, hum, nextTarget, nextTarget, 5.2)
            if nextTarget == dest then
                arrived = true
                break
            end
        else
            local nxt = cur + diff.Unit * step
            State._stepTo(root, hum, nxt, nextTarget, 5.2)
        end

        RunService.Heartbeat:Wait()
    end

    setCharNoclip(false)
    State._setPlatformStand(hum, false)
    State._setWalkAnim(hum, false)
    if root and root.Parent then zeroVel(root) end
    return arrived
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

local function isMonsterTargetOursOrShared(m)
    local hum = m:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health <= 0 then return false end
    local fin = m:FindFirstChild("Finished")
    if fin and fin:IsA("BoolValue") and fin.Value == true then return false end
    local hnt = m:FindFirstChild("Hunter")
    if hnt and tonumber(hnt.Value) == LP.UserId then return true end
    local tgt = m:FindFirstChild("Target")
    if tgt and tgt.Value ~= nil and tostring(tgt.Value) ~= "" then
        return tostring(tgt.Value) == LP.Name
    end
    return true
end

local function getActiveDangerZones(ignoreMobName)
    local zones = {}
    local monsters = workspace:FindFirstChild("Monsters")
    if not monsters then return zones end
    local lowIgnore = ignoreMobName and ignoreMobName:lower() or nil
    for _, m in ipairs(monsters:GetChildren()) do
        if m:IsA("Model") then
            local mt = m:FindFirstChild("MonsterType")
            local mType = mt and tostring(mt.Value) or m.Name
            local skip = lowIgnore and (mType:lower() == lowIgnore or m.Name:lower():find(lowIgnore, 1, true))
            if not skip and isMonsterTargetOursOrShared(m) then
                local addedPart = false
                for _, ch in ipairs(m:GetChildren()) do
                    if ch:IsA("BasePart") then
                        local r = math.max(ch.Size.X, ch.Size.Z) * 0.5 + 11.5
                        table.insert(zones, { pos = ch.Position, r = r })
                        addedPart = true
                    end
                end
                if not addedPart then
                    local okB, cf, sz = pcall(function() return m:GetBoundingBox() end)
                    if okB and cf then
                        table.insert(zones, { pos = cf.Position, r = math.max(sz.X, sz.Z) * 0.5 + 11.5 })
                    end
                end
            end
        end
    end
    return zones
end

local function isPosNearDanger(pos, dangerZones)
    if not dangerZones or #dangerZones == 0 then return false end
    for _, z in ipairs(dangerZones) do
        if math.abs(pos.Y - z.pos.Y) <= 30 then
            local dx = pos.X - z.pos.X
            local dz = pos.Z - z.pos.Z
            if (dx * dx + dz * dz) < (z.r * z.r) then
                return true
            end
        end
    end
    return false
end

local function pushPosSafeFromDanger(pos, fieldPos, fieldSize, dangerZones)
    if not dangerZones or #dangerZones == 0 then return pos end
    local px, py, pz = pos.X, pos.Y, pos.Z
    for _ = 1, 2 do
        for _, z in ipairs(dangerZones) do
            if math.abs(py - z.pos.Y) <= 30 then
                local dx = px - z.pos.X
                local dz = pz - z.pos.Z
                local d2 = dx * dx + dz * dz
                if d2 < (z.r * z.r) then
                    local d = math.sqrt(d2)
                    local nx, nz = 1, 0
                    if d > 0.1 then
                        nx, nz = dx / d, dz / d
                    elseif fieldPos then
                        local fx = fieldPos.X - z.pos.X
                        local fz = fieldPos.Z - z.pos.Z
                        local fd = math.sqrt(fx * fx + fz * fz)
                        if fd > 0.1 then nx, nz = fx / fd, fz / fd end
                    end
                    px = z.pos.X + nx * (z.r + 1.5)
                    pz = z.pos.Z + nz * (z.r + 1.5)
                end
            end
        end
    end
    if fieldPos and fieldSize then
        px = math.clamp(px, fieldPos.X - fieldSize.X * 0.46, fieldPos.X + fieldSize.X * 0.46)
        pz = math.clamp(pz, fieldPos.Z - fieldSize.Z * 0.46, fieldPos.Z + fieldSize.Z * 0.46)
    end
    return Vector3.new(px, py, pz)
end

State._tokPrio.getCollectiblesCached = function(now)
    local tp = State._tokPrio
    local list = tp._collCache
    if list and (now - (tp._collCacheAt or 0)) < 0.10 then
        return list
    end
    list = {}
    tp._collCache = list
    tp._collCacheAt = now
    local coll = workspace:FindFirstChild("Collectibles")
    if coll then
        local tokCache = tp.tokCache
        for _, tok in ipairs(coll:GetChildren()) do
            local ct = tokCache[tok]
            if ct ~= 4 and tok:IsA("BasePart") then
                list[#list + 1] = tok
            end
        end
    end
    return list
end

local function findNearestFieldToken(fieldPos, fieldSize, myPos, dangerZones)
    local now = os.clock()
    local tpObj = State._tokPrio
    if (now - (tpObj._rtCleanAt or 0)) >= 0.25 then
        tpObj._rtCleanAt = now
        for part, t in pairs(RecentlyTouchedTokens) do
            if (now - t) > 0.40 or not part.Parent then
                RecentlyTouchedTokens[part] = nil
            end
        end
    end

    local zones = dangerZones or getActiveDangerZones()
    local halfX = fieldSize.X * 0.49
    local halfZ = fieldSize.Z * 0.49
    local bestTok, bestPos, bestScore = nil, nil, 1e12

    local tokCache = tpObj.tokCache
    local cList = tpObj.getCollectiblesCached(now)
    for i = 1, #cList do
        local tok = cList[i]
        local cachedTier = tokCache[tok]
        if cachedTier ~= 4 and tok.Parent and not RecentlyTouchedTokens[tok] and tok.Transparency < 0.88 then
            local tp = tok.Position
            if math.abs(tp.X - fieldPos.X) <= halfX
                and math.abs(tp.Z - fieldPos.Z) <= halfZ
                and math.abs(tp.Y - fieldPos.Y) <= 18
                and not isPosNearDanger(tp, zones) then
                local tier = cachedTier or tpObj.getTier(tok)
                if tier < 4 then -- skip useless Honey Tokens & Treats completely
                    local dx = tp.X - myPos.X
                    local dz = tp.Z - myPos.Z
                    local dist = math.sqrt(dx * dx + dz * dz)
                    local pen = tpObj.getPenalty(tok, tier, now)
                    local score = dist + pen
                    if score < bestScore then
                        bestScore = score
                        bestTok = tok
                        bestPos = tp
                    end
                end
            end
        end
    end

    -- Also pop field Bubbles (workspace.Particles.Bubble) — cached 0.20s to avoid lag during Honeystorm!
    local bList = tpObj._bubbleCache
    if not bList or (now - (tpObj._bubbleCacheAt or 0)) >= 0.20 then
        bList = {}
        tpObj._bubbleCache = bList
        tpObj._bubbleCacheAt = now
        local parts = workspace:FindFirstChild("Particles")
        if parts then
            for _, obj in ipairs(parts:GetChildren()) do
                if obj.Name == "Bubble" and obj:IsA("BasePart") then
                    bList[#bList + 1] = obj
                end
            end
        end
    end
    for i = 1, #bList do
        local obj = bList[i]
        if obj.Parent and obj.Transparency < 0.95 and not RecentlyTouchedTokens[obj] then
            local bp = obj.Position
            if math.abs(bp.X - fieldPos.X) <= halfX
                and math.abs(bp.Z - fieldPos.Z) <= halfZ
                and math.abs(bp.Y - fieldPos.Y) <= 22
                and not isPosNearDanger(bp, zones) then
                local dx = bp.X - myPos.X
                local dz = bp.Z - myPos.Z
                local dist = math.sqrt(dx * dx + dz * dz)
                local score = dist + 20 -- pop nearby Bubbles alongside tokens (between Tier 2 +14 and Tier 3 +26)
                if score < bestScore then
                    bestScore = score
                    bestTok = obj
                    bestPos = bp
                end
            end
        end
    end
    return bestTok, bestPos
end

-- Fast anti-kick glide directly to a token inside the active field (avoiding mobs!)
local function dashToFieldToken(tok, fieldPos, fieldSize)
    if not (tok and tok.Parent) then return end
    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then return end

    local speed = 96
    local prevT = os.clock()
    local endT = prevT + 1.4
    local chainEnd = prevT + 2.4
    local chained = 0
    local zones = getActiveDangerZones()
    local lastZoneScan = prevT
    local touched = false

    while Active and (isFarmingActive() or BusyWithPlanter) and not State.ForceConvert and os.clock() < endT do
        local now = os.clock()
        if (now - lastZoneScan) >= 0.12 then
            lastZoneScan = now
            zones = getActiveDangerZones()
        end

        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        local pol, cap = getCoreStats()
        if not BusyWithPlanter and State.AutoConvert and cap > 0 and pol >= cap * 0.99 then break end

        local isBubble = tok and tok.Parent and (tok.Name == "Bubble" or tok.Name:lower():find("bubble", 1, true))
        local maxTr = isBubble and 0.95 or 0.88
        local tp = (tok and tok.Parent and tok.Transparency < maxTr) and tok.Position or nil
        if not tp or not isInsideField(tp, fieldPos, fieldSize, 0.50) or isPosNearDanger(tp, zones) then
            if tp and isPosNearDanger(tp, zones) then
                RecentlyTouchedTokens[tok] = now
            end
            if chained < 18 and now < chainEnd then
                local nextTok = select(1, findNearestFieldToken(fieldPos, fieldSize, root.Position, zones))
                if nextTok and nextTok ~= tok then
                    tok = nextTok
                    endT = now + 1.2
                    tp = tok.Position
                else
                    touched = true
                    break
                end
            else
                touched = true
                break
            end
        end

        local standY = getFieldStandY(fieldPos, fieldSize)
        local cur = root.Position
        local flatDist = math.sqrt((tp.X - cur.X)^2 + (tp.Z - cur.Z)^2)
        local tokY = (flatDist <= 4.5) and math.clamp(tp.Y + 0.5, standY - 1.0, standY + 3.0) or standY
        local dest = Vector3.new(tp.X, tokY, tp.Z)
        if flatDist <= (isBubble and 8.0 or 6.0) then
            State._tokPrio.touchOnce(root, tok)
        end
        if flatDist <= (isBubble and 3.8 or 2.2) then
            State._tokPrio.collectTouch(root, hum, tok, dest)
            chained = chained + 1
            local switched = false
            if chained < 18 and now < chainEnd then
                local nextTok = select(1, findNearestFieldToken(fieldPos, fieldSize, dest, zones))
                if nextTok and nextTok ~= tok then
                    tok = nextTok
                    endT = now + 1.4
                    prevT = now
                    switched = true
                    RunService.Heartbeat:Wait()
                end
            end
            if not switched then
                -- Keep circling immediately instead of stopping when no token is ready right now
                local ang = now * 2.8
                local rx = math.max(8, fieldSize.X * 0.34)
                local rz = math.max(8, fieldSize.Z * 0.34)
                local oPt = pushPosSafeFromDanger(Vector3.new(fieldPos.X + math.cos(ang) * rx, standY, fieldPos.Z + math.sin(ang) * rz), fieldPos, fieldSize, zones)
                State._tokPrio.stepMove(root, hum, oPt, oPt, 95)
                touched = true
                break
            end
        else
            local dt = math.min(now - prevT, 0.033)
            prevT = now

            local diff = dest - cur
            local step = math.min(speed * dt, 2.8)
            local nextPos = (diff.Magnitude <= step) and dest or (cur + diff.Unit * step)
            nextPos = Vector3.new(
                math.clamp(nextPos.X, fieldPos.X - fieldSize.X * 0.49, fieldPos.X + fieldSize.X * 0.49),
                tokY,
                math.clamp(nextPos.Z, fieldPos.Z - fieldSize.Z * 0.49, fieldPos.Z + fieldSize.Z * 0.49)
            )
            nextPos = pushPosSafeFromDanger(nextPos, fieldPos, fieldSize, zones)
            State._tokPrio.stepMove(root, hum, nextPos, dest, speed)
            RunService.Heartbeat:Wait()
        end
    end

    if not isFarmingActive() or State.ForceConvert or BusyWithQuestAction then
        State._tokPrio.restoreWS(hum)
        State._setWalkAnim(hum, false)
    end
    if not touched then
        RecentlyTouchedTokens[tok] = os.clock()
    end
end

-- Nearest token anywhere around the player (ignores field boundaries, avoids mobs)
local function findNearestAnyToken(myPos, maxDist, dangerZones)
    local now = os.clock()
    local tpObj = State._tokPrio
    if (now - (tpObj._rtCleanAt or 0)) >= 0.25 then
        tpObj._rtCleanAt = now
        for part, t in pairs(RecentlyTouchedTokens) do
            if (now - t) > 0.40 or not part.Parent then
                RecentlyTouchedTokens[part] = nil
            end
        end
    end

    local zones = dangerZones or getActiveDangerZones()
    local limit = maxDist or 150
    local limit2 = limit * limit
    local bestTok, bestPos, bestScore = nil, nil, 1e12

    local tokCache = tpObj.tokCache
    local cList = tpObj.getCollectiblesCached(now)
    for i = 1, #cList do
        local tok = cList[i]
        local cachedTier = tokCache[tok]
        if cachedTier ~= 4 and tok.Parent and not RecentlyTouchedTokens[tok] and tok.Transparency < 0.88 then
            local tp = tok.Position
            if math.abs(tp.Y - myPos.Y) <= 45 and not isPosNearDanger(tp, zones) then
                local dx = tp.X - myPos.X
                local dz = tp.Z - myPos.Z
                local d2 = dx * dx + dz * dz
                if d2 < limit2 then
                    local tier = cachedTier or tpObj.getTier(tok)
                    if tier < 4 then -- skip useless Honey Tokens & Treats completely
                        local dist = math.sqrt(d2)
                        local pen = tpObj.getPenalty(tok, tier, now)
                        local score = dist + pen
                        if score < bestScore then
                            bestScore = score
                            bestTok = tok
                            bestPos = tp
                        end
                    end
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

    local speed = 96
    local prevT = os.clock()
    local endT = prevT + 1.4
    local chainEnd = prevT + 2.4
    local chained = 0
    local zones = getActiveDangerZones()
    local lastZoneScan = prevT
    local touched = false

    while Active and (State.AllTokens or isFarmingActive()) and not State.ForceConvert and not BusyWithQuestAction and os.clock() < endT do
        local now = os.clock()
        if (now - lastZoneScan) >= 0.12 then
            lastZoneScan = now
            zones = getActiveDangerZones()
        end

        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        local pol, cap = getCoreStats()
        if isFarmingActive() and State.AutoConvert and cap > 0 and pol >= cap * 0.99 then break end

        local tp = (tok and tok.Parent and tok.Transparency < 0.88) and tok.Position or nil
        if not tp or isPosNearDanger(tp, zones) then
            if tp and isPosNearDanger(tp, zones) then
                RecentlyTouchedTokens[tok] = now
            end
            if chained < 15 and now < chainEnd then
                local nextTok = select(1, findNearestAnyToken(root.Position, 150, zones))
                if nextTok and nextTok ~= tok then
                    tok = nextTok
                    endT = now + 1.2
                    tp = tok.Position
                else
                    touched = true
                    break
                end
            else
                touched = true
                break
            end
        end

        local dest = Vector3.new(tp.X, tp.Y + 1.8, tp.Z)
        local cur = root.Position
        local flatDist = math.sqrt((dest.X - cur.X)^2 + (dest.Z - cur.Z)^2)
        if flatDist <= 6.0 then
            State._tokPrio.touchOnce(root, tok)
        end
        if flatDist <= 2.2 then
            State._tokPrio.collectTouch(root, hum, tok, dest)
            chained = chained + 1
            local switched = false
            if chained < 15 and now < chainEnd then
                local nextTok = select(1, findNearestAnyToken(dest, 150, zones))
                if nextTok and nextTok ~= tok then
                    tok = nextTok
                    endT = now + 1.4
                    prevT = now
                    switched = true
                    RunService.Heartbeat:Wait()
                end
            end
            if not switched then
                touched = true
                break
            end
        else
            local dt = math.min(now - prevT, 0.033)
            prevT = now

            local diff = dest - cur
            local step = math.min(speed * dt, 2.8)
            local nextPos = (diff.Magnitude <= step) and dest or (cur + diff.Unit * step)
            nextPos = pushPosSafeFromDanger(nextPos, nil, nil, zones)
            State._tokPrio.stepMove(root, hum, nextPos, dest, speed)
            RunService.Heartbeat:Wait()
        end
    end

    if not isFarmingActive() or State.ForceConvert or BusyWithQuestAction then
        State._tokPrio.restoreWS(hum)
        State._setWalkAnim(hum, false)
    end
    if not touched then
        RecentlyTouchedTokens[tok] = os.clock()
    end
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
    State._setWalkAnim(nil, false)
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
        if PlanterInterruptAt > 0 and os.clock() >= PlanterInterruptAt then
            break
        end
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
    State._sprinkler.lastField = nil
    return true
end

-- ============================================================================
-- BEAR QUEST ENGINE (7 BEARS, LIVE QUESTBOX, MOB COOLDOWNS & DIALOGUES)
-- ============================================================================
local QUEST_TO_BEAR = {
    -- Black Bear (1..75 + repeatable)
    ["sunflower start"] = "Black Bear", ["dandelion deed"] = "Black Bear", ["pollen fetcher"] = "Black Bear",
    ["red request"] = "Black Bear", ["into the blue"] = "Black Bear", ["variety fetcher"] = "Black Bear",
    ["bamboo boogie"] = "Black Bear", ["red request 2"] = "Black Bear", ["cobweb sweeper"] = "Black Bear",
    ["leisure loot"] = "Black Bear", ["white pollen wrangler"] = "Black Bear", ["pineapple picking"] = "Black Bear",
    ["pollen fetcher 2"] = "Black Bear", ["weed wacker"] = "Black Bear", ["red + blue = gold"] = "Black Bear",
    ["colorless collection"] = "Black Bear", ["spirit of springtime"] = "Black Bear", ["weed wacker 2"] = "Black Bear",
    ["pollen fetcher 3"] = "Black Bear", ["lucky landscaping"] = "Black Bear", ["azure adventure"] = "Black Bear",
    ["pink pineapples"] = "Black Bear", ["blue mushrooms"] = "Black Bear", ["cobweb sweeper 2"] = "Black Bear",
    ["rojo-a-go-go"] = "Black Bear", ["pumpkin plower"] = "Black Bear", ["pollen fetcher 4"] = "Black Bear",
    ["bouncing around biomes"] = "Black Bear", ["blue pineapples"] = "Black Bear", ["rose request"] = "Black Bear",
    ["search for the white clover"] = "Black Bear", ["stomping grounds"] = "Black Bear", ["collecting cliffside"] = "Black Bear",
    ["mountain meandering"] = "Black Bear", ["quest of legends"] = "Black Bear", ["high altitude"] = "Black Bear",
    ["blissfully blue"] = "Black Bear", ["rogue round-up"] = "Black Bear", ["rouge round-up"] = "Black Bear",
    ["white as snow"] = "Black Bear", ["solo on the stump"] = "Black Bear", ["colorful craving"] = "Black Bear",
    ["pumpkins, please!"] = "Black Bear", ["smorgasbord"] = "Black Bear", ["pollen fetcher 5"] = "Black Bear",
    ["white clover redux"] = "Black Bear", ["strawberry field forever"] = "Black Bear", ["tasting the sky"] = "Black Bear",
    ["whispy and crispy"] = "Black Bear", ["walk through the woods"] = "Black Bear", ["get red-y"] = "Black Bear",
    ["one stop on the tip top"] = "Black Bear", ["blue mushrooms 2"] = "Black Bear", ["pretty pumpkins"] = "Black Bear",
    ["black bear, why?"] = "Black Bear", ["bee a star"] = "Black Bear", ["bamboo boogie 2: bamboo boogaloo"] = "Black Bear",
    ["rocky red mountain"] = "Black Bear", ["can't without ants"] = "Black Bear", ["the 15 bee zone"] = "Black Bear",
    ["bubble trouble"] = "Black Bear", ["sweet and sour"] = "Black Bear", ["rare red clover"] = "Black Bear",
    ["low tier trek"] = "Black Bear", ["low tier treck"] = "Black Bear", ["okey-pokey"] = "Black Bear",
    ["pollen fetcher 6"] = "Black Bear", ["capsaicin collector"] = "Black Bear", ["mountain mix"] = "Black Bear",
    ["you blue it"] = "Black Bear", ["variety fetcher 2"] = "Black Bear", ["getting stumped"] = "Black Bear",
    ["weed wacker 3"] = "Black Bear", ["all-whitey then"] = "Black Bear", ["red delicacy"] = "Black Bear",
    ["boss battles"] = "Black Bear", ["myth in the making"] = "Black Bear",
    -- Mother Bear (1..14)
    ["treat tutorial"] = "Mother Bear", ["bonding with bees"] = "Mother Bear", ["search for a sunflower seed"] = "Mother Bear",
    ["the gist of jellies"] = "Mother Bear", ["search for strawberries"] = "Mother Bear", ["binging on blueberries"] = "Mother Bear",
    ["royal jelly jamboree"] = "Mother Bear", ["search for sunflower seeds"] = "Mother Bear", ["picking out pineapples"] = "Mother Bear",
    ["seven to seven"] = "Mother Bear", ["mother bear's midterm"] = "Mother Bear", ["eight to eight"] = "Mother Bear",
    ["sights on the stars"] = "Mother Bear", ["the family final"] = "Mother Bear",
    -- Panda Bear (1..28)
    ["lesson on ladybugs"] = "Panda Bear", ["rhino rumble"] = "Panda Bear", ["beetle battle"] = "Panda Bear",
    ["spider slayer"] = "Panda Bear", ["ladybug bonker"] = "Panda Bear", ["spider slayer 2"] = "Panda Bear",
    ["rhino wrecking"] = "Panda Bear", ["final showdown"] = "Panda Bear", ["werewolf hunter"] = "Panda Bear",
    ["skirmish with scorpions"] = "Panda Bear", ["mantis massacre"] = "Panda Bear", ["the real final showdown"] = "Panda Bear",
    ["ant arrival"] = "Panda Bear", ["winged wack attack"] = "Panda Bear", ["fire fighter"] = "Panda Bear",
    ["army ant assault"] = "Panda Bear", ["colossal combat"] = "Panda Bear", ["eager exterminator"] = "Panda Bear",
    ["leaper lickin'"] = "Panda Bear", ["colossal combat 2"] = "Panda Bear", ["outrageous onslaught"] = "Panda Bear",
    ["royal rumble"] = "Panda Bear", ["ultimate ant annihilation 1"] = "Panda Bear", ["ultimate ant annihilation 2"] = "Panda Bear",
    ["ultimate ant annihilation 3"] = "Panda Bear", ["ultimate ant annihilation 4"] = "Panda Bear",
    ["ultimate ant annihilation 5"] = "Panda Bear", ["ready for the red drive?"] = "Panda Bear",
    -- Science Bear (1..31)
    ["preliminary research"] = "Science Bear", ["biology study"] = "Science Bear", ["proving the hypothesis"] = "Science Bear",
    ["bear botany"] = "Science Bear", ["kingdom collection"] = "Science Bear", ["defensive adaptions"] = "Science Bear",
    ["defensive adaptations"] = "Science Bear", ["benefits of technology"] = "Science Bear", ["spider study"] = "Science Bear",
    ["roses and weeds"] = "Science Bear", ["blue review"] = "Science Bear", ["ongoing progress"] = "Science Bear",
    ["red / blue duality"] = "Science Bear", ["costs of computation"] = "Science Bear", ["pollination practice"] = "Science Bear",
    ["optimizing abilities"] = "Science Bear", ["ready for infrared"] = "Science Bear", ["breaking down badges"] = "Science Bear",
    ["subsidized agriculture"] = "Science Bear", ["meticulously crafted"] = "Science Bear", ["smart, not hard"] = "Science Bear",
    ["limits of language"] = "Science Bear", ["patterns and probability"] = "Science Bear", ["chemical analysis"] = "Science Bear",
    ["mark mechanics"] = "Science Bear", ["meditating on phenomenon"] = "Science Bear", ["beesperanto"] = "Science Bear",
    ["hive minded bias"] = "Science Bear", ["mushroom measurement monotony"] = "Science Bear",
    ["the power of information"] = "Science Bear", ["testing teamwork"] = "Science Bear", ["epistemological endeavor"] = "Science Bear",
    -- Dapper Bear (1..17)
    ["planter practice"] = "Dapper Bear", ["liquid motivation"] = "Dapper Bear", ["a good infection"] = "Dapper Bear",
    ["all about appearances"] = "Dapper Bear", ["means of mutation"] = "Dapper Bear", ["creative comforts"] = "Dapper Bear",
    ["keeping it chromatic"] = "Dapper Bear", ["wandering ambition"] = "Dapper Bear", ["unintended intimidation"] = "Dapper Bear",
    ["the long haul"] = "Dapper Bear", ["the trick to tickets"] = "Dapper Bear", ["invigorating view"] = "Dapper Bear",
    ["ongoing maintenance"] = "Dapper Bear", ["solitarily steadfast"] = "Dapper Bear", ["more than myth"] = "Dapper Bear",
    ["sticker style"] = "Dapper Bear", ["barter for the blue drive"] = "Dapper Bear",
    -- Polar Bear (1..20)
    ["spooky stew"] = "Polar Bear", ["scorpion salad"] = "Polar Bear", ["strawberry skewers"] = "Polar Bear",
    ["trail mix"] = "Polar Bear", ["pumpkin pie"] = "Polar Bear", ["beetle brew"] = "Polar Bear",
    ["aromatic pie"] = "Polar Bear", ["spiced kebab"] = "Polar Bear", ["candied beetles"] = "Polar Bear",
    ["mantis meatballs"] = "Polar Bear", ["spider pot-pie"] = "Polar Bear", ["exotic salad"] = "Polar Bear",
    ["high protein bug bar"] = "Polar Bear", ["teriyaki jerky"] = "Polar Bear", ["thick smoothie"] = "Polar Bear",
    ["ladybug poppers"] = "Polar Bear", ["extreme stir-fry"] = "Polar Bear", ["prickly pears"] = "Polar Bear",
    ["mashed blooms"] = "Polar Bear", ["petal tabbouleh"] = "Polar Bear",
    -- Spirit Bear (1..30)
    ["spirit's starter"] = "Spirit Bear", ["the first offering"] = "Spirit Bear", ["rules of the road"] = "Spirit Bear",
    ["qr quest"] = "Spirit Bear", ["pleasant pastimes"] = "Spirit Bear", ["nature's lessons"] = "Spirit Bear",
    ["the gifts of life"] = "Spirit Bear", ["out-questing questions"] = "Spirit Bear", ["forcefully friendly"] = "Spirit Bear",
    ["sway away"] = "Spirit Bear", ["memories of memories"] = "Spirit Bear", ["beans becoming"] = "Spirit Bear",
    ["do you bee-lieve in magic?"] = "Spirit Bear", ["the ways of the winds"] = "Spirit Bear",
    ["the wind and its ways"] = "Spirit Bear", ["beauty duty"] = "Spirit Bear", ["witness grandeur"] = "Spirit Bear",
    ["beeternity"] = "Spirit Bear", ["a breath of blue"] = "Spirit Bear", ["glory of goo"] = "Spirit Bear",
    ["tickle the wind"] = "Spirit Bear", ["rhubarb that could have been"] = "Spirit Bear",
    ["dreams of being a bee"] = "Spirit Bear", ["the sky over the stump"] = "Spirit Bear",
    ["space oblivion"] = "Spirit Bear", ["pollenpalooza"] = "Spirit Bear", ["dancing with stick bug"] = "Spirit Bear",
    ["bear without despair"] = "Spirit Bear", ["spirit spree"] = "Spirit Bear", ["echoing call"] = "Spirit Bear",
    ["spring out of the mountain"] = "Spirit Bear",
}

local MOB_INFO = {
    ["Ladybug"]      = { fields = { "Mushroom Field", "Clover Field", "Strawberry Field" }, cd = 300, radius = 26 },
    ["Rhino Beetle"] = { fields = { "Blue Flower Field", "Clover Field", "Bamboo Field", "Pineapple Patch" }, cd = 300, radius = 26 },
    ["Scorpion"]     = { fields = { "Rose Field" }, cd = 1200, radius = 28 },
    ["Mantis"]       = { fields = { "Pineapple Patch", "Pine Tree Forest" }, cd = 1200, radius = 28 },
    ["Spider"]       = { fields = { "Spider Field" }, cd = 1800, radius = 32 },
    ["Werewolf"]     = { fields = { "Pumpkin Patch", "Cactus Field", "Pine Tree Forest" }, cd = 3600, radius = 34 },
}

local BOSS_OR_SPECIAL_MOBS = {
    ["Coconut Crab"] = true, ["Stump Snail"] = true, ["Tunnel Bear"] = true,
    ["King Beetle"] = true, ["Commando Chick"] = true, ["Vicious Bee"] = true,
    ["Gifted Vicious Bee"] = true, ["Windy Bee"] = true, ["Wild Windy Bee"] = true,
    ["Mondo Chick"] = true, ["Giant Ant"] = true, ["Ant"] = true, ["Fire Ant"] = true,
    ["Army Ant"] = true, ["Flying Ant"] = true, ["Cave Monster"] = true, ["Stick Bug"] = true,
}

local SpawnerCooldowns = {} -- [Instance or key] = os.clock() readyAt (fixed small set of ~20 spawners)
local NpcWaitUntil = {}     -- [bearName] = os.clock() until next check
local GooStuckUntil = {}    -- [sig] = os.clock()
local ActiveSubTask = nil   -- { bear, questName, sig, task, cur, goal, remaining, pct, gooCheckAt, gooStartCur }
local MainGuiRef = nil

local CachedStats = nil
local LastStatsFetchAt = 0
local function fetchPlayerStatsSafe(force)
    local now = os.clock()
    if not (RetrieveStatsRF and RetrieveStatsRF:IsA("RemoteFunction")) then return CachedStats end
    if not force and CachedStats then
        if (now - LastStatsFetchAt) >= 5.0 and not State._perf.statsInFlight then
            State._perf.statsInFlight = true
            LastStatsFetchAt = now
            task.spawn(function()
                local ok, res = pcall(function() return RetrieveStatsRF:InvokeServer() end)
                if ok and type(res) == "table" then
                    CachedStats = res
                    LastStatsFetchAt = os.clock()
                end
                State._perf.statsInFlight = false
            end)
        end
        return CachedStats
    end
    -- Prevent overlapping/burst InvokeServer calls that can trigger server throttling or kicks
    if State._perf.statsInFlight or (CachedStats and (now - LastStatsFetchAt) < 1.2) then
        return CachedStats
    end
    State._perf.statsInFlight = true
    LastStatsFetchAt = now
    local ok, res = pcall(function() return RetrieveStatsRF:InvokeServer() end)
    State._perf.statsInFlight = false
    if ok and type(res) == "table" then
        CachedStats = res
        LastStatsFetchAt = os.clock()
        return res
    end
    return CachedStats
end

State._perf.fmtTime = function(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

State._perf.fmtRate = function(val)
    val = tonumber(val) or 0
    if val <= 0 then return "0" end
    if val >= 1000 then return formatNum(val) end
    if val >= 10 then return string.format("%.1f", val) end
    return string.format("%.2f", val)
end

State._perf.prettyItemName = function(raw)
    return tostring(raw):gsub("(%l)(%u)", "%1 %2")
end

State._perf.reset = function()
    local p = State._perf
    p.ready = false
    p.startedAt = os.clock()
    p.prevHoney = nil
    p.earnedHoney = 0
    p.prevItems = {}
    p.gainedItems = {}
    p.lastStatsAt = 0
    for _, row in pairs(p.rowMap) do
        if row and row.frame then row.frame:Destroy() end
    end
    table.clear(p.rowMap)
end

State._perf.tick = function(forceStats)
    local p = State._perf
    local cs = LP and LP:FindFirstChild("CoreStats")
    if not cs then return end
    local _, _, hon = getCoreStats()
    local now = os.clock()
    local interval = (p.tab == "perf") and 2.5 or 15.0
    local stats = CachedStats
    if (not p.ready or forceStats or (now - p.lastStatsAt) >= interval) and not p.fetching then
        p.lastStatsAt = now
        p.fetching = true
        task.spawn(function()
            pcall(fetchPlayerStatsSafe, forceStats == true)
            p.fetching = false
        end)
    end

    if not p.ready then
        if not stats or type(stats.Eggs) ~= "table" then return end
        local srvHoney = tonumber(stats.Honey) or 0
        if srvHoney > 0 and hon < srvHoney * 0.5 then return end
        p.ready = true
        p.startedAt = now
        p.prevHoney = hon
        p.earnedHoney = 0
        p.prevItems = {}
        p.gainedItems = {}
        for k, v in pairs(stats.Eggs) do
            if type(v) == "number" then
                p.prevItems[tostring(k)] = v
            end
        end
        return
    end

    if p.prevHoney ~= nil and hon > p.prevHoney then
        p.earnedHoney = p.earnedHoney + (hon - p.prevHoney)
    end
    p.prevHoney = hon

    if stats and type(stats.Eggs) == "table" then
        for k, v in pairs(stats.Eggs) do
            if type(v) == "number" then
                local key = tostring(k)
                local prev = p.prevItems[key]
                if prev == nil then
                    if v > 0 then
                        p.gainedItems[key] = (p.gainedItems[key] or 0) + v
                    end
                elseif v > prev then
                    p.gainedItems[key] = (p.gainedItems[key] or 0) + (v - prev)
                end
                p.prevItems[key] = v
            end
        end
    end
end

local function getUnlockedBeeCount(stats)
    if not stats then return 35 end
    local uc = tonumber(stats.UnlockedCells)
    if uc and uc > 0 then return uc end
    local hc = stats.Honeycomb
    if type(hc) == "table" then
        local cnt = 0
        for _, col in pairs(hc) do
            if type(col) == "table" then
                if col.Type then
                    cnt = cnt + 1
                else
                    for _, cell in pairs(col) do
                        if type(cell) == "table" and cell.Type then cnt = cnt + 1 end
                    end
                end
            end
        end
        if cnt > 0 then return cnt end
    end
    return 35
end

local function getFieldUnlockRequirement(zoneName)
    for _, f in ipairs(FIELDS) do
        if f.name == zoneName then
            return tonumber(f.tag:match("(%d+)")) or 0
        end
    end
    return 0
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
    -- Any pollen: user prefers Pepper Patch when 35 bees unlocked
    if cells >= 35 then return "Pepper Patch" end
    if cells >= 25 then return "Mountain Top Field" end
    if cells >= 15 then return "Pine Tree Forest" end
    if cells >= 10 then return "Pineapple Patch" end
    if cells >= 5 then return "Strawberry Field" end
    return "Clover Field"
end

local function getFieldForTokenTask(tokenName, unlockedCells)
    local low = tostring(tokenName or ""):lower()
    if low:find("strawberry") and unlockedCells >= 5 then return "Strawberry Field" end
    if low:find("sunflower") then return "Sunflower Field" end
    if low:find("pineapple") and unlockedCells >= 10 then return "Pineapple Patch" end
    if low:find("blueberry") then return getFieldForColor("Blue", unlockedCells) end
    if low:find("red") then return getFieldForColor("Red", unlockedCells) end
    if low:find("blue") then return getFieldForColor("Blue", unlockedCells) end
    return getFieldForColor(nil, unlockedCells)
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
    return tonumber((tostring(str):gsub(",", "")))
end

local function identifyQuestBear(title, talkNpcHint)
    local raw = tostring(title or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local low = raw:lower()

    -- 1. Prefix-based quests (e.g. "Black Bear: Blue Flower Bliss", "Polar Bear: Spooky Stew") are repeatable/side quests
    if low:find("^black bear:") or low:find("^blkb:") then return "Black Bear", false
    elseif low:find("^polar bear:") then return "Polar Bear", false
    elseif low:find("^mother bear:") then return "Mother Bear", false
    elseif low:find("^panda bear:") then return "Panda Bear", false
    elseif low:find("^science bear:") then return "Science Bear", false
    elseif low:find("^dapper bear:") then return "Dapper Bear", false
    elseif low:find("^spirit bear:") then return "Spirit Bear", false
    elseif low:find("^brown bear:") then return "Brown Bear", false
    end

    -- 2. Exact match in main questline table
    local matched = QUEST_TO_BEAR[low]
    if matched then
        return matched, (matched ~= "Polar Bear")
    end

    local stripped = low:gsub("^[^:]+:%s*", "")
    if QUEST_TO_BEAR[stripped] then
        local m2 = QUEST_TO_BEAR[stripped]
        return m2, (m2 ~= "Polar Bear")
    end

    -- 3. Fallback via "Talk to <Bear>" description
    if talkNpcHint then
        for _, b in ipairs(QUEST_BEARS) do
            if talkNpcHint:lower():find(b.name:lower(), 1, true) then
                return b.name, false
            end
        end
    end
    return nil, false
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

local function getGuiClickCenter(btn, useInset)
    local inset = Vector2.zero
    if useInset ~= false then
        local sgParent = btn and btn:FindFirstAncestorOfClass("ScreenGui")
        if sgParent and not sgParent.IgnoreGuiInset then
            local okG, gs = pcall(function() return game:GetService("GuiService") end)
            if okG and gs then inset = gs:GetGuiInset() end
        end
    end
    local pos = btn.AbsolutePosition + btn.AbsoluteSize * 0.5 + inset
    return math.floor(pos.X), math.floor(pos.Y)
end

local function clickButtonVim(btn, useInset)
    if not (btn and VirtualInputMgr) then return false end
    local cx, cy = getGuiClickCenter(btn, useInset)
    if cx <= 0 or cy <= 0 then return false end
    local ok = pcall(function()
        pcall(function() VirtualInputMgr:SendMouseMoveEvent(cx, cy, game) end)
        task.wait(0.03)
        VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
        task.wait(0.05)
        VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
    end)
    return ok
end

local function clickButtonSafe(btn)
    if not btn then return false end
    if type(firesignal) == "function" then
        pcall(firesignal, btn.MouseButton1Down)
        pcall(firesignal, btn.MouseButton1Click)
        pcall(firesignal, btn.MouseButton1Up)
        pcall(firesignal, btn.Activated)
    end
    return clickButtonVim(btn, true)
end

local function isQuestsUiActuallyOpen(qMenu, menus)
    if not (qMenu and menus and qMenu.Visible and menus.Visible) then return false end
    local cam = workspace.CurrentCamera
    local vpX = (cam and cam.ViewportSize.X > 0) and cam.ViewportSize.X or 1920
    local ax, aw = qMenu.AbsolutePosition.X, qMenu.AbsoluteSize.X
    return aw > 20 and ax >= -15 and ax < vpX
end

local function findQuestsTabButton(menus)
    local tabs = menus and menus:FindFirstChild("ChildTabs")
    if tabs then
        local qt = tabs:FindFirstChild("Quests Tab")
        if qt then
            if qt:IsA("GuiButton") then return qt end
            local inner = qt:FindFirstChildWhichIsA("GuiButton", true)
            if inner then return inner end
        end
        for _, ch in ipairs(tabs:GetDescendants()) do
            if ch:IsA("GuiButton") and ch.Name:lower():find("quest") then
                return ch
            end
        end
    end
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local qMenu = select(1, getQuestsMenuFrame())
    if sg then
        for _, d in ipairs(sg:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible and d.AbsoluteSize.X > 6 and (not qMenu or not d:IsDescendantOf(qMenu)) then
                local n = d.Name:lower()
                local pn = d.Parent and d.Parent.Name:lower() or ""
                if n:find("quest") or pn:find("quests tab") then
                    return d
                end
            end
        end
    end
    return nil
end

local function openQuestsTabForRead(forceOpen)
    if GuiBusy or BusyWithPlanter then return false, nil, nil end
    local qMenu, menus = getQuestsMenuFrame()
    if not (qMenu and menus) then return false, nil, nil end

    local boxCount = countQuestBoxes(qMenu)
    local reallyOpen = isQuestsUiActuallyOpen(qMenu, menus)
    if not forceOpen and boxCount > 0 then
        return false, nil, nil
    end
    if reallyOpen and boxCount > 0 and not forceOpen then
        return false, nil, nil
    end

    local qBtn = findQuestsTabButton(menus)
    if not qBtn then return false, nil, nil end

    local methodUsed = nil
    if type(firesignal) == "function" then
        pcall(firesignal, qBtn.MouseButton1Down)
        pcall(firesignal, qBtn.MouseButton1Click)
        pcall(firesignal, qBtn.MouseButton1Up)
        pcall(firesignal, qBtn.Activated)
        local tEnd = os.clock() + 0.35
        while os.clock() < tEnd do
            if countQuestBoxes(qMenu) > 0 or isQuestsUiActuallyOpen(qMenu, menus) then
                methodUsed = "firesignal"
                break
            end
            task.wait(0.05)
        end
    end

    if not methodUsed or countQuestBoxes(qMenu) == 0 then
        local prevEnabled = MainGuiRef and MainGuiRef.Enabled
        if MainGuiRef then MainGuiRef.Enabled = false end
        task.wait(0.04)
        for _, useInset in ipairs({ true, false }) do
            clickButtonVim(qBtn, useInset)
            local tEnd = os.clock() + 0.45
            while os.clock() < tEnd do
                if countQuestBoxes(qMenu) > 0 or isQuestsUiActuallyOpen(qMenu, menus) then
                    methodUsed = useInset and "vim_inset" or "vim_raw"
                    break
                end
                task.wait(0.05)
            end
            if countQuestBoxes(qMenu) > 0 or methodUsed then break end
        end
        if MainGuiRef and prevEnabled ~= nil then
            MainGuiRef.Enabled = prevEnabled
        end
    end

    if methodUsed or countQuestBoxes(qMenu) > 0 then
        local popEnd = os.clock() + 0.45
        while countQuestBoxes(qMenu) == 0 and os.clock() < popEnd do
            task.wait(0.05)
        end
        return (not reallyOpen), qBtn, methodUsed
    end
    return false, nil, nil
end

local function closeQuestsTabAfterRead(qMenu, qBtn, methodUsed)
    local _, menus = getQuestsMenuFrame()
    if not (qMenu and qBtn and isQuestsUiActuallyOpen(qMenu, menus)) then return end
    if methodUsed == "firesignal" and type(firesignal) == "function" then
        pcall(firesignal, qBtn.MouseButton1Click)
        pcall(firesignal, qBtn.Activated)
        task.wait(0.14)
    end
    if isQuestsUiActuallyOpen(qMenu, menus) then
        local prevEnabled = MainGuiRef and MainGuiRef.Enabled
        if MainGuiRef then MainGuiRef.Enabled = false end
        task.wait(0.03)
        clickButtonVim(qBtn, methodUsed ~= "vim_raw")
        task.wait(0.14)
        if MainGuiRef and prevEnabled ~= nil then
            MainGuiRef.Enabled = prevEnabled
        end
    end
end

local function parseTaskTextToObj(descText)
    local txt = tostring(descText or ""):gsub("\n", " ")
    local low = txt:lower()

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

    local zone = nil
    for _, f in ipairs(FIELDS) do
        if low:find(f.name:lower(), 1, true) then
            zone = f.name
            break
        end
    end
    if not zone and low:find("pineapple field", 1, true) then
        zone = "Pineapple Patch"
    end

    local color = nil
    if low:find("white pollen") or low:find("white flowers") then color = "White"
    elseif low:find("red pollen") or low:find("red flowers") then color = "Red"
    elseif low:find("blue pollen") or low:find("blue flowers") then color = "Blue" end

    local taskObj = { Type = "Manual", Zone = zone, Color = color, Raw = txt }

    local isBloomTask = (low:find("bloom petal", 1, true) ~= nil or low:find("blooms", 1, true) ~= nil or low:find("petals", 1, true) ~= nil)
        and not low:find("planter", 1, true)
        and not low:find("wind shrine", 1, true)
        and not low:find("donate", 1, true)
        and not low:find("sticker", 1, true)
        and not low:find("blender", 1, true)

    -- Check un-automatable / special tasks FIRST so keywords like "sunflower seed" don't misclassify
    if isBloomTask then
        taskObj.Type = "Collect Bloom Petals"
        local bCol = "Any"
        for _, cInfo in ipairs(State._bloomColors) do
            if cInfo.name ~= "Any" and low:find(cInfo.name:lower(), 1, true) then
                bCol = cInfo.name
                break
            end
        end
        if bCol == "Any" and low:find("gray", 1, true) then
            bCol = "Grey"
        end
        taskObj.BloomColor = bCol
    elseif low:find("ant field") or low:find("hub field") or low:find("nectar") or low:find("planter")
        or low:find("puffshroom") or low:find("wind shrine") or low:find("donate ") or low:find("blender")
        or low:find("craft ") or low:find("feed ") or low:find("raise ") or low:find("discover ")
        or low:find("use ") or low:find("purchase ") or low:find("equip ") or low:find("earn ")
        or low:find("match ") or low:find("memory match") or low:find("share ") or low:find("catch ")
        or low:find("sticker") or low:find("mutation") or low:find("robo bear") or low:find("cogs")
        or low:find("ant challenge") or low:find("get a score") or low:find("obtain ") or low:find("reach ")
        or low:find("from sparkles") or low:find("sparkles") or low:find("from sprouts") or low:find("sprout tokens")
        or low:find("festive gift") or low:find("stick bug") or low:find("stick nymph")
        or low:find("mondo chick") or low:find("wild windy") or low:find("windy bee")
        or low:find("beequip") or low:find("polar bear quest") or low:find("blown away")
        or low:find("conversion links") or low:find("meteors") or low:find("fireflies") then
        taskObj.Type = "Manual"
    elseif low:find("defeat") then
        local mobPart = txt:match("[Dd]efeat%s+[%d,]+%s+([^%.|]+)")
        local mob = singularizeMob(mobPart or "")
        if BOSS_OR_SPECIAL_MOBS[mob] or not MOB_INFO[mob] then
            taskObj.Type = "ManualBoss"
            taskObj.MonsterType = mob
        else
            taskObj.Type = "Defeat Monsters"
            taskObj.MonsterType = mob
        end
    elseif low:find("pop ") and low:find("bubble") then
        taskObj.Type = "Pop Bubbles"
    elseif low:find("spawn ") and low:find("flame") then
        taskObj.Type = "Spawn Flames"
    elseif low:find("goo") then
        taskObj.Type = "Collect Goo"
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

local function makeSubTaskSig(tObj)
    return string.format("%s|%s|%s|%s",
        tostring(tObj.Type or ""),
        tostring(tObj.Zone or ""),
        tostring(tObj.BloomColor or tObj.Color or ""),
        tostring(tObj.MonsterType or tObj.Token or ""))
end

local function readBearQuest(bearName, forceRefresh)
    local qMenu = select(1, getQuestsMenuFrame())
    if not qMenu then return nil end

    local unlockedBees = getUnlockedBeeCount(fetchPlayerStatsSafe())
    local openedByUs, qBtn, methodUsed = openQuestsTabForRead(forceRefresh)
    local matches = {}

    for _, d in ipairs(qMenu:GetDescendants()) do
        if d.Name == "QuestBox" then
            local tbBG = d:FindFirstChild("TitleBarBG")
            local tb = (tbBG and tbBG:FindFirstChild("TitleBar")) or d:FindFirstChild("TitleBar", true)
            local title = tb and tostring(tb.Text or "") or ""
            if title ~= "" then
                local tasks = {}
                local talkNpc = nil

                for _, ch in ipairs(d:GetDescendants()) do
                    if ch:IsA("TextLabel") and ch.Name == "Description" then
                        local taskHolder = ch.Parent
                        local fill = taskHolder and taskHolder:FindFirstChild("FillBar")
                        local fillScale = fill and fill.Size.X.Scale or 0
                        local descTxt = tostring(ch.Text or "")
                        local tObj, cur, goal, isDone, tNpc = parseTaskTextToObj(descTxt)
                        if tNpc then talkNpc = tNpc end
                        if fillScale >= 0.999 then isDone = true end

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
                            sig = makeSubTaskSig(tObj),
                            cur = cur or (isDone and 1 or 0),
                            goal = goal or 1,
                            remaining = rem,
                            pct = isDone and 1 or ((goal and goal > 0) and math.clamp((cur or 0) / goal, 0, 1) or fillScale),
                            isDone = isDone,
                        })
                    end
                end

                local questBear, isMain = identifyQuestBear(title, talkNpc)
                if questBear == bearName then
                    local allDone = (#tasks > 0)
                    local hasManual = false
                    local hasAuto = false
                    for _, ti in ipairs(tasks) do
                        if not ti.isDone then
                            allDone = false
                            local tt = ti.task.Type
                            local locked = ti.task.Zone and getFieldUnlockRequirement(ti.task.Zone) > unlockedBees
                            if tt == "Manual" or tt == "ManualBoss" or locked then
                                hasManual = true
                            else
                                hasAuto = true
                            end
                        end
                    end
                    local stuckKey = tostring(bearName) .. "::" .. tostring(title)
                    local stuckExp = State._stuckQuests and State._stuckQuests[stuckKey]
                    local isStuckDone = allDone and stuckExp and os.clock() < stuckExp
                    local tier = isStuckDone and 99 or (allDone and 1 or ((not hasManual) and 2 or (hasAuto and 3 or 4)))
                    local guiY = 0
                    pcall(function() guiY = d.AbsolutePosition.Y end)
                    table.insert(matches, {
                        name = title,
                        bear = questBear,
                        isMain = isMain == true,
                        tier = tier,
                        isStuckDone = isStuckDone == true,
                        guiY = guiY,
                        layoutOrder = d.LayoutOrder or 0,
                        idx = #matches + 1,
                        tasks = tasks,
                        allDone = allDone,
                    })
                end
            end
        end
    end

    if openedByUs then
        closeQuestsTabAfterRead(qMenu, qBtn, methodUsed)
    end

    if #matches == 0 then return nil end
    table.sort(matches, function(a, b)
        if a.tier ~= b.tier then
            return a.tier < b.tier
        end
        if a.isMain ~= b.isMain then
            return a.isMain
        end
        if math.abs(a.guiY - b.guiY) > 2 then
            return a.guiY < b.guiY
        end
        if a.layoutOrder ~= b.layoutOrder then
            return a.layoutOrder < b.layoutOrder
        end
        return a.idx < b.idx
    end)
    return matches[1]
end

-- ============================================================================
-- MONSTER SPAWNERS, COOLDOWNS & ATTACK-DODGING COMBAT
-- ============================================================================
local function parseTimerSeconds(txt)
    local clean = tostring(txt or ""):gsub("%s+", "")
    local h, m, s = clean:match("(%d+):(%d+):(%d+)")
    if h then return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(s) end
    local m2, s2 = clean:match("(%d+):(%d+)")
    if m2 then return tonumber(m2) * 60 + tonumber(s2) end
    local secOnly = clean:match(":(%d+)s") or clean:match("^(%d+)s$")
    if secOnly then return tonumber(secOnly) or 0 end
    return 0
end

local function readSpawnerTimerSec(sp)
    if not (sp and typeof(sp) == "Instance") then return 0 end
    for _, d in ipairs(sp:GetDescendants()) do
        if d:IsA("TextLabel") and d.Visible and #d.Text > 0 then
            local guiObj = d:FindFirstAncestorWhichIsA("BillboardGui") or d:FindFirstAncestorWhichIsA("SurfaceGui")
            if not guiObj or guiObj.Enabled ~= false then
                local sec = parseTimerSeconds(d.Text)
                if sec > 0 then
                    SpawnerCooldowns[sp] = os.clock() + sec
                    return sec
                end
            end
        end
    end
    return 0
end

local function getSpawnerRemainingCd(sp, mobName, stats)
    local liveSec = readSpawnerTimerSec(sp)
    if liveSec > 0 then return liveSec end

    local cachedRem = (SpawnerCooldowns[sp] and (SpawnerCooldowns[sp] - os.clock())) or 0
    if cachedRem > 0 then return cachedRem end

    if typeof(sp) == "Instance" and stats and stats.MonsterTimes then
        local lastKill = tonumber(stats.MonsterTimes[sp.Name])
        local baseCd = (MOB_INFO[mobName] and MOB_INFO[mobName].cd) or 300
        if lastKill and lastKill > 0 then
            local elapsed = workspace:GetServerTimeNow() - lastKill
            if elapsed >= 0 and elapsed < (baseCd * 0.72) then
                return math.max(1, math.floor(baseCd * 0.85 - elapsed))
            end
        end
    end
    return 0
end

local function getSpawnerFieldAndPos(sp)
    local pos = sp:IsA("BasePart") and sp.Position or nil
    if not pos then
        local ok, p = pcall(function() return sp:GetPivot().Position end)
        pos = ok and p or nil
    end
    local terr = sp:FindFirstChild("Territory")
    local tVal = terr and terr.Value
    local terrPart = (tVal and tVal:IsA("BasePart")) and tVal or nil
    local fieldName = nil
    if tVal then
        if getFieldBounds(tVal.Name) then
            fieldName = tVal.Name
        elseif tVal.Name == "MushroomZone" then
            fieldName = "Mushroom Field"
        elseif terrPart then
            fieldName = getClosestFieldToPos(terrPart.Position)
        end
    end
    if not fieldName and pos then
        fieldName = getClosestFieldToPos(pos)
    end
    local triggerPos = nil
    if terrPart then
        triggerPos = Vector3.new(terrPart.Position.X, terrPart.Position.Y + terrPart.Size.Y * 0.5 + 2.8, terrPart.Position.Z)
    elseif fieldName then
        local fPos, fSize = getFieldBounds(fieldName)
        if fPos then
            triggerPos = Vector3.new(fPos.X, getFieldStandY(fPos, fSize), fPos.Z)
        end
    end
    return fieldName, pos, triggerPos
end

local function getMobSpawnersFor(mobName, unlockedBees, stats)
    local out = {}
    local ms = workspace:FindFirstChild("MonsterSpawners")
    if ms then
        for _, sp in ipairs(ms:GetChildren()) do
            local mt = sp:FindFirstChild("MonsterType")
            local spType = mt and tostring(mt.Value) or sp.Name
            if spType == mobName or sp.Name:lower():find(mobName:lower(), 1, true) then
                local fName, pos, trigPos = getSpawnerFieldAndPos(sp)
                if fName and pos and getFieldUnlockRequirement(fName) <= unlockedBees then
                    table.insert(out, {
                        spawner = sp,
                        fieldName = fName,
                        pos = pos,
                        triggerPos = trigPos or pos,
                        cdSec = getSpawnerRemainingCd(sp, mobName, stats),
                    })
                end
            end
        end
    end
    if #out == 0 and MOB_INFO[mobName] then
        for _, fName in ipairs(MOB_INFO[mobName].fields) do
            if getFieldUnlockRequirement(fName) <= unlockedBees then
                local fPos, fSize = getFieldBounds(fName)
                if fPos then
                    local key = mobName .. "|" .. fName
                    local trigPos = Vector3.new(fPos.X, getFieldStandY(fPos, fSize), fPos.Z)
                    local rem = (SpawnerCooldowns[key] and math.max(0, SpawnerCooldowns[key] - os.clock())) or 0
                    table.insert(out, { spawner = key, fieldName = fName, pos = fPos, triggerPos = trigPos, cdSec = rem })
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.cdSec < b.cdSec end)
    return out
end

local function getMobBestReadyAndMinCd(mobName, unlockedBees, stats)
    local list = getMobSpawnersFor(mobName, unlockedBees, stats)
    if #list == 0 then return nil, 99999 end
    for _, entry in ipairs(list) do
        if entry.cdSec <= 0 then
            return entry, 0
        end
    end
    return list[1], list[1].cdSec
end

local function findAliveMobs(mobName, fieldPos)
    local monsters = workspace:FindFirstChild("Monsters")
    if not monsters or not fieldPos then return {} end
    local lowMob = mobName:lower()
    local list = {}
    for _, m in ipairs(monsters:GetChildren()) do
        if m:IsA("Model") then
            local mt = m:FindFirstChild("MonsterType")
            local mType = mt and tostring(mt.Value) or ""
            local nameMatch = (mType == mobName) or (m.Name:lower():find(lowMob, 1, true) ~= nil)
            if nameMatch and isMonsterTargetOursOrShared(m) then
                local mRoot = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
                if mRoot then
                    local hnt = m:FindFirstChild("Hunter")
                    local tgt = m:FindFirstChild("Target")
                    local explicitlyMine = (hnt and tonumber(hnt.Value) == LP.UserId) or (tgt and tostring(tgt.Value) == LP.Name)
                    local d = (Vector2.new(mRoot.Position.X - fieldPos.X, mRoot.Position.Z - fieldPos.Z)).Magnitude
                    if explicitlyMine or d < 170 then
                        table.insert(list, { model = m, root = mRoot, dist = d })
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    return list
end

local function collectMobDropTokens(fieldName, fieldPos, fieldSize, durationSec)
    local endT = os.clock() + (durationSec or 5.0)
    setCollectorActive(false)
    while Active and State.AutoQuest and not State.ForceConvert and not BusyWithQuestAction and os.clock() < endT do
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        local zones = getActiveDangerZones()
        local tok = select(1, findNearestFieldToken(fieldPos, fieldSize, root.Position, zones))
        if tok then
            State.Status = string.format("🎁 Zbieram dropy z moba (%ds)...", math.max(1, math.ceil(endT - os.clock())))
            dashToFieldToken(tok, fieldPos, fieldSize)
        else
            local standY = getFieldStandY(fieldPos, fieldSize)
            local ang = os.clock() * 3.0
            local pt = Vector3.new(fieldPos.X + math.cos(ang) * 12, standY, fieldPos.Z + math.sin(ang) * 12)
            pt = pushPosSafeFromDanger(pt, fieldPos, fieldSize, zones)
            root.CFrame = CFrame.new(pt)
            zeroVel(root)
            task.wait(0.1)
        end
    end
end

local function huntMobEntry(mobName, entry, remainingKillsNeeded)
    local fieldName = entry.fieldName
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then return false end

    local standY = getFieldStandY(fPos, fSize)
    local landTarget = entry.triggerPos or Vector3.new(fPos.X, standY, fPos.Z)
    State.SelectedField = fieldName
    State.Status = string.format("⚔️ Lecę na %s (%s)...", mobName, fieldName)
    setCollectorActive(false)
    if not glideToPos(landTarget, 185, function() return not State.AutoQuest or State.ForceConvert or BusyWithQuestAction end) then
        return false
    end

    -- Walk along the ground inside field/Territory to trigger spawner & wait for mob spawn
    local spawnWaitEnd = os.clock() + 7.5
    local aliveList = {}
    local sweepIdx = 0
    local spPos = entry.pos or fPos
    local sweepPoints = {
        Vector3.new(fPos.X, standY, fPos.Z),
        Vector3.new(
            math.clamp(spPos.X, fPos.X - fSize.X * 0.42, fPos.X + fSize.X * 0.42),
            standY,
            math.clamp(spPos.Z, fPos.Z - fSize.Z * 0.42, fPos.Z + fSize.Z * 0.42)
        ),
        Vector3.new(fPos.X + fSize.X * 0.25, standY, fPos.Z + fSize.Z * 0.25),
        Vector3.new(fPos.X - fSize.X * 0.25, standY, fPos.Z - fSize.Z * 0.25),
    }

    while Active and State.AutoQuest and not State.ForceConvert and not BusyWithQuestAction and os.clock() < spawnWaitEnd do
        if typeof(entry.spawner) == "Instance" then
            local cd = readSpawnerTimerSec(entry.spawner)
            if cd > 0 then
                State.Status = string.format("⏳ %s na %s ma cooldown (%ds)", mobName, fieldName, math.ceil(cd))
                return false
            end
        end
        aliveList = findAliveMobs(mobName, fPos)
        if #aliveList > 0 then break end

        local root, hum = getCharParts()
        if root and hum then
            sweepIdx = (sweepIdx % #sweepPoints) + 1
            local targetPt = (mobName == "Werewolf") and landTarget or sweepPoints[sweepIdx]
            glideToPos(targetPt, 145, function()
                return (not Active) or (not State.AutoQuest) or State.ForceConvert or BusyWithQuestAction or (#findAliveMobs(mobName, fPos) > 0)
            end)
        end
        task.wait(0.2)
    end

    if #aliveList == 0 then
        -- Not on cooldown label, just didn't spawn yet (short retry)
        SpawnerCooldowns[entry.spawner] = os.clock() + 8.0
        return false
    end

    local st0 = fetchPlayerStatsSafe(true)
    local killsBefore = (st0 and st0.Totals and st0.Totals.Kills and st0.Totals.Kills[mobName]) or 0
    local radius = (MOB_INFO[mobName] and MOB_INFO[mobName].radius) or 28
    local fightEnd = os.clock() + 65.0
    local prevT = os.clock()
    local lastKillCheck = 0
    local anyKilled = false
    local needKills = math.max(1, tonumber(remainingKillsNeeded) or 99)

    while Active and State.AutoQuest and not State.ForceConvert and not BusyWithQuestAction and os.clock() < fightEnd do
        if PlanterInterruptAt > 0 and os.clock() >= PlanterInterruptAt then break end
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end

        aliveList = findAliveMobs(mobName, fPos)
        if #aliveList == 0 then
            anyKilled = true
            break
        end

        if (os.clock() - lastKillCheck) >= 0.55 then
            lastKillCheck = os.clock()
            local st1 = fetchPlayerStatsSafe(true)
            local killsNow = (st1 and st1.Totals and st1.Totals.Kills and st1.Totals.Kills[mobName]) or killsBefore
            local gained = killsNow - killsBefore
            if gained > 0 then
                anyKilled = true
                if gained >= needKills then
                    break
                end
            end
        end

        -- Kite around nearest mob on the field so bees attack while dodging all mob hits
        setCharNoclip(true)
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now

        local primary = aliveList[1].root
        local mp = primary.Position
        local ang = now * 3.4
        local tx = math.clamp(mp.X + math.cos(ang) * radius, fPos.X - fSize.X * 0.45, fPos.X + fSize.X * 0.45)
        local tz = math.clamp(mp.Z + math.sin(ang) * radius, fPos.Z - fSize.Z * 0.45, fPos.Z + fSize.Z * 0.45)
        local ty = math.max(standY + 1.8, mp.Y + 1.8)

        -- Also repel away from any secondary mob (e.g. 2nd Scorpion on Rose Field)
        for i = 2, #aliveList do
            local m2Pos = aliveList[i].root.Position
            local dx = tx - m2Pos.X
            local dz = tz - m2Pos.Z
            local d2 = dx * dx + dz * dz
            if d2 < 676 and d2 > 0.01 then
                local d = math.sqrt(d2)
                tx = math.clamp(m2Pos.X + (dx / d) * 26.0, fPos.X - fSize.X * 0.45, fPos.X + fSize.X * 0.45)
                tz = math.clamp(m2Pos.Z + (dz / d) * 26.0, fPos.Z - fSize.Z * 0.45, fPos.Z + fSize.Z * 0.45)
            end
        end

        local dest = Vector3.new(tx, ty, tz)
        local diff = dest - root.Position
        local step = math.min(115 * dt, 4.5)
        local nextPos = (diff.Magnitude <= step) and dest or (root.Position + diff.Unit * step)
        State._stepTo(root, hum, nextPos, dest, 4.6)
        State.Status = string.format("⚔️ Biję %s (%s | żywych: %d)...", mobName, fieldName, #aliveList)
        RunService.Heartbeat:Wait()
    end
    State._setWalkAnim(nil, false)

    setCharNoclip(false)
    if not anyKilled then
        local stEnd = fetchPlayerStatsSafe(true)
        local killsEnd = (stEnd and stEnd.Totals and stEnd.Totals.Kills and stEnd.Totals.Kills[mobName]) or killsBefore
        if killsEnd > killsBefore then
            anyKilled = true
        end
    end

    if anyKilled then
        local baseCd = (MOB_INFO[mobName] and MOB_INFO[mobName].cd) or 300
        SpawnerCooldowns[entry.spawner] = os.clock() + baseCd
        task.wait(0.45)
        if typeof(entry.spawner) == "Instance" then
            readSpawnerTimerSec(entry.spawner)
        end
        collectMobDropTokens(fieldName, fPos, fSize, 6.5)
        return true
    end
    return false
end

-- ============================================================================
-- NPC INTERACTION (PRESS E + MOUSE CLICK BOTTOM-CENTER DIALOGUE UNTIL GONE)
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
    local circle = npcModel:FindFirstChild("Circle", true)
    if circle and circle:IsA("BasePart") then
        return circle.Position
    end
    local ok, cf = pcall(function() return npcModel:GetPivot() end)
    return (ok and cf) and cf.Position or nil
end

local function clickBottomCenterDialogue()
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local npcGui = sg and sg:FindFirstChild("NPC")
    if not (npcGui and npcGui.Visible) then return false end

    local optFrame = npcGui:FindFirstChild("OptionFrame")
    if optFrame and optFrame.Visible then
        local opt1 = optFrame:FindFirstChild("Option1")
        if opt1 and opt1.Visible then
            clickButtonSafe(opt1)
            task.wait(0.14)
        end
    end

    local overlay = npcGui:FindFirstChild("ButtonOverlay")
    if overlay and type(firesignal) == "function" then
        pcall(firesignal, overlay.MouseButton1Click)
        pcall(firesignal, overlay.Activated)
    end

    if VirtualInputMgr then
        local cx, cy = nil, nil
        local targetGui = (overlay and overlay.AbsoluteSize.Y > 10) and overlay or npcGui
        if targetGui and targetGui.AbsoluteSize.X > 10 and targetGui.AbsoluteSize.Y > 10 then
            cx, cy = getGuiClickCenter(targetGui)
        else
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            cx, cy = math.floor(vp.X * 0.5), math.floor(vp.Y * 0.80)
        end
        if cx > 0 and cy > 0 then
            pcall(function()
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
                task.wait(0.03)
                VirtualInputMgr:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
            end)
        end
    end
    return true
end

local function triggerTalkAndSkipDialogue(bearName)
    local npcsW = workspace:FindFirstChild("NPCs")
    local npcModel = npcsW and npcsW:FindFirstChild(bearName)
    local pos = getNpcCirclePos(npcModel)
    if not pos then return false end

    if not glideToPos(pos, 180) then return false end
    task.wait(0.35)

    local sg = PG and PG:FindFirstChild("ScreenGui")
    local npcGui = sg and sg:FindFirstChild("NPC")
    if not npcGui then return false end

    local opened = npcGui.Visible
    for attempt = 1, 3 do
        if opened then break end
        if VirtualInputMgr then
            pcall(function()
                VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.06)
                VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
        local vis, txt, ab = getActivateButtonText()
        if vis and ab and (txt:lower():find("talk") or txt:lower():find(bearName:lower():sub(1, 4))) then
            clickButtonSafe(ab)
        end
        local waitOpen = os.clock() + 1.1
        while Active and os.clock() < waitOpen do
            if npcGui.Visible then
                opened = true
                break
            end
            task.wait(0.08)
        end
        if not opened and attempt < 3 then
            glideToPos(pos, 140)
            task.wait(0.2)
        end
    end

    if not opened then return false end

    local skipEnd = os.clock() + 24.0
    while Active and npcGui.Visible and os.clock() < skipEnd do
        clickBottomCenterDialogue()
        task.wait(0.14)
    end
    task.wait(0.45)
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

setCollectorActive = function(wantOn, hum)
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
        if isFarmingActive() and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter then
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
-- Auto Sprinkler: place 1 sprinkler (e.g. Supreme Saturator) at the CENTER of the field
-- Runs only for Auto Quest, Auto Sprout, Auto Runes, and returning to Main Field (Auto Farm)
State._sprinkler.place3 = function(fieldName, fPos, fSize, allowAnyMode)
    local sp = State._sprinkler
    if sp.busy or not State.AutoSprinkler or not (fPos and fSize) then return end
    if sp.lastField == fieldName then return end
    if not allowAnyMode and (BusyWithQuestAction or BusyWithPlanter) then return end
    sp.busy = true
    local standY = getFieldStandY(fPos, fSize)
    local centerPt = Vector3.new(fPos.X, standY, fPos.Z)
    local placedOk = false
    pcall(function()
        State.Status = "🚿 Sprinkler (środek) -> " .. tostring(fieldName)
        local moveEnd = os.clock() + 2.4
        local prevT = os.clock()
        while Active and State.AutoSprinkler and not State.ForceConvert and not BusyWithPlanter and os.clock() < moveEnd do
            local rNow, hNow = getCharParts()
            if not (rNow and hNow and hNow.Health > 0) then break end
            local d2d = (Vector2.new(rNow.Position.X - centerPt.X, rNow.Position.Z - centerPt.Z)).Magnitude
            if d2d <= 2.5 then break end
            local now = os.clock()
            local dt = math.min(now - prevT, 0.033)
            prevT = now
            local dVec = Vector3.new(centerPt.X - rNow.Position.X, 0, centerPt.Z - rNow.Position.Z)
            local step = math.min(dVec.Magnitude, math.min(142 * dt, 4.7))
            State._stepTo(rNow, hNow, Vector3.new(rNow.Position.X + dVec.Unit.X * step, standY, rNow.Position.Z + dVec.Unit.Z * step), centerPt, 4.8)
            RunService.Heartbeat:Wait()
        end
        local rNow, hNow = getCharParts()
        if rNow and hNow and hNow.Health > 0 then
            State._setWalkAnim(hNow, false)
            State._setPlatformStand(hNow, false)
            zeroVel(rNow)
            task.wait(0.15)
            if PlayerActivesEv then
                pcall(function()
                    PlayerActivesEv:FireServer({ ["Name"] = "Sprinkler Builder" })
                end)
            elseif VirtualInputMgr then
                pcall(function()
                    VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.One, false, game)
                    task.delay(0.06, function()
                        if VirtualInputMgr then
                            pcall(function() VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.One, false, game) end)
                        end
                    end)
                end)
            end
            sp.count = sp.count + 1
            placedOk = true
        end
    end)
    if placedOk then
        sp.lastField = fieldName
    end
    sp.placedAt = os.clock()
    sp.busy = false
end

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
        local landTarget = Vector3.new(fPos.X, getFieldStandY(fPos, fSize) - 3.2, fPos.Z)
        glideToPos(landTarget, 155, function()
            return (not isFarmingActive()) or State.ForceConvert or BusyWithQuestAction
        end)
        return
    end

    setCollectorActive(true, hum)
    local isSprinklerAllowedMode = BusyWithSprout
        or (State._runes and State._runes.busy)
        or (State.AutoQuest and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy and not State._vicious.busy and not State._windy.busy)
        or (State.AutoFarm and fieldName == (State.SavedField or State.MainField or State.SelectedField) and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy and not State._vicious.busy and not State._windy.busy)
    if State.AutoSprinkler and isSprinklerAllowedMode and not State._sprinkler.busy and State._sprinkler.lastField ~= fieldName and not BusyWithQuestAction and not BusyWithPlanter then
        State._sprinkler.place3(fieldName, fPos, fSize)
    end
    local pol, cap = getCoreStats()
    local zones = getActiveDangerZones()
    if isPosNearDanger(root.Position, zones) then
        local safeNow = pushPosSafeFromDanger(root.Position, fPos, fSize, zones)
        root.CFrame = CFrame.new(Vector3.new(safeNow.X, getFieldStandY(fPos, fSize), safeNow.Z))
        zeroVel(root)
    end
    local anyTok = State.AllTokens and select(1, findNearestAnyToken(root.Position, 150, zones)) or nil
    if anyTok then
        State.Status = string.format("🧲 %s%s | All Tokens (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        dashToAnyToken(anyTok)
        return
    end
    local tok = State.CollectTokens and select(1, findNearestFieldToken(fPos, fSize, root.Position, zones)) or nil
    if tok then
        State.Status = string.format("⚡ %s%s | Tokeny (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        dashToFieldToken(tok, fPos, fSize)
    else
        local rx = math.max(8, fSize.X * 0.34)
        local rz = math.max(8, fSize.Z * 0.34)
        local standY = getFieldStandY(fPos, fSize)
        State.Status = string.format("🌾 %s%s (%s/%s)", statusPrefix or "", fieldName, formatNum(pol), formatNum(cap))
        local prevT = os.clock()
        local lastTokChk = prevT
        local stepEnd = prevT + 0.35
        while Active and isFarmingActive() and not State.ForceConvert and not BusyWithQuestAction and os.clock() < stepEnd do
            local rNow, hNow = getCharParts()
            if not (rNow and hNow) then break end
            local now = os.clock()
            if State.CollectTokens and (now - lastTokChk) >= 0.08 then
                lastTokChk = now
                if findNearestFieldToken(fPos, fSize, rNow.Position, zones) then break end
            end
            local dt = math.min(now - prevT, 0.033)
            prevT = now
            -- Keep moving continuously along a fast circle inside the field (never stop!)
            local t = now * 3.0
            local orbitPt = Vector3.new(fPos.X + math.cos(t) * rx, standY, fPos.Z + math.sin(t) * rz)
            orbitPt = pushPosSafeFromDanger(orbitPt, fPos, fSize, zones)
            local dVec = Vector3.new(orbitPt.X - rNow.Position.X, 0, orbitPt.Z - rNow.Position.Z)
            if dVec.Magnitude <= 6.0 then
                t = t + 0.9
                orbitPt = Vector3.new(fPos.X + math.cos(t) * rx, standY, fPos.Z + math.sin(t) * rz)
                orbitPt = pushPosSafeFromDanger(orbitPt, fPos, fSize, zones)
                dVec = Vector3.new(orbitPt.X - rNow.Position.X, 0, orbitPt.Z - rNow.Position.Z)
            end
            local step = math.min(math.max(dVec.Magnitude, 0.5), math.min(95 * dt, 4.2))
            local nxt = (dVec.Magnitude > 0.05) and Vector3.new(rNow.Position.X + dVec.Unit.X * step, standY, rNow.Position.Z + dVec.Unit.Z * step) or orbitPt
            nxt = pushPosSafeFromDanger(nxt, fPos, fSize, zones)
            nxt = Vector3.new(nxt.X, standY, nxt.Z)
            State._tokPrio.stepMove(rNow, hNow, nxt, orbitPt, 95)
            RunService.Heartbeat:Wait()
        end
    end
end

local function getFieldForBloomColor(bCol, unlockedBees)
    local map = {
        White = { "Dandelion Field", "Pineapple Patch" },
        Yellow = { "Sunflower Field" },
        Marigold = { "Sunflower Field" },
        Blue = { "Pine Tree Forest", "Blue Flower Field", "Bamboo Field" },
        Red = { "Strawberry Field", "Mushroom Field", "Rose Field" },
        Pink = { "Strawberry Field", "Rose Field" },
        Green = { "Clover Field", "Pine Tree Forest" },
        Violet = { "Rose Field", "Clover Field" },
        Cyan = { "Pumpkin Patch", "Pine Tree Forest" },
        Grey = { "Pumpkin Patch", "Spider Field" },
        Periwinkle = { "Stump Field", "Pine Tree Forest" },
        Black = { "Cactus Field", "Spider Field" },
        Scarlet = { "Pepper Patch", "Rose Field" },
    }
    local list = map[bCol]
    if list then
        for _, fn in ipairs(list) do
            if getFieldUnlockRequirement(fn) <= unlockedBees then
                return fn
            end
        end
    end
    return getFieldForColor(nil, unlockedBees)
end

local function getSubTaskTargetField(tObj, unlockedBees)
    if tObj.Type == "Collect Pollen" or tObj.Type == "Collect Goo" then
        return tObj.Zone or getFieldForColor(tObj.Color, unlockedBees)
    elseif tObj.Type == "Collect Bloom Petals" then
        return tObj.Zone or getFieldForBloomColor(tObj.BloomColor, unlockedBees)
    elseif tObj.Type == "Collect Tokens" then
        return tObj.Zone or getFieldForTokenTask(tObj.Token, unlockedBees)
    elseif tObj.Type == "Pop Bubbles" then
        return tObj.Zone or getFieldForColor("Blue", unlockedBees)
    elseif tObj.Type == "Spawn Flames" then
        return tObj.Zone or getFieldForColor("Red", unlockedBees)
    end
    return getFieldForColor(nil, unlockedBees)
end

local function isSubTaskFieldLocked(tObj, unlockedBees)
    if tObj.Zone and getFieldUnlockRequirement(tObj.Zone) > unlockedBees then
        return true
    end
    return false
end

local function pickSubTaskForBear(quest, unlockedBees, stats)
    local now = os.clock()

    -- Keep doing current sub-task until finished (even if a mob cooldown ends mid-task!)
    if ActiveSubTask and ActiveSubTask.bear == quest.bear and ActiveSubTask.questName == quest.name then
        for _, ti in ipairs(quest.tasks) do
            if ti.sig == ActiveSubTask.sig then
                if ti.isDone then
                    ActiveSubTask = nil
                    break
                end
                ActiveSubTask.cur = ti.cur
                ActiveSubTask.goal = ti.goal
                ActiveSubTask.remaining = ti.remaining
                ActiveSubTask.pct = ti.pct
                if ti.task.Type == "Collect Goo" then
                    if ti.cur > (ActiveSubTask.gooStartCur or 0) then
                        ActiveSubTask.gooStartCur = ti.cur
                        ActiveSubTask.gooCheckAt = now
                    elseif (now - (ActiveSubTask.gooCheckAt or now)) >= 35.0 then
                        GooStuckUntil[ti.sig] = now + 180.0
                        ActiveSubTask = nil
                        break
                    end
                elseif ti.task.Type == "Collect Bloom Petals" then
                    if not (State._bloom.busy and State._bloom.mode == "quest") then
                        local bM = State._bloom.findNearest and State._bloom.findNearest(unlockedBees, ti.task.BloomColor or "Any", ti.task.Zone)
                        if not bM then
                            ActiveSubTask = nil
                            break
                        end
                    end
                elseif ti.task.Type == "Defeat Monsters" then
                    local _, minCd = getMobBestReadyAndMinCd(ti.task.MonsterType, unlockedBees, stats)
                    if minCd > 0 and not ActiveSubTask.waitingMobCd then
                        ActiveSubTask = nil
                        break
                    end
                end
                return ActiveSubTask
            end
        end
        ActiveSubTask = nil
    end

    -- Priority 1: Ready field mobs (no cooldown) OR active matching Bloom currently spawned on map
    for _, ti in ipairs(quest.tasks) do
        if not ti.isDone and ti.task.Type == "Collect Bloom Petals" and not isSubTaskFieldLocked(ti.task, unlockedBees) then
            local bM = State._bloom.findNearest and State._bloom.findNearest(unlockedBees, ti.task.BloomColor or "Any", ti.task.Zone)
            if bM then
                ActiveSubTask = {
                    bear = quest.bear, questName = quest.name, sig = ti.sig, task = ti.task,
                    cur = ti.cur, goal = ti.goal, remaining = ti.remaining, pct = ti.pct,
                }
                return ActiveSubTask
            end
        end
    end

    for _, ti in ipairs(quest.tasks) do
        if not ti.isDone and ti.task.Type == "Defeat Monsters" then
            local _, minCd = getMobBestReadyAndMinCd(ti.task.MonsterType, unlockedBees, stats)
            if minCd <= 0 then
                ActiveSubTask = {
                    bear = quest.bear, questName = quest.name, sig = ti.sig, task = ti.task,
                    cur = ti.cur, goal = ti.goal, remaining = ti.remaining, pct = ti.pct,
                }
                return ActiveSubTask
            end
        end
    end

    -- Priority 2: Field gathering tasks (specific field -> color -> any -> convert/honey -> tokens -> bubbles/flames -> goo -> waiting bloom)
    local bestTi, bestRank = nil, 99
    for _, ti in ipairs(quest.tasks) do
        if not ti.isDone then
            local tt = ti.task.Type
            local rank = 99
            if not isSubTaskFieldLocked(ti.task, unlockedBees) then
                if tt == "Collect Pollen" and ti.task.Zone then rank = 1
                elseif tt == "Collect Pollen" and ti.task.Color then rank = 2
                elseif tt == "Collect Pollen" then rank = 3
                elseif tt == "Convert Pollen" or tt == "Make Honey" then rank = 4
                elseif tt == "Collect Tokens" then rank = 5
                elseif tt == "Pop Bubbles" or tt == "Spawn Flames" then rank = 6
                elseif tt == "Collect Goo" and (not GooStuckUntil[ti.sig] or now >= GooStuckUntil[ti.sig]) then rank = 7
                elseif tt == "Collect Bloom Petals" then rank = 8
                end
            end
            if rank < bestRank then
                bestRank = rank
                bestTi = ti
            end
        end
    end
    if bestTi then
        ActiveSubTask = {
            bear = quest.bear, questName = quest.name, sig = bestTi.sig, task = bestTi.task,
            cur = bestTi.cur, goal = bestTi.goal, remaining = bestTi.remaining, pct = bestTi.pct,
            gooCheckAt = now, gooStartCur = bestTi.cur,
        }
        return ActiveSubTask
    end

    -- Priority 3: Mobs still on cooldown (nothing else automatable left)
    local bestMobTi, shortestCd = nil, 999999
    for _, ti in ipairs(quest.tasks) do
        if not ti.isDone and ti.task.Type == "Defeat Monsters" then
            local _, minCd = getMobBestReadyAndMinCd(ti.task.MonsterType, unlockedBees, stats)
            if minCd < shortestCd then
                shortestCd = minCd
                bestMobTi = ti
            end
        end
    end
    if bestMobTi then
        ActiveSubTask = {
            bear = quest.bear, questName = quest.name, sig = bestMobTi.sig, task = bestMobTi.task,
            cur = bestMobTi.cur, goal = bestMobTi.goal, remaining = bestMobTi.remaining, pct = bestMobTi.pct,
            waitingMobCd = shortestCd,
        }
        return ActiveSubTask
    end

    -- Priority 4: Bosses or manual-only tasks left for last
    for _, ti in ipairs(quest.tasks) do
        if not ti.isDone then
            return {
                bear = quest.bear, questName = quest.name, sig = ti.sig, task = ti.task,
                cur = ti.cur, goal = ti.goal, remaining = ti.remaining, pct = ti.pct,
                isManual = true,
            }
        end
    end
    return nil
end

-- ============================================================================
-- AUTO PLANTERS (HARVEST + 30S FIELD TOKENS + PLANT FROM ACTIVES / EGGS TAB)
-- ============================================================================
local PLANTER_TARGETS = {
    { name = "Plastic Planter",   eggKey = "PlasticPlanter",  short = "Pl", field = "Rose Field" },
    { name = "Candy Planter",     eggKey = "CandyPlanter",    short = "Cn", field = "Pineapple Patch" },
    { name = "Blue Clay Planter", eggKey = "BlueClayPlanter", short = "BC", field = "Pine Tree Forest" },
}
local PlanterRetryAt = {}

local function parsePlanterGrowthValue(bulb, pGui)
    local gpVal = (bulb and bulb:FindFirstChild("GrowthPercent")) or (pGui and pGui.Parent and pGui.Parent:FindFirstChild("GrowthPercent"))
    if gpVal and gpVal:IsA("NumberValue") then
        return gpVal.Value
    end
    if pGui then
        for _, lbl in ipairs(pGui:GetDescendants()) do
            if lbl:IsA("TextLabel") and #lbl.Text > 0 then
                local lowTxt = lbl.Text:lower()
                if lowTxt:find("ready", 1, true) then
                    return 1.0
                end
                local pctNum = tonumber(lbl.Text:match("([%d%.]+)%s*%%"))
                if pctNum then
                    return pctNum / 100
                end
            end
        end
    end
    return nil
end

local function findMyPlacedPlanter(planterName, fallbackField, canExistRemotely)
    local folder = workspace:FindFirstChild("Planters")
    if not folder then return nil end
    local lowTarget = planterName:lower()

    -- Collect all models matching planterName in workspace.Planters
    local matchingModels = {}
    for _, ch in ipairs(folder:GetChildren()) do
        if ch:IsA("Model") and ch.Name:lower() == lowTarget then
            local okP, cf = pcall(function() return ch:GetPivot() end)
            if okP and cf then
                table.insert(matchingModels, { model = ch, pos = cf.Position })
            end
        end
    end

    -- 1. Primary: PlanterBulb with "Planter Gui" (remember it in State._planterCache.owned)
    for _, desc in ipairs(folder:GetDescendants()) do
        if desc.Name == "PlanterBulb" and desc:IsA("BasePart") then
            local pGui = desc:FindFirstChild("Planter Gui")
            if pGui then
                local matchedByText = false
                local otherPlanterText = false
                for _, lbl in ipairs(pGui:GetDescendants()) do
                    if lbl:IsA("TextLabel") and #lbl.Text > 0 then
                        local lt = lbl.Text:lower()
                        if lt:find(lowTarget, 1, true) then
                            matchedByText = true
                            break
                        else
                            for _, pt in ipairs(PLANTER_TARGETS) do
                                local pLow = pt.name:lower()
                                if pLow ~= lowTarget and lt:find(pLow, 1, true) then
                                    otherPlanterText = true
                                    break
                                end
                            end
                        end
                    end
                end

                if not otherPlanterText then
                    local matchedModel = nil
                    local bestDist = 18
                    for _, mm in ipairs(matchingModels) do
                        local d2d = (Vector2.new(desc.Position.X - mm.pos.X, desc.Position.Z - mm.pos.Z)).Magnitude
                        if d2d < bestDist then
                            bestDist = d2d
                            matchedModel = mm.model
                        end
                    end
                    if not matchedModel and desc.Parent and desc.Parent:IsA("Model") and desc.Parent.Name:lower() == lowTarget then
                        matchedModel = desc.Parent
                    end

                    if matchedByText or matchedModel then
                        State._planterCache.owned[desc] = planterName
                        State._planterCache.foreign[desc] = nil
                        local growth = parsePlanterGrowthValue(desc, pGui) or 0
                        return {
                            name = planterName,
                            model = matchedModel or desc,
                            bulb = desc,
                            pos = desc.Position,
                            growth = growth,
                            field = getClosestFieldToPos(desc.Position),
                            verifiedOwned = true,
                        }
                    end
                end
            end
        end
    end

    -- 2. Cached session ownership (when Planter Gui temporarily unloaded due to distance or 100%)
    for _, desc in ipairs(folder:GetChildren()) do
        if desc.Name == "PlanterBulb" and desc:IsA("BasePart") and State._planterCache.owned[desc] == planterName then
            local matchedModel = nil
            local bestDist = 18
            for _, mm in ipairs(matchingModels) do
                local d2d = (Vector2.new(desc.Position.X - mm.pos.X, desc.Position.Z - mm.pos.Z)).Magnitude
                if d2d < bestDist then
                    bestDist = d2d
                    matchedModel = mm.model
                end
            end
            local growth = parsePlanterGrowthValue(desc, desc:FindFirstChild("Planter Gui")) or 0
            return {
                name = planterName,
                model = matchedModel or desc,
                bulb = desc,
                pos = desc.Position,
                growth = growth,
                field = getClosestFieldToPos(desc.Position),
                verifiedOwned = true,
            }
        end
    end

    -- 3. Remote fallback ONLY if player has inv == 0 AND has PlayerActiveTimes[planterName];
    --    harvestMyPlanter will verify ownership up-close before interacting!
    local fPos = (canExistRemotely and fallbackField) and select(1, getFieldBounds(fallbackField)) or nil
    if fPos then
        for _, mm in ipairs(matchingModels) do
            if (Vector2.new(mm.pos.X - fPos.X, mm.pos.Z - fPos.Z)).Magnitude < 95 then
                local nearBulb, nearGrowth = nil, nil
                for _, ch in ipairs(folder:GetChildren()) do
                    if ch.Name == "PlanterBulb" and ch:IsA("BasePart") then
                        if (Vector2.new(ch.Position.X - mm.pos.X, ch.Position.Z - mm.pos.Z)).Magnitude < 18 then
                            nearBulb = ch
                            nearGrowth = parsePlanterGrowthValue(ch, ch:FindFirstChild("Planter Gui"))
                            break
                        end
                    end
                end
                if not nearBulb or not State._planterCache.foreign[nearBulb] then
                    return {
                        name = planterName,
                        model = mm.model,
                        bulb = nearBulb,
                        pos = mm.pos,
                        growth = nearGrowth or 0,
                        field = fallbackField,
                        verifiedOwned = false,
                    }
                end
            end
        end
    end

    return nil
end

State._planterCache.getInv = function(eggs, target)
    if type(eggs) ~= "table" or not target then return 0 end
    local direct = eggs[target.eggKey] or eggs[target.name]
    if direct ~= nil then return tonumber(direct) or 0 end
    local want1 = tostring(target.eggKey or ""):lower():gsub("[%s_%-]", "")
    local want2 = tostring(target.name or ""):lower():gsub("[%s_%-]", "")
    for k, v in pairs(eggs) do
        local norm = tostring(k):lower():gsub("[%s_%-]", "")
        if norm == want1 or norm == want2 then
            return tonumber(v) or 0
        end
    end
    return 0
end

local function inspectPlantersState(forceStats)
    local stats = fetchPlayerStatsSafe(forceStats)
    local eggs = (stats and type(stats.Eggs) == "table") and stats.Eggs or {}
    local activeTimes = (stats and type(stats.PlayerActiveTimes) == "table") and stats.PlayerActiveTimes or {}
    local info = {}
    local statusParts = {}

    for _, t in ipairs(PLANTER_TARGETS) do
        local inv = State._planterCache.getInv(eggs, t)
        local canExistRemotely = (inv == 0) and (activeTimes[t.name] ~= nil)
        local placed = findMyPlacedPlanter(t.name, t.field, canExistRemotely)
        local needHarvest = false
        local needPlant = false
        local now = os.clock()
        local onRetry = PlanterRetryAt[t.name] and now < PlanterRetryAt[t.name]

        if placed and not onRetry then
            if placed.growth >= 0.999 then
                needHarvest = true
            end
        elseif inv > 0 and not placed and not onRetry then
            needPlant = true
        end

        local shortName = t.short or t.name:gsub(" Planter", "")
        if placed then
            table.insert(statusParts, string.format("%s:%.0f%%", shortName, math.clamp(placed.growth * 100, 0, 100)))
        elseif inv > 0 then
            table.insert(statusParts, string.format("%s:EQ(%d)", shortName, inv))
        else
            table.insert(statusParts, string.format("%s:-", shortName))
        end

        table.insert(info, {
            target = t,
            inv = inv,
            placed = placed,
            needHarvest = needHarvest,
            needPlant = needPlant,
        })
    end

    if State.AutoPlanters then
        State.PlanterStatus = table.concat(statusParts, " | ")
    else
        State.PlanterStatus = "Plantery: OFF"
    end
    return info
end

local function hasPendingPlanterWork(forceStats)
    if not State.AutoPlanters then return false end
    local list = inspectPlantersState(forceStats)
    for _, item in ipairs(list) do
        if item.needHarvest or item.needPlant then
            return true, list
        end
    end
    return false, list
end

local function confirmPlanterQuestionBox()
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local qb = sg and sg:FindFirstChild("QuestionBox")
    if not (qb and qb.Visible) then return false end

    local yesBtn = nil
    local leftMostBtn = nil
    local leftMostX = 999999
    for _, d in ipairs(qb:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible then
            local n = d.Name:lower()
            local txt = ""
            if d:IsA("TextButton") and #d.Text > 0 then txt = d.Text:lower() end
            for _, c in ipairs(d:GetDescendants()) do
                if c:IsA("TextLabel") and #c.Text > 0 then txt = txt .. " " .. c.Text:lower() end
            end
            if n:find("yes") or n:find("confirm") or txt:find("yes") or txt:find("confirm") then
                yesBtn = d
                break
            end
            if not n:find("no") and not n:find("cancel") and not n:find("close") and not txt:find("no") and not txt:find("cancel") then
                local ax = 0
                pcall(function() ax = d.AbsolutePosition.X end)
                if ax < leftMostX then
                    leftMostX = ax
                    leftMostBtn = d
                end
            end
        end
    end

    yesBtn = yesBtn or leftMostBtn
    if yesBtn then
        local prevEnabled = MainGuiRef and MainGuiRef.Enabled
        if MainGuiRef then MainGuiRef.Enabled = false end
        task.wait(0.03)
        clickButtonSafe(yesBtn)
        if MainGuiRef and prevEnabled ~= nil then MainGuiRef.Enabled = prevEnabled end
        return true
    end
    return false
end

local function collectPlanterDrops(fieldName, durationSec)
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then return end
    local endT = os.clock() + (durationSec or 10.0)
    State.SelectedField = fieldName
    while Active and State.AutoPlanters and BusyWithPlanter and os.clock() < endT do
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        local zones = getActiveDangerZones()
        local tok = select(1, findNearestFieldToken(fPos, fSize, root.Position, zones))
        local remSec = math.max(1, math.ceil(endT - os.clock()))
        if tok then
            State.Status = string.format("🪴 Dropy z plantera (%s | %ds)...", fieldName, remSec)
            dashToFieldToken(tok, fPos, fSize)
        else
            local standY = getFieldStandY(fPos, fSize)
            local ang = os.clock() * 2.8
            local rx = math.max(6, fSize.X * 0.25)
            local rz = math.max(6, fSize.Z * 0.25)
            local pt = Vector3.new(fPos.X + math.cos(ang) * rx, standY, fPos.Z + math.sin(ang) * rz)
            pt = pushPosSafeFromDanger(pt, fPos, fSize, zones)
            State._stepTo(root, hum, pt, pt, 4.8)
            State.Status = string.format("🪴 Szukam dropów z plantera (%s | %ds)...", fieldName, remSec)
            RunService.Heartbeat:Wait()
        end
    end
    State._setWalkAnim(nil, false)
end

local function isPlacedPlanterGone(placed)
    if not placed then return true end
    if placed.bulb and not placed.bulb.Parent then return true end
    if placed.model and not placed.model.Parent then return true end
    return false
end

local function harvestMyPlanter(item)
    local placed = item.placed
    if not placed then return false end
    local fieldName = placed.field or item.target.field
    local fPos, fSize = getFieldBounds(fieldName)
    local standPos = placed.pos
    if fPos and fSize then
        standPos = Vector3.new(placed.pos.X, getFieldStandY(fPos, fSize), placed.pos.Z)
    end

    State.SelectedField = fieldName
    State.Status = string.format("🪴 Lecę zebrać %s (%.1f%%)...", placed.name, placed.growth * 100)
    if not glideToPos(standPos, 160, function() return not Active or not State.AutoPlanters end) then
        return false
    end

    -- Land directly on ground level at the planter center so ActivateButton / E prompt triggers reliably
    local rootLand = select(1, getCharParts())
    if rootLand then
        rootLand.CFrame = CFrame.new(standPos)
        zeroVel(rootLand)
    end
    task.wait(0.45)

    local sg = PG and PG:FindFirstChild("ScreenGui")
    local qb = sg and sg:FindFirstChild("QuestionBox")

    for attempt = 1, 3 do
        if isPlacedPlanterGone(placed) then break end

        -- Ensure we stand right at the planter center before pressing E
        local root = select(1, getCharParts())
        if root and (root.Position - standPos).Magnitude > 3.5 then
            root.CFrame = CFrame.new(standPos)
            zeroVel(root)
            task.wait(0.15)
        end

        -- Trigger interaction ONLY if QuestionBox isn't already open
        if not (qb and qb.Visible) then
            local vis, txt, ab = getActivateButtonText()
            if vis and ab and (txt:lower():find("harvest") or txt:lower():find("planter")) then
                clickButtonSafe(ab)
            elseif VirtualInputMgr then
                pcall(function()
                    VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                    task.wait(0.08)
                    VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                end)
            end
            task.wait(0.45)
        end

        if isPlacedPlanterGone(placed) then break end

        local qEnd = os.clock() + 1.0
        while Active and os.clock() < qEnd do
            if isPlacedPlanterGone(placed) then break end
            if confirmPlanterQuestionBox() then
                task.wait(0.6)
                break
            end
            task.wait(0.1)
        end

        if not isPlacedPlanterGone(placed) and attempt == 3 and PlanterCollectEv then
            pcall(function() PlanterCollectEv:FireServer(placed.name) end)
            pcall(function() PlanterCollectEv:FireServer(placed.model) end)
            if placed.bulb then pcall(function() PlanterCollectEv:FireServer(placed.bulb) end) end
            task.wait(0.45)
        end
        if isPlacedPlanterGone(placed) then break end
    end

    if isPlacedPlanterGone(placed) then
        if placed.bulb then
            State._planterCache.owned[placed.bulb] = nil
        end
        for k, v in pairs(State._planterCache.owned) do
            if v == placed.name then
                State._planterCache.owned[k] = nil
            end
        end
        State.Status = "🪴 Zebrano " .. placed.name .. "! Zbieram tokeny (10s)..."
        collectPlanterDrops(fieldName, 10.0)
        return true
    end

    if placed.bulb and not placed.verifiedOwned and not placed.bulb:FindFirstChild("Planter Gui") then
        State._planterCache.foreign[placed.bulb] = true
    end
    State.Status = "❌ Nie udało się zebrać " .. placed.name .. " (sprawdź okno)"
    PlanterRetryAt[placed.name] = os.clock() + 15.0
    return false
end

local function plantViaEggsMenu(planterName)
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local menus = sg and sg:FindFirstChild("Menus")
    local ch = menus and menus:FindFirstChild("Children")
    local eggsMenu = ch and ch:FindFirstChild("Eggs")
    local tabs = menus and menus:FindFirstChild("ChildTabs")
    local eggsTab = tabs and tabs:FindFirstChild("Eggs Tab")
    if not (eggsMenu and eggsTab) then return false end

    local tabBtn = eggsTab:IsA("GuiButton") and eggsTab or eggsTab:FindFirstChildWhichIsA("GuiButton", true)
    if not tabBtn then return false end

    local prevEnabled = MainGuiRef and MainGuiRef.Enabled
    if MainGuiRef then MainGuiRef.Enabled = false end
    GuiBusy = true

    local wasOpen = isQuestsUiActuallyOpen(eggsMenu, menus)
    if not wasOpen then
        clickButtonSafe(tabBtn)
        task.wait(0.35)
    end

    local lowWant = planterName:lower()
    local clicked = false
    for _, row in ipairs(eggsMenu:GetDescendants()) do
        if row.Name == "EggRow" then
            local matched = false
            local tn = row:FindFirstChild("TypeName", true)
            if tn and tn:IsA("TextLabel") and tn.Text:lower():find(lowWant, 1, true) then
                matched = true
            else
                for _, d in ipairs(row:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Text:lower():find(lowWant, 1, true) then
                        matched = true
                        break
                    end
                end
            end
            if matched then
                local btn = row:IsA("GuiButton") and row or row:FindFirstChildWhichIsA("GuiButton", true)
                if btn then
                    local sf = btn:FindFirstAncestorWhichIsA("ScrollingFrame")
                    if sf then
                        pcall(function()
                            local relY = btn.AbsolutePosition.Y - sf.AbsolutePosition.Y + sf.CanvasPosition.Y
                            sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.max(0, relY - 24))
                        end)
                        task.wait(0.08)
                    end
                    clickButtonSafe(btn)
                    clicked = true
                end
                break
            end
        end
    end
    task.wait(0.45)

    if not wasOpen and isQuestsUiActuallyOpen(eggsMenu, menus) then
        clickButtonSafe(tabBtn)
        task.wait(0.18)
    end
    GuiBusy = false
    if MainGuiRef and prevEnabled ~= nil then MainGuiRef.Enabled = prevEnabled end
    return clicked
end

local function plantPlanterOnField(target)
    local fPos, fSize = getFieldBounds(target.field)
    if not (fPos and fSize) then return false end

    local standY = getFieldStandY(fPos, fSize)
    local rx = math.min(14, fSize.X * 0.24)
    local rz = math.min(14, fSize.Z * 0.24)
    local spots = {
        Vector3.new(fPos.X, standY, fPos.Z),
        Vector3.new(fPos.X + rx, standY, fPos.Z + rz * 0.5),
        Vector3.new(fPos.X - rx, standY, fPos.Z - rz * 0.5),
    }

    local preStats = fetchPlayerStatsSafe(true)
    local preInv = State._planterCache.getInv(preStats and preStats.Eggs, target)

    local function checkPlanted(waitSec)
        local wEnd = os.clock() + waitSec
        while Active and os.clock() < wEnd do
            if findMyPlacedPlanter(target.name) then
                return true
            end
            task.wait(0.18)
        end
        if preInv > 0 then
            local stNow = fetchPlayerStatsSafe(true)
            local nowInv = State._planterCache.getInv(stNow and stNow.Eggs, target)
            if nowInv < preInv then
                return true
            end
        end
        return false
    end

    State.SelectedField = target.field
    State.Status = string.format("🪴 Lecę postawić %s na %s...", target.name, target.field)
    if not glideToPos(spots[1], 160, function() return not Active or not State.AutoPlanters end) then
        return false
    end

    for idx, spot in ipairs(spots) do
        if not (Active and State.AutoPlanters) then return false end
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then return false end

        if idx > 1 then
            local moveEnd = os.clock() + 1.2
            while Active and os.clock() < moveEnd do
                root, hum = getCharParts()
                if not (root and hum) then break end
                if (Vector2.new(root.Position.X - spot.X, root.Position.Z - spot.Z)).Magnitude <= 2.2 then
                    break
                end
                State._stepTo(root, hum, spot, spot, 4.8)
                RunService.Heartbeat:Wait()
            end
            State._setWalkAnim(hum, false)
        end

        -- Stand firmly on field level (never airborne) before firing planter active
        State._setPlatformStand(hum, false)
        setCharNoclip(false)
        root.CFrame = CFrame.new(spot)
        zeroVel(root)
        local gEnd = os.clock() + 0.55
        while Active and os.clock() < gEnd do
            if hum.FloorMaterial ~= Enum.Material.Air then break end
            task.wait(0.06)
        end
        task.wait(0.18)

        if PlayerActivesEv then
            pcall(function()
                PlayerActivesEv:FireServer({ ["Name"] = target.name })
            end)
        end

        if checkPlanted(1.6) then
            State.Status = string.format("✅ Postawiono %s na %s!", target.name, target.field)
            task.wait(0.35)
            return true
        end

        if idx == 1 and plantViaEggsMenu(target.name) then
            if checkPlanted(1.6) then
                State.Status = string.format("✅ Postawiono %s na %s!", target.name, target.field)
                task.wait(0.35)
                return true
            end
        end
    end

    State.Status = "❌ Nie udało się postawić " .. target.name
    PlanterRetryAt[target.name] = os.clock() + 15.0
    return false
end

local function runPlantersCycle()
    if BusyWithPlanter or not State.AutoPlanters then return end
    local pending, list = hasPendingPlanterWork(true)
    if not pending then
        PlanterInterruptAt = 0
        return
    end

    BusyWithPlanter = true
    PlanterInterruptAt = 0
    setCollectorActive(false)
    local prevField = State.SelectedField

    local okRun, errRun = pcall(function()
        -- 1. Harvest ready planters (100%) & collect drops for 10s
        local harvestedNames = {}
        for _, item in ipairs(list) do
            if not (Active and State.AutoPlanters) then break end
            if item.needHarvest then
                if harvestMyPlanter(item) then
                    harvestedNames[item.target.name] = true
                end
            end
        end

        -- 2. Re-check inventory and replant harvested/equipped planters on their target fields
        local freshList = inspectPlantersState(true)
        if freshList then
            for _, item in ipairs(freshList) do
                if not (Active and State.AutoPlanters) then break end
                local t = item.target
                if item.inv > 0 and not item.placed then
                    if not (PlanterRetryAt[t.name] and os.clock() < PlanterRetryAt[t.name]) then
                        plantPlanterOnField(t)
                    end
                elseif harvestedNames[t.name] and item.inv == 0 and not item.placed then
                    -- Poll briefly if server takes a moment to return harvested planter to inventory
                    for _ = 1, 4 do
                        task.wait(0.55)
                        local recheck = inspectPlantersState(true)
                        local plantedNow = false
                        for _, r2 in ipairs(recheck) do
                            if r2.target.name == t.name and r2.inv > 0 and not r2.placed then
                                plantPlanterOnField(r2.target)
                                plantedNow = true
                                break
                            end
                        end
                        if plantedNow then break end
                    end
                end
            end
        end
        inspectPlantersState(true)
    end)

    if not okRun then
        warn("[BSS Planters err]:", errRun)
    end
    State.SelectedField = prevField
    BusyWithPlanter = false
    State._sprinkler.lastField = nil
    setCharNoclip(false)
end

-- Monitor planter readiness during long actions (max 60s wait before interrupting; 8s poll to save mobile CPU/RAM)
task.spawn(function()
    while Active do
        if State.AutoPlanters and not BusyWithPlanter then
            local okP, pending = pcall(hasPendingPlanterWork, false)
            if okP and pending then
                if PlanterInterruptAt == 0 then
                    PlanterInterruptAt = os.clock() + 60.0
                end
            else
                PlanterInterruptAt = 0
            end
        else
            PlanterInterruptAt = 0
        end
        task.wait(8.0)
    end
end)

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

local function handleTurnInAndNextQuest(bearName, questName)
    ActiveSubTask = nil
    BusyWithQuestAction = true
    setCollectorActive(false)

    State.QuestStatus = "🎁 Oddaję quest: " .. bearName .. "..."
    State.Status = "🐻 Lecę do " .. bearName .. " (odbiór nagrody)..."
    if triggerTalkAndSkipDialogue(bearName) then
        State.QuestsDone = State.QuestsDone + 1
    end
    BusyWithQuestAction = false

    -- Check if the completed quest actually disappeared; if not (e.g. locked until story quests end), skip it and switch to the 2nd quest!
    local checkAfter = readBearQuest(bearName, true)
    if questName and checkAfter and checkAfter.allDone and checkAfter.name == questName then
        if not State._stuckQuests then State._stuckQuests = {} end
        State._stuckQuests[tostring(bearName) .. "::" .. tostring(questName)] = os.clock() + 300.0
        local altQ = readBearQuest(bearName, false)
        if altQ and (not altQ.allDone or altQ.name ~= questName) then
            State.QuestStatus = string.format("⏭️ Pomijam (zablok.): %s -> %s", tostring(questName):sub(1, 22), altQ.name)
            return
        end
        NpcWaitUntil[bearName] = os.clock() + 30.0
        State.QuestStatus = string.format("⏳ %s: quest nie chce się oddać (30s)", bearName)
        return
    end

    -- Wealth Clock ONLY between quests when AutoQuest is ON
    if State.AutoWealthClock then
        collectWealthClockIfReady()
    end

    if not (Active and State.AutoQuest) then return end

    BusyWithQuestAction = true
    task.wait(0.6)
    State.QuestStatus = "📋 Pobieram nowy quest: " .. bearName .. "..."
    State.Status = "🐻 Rozmawiam z " .. bearName .. " (nowy quest)..."
    triggerTalkAndSkipDialogue(bearName)
    BusyWithQuestAction = false

    local newQ = readBearQuest(bearName, true)
    if newQ then
        State.QuestsTaken = State.QuestsTaken + 1
        NpcWaitUntil[bearName] = nil
        State.QuestStatus = string.format("📜 %s: %s", bearName, newQ.name)
    else
        NpcWaitUntil[bearName] = os.clock() + 30.0
        State.QuestStatus = string.format("⏳ %s: brak nowego questa / cooldown (30s)", bearName)
    end
end

local function handleRequestNewQuest(bearName)
    local now = os.clock()
    if NpcWaitUntil[bearName] and now < NpcWaitUntil[bearName] then
        local rem = math.max(1, math.ceil(NpcWaitUntil[bearName] - now))
        State.QuestStatus = string.format("⏳ %s: brak questa / cooldown (%ds)", bearName, rem)
        State.Status = State.QuestStatus
        task.wait(0.8)
        return
    end

    ActiveSubTask = nil
    BusyWithQuestAction = true
    setCollectorActive(false)
    State.QuestStatus = "📋 Lecę po quest do " .. bearName .. "..."
    State.Status = "🐻 Lecę do " .. bearName .. " (pobieram quest)..."
    triggerTalkAndSkipDialogue(bearName)
    BusyWithQuestAction = false

    local newQ = readBearQuest(bearName, true)
    if newQ then
        State.QuestsTaken = State.QuestsTaken + 1
        NpcWaitUntil[bearName] = nil
        State.QuestStatus = string.format("📜 %s: %s", bearName, newQ.name)
    else
        NpcWaitUntil[bearName] = os.clock() + 30.0
        State.QuestStatus = string.format("⏳ %s: brak questa / cooldown (30s)", bearName)
    end
end

local function formatSubTaskLine(sub)
    local t = sub.task
    local name = (t.Type == "Collect Bloom Petals" and ((t.BloomColor or "Any") .. " Bloom Petals"))
        or t.Zone or t.MonsterType or (t.Color and (t.Color .. " Pollen")) or t.Type
    if sub.goal and sub.goal > 1 then
        return string.format("%s (%s/%s)", tostring(name), formatNum(sub.cur), formatNum(sub.goal))
    end
    return tostring(name)
end

local function findActiveSprout(unlockedBees)
    local folder = workspace:FindFirstChild("Sprouts")
    if not folder then return nil, nil end
    local bestModel, bestField, bestDist = nil, nil, 999999
    local root = select(1, getCharParts())
    local myPos = root and root.Position or Vector3.zero
    for _, sp in ipairs(folder:GetChildren()) do
        if sp:IsA("Model") or sp:IsA("BasePart") then
            local pos = nil
            if sp:IsA("BasePart") then
                pos = sp.Position
            else
                local okP, cf = pcall(function() return sp:GetPivot() end)
                if okP and cf then pos = cf.Position end
            end
            if pos then
                local fName = getClosestFieldToPos(pos)
                if fName and getFieldUnlockRequirement(fName) <= unlockedBees then
                    local d = (pos - myPos).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestModel = sp
                        bestField = fName
                    end
                end
            end
        end
    end
    return bestModel, bestField
end

PuffState.getPos = function(pf)
    if not pf or not pf.Parent then return nil end
    if pf:IsA("BasePart") then
        return pf.Position
    end
    local top = pf:FindFirstChild("Puffball Top") or pf:FindFirstChild("Stem") or pf.PrimaryPart or pf:FindFirstChildWhichIsA("BasePart")
    if top then
        return top.Position
    end
    local okP, cf = pcall(function() return pf:GetPivot() end)
    if okP and cf then return cf.Position end
    return nil
end

local function findActivePuffshroom(unlockedBees, preferField)
    local hap = workspace:FindFirstChild("Happenings")
    local folder = (hap and hap:FindFirstChild("Puffshrooms")) or workspace:FindFirstChild("Puffshrooms")
    if not folder then return nil, nil, nil end
    local bestModel, bestField, bestPos, bestScore = nil, nil, nil, 999999
    local root = select(1, getCharParts())
    local myPos = root and root.Position or Vector3.zero
    for _, pf in ipairs(folder:GetChildren()) do
        if pf:IsA("Model") or pf:IsA("BasePart") then
            local pos = PuffState.getPos(pf)
            if pos then
                local fName = getClosestFieldToPos(pos)
                if fName and getFieldUnlockRequirement(fName) <= unlockedBees then
                    local score = (pos - myPos).Magnitude
                    if preferField and fName == preferField then
                        score = score - 5000
                    end
                    if score < bestScore then
                        bestScore = score
                        bestModel = pf
                        bestField = fName
                        bestPos = pos
                    end
                end
            end
        end
    end
    return bestModel, bestField, bestPos
end

PuffState.farmTarget = function()
    local model = PuffState.model
    local fieldName = PuffState.field
    if not (model and model.Parent and fieldName) then return end

    local livePos = PuffState.getPos(model) or PuffState.pos
    if not livePos then return end
    PuffState.pos = livePos
    State.SelectedField = fieldName

    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then
        State.Status = "⏳ Czekam na respawn..."
        task.wait(0.4)
        return
    end

    local fPos, fSize = getFieldBounds(fieldName)
    local standY = (fPos and fSize) and getFieldStandY(fPos, fSize) or livePos.Y
    local zones = getActiveDangerZones()
    local centerTarget = Vector3.new(livePos.X, standY, livePos.Z)
    if fPos and fSize and #zones > 0 then
        centerTarget = pushPosSafeFromDanger(centerTarget, fPos, fSize, zones)
        centerTarget = Vector3.new(centerTarget.X, standY, centerTarget.Z)
    end

    local dist2d = (Vector2.new(root.Position.X - centerTarget.X, root.Position.Z - centerTarget.Z)).Magnitude
    if dist2d > 16 then
        setCollectorActive(false)
        State.Status = "🍄 Lecę bezpośrednio do Puffshrooma: " .. tostring(fieldName)
        glideToPos(centerTarget, 155, function()
            return (not Active) or (not State.AutoPuffshroom) or State.ForceConvert or BusyWithPlanter or BusyWithQuestAction or (not model.Parent)
        end)
        return
    end

    -- Directly at the Puffshroom: farm non-stop while orbiting closely around it
    setCollectorActive(true, hum)
    local pol, cap = getCoreStats()
    State.Status = string.format("🍄 Biję Puffshrooma: %s (%s/%s)", tostring(fieldName), formatNum(pol), formatNum(cap))

    -- Only pick up tokens very close to the Puffshroom so bees stay locked on target
    local nearTok = State.CollectTokens and select(1, findNearestAnyToken(centerTarget, 14, zones)) or nil
    if nearTok and nearTok.Parent then
        local tp = nearTok.Position
        if (Vector2.new(tp.X - centerTarget.X, tp.Z - centerTarget.Z)).Magnitude <= 14 then
            local tDest = Vector3.new(tp.X, math.clamp(tp.Y + 0.6, standY - 1.5, standY + 4.5), tp.Z)
            if (Vector2.new(root.Position.X - tp.X, root.Position.Z - tp.Z)).Magnitude <= 2.2 then
                State._tokPrio.collectTouch(root, hum, nearTok, tDest, 0.09)
            else
                State._stepTo(root, hum, tDest, tDest, 3.4)
                RunService.Heartbeat:Wait()
            end
            return
        end
    end

    local t = os.clock() * 4.5
    local radius = 5.5
    local orbitPt = Vector3.new(centerTarget.X + math.cos(t) * radius, standY, centerTarget.Z + math.sin(t) * radius)
    if fPos and fSize and #zones > 0 then
        orbitPt = pushPosSafeFromDanger(orbitPt, fPos, fSize, zones)
        orbitPt = Vector3.new(orbitPt.X, standY, orbitPt.Z)
    end

    local prevT = os.clock()
    local stepEnd = prevT + 0.16
    while Active and State.AutoPuffshroom and model.Parent and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < stepEnd do
        local rNow, hNow = getCharParts()
        if not (rNow and hNow) then break end
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local dVec = Vector3.new(orbitPt.X - rNow.Position.X, 0, orbitPt.Z - rNow.Position.Z)
        if dVec.Magnitude > 1.2 then
            local nxt = rNow.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(85 * dt, 4.2))
            State._stepTo(rNow, hNow, Vector3.new(nxt.X, standY, nxt.Z), orbitPt, 4.5)
        else
            State._setWalkAnim(hNow, false)
        end
        RunService.Heartbeat:Wait()
    end
end

-- ============================================================================
-- AUTO BLOOM PETALS (COLOR DRAWER + ORBIT POP + 2S PETAL SWEEP)
-- ============================================================================
State._bloom.getPos = function(bl)
    if not bl or not bl.Parent then return nil end
    if bl:IsA("BasePart") then return bl.Position end
    local pp = bl:FindFirstChild("CorePart") or bl:FindFirstChild("Stem") or bl:FindFirstChild("Pistil") or bl.PrimaryPart or bl:FindFirstChildWhichIsA("BasePart", true)
    if pp then return pp.Position end
    local okP, cf = pcall(function() return bl:GetPivot() end)
    if okP and cf then return cf.Position end
    return nil
end

State._bloom.classifyColor = function(c)
    local bestName, bestDist = nil, 999
    for _, cInfo in ipairs(State._bloomColors) do
        if cInfo.rgb then
            local r = cInfo.rgb
            local d = math.sqrt((c.R - r.R)^2 + (c.G - r.G)^2 + (c.B - r.B)^2)
            if d < bestDist then
                bestDist = d
                bestName = cInfo.name
            end
        end
    end
    return bestName
end

State._bloom.matchesColor = function(bl, targetColor)
    if not targetColor or targetColor == "Any" then return true end
    local lowT = targetColor:lower()
    if bl.Name:lower():find(lowT, 1, true) then return true end
    for _, d in ipairs(bl:GetDescendants()) do
        if d:IsA("BasePart") and (d.Name == "Petal" or d.Name:lower():find("petal")) then
            if State._bloom.classifyColor(d.Color) == targetColor then
                return true
            end
        end
    end
    for _, attr in ipairs({ "Color", "BloomColor", "PetalColor", "MainColor", "Type", "Variety" }) do
        local okA, av = pcall(function() return bl:GetAttribute(attr) end)
        if okA and av ~= nil and tostring(av):lower():find(lowT, 1, true) then
            return true
        end
    end
    for _, d in ipairs(bl:GetDescendants()) do
        if d:IsA("StringValue") and tostring(d.Value):lower():find(lowT, 1, true) then
            return true
        elseif d:IsA("TextLabel") and #d.Text > 0 and d.Text:lower():find(lowT, 1, true) then
            return true
        end
    end
    return false
end

State._bloom.isModeEnabled = function()
    if State._bloom.mode == "field" then
        return State.BloomsOnField and State.AutoFarm and not State.AutoQuest
    elseif State._bloom.mode == "quest" then
        return State.AutoQuest
    end
    return State.AutoBloom
end

State._bloom.getPollen = function(bl)
    if not bl or not bl.Parent then return 0 end
    local sl = bl:FindFirstChild("StatsLabel", true)
    if sl and sl:IsA("TextLabel") and #sl.Text > 0 then
        local curStr = sl.Text:match("([%d,]+)%s*/%s*[%d,]+")
        if curStr then
            return tonumber((curStr:gsub(",", ""))) or 0
        end
    end
    for _, d in ipairs(bl:GetDescendants()) do
        if d:IsA("TextLabel") and #d.Text > 0 then
            local curStr = d.Text:match("([%d,]+)%s*/%s*[%d,]+")
            if curStr then
                return tonumber((curStr:gsub(",", ""))) or 0
            end
        end
    end
    return 0
end

State._bloom.findNearest = function(unlockedBees, targetColor, onlyFieldName, preferMostPollen)
    local candidates = {}
    local hap = workspace:FindFirstChild("Happenings")
    if hap then
        local popFolder = hap:FindFirstChild("PoppablePlants")
        if popFolder then
            for _, sub in ipairs(popFolder:GetChildren()) do
                if sub.Name == "Bloom" or sub:FindFirstChild("Petal") or sub:FindFirstChild("CorePart") then
                    table.insert(candidates, sub)
                end
            end
        end
        for _, ch in ipairs(hap:GetChildren()) do
            local ln = ch.Name:lower()
            if ln:find("bloom", 1, true) then
                for _, sub in ipairs(ch:GetChildren()) do table.insert(candidates, sub) end
            end
        end
    end
    if #candidates == 0 then return nil, nil, nil end

    local bestM, bestF, bestPos = nil, nil, nil
    local bestPollen, bestDist = -1, 999999
    local root = select(1, getCharParts())
    local myPos = root and root.Position or Vector3.zero
    for _, bl in ipairs(candidates) do
        if bl and bl.Parent and (bl:IsA("Model") or bl:IsA("BasePart")) and State._bloom.matchesColor(bl, targetColor) then
            local pos = State._bloom.getPos(bl)
            if pos then
                local fName = getClosestFieldToPos(pos)
                if fName and (not onlyFieldName or fName == onlyFieldName) and getFieldUnlockRequirement(fName) <= unlockedBees then
                    local d = (pos - myPos).Magnitude
                    if preferMostPollen then
                        local pol = State._bloom.getPollen(bl)
                        if pol > bestPollen or (pol == bestPollen and d < bestDist) then
                            bestPollen = pol
                            bestDist = d
                            bestM = bl
                            bestF = fName
                            bestPos = pos
                        end
                    elseif d < bestDist then
                        bestDist = d
                        bestM = bl
                        bestF = fName
                        bestPos = pos
                    end
                end
            end
        end
    end
    return bestM, bestF, bestPos
end

State._bloom.farmTarget = function()
    local b = State._bloom
    local model = b.model
    local fieldName = b.field
    if not (model and model.Parent and fieldName) then return end

    local livePos = b.getPos(model) or b.pos
    if not livePos then return end
    b.pos = livePos
    State.SelectedField = fieldName

    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then
        State.Status = "⏳ Czekam na respawn..."
        task.wait(0.4)
        return
    end

    local fPos, fSize = getFieldBounds(fieldName)
    local standY = (fPos and fSize) and getFieldStandY(fPos, fSize) or livePos.Y
    local zones = getActiveDangerZones()
    local centerTarget = Vector3.new(livePos.X, standY, livePos.Z)
    if fPos and fSize and #zones > 0 then
        centerTarget = pushPosSafeFromDanger(centerTarget, fPos, fSize, zones)
        centerTarget = Vector3.new(centerTarget.X, standY, centerTarget.Z)
    end

    local dist2d = (Vector2.new(root.Position.X - centerTarget.X, root.Position.Z - centerTarget.Z)).Magnitude
    local tagColor = (b.mode == "field") and "Na polu"
        or ((b.mode == "quest") and tostring(b.questColor or "Any") or tostring(State.SelectedBloomColor))
    if dist2d > 15 then
        setCollectorActive(false)
        State.Status = "🌸 Lecę do Blooma (" .. tagColor .. "): " .. tostring(fieldName)
        glideToPos(centerTarget, 155, function()
            return (not Active) or (not b.isModeEnabled()) or State.ForceConvert or BusyWithPlanter or BusyWithQuestAction or (not model.Parent)
        end)
        return
    end

    setCollectorActive(true, hum)
    local pol, cap = getCoreStats()
    State.Status = string.format("🌸 Niszczę Blooma (%s): %s (%s/%s)", tagColor, tostring(fieldName), formatNum(pol), formatNum(cap))

    local t = os.clock() * 4.5
    local radius = 6.0
    local orbitPt = Vector3.new(centerTarget.X + math.cos(t) * radius, standY, centerTarget.Z + math.sin(t) * radius)
    if fPos and fSize and #zones > 0 then
        orbitPt = pushPosSafeFromDanger(orbitPt, fPos, fSize, zones)
        orbitPt = Vector3.new(orbitPt.X, standY, orbitPt.Z)
    end

    local prevT = os.clock()
    local stepEnd = prevT + 0.16
    while Active and b.isModeEnabled() and model.Parent and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < stepEnd do
        local lp = b.getPos(model)
        if lp then b.pos = lp end
        local rNow, hNow = getCharParts()
        if not (rNow and hNow) then break end
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local dVec = Vector3.new(orbitPt.X - rNow.Position.X, 0, orbitPt.Z - rNow.Position.Z)
        if dVec.Magnitude > 1.2 then
            local nxt = rNow.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(95 * dt, 4.4))
            State._stepTo(rNow, hNow, Vector3.new(nxt.X, standY, nxt.Z), orbitPt, 4.6)
        else
            State._setWalkAnim(hNow, false)
        end
        RunService.Heartbeat:Wait()
    end
end

State._bloom.sweepLoop = function()
    local b = State._bloom
    local cPos = b.sweepPos or b.pos
    local fieldName = b.field
    if not (cPos and fieldName) then return end

    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then return end

    local fPos, fSize = getFieldBounds(fieldName)
    local standY = (fPos and fSize) and getFieldStandY(fPos, fSize) or cPos.Y
    local zones = getActiveDangerZones()
    setCollectorActive(true, hum)

    -- 2s ring sweep around destroyed bloom position (radius grows gently 9 -> 15 studs to catch scattered petals)
    local prevT = os.clock()
    local stepEnd = math.min(b.sweepUntil, prevT + 0.16)
    while Active and b.isModeEnabled() and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < stepEnd do
        local rNow, hNow = getCharParts()
        if not (rNow and hNow) then break end
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local progress = math.clamp(1.0 - ((b.sweepUntil - now) / 2.0), 0, 1)
        local sweepR = 9.0 + 6.0 * progress
        local ang = now * 6.8
        local targetPt = Vector3.new(cPos.X + math.cos(ang) * sweepR, standY, cPos.Z + math.sin(ang) * sweepR)
        if fPos and fSize then
            targetPt = Vector3.new(
                math.clamp(targetPt.X, fPos.X - fSize.X * 0.47, fPos.X + fSize.X * 0.47),
                standY,
                math.clamp(targetPt.Z, fPos.Z - fSize.Z * 0.47, fPos.Z + fSize.Z * 0.47)
            )
            if #zones > 0 then
                targetPt = pushPosSafeFromDanger(targetPt, fPos, fSize, zones)
                targetPt = Vector3.new(targetPt.X, standY, targetPt.Z)
            end
        end
        local dVec = Vector3.new(targetPt.X - rNow.Position.X, 0, targetPt.Z - rNow.Position.Z)
        local nxt = (dVec.Magnitude > 0.5)
            and (rNow.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(138 * dt, 4.6)))
            or targetPt
        State._stepTo(rNow, hNow, Vector3.new(nxt.X, standY, nxt.Z), targetPt, 4.7)
        RunService.Heartbeat:Wait()
    end
end

-- ============================================================================
-- AUTO METEOR SHOWER (LOCK 1 CIRCLE -> WAIT FOR HIT -> 2S FAST TOKEN LOOT)
-- ============================================================================
State._meteor.getPos = function(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    if pp then return pp.Position end
    local okP, cf = pcall(function() return obj:GetPivot() end)
    if okP and cf then return cf.Position end
    return nil
end

State._meteor.isCircleAlive = function(obj)
    if not (obj and obj.Parent) then return false end
    if obj:IsA("BasePart") then
        local okT, tr = pcall(function() return obj.Transparency end)
        if okT and tr >= 0.98 then return false end
    end
    return true
end

State._meteor.isMeteorDisk = function(obj, hasMeteorObj)
    if not (obj and obj.Parent and (obj:IsA("BasePart") or obj:IsA("Model"))) then return false end
    local low = obj.Name:lower()
    if low:find("meteordisk", 1, true) or low:find("meteortarget", 1, true) or low:find("meteorwarning", 1, true) or low:find("meteorring", 1, true) then
        return true
    end
    if obj.Name ~= "WarningDisk" then return false end
    if obj:IsA("BasePart") then
        -- Filter out Coconut Crab warning disks (greenish) and pure red hazards
        local c = obj.Color
        local bc = ""
        pcall(function() bc = obj.BrickColor.Name:lower() end)
        if bc:find("green", 1, true) or bc:find("lime", 1, true) then return false end
        if bc:find("violet", 1, true) or bc:find("purple", 1, true) or bc:find("magenta", 1, true)
            or bc:find("indigo", 1, true) or bc:find("lavender", 1, true) or bc:find("plum", 1, true)
            or bc:find("lilac", 1, true) or bc:find("pink", 1, true) or bc:find("eggplant", 1, true)
            or bc:find("royal", 1, true) or bc:find("amethyst", 1, true) then
            return true
        end
        if c.G > c.B + 0.12 and c.G > c.R + 0.08 then return false end
        if c.B > c.G + 0.08 then return true end
        if hasMeteorObj and c.R > c.G + 0.08 then return true end
    end
    return hasMeteorObj == true
end

State._meteor.findCircle = function(unlockedBees)
    local pFolder = workspace:FindFirstChild("Particles")
    local hFolder = workspace:FindFirstChild("Happenings")
    if not (pFolder or hFolder) then return nil, nil, nil end

    local hasMeteorObj = false
    if pFolder then
        for _, ch in ipairs(pFolder:GetChildren()) do
            if ch.Name:lower():find("meteor", 1, true) then
                hasMeteorObj = true
                break
            end
        end
    end
    if not hasMeteorObj and hFolder then
        for _, ch in ipairs(hFolder:GetChildren()) do
            if ch.Name:lower():find("meteor", 1, true) then
                hasMeteorObj = true
                break
            end
        end
    end

    local root = select(1, getCharParts())
    local myPos = root and root.Position or Vector3.zero
    local bestObj, bestField, bestPos, bestDist = nil, nil, nil, 999999

    local nowScan = os.clock()
    if type(State._meteor.ignored) ~= "table" then State._meteor.ignored = {} end
    for k, exp in pairs(State._meteor.ignored) do
        if nowScan >= exp or not k or not k.Parent then
            State._meteor.ignored[k] = nil
        end
    end

    local function scanFolder(folder)
        if not folder then return end
        for _, obj in ipairs(folder:GetChildren()) do
            local isIgnored = State._meteor.ignored[obj] and nowScan < State._meteor.ignored[obj]
            if not isIgnored and State._meteor.isCircleAlive(obj) and State._meteor.isMeteorDisk(obj, hasMeteorObj) then
                local pos = State._meteor.getPos(obj)
                if pos then
                    local fName = getClosestFieldToPos(pos)
                    local fPos, fSize = nil, nil
                    if fName then fPos, fSize = getFieldBounds(fName) end
                    if fName and fPos and fSize and getFieldUnlockRequirement(fName) <= unlockedBees then
                        local onField = (math.abs(pos.X - fPos.X) <= fSize.X * 0.60)
                            and (math.abs(pos.Z - fPos.Z) <= fSize.Z * 0.60)
                        if onField then
                            local d = (pos - myPos).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestObj = obj
                                bestField = fName
                                bestPos = pos
                            end
                        end
                    end
                end
            end
        end
    end

    scanFolder(pFolder)
    if not bestObj then scanFolder(hFolder) end
    return bestObj, bestField, bestPos
end

State._meteor.lootLoop = function()
    local m = State._meteor
    local fieldName = m.field
    local centerPos = m.lootPos or m.targetPos
    if not (fieldName and centerPos) then return end

    local fPos, fSize = getFieldBounds(fieldName)
    local standY = (fPos and fSize) and getFieldStandY(fPos, fSize) or centerPos.Y
    local prevT = os.clock()

    while Active and State.AutoMeteor and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < m.lootUntil do
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        setCollectorActive(true, hum)

        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local rem = math.max(0, m.lootUntil - now)
        local zones = getActiveDangerZones()

        State.MeteorStatus = string.format("☄️ Dropy: %s (%.1fs)", tostring(fieldName), rem)
        State.Status = string.format("☄️ Zbieram dropy z meteora: %s (%.1fs)", tostring(fieldName), rem)

        local tok = select(1, findNearestAnyToken(centerPos, 32, zones))
        if not tok and fPos and fSize then
            tok = select(1, findNearestFieldToken(fPos, fSize, root.Position, zones))
        end

        local dest = nil
        if tok and tok.Parent then
            local tp = tok.Position
            dest = Vector3.new(tp.X, math.clamp(tp.Y + 0.6, standY - 1.5, standY + 4.5), tp.Z)
            if (Vector2.new(root.Position.X - dest.X, root.Position.Z - dest.Z)).Magnitude <= 1.8 then
                State._tokPrio.collectTouch(root, hum, tok, dest, 0.10)
            end
        else
            local ang = now * 6.5
            local rSweep = 10.0
            dest = Vector3.new(centerPos.X + math.cos(ang) * rSweep, standY, centerPos.Z + math.sin(ang) * rSweep)
        end

        if fPos and fSize then
            dest = Vector3.new(
                math.clamp(dest.X, fPos.X - fSize.X * 0.49, fPos.X + fSize.X * 0.49),
                dest.Y,
                math.clamp(dest.Z, fPos.Z - fSize.Z * 0.49, fPos.Z + fSize.Z * 0.49)
            )
            if #zones > 0 then
                dest = pushPosSafeFromDanger(dest, fPos, fSize, zones)
            end
        end

        local dVec = Vector3.new(dest.X - root.Position.X, 0, dest.Z - root.Position.Z)
        if dVec.Magnitude > 0.5 then
            local nxt = root.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(112 * dt, 3.2))
            State._stepTo(root, hum, Vector3.new(nxt.X, dest.Y, nxt.Z), dest, 3.4)
        end
        RunService.Heartbeat:Wait()
    end
    State._setWalkAnim(nil, false)
end

State._meteor.step = function()
    local m = State._meteor
    local target = m.target
    local fieldName = m.field
    if not (target and fieldName) then return end

    if not m.isCircleAlive(target) then
        m.target = nil
        m.hits = m.hits + 1
        m.lootPos = m.targetPos
        m.lootUntil = os.clock() + 2.0
        m.lootLoop()
        return
    end

    if (os.clock() - m.waitStart) >= 16.0 then
        if m.ignored then m.ignored[target] = os.clock() + 45.0 end
        m.target = nil
        m.busy = false
        return
    end

    local livePos = m.getPos(target) or m.targetPos
    if not livePos then return end
    m.targetPos = livePos
    State.SelectedField = fieldName

    local fPos, fSize = getFieldBounds(fieldName)
    local standY = (fPos and fSize) and getFieldStandY(fPos, fSize) or livePos.Y
    local standPos = Vector3.new(livePos.X, standY, livePos.Z)

    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then
        State.Status = "⏳ Czekam na respawn..."
        task.wait(0.35)
        return
    end

    local dist2d = (Vector2.new(root.Position.X - standPos.X, root.Position.Z - standPos.Z)).Magnitude
    if dist2d > 4.5 then
        setCollectorActive(false)
        State.MeteorStatus = "☄️ Lecę w okrąg: " .. tostring(fieldName)
        State.Status = "☄️ Lecę do okręgu meteora: " .. tostring(fieldName)
        glideToPos(standPos, 160, function()
            return (not Active) or (not State.AutoMeteor) or State.ForceConvert or BusyWithPlanter or BusyWithQuestAction or (not m.isCircleAlive(target))
        end)
        if not m.isCircleAlive(target) then
            m.target = nil
            m.hits = m.hits + 1
            m.lootPos = m.targetPos
            m.lootUntil = os.clock() + 2.0
            m.lootLoop()
        end
        return
    end

    -- Inside the locked circle: stand still until the meteor hits!
    setCollectorActive(true, hum)
    State._setPlatformStand(hum, false)
    State._setWalkAnim(hum, false)
    zeroVel(root)
    local waited = 0
    while Active and State.AutoMeteor and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction do
        if not m.isCircleAlive(target) then
            m.target = nil
            m.hits = m.hits + 1
            m.lootPos = m.targetPos
            m.lootUntil = os.clock() + 2.0
            m.lootLoop()
            return
        end
        if (os.clock() - m.waitStart) >= 16.0 then
            if m.ignored then m.ignored[target] = os.clock() + 45.0 end
            m.target = nil
            m.busy = false
            return
        end
        local lp = m.getPos(target)
        if lp then
            m.targetPos = lp
            standPos = Vector3.new(lp.X, standY, lp.Z)
        end
        root, hum = getCharParts()
        if root and (Vector2.new(root.Position.X - standPos.X, root.Position.Z - standPos.Z)).Magnitude > 5.0 then
            State._stepTo(root, hum, standPos, standPos, 4.8)
        elseif root then
            zeroVel(root)
        end
        waited = os.clock() - m.waitStart
        State.MeteorStatus = string.format("☄️ Czekam: %s (%.1fs | #%d)", tostring(fieldName), waited, m.hits)
        State.Status = string.format("☄️ Stoję w okręgu (%s) — czekam na meteor (%.1fs)", tostring(fieldName), waited)
        task.wait(0.08)
    end
end

-- ============================================================================
-- AUTO FIELD BOOSTER + BERRY DISPENSERS (2-IN-1 + LIVE COOLDOWNS)
-- ============================================================================
State._booster.getSelectedNames = function()
    local sel = State.SelectedBooster or "Wszystkie Boostery"
    local list = {}
    if sel == "Wszystkie Boostery" then
        list = { "Field Booster", "Red Field Booster", "Blue Field Booster" }
    else
        local found = false
        for _, opt in ipairs(State._booster.options) do
            if opt.toy and opt.name == sel then
                list = { opt.toy }
                found = true
                break
            end
        end
        if not found then
            list = { "Field Booster", "Red Field Booster", "Blue Field Booster" }
        end
    end
    -- 2-in-1: always include Blueberry, Strawberry & Glue Dispensers
    table.insert(list, "Blueberry Dispenser")
    table.insert(list, "Strawberry Dispenser")
    table.insert(list, "Glue Dispenser")
    return list
end

State._booster.getCooldownRem = function(toyName, stats)
    local b = State._booster
    local now = os.clock()
    local remRetry = (b.retryAt[toyName] and math.max(0, b.retryAt[toyName] - now)) or 0

    local toys = workspace:FindFirstChild("Toys")
    local toy = toys and toys:FindFirstChild(toyName)
    if not toy then
        return math.max(remRetry, 60)
    end

    local cdObj = toy:FindFirstChild("Cooldown")
    local defaultCd = (toyName == "Gingerbread House") and 7200 or 3600
    local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or defaultCd
    local remSrv = 0
    if stats and type(stats.ToyTimes) == "table" and stats.ToyTimes[toyName] then
        local lastUse = tonumber(stats.ToyTimes[toyName]) or 0
        if lastUse > 0 then
            remSrv = math.max(0, cdSec - (workspace:GetServerTimeNow() - lastUse))
        end
    end
    return math.max(remRetry, remSrv)
end

State._booster.getPadPos = function(toy)
    if not toy then return nil end
    local plat = toy:FindFirstChild("Platform", true)
    local circle = plat and plat:FindFirstChild("Circle", true)
    if circle and circle:IsA("BasePart") then return circle.Position end
    if plat and plat:IsA("BasePart") then return plat.Position end
    local pad = toy:FindFirstChild("Pad", true)
    if pad and pad:IsA("BasePart") then return pad.Position end
    local okP, cf = pcall(function() return toy:GetPivot() end)
    if okP and cf and cf.Position.Magnitude > 5 then return cf.Position end
    local bp = toy:FindFirstChildWhichIsA("BasePart", true)
    if bp then return bp.Position end
    return nil
end

State._booster.getReadyAndMinCd = function(stats)
    local names = State._booster.getSelectedNames()
    local ready = {}
    local minCd = 999999
    for _, nm in ipairs(names) do
        local rem = State._booster.getCooldownRem(nm, stats)
        if rem <= 0 then
            table.insert(ready, nm)
        elseif rem < minCd then
            minCd = rem
        end
    end
    return ready, (minCd < 999999 and minCd or 0)
end

State._booster.formatCd = function(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local m = math.floor(sec / 60)
    local s = sec % 60
    return string.format("%dm %02ds", m, s)
end

State._booster.run = function()
    local b = State._booster
    if b.busy or not State.AutoBooster then return false end

    local stats = fetchPlayerStatsSafe(false)
    if not stats then return false end

    local readyList, minCd = b.getReadyAndMinCd(stats)
    if #readyList == 0 then
        State.BoosterStatus = string.format("CD: %s (#%d)", b.formatCd(minCd), b.used)
        return false
    end

    local toys = workspace:FindFirstChild("Toys")
    if not toys then return false end

    b.busy = true
    BusyWithQuestAction = true
    setCollectorActive(false)
    local prevField = State.SelectedField
    local anyUsed = false

    local okRun, errRun = pcall(function()
        for _, toyName in ipairs(readyList) do
            if not (Active and State.AutoBooster) or State.ForceConvert or BusyWithPlanter then
                break
            end
            local toy = toys:FindFirstChild(toyName)
            local padPos = b.getPadPos(toy)
            if toy and padPos then
                local cdObj = toy:FindFirstChild("Cooldown")
                local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 3600
                local lastBefore = (stats.ToyTimes and tonumber(stats.ToyTimes[toyName])) or 0

                State.BoosterStatus = "⚡ Lecę: " .. toyName
                State.Status = "⚡ Lecę użyć " .. toyName .. "..."

                local okMove = glideToPos(padPos, 138, function()
                    return (not Active) or (not State.AutoBooster) or State.ForceConvert or BusyWithPlanter
                end)
                if not okMove then
                    break
                end

                local root, hum = getCharParts()
                if root then
                    State._setPlatformStand(hum, false)
                    State._setWalkAnim(hum, false)
                    zeroVel(root)
                end
                task.wait(0.32)

                -- Check ActivateButton for live server cooldown / E prompt
                local vis, abTxt, ab = getActivateButtonText()
                local lowAb = tostring(abTxt or ""):lower()
                if vis and (lowAb:find("wait", 1, true) or lowAb:find("cooldown", 1, true) or lowAb:find("ready in", 1, true)) then
                    local mm, ss = lowAb:match("(%d+):(%d+)")
                    local onlyM = lowAb:match("(%d+)%s*m")
                    local cdWait = (mm and ss) and (tonumber(mm) * 60 + tonumber(ss) + 3) or (onlyM and (tonumber(onlyM) * 60 + 5)) or 180
                    b.retryAt[toyName] = os.clock() + cdWait
                else
                    -- Trigger via E / ActivateButton first, then fallback to ToyEvent if ToyTimes didn't update
                    if VirtualInputMgr then
                        pcall(function()
                            VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.07)
                            VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    elseif vis and ab then
                        clickButtonSafe(ab)
                    end
                    task.wait(0.45)

                    local stMid = fetchPlayerStatsSafe(true)
                    local lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastBefore
                    if lastMid <= lastBefore and ToyEventEv then
                        pcall(function() ToyEventEv:FireServer(toyName) end)
                        task.wait(0.45)
                        stMid = fetchPlayerStatsSafe(true)
                        lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastMid
                    end

                    if stMid then stats = stMid end
                    if lastMid > lastBefore or (workspace:GetServerTimeNow() - lastMid) < cdSec then
                        b.used = b.used + 1
                        b.retryAt[toyName] = nil
                        anyUsed = true
                        State.BoosterStatus = string.format("✅ %s (#%d)", toyName:gsub(" Field Booster", ""):gsub(" Dispenser", ""), b.used)
                        State.Status = "⚡ Użyto " .. toyName .. "!"
                        task.wait(0.85)
                    else
                        -- Locked (e.g. missing 25🐝 or Red/Blue HQ bees) -> back off 3 min so it won't loop
                        b.retryAt[toyName] = os.clock() + 180.0
                        State.BoosterStatus = "⏳ Niedostępny: " .. toyName:gsub(" Field Booster", ""):gsub(" Dispenser", "")
                    end
                end
            else
                b.retryAt[toyName] = os.clock() + 120.0
            end
        end
    end)

    if not okRun then
        warn("[BSS Booster err]:", errRun)
    end

    setCharNoclip(false)
    setCollectorActive(false)
    State.SelectedField = prevField
    BusyWithQuestAction = false
    b.busy = false
    State._sprinkler.lastField = nil

    local stEnd = fetchPlayerStatsSafe(false)
    local rLeft, cLeft = b.getReadyAndMinCd(stEnd)
    if #rLeft == 0 then
        State.BoosterStatus = string.format("CD: %s (#%d)", b.formatCd(cLeft), b.used)
    end
    return anyUsed
end

-- ============================================================================
-- AUTO MEMORY MATCH (5M NIGHT & 25M EXTREME — FULL MEMORY + STAR JELLY PRIO)
-- ============================================================================
State._memory.getPriority = function(tileType)
    local low = tostring(tileType or ""):lower():gsub("[%s_%-]", "")
    if low:find("starjelly", 1, true) then return 1 end
    if low:find("startreat", 1, true) or low:find("nightbell", 1, true) or low:find("supersmoothie", 1, true) then return 2 end
    if low:find("purplepotion", 1, true) or low:find("magicbean", 1, true) or low:find("glitter", 1, true) or low:find("stinger", 1, true) then return 3 end
    if low:find("oil", 1, true) or low:find("enzymes", 1, true) or low:find("glue", 1, true) or low:find("extract", 1, true) then return 4 end
    if low:find("mooncharm", 1, true) or low:find("royaljelly", 1, true) or low:find("ticket", 1, true) or low:find("tropical", 1, true) or low:find("micro", 1, true) then return 5 end
    return 50
end

State._memory.isNightNow = function()
    local lt = game:GetService("Lighting")
    local ct = lt and lt.ClockTime or 12
    return (ct >= 17.9 or ct <= 6.2)
end

State._memory.getReadyAndMinCd = function(stats)
    local mm = State._memory
    local now = os.clock()
    local unlocked = getUnlockedBeeCount(stats)
    local _, _, hon = getCoreStats()
    local toys = workspace:FindFirstChild("Toys")
    local ready = {}
    local minCd = 999999
    local blockedReason = nil

    for _, tgt in ipairs(mm.targets) do
        local remRetry = (mm.retryAt[tgt.name] and math.max(0, mm.retryAt[tgt.name] - now)) or 0
        local toy = toys and toys:FindFirstChild(tgt.name)
        local rem = remRetry
        if toy then
            local cdObj = toy:FindFirstChild("Cooldown")
            local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 28800
            if stats and type(stats.ToyTimes) == "table" and stats.ToyTimes[tgt.name] then
                local lastUse = tonumber(stats.ToyTimes[tgt.name]) or 0
                if lastUse > 0 then
                    rem = math.max(rem, math.max(0, cdSec - (workspace:GetServerTimeNow() - lastUse)))
                end
            end
        else
            rem = math.max(rem, 120)
        end

        if unlocked < tgt.minBees then
            if not blockedReason then blockedReason = string.format("%d🐝", tgt.minBees) end
        elseif hon < tgt.cost then
            if not blockedReason then blockedReason = "Mało miodu" end
        elseif rem <= 0 and toy then
            table.insert(ready, tgt)
        elseif rem < minCd then
            minCd = rem
        end
    end
    return ready, (minCd < 999999 and minCd or 0), blockedReason
end

State._memory.findActiveFrame = function(ml)
    if not ml then return nil end
    local best, bestScore = nil, -1
    for i, d in ipairs(ml:GetDescendants()) do
        if d.Name == "MemoryMatchFrame" and d:IsA("GuiObject") then
            local slotCount = 0
            for _, c in ipairs(d:GetDescendants()) do
                if c.Name == "MemoryMatchGuiSlot" and c:IsA("GuiObject") then
                    slotCount = slotCount + 1
                end
            end
            local visBonus = d.Visible and 100000 or 0
            local score = visBonus + slotCount * 100 + i
            if score >= bestScore then
                bestScore = score
                best = d
            end
        end
    end
    return best
end

State._memory.collectGridSlots = function(frame)
    if not frame then return {} end
    local list = {}
    local seenSlot = {}
    local function getTileButton(slot)
        local innerTile = slot:FindFirstChild("GuiTile", true)
        if innerTile then
            for _, d in ipairs(innerTile:GetDescendants()) do
                if d:IsA("GuiButton") and d.Name == "ObjButton" and d.Visible then
                    return d
                end
            end
            for _, d in ipairs(innerTile:GetDescendants()) do
                if d:IsA("GuiButton") and d.Visible then
                    return d
                end
            end
        end
        for _, d in ipairs(slot:GetDescendants()) do
            if d:IsA("GuiButton") and d.Name == "ObjButton" and d.Visible then
                return d
            end
        end
        for _, d in ipairs(slot:GetDescendants()) do
            if d:IsA("GuiButton") then
                return d
            end
        end
        return nil
    end
    for _, slot in ipairs(frame:GetDescendants()) do
        if slot:IsA("GuiObject") and slot.Name == "MemoryMatchGuiSlot" and not seenSlot[slot] then
            seenSlot[slot] = true
            local btn = getTileButton(slot)
            if btn then
                table.insert(list, {
                    slot = slot,
                    btn = btn,
                    x = slot.AbsolutePosition.X,
                    y = slot.AbsolutePosition.Y,
                })
            end
        end
    end
    table.sort(list, function(a, b)
        if math.abs(a.y - b.y) > 8 then return a.y < b.y end
        return a.x < b.x
    end)
    return list
end

State._memory.solveOpenBoard = function(tgtShort)
    local mm = State._memory
    local sg = PG and PG:FindFirstChild("ScreenGui")
    local ml = sg and sg:FindFirstChild("MinigameLayer")
    local frame = mm.findActiveFrame(ml)
    if not (ml and ml.Visible and frame) then return 0 end

    -- Wait for TweenPosition (0.5s) + InitBadgeChances (~1.5s) so Grid.InputActive becomes true
    State.MemoryStatus = "🧠 Czekam na start..."
    local slots = {}
    local readyEnd = os.clock() + 5.0
    while Active and State.AutoMemoryMatch and ml.Visible and frame.Parent and os.clock() < readyEnd do
        frame = mm.findActiveFrame(ml) or frame
        slots = mm.collectGridSlots(frame)
        if #slots >= 4 then
            break
        end
        task.wait(0.15)
    end
    local isNightBoard = tostring(tgtShort or ""):lower():find("night", 1, true) ~= nil
    task.wait(isNightBoard and 2.8 or 2.1)
    frame = mm.findActiveFrame(ml) or frame
    if not (ml.Visible and frame and frame.Parent) then return 0 end
    slots = mm.collectGridSlots(frame)
    if #slots < 4 then return 0 end

    -- Temporarily hide our overlay GUI while clicking board tiles so VIM clicks never hit our window
    local wasGuiEnabled = MainGuiRef and MainGuiRef.Enabled
    if MainGuiRef then pcall(function() MainGuiRef.Enabled = false end) end

    local evFolder = ReplicatedStorage:FindFirstChild("Events")
    local mmEv = evFolder and evFolder:FindFirstChild("MemoryMatchEvent")
    local lastReveal = nil
    local revConn = nil
    if mmEv and mmEv:IsA("RemoteEvent") then
        revConn = mmEv.OnClientEvent:Connect(function(pkt)
            if type(pkt) == "table" and pkt.Action == "RevealTile" then
                lastReveal = {
                    idx = tonumber(pkt.TileIndex),
                    kind = tostring(pkt.TileType or ""),
                    at = os.clock(),
                }
            end
        end)
    end

    local known = {}
    local tried = {}
    local matched = {}
    local pairsFound = 0
    local totalReveals = 0
    local nextCursor = 1

    local function isBoardAlive()
        return Active and State.AutoMemoryMatch and ml.Visible and frame.Parent ~= nil
    end

    local function waitForReveal(idx, t0, timeoutSec)
        local waitEnd = t0 + timeoutSec
        while isBoardAlive() and os.clock() < waitEnd do
            if lastReveal and lastReveal.at >= t0 and lastReveal.kind ~= "" then
                known[idx] = lastReveal.kind
                totalReveals = totalReveals + 1
                return lastReveal.kind
            end
            task.wait(0.05)
        end
        return nil
    end

    local function hoverAndClick(btn, useVimFallback)
        if not (btn and btn.Parent) then return end
        if VirtualInputMgr then
            local cx, cy = getGuiClickCenter(btn, true)
            if cx > 0 and cy > 0 then
                pcall(function() VirtualInputMgr:SendMouseMoveEvent(cx, cy, game) end)
            end
        end
        if type(firesignal) == "function" then
            pcall(firesignal, btn.MouseEnter)
            pcall(firesignal, btn.MouseButton1Down)
            pcall(firesignal, btn.MouseButton1Click)
            pcall(firesignal, btn.MouseButton1Up)
            pcall(firesignal, btn.Activated)
        elseif useVimFallback then
            clickButtonVim(btn, true)
        end
    end

    local function revealSlot(idx)
        local entry = slots[idx]
        if not (entry and entry.btn and entry.btn.Parent) then return nil end
        local alreadyKnown = known[idx]
        local t0 = os.clock()
        lastReveal = nil

        hoverAndClick(entry.btn, true)
        if alreadyKnown then
            tried[idx] = true
            task.wait(0.32)
            return alreadyKnown
        end

        local got = waitForReveal(idx, t0, 0.85)
        if not got and isBoardAlive() then
            clickButtonVim(entry.btn, true)
            got = waitForReveal(idx, t0, 1.15)
        end
        if not got and isBoardAlive() then
            clickButtonVim(entry.btn, false)
            got = waitForReveal(idx, t0, 0.95)
        end
        tried[idx] = true
        return got or known[idx]
    end

    local function pickBestKnownPair()
        local bestA, bestB, bestPrio = nil, nil, 999
        for a = 1, #slots - 1 do
            if not matched[a] and known[a] and slots[a].btn.Visible then
                for b = a + 1, #slots do
                    if not matched[b] and known[b] == known[a] and slots[b].btn.Visible then
                        local pr = mm.getPriority(known[a])
                        if pr < bestPrio then
                            bestPrio = pr
                            bestA = a
                            bestB = b
                        end
                    end
                end
            end
        end
        return bestA, bestB
    end

    -- Strictly advance cursor 1,2 -> 3,4 -> 5,6 ... never re-pick slot 1 after it was already tried!
    local function pickNextUntried(excludeIdx)
        for i = nextCursor, #slots do
            if i ~= excludeIdx and not matched[i] and not tried[i] and slots[i].btn and slots[i].btn.Visible then
                nextCursor = i + 1
                return i
            end
        end
        for i = 1, #slots do
            if i ~= excludeIdx and not matched[i] and not tried[i] and slots[i].btn and slots[i].btn.Visible then
                return i
            end
        end
        for i = 1, #slots do
            if i ~= excludeIdx and not matched[i] and slots[i].btn and slots[i].btn.Visible then
                return i
            end
        end
        return nil
    end

    local okSolve = pcall(function()
        local retriedInit = false
        for turn = 1, 20 do
            if not isBoardAlive() then break end
            State.MemoryStatus = string.format("🧠 %s (%d par)", tgtShort, pairsFound)
            State.Status = string.format("🧠 Memory Match (%s) — tura %d | par: %d", tgtShort, turn, pairsFound)

            local ka, kb = pickBestKnownPair()
            if ka and kb then
                revealSlot(ka)
                task.wait(0.28)
                if isBoardAlive() then
                    revealSlot(kb)
                end
                matched[ka] = true
                matched[kb] = true
                pairsFound = pairsFound + 1
                task.wait(1.15)
            else
                local a = pickNextUntried(nil)
                if not a then break end
                local typeA = revealSlot(a)
                if not isBoardAlive() then break end

                -- If first click got no RevealTile at all (board still animating InitBadgeChances), wait once and retry from slot 1
                if turn == 1 and not retriedInit and (not typeA or typeA == "") then
                    retriedInit = true
                    tried[a] = nil
                    nextCursor = 1
                    task.wait(1.0)
                    slots = mm.collectGridSlots(frame)
                    typeA = revealSlot(1)
                    if not isBoardAlive() then break end
                end

                local twinB = nil
                if typeA and typeA ~= "" then
                    for b = 1, #slots do
                        if b ~= a and not matched[b] and known[b] == typeA and slots[b].btn and slots[b].btn.Visible then
                            twinB = b
                            break
                        end
                    end
                end

                if twinB then
                    task.wait(0.28)
                    revealSlot(twinB)
                    matched[a] = true
                    matched[twinB] = true
                    pairsFound = pairsFound + 1
                    task.wait(1.15)
                else
                    local b = pickNextUntried(a)
                    if not b then break end
                    task.wait(0.28)
                    local typeB = revealSlot(b)
                    if typeA and typeB and typeA == typeB then
                        matched[a] = true
                        matched[b] = true
                        pairsFound = pairsFound + 1
                        task.wait(1.15)
                    else
                        task.wait(0.90)
                    end
                end
            end
        end
    end)
    if MainGuiRef and wasGuiEnabled ~= nil then
        pcall(function() MainGuiRef.Enabled = wasGuiEnabled end)
    end
    if revConn then pcall(function() revConn:Disconnect() end) end
    if not okSolve then warn("[BSS Memory err]") end
    -- Wait briefly for MinigameLayer to close cleanly after final chance
    local closeWait = os.clock() + 3.0
    while Active and ml.Visible and os.clock() < closeWait do
        task.wait(0.15)
    end
    return pairsFound, totalReveals, #slots
end

State._memory.run = function()
    local mm = State._memory
    if mm.busy or not State.AutoMemoryMatch then return false end

    local stats = fetchPlayerStatsSafe(false)
    if not stats then return false end

    local readyList, minCd, blockedReason = mm.getReadyAndMinCd(stats)
    if #readyList == 0 then
        if minCd > 0 then
            State.MemoryStatus = string.format("CD: %s (#%d)", State._booster.formatCd(minCd), mm.played)
        elseif blockedReason then
            State.MemoryStatus = string.format("%s (#%d)", blockedReason, mm.played)
        end
        return false
    end

    local toys = workspace:FindFirstChild("Toys")
    if not toys then return false end

    mm.busy = true
    BusyWithQuestAction = true
    setCollectorActive(false)
    local prevField = State.SelectedField
    local anyPlayed = false

    local okRun, errRun = pcall(function()
        for _, tgt in ipairs(readyList) do
            if not (Active and State.AutoMemoryMatch) or State.ForceConvert or BusyWithPlanter then
                break
            end
            local toy = toys:FindFirstChild(tgt.name)
            local padPos = State._booster.getPadPos(toy)
            if toy and padPos then
                State.MemoryStatus = "🧠 Lecę: " .. tgt.short
                State.Status = "🧠 Lecę na " .. tgt.name .. "..."

                local okMove = glideToPos(padPos, 140, function()
                    return (not Active) or (not State.AutoMemoryMatch) or State.ForceConvert or BusyWithPlanter
                end)
                if not okMove then
                    mm.retryAt[tgt.name] = os.clock() + 10.0
                    State.MemoryStatus = "⏳ Przerwano lot: " .. tgt.short
                    break
                end

                local root, hum = getCharParts()
                if root then
                    State._setPlatformStand(hum, false)
                    State._setWalkAnim(hum, false)
                    zeroVel(root)
                end
                task.wait(0.35)

                local vis, abTxt, ab = getActivateButtonText()
                local lowAb = tostring(abTxt or ""):lower()
                if vis and (lowAb:find("wait", 1, true) or lowAb:find("cooldown", 1, true) or lowAb:find("ready in", 1, true) or (lowAb:find("night", 1, true) and lowAb:find("only", 1, true))) then
                    local mmVal, ssVal = lowAb:match("(%d+):(%d+)")
                    local onlyM = lowAb:match("(%d+)%s*m")
                    local cdWait = (mmVal and ssVal) and (tonumber(mmVal) * 60 + tonumber(ssVal) + 3) or (onlyM and (tonumber(onlyM) * 60 + 5)) or 180
                    mm.retryAt[tgt.name] = os.clock() + cdWait
                    State.MemoryStatus = string.format("CD: %s (#%d)", State._booster.formatCd(cdWait), mm.played)
                else
                    if VirtualInputMgr then
                        pcall(function()
                            VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.07)
                            VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    elseif vis and ab then
                        clickButtonSafe(ab)
                    end

                    local sg = PG and PG:FindFirstChild("ScreenGui")
                    local ml = sg and sg:FindFirstChild("MinigameLayer")
                    local openEnd = os.clock() + 2.2
                    while Active and os.clock() < openEnd do
                        if ml and ml.Visible and mm.findActiveFrame(ml) then break end
                        task.wait(0.1)
                    end
                    if not (ml and ml.Visible) and ToyEventEv then
                        pcall(function() ToyEventEv:FireServer(tgt.name) end)
                        local openEnd2 = os.clock() + 1.8
                        while Active and os.clock() < openEnd2 do
                            if ml and ml.Visible and mm.findActiveFrame(ml) then break end
                            task.wait(0.1)
                        end
                    end

                    if ml and ml.Visible and mm.findActiveFrame(ml) then
                        local found, reveals, slotCnt = mm.solveOpenBoard(tgt.short)
                        mm.played = mm.played + 1
                        mm.retryAt[tgt.name] = nil
                        anyPlayed = true
                        if (reveals or 0) == 0 then
                            State.MemoryStatus = string.format("⚠️ %s (0 rev/%d slot)", tgt.short, slotCnt or 0)
                        else
                            State.MemoryStatus = string.format("✅ %s (%d par)", tgt.short, found)
                        end
                        task.wait(0.6)
                    else
                        mm.retryAt[tgt.name] = os.clock() + 180.0
                        State.MemoryStatus = "⏳ Niedostępny: " .. tgt.short
                    end
                end
            else
                mm.retryAt[tgt.name] = os.clock() + 120.0
            end
        end
    end)

    if not okRun then warn("[BSS MemoryRun err]:", errRun) end

    setCharNoclip(false)
    setCollectorActive(false)
    State.SelectedField = prevField
    BusyWithQuestAction = false
    mm.busy = false
    State._sprinkler.lastField = nil
    return anyPlayed
end

-- ============================================================================
-- AUTO BEESMAS (CLAIM UNLOCKED REWARDS + 10s TOKEN SWEEP FOR TOKEN DROPPERS)
-- ============================================================================
State._beesmas.isUnlocked = function(toy)
    if not toy then return false end
    local before = toy:FindFirstChild("ModelBefore")
    local after = toy:FindFirstChild("ModelAfter")
    if before and not after then
        return false
    end
    return true
end

State._beesmas.getCooldownRem = function(toyName, stats)
    local bm = State._beesmas
    local now = os.clock()
    local remRetry = (bm.retryAt[toyName] and math.max(0, bm.retryAt[toyName] - now)) or 0
    local toys = workspace:FindFirstChild("Toys")
    local toy = toys and toys:FindFirstChild(toyName)
    if not toy or not bm.isUnlocked(toy) then
        return math.max(remRetry, 180)
    end
    local cdObj = toy:FindFirstChild("Cooldown")
    local defaultCd = (toyName == "Gingerbread House") and 7200 or 3600
    local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or defaultCd
    local remSrv = 0
    if stats and type(stats.ToyTimes) == "table" and stats.ToyTimes[toyName] then
        local lastUse = tonumber(stats.ToyTimes[toyName]) or 0
        if lastUse > 0 then
            remSrv = math.max(0, cdSec - (workspace:GetServerTimeNow() - lastUse))
        end
    end
    return math.max(remRetry, remSrv)
end

State._beesmas.getReadyAndMinCd = function(stats)
    local bm = State._beesmas
    local ready = {}
    local minCd = 999999
    local selCount = 0
    for _, item in ipairs(bm.items) do
        if State.BeesmasSelected[item.name] then
            selCount = selCount + 1
            local rem = bm.getCooldownRem(item.name, stats)
            if rem <= 0 then
                table.insert(ready, item)
            elseif rem < minCd then
                minCd = rem
            end
        end
    end
    return ready, (minCd < 999999 and minCd or 0), selCount
end

State._beesmas.collectNear = function(centerPos, durationSec)
    if not centerPos then return end
    local dur = durationSec or 20.0
    -- Wait briefly for physical tokens to pop out around the Beesmas machine
    local waitEnd = os.clock() + 0.65
    while Active and State.AutoBeesmas and not State.ForceConvert and os.clock() < waitEnd do
        RunService.Heartbeat:Wait()
    end

    local endT = os.clock() + dur
    local prevT = os.clock()
    local zones = getActiveDangerZones()
    local lastZoneScan = prevT
    local tok = nil
    while Active and State.AutoBeesmas and not State.ForceConvert and os.clock() < endT do
        local now = os.clock()
        if (now - lastZoneScan) >= 0.15 then
            lastZoneScan = now
            zones = getActiveDangerZones()
        end
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        if not tok or not tok.Parent or tok.Transparency >= 0.88 or RecentlyTouchedTokens[tok] then
            tok = select(1, findNearestAnyToken(centerPos, 38, zones))
        end
        if tok and tok.Parent then
            local tp = tok.Position
            local dest = Vector3.new(tp.X, tp.Y + 1.8, tp.Z)
            local cur = root.Position
            local flatDist = math.sqrt((dest.X - cur.X)^2 + (dest.Z - cur.Z)^2)
            if flatDist <= 3.2 then
                State._tokPrio.collectTouch(root, hum, tok, dest)
                tok = nil
            else
                local dt = math.min(now - prevT, 0.033)
                prevT = now
                local diff = dest - cur
                local step = math.min(148 * dt, 4.8)
                local nextPos = (diff.Magnitude <= step) and dest or (cur + diff.Unit * step)
                nextPos = pushPosSafeFromDanger(nextPos, nil, nil, zones)
                State._stepTo(root, hum, nextPos, dest, 4.8)
            end
        else
            State._setWalkAnim(hum, false)
            prevT = now
        end
        RunService.Heartbeat:Wait()
    end
    local _, humEnd = getCharParts()
    State._setWalkAnim(humEnd, false)
end

State._beesmas.run = function()
    local bm = State._beesmas
    if bm.busy or not State.AutoBeesmas then return false end

    local stats = fetchPlayerStatsSafe(false)
    if not stats then return false end

    local readyList, minCd, selCount = bm.getReadyAndMinCd(stats)
    if selCount == 0 then
        State.BeesmasStatus = "Brak zaznaczonych"
        return false
    end
    if #readyList == 0 then
        State.BeesmasStatus = string.format("CD: %s (#%d)", State._booster.formatCd(minCd), bm.used)
        return false
    end

    local toys = workspace:FindFirstChild("Toys")
    if not toys then return false end

    bm.busy = true
    BusyWithQuestAction = true
    setCollectorActive(false)
    local prevField = State.SelectedField
    local anyUsed = false

    local okRun, errRun = pcall(function()
        for _, item in ipairs(readyList) do
            if not (Active and State.AutoBeesmas) or State.ForceConvert or BusyWithPlanter then
                break
            end
            local toyName = item.name
            local toy = toys:FindFirstChild(toyName)
            local padPos = State._booster.getPadPos(toy)
            if toy and bm.isUnlocked(toy) and padPos then
                local cdObj = toy:FindFirstChild("Cooldown")
                local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 3600
                local lastBefore = (stats.ToyTimes and tonumber(stats.ToyTimes[toyName])) or 0

                State.BeesmasStatus = "🎄 Lecę: " .. toyName
                State.Status = "🎄 Lecę odebrać " .. toyName .. "..."

                local okMove = glideToPos(padPos, 138, function()
                    return (not Active) or (not State.AutoBeesmas) or State.ForceConvert or BusyWithPlanter
                end)
                if not okMove then
                    break
                end

                local root, hum = getCharParts()
                if root then
                    State._setPlatformStand(hum, false)
                    State._setWalkAnim(hum, false)
                    zeroVel(root)
                end
                task.wait(0.32)

                local vis, abTxt, ab = getActivateButtonText()
                local lowAb = tostring(abTxt or ""):lower()
                local isOnCd = vis and (
                    lowAb:find("wait", 1, true)
                    or lowAb:find("cooldown", 1, true)
                    or lowAb:find("ready in", 1, true)
                    or lowAb:find("play", 1, true)
                    or lowAb:find("next", 1, true)
                    or lowAb:find("more", 1, true)
                    or lowAb:find(":", 1, true)
                )
                if isOnCd then
                    local hh, mm, ss = lowAb:match("(%d+):(%d+):(%d+)")
                    local m2, s2 = lowAb:match("(%d+):(%d+)")
                    local onlyH = lowAb:match("(%d+)%s*h")
                    local onlyM = lowAb:match("(%d+)%s*m")
                    local cdWait = (toyName == "Gingerbread House") and 1800 or 300
                    if hh and mm and ss then
                        cdWait = tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss) + 5
                    elseif m2 and s2 then
                        cdWait = tonumber(m2) * 60 + tonumber(s2) + 5
                    elseif onlyH then
                        cdWait = tonumber(onlyH) * 3600 + (tonumber(onlyM) or 0) * 60 + 5
                    elseif onlyM then
                        cdWait = tonumber(onlyM) * 60 + 5
                    end
                    bm.retryAt[toyName] = os.clock() + cdWait
                    State.BeesmasStatus = string.format("CD %s: %s", toyName:sub(1, 10), State._specSprout.formatCd(cdWait))
                else
                    if VirtualInputMgr then
                        pcall(function()
                            VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                            task.wait(0.07)
                            VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
                        end)
                    elseif vis and ab then
                        clickButtonSafe(ab)
                    end
                    task.wait(0.45)

                    local stMid = fetchPlayerStatsSafe(true)
                    local lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastBefore
                    if lastMid <= lastBefore and ToyEventEv then
                        pcall(function() ToyEventEv:FireServer(toyName) end)
                        task.wait(0.45)
                        stMid = fetchPlayerStatsSafe(true)
                        lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastMid
                    end

                    if stMid then stats = stMid end
                    if lastMid > lastBefore or (workspace:GetServerTimeNow() - lastMid) < cdSec then
                        bm.used = bm.used + 1
                        bm.retryAt[toyName] = nil
                        anyUsed = true
                        if item.dropsTokens then
                            State.BeesmasStatus = "🎁 Zbieram tokeny: " .. toyName
                            State.Status = "🎁 " .. toyName .. ": zbieram tokeny (20s)..."
                            bm.collectNear(padPos, 20.0)
                        else
                            task.wait(0.35)
                        end
                        State.BeesmasStatus = string.format("✅ %s (#%d)", toyName, bm.used)
                    else
                        local failCd = (toyName == "Gingerbread House") and 1800.0 or 300.0
                        bm.retryAt[toyName] = os.clock() + failCd
                        State.BeesmasStatus = "⏳ Zablokowane: " .. toyName
                    end
                end
            else
                bm.retryAt[toyName] = os.clock() + 180.0
            end
        end
    end)

    if not okRun then
        warn("[BSS Beesmas err]:", errRun)
    end

    setCharNoclip(false)
    setCollectorActive(false)
    State.SelectedField = prevField
    BusyWithQuestAction = false
    bm.busy = false
    State._sprinkler.lastField = nil
    return anyUsed
end

-- ============================================================================
-- AUTO SPECIAL SPROUT SUMMONER (LEGENDARY SPROUT — PRIORITY 4B, NO CONFLICTS)
-- ============================================================================
State._specSprout.findToy = function()
    local toys = workspace:FindFirstChild("Toys")
    if not toys then return nil, nil end
    for _, nm in ipairs({ "Sprout Summoner", "Special Sprout Summoner" }) do
        local t = toys:FindFirstChild(nm)
        if t then return t, t.Name end
    end
    for _, ch in ipairs(toys:GetChildren()) do
        local low = ch.Name:lower()
        if low:find("sprout", 1, true) and low:find("summon", 1, true) then
            return ch, ch.Name
        end
    end
    return nil, nil
end

State._specSprout.getCooldownRem = function(stats)
    local sp = State._specSprout
    local now = os.clock()
    local remRetry = math.max(0, (sp.retryAt or 0) - now)
    local toy, toyName = sp.findToy()
    if not toy then
        return math.max(remRetry, 120), nil
    end
    sp.toyName = toyName
    local cdObj = toy:FindFirstChild("Cooldown")
    local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 57600
    local remSrv = 0
    if stats and type(stats.ToyTimes) == "table" then
        local lastUse = tonumber(stats.ToyTimes[toyName] or stats.ToyTimes["Sprout Summoner"] or stats.ToyTimes["Special Sprout Summoner"]) or 0
        if lastUse > 0 then
            remSrv = math.max(0, cdSec - (workspace:GetServerTimeNow() - lastUse))
        end
    end
    return math.max(remRetry, remSrv), toyName
end

State._specSprout.formatCd = function(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then
        return string.format("%dh %02dm", h, m)
    end
    return string.format("%dm %02ds", m, s)
end

State._specSprout.run = function()
    local sp = State._specSprout
    if sp.busy or not State.AutoSpecSprout then return false end

    local stats = fetchPlayerStatsSafe(false)
    if not stats then return false end

    local remCd, toyName = sp.getCooldownRem(stats)
    if remCd > 0 or not toyName then
        State.SpecSproutStatus = string.format("CD: %s (#%d)", sp.formatCd(remCd), sp.used)
        return false
    end

    local toy = sp.findToy()
    local padPos = State._booster.getPadPos(toy)
    if not (toy and padPos) then
        sp.retryAt = os.clock() + 120.0
        return false
    end

    sp.busy = true
    BusyWithQuestAction = true
    setCollectorActive(false)
    local prevField = State.SelectedField
    local activated = false

    local okRun, errRun = pcall(function()
        local cdObj = toy:FindFirstChild("Cooldown")
        local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 57600
        local lastBefore = (stats.ToyTimes and tonumber(stats.ToyTimes[toyName])) or 0

        State.SpecSproutStatus = "🌟 Lecę na Summoner..."
        State.Status = "🌟 Lecę odpalić Special Sprout Summoner..."

        local okMove = glideToPos(padPos, 138, function()
            return (not Active) or (not State.AutoSpecSprout) or State.ForceConvert or BusyWithPlanter
        end)
        if not okMove then return end

        local root, hum = getCharParts()
        if root then
            State._setPlatformStand(hum, false)
            State._setWalkAnim(hum, false)
            zeroVel(root)
        end
        task.wait(0.35)

        local vis, abTxt, ab = getActivateButtonText()
        local lowAb = tostring(abTxt or ""):lower()
        if vis and (lowAb:find("wait", 1, true) or lowAb:find("cooldown", 1, true) or lowAb:find("ready in", 1, true)) then
            local hh, mm, ss = lowAb:match("(%d+):(%d+):(%d+)")
            local m2, s2 = lowAb:match("(%d+):(%d+)")
            local onlyH = lowAb:match("(%d+)%s*h")
            local onlyM = lowAb:match("(%d+)%s*m")
            local waitSec = 300
            if hh and mm and ss then
                waitSec = tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss) + 5
            elseif m2 and s2 then
                waitSec = tonumber(m2) * 60 + tonumber(s2) + 5
            elseif onlyH then
                waitSec = tonumber(onlyH) * 3600 + (tonumber(onlyM) or 0) * 60 + 5
            elseif onlyM then
                waitSec = tonumber(onlyM) * 60 + 5
            end
            sp.retryAt = os.clock() + waitSec
            State.SpecSproutStatus = string.format("CD: %s (#%d)", sp.formatCd(waitSec), sp.used)
            return
        end

        if VirtualInputMgr then
            pcall(function()
                VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.08)
                VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        elseif vis and ab then
            clickButtonSafe(ab)
        end
        task.wait(0.5)

        local stMid = fetchPlayerStatsSafe(true)
        local lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastBefore
        if lastMid <= lastBefore and ToyEventEv then
            pcall(function() ToyEventEv:FireServer(toyName) end)
            task.wait(0.5)
            stMid = fetchPlayerStatsSafe(true)
            lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastMid
        end

        if lastMid > lastBefore or (workspace:GetServerTimeNow() - lastMid) < cdSec then
            sp.used = sp.used + 1
            sp.retryAt = 0
            activated = true
            State.SpecSproutStatus = string.format("✅ Odpalono (#%d)", sp.used)
            State.Status = "🌟 Odpalono Special Sprout Summoner!"
            task.wait(0.3)
        else
            -- Locked or server cooldown / missing badge -> back off 3 min
            sp.retryAt = os.clock() + 180.0
            State.SpecSproutStatus = "⏳ Niedostępny (CD/blokada)"
        end
    end)

    if not okRun then
        warn("[BSS SpecSprout err]:", errRun)
    end

    setCharNoclip(false)
    setCollectorActive(false)
    State.SelectedField = prevField
    BusyWithQuestAction = false
    sp.busy = false
    return activated
end

-- ============================================================================
-- AUTO METEOR SHOWER SUMMONER (2-IN-1 WITH AUTO METEOR)
-- ============================================================================
State._meteor.findSummonToy = function()
    local toys = workspace:FindFirstChild("Toys")
    if not toys then return nil, nil end
    for _, nm in ipairs({ "Mythic Meteor Shower", "Meteor Shower" }) do
        local t = toys:FindFirstChild(nm)
        if t then return t, t.Name end
    end
    for _, ch in ipairs(toys:GetChildren()) do
        local low = ch.Name:lower()
        if low:find("meteor", 1, true) and (low:find("shower", 1, true) or low:find("summon", 1, true)) then
            return ch, ch.Name
        end
    end
    return nil, nil
end

State._meteor.getSummonCooldownRem = function(stats)
    local m = State._meteor
    local now = os.clock()
    local remRetry = math.max(0, (m.summonRetryAt or 0) - now)
    local toy, toyName = m.findSummonToy()
    if not toy then
        return math.max(remRetry, 120), nil
    end
    m.summonToyName = toyName
    local cdObj = toy:FindFirstChild("Cooldown")
    local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 79200
    local remSrv = 0
    if stats and type(stats.ToyTimes) == "table" then
        local lastUse = tonumber(stats.ToyTimes[toyName] or stats.ToyTimes["Mythic Meteor Shower"] or stats.ToyTimes["Meteor Shower"]) or 0
        if lastUse > 0 then
            remSrv = math.max(0, cdSec - (workspace:GetServerTimeNow() - lastUse))
        end
    end
    return math.max(remRetry, remSrv), toyName
end

State._meteor.runSummon = function()
    local m = State._meteor
    if m.summonBusy or m.busy or not State.AutoMeteor then return false end

    local stats = fetchPlayerStatsSafe(false)
    if not stats then return false end

    local remCd, toyName = m.getSummonCooldownRem(stats)
    if remCd > 0 or not toyName then
        State.MeteorStatus = string.format("CD: %s (#%d)", State._specSprout.formatCd(remCd), m.hits)
        return false
    end

    local toy = m.findSummonToy()
    local padPos = State._booster.getPadPos(toy)
    if not (toy and padPos) then
        m.summonRetryAt = os.clock() + 120.0
        return false
    end

    m.summonBusy = true
    BusyWithQuestAction = true
    setCollectorActive(false)
    local prevField = State.SelectedField
    local activated = false

    local okRun, errRun = pcall(function()
        local cdObj = toy:FindFirstChild("Cooldown")
        local cdSec = (cdObj and cdObj:IsA("NumberValue") and cdObj.Value > 0) and cdObj.Value or 79200
        local lastBefore = (stats.ToyTimes and tonumber(stats.ToyTimes[toyName])) or 0

        State.MeteorStatus = "☄️ Lecę odpalić Meteor..."
        State.Status = "☄️ Lecę odpalić Mythic Meteor Shower..."

        local okMove = glideToPos(padPos, 138, function()
            return (not Active) or (not State.AutoMeteor) or State.ForceConvert or BusyWithPlanter
        end)
        if not okMove then return end

        local root, hum = getCharParts()
        if root then
            State._setPlatformStand(hum, false)
            State._setWalkAnim(hum, false)
            zeroVel(root)
        end
        task.wait(0.35)

        local vis, abTxt, ab = getActivateButtonText()
        local lowAb = tostring(abTxt or ""):lower()
        if vis and (lowAb:find("wait", 1, true) or lowAb:find("cooldown", 1, true) or lowAb:find("ready in", 1, true)) then
            local hh, mm, ss = lowAb:match("(%d+):(%d+):(%d+)")
            local m2, s2 = lowAb:match("(%d+):(%d+)")
            local onlyH = lowAb:match("(%d+)%s*h")
            local onlyM = lowAb:match("(%d+)%s*m")
            local waitSec = 300
            if hh and mm and ss then
                waitSec = tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss) + 5
            elseif m2 and s2 then
                waitSec = tonumber(m2) * 60 + tonumber(s2) + 5
            elseif onlyH then
                waitSec = tonumber(onlyH) * 3600 + (tonumber(onlyM) or 0) * 60 + 5
            elseif onlyM then
                waitSec = tonumber(onlyM) * 60 + 5
            end
            m.summonRetryAt = os.clock() + waitSec
            State.MeteorStatus = string.format("CD: %s (#%d)", State._specSprout.formatCd(waitSec), m.hits)
            return
        end

        if VirtualInputMgr then
            pcall(function()
                VirtualInputMgr:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.08)
                VirtualInputMgr:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        elseif vis and ab then
            clickButtonSafe(ab)
        end
        task.wait(0.5)

        local stMid = fetchPlayerStatsSafe(true)
        local lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastBefore
        if lastMid <= lastBefore and ToyEventEv then
            pcall(function() ToyEventEv:FireServer(toyName) end)
            task.wait(0.5)
            stMid = fetchPlayerStatsSafe(true)
            lastMid = (stMid and stMid.ToyTimes and tonumber(stMid.ToyTimes[toyName])) or lastMid
        end

        if lastMid > lastBefore or (workspace:GetServerTimeNow() - lastMid) < cdSec then
            m.summonUsed = m.summonUsed + 1
            m.summonRetryAt = 0
            activated = true
            State.MeteorStatus = string.format("✅ Odpalono Meteor (#%d)", m.summonUsed)
            State.Status = "☄️ Odpalono Mythic Meteor Shower!"
            task.wait(0.3)
        else
            m.summonRetryAt = os.clock() + 180.0
            State.MeteorStatus = "⏳ Meteor niedostępny (CD/blokada)"
        end
    end)

    if not okRun then
        warn("[BSS MeteorSummon err]:", errRun)
    end

    setCharNoclip(false)
    setCollectorActive(false)
    State.SelectedField = prevField
    BusyWithQuestAction = false
    m.summonBusy = false
    return activated
end

-- ============================================================================
-- AUTO FIREFLIES (GROUNDED ONLY ON 1 FIELD -> 5S TOKEN LOOT -> RE-CHECK)
-- ============================================================================
State._firefly.getPos = function(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
    if pp then return pp.Position end
    local okP, cf = pcall(function() return obj:GetPivot() end)
    if okP and cf then return cf.Position end
    return nil
end

State._firefly.isFirefly = function(obj)
    if not (obj and obj.Parent and (obj:IsA("BasePart") or obj:IsA("Model"))) then return false end
    return obj.Name == "Firefly" or obj.Name:lower():find("firefly", 1, true) ~= nil
end

State._firefly.getGroundedOnField = function(fieldName)
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then return {} end
    local surfaceY = fPos.Y + (fSize.Y * 0.5)
    local now = os.clock()
    local ff = State._firefly
    for k, t in pairs(ff.touched) do
        if (now - t) > 1.8 or not k or not k.Parent then
            ff.touched[k] = nil
        end
    end

    local out = {}
    local function scan(folder)
        if not folder then return end
        for _, obj in ipairs(folder:GetChildren()) do
            if ff.isFirefly(obj) and not ff.touched[obj] then
                local pos = ff.getPos(obj)
                if pos then
                    local inX = math.abs(pos.X - fPos.X) <= (fSize.X * 0.52)
                    local inZ = math.abs(pos.Z - fPos.Z) <= (fSize.Z * 0.52)
                    -- Grounded filter ONLY: skip fireflies flying high above the field waiting to regroup
                    local nearGround = (pos.Y >= (surfaceY - 3.5)) and (pos.Y <= (surfaceY + 9.0))
                    if inX and inZ and nearGround then
                        table.insert(out, { obj = obj, pos = pos })
                    end
                end
            end
        end
    end

    scan(workspace:FindFirstChild("NPCBees"))
    if #out == 0 then
        scan(workspace:FindFirstChild("Fireflies"))
    end
    return out
end

State._firefly.findField = function(unlockedBees)
    local ff = State._firefly
    local bestField, bestDist = nil, 999999
    local root = select(1, getCharParts())
    local myPos = root and root.Position or Vector3.zero

    local function scan(folder)
        if not folder then return end
        for _, obj in ipairs(folder:GetChildren()) do
            if ff.isFirefly(obj) and not ff.touched[obj] then
                local pos = ff.getPos(obj)
                if pos then
                    local fName = getClosestFieldToPos(pos)
                    local fPos, fSize = nil, nil
                    if fName then fPos, fSize = getFieldBounds(fName) end
                    if fName and fPos and fSize and getFieldUnlockRequirement(fName) <= unlockedBees then
                        local surfaceY = fPos.Y + (fSize.Y * 0.5)
                        local inX = math.abs(pos.X - fPos.X) <= (fSize.X * 0.52)
                        local inZ = math.abs(pos.Z - fPos.Z) <= (fSize.Z * 0.52)
                        local nearGround = (pos.Y >= (surfaceY - 3.5)) and (pos.Y <= (surfaceY + 9.0))
                        if inX and inZ and nearGround then
                            local d = (pos - myPos).Magnitude
                            if d < bestDist then
                                bestDist = d
                                bestField = fName
                            end
                        end
                    end
                end
            end
        end
    end

    scan(workspace:FindFirstChild("NPCBees"))
    if not bestField then
        scan(workspace:FindFirstChild("Fireflies"))
    end
    return bestField
end

State._firefly.lootLoop = function()
    local ff = State._firefly
    local fieldName = ff.field
    if not fieldName then return end
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then return end
    local standY = getFieldStandY(fPos, fSize)
    local prevT = os.clock()

    while Active and State.AutoFireflies and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < ff.lootUntil do
        local root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        setCollectorActive(true, hum)

        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local rem = math.max(0, ff.lootUntil - now)
        local zones = getActiveDangerZones()

        State.FireflyStatus = string.format("✨ Dropy: %s (%.1fs)", tostring(fieldName):sub(1, 10), rem)
        State.Status = string.format("✨ Zbieram tokeny z fireflies: %s (%.1fs)", tostring(fieldName), rem)

        local tok = select(1, findNearestFieldToken(fPos, fSize, root.Position, zones))
        local dest = nil
        if tok and tok.Parent then
            local tp = tok.Position
            dest = Vector3.new(tp.X, math.clamp(tp.Y + 0.6, standY - 1.5, standY + 4.5), tp.Z)
            if (Vector2.new(root.Position.X - dest.X, root.Position.Z - dest.Z)).Magnitude <= 1.8 then
                State._tokPrio.collectTouch(root, hum, tok, dest, 0.10)
            end
        else
            local ang = now * 3.8
            dest = Vector3.new(
                fPos.X + math.cos(ang) * math.min(18, fSize.X * 0.28),
                standY,
                fPos.Z + math.sin(ang) * math.min(18, fSize.Z * 0.28)
            )
        end
        if #zones > 0 then
            dest = pushPosSafeFromDanger(dest, fPos, fSize, zones)
        end
        local dVec = Vector3.new(dest.X - root.Position.X, 0, dest.Z - root.Position.Z)
        if dVec.Magnitude > 0.5 then
            local nxt = root.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(112 * dt, 3.2))
            State._stepTo(root, hum, Vector3.new(nxt.X, dest.Y, nxt.Z), dest, 3.4)
        end
        RunService.Heartbeat:Wait()
    end
    State._setWalkAnim(nil, false)
end

State._firefly.step = function()
    local ff = State._firefly
    local fieldName = ff.field
    if not fieldName then return end
    local fPos, fSize = getFieldBounds(fieldName)
    if not (fPos and fSize) then
        ff.busy = false
        ff.field = nil
        return
    end

    local grounded = ff.getGroundedOnField(fieldName)
    if #grounded == 0 then
        -- All grounded fireflies on this field touched! Collect tokens for 5 seconds
        ff.lootUntil = os.clock() + 5.0
        ff.lootLoop()
        return
    end

    local root, hum = getCharParts()
    if not (root and hum and hum.Health > 0) then
        State.Status = "⏳ Czekam na respawn..."
        task.wait(0.35)
        return
    end

    -- Pick nearest grounded firefly on THIS field
    local bestEntry, bestDist = nil, 999999
    for _, entry in ipairs(grounded) do
        local d = (Vector2.new(entry.pos.X - root.Position.X, entry.pos.Z - root.Position.Z)).Magnitude
        if d < bestDist then
            bestDist = d
            bestEntry = entry
        end
    end
    if not bestEntry then return end

    local standY = getFieldStandY(fPos, fSize)
    local targetPos = Vector3.new(bestEntry.pos.X, standY, bestEntry.pos.Z)
    State.SelectedField = fieldName
    State.FireflyStatus = string.format("✨ %s (%d | #%d)", tostring(fieldName):sub(1, 9), #grounded, ff.touchedCount)
    State.Status = string.format("✨ Dotykam Fireflies: %s (zostało: %d)", tostring(fieldName), #grounded)

    local flatDist = (Vector2.new(targetPos.X - root.Position.X, targetPos.Z - root.Position.Z)).Magnitude
    if flatDist > 28 then
        setCollectorActive(false)
        glideToPos(targetPos, 160, function()
            return (not Active) or (not State.AutoFireflies) or State.ForceConvert or BusyWithPlanter or BusyWithQuestAction
        end)
        return
    end

    -- Walk straight onto the grounded firefly until touched
    setCollectorActive(true, hum)
    local touchEnd = os.clock() + 1.4
    local prevT = os.clock()
    while Active and State.AutoFireflies and not State.ForceConvert and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < touchEnd do
        if not bestEntry.obj or not bestEntry.obj.Parent then break end
        local lp = ff.getPos(bestEntry.obj)
        if lp then
            local surfaceY = fPos.Y + (fSize.Y * 0.5)
            -- Stop chasing immediately if this firefly lifted off above the field
            if lp.Y > (surfaceY + 9.0) then break end
            targetPos = Vector3.new(lp.X, standY, lp.Z)
        end
        root, hum = getCharParts()
        if not (root and hum and hum.Health > 0) then break end
        local now = os.clock()
        local dt = math.min(now - prevT, 0.033)
        prevT = now
        local dVec = Vector3.new(targetPos.X - root.Position.X, 0, targetPos.Z - root.Position.Z)
        if dVec.Magnitude <= 3.5 then
            task.wait(0.08)
            break
        end
        local nxt = root.Position + dVec.Unit * math.min(dVec.Magnitude, math.min(138 * dt, 4.7))
        State._stepTo(root, hum, Vector3.new(nxt.X, standY, nxt.Z), targetPos, 4.8)
        RunService.Heartbeat:Wait()
    end

    ff.touched[bestEntry.obj] = os.clock()
    ff.touchedCount = ff.touchedCount + 1
    ff.lastTouchAt = os.clock()
end

task.spawn(function()
    local lastQuestScan = 0
    local lastWealthScan = 0
    local lastPlanterScan = 0
    local cachedBearQuest = nil

    while Active do
        local okTick, errTick = pcall(function()
            -- Priority 0: Claim hive first if enabled and player has no hive
            if State.AutoClaimHive and (isAnyLoopActive()) and not findMyHive() then
                local _, claimedPos = ensureClaimedHive()
                if not claimedPos then
                    State.Status = "⏳ Brak wolnego ula — czekam..."
                    task.wait(2.0)
                    return
                end
            end

            local pol, cap = getCoreStats()
            -- Priority 1: Convert at hive (manual ForceConvert always runs; AutoConvert waits during loot windows & non-pollen events, but DOES convert during active Sprout so pollen can still pop it!)
            local importantEventBusy = (BusyWithSprout and SproutState.lootUntil > 0)
                or (PuffState.busy and PuffState.lootUntil > 0)
                or State._meteor.busy
                or State._meteor.summonBusy
                or State._firefly.busy
                or State._vicious.busy
                or (State._vicious.lootUntil > 0)
                or State._windy.busy
                or (State._windy.lootUntil > 0)
                or State._runes.grabbingTop
                or ((State._runes.lootUntil or 0) > 0)
                or (State._bloom.busy and State._bloom.sweepUntil > 0)
                or State._sprinkler.busy
                or State._memory.busy
                or State._beesmas.busy
                or BusyWithPlanter
            if State.ForceConvert then
                convertAtHive()
                return
            elseif isFarmingActive() and not importantEventBusy and State.AutoConvert and cap > 0 and pol >= cap * 0.99 then
                State.Status = "⏳ Plecak pełny — sprawdzam za 3s..."
                local waitEnd = os.clock() + 3.0
                while Active and State.AutoConvert and not State.ForceConvert and os.clock() < waitEnd do
                    task.wait(0.1)
                end
                local pol2, cap2 = getCoreStats()
                if State.ForceConvert or (Active and State.AutoConvert and cap2 > 0 and pol2 >= cap2 * 0.99) then
                    convertAtHive()
                    return
                end
            end

            -- Priority 2: Auto Planters (runs sequentially; yields immediately to Rogue Vicious Bee; 10s scan throttle for mobile)
            local viciousActiveNow = State.AutoVicious and (State._vicious.busy or State._vicious.lootUntil > 0)
            if State.AutoVicious and not BusyWithPlanter and not BusyWithQuestAction and not viciousActiveNow then
                if State._vicious.find then
                    local vfCheck = State._vicious.find(getUnlockedBeeCount(fetchPlayerStatsSafe()))
                    if vfCheck then
                        viciousActiveNow = true
                    end
                end
            end
            if State.AutoPlanters and not viciousActiveNow and not BusyWithPlanter and not BusyWithQuestAction and (PlanterInterruptAt > 0 or (os.clock() - lastPlanterScan) >= 10.0) then
                lastPlanterScan = os.clock()
                local needP = hasPendingPlanterWork(false)
                if needP then
                    runPlantersCycle()
                    lastPlanterScan = os.clock()
                    lastQuestScan = 0
                    return
                end
            end

            -- Priority 2A: Auto Rogue Vicious Bee (default OFF; detect active mob or WaitingThorn -> dodge red warning circles/spikes + keep away from bee -> 10s token loot on kill)
            if not State._vicious.find then
                State._vicious.find = function(unlockedBees)
                    local bestField, bestPos, bestThorn, bestModel = nil, nil, false, nil
                    -- 1. Check WaitingThorn FIRST! When Vicious Bee hasn't been woken up yet,
                    -- a placeholder model can already exist in workspace.Monsters, which previously caused
                    -- the bot to dodge 20 studs away from the thorn instead of walking into it!
                    local particles = workspace:FindFirstChild("Particles")
                    if particles then
                        local wts = particles:FindFirstChild("WTs")
                        if wts then
                            for _, obj in ipairs(wts:GetChildren()) do
                                local pos = nil
                                if obj:IsA("BasePart") then
                                    pos = obj.Position
                                elseif obj:IsA("Model") then
                                    local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                                    if pp then
                                        pos = pp.Position
                                    else
                                        local okPv, pv = pcall(function() return obj:GetPivot() end)
                                        if okPv and pv then pos = pv.Position end
                                    end
                                end
                                if pos then
                                    local fName = getClosestFieldToPos(pos)
                                    if fName and getFieldUnlockRequirement(fName) <= (unlockedBees or 0) then
                                        return fName, pos, true, obj
                                    end
                                end
                            end
                        end
                        local nowV = os.clock()
                        if (nowV - (State._vicious._descScanAt or 0)) >= 1.5 then
                            State._vicious._descScanAt = nowV
                            for _, obj in ipairs(particles:GetDescendants()) do
                                local lowNm = obj.Name:lower()
                                if (obj.Name == "WaitingThorn" or lowNm:find("waitingthorn", 1, true)) and (obj:IsA("BasePart") or obj:IsA("Model")) then
                                    local pos = nil
                                    if obj:IsA("BasePart") then
                                        pos = obj.Position
                                    elseif obj:IsA("Model") then
                                        local pp = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
                                        if pp then
                                            pos = pp.Position
                                        else
                                            local okPv, pv = pcall(function() return obj:GetPivot() end)
                                            if okPv and pv then pos = pv.Position end
                                        end
                                    end
                                    if pos then
                                        local fName = getClosestFieldToPos(pos)
                                        if fName and getFieldUnlockRequirement(fName) <= (unlockedBees or 0) then
                                            return fName, pos, true, obj
                                        end
                                    end
                                end
                            end
                        end
                    end
                    -- 2. Only when no WaitingThorn is present, track the active Rogue Vicious Bee in workspace.Monsters
                    local monsters = workspace:FindFirstChild("Monsters")
                    if monsters then
                        for _, m in ipairs(monsters:GetChildren()) do
                            if m:IsA("Model") then
                                local mt = m:FindFirstChild("MonsterType")
                                local low = (mt and tostring(mt.Value) or m.Name):lower()
                                if low:find("vicious", 1, true) then
                                    local hum = m:FindFirstChildOfClass("Humanoid")
                                    local fin = m:FindFirstChild("Finished")
                                    if (not hum or hum.Health > 0) and not (fin and fin:IsA("BoolValue") and fin.Value == true) then
                                        local pos = nil
                                        local pp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart")
                                        if pp then
                                            pos = pp.Position
                                        else
                                            local okB, cf = pcall(function() return m:GetBoundingBox() end)
                                            if okB and cf then pos = cf.Position end
                                        end
                                        if pos then
                                            local fName = getClosestFieldToPos(pos)
                                            if fName and getFieldUnlockRequirement(fName) <= (unlockedBees or 0) then
                                                return fName, pos, false, m
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    return bestField, bestPos, bestThorn, bestModel
                end

                State._vicious.getDangerZones = function(vPos, fPos, fSize)
                    local zones = getActiveDangerZones()
                    if vPos then
                        table.insert(zones, { pos = vPos, r = 15.5 })
                    end
                    local function addHazardPart(p)
                        if not (p and p:IsA("BasePart")) then return end
                        if p.Transparency >= 0.92 then return end
                        local nm = p.Name:lower()
                        if nm:find("waitingthorn", 1, true) then return end
                        local pp = p.Position
                        if fPos and fSize then
                            if math.abs(pp.X - fPos.X) > (fSize.X * 0.65)
                                or math.abs(pp.Z - fPos.Z) > (fSize.Z * 0.65)
                                or math.abs(pp.Y - fPos.Y) > 35 then
                                return
                            end
                        end
                        local isWarning = nm:find("warningdisk", 1, true)
                            or nm:find("warning", 1, true)
                            or nm:find("thorn", 1, true)
                            or nm:find("spike", 1, true)
                            or nm:find("impale", 1, true)
                            or nm:find("vicious", 1, true)
                        if not isWarning then
                            local col = p.Color
                            if col and col.R > 0.65 and col.G < 0.35 and col.B < 0.35 then
                                local maxW = math.max(p.Size.X, p.Size.Z)
                                if maxW >= 2.5 and maxW <= 30 then
                                    isWarning = true
                                end
                            end
                        end
                        if isWarning then
                            local rad = math.max(p.Size.X, p.Size.Z) * 0.5 + 8.5
                            rad = math.clamp(rad, 11.0, 24.0)
                            table.insert(zones, { pos = pp, r = rad })
                        end
                    end
                    local particles = workspace:FindFirstChild("Particles")
                    if particles then
                        for _, ch in ipairs(particles:GetChildren()) do
                            if ch:IsA("BasePart") then
                                addHazardPart(ch)
                            elseif ch.Name == "WTs" or ch:IsA("Folder") or ch:IsA("Model") then
                                local nm = ch.Name:lower()
                                if nm == "wts" or nm:find("thorn", 1, true) or nm:find("spike", 1, true) or nm:find("vicious", 1, true) or nm:find("warning", 1, true) then
                                    for _, sub in ipairs(ch:GetDescendants()) do
                                        if sub:IsA("BasePart") then
                                            addHazardPart(sub)
                                        end
                                    end
                                end
                            end
                        end
                    end
                    return zones
                end

                State._vicious.minClearance = function(pos, zones)
                    local minC = 9999
                    for _, z in ipairs(zones) do
                        if math.abs(pos.Y - z.pos.Y) <= 28 then
                            local dx = pos.X - z.pos.X
                            local dz = pos.Z - z.pos.Z
                            local c = math.sqrt(dx * dx + dz * dz) - z.r
                            if c < minC then minC = c end
                        end
                    end
                    return minC
                end

                State._vicious.findSafeSpot = function(fPos, fSize, standY, myPos, zones, vPos)
                    local halfX = fSize.X * 0.44
                    local halfZ = fSize.Z * 0.44
                    local bestPos = nil
                    local bestScore = -999999
                    local stepX = math.max(5, halfX * 2 / 8)
                    local stepZ = math.max(5, halfZ * 2 / 8)
                    local idealDist = 20.0
                    for x = fPos.X - halfX, fPos.X + halfX, stepX do
                        for z = fPos.Z - halfZ, fPos.Z + halfZ, stepZ do
                            local cand = Vector3.new(x, standY, z)
                            local clr = State._vicious.minClearance(cand, zones)
                            local travel = math.sqrt((x - myPos.X) ^ 2 + (z - myPos.Z) ^ 2)
                            local vPenalty = 0
                            if vPos then
                                local vd = math.sqrt((x - vPos.X) ^ 2 + (z - vPos.Z) ^ 2)
                                vPenalty = math.abs(vd - idealDist) * 14.0
                            end
                            -- Strictly outside all warning disks/spikes + Vicious contact radius, while hugging ~20 studs from Vicious so bees keep attacking!
                            local score = (clr >= 0.5)
                                and (1000 - vPenalty - travel * 0.25)
                                or (clr * 25 - vPenalty * 0.3 - travel * 0.1)
                            if score > bestScore then
                                bestScore = score
                                bestPos = cand
                            end
                        end
                    end
                    return bestPos or Vector3.new(fPos.X, standY, fPos.Z)
                end

                State._vicious.step = function()
                    local v = State._vicious
                    if not (v.busy and v.field) then return end
                    local fPos, fSize = getFieldBounds(v.field)
                    if not fPos then
                        v.busy = false
                        v.field = nil
                        v.targetPos = nil
                        v.model = nil
                        return
                    end
                    State.SelectedField = v.field
                    local standY = getFieldStandY(fPos, fSize)
                    local root, hum = getCharParts()
                    if not (root and hum and hum.Health > 0) then return end

                    if v.isThorn then
                        local standPos = v.targetPos or Vector3.new(fPos.X, standY, fPos.Z)
                        if v.model and v.model.Parent then
                            if v.model:IsA("BasePart") then
                                standPos = v.model.Position
                            elseif v.model:IsA("Model") then
                                local pp = v.model.PrimaryPart or v.model:FindFirstChildWhichIsA("BasePart", true)
                                if pp then standPos = pp.Position end
                            end
                            v.targetPos = standPos
                        end
                        local touchY = math.clamp(standPos.Y + 1.5, standY - 2.5, standY + 2.5)
                        local dist = (Vector2.new(root.Position.X - standPos.X, root.Position.Z - standPos.Z)).Magnitude
                        State.ViciousStatus = "⚔️ Wchodzę w kolec: " .. tostring(v.field)
                        if dist > 14.0 then
                            glideToPos(Vector3.new(standPos.X, standY - 3.2, standPos.Z), 145, function()
                                return not State.AutoVicious or BusyWithPlanter or BusyWithQuestAction
                            end)
                        end
                        -- Walk/step directly INTO the protruding WaitingThorn center so Rogue Vicious Bee spawns immediately
                        local wakeStart = os.clock()
                        local wakeEnd = wakeStart + 2.4
                        local prevT = wakeStart
                        setCharNoclip(false)
                        State._setPlatformStand(hum, false)
                        while Active and State.AutoVicious and not BusyWithPlanter and not BusyWithQuestAction and os.clock() < wakeEnd do
                            if v.model and not v.model.Parent then break end
                            local monstersCheck = workspace:FindFirstChild("Monsters")
                            local spawnedNow = false
                            if monstersCheck then
                                for _, mc in ipairs(monstersCheck:GetChildren()) do
                                    if mc:IsA("Model") then
                                        local mtc = mc:FindFirstChild("MonsterType")
                                        local lowc = (mtc and tostring(mtc.Value) or mc.Name):lower()
                                        if lowc:find("vicious", 1, true) then
                                            spawnedNow = true
                                            break
                                        end
                                    end
                                end
                            end
                            if spawnedNow then break end
                            root, hum = getCharParts()
                            if not (root and hum and hum.Health > 0) then break end
                            local liveThorn = v.model
                            if liveThorn and liveThorn.Parent then
                                if liveThorn:IsA("BasePart") then
                                    standPos = liveThorn.Position
                                    if type(firetouchinterest) == "function" then
                                        pcall(firetouchinterest, root, liveThorn, 0)
                                        pcall(firetouchinterest, root, liveThorn, 1)
                                    end
                                elseif liveThorn:IsA("Model") then
                                    local pp = liveThorn.PrimaryPart or liveThorn:FindFirstChildWhichIsA("BasePart", true)
                                    if pp then standPos = pp.Position end
                                    if type(firetouchinterest) == "function" then
                                        for _, sub in ipairs(liveThorn:GetDescendants()) do
                                            if sub:IsA("BasePart") then
                                                pcall(firetouchinterest, root, sub, 0)
                                                pcall(firetouchinterest, root, sub, 1)
                                            end
                                        end
                                    end
                                end
                                touchY = math.clamp(standPos.Y + 1.5, standY - 2.5, standY + 2.5)
                            end
                            local now = os.clock()
                            local dt = math.min(now - prevT, 0.033)
                            prevT = now
                            local elapsed = now - wakeStart
                            local offX, offZ = 0, 0
                            if elapsed > 0.7 then
                                offX = math.sin(now * 9.0) * 0.9
                                offZ = math.cos(now * 9.0) * 0.9
                            end
                            local targetPt = Vector3.new(standPos.X + offX, touchY, standPos.Z + offZ)
                            -- Use continuous MoveTo (no zeroVel!) so server registers physical contact with WaitingThorn immediately
                            State._tokPrio.stepMove(root, hum, targetPt, targetPt, 80)
                            RunService.Heartbeat:Wait()
                        end
                        State._setWalkAnim(hum, false)
                        return
                    end

                    -- Active Rogue Vicious Bee: stay on field, strictly dodge ALL red warning circles/spikes + keep away from bee
                    local center = Vector3.new(fPos.X, standY, fPos.Z)
                    local fDist = (Vector2.new(root.Position.X - center.X, root.Position.Z - center.Z)).Magnitude
                    if fDist > math.max(fSize.X, fSize.Z) * 0.65 + 25 then
                        State.ViciousStatus = "⚔️ Lecę: " .. tostring(v.field)
                        glideToPos(center, 145, function() return not State.AutoVicious or BusyWithPlanter or BusyWithQuestAction end)
                        return
                    end

                    State.ViciousStatus = "⚔️ Omijam kolce: " .. tostring(v.field)
                    local loopEnd = os.clock() + 1.2
                    local prevT = os.clock()
                    local safeGoal = nil
                    local lastScan = 0
                    local lastZoneAt = 0
                    local zones = {}

                    while Active and State.AutoVicious and not BusyWithPlanter and not BusyWithQuestAction and not State.ForceConvert and os.clock() < loopEnd do
                        if v.model and not v.model.Parent then break end
                        root, hum = getCharParts()
                        if not (root and hum and hum.Health > 0) then break end
                        local livePos = v.targetPos
                        if v.model and v.model.Parent then
                            local pp = v.model.PrimaryPart or v.model:FindFirstChild("HumanoidRootPart") or v.model:FindFirstChildWhichIsA("BasePart")
                            if pp then livePos = pp.Position; v.targetPos = livePos end
                        end

                        local now = os.clock()
                        local dt = math.min(now - prevT, 0.033)
                        prevT = now
                        if (now - lastZoneAt) >= 0.08 then
                            lastZoneAt = now
                            zones = State._vicious.getDangerZones(livePos, fPos, fSize)
                        end
                        local curPos = root.Position
                        -- Only break back to glide if genuinely knocked far outside the field (no bouncy rubberband!)
                        if math.abs(curPos.X - fPos.X) > (fSize.X * 0.72 + 12) or math.abs(curPos.Z - fPos.Z) > (fSize.Z * 0.72 + 12) then
                            break
                        end
                        local clrNow = State._vicious.minClearance(curPos, zones)

                        if clrNow < 1.5 or not safeGoal or (now - lastScan) >= 0.25 or State._vicious.minClearance(safeGoal, zones) < 0.2 then
                            lastScan = now
                            if clrNow < 1.5 then
                                safeGoal = State._vicious.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                            else
                                -- Safe right now: grab nearest safe token ONLY if close enough to Vicious so bees stay locked on her
                                local tok, tokPos = findNearestFieldToken(fPos, fSize, curPos, zones)
                                local tokNearV = (not livePos) or (tokPos and (Vector2.new(tokPos.X - livePos.X, tokPos.Z - livePos.Z)).Magnitude <= 30.0)
                                if tok and tokPos and tokNearV and State._vicious.minClearance(tokPos, zones) >= 0.5 then
                                    safeGoal = Vector3.new(tokPos.X, standY, tokPos.Z)
                                else
                                    safeGoal = State._vicious.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                                end
                            end
                        end

                        if safeGoal then
                            local diff = Vector3.new(safeGoal.X - curPos.X, standY - curPos.Y, safeGoal.Z - curPos.Z)
                            local step = math.min(142 * dt, 4.8)
                            local nextPos = (diff.Magnitude <= step) and Vector3.new(safeGoal.X, standY, safeGoal.Z) or (curPos + diff.Unit * step)
                            nextPos = Vector3.new(
                                math.clamp(nextPos.X, fPos.X - fSize.X * 0.45, fPos.X + fSize.X * 0.45),
                                standY,
                                math.clamp(nextPos.Z, fPos.Z - fSize.Z * 0.45, fPos.Z + fSize.Z * 0.45)
                            )
                            -- Never step into any warning disk / spike / Vicious Bee along the way
                            if State._vicious.minClearance(nextPos, zones) < clrNow and clrNow < 4.0 then
                                local alt = State._vicious.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                                if alt then
                                    safeGoal = alt
                                    local aDiff = Vector3.new(alt.X - curPos.X, standY - curPos.Y, alt.Z - curPos.Z)
                                    nextPos = (aDiff.Magnitude <= step) and alt or (curPos + aDiff.Unit * step)
                                end
                            end
                            State._stepTo(root, hum, nextPos, safeGoal, 4.8)
                        end
                        RunService.Heartbeat:Wait()
                    end
                    State._setWalkAnim(hum, false)
                end
            end

            if State.AutoVicious and not BusyWithPlanter and not BusyWithQuestAction then
                local v = State._vicious
                if v.lootUntil > 0 then
                    local rem = math.ceil(v.lootUntil - os.clock())
                    if rem > 0 and v.field then
                        State.ViciousStatus = string.format("⚔️ Dropy: %s (%ds)", tostring(v.field), rem)
                        farmOneCycleOnField(v.field, string.format("⚔️ Dropy %ds | ", rem))
                        return
                    end
                    v.lootUntil = 0
                    v.busy = false
                    v.field = nil
                    v.targetPos = nil
                    v.isThorn = false
                    v.wasFighting = false
                    v.model = nil
                    State.SelectedField = State.SavedField or State.SelectedField
                    State.ViciousStatus = string.format("Vicious: Szukam... (#%d)", v.kills)
                end
                local statsV = fetchPlayerStatsSafe()
                local unlockedV = getUnlockedBeeCount(statsV)
                local vField, vPos, vThorn, vModel = v.find(unlockedV)
                if vField then
                    -- Strict priority: interrupt other field activities immediately when Vicious Bee is found
                    if not v.busy then
                        State._meteor.busy = false
                        State._firefly.busy = false
                        PuffState.busy = false
                        State._bloom.busy = false
                        BusyWithSprout = false
                        SproutState.lootUntil = 0
                        State._sprinkler.lastField = nil
                    end
                    v.busy = true
                    v.field = vField
                    v.targetPos = vPos
                    v.isThorn = vThorn == true
                    v.model = vModel
                    if not v.isThorn then
                        v.wasFighting = true
                    end
                    v.step()
                    return
                elseif v.busy and v.wasFighting and v.field then
                    -- Vicious Bee defeated! Loot tokens on that field for 2 seconds
                    v.kills = v.kills + 1
                    v.wasFighting = false
                    v.model = nil
                    v.targetPos = nil
                    v.isThorn = false
                    v.lootUntil = os.clock() + 2.0
                    State.ViciousStatus = string.format("⚔️ Dropy: %s (2s)", tostring(v.field))
                    farmOneCycleOnField(v.field, "⚔️ Dropy 2s | ")
                    return
                elseif v.busy then
                    v.busy = false
                    v.field = nil
                    v.targetPos = nil
                    v.isThorn = false
                    v.wasFighting = false
                    v.model = nil
                    State.SelectedField = State.SavedField or State.SelectedField
                    State.ViciousStatus = string.format("Vicious: Szukam... (#%d)", v.kills)
                else
                    State.ViciousStatus = string.format("Vicious: Szukam... (#%d)", v.kills)
                end
            elseif not State.AutoVicious then
                if State._vicious.busy or State._vicious.lootUntil > 0 then
                    State._vicious.busy = false
                    State._vicious.field = nil
                    State._vicious.targetPos = nil
                    State._vicious.isThorn = false
                    State._vicious.wasFighting = false
                    State._vicious.lootUntil = 0
                    State._vicious.model = nil
                end
                State.ViciousStatus = "Vicious: OFF"
            end

            -- Priority 2A2: Auto Wild Windy Bee (default OFF; tracks across fields, dodges tornadoes/wind attacks, detects HP reset/level-up -> 10s ring token loot)
            if not State._windy.find then
                State._windy.find = function(unlockedBees)
                    local monsters = workspace:FindFirstChild("Monsters")
                    if monsters then
                        for _, m in ipairs(monsters:GetChildren()) do
                            if m:IsA("Model") then
                                local mt = m:FindFirstChild("MonsterType")
                                local low = (mt and tostring(mt.Value) or m.Name):lower()
                                if low:find("windy", 1, true) then
                                    local hum = m:FindFirstChildOfClass("Humanoid")
                                    local fin = m:FindFirstChild("Finished")
                                    if not (fin and fin:IsA("BoolValue") and fin.Value == true) then
                                        local pos = nil
                                        local pp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChildWhichIsA("BasePart")
                                        if pp then
                                            pos = pp.Position
                                        else
                                            local okB, cf = pcall(function() return m:GetBoundingBox() end)
                                            if okB and cf then pos = cf.Position end
                                        end
                                        if pos then
                                            local fName = getClosestFieldToPos(pos)
                                            if fName and getFieldUnlockRequirement(fName) <= (unlockedBees or 0) then
                                                local hp = hum and hum.Health or nil
                                                local maxHp = hum and hum.MaxHealth or nil
                                                return fName, pos, false, m, hp, maxHp
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    -- Fallback: unawakened Wild Windy Bee hiding in a field cloud (workspace.NPCBees)
                    local npcBees = workspace:FindFirstChild("NPCBees")
                    if npcBees then
                        for _, b in ipairs(npcBees:GetChildren()) do
                            if b.Name:lower():find("windy", 1, true) then
                                local pos = nil
                                if b:IsA("BasePart") then
                                    pos = b.Position
                                elseif b:IsA("Model") then
                                    local pp = b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart", true)
                                    if pp then pos = pp.Position end
                                end
                                if pos then
                                    local fName = getClosestFieldToPos(pos)
                                    if fName and getFieldUnlockRequirement(fName) <= (unlockedBees or 0) then
                                        return fName, pos, true, b, nil, nil
                                    end
                                end
                            end
                        end
                    end
                    return nil, nil, false, nil, nil, nil
                end

                State._windy.getDangerZones = function(wPos, fPos, fSize)
                    local zones = getActiveDangerZones()
                    if wPos then
                        table.insert(zones, { pos = wPos, r = 19.0 })
                    end
                    local function isWindName(nm)
                        return nm:find("tornado", 1, true)
                            or nm:find("wind", 1, true)
                            or nm:find("gust", 1, true)
                            or nm:find("swirl", 1, true)
                            or nm:find("cyclone", 1, true)
                            or nm:find("warning", 1, true)
                            or nm:find("disk", 1, true)
                            or nm:find("ring", 1, true)
                            or nm:find("push", 1, true)
                            or nm:find("blow", 1, true)
                            or nm:find("knock", 1, true)
                            or nm:find("wave", 1, true)
                            or nm:find("shock", 1, true)
                            or nm:find("blast", 1, true)
                    end
                    local function pushZone(pp, sizeX, sizeZ, isTornado)
                        if not pp then return end
                        if fPos and fSize then
                            if math.abs(pp.X - fPos.X) > (fSize.X * 0.85)
                                or math.abs(pp.Z - fPos.Z) > (fSize.Z * 0.85)
                                or math.abs(pp.Y - fPos.Y) > 45 then
                                return
                            end
                        end
                        local baseW = math.max(sizeX or 0, sizeZ or 0)
                        local rad = baseW * 0.5 + (isTornado and 12.0 or 8.5)
                        rad = math.clamp(rad, isTornado and 17.0 or 12.0, 30.0)
                        table.insert(zones, { pos = pp, r = rad })
                    end
                    local function addWindHazard(p, forceHazard, parentIsTornado)
                        if not (p and p:IsA("BasePart")) then return end
                        local nm = p.Name:lower()
                        -- Only treat explicitly wind/tornado/warning named parts as hazards (white flowers/snow are NOT hazards!)
                        local matched = forceHazard or isWindName(nm)
                        if not matched then return end
                        if not forceHazard and nm:find("windy", 1, true) and nm:find("cloud", 1, true) then return end
                        local isTor = parentIsTornado or nm:find("tornado", 1, true) or nm:find("swirl", 1, true) or nm:find("cyclone", 1, true)
                        if not isTor and not forceHazard and p.Transparency >= 0.94 then return end
                        pushZone(p.Position, p.Size.X, p.Size.Z, isTor)
                    end
                    for _, folderName in ipairs({ "Particles", "Happenings", "FlyingEntities" }) do
                        local fld = workspace:FindFirstChild(folderName)
                        if fld then
                            for _, ch in ipairs(fld:GetChildren()) do
                                local cnm = ch.Name:lower()
                                local cIsTor = cnm:find("tornado", 1, true) or cnm:find("swirl", 1, true) or cnm:find("cyclone", 1, true)
                                if ch:IsA("BasePart") then
                                    addWindHazard(ch, false, cIsTor)
                                elseif ch:IsA("Model") or ch:IsA("Folder") then
                                    if isWindName(cnm) then
                                        local addedAny = false
                                        for _, sub in ipairs(ch:GetDescendants()) do
                                            if sub:IsA("BasePart") then
                                                addWindHazard(sub, true, cIsTor)
                                                addedAny = true
                                            end
                                        end
                                        if not addedAny and ch:IsA("Model") then
                                            local okPv, pv = pcall(function() return ch:GetPivot() end)
                                            if okPv and pv then
                                                pushZone(pv.Position, 10, 10, cIsTor)
                                            end
                                        end
                                    else
                                        for _, sub in ipairs(ch:GetDescendants()) do
                                            if sub:IsA("BasePart") and isWindName(sub.Name:lower()) then
                                                addWindHazard(sub, false, false)
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                    return zones
                end

                State._windy.findSafeSpot = function(fPos, fSize, standY, myPos, zones, wPos)
                    local halfX = fSize.X * 0.45
                    local halfZ = fSize.Z * 0.45
                    local bestPos = nil
                    local bestScore = -999999
                    local stepX = math.max(5, halfX * 2 / 8)
                    local stepZ = math.max(5, halfZ * 2 / 8)
                    local idealDist = 20.5
                    for x = fPos.X - halfX, fPos.X + halfX, stepX do
                        for z = fPos.Z - halfZ, fPos.Z + halfZ, stepZ do
                            local cand = Vector3.new(x, standY, z)
                            local clr = State._vicious.minClearance(cand, zones)
                            local travel = math.sqrt((x - myPos.X) ^ 2 + (z - myPos.Z) ^ 2)
                            local wPenalty = 0
                            if wPos then
                                local wd = math.sqrt((x - wPos.X) ^ 2 + (z - wPos.Z) ^ 2)
                                wPenalty = math.abs(wd - idealDist) * 14.0
                            end
                            local score = (clr >= 0.5)
                                and (1000 - wPenalty - travel * 0.25)
                                or (clr * 25 - wPenalty * 0.3 - travel * 0.1)
                            if score > bestScore then
                                bestScore = score
                                bestPos = cand
                            end
                        end
                    end
                    return bestPos or Vector3.new(fPos.X, standY, fPos.Z)
                end

                State._windy.snapshotPreDrops = function()
                    local w = State._windy
                    if not w.preDropToks then
                        w.preDropToks = setmetatable({}, { __mode = "k" })
                    end
                    table.clear(w.preDropToks)
                    local coll = workspace:FindFirstChild("Collectibles")
                    if coll then
                        for _, tok in ipairs(coll:GetChildren()) do
                            if tok:IsA("BasePart") then
                                w.preDropToks[tok] = true
                            end
                        end
                    end
                end

                State._windy.findPriorityDrop = function(center, maxDist, zones)
                    local coll = workspace:FindFirstChild("Collectibles")
                    if not coll then return nil end
                    local pre = State._windy.preDropToks
                    local now = os.clock()
                    for part, t in pairs(RecentlyTouchedTokens) do
                        if (now - t) > 0.40 or not part.Parent then
                            RecentlyTouchedTokens[part] = nil
                        end
                    end
                    local bestTok, bestPrio, bestDist2 = nil, 99, (maxDist or 52) ^ 2
                    for _, tok in ipairs(coll:GetChildren()) do
                        if tok:IsA("BasePart") and tok.Transparency < 0.88 and not RecentlyTouchedTokens[tok] then
                            local tp = tok.Position
                            if math.abs(tp.Y - center.Y) <= 45 and not isPosNearDanger(tp, zones) then
                                local dx = tp.X - center.X
                                local dz = tp.Z - center.Z
                                local d2 = dx * dx + dz * dz
                                if d2 <= bestDist2 then
                                    local fd = tok:FindFirstChild("FrontDecal") or tok:FindFirstChild("BackDecal") or tok:FindFirstChildWhichIsA("Decal")
                                    local id = (fd and fd:IsA("Decal")) and State._tokPrio.extractId(fd.Texture) or nil
                                    local isLink = (id == "1629547638")
                                    local isNewDrop = (pre == nil) or (not pre[tok])
                                    local tier = State._tokPrio.getTier(tok)
                                    -- Priority: 1 = Token Link, 2 = NEW Windy Bee drop (not from player's bees before kill), 3 = other non-Tier-4
                                    local prio = isLink and 1 or ((isNewDrop and tier < 4) and 2 or ((tier < 4) and 3 or 99))
                                    if prio < 99 and (prio < bestPrio or (prio == bestPrio and d2 < bestDist2)) then
                                        bestPrio = prio
                                        bestDist2 = d2
                                        bestTok = tok
                                    end
                                end
                            end
                        end
                    end
                    return bestTok
                end

                State._windy.lootRing = function()
                    local w = State._windy
                    local center = w.lootPos
                    if w.lootField then
                        local fPos, fSize = getFieldBounds(w.lootField)
                        if fPos and fSize then
                            local groundY = getFieldStandY(fPos, fSize)
                            center = center and Vector3.new(center.X, groundY, center.Z) or Vector3.new(fPos.X, groundY, fPos.Z)
                        end
                    end
                    if not center then return end
                    local root, hum = getCharParts()
                    if not (root and hum and hum.Health > 0) then return end
                    while Active and State.AutoWindy and not State.ForceConvert and not BusyWithPlanter and os.clock() < w.lootUntil do
                        root, hum = getCharParts()
                        if not (root and hum and hum.Health > 0) then break end
                        local rem = math.max(0, math.ceil(w.lootUntil - os.clock()))
                        State.WindyStatus = string.format("🌪️ Dropy poz.%d (%ds)", w.levels, rem)
                        -- Do NOT filter out drop tokens by wind zones during the post-kill loot window!
                        local tok = State._windy.findPriorityDrop(center, 65, nil)
                        if tok and tok.Parent then
                            local tp = tok.Position
                            local dest = Vector3.new(tp.X, center.Y, tp.Z)
                            local flatDist = (Vector2.new(root.Position.X - dest.X, root.Position.Z - dest.Z)).Magnitude
                            if flatDist <= 6.5 then
                                State._tokPrio.touchOnce(root, tok)
                            end
                            if flatDist <= 2.4 then
                                State._tokPrio.collectTouch(root, hum, tok, dest)
                            else
                                State._tokPrio.stepMove(root, hum, dest, dest, 95)
                            end
                        else
                            local t = os.clock() * 2.8
                            local oPt = Vector3.new(center.X + math.cos(t) * 18, center.Y, center.Z + math.sin(t) * 18)
                            State._tokPrio.stepMove(root, hum, oPt, oPt, 95)
                        end
                        RunService.Heartbeat:Wait()
                    end
                end

                State._windy.step = function()
                    local w = State._windy
                    if not (w.busy and w.field) then return end
                    local fPos, fSize = getFieldBounds(w.field)
                    if not fPos then
                        w.busy = false
                        w.field = nil
                        w.targetPos = nil
                        w.model = nil
                        return
                    end
                    State.SelectedField = w.field
                    local standY = getFieldStandY(fPos, fSize)
                    local root, hum = getCharParts()
                    if not (root and hum and hum.Health > 0) then return end

                    if w.isCloud then
                        local cPos = w.targetPos or Vector3.new(fPos.X, standY, fPos.Z)
                        State.WindyStatus = "🌪️ Budzę chmurę: " .. tostring(w.field)
                        local dist = (Vector2.new(root.Position.X - cPos.X, root.Position.Z - cPos.Z)).Magnitude
                        if dist > 6.0 then
                            glideToPos(Vector3.new(cPos.X, cPos.Y - 1.5, cPos.Z), 145, function()
                                return not State.AutoWindy or BusyWithPlanter or BusyWithQuestAction
                            end)
                        elseif w.model and w.model.Parent and type(firetouchinterest) == "function" then
                            local bp = w.model:IsA("BasePart") and w.model or w.model:FindFirstChildWhichIsA("BasePart", true)
                            if bp then
                                pcall(firetouchinterest, root, bp, 0)
                                pcall(firetouchinterest, root, bp, 1)
                            end
                        end
                        return
                    end

                    local center = Vector3.new(fPos.X, standY, fPos.Z)
                    local fDist = (Vector2.new(root.Position.X - center.X, root.Position.Z - center.Z)).Magnitude
                    if fDist > math.max(fSize.X, fSize.Z) * 0.65 + 22 then
                        State.WindyStatus = "🌪️ Lecę: " .. tostring(w.field)
                        local retPt = w.targetPos and Vector3.new(
                            math.clamp(w.targetPos.X, fPos.X - fSize.X * 0.44, fPos.X + fSize.X * 0.44),
                            standY - 3.2,
                            math.clamp(w.targetPos.Z, fPos.Z - fSize.Z * 0.44, fPos.Z + fSize.Z * 0.44)
                        ) or Vector3.new(fPos.X, standY - 3.2, fPos.Z)
                        glideToPos(retPt, 150, function() return not State.AutoWindy or BusyWithPlanter or BusyWithQuestAction end)
                        return
                    end

                    local loopEnd = os.clock() + 1.0
                    local prevT = os.clock()
                    local safeGoal = nil
                    local lastScan = 0
                    local lastZoneAt = 0
                    local zones = {}

                    while Active and State.AutoWindy and not BusyWithPlanter and not BusyWithQuestAction and not State.ForceConvert and os.clock() < loopEnd do
                        if w.model and not w.model.Parent then break end
                        root, hum = getCharParts()
                        if not (root and hum and hum.Health > 0) then break end

                        local livePos = w.targetPos
                        local hp, maxHp = nil, nil
                        if w.model and w.model.Parent then
                            local pp = w.model.PrimaryPart or w.model:FindFirstChild("HumanoidRootPart") or w.model:FindFirstChild("Torso") or w.model:FindFirstChildWhichIsA("BasePart")
                            if pp then
                                livePos = pp.Position
                                w.prevPos = w.targetPos or livePos
                                w.targetPos = livePos
                            end
                            local mHum = w.model:FindFirstChildOfClass("Humanoid")
                            if mHum then
                                hp, maxHp = mHum.Health, mHum.MaxHealth
                            end
                        end

                        -- Detect HP reset / level-up inside combat loop immediately
                        if hp and maxHp and maxHp > 0 then
                            local hadLow = w.lastHp and w.lastMaxHp and w.lastMaxHp > 0 and (w.lastHp <= w.lastMaxHp * 0.25)
                            local jumpedFull = (hp >= maxHp * 0.75)
                            local maxRose = w.lastMaxHp and (maxHp > w.lastMaxHp * 1.05)
                            if (hadLow and jumpedFull) or maxRose or (hp <= 0) then
                                w.levels = w.levels + 1
                                w.lootPos = w.prevPos or livePos
                                w.lootField = w.field
                                w.lootUntil = os.clock() + 10.0
                                w.lastHp, w.lastMaxHp = hp, maxHp
                                State.WindyStatus = string.format("🌪️ Dropy poz.%d (10s)", w.levels)
                                return
                            end
                            w.lastHp, w.lastMaxHp = hp, maxHp
                            -- Snapshot existing bee tokens while Windy is healthy so lootRing grabs ONLY fresh Windy drops + Token Links!
                            if maxHp > 0 and (hp / maxHp) >= 0.35 and (os.clock() - (w.lastSnapAt or 0)) >= 1.2 then
                                w.lastSnapAt = os.clock()
                                w.snapshotPreDrops()
                            end
                        end

                        local hpPct = (hp and maxHp and maxHp > 0) and math.floor((hp / maxHp) * 100 + 0.5) or -1
                        if hpPct >= 0 then
                            State.WindyStatus = string.format("🌪️ %s (%d%%)", tostring(w.field):sub(1, 10), hpPct)
                        else
                            State.WindyStatus = "🌪️ " .. tostring(w.field)
                        end

                        local now = os.clock()
                        local dt = math.min(now - prevT, 0.033)
                        prevT = now
                        if (now - lastZoneAt) >= 0.05 then
                            lastZoneAt = now
                            zones = State._windy.getDangerZones(livePos, fPos, fSize)
                        end
                        local curPos = root.Position
                        -- Only break back to glide if genuinely knocked far outside the field (no bouncy rubberband!)
                        if math.abs(curPos.X - fPos.X) > (fSize.X * 0.72 + 12) or math.abs(curPos.Z - fPos.Z) > (fSize.Z * 0.72 + 12) then
                            break
                        end
                        local clrNow = State._vicious.minClearance(curPos, zones)

                        if clrNow < 1.5 or not safeGoal or (now - lastScan) >= 0.22 or State._vicious.minClearance(safeGoal, zones) < 0.2 then
                            lastScan = now
                            if clrNow < 1.5 then
                                safeGoal = State._windy.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                            else
                                local tok, tokPos = findNearestFieldToken(fPos, fSize, curPos, zones)
                                local tokNearW = (not livePos) or (tokPos and (Vector2.new(tokPos.X - livePos.X, tokPos.Z - livePos.Z)).Magnitude <= 34.0)
                                if tok and tokPos and tokNearW and State._vicious.minClearance(tokPos, zones) >= 0.5 then
                                    safeGoal = Vector3.new(tokPos.X, standY, tokPos.Z)
                                else
                                    safeGoal = State._windy.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                                end
                            end
                        end

                        if safeGoal then
                            local diff = Vector3.new(safeGoal.X - curPos.X, standY - curPos.Y, safeGoal.Z - curPos.Z)
                            local step = math.min(142 * dt, 4.8)
                            local nextPos = (diff.Magnitude <= step) and Vector3.new(safeGoal.X, standY, safeGoal.Z) or (curPos + diff.Unit * step)
                            nextPos = Vector3.new(
                                math.clamp(nextPos.X, fPos.X - fSize.X * 0.45, fPos.X + fSize.X * 0.45),
                                standY,
                                math.clamp(nextPos.Z, fPos.Z - fSize.Z * 0.45, fPos.Z + fSize.Z * 0.45)
                            )
                            if State._vicious.minClearance(nextPos, zones) < clrNow and clrNow < 4.0 then
                                local alt = State._windy.findSafeSpot(fPos, fSize, standY, curPos, zones, livePos)
                                if alt then
                                    safeGoal = alt
                                    local aDiff = Vector3.new(alt.X - curPos.X, standY - curPos.Y, alt.Z - curPos.Z)
                                    nextPos = (aDiff.Magnitude <= step) and alt or (curPos + aDiff.Unit * step)
                                end
                            end
                            State._tokPrio.stepMove(root, hum, nextPos, safeGoal, 95)
                        end
                        RunService.Heartbeat:Wait()
                    end
                    State._setWalkAnim(hum, false)
                end
            end

            if State.AutoWindy and not BusyWithPlanter and not BusyWithQuestAction then
                local w = State._windy
                if w.lootUntil > 0 then
                    if os.clock() < w.lootUntil then
                        w.lootRing()
                        return
                    end
                    w.lootUntil = 0
                    w.lootPos = nil
                    w.lootField = nil
                    w.lastHp = nil
                    w.lastMaxHp = nil
                end
                local unlockedW = getUnlockedBeeCount(fetchPlayerStatsSafe())
                local wField, wPos, wCloud, wModel, wHp, wMaxHp = w.find(unlockedW)
                if wField then
                    if not w.busy then
                        State._meteor.busy = false
                        State._firefly.busy = false
                        PuffState.busy = false
                        State._bloom.busy = false
                        BusyWithSprout = false
                        SproutState.lootUntil = 0
                        State._sprinkler.lastField = nil
                    end
                    -- Detect level-up between scans (HP reset OR teleported > 45 studs to a new field)
                    if not wCloud and w.wasFighting then
                        local jumpedDist = (w.prevPos and wPos) and (wPos - w.prevPos).Magnitude or 0
                        local hadLow = w.lastHp and w.lastMaxHp and w.lastMaxHp > 0 and (w.lastHp <= w.lastMaxHp * 0.25)
                        local jumpedFull = wHp and wMaxHp and wMaxHp > 0 and (wHp >= wMaxHp * 0.75)
                        local maxRose = w.lastMaxHp and wMaxHp and (wMaxHp > w.lastMaxHp * 1.05)
                        if (hadLow and jumpedFull) or maxRose or (jumpedDist > 45) then
                            w.levels = w.levels + 1
                            w.lootPos = w.prevPos or wPos
                            w.lootField = w.field or wField
                            w.lootUntil = os.clock() + 10.0
                            w.lastHp, w.lastMaxHp = wHp, wMaxHp
                            w.prevPos = wPos
                            w.field = wField
                            w.targetPos = wPos
                            w.model = wModel
                            w.lootRing()
                            return
                        end
                    end
                    w.busy = true
                    w.prevPos = w.targetPos or wPos
                    w.field = wField
                    w.targetPos = wPos
                    w.isCloud = wCloud == true
                    w.model = wModel
                    if not w.isCloud then
                        w.wasFighting = true
                        if wHp and wMaxHp then w.lastHp, w.lastMaxHp = wHp, wMaxHp end
                    end
                    w.step()
                    return
                elseif w.busy and w.wasFighting and (w.prevPos or w.field) then
                    w.levels = w.levels + 1
                    w.wasFighting = false
                    w.model = nil
                    w.isCloud = false
                    w.lootPos = w.prevPos or w.targetPos
                    w.lootField = w.field
                    w.lootUntil = os.clock() + 10.0
                    w.lootRing()
                    return
                elseif w.busy then
                    w.busy = false
                    w.field = nil
                    w.targetPos = nil
                    w.prevPos = nil
                    w.isCloud = false
                    w.wasFighting = false
                    w.model = nil
                    w.lastHp = nil
                    w.lastMaxHp = nil
                    State.SelectedField = State.SavedField or State.SelectedField
                    State.WindyStatus = string.format("Windy: Szukam... (#%d)", w.levels)
                else
                    State.WindyStatus = string.format("Windy: Szukam... (#%d)", w.levels)
                end
            elseif not State.AutoWindy then
                if State._windy.busy or State._windy.lootUntil > 0 then
                    State._windy.busy = false
                    State._windy.field = nil
                    State._windy.targetPos = nil
                    State._windy.prevPos = nil
                    State._windy.isCloud = false
                    State._windy.wasFighting = false
                    State._windy.lootUntil = 0
                    State._windy.lootPos = nil
                    State._windy.lootField = nil
                    State._windy.lastHp = nil
                    State._windy.lastMaxHp = nil
                    State._windy.model = nil
                end
                State.WindyStatus = "Windy: OFF"
            end

            -- Priority 2A3: Auto Runes / Field Anomalies (Bamboo Shoots live-scanned; Sunflower Beams & Rose Brambles hooks ready)
            if not State._runes.stepBamboo then
                State._runes.getShootPos = function(shoot)
                    if not shoot then return nil end
                    local stalk = shoot:FindFirstChild("Stalk") or shoot:FindFirstChildWhichIsA("BasePart", true)
                    if stalk and stalk:IsA("BasePart") then return stalk.Position end
                    local okPv, pv = pcall(function() return shoot:GetPivot() end)
                    if okPv and pv then return pv.Position end
                    return nil
                end

                State._runes.getShootTopPos = function(shoot)
                    if not shoot then return nil end
                    local bestX, bestY, bestZ = nil, nil, nil
                    for _, d in ipairs(shoot:GetDescendants()) do
                        if d:IsA("BasePart") then
                            local cf, sz = d.CFrame, d.Size
                            -- Account for rotated Stalk (e.g. Size = (8.9, 5.0, 54.9)) using world Y half-extent
                            local halfY = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) * 0.5
                            local topY = cf.Position.Y + halfY
                            if not bestY or topY > bestY then
                                bestX, bestY, bestZ = cf.Position.X, topY, cf.Position.Z
                            end
                        end
                    end
                    if bestY then
                        return Vector3.new(bestX, bestY + 3.5, bestZ)
                    end
                    local okB, cf, sz = pcall(function() return shoot:GetBoundingBox() end)
                    if okB and cf and sz then
                        local halfY = (math.abs(cf.RightVector.Y) * sz.X + math.abs(cf.UpVector.Y) * sz.Y + math.abs(cf.LookVector.Y) * sz.Z) * 0.5
                        return Vector3.new(cf.Position.X, cf.Position.Y + halfY + 3.5, cf.Position.Z)
                    end
                    local p = State._runes.getShootPos(shoot)
                    if p then return Vector3.new(p.X, p.Y + 30.0, p.Z) end
                    return nil
                end

                State._runes.stepBamboo = function(bm)
                    local rn = State._runes
                    local fPos, fSize = getFieldBounds("Bamboo Field")
                    if not (fPos and fSize) then return false end
                    if rn.bambooRef ~= bm then
                        rn.bambooRef = bm
                        rn.bambooVisited = setmetatable({}, { __mode = "k" })
                    end
                    local visited = rn.bambooVisited or {}
                    rn.bambooVisited = visited

                    local standY = getFieldStandY(fPos, fSize)
                    local pending = {}
                    local doneShoots = {}

                    for _, ch in ipairs(bm:GetChildren()) do
                        if ch:IsA("Model") and ch.Name:find("BambooShoot", 1, true) then
                            local isSolid = ch:GetAttribute("Solid") == true
                            local isTok = ch:GetAttribute("TokenShoot") == true
                            local need = tonumber(ch:GetAttribute("Need")) or 1
                            local meter = tonumber(ch:GetAttribute("Meter")) or 0
                            local col = tonumber(ch:GetAttribute("Column")) or 99
                            local topPos = rn.getShootTopPos(ch)
                            local topY = topPos and topPos.Y or standY
                            if not isSolid and meter < need then
                                table.insert(pending, { obj = ch, col = col, rem = need - meter, need = need, meter = meter })
                            else
                                table.insert(doneShoots, { obj = ch, col = col, isTok = isTok, topPos = topPos, topY = topY })
                            end
                        end
                    end

                    -- Phase 1: Fill ALL uncompleted shoots strictly in order (Column 1 -> 4, lowest remaining meter first)
                    if #pending > 0 then
                        rn.grabbingTop = false
                        table.sort(pending, function(a, b)
                            if a.col ~= b.col then return a.col < b.col end
                            return a.rem < b.rem
                        end)
                        local tgt = pending[1]
                        local sPos = rn.getShootPos(tgt.obj)
                        if not sPos then return false end
                        State.SelectedField = "Bamboo Field"
                        local root, hum = getCharParts()
                        if not (root and hum and hum.Health > 0) then return true end
                        local goal = Vector3.new(sPos.X, standY, sPos.Z)
                        local fDist = (Vector2.new(root.Position.X - goal.X, root.Position.Z - goal.Z)).Magnitude
                        State.RunesStatus = string.format("🎋 Wbijam Kol.%d (%s/%s)", tgt.col, formatNum(tgt.meter), formatNum(tgt.need))
                        State.Status = string.format("🎋 Bamboo Shoots: Kol.%d (%s/%s) | zostało: %d", tgt.col, formatNum(tgt.meter), formatNum(tgt.need), #pending)
                        if not isInsideField(root.Position, fPos, fSize, 0.56) or fDist > 26 then
                            setCollectorActive(false)
                            glideToPos(Vector3.new(goal.X, standY - 3.2, goal.Z), 150, function()
                                return (not Active) or (not State.AutoRunes) or (not bm.Parent) or State.ForceConvert
                            end)
                            return true
                        end
                        setCollectorActive(true, hum)
                        if State.AutoSprinkler and not State._sprinkler.busy and State._sprinkler.lastField ~= "Bamboo Field" then
                            State._sprinkler.place3("Bamboo Field", fPos, fSize, true)
                        end
                        local endT = os.clock() + 0.75
                        local zones = getActiveDangerZones()
                        while Active and State.AutoRunes and bm.Parent and tgt.obj.Parent and os.clock() < endT do
                            if tgt.obj:GetAttribute("Solid") == true then break end
                            local mNow = tonumber(tgt.obj:GetAttribute("Meter")) or 0
                            local nNow = tonumber(tgt.obj:GetAttribute("Need")) or 1
                            if mNow >= nNow then break end
                            local polR, capR = getCoreStats()
                            if State.AutoConvert and capR > 0 and polR >= capR * 0.99 then break end
                            root, hum = getCharParts()
                            if not (root and hum and hum.Health > 0) then break end
                            local nearTok = select(1, findNearestAnyToken(goal, 18, zones))
                            if nearTok and nearTok.Parent then
                                local ntp = nearTok.Position
                                local ndest = Vector3.new(ntp.X, standY, ntp.Z)
                                local fd = (Vector2.new(root.Position.X - ndest.X, root.Position.Z - ndest.Z)).Magnitude
                                if fd <= 6.0 then State._tokPrio.touchOnce(root, nearTok) end
                                if fd <= 2.4 then
                                    State._tokPrio.collectTouch(root, hum, nearTok, ndest)
                                else
                                    State._tokPrio.stepMove(root, hum, ndest, ndest, 95)
                                end
                            else
                                local ang = os.clock() * 3.0
                                local oPt = Vector3.new(goal.X + math.cos(ang) * 7, standY, goal.Z + math.sin(ang) * 7)
                                State._tokPrio.stepMove(root, hum, oPt, oPt, 95)
                            end
                            RunService.Heartbeat:Wait()
                        end
                        return true
                    end

                    -- Phase 2: All shoots are filled! Fly across tops from LOWEST to HIGHEST, collecting each token up to the final reward token
                    local particles = workspace:FindFirstChild("Particles")
                    local topTok = particles and particles:FindFirstChild("BambooMinigameToken")
                    local lockPart = particles and particles:FindFirstChild("BambooMinigameLock")
                    table.sort(doneShoots, function(a, b)
                        if a.isTok ~= b.isTok then return not a.isTok end
                        if a.col ~= b.col then return a.col < b.col end
                        return a.topY < b.topY
                    end)

                    local nextTop = nil
                    for _, ds in ipairs(doneShoots) do
                        if not visited[ds.obj] and ds.topPos then
                            nextTop = ds
                            break
                        end
                    end

                    if nextTop and not nextTop.isTok then
                        rn.grabbingTop = true
                        State.SelectedField = "Bamboo Field"
                        State.RunesStatus = string.format("🎋 Parkour Kol.%d...", nextTop.col)
                        State.Status = string.format("🎋 Bamboo Shoots: lecę na szczyt Kol.%d!", nextTop.col)
                        local tp = nextTop.topPos
                        local okMove = glideToPos(tp, 150, function()
                            return (not Active) or (not State.AutoRunes) or (not bm.Parent)
                        end)
                        if okMove then
                            local root, hum = getCharParts()
                            if root and hum and hum.Health > 0 then
                                State._setPlatformStand(hum, false)
                                local grabEnd = os.clock() + 0.9
                                local zones = getActiveDangerZones()
                                while Active and State.AutoRunes and bm.Parent and os.clock() < grabEnd do
                                    root, hum = getCharParts()
                                    if not (root and hum and hum.Health > 0) then break end
                                    local topDrop = select(1, findNearestAnyToken(tp, 16, zones))
                                    local holdPos = tp
                                    if topDrop and topDrop.Parent then
                                        holdPos = Vector3.new(topDrop.Position.X, math.max(tp.Y, topDrop.Position.Y), topDrop.Position.Z)
                                        State._tokPrio.touchOnce(root, topDrop)
                                    end
                                    pcall(function() root.CFrame = CFrame.new(holdPos) end)
                                    zeroVel(root)
                                    RunService.Heartbeat:Wait()
                                end
                                setCharNoclip(false)
                            end
                            visited[nextTop.obj] = true
                        end
                        rn.grabbingTop = false
                        return true
                    end

                    -- Phase 3: Final reward token on top of the last/highest TokenShoot
                    local tokShootEntry = (nextTop and nextTop.isTok) and nextTop or nil
                    local tokShootLocked = tokShootEntry and (tokShootEntry.obj:GetAttribute("Locked") == true) or false
                    local hasTopTok = (topTok and topTok:IsA("BasePart")) == true
                    local canGrabFinal = (hasTopTok and (not lockPart or not tokShootLocked))
                        or (tokShootEntry ~= nil and not tokShootLocked)
                    if canGrabFinal then
                        rn.grabbingTop = true
                        State.SelectedField = "Bamboo Field"
                        State.RunesStatus = "🎋 Lecę po główny token!"
                        State.Status = "🎋 Bamboo Anomaly: lecę po główny token na szczycie!"
                        local tp = hasTopTok and topTok.Position or tokShootEntry.topPos
                        local okMove = glideToPos(Vector3.new(tp.X, tp.Y + 0.5, tp.Z), 155, function()
                            return (not Active) or (not State.AutoRunes) or (not bm.Parent)
                        end)
                        if okMove then
                            local root, hum = getCharParts()
                            if root and hum and hum.Health > 0 then
                                State._setPlatformStand(hum, false)
                                local touchEnd = os.clock() + 1.8
                                local zones = getActiveDangerZones()
                                while Active and State.AutoRunes and bm.Parent and os.clock() < touchEnd do
                                    root, hum = getCharParts()
                                    if not (root and hum and hum.Health > 0) then break end
                                    local curTop = particles and particles:FindFirstChild("BambooMinigameToken")
                                    if curTop and curTop:IsA("BasePart") then
                                        tp = curTop.Position
                                        pcall(function() root.CFrame = CFrame.new(tp.X, tp.Y + 0.5, tp.Z) end)
                                        zeroVel(root)
                                        if type(firetouchinterest) == "function" then
                                            pcall(firetouchinterest, root, curTop, 0)
                                            pcall(firetouchinterest, root, curTop, 1)
                                        end
                                    else
                                        local topDrop = select(1, findNearestAnyToken(tp, 16, zones))
                                        if topDrop and topDrop.Parent then
                                            tp = topDrop.Position
                                            State._tokPrio.touchOnce(root, topDrop)
                                        end
                                        pcall(function() root.CFrame = CFrame.new(tp.X, tp.Y + 0.5, tp.Z) end)
                                        zeroVel(root)
                                        if hasTopTok and not topTok.Parent then break end
                                    end
                                    RunService.Heartbeat:Wait()
                                end
                                setCharNoclip(false)
                            end
                            if tokShootEntry then
                                visited[tokShootEntry.obj] = true
                            end
                            local stillTok = particles and particles:FindFirstChild("BambooMinigameToken")
                            if not stillTok or tokShootEntry then
                                rn.completed = (rn.completed or 0) + 1
                                rn.lastMode = nil
                                rn.lootField = "Bamboo Field"
                                rn.lootUntil = os.clock() + 10.0
                                State.RunesStatus = "🎋 Dropy: Bamboo (10s)"
                            end
                        end
                        rn.grabbingTop = false
                        return true
                    end

                    rn.grabbingTop = false
                    -- Fallback: circle Bamboo Field waiting for next shoot or lock release
                    farmOneCycleOnField("Bamboo Field", "🎋 RUNA | ")
                    return true
                end

                State._runes.stepSunflower = function(sf)
                    local fPos, fSize = getFieldBounds("Sunflower Field")
                    if not (fPos and fSize) then return false end
                    local standY = getFieldStandY(fPos, fSize)
                    local srvNow = workspace:GetServerTimeNow()
                    local lvl = tonumber(sf:GetAttribute("Level")) or 1
                    local need = tonumber(sf:GetAttribute("Need")) or 0
                    local meter = tonumber(sf:GetAttribute("Meter")) or 0
                    State.SelectedField = "Sunflower Field"
                    State.RunesStatus = string.format("🌻 Lvl%d (%s/%s)", lvl, formatNum(meter), formatNum(need))
                    State.Status = string.format("🌻 Sunflower Beams Lvl %d (%s/%s)", lvl, formatNum(meter), formatNum(need))

                    local root, hum = getCharParts()
                    if not (root and hum and hum.Health > 0) then return true end
                    if not isInsideField(root.Position, fPos, fSize, 0.58) then
                        setCollectorActive(false)
                        glideToPos(Vector3.new(fPos.X, standY - 3.2, fPos.Z), 150, function()
                            return (not Active) or (not State.AutoRunes) or (not sf.Parent) or State.ForceConvert
                        end)
                        return true
                    end

                    local function readBeamState(beam)
                        local on = beam:GetAttribute("On") == true
                        local dark = beam:GetAttribute("Dark") == true
                        local rage = tonumber(beam:GetAttribute("Rage")) or 0
                        local ragePath = tostring(beam:GetAttribute("RagePath") or "")
                        local redAttr = (beam:GetAttribute("Red") == true) or (beam:GetAttribute("Bad") == true) or (beam:GetAttribute("Evil") == true) or (beam:GetAttribute("Danger") == true)
                        local big = beam:GetAttribute("Big") == true
                        local rad = tonumber(beam:GetAttribute("Radius")) or 8.0
                        local pos = beam:GetAttribute("Pos")
                        local vel = beam:GetAttribute("Vel")
                        local at = tonumber(beam:GetAttribute("At"))
                        local centre = beam:FindFirstChild("Centre")
                        local centrePart = (centre and centre:IsA("BasePart") and centre) or (centre and centre:IsA("ObjectValue") and centre.Value and centre.Value:IsA("BasePart") and centre.Value) or nil
                        if typeof(pos) ~= "Vector3" and centrePart then
                            pos = centrePart.Position
                        end
                        if typeof(pos) == "Vector3" and typeof(vel) == "Vector3" and at then
                            local dt = math.clamp(srvNow - at, 0, 1.0)
                            pos = Vector3.new(pos.X + vel.X * dt, standY, pos.Z + vel.Z * dt)
                        elseif typeof(pos) == "Vector3" then
                            pos = Vector3.new(pos.X, standY, pos.Z)
                        end
                        local isBad = dark or redAttr or (rage > 0) or (ragePath ~= "")
                        if not isBad and centrePart and centrePart.Color then
                            local c = centrePart.Color
                            if c.R > 0.65 and c.G < 0.45 and c.B < 0.45 then
                                isBad = true
                            end
                        end
                        return on, isBad, big, rad, pos
                    end

                    setCollectorActive(true, hum)
                    if State.AutoSprinkler and not State._sprinkler.busy and State._sprinkler.lastField ~= "Sunflower Field" then
                        State._sprinkler.place3("Sunflower Field", fPos, fSize, true)
                    end
                    local endT = os.clock() + 0.65
                    while Active and State.AutoRunes and sf.Parent and sf:GetAttribute("Live") ~= false and sf:GetAttribute("Ending") ~= true and os.clock() < endT do
                        local polS, capS = getCoreStats()
                        if State.AutoConvert and capS > 0 and polS >= capS * 0.99 then break end
                        root, hum = getCharParts()
                        if not (root and hum and hum.Health > 0) then break end
                        srvNow = workspace:GetServerTimeNow()

                        local zones = getActiveDangerZones()
                        local redVisuals = {}
                        local whiteVisuals = {}
                        local localVis = workspace:FindFirstChild("Particles") and workspace.Particles:FindFirstChild("SunflowerBeamsAnomalyLocal")
                        if localVis then
                            for _, ch in ipairs(localVis:GetChildren()) do
                                if ch:IsA("BasePart") and ch.Name:find("Circle", 1, true) then
                                    local bmObj = ch:FindFirstChildWhichIsA("Beam", true)
                                    local c = nil
                                    if bmObj and bmObj.Color and bmObj.Color.Keypoints and bmObj.Color.Keypoints[1] then
                                        c = bmObj.Color.Keypoints[1].Value
                                    end
                                    local cPos = Vector3.new(ch.Position.X, standY, ch.Position.Z)
                                    local beamIdx = ch.Name:match("(%d+)")
                                    local beamAttrObj = beamIdx and sf:FindFirstChild("Beam" .. beamIdx)
                                    local rad = (beamAttrObj and tonumber(beamAttrObj:GetAttribute("Radius"))) or 11.0
                                    if c and c.R > 0.70 and c.G < 0.45 and c.B < 0.45 then
                                        table.insert(zones, { pos = cPos, r = rad + 6.5 })
                                        table.insert(redVisuals, { pos = cPos, r = rad + 6.5, idx = beamIdx })
                                    elseif c and c.R > 0.75 and c.G > 0.75 and c.B > 0.65 then
                                        table.insert(whiteVisuals, { pos = cPos, r = rad, idx = beamIdx })
                                    end
                                end
                            end
                        end

                        local bestBeamPos, bestRad, bestScore = nil, 8, -1e9
                        local curPos = root.Position
                        for _, ch in ipairs(sf:GetChildren()) do
                            if ch.Name:find("Beam", 1, true) then
                                local on, isBad, big, rad, bPos = readBeamState(ch)
                                if on and bPos then
                                    local bIdx = ch.Name:match("(%d+)")
                                    if not isBad then
                                        for _, rv in ipairs(redVisuals) do
                                            if (bIdx and rv.idx and bIdx == rv.idx)
                                                or (Vector2.new(bPos.X - rv.pos.X, bPos.Z - rv.pos.Z)).Magnitude <= (rad + 4.0) then
                                                isBad = true
                                                break
                                            end
                                        end
                                    end
                                    if isBad then
                                        table.insert(zones, { pos = bPos, r = rad + 6.5 })
                                    else
                                        local d = (Vector2.new(curPos.X - bPos.X, curPos.Z - bPos.Z)).Magnitude
                                        local sc = (big and 60 or 0) + rad * 1.5 - d * 0.8
                                        if sc > bestScore then
                                            bestScore = sc
                                            bestBeamPos = bPos
                                            bestRad = rad
                                        end
                                    end
                                end
                            end
                        end

                        -- Fallback to visual white circles if attribute match was empty
                        if not bestBeamPos then
                            for _, wv in ipairs(whiteVisuals) do
                                if State._vicious.minClearance(wv.pos, zones) >= 0.5 then
                                    local d = (Vector2.new(curPos.X - wv.pos.X, curPos.Z - wv.pos.Z)).Magnitude
                                    local sc = wv.r * 1.5 - d * 0.8
                                    if sc > bestScore then
                                        bestScore = sc
                                        bestBeamPos = wv.pos
                                        bestRad = wv.r
                                    end
                                end
                            end
                        end

                        if bestBeamPos then
                            local target = Vector3.new(
                                math.clamp(bestBeamPos.X, fPos.X - fSize.X * 0.46, fPos.X + fSize.X * 0.46),
                                standY,
                                math.clamp(bestBeamPos.Z, fPos.Z - fSize.Z * 0.46, fPos.Z + fSize.Z * 0.46)
                            )
                            local nearTok = select(1, findNearestAnyToken(target, math.max(5, bestRad - 1.5), zones))
                            if nearTok and nearTok.Parent then
                                local ntp = nearTok.Position
                                local ndest = Vector3.new(ntp.X, standY, ntp.Z)
                                local fd = (Vector2.new(curPos.X - ndest.X, curPos.Z - ndest.Z)).Magnitude
                                if fd <= 6.0 then State._tokPrio.touchOnce(root, nearTok) end
                                if fd <= 2.4 then
                                    State._tokPrio.collectTouch(root, hum, nearTok, ndest)
                                else
                                    State._tokPrio.stepMove(root, hum, ndest, ndest, 95)
                                end
                            else
                                local safePt = pushPosSafeFromDanger(target, fPos, fSize, zones)
                                State._tokPrio.stepMove(root, hum, safePt, safePt, 95)
                            end
                        else
                            -- No white beams active right now: hold at the safest spot furthest from all red beams!
                            local safeWait = Vector3.new(fPos.X, standY, fPos.Z)
                            local bestClr = -9999
                            local halfX = fSize.X * 0.44
                            local halfZ = fSize.Z * 0.44
                            for x = fPos.X - halfX, fPos.X + halfX, math.max(8, halfX * 2 / 6) do
                                for z = fPos.Z - halfZ, fPos.Z + halfZ, math.max(8, halfZ * 2 / 6) do
                                    local cand = Vector3.new(x, standY, z)
                                    local clr = State._vicious.minClearance(cand, zones)
                                    if clr > bestClr then
                                        bestClr = clr
                                        safeWait = cand
                                    end
                                end
                            end
                            State._tokPrio.stepMove(root, hum, safeWait, safeWait, 95)
                        end
                        RunService.Heartbeat:Wait()
                    end
                    return true
                end
            end

            if State.AutoRunes and not BusyWithPlanter and not BusyWithQuestAction then
                if (State._runes.lootUntil or 0) > 0 then
                    local rem = math.ceil(State._runes.lootUntil - os.clock())
                    if rem > 0 and State._runes.lootField then
                        local lIcon = (State._runes.lootField == "Bamboo Field") and "🎋" or "🌻"
                        State.RunesStatus = string.format("%s Dropy: %s (%ds)", lIcon, tostring(State._runes.lootField):sub(1, 9), rem)
                        farmOneCycleOnField(State._runes.lootField, string.format("%s Dropy %ds | ", lIcon, rem))
                        return
                    end
                    State._runes.lootUntil = 0
                    State._runes.lootField = nil
                    State._runes.busy = false
                    State._runes.lastMode = nil
                    State.SelectedField = State.SavedField or State.SelectedField
                    State.RunesStatus = string.format("Runes: Szukam... (#%d)", State._runes.completed)
                end
                local hFolder = workspace:FindFirstChild("Happenings")
                local bm = hFolder and hFolder:FindFirstChild("BambooMinigame")
                local sf = hFolder and hFolder:FindFirstChild("SunflowerBeamsAnomaly")
                if sf and sf:GetAttribute("Live") ~= false and sf:GetAttribute("Ending") ~= true then
                    if not State._runes.busy then
                        State._meteor.busy = false
                        State._firefly.busy = false
                        PuffState.busy = false
                        State._bloom.busy = false
                        BusyWithSprout = false
                        SproutState.lootUntil = 0
                        State._sprinkler.lastField = nil
                    end
                    State._runes.busy = true
                    State._runes.lastMode = "sunflower"
                    State._runes.grabbingTop = false
                    State._runes.stepSunflower(sf)
                    return
                elseif bm then
                    if not State._runes.busy then
                        State._meteor.busy = false
                        State._firefly.busy = false
                        PuffState.busy = false
                        State._bloom.busy = false
                        BusyWithSprout = false
                        SproutState.lootUntil = 0
                        State._sprinkler.lastField = nil
                    end
                    State._runes.busy = true
                    State._runes.lastMode = "bamboo"
                    State._runes.stepBamboo(bm)
                    return
                elseif State._runes.busy and State._runes.lastMode == "sunflower" then
                    -- Sunflower Beams finished: loot tokens on Sunflower Field for 20 seconds!
                    State._runes.lastMode = nil
                    State._runes.completed = (State._runes.completed or 0) + 1
                    State._runes.lootField = "Sunflower Field"
                    State._runes.lootUntil = os.clock() + 20.0
                    State.RunesStatus = "🌻 Dropy: Sunflower (20s)"
                    farmOneCycleOnField("Sunflower Field", "🌻 Dropy 20s | ")
                    return
                elseif State._runes.busy and State._runes.lastMode == "bamboo" then
                    -- Bamboo minigame finished: loot tokens on Bamboo Field for 10 seconds!
                    State._runes.lastMode = nil
                    State._runes.completed = (State._runes.completed or 0) + 1
                    State._runes.lootField = "Bamboo Field"
                    State._runes.lootUntil = os.clock() + 10.0
                    State.RunesStatus = "🎋 Dropy: Bamboo (10s)"
                    farmOneCycleOnField("Bamboo Field", "🎋 Dropy 10s | ")
                    return
                elseif State._runes.busy then
                    State._runes.busy = false
                    State._runes.lastMode = nil
                    State._runes.grabbingTop = false
                    State.SelectedField = State.SavedField or State.SelectedField
                    State.RunesStatus = string.format("Runes: Szukam... (#%d)", State._runes.completed)
                else
                    State.RunesStatus = string.format("Runes: Szukam... (#%d)", State._runes.completed)
                end
            elseif not State.AutoRunes then
                if State._runes.busy or State._runes.grabbingTop or (State._runes.lootUntil or 0) > 0 then
                    State._runes.busy = false
                    State._runes.lastMode = nil
                    State._runes.lootUntil = 0
                    State._runes.lootField = nil
                    State._runes.grabbingTop = false
                end
                State.RunesStatus = "Runes: OFF"
            end

            -- Priority 2B: Auto Meteor Shower (1 locked circle -> wait impact -> 2s loot -> next circle)
            if State.AutoMeteor and not BusyWithPlanter and not BusyWithQuestAction then
                local m = State._meteor
                local statsM = fetchPlayerStatsSafe()
                local unlockedM = getUnlockedBeeCount(statsM)
                if m.busy then
                    if m.lootUntil > 0 then
                        if os.clock() < m.lootUntil then
                            m.lootLoop()
                            return
                        end
                        m.lootUntil = 0
                        m.lootPos = nil
                        local nxtObj, nxtField, nxtPos = m.findCircle(unlockedM)
                        if nxtObj and nxtField then
                            m.target = nxtObj
                            m.field = nxtField
                            m.targetPos = nxtPos
                            m.waitStart = os.clock()
                            m.step()
                            return
                        end
                        m.busy = false
                        m.field = nil
                        m.targetPos = nil
                        State.SelectedField = State.SavedField or State.SelectedField
                        State.MeteorStatus = string.format("Meteor: Szukam... (#%d)", m.hits)
                    elseif m.target then
                        m.step()
                        return
                    else
                        m.busy = false
                    end
                else
                    local cObj, cField, cPos = m.findCircle(unlockedM)
                    if cObj and cField then
                        m.target = cObj
                        m.field = cField
                        m.targetPos = cPos
                        m.waitStart = os.clock()
                        m.lootUntil = 0
                        m.lootPos = nil
                        m.busy = true
                        m.step()
                        return
                    else
                        State.MeteorStatus = string.format("Meteor: Szukam... (#%d)", m.hits)
                    end
                end
            elseif not State.AutoMeteor then
                if State._meteor.busy then
                    State._meteor.busy = false
                    State._meteor.target = nil
                    State._meteor.field = nil
                    State._meteor.targetPos = nil
                    State._meteor.lootUntil = 0
                    State._meteor.lootPos = nil
                end
                State.MeteorStatus = "Meteor: OFF"
            end

            -- Priority 3: Auto Puffshroom (destroy puffshrooms -> 8s token loot while detecting chained spawns)
            if State.AutoPuffshroom and not BusyWithPlanter and not BusyWithQuestAction and not BusyWithSprout and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy then
                local statsP = fetchPlayerStatsSafe()
                local unlockedP = getUnlockedBeeCount(statsP)
                if PuffState.busy then
                    if PuffState.model and not PuffState.model.Parent then
                        PuffState.model = nil
                        PuffState.pos = nil
                        PuffState.lootUntil = os.clock() + 8.0
                    end
                    if PuffState.lootUntil > 0 then
                        -- During 8s loot window, watch for chained puffshrooms!
                        local nextM, nextF, nextPos = findActivePuffshroom(unlockedP, PuffState.field)
                        if nextM and nextF == PuffState.field then
                            -- New puffshroom spawned on the SAME field -> attack immediately
                            PuffState.model = nextM
                            PuffState.pos = nextPos
                            PuffState.lootUntil = 0
                            State.PuffStatus = "🍄 Biję: " .. tostring(nextF)
                            PuffState.farmTarget()
                            return
                        end
                        local rem = math.ceil(PuffState.lootUntil - os.clock())
                        if rem <= 0 then
                            if nextM and nextF then
                                -- Chained puffshroom on another field -> go directly to it
                                PuffState.model = nextM
                                PuffState.field = nextF
                                PuffState.pos = nextPos
                                PuffState.lootUntil = 0
                                State.PuffStatus = "🍄 Biję: " .. tostring(nextF)
                                PuffState.farmTarget()
                                return
                            else
                                PuffState.busy = false
                                PuffState.field = nil
                                PuffState.pos = nil
                                PuffState.lootUntil = 0
                                State.PuffStatus = "Puffshroom: Szukam..."
                                State.SelectedField = State.SavedField or State.SelectedField
                            end
                        else
                            State.PuffStatus = string.format("🍄 Dropy: %s (%ds)", tostring(PuffState.field), rem)
                            farmOneCycleOnField(PuffState.field, string.format("🍄 Dropy %ds | ", rem))
                            return
                        end
                    elseif PuffState.model and PuffState.field then
                        State.PuffStatus = "🍄 Biję: " .. tostring(PuffState.field)
                        PuffState.farmTarget()
                        return
                    else
                        PuffState.busy = false
                    end
                else
                    local pfModel, pfField, pfPos = findActivePuffshroom(unlockedP)
                    if pfModel and pfField then
                        PuffState.model = pfModel
                        PuffState.field = pfField
                        PuffState.pos = pfPos
                        PuffState.lootUntil = 0
                        PuffState.busy = true
                        State.PuffStatus = "🍄 Biję: " .. tostring(pfField)
                        PuffState.farmTarget()
                        return
                    else
                        State.PuffStatus = "Puffshroom: Szukam..."
                    end
                end
            elseif not State.AutoPuffshroom then
                if PuffState.busy then
                    PuffState.busy = false
                    PuffState.model = nil
                    PuffState.field = nil
                    PuffState.pos = nil
                    PuffState.lootUntil = 0
                end
                State.PuffStatus = "Puffshroom: OFF"
            end

            -- Priority 3B: Auto Bloom Petals (global color mode OR Blooms on active AutoFarm field when AutoQuest is OFF)
            do
                local b = State._bloom
                local fieldBloomAllowed = State.BloomsOnField and State.AutoFarm and not State.AutoQuest
                if b.busy and not b.isModeEnabled() then
                    b.busy = false
                    b.model = nil
                    b.field = nil
                    b.pos = nil
                    b.sweepPos = nil
                    b.sweepUntil = 0
                end

                if (State.AutoBloom or fieldBloomAllowed) and not (b.busy and b.mode == "quest") and not BusyWithPlanter and not BusyWithQuestAction and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy then
                    local statsB = fetchPlayerStatsSafe()
                    local unlockedB = getUnlockedBeeCount(statsB)
                    if b.busy then
                        if b.model and not b.model.Parent then
                            b.model = nil
                            b.sweepPos = b.pos
                            b.sweepUntil = os.clock() + 2.0
                        end
                        if b.sweepUntil > 0 then
                            local remB = math.max(0, b.sweepUntil - os.clock())
                            if remB <= 0 then
                                b.busy = false
                                b.field = nil
                                b.pos = nil
                                b.sweepPos = nil
                                b.sweepUntil = 0
                                State.SelectedField = State.SavedField or State.SelectedField
                            else
                                local stMsg = string.format("🌸 Płatki: %s (%.1fs)", tostring(b.field), remB)
                                if b.mode == "field" then State.BloomsOnFieldStatus = stMsg else State.BloomStatus = stMsg end
                                State.Status = stMsg
                                b.sweepLoop()
                                return
                            end
                        elseif b.model and b.field then
                            local stMsg = (b.mode == "field")
                                and ("🌸 Na polu: " .. tostring(b.field))
                                or ("🌸 Biję (" .. State.SelectedBloomColor .. "): " .. tostring(b.field))
                            if b.mode == "field" then State.BloomsOnFieldStatus = stMsg else State.BloomStatus = stMsg end
                            b.farmTarget()
                            return
                        else
                            b.busy = false
                        end
                    end

                    if not b.busy then
                        local bModel, bField, bPos, chosenMode = nil, nil, nil, nil
                        if State.AutoBloom then
                            bModel, bField, bPos = b.findNearest(unlockedB, State.SelectedBloomColor, nil)
                            chosenMode = "global"
                        end
                        if not bModel and fieldBloomAllowed then
                            local farmField = State.SavedField or State.SelectedField
                            bModel, bField, bPos = b.findNearest(unlockedB, "Any", farmField, true)
                            chosenMode = "field"
                        end

                        if bModel and bField then
                            b.mode = chosenMode
                            b.model = bModel
                            b.field = bField
                            b.pos = bPos
                            b.sweepPos = nil
                            b.sweepUntil = 0
                            b.busy = true
                            local stMsg = (chosenMode == "field")
                                and ("🌸 Na polu: " .. tostring(bField))
                                or ("🌸 Biję (" .. State.SelectedBloomColor .. "): " .. tostring(bField))
                            if chosenMode == "field" then State.BloomsOnFieldStatus = stMsg else State.BloomStatus = stMsg end
                            b.farmTarget()
                            return
                        end
                    end
                end

                State.BloomStatus = State.AutoBloom
                    and ((b.busy and b.mode == "global") and State.BloomStatus or ("Bloom (" .. State.SelectedBloomColor .. "): Szukam..."))
                    or "Bloom: OFF"
                if not State.BloomsOnField then
                    State.BloomsOnFieldStatus = "Blooms Field: OFF"
                elseif State.AutoQuest then
                    State.BloomsOnFieldStatus = "Pauza (Auto Quest ON)"
                elseif not State.AutoFarm then
                    State.BloomsOnFieldStatus = "Czeka na Auto Farm"
                elseif not (b.busy and b.mode == "field") then
                    State.BloomsOnFieldStatus = "Pole (" .. tostring(State.SavedField or State.SelectedField):sub(1, 10) .. "): Szukam..."
                end
            end

            -- Priority 4: Auto Sprout (farm until sprout destroyed, then collect tokens for 30s)
            if State.AutoSprout and not BusyWithPlanter and not BusyWithQuestAction and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy then
                local statsS = fetchPlayerStatsSafe()
                local unlockedS = getUnlockedBeeCount(statsS)
                if BusyWithSprout then
                    if SproutState.model and not SproutState.model.Parent then
                        SproutState.model = nil
                        SproutState.lootUntil = os.clock() + 30.0
                    end
                    if SproutState.lootUntil > 0 then
                        local rem = math.ceil(SproutState.lootUntil - os.clock())
                        if rem <= 0 then
                            BusyWithSprout = false
                            SproutState.field = nil
                            SproutState.lootUntil = 0
                            State.SproutStatus = "Sprouty: Szukam..."
                            State._sprinkler.lastField = nil
                            State.SelectedField = State.SavedField or State.MainField or State.SelectedField
                        else
                            State.SproutStatus = string.format("🌱 Dropy: %s (%ds)", tostring(SproutState.field), rem)
                            farmOneCycleOnField(SproutState.field, string.format("🌱 Dropy %ds | ", rem))
                            return
                        end
                    elseif SproutState.model and SproutState.field then
                        State.SproutStatus = "🌱 Biję: " .. tostring(SproutState.field)
                        farmOneCycleOnField(SproutState.field, "🌱 SPROUT | ")
                        return
                    else
                        BusyWithSprout = false
                    end
                else
                    local spModel, spField = findActiveSprout(unlockedS)
                    if spModel and spField then
                        SproutState.model = spModel
                        SproutState.field = spField
                        SproutState.lootUntil = 0
                        BusyWithSprout = true
                        State._sprinkler.lastField = nil
                        State.SproutStatus = "🌱 Biję: " .. tostring(spField)
                        farmOneCycleOnField(spField, "🌱 SPROUT | ")
                        return
                    else
                        State.SproutStatus = "Sprouty: Szukam..."
                    end
                end
            elseif not State.AutoSprout then
                if BusyWithSprout then
                    BusyWithSprout = false
                    SproutState.model = nil
                    SproutState.field = nil
                    SproutState.lootUntil = 0
                end
                State.SproutStatus = "Sprouty: OFF"
            end

            -- Priority 4B: Auto Special Sprout Summoner (only when no active sprout/event/planter/convert)
            if State.AutoSpecSprout and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy and not State._booster.busy and not State._specSprout.busy then
                if (os.clock() - State._specSprout.lastScanAt) >= 6.0 then
                    State._specSprout.lastScanAt = os.clock()
                    local stSp = fetchPlayerStatsSafe(false)
                    local remSp = State._specSprout.getCooldownRem(stSp)
                    if remSp <= 0 then
                        State._specSprout.run()
                        return
                    else
                        State.SpecSproutStatus = string.format("CD: %s (#%d)", State._specSprout.formatCd(remSp), State._specSprout.used)
                    end
                end
            elseif not State.AutoSpecSprout then
                State.SpecSproutStatus = "Summon: OFF"
            end

            -- Priority 4B2 (pos #11): Auto Fireflies (grounded only on 1 field -> 5s token loot -> re-check)
            if State.AutoFireflies and not BusyWithPlanter and not BusyWithQuestAction and not State._meteor.busy and not PuffState.busy and not State._bloom.busy and not BusyWithSprout and not State._specSprout.busy then
                local ff = State._firefly
                local statsF = fetchPlayerStatsSafe()
                local unlockedF = getUnlockedBeeCount(statsF)
                if ff.busy then
                    if ff.lootUntil > 0 then
                        if os.clock() < ff.lootUntil then
                            ff.lootLoop()
                            return
                        end
                        ff.lootUntil = 0
                        table.clear(ff.touched)
                        local nxtField = ff.findField(unlockedF)
                        if nxtField then
                            ff.field = nxtField
                            ff.step()
                            return
                        end
                        ff.busy = false
                        ff.field = nil
                        State.SelectedField = State.SavedField or State.SelectedField
                        State.FireflyStatus = string.format("Fireflies: Szukam... (#%d)", ff.touchedCount)
                    elseif ff.field then
                        ff.step()
                        return
                    else
                        ff.busy = false
                    end
                else
                    local fField = ff.findField(unlockedF)
                    if fField then
                        ff.field = fField
                        ff.lootUntil = 0
                        table.clear(ff.touched)
                        ff.busy = true
                        ff.step()
                        return
                    else
                        State.FireflyStatus = string.format("Fireflies: Szukam... (#%d)", ff.touchedCount)
                    end
                end
            elseif not State.AutoFireflies then
                if State._firefly.busy then
                    State._firefly.busy = false
                    State._firefly.field = nil
                    State._firefly.lootUntil = 0
                    table.clear(State._firefly.touched)
                end
                State.FireflyStatus = "Fireflies: OFF"
            end

            -- Priority 4C: Auto Mythic Meteor Shower Summoner (2-in-1 with AutoMeteor)
            if State.AutoMeteor and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._meteor.summonBusy and not State._firefly.busy and not State._bloom.busy and not State._booster.busy and not State._specSprout.busy then
                if (os.clock() - (State._meteor.summonLastScanAt or 0)) >= 6.0 then
                    State._meteor.summonLastScanAt = os.clock()
                    local stMS = fetchPlayerStatsSafe(false)
                    local remMS = State._meteor.getSummonCooldownRem(stMS)
                    if remMS <= 0 then
                        State._meteor.runSummon()
                        return
                    end
                end
            end

            -- Priority 5: Wealth Clock outside AutoQuest (during AutoQuest it runs strictly between quests!)
            if State.AutoWealthClock and not State.AutoQuest and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy and not State._specSprout.busy and (os.clock() - lastWealthScan) >= 8.0 then
                lastWealthScan = os.clock()
                if collectWealthClockIfReady() then
                    return
                end
            end

            -- Priority 5B: Auto Field Booster (runs cleanly when other tasks/events are idle & cooldown finished)
            if State.AutoBooster and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._bloom.busy and not State._booster.busy then
                if (os.clock() - State._booster.lastScanAt) >= 4.0 then
                    State._booster.lastScanAt = os.clock()
                    local stB = fetchPlayerStatsSafe(false)
                    local rList, mCd = State._booster.getReadyAndMinCd(stB)
                    if #rList > 0 then
                        State._booster.run()
                        return
                    else
                        State.BoosterStatus = string.format("CD: %s (#%d)", State._booster.formatCd(mCd), State._booster.used)
                    end
                end
            elseif not State.AutoBooster then
                State.BoosterStatus = "Booster: OFF"
            end

            -- Priority 5C: Auto Memory Match (5M Night & 25M Extreme, full memory + Star Jelly priority)
            if State.AutoMemoryMatch and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._vicious.busy and not State._bloom.busy and not State._booster.busy and not State._memory.busy then
                if (os.clock() - State._memory.lastScanAt) >= 6.0 then
                    State._memory.lastScanAt = os.clock()
                    local stM = fetchPlayerStatsSafe(false)
                    local rMem, mCd, mBlk = State._memory.getReadyAndMinCd(stM)
                    if #rMem > 0 then
                        State._memory.run()
                        return
                    elseif mCd > 0 then
                        State.MemoryStatus = string.format("CD: %s (#%d)", State._booster.formatCd(mCd), State._memory.played)
                    elseif mBlk then
                        State.MemoryStatus = string.format("%s (#%d)", mBlk, State._memory.played)
                    end
                end
            elseif not State.AutoMemoryMatch then
                State.MemoryStatus = "Memory: OFF"
            end

            -- Priority 5D: Auto Beesmas (claims unlocked & checked Beesmas toys + 10s token sweep when dropsTokens)
            if State.AutoBeesmas and not State.Converting and not State.ForceConvert and not BusyWithQuestAction and not BusyWithPlanter and not BusyWithSprout and not PuffState.busy and not State._meteor.busy and not State._firefly.busy and not State._vicious.busy and not State._bloom.busy and not State._booster.busy and not State._memory.busy and not State._beesmas.busy then
                if (os.clock() - State._beesmas.lastScanAt) >= 6.0 then
                    State._beesmas.lastScanAt = os.clock()
                    local stBm = fetchPlayerStatsSafe(false)
                    local rBm, bmCd, bmSel = State._beesmas.getReadyAndMinCd(stBm)
                    if bmSel == 0 then
                        State.BeesmasStatus = "Brak zaznaczonych"
                    elseif #rBm > 0 then
                        State._beesmas.run()
                        return
                    else
                        State.BeesmasStatus = string.format("CD: %s (#%d)", State._booster.formatCd(bmCd), State._beesmas.used)
                    end
                end
            elseif not State.AutoBeesmas then
                State.BeesmasStatus = "Beesmas: OFF"
            end

            -- Priority 5: Auto Quest (ignores manual AutoFarm when ON)
            if State.AutoQuest then
                local bear = State.SelectedQuestBear or "Black Bear"
                if (os.clock() - lastQuestScan) >= 1.8 or not cachedBearQuest or cachedBearQuest.bear ~= bear then
                    lastQuestScan = os.clock()
                    cachedBearQuest = readBearQuest(bear, false)
                    if not cachedBearQuest and (not NpcWaitUntil[bear] or os.clock() >= NpcWaitUntil[bear]) then
                        cachedBearQuest = readBearQuest(bear, true)
                    end
                end

                if not cachedBearQuest then
                    handleRequestNewQuest(bear)
                    lastQuestScan = 0
                elseif cachedBearQuest.allDone and not cachedBearQuest.isStuckDone then
                    handleTurnInAndNextQuest(bear, cachedBearQuest.name)
                    cachedBearQuest = nil
                    lastQuestScan = 0
                elseif cachedBearQuest.allDone and cachedBearQuest.isStuckDone then
                    State.QuestStatus = string.format("⏳ %s: %s (czeka na inne questy)", bear, tostring(cachedBearQuest.name):sub(1, 28))
                    State.Status = State.QuestStatus
                    task.wait(1.0)
                else
                    local statsNow = fetchPlayerStatsSafe()
                    local unlocked = getUnlockedBeeCount(statsNow)
                    local sub = pickSubTaskForBear(cachedBearQuest, unlocked, statsNow)
                    if not sub then
                        task.wait(0.5)
                    elseif sub.isManual then
                        setCollectorActive(false)
                        State.QuestStatus = string.format("⏸️ %s: %s\nRęcznie/Boss: %s",
                            bear, cachedBearQuest.name, tostring(sub.task.Raw):sub(1, 56))
                        State.Status = "⏸️ Zostały bossy/specjalne: " .. tostring(sub.task.MonsterType or sub.task.Type)
                        task.wait(1.0)
                    elseif sub.task.Type == "Defeat Monsters" then
                        local mobName = sub.task.MonsterType
                        local entry, minCd = getMobBestReadyAndMinCd(mobName, unlocked, statsNow)
                        State.QuestStatus = string.format("📜 %s: %s\n⚔️ %s (%d/%d)",
                            bear, cachedBearQuest.name, mobName, sub.cur, sub.goal)
                        if minCd <= 0 and entry then
                            huntMobEntry(mobName, entry, sub.remaining)
                            ActiveSubTask = nil
                            lastQuestScan = 0
                        else
                            local mfQ = State.MainField or "Pine Tree Forest"
                            local waitField = (getFieldUnlockRequirement(mfQ) <= unlocked)
                                and mfQ
                                or (State.SavedField or getFieldForColor(nil, unlocked))
                            local m = math.floor(minCd / 60)
                            local s = math.floor(minCd % 60)
                            State.QuestStatus = string.format("📜 %s: %s\n⏳ %s CD %dm %02ds -> Farma: %s",
                                bear, cachedBearQuest.name, mobName, m, s, waitField)
                            farmOneCycleOnField(waitField, string.format("⏳ %s %dm%02ds | ", mobName, m, s))
                            if (os.clock() - lastQuestScan) >= 1.5 then
                                ActiveSubTask = nil
                            end
                        end
                    elseif sub.task.Type == "Collect Bloom Petals" then
                        local b = State._bloom
                        local bCol = sub.task.BloomColor or "Any"
                        if b.busy and b.mode == "quest" then
                            if b.model and not b.model.Parent then
                                b.model = nil
                                b.sweepPos = b.pos
                                b.sweepUntil = os.clock() + 2.0
                            end
                            if b.sweepUntil > 0 then
                                local remB = math.max(0, b.sweepUntil - os.clock())
                                if remB <= 0 then
                                    b.busy = false
                                    b.field = nil
                                    b.pos = nil
                                    b.sweepPos = nil
                                    b.sweepUntil = 0
                                    ActiveSubTask = nil
                                    lastQuestScan = 0
                                else
                                    State.QuestStatus = string.format("📜 %s: %s\n🌸 Płatki (%s): %.1fs (%d/%d)",
                                        bear, cachedBearQuest.name, bCol, remB, sub.cur, sub.goal)
                                    State.Status = string.format("🌸 Q Płatki (%s): %s (%.1fs)", bCol, tostring(b.field), remB)
                                    b.sweepLoop()
                                    return
                                end
                            elseif b.model and b.field then
                                State.QuestStatus = string.format("📜 %s: %s\n🌸 Biję Bloom (%s): %d/%d",
                                    bear, cachedBearQuest.name, bCol, sub.cur, sub.goal)
                                b.farmTarget()
                                return
                            else
                                b.busy = false
                            end
                        end

                        local bModel, bField, bPos = b.findNearest(unlocked, bCol, sub.task.Zone)
                        if bModel and bField then
                            b.mode = "quest"
                            b.questColor = bCol
                            b.model = bModel
                            b.field = bField
                            b.pos = bPos
                            b.sweepPos = nil
                            b.sweepUntil = 0
                            b.busy = true
                            State.QuestStatus = string.format("📜 %s: %s\n🌸 Biję Bloom (%s): %d/%d",
                                bear, cachedBearQuest.name, bCol, sub.cur, sub.goal)
                            b.farmTarget()
                            return
                        else
                            local waitField = getSubTaskTargetField(sub.task, unlocked)
                            State.QuestStatus = string.format("📜 %s: %s\n🌸 Szukam Bloom (%s) (%d/%d)",
                                bear, cachedBearQuest.name, bCol, sub.cur, sub.goal)
                            farmOneCycleOnField(waitField, string.format("🌸 Szukam %s | ", bCol))
                            if (os.clock() - lastQuestScan) >= 1.5 then
                                ActiveSubTask = nil
                            end
                        end
                    else
                        local targetField = getSubTaskTargetField(sub.task, unlocked)
                        State.QuestStatus = string.format("📜 %s: %s\n▶ %s",
                            bear, cachedBearQuest.name, formatSubTaskLine(sub))
                        if sub.task.Type == "Convert Pollen" and pol >= cap * 0.65 and pol > 0 then
                            State.ForceConvert = true
                        else
                            if sub.task.Type == "Collect Goo" and PlayerActivesEv then
                                local rG = select(1, getCharParts())
                                local gPos, gSize = getFieldBounds(targetField)
                                if rG and gPos and gSize and isInsideField(rG.Position, gPos, gSize, 0.56) then
                                    local nowG = os.clock()
                                    if (nowG - (GooStuckUntil.__lastGumdrops or 0)) >= 5.0 then
                                        GooStuckUntil.__lastGumdrops = nowG
                                        pcall(function()
                                            PlayerActivesEv:FireServer({ ["Name"] = "Gumdrops" })
                                        end)
                                    end
                                end
                            end
                            farmOneCycleOnField(targetField, "📜 ")
                        end
                    end
                end
            -- Priority 6: Auto Farm
            elseif State.AutoFarm then
                farmOneCycleOnField(State.SavedField or State.SelectedField, "")
            -- Priority 7: Idle All Tokens
            elseif State.AllTokens and not BusyWithQuestAction and not BusyWithPlanter then
                local root, hum = getCharParts()
                if root and hum and hum.Health > 0 then
                    local anyTok = select(1, findNearestAnyToken(root.Position, 150))
                    if anyTok then
                        State.Status = "🧲 All Tokens (szukam najbliższych)..."
                        dashToAnyToken(anyTok)
                    else
                        State._setWalkAnim(hum, false)
                        task.wait(0.15)
                    end
                else
                    State._setWalkAnim(nil, false)
                    task.wait(0.18)
                end
            else
                State._setWalkAnim(nil, false)
                task.wait(0.18)
            end
        end)
        if not okTick then
            warn("[BSS MainLoop err]:", errTick)
            BusyWithQuestAction = false
            BusyWithPlanter = false
            BusyWithSprout = false
            PuffState.busy = false
            State._meteor.busy = false
            State._meteor.summonBusy = false
            State._meteor.target = nil
            State._meteor.lootUntil = 0
            State._firefly.busy = false
            State._firefly.field = nil
            State._firefly.lootUntil = 0
            State._vicious.busy = false
            State._vicious.field = nil
            State._vicious.targetPos = nil
            State._vicious.isThorn = false
            State._vicious.lootUntil = 0
            State._vicious.wasFighting = false
            State._vicious.model = nil
            State._windy.busy = false
            State._windy.field = nil
            State._windy.targetPos = nil
            State._windy.prevPos = nil
            State._windy.isCloud = false
            State._windy.lootUntil = 0
            State._windy.lootPos = nil
            State._windy.lootField = nil
            State._windy.wasFighting = false
            State._windy.lastHp = nil
            State._windy.lastMaxHp = nil
            State._windy.model = nil
            State._runes.busy = false
            State._runes.grabbingTop = false
            State._runes.lootUntil = 0
            State._runes.lootField = nil
            State._runes.lastMode = nil
            State._sprinkler.busy = false
            State._booster.busy = false
            State._memory.busy = false
            State._beesmas.busy = false
            State._specSprout.busy = false
            State._bloom.busy = false
            GuiBusy = false
            State.Converting = false
            setCollectorActive(false)
            setCharNoclip(false)
            State._setPlatformStand(select(2, getCharParts()), false)
            State._setWalkAnim(nil, false)
            task.wait(0.5)
        else
            -- Hard anti-freeze guard: single-frame yield while farming (zero stutter!), 0.03s when idle
            if isFarmingActive() then
                RunService.Heartbeat:Wait()
            else
                task.wait(0.03)
            end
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
-- GUI: DARK VIOLET-BLACK GLASSMORPHISM BENTO GRID (100% ORIGINAL LOGIC)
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
do
    local okGuiP = pcall(function() gui.Parent = guiParent end)
    if not okGuiP or not gui.Parent then
        guiParent = PG or LP:WaitForChild("PlayerGui", 15)
        pcall(function() gui.Parent = guiParent end)
    end
end
MainGuiRef = gui

State._ui = {
    btnMeta = {},
    pages = {},
    tabBtns = {},
    tabNames = { "farm", "world", "perf" },
    tabActive = nil,
    targetScale = 1,
    minimizing = false,
}

State._ui.tween = function(obj, dur, props)
    if not (obj and obj.Parent and Theme._ts) then return nil end
    local ok, tw = pcall(function()
        local t = Theme._ts:Create(obj, TweenInfo.new(dur or Theme.TweenFast, Theme.TweenStyle, Theme.TweenDir), props)
        t:Play()
        return t
    end)
    return ok and tw or nil
end

State._ui.registerBtn = function(btn, bgCol, hoverCol, strokeCol)
    local st = btn:FindFirstChildOfClass("UIStroke")
    if not st then
        st = Instance.new("UIStroke", btn)
        st.Thickness = 1
        st.Color = strokeCol or Theme.CardStroke
        st.Transparency = Theme.BtnStrokeTrans
    end
    local meta = {
        base = bgCol,
        hover = hoverCol or Theme.BtnHover,
        stroke = st,
        baseStrokeTrans = st.Transparency,
        hovered = false,
        stateKey = nil,
    }
    State._ui.btnMeta[btn] = meta
    local hoverOk = not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
    if hoverOk then
        addConn(btn.MouseEnter:Connect(function()
            meta.hovered = true
            State._ui.tween(btn, Theme.TweenFast, { BackgroundColor3 = meta.hover })
            if meta.stroke then
                State._ui.tween(meta.stroke, Theme.TweenFast, { Transparency = math.max(0.15, meta.baseStrokeTrans - 0.35) })
            end
        end))
        addConn(btn.MouseLeave:Connect(function()
            meta.hovered = false
            State._ui.tween(btn, Theme.TweenFast, { BackgroundColor3 = meta.base })
            if meta.stroke then
                State._ui.tween(meta.stroke, Theme.TweenFast, { Transparency = meta.baseStrokeTrans })
            end
        end))
    end
    return meta
end

State._ui.makeDraggable = function(handle, targetFrame, isPill)
    local dragging, dragInput, dragStart, startPos, moved = false, nil, nil, nil, 0
    addConn(handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = 0
            dragStart = inp.Position
            startPos = targetFrame.Position
            if isPill then State._ui.pillDragged = false end
        end
    end))
    addConn(handle.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
            dragInput = inp
        end
    end))
    addConn(UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            moved = math.max(moved, delta.Magnitude)
            if isPill and moved > 8 then State._ui.pillDragged = true end
            targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
    addConn(UserInputService.InputEnded:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if State._ui.clampPos then pcall(State._ui.clampPos) end
        end
    end))
end

State._ui.setBtnTheme = function(btn, key, baseCol, hoverCol, strokeCol, strokeTrans)
    local meta = State._ui.btnMeta[btn]
    if not meta then
        meta = State._ui.registerBtn(btn, baseCol, hoverCol, strokeCol)
    end
    if meta.stateKey == key then return end
    meta.stateKey = key
    meta.base = baseCol
    meta.hover = hoverCol
    meta.baseStrokeTrans = strokeTrans or Theme.BtnStrokeTrans
    local targetBg = meta.hovered and hoverCol or baseCol
    State._ui.tween(btn, Theme.TweenMed, { BackgroundColor3 = targetBg })
    if meta.stroke then
        local targetTr = meta.hovered and math.max(0.15, meta.baseStrokeTrans - 0.35) or meta.baseStrokeTrans
        State._ui.tween(meta.stroke, Theme.TweenMed, {
            Color = strokeCol or Theme.CardStroke,
            Transparency = targetTr,
        })
    end
end

local Pill = Instance.new("TextButton")
Pill.Size = UDim2.new(0, 108, 0, 34)
Pill.Position = UDim2.new(0, 14, 0, 68)
Pill.Text = "🐝 BSS  ▸"
Pill.TextColor3 = Theme.TextPrimary
Pill.TextSize = 12
Pill.Font = Enum.Font.GothamBold
Pill.BackgroundColor3 = Theme.GlassCard
Pill.BackgroundTransparency = Theme.PillTrans
Pill.BorderSizePixel = 0
Pill.Active = true
Pill.Draggable = false
Pill.Visible = false
Pill.Parent = gui
Instance.new("UICorner", Pill).CornerRadius = UDim.new(0, Theme.RadiusPill)
do
    local g = Instance.new("UIGradient", Pill)
    g.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.BgMid),
        ColorSequenceKeypoint.new(1, Theme.BgEnd),
    })
    g.Rotation = 135
    local s = Instance.new("UIStroke", Pill)
    s.Color = Theme.CardStroke
    s.Thickness = 1
    s.Transparency = 0.45
    State._ui.registerBtn(Pill, Theme.GlassCard, Theme.BtnHover, Theme.CardStroke)
end

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 660, 0, 476)
Main.Position = UDim2.new(0, 18, 0, 54)
Main.BackgroundColor3 = Color3.new(1, 1, 1)
Main.BackgroundTransparency = Theme.WindowTrans
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = false
Main.ClipsDescendants = false
Main.Parent = gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, Theme.RadiusWindow)
do
    local bgGrad = Instance.new("UIGradient", Main)
    bgGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.BgStart),
        ColorSequenceKeypoint.new(0.45, Theme.BgMid),
        ColorSequenceKeypoint.new(1, Theme.BgEnd),
    })
    bgGrad.Rotation = 135

    local mainStroke = Instance.new("UIStroke", Main)
    mainStroke.Color = Theme.CardStroke
    mainStroke.Thickness = 1.2
    mainStroke.Transparency = 0.58

    -- Clipped background glow layer (#6D4AFF corner glow + #5B215E magenta corner glow)
    local glowLayer = Instance.new("Frame")
    glowLayer.Name = "GlowLayer"
    glowLayer.Size = UDim2.new(1, 0, 1, 0)
    glowLayer.BackgroundTransparency = 1
    glowLayer.ClipsDescendants = true
    glowLayer.ZIndex = 0
    glowLayer.Parent = Main
    Instance.new("UICorner", glowLayer).CornerRadius = UDim.new(0, Theme.RadiusWindow)

    local glowTL = Instance.new("Frame")
    glowTL.Size = UDim2.new(0, 320, 0, 320)
    glowTL.Position = UDim2.new(0, -110, 0, -120)
    glowTL.BackgroundColor3 = Theme.GlowViolet
    glowTL.BackgroundTransparency = 0
    glowTL.BorderSizePixel = 0
    glowTL.ZIndex = 0
    glowTL.Parent = glowLayer
    Instance.new("UICorner", glowTL).CornerRadius = UDim.new(1, 0)
    local gTL = Instance.new("UIGradient", glowTL)
    gTL.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.72),
        NumberSequenceKeypoint.new(0.55, 0.90),
        NumberSequenceKeypoint.new(1, 1),
    })

    local glowBR = Instance.new("Frame")
    glowBR.Size = UDim2.new(0, 340, 0, 340)
    glowBR.Position = UDim2.new(1, -210, 1, -200)
    glowBR.BackgroundColor3 = Theme.GlowMagenta
    glowBR.BackgroundTransparency = 0
    glowBR.BorderSizePixel = 0
    glowBR.ZIndex = 0
    glowBR.Parent = glowLayer
    Instance.new("UICorner", glowBR).CornerRadius = UDim.new(1, 0)
    local gBR = Instance.new("UIGradient", glowBR)
    gBR.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.68),
        NumberSequenceKeypoint.new(0.55, 0.88),
        NumberSequenceKeypoint.new(1, 1),
    })
end

State._ui.animUntil = 0
State._ui.clampPos = function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local sc = State._ui.targetScale or 1
    local mw = 660 * sc
    local mh = 476 * sc
    local maxMx = math.max(0, vp.X - mw - 4)
    local maxMy = math.max(0, vp.Y - mh - 4)
    Main.Position = UDim2.new(0, math.clamp(Main.Position.X.Offset, 4, maxMx), 0, math.clamp(Main.Position.Y.Offset, 4, maxMy))
    local maxPx = math.max(0, vp.X - 112)
    local maxPy = math.max(0, vp.Y - 38)
    Pill.Position = UDim2.new(0, math.clamp(Pill.Position.X.Offset, 4, maxPx), 0, math.clamp(Pill.Position.Y.Offset, 4, maxPy))
end

local MainScale = Instance.new("UIScale", Main)
local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local vy, vx = vp.Y, vp.X
    local sx = (vx > 0 and vx < 700) and math.clamp((vx - 16) / 668, 0.45, 1.0) or 1.0
    local sy = (vy > 0 and vy < 520) and math.clamp((vy - 20) / 486, 0.45, 1.0) or 1.0
    local target = math.min(sx, sy)
    State._ui.targetScale = target
    if not State._ui.minimizing and Main.Visible and os.clock() >= (State._ui.animUntil or 0) then
        if math.abs(MainScale.Scale - target) > 0.002 then
            MainScale.Scale = target
        end
    end
    State._ui.clampPos()
end
updateScale()
pcall(function()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.Y > 0 and cam.ViewportSize.Y < 520 then
        Main.Position = UDim2.new(0, 12, 0, 16)
    end
    State._ui.clampPos()
    if State.Minimized then
        Main.Visible = false
        Pill.Visible = true
    else
        State._ui.animUntil = os.clock() + Theme.TweenMed + 0.06
        MainScale.Scale = State._ui.targetScale * 0.92
        State._ui.tween(MainScale, Theme.TweenMed, { Scale = State._ui.targetScale })
    end
end)

State._ui.setMinimized = function(minimize)
    if State._ui.minimizing then return end
    State.Minimized = minimize == true
    saveConfig(true)
    if minimize then
        State._ui.minimizing = true
        State._ui.animUntil = os.clock() + Theme.TweenFast + 0.06
        State.DrawerOpen = false
        State.BearDrawerOpen = false
        State.BloomDrawerOpen = false
        State.BoosterDrawerOpen = false
        State.BeesmasDrawerOpen = false
        State.MainFieldDrawerOpen = false
        local tw = State._ui.tween(MainScale, Theme.TweenFast, { Scale = State._ui.targetScale * 0.88 })
        task.delay(Theme.TweenFast, function()
            if Main and Main.Parent then Main.Visible = false end
            if Pill and Pill.Parent then Pill.Visible = true end
            State._ui.minimizing = false
        end)
        if not tw then
            Main.Visible = false
            Pill.Visible = true
            State._ui.minimizing = false
        end
    else
        Pill.Visible = false
        State._ui.animUntil = os.clock() + Theme.TweenMed + 0.06
        MainScale.Scale = State._ui.targetScale * 0.88
        Main.Visible = true
        State._ui.clampPos()
        State._ui.tween(MainScale, Theme.TweenMed, { Scale = State._ui.targetScale })
    end
end

local function makeBtn(parent, text, pos, size, color)
    local b = Instance.new("TextButton")
    b.Position = pos
    b.Size = size
    b.Text = text
    b.TextColor3 = Theme.TextPrimary
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.BackgroundColor3 = color or Theme.BtnBase
    b.BackgroundTransparency = Theme.BtnTrans
    b.AutoButtonColor = false
    b.BorderSizePixel = 0
    b.ZIndex = (parent.ZIndex or 1) + 2
    b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, Theme.RadiusControl)
    State._ui.registerBtn(b, b.BackgroundColor3, Theme.BtnHover, Theme.CardStroke)
    return b
end

State._ui.makeCard = function(parent, titleTxt, pos, size, zBase)
    local card = Instance.new("Frame")
    card.Position = pos
    card.Size = size
    card.BackgroundColor3 = Theme.GlassCard
    card.BackgroundTransparency = Theme.CardTrans
    card.BorderSizePixel = 0
    card.ZIndex = zBase or 3
    card.Parent = parent
    Instance.new("UICorner", card).CornerRadius = UDim.new(0, Theme.RadiusCard)

    local st = Instance.new("UIStroke", card)
    st.Color = Theme.CardStroke
    st.Thickness = 1
    st.Transparency = Theme.StrokeTrans

    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, Theme.CardPad)
    pad.PaddingBottom = UDim.new(0, Theme.CardPad)
    pad.PaddingLeft = UDim.new(0, Theme.CardPad)
    pad.PaddingRight = UDim.new(0, Theme.CardPad)

    if titleTxt and #titleTxt > 0 then
        local hdr = Instance.new("TextLabel")
        hdr.Size = UDim2.new(1, 0, 0, 16)
        hdr.Position = UDim2.new(0, 0, 0, 0)
        hdr.Text = titleTxt
        hdr.TextColor3 = Theme.TextMuted
        hdr.TextSize = 10
        hdr.Font = Enum.Font.GothamBold
        hdr.TextXAlignment = Enum.TextXAlignment.Left
        hdr.BackgroundTransparency = 1
        hdr.ZIndex = card.ZIndex + 1
        hdr.Parent = card
    end
    return card, st
end

State._ui.makeStatusBox = function(parent, text, pos, size, color)
    local lbl = Instance.new("TextLabel")
    lbl.Size = size
    lbl.Position = pos
    lbl.Text = text
    lbl.TextColor3 = color or Theme.TextPrimary
    lbl.TextSize = 9
    lbl.Font = Enum.Font.GothamBold
    lbl.TextWrapped = true
    lbl.BackgroundColor3 = Theme.GlassStatus
    lbl.BackgroundTransparency = 0.22
    lbl.BorderSizePixel = 0
    lbl.ZIndex = (parent.ZIndex or 1) + 2
    lbl.Parent = parent
    Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, Theme.RadiusControl)
    local s = Instance.new("UIStroke", lbl)
    s.Color = Theme.CardStroke
    s.Thickness = 1
    s.Transparency = 0.78
    local pad = Instance.new("UIPadding", lbl)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    return lbl
end

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, -24, 0, 42)
TopBar.Position = UDim2.new(0, 12, 0, 10)
TopBar.BackgroundColor3 = Theme.GlassTopBar
TopBar.BackgroundTransparency = Theme.TopBarTrans
TopBar.BorderSizePixel = 0
TopBar.ZIndex = 5
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, Theme.RadiusCard)
do
    local s = Instance.new("UIStroke", TopBar)
    s.Color = Theme.CardStroke
    s.Thickness = 1
    s.Transparency = Theme.StrokeTrans
end

local Title = Instance.new("TextLabel")
do
    local iconBadge = Instance.new("TextLabel")
    iconBadge.Size = UDim2.new(0, 28, 0, 28)
    iconBadge.Position = UDim2.new(0, 8, 0.5, -14)
    iconBadge.Text = "🐝"
    iconBadge.TextSize = 15
    iconBadge.Font = Enum.Font.GothamBold
    iconBadge.BackgroundColor3 = Theme.AccentViolet
    iconBadge.BackgroundTransparency = 0.18
    iconBadge.TextColor3 = Theme.TextPrimary
    iconBadge.ZIndex = 6
    iconBadge.Parent = TopBar
    Instance.new("UICorner", iconBadge).CornerRadius = UDim.new(0, Theme.RadiusControl)
    local is = Instance.new("UIStroke", iconBadge)
    is.Color = Theme.CardStroke
    is.Thickness = 1
    is.Transparency = 0.45

    Title.Size = UDim2.new(0, 118, 0, 18)
    Title.Position = UDim2.new(0, 44, 0, 5)
    Title.Text = "BSS AUTO"
    Title.TextColor3 = Theme.TextPrimary
    Title.TextSize = 13
    Title.Font = Enum.Font.GothamBlack
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.BackgroundTransparency = 1
    Title.ZIndex = 6
    Title.Parent = TopBar

    local subTitle = Instance.new("TextLabel")
    subTitle.Size = UDim2.new(0, 118, 0, 12)
    subTitle.Position = UDim2.new(0, 44, 0, 23)
    subTitle.Text = "DARK GLASS BENTO"
    subTitle.TextColor3 = Theme.TextMuted
    subTitle.TextSize = 8
    subTitle.Font = Enum.Font.GothamBold
    subTitle.TextXAlignment = Enum.TextXAlignment.Left
    subTitle.BackgroundTransparency = 1
    subTitle.ZIndex = 6
    subTitle.Parent = TopBar
end

do
    local tabTrack = Instance.new("Frame")
    tabTrack.Size = UDim2.new(0, 344, 0, 30)
    tabTrack.Position = UDim2.new(1, -424, 0.5, -15)
    tabTrack.BackgroundColor3 = Theme.BtnBase
    tabTrack.BackgroundTransparency = 0.35
    tabTrack.BorderSizePixel = 0
    tabTrack.ZIndex = 6
    tabTrack.Parent = TopBar
    Instance.new("UICorner", tabTrack).CornerRadius = UDim.new(0, Theme.RadiusControl)
    local ts = Instance.new("UIStroke", tabTrack)
    ts.Color = Theme.CardStroke
    ts.Thickness = 1
    ts.Transparency = 0.78

    local tabPill = Instance.new("Frame")
    tabPill.Size = UDim2.new(0, 108, 0, 24)
    tabPill.Position = UDim2.new(0, 4, 0.5, -12)
    tabPill.BackgroundColor3 = Theme.AccentViolet
    tabPill.BackgroundTransparency = 0.12
    tabPill.BorderSizePixel = 0
    tabPill.ZIndex = 7
    tabPill.Parent = tabTrack
    Instance.new("UICorner", tabPill).CornerRadius = UDim.new(0, 7)

    local tabUnderline = Instance.new("Frame")
    tabUnderline.Size = UDim2.new(0, 44, 0, 2)
    tabUnderline.Position = UDim2.new(0.5, -22, 1, -2)
    tabUnderline.BackgroundColor3 = Theme.StatusMint
    tabUnderline.BorderSizePixel = 0
    tabUnderline.ZIndex = 8
    tabUnderline.Parent = tabPill
    Instance.new("UICorner", tabUnderline).CornerRadius = UDim.new(1, 0)

    local defs = {
        { key = "farm",  label = "🏠 Dashboard",    x = 4,   w = 108 },
        { key = "world", label = "🌸 Świat & Bloom", x = 116, w = 114 },
        { key = "perf",  label = "📊 Performance",  x = 234, w = 106 },
    }
    for _, d in ipairs(defs) do
        local tb = Instance.new("TextButton")
        tb.Size = UDim2.new(0, d.w, 0, 24)
        tb.Position = UDim2.new(0, d.x, 0.5, -12)
        tb.Text = d.label
        tb.TextColor3 = Theme.TextMuted
        tb.TextSize = 10
        tb.Font = Enum.Font.GothamBold
        tb.BackgroundTransparency = 1
        tb.AutoButtonColor = false
        tb.BorderSizePixel = 0
        tb.ZIndex = 9
        tb.Parent = tabTrack
        State._ui.tabBtns[d.key] = { btn = tb, x = d.x, w = d.w }
        if not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then
            addConn(tb.MouseEnter:Connect(function()
                if State._perf.tab ~= d.key then
                    State._ui.tween(tb, Theme.TweenFast, { TextColor3 = Theme.TextPrimary })
                end
            end))
            addConn(tb.MouseLeave:Connect(function()
                if State._perf.tab ~= d.key then
                    State._ui.tween(tb, Theme.TweenFast, { TextColor3 = Theme.TextMuted })
                end
            end))
        end
    end
    State._ui.tabPill = tabPill
    State._perf.ui.farmTabBtn = State._ui.tabBtns.farm.btn
    State._perf.ui.worldTabBtn = State._ui.tabBtns.world.btn
    State._perf.ui.perfTabBtn = State._ui.tabBtns.perf.btn
end

local MinBtn   = makeBtn(TopBar, "–", UDim2.new(1, -68, 0.5, -14), UDim2.new(0, 30, 0, 28), Theme.BtnBase)
local CloseBtn = makeBtn(TopBar, "×", UDim2.new(1, -34, 0.5, -14), UDim2.new(0, 30, 0, 28), Theme.StatusDanger)
CloseBtn.TextSize = 14
State._ui.setBtnTheme(CloseBtn, "close", Theme.StatusDanger, Color3.fromRGB(245, 78, 88), Theme.StatusDanger, 0.45)
State._ui.makeDraggable(TopBar, Main, false)
State._ui.makeDraggable(Pill, Pill, true)

-- Bento Grid Pages Container (636 x 384)
do
    local dashPage = Instance.new("Frame")
    dashPage.Size = UDim2.new(1, -24, 1, -92)
    dashPage.Position = UDim2.new(0, 12, 0, 62)
    dashPage.BackgroundTransparency = 1
    dashPage.Visible = true
    dashPage.ZIndex = 2
    dashPage.Parent = Main
    State._ui.pages.farm = dashPage

    local worldPage = Instance.new("Frame")
    worldPage.Size = UDim2.new(1, -24, 1, -92)
    worldPage.Position = UDim2.new(0, 12, 0, 62)
    worldPage.BackgroundTransparency = 1
    worldPage.Visible = false
    worldPage.ZIndex = 2
    worldPage.Parent = Main
    State._ui.pages.world = worldPage
end

-- DASHBOARD PAGE: 4 Bento Cards (Hero Farm + Quick Actions + Auto Quest + Planters & Sprouts)
local StatsLbl, StatusBox, DrawerBtn, FarmBtn, ConvBtn, TokBtn, NowConvBtn
local QuestLbl, BearDrawerBtn, QuestBtn, AttachBtn, ClaimHiveBtn, AllTokensBtn, WealthClockBtn
local PlantersBtn, SproutBtn, PlanterLbl, SproutLbl

do
    local dash = State._ui.pages.farm
    -- Card 1 (Top Left Big Hero): Farm & Telemetry
    local farmCard = State._ui.makeCard(dash, "⚡ TELEMETRIA & FARMA", UDim2.new(0, 0, 0, 0), UDim2.new(0, 374, 0, 206), 3)

    local pctBadge = Instance.new("TextLabel")
    pctBadge.Size = UDim2.new(0, 56, 0, 16)
    pctBadge.Position = UDim2.new(1, -56, 0, 0)
    pctBadge.Text = "0%"
    pctBadge.TextColor3 = Theme.StatusMint
    pctBadge.TextSize = 10
    pctBadge.Font = Enum.Font.GothamBlack
    pctBadge.TextXAlignment = Enum.TextXAlignment.Right
    pctBadge.BackgroundTransparency = 1
    pctBadge.ZIndex = 4
    pctBadge.Parent = farmCard
    State._ui.pctBadge = pctBadge

    StatsLbl = Instance.new("TextLabel")
    StatsLbl.Size = UDim2.new(1, 0, 0, 18)
    StatsLbl.Position = UDim2.new(0, 0, 0, 20)
    StatsLbl.Text = "Plecak: 0 / 0 (0%) | Miód: 0"
    StatsLbl.TextColor3 = Theme.TextPrimary
    StatsLbl.TextSize = 10
    StatsLbl.Font = Enum.Font.GothamBold
    StatsLbl.TextXAlignment = Enum.TextXAlignment.Left
    StatsLbl.BackgroundTransparency = 1
    StatsLbl.ZIndex = 4
    StatsLbl.Parent = farmCard

    local barTrack = Instance.new("Frame")
    barTrack.Size = UDim2.new(1, 0, 0, 6)
    barTrack.Position = UDim2.new(0, 0, 0, 41)
    barTrack.BackgroundColor3 = Theme.BtnBase
    barTrack.BackgroundTransparency = 0.25
    barTrack.BorderSizePixel = 0
    barTrack.ZIndex = 4
    barTrack.Parent = farmCard
    Instance.new("UICorner", barTrack).CornerRadius = UDim.new(1, 0)

    local barFill = Instance.new("Frame")
    barFill.Size = UDim2.new(0, 0, 1, 0)
    barFill.BackgroundColor3 = Theme.AccentViolet
    barFill.BorderSizePixel = 0
    barFill.ZIndex = 5
    barFill.Parent = barTrack
    Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)
    State._ui.polFill = barFill

    StatusBox = State._ui.makeStatusBox(farmCard, State.Status, UDim2.new(0, 0, 0, 54), UDim2.new(1, 0, 0, 42), Theme.TextPrimary)
    StatusBox.TextSize = 10
    StatusBox.TextXAlignment = Enum.TextXAlignment.Left
    do
        local accentBar = Instance.new("Frame")
        accentBar.Size = UDim2.new(0, 3, 1, -10)
        accentBar.Position = UDim2.new(0, -4, 0, 5)
        accentBar.BackgroundColor3 = Theme.AccentViolet
        accentBar.BorderSizePixel = 0
        accentBar.ZIndex = StatusBox.ZIndex + 1
        accentBar.Parent = StatusBox
        Instance.new("UICorner", accentBar).CornerRadius = UDim.new(1, 0)
    end

    DrawerBtn = makeBtn(farmCard, "🗺️ Kraina: Pine Tree Forest  ▼", UDim2.new(0, 0, 0, 102), UDim2.new(0.58, -3, 0, 32), Theme.BtnBase)
    DrawerBtn.TextSize = 9
    DrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", DrawerBtn).PaddingLeft = UDim.new(0, 8)

    State._ui.mainFieldBtn = makeBtn(farmCard, "🎯 Main: Pine Tree Forest  ▼", UDim2.new(0.58, 3, 0, 102), UDim2.new(0.42, -3, 0, 32), Theme.BtnBase)
    State._ui.mainFieldBtn.TextSize = 8
    State._ui.mainFieldBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", State._ui.mainFieldBtn).PaddingLeft = UDim.new(0, 6)

    FarmBtn = makeBtn(farmCard, "🌾 AUTO FARM: OFF", UDim2.new(0, 0, 0, 140), UDim2.new(0.68, -3, 0, 42), Theme.BtnBase)
    FarmBtn.TextSize = 11

    State._ui.optBtn = makeBtn(farmCard, "⚡ OPT 30FPS: OFF", UDim2.new(0.68, 3, 0, 140), UDim2.new(0.32, -3, 0, 42), Theme.BtnBase)
    State._ui.optBtn.TextSize = 9

    -- Card 2 (Top Right Narrower): Quick Actions
    local quickCard = State._ui.makeCard(dash, "⚙️ QUICK ACTIONS", UDim2.new(0, 386, 0, 0), UDim2.new(0, 250, 0, 206), 3)
    ConvBtn        = makeBtn(quickCard, "🍯 CONVERT: ON",   UDim2.new(0, 0, 0, 22),  UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    TokBtn         = makeBtn(quickCard, "🪙 TOKENY: ON",    UDim2.new(0.5, 4, 0, 22), UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    AttachBtn      = makeBtn(quickCard, "🔄 ATTACH: ON",    UDim2.new(0, 0, 0, 54),  UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    ClaimHiveBtn   = makeBtn(quickCard, "🏠 HIVE: ON",      UDim2.new(0.5, 4, 0, 54), UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    AllTokensBtn   = makeBtn(quickCard, "🧲 ALL TOK: OFF",  UDim2.new(0, 0, 0, 86), UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    WealthClockBtn = makeBtn(quickCard, "⏰ WEALTH: OFF",   UDim2.new(0.5, 4, 0, 86),UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    ConvBtn.TextSize = 9; TokBtn.TextSize = 9; AttachBtn.TextSize = 9; ClaimHiveBtn.TextSize = 9; AllTokensBtn.TextSize = 9; WealthClockBtn.TextSize = 9

    State._ui.speedBtn = makeBtn(quickCard, "💨 SPEED x10: OFF", UDim2.new(0, 0, 0, 118), UDim2.new(0.5, -4, 0, 28), Theme.BtnBase)
    State._ui.speedBtn.TextSize = 8
    State._ui.sprinklerBtn = makeBtn(quickCard, "🚿 SPRINKLER: ON", UDim2.new(0.5, 4, 0, 118), UDim2.new(0.5, -4, 0, 28), Theme.StatusMintDark)
    State._ui.sprinklerBtn.TextSize = 8

    NowConvBtn = makeBtn(quickCard, "🏠 KONWERTUJ", UDim2.new(0, 0, 0, 150), UDim2.new(0.36, -3, 0, 30), Theme.AccentViolet)
    NowConvBtn.TextSize = 8
    State._ui.setBtnTheme(NowConvBtn, "nowconv", Theme.AccentViolet, Theme.AccentHover, Theme.CardStroke, 0.42)

    State._ui.copyBeesBtn = makeBtn(quickCard, "🐝 PSZCZOŁY", UDim2.new(0.36, 1, 0, 150), UDim2.new(0.32, -2, 0, 30), Theme.StatusMintDark)
    State._ui.copyBeesBtn.TextSize = 8
    State._ui.setBtnTheme(State._ui.copyBeesBtn, "copybees", Theme.StatusMintDark, Color3.fromRGB(30, 74, 62), Theme.StatusMint, 0.35)

    State._ui.copyStatsBtn = makeBtn(quickCard, "📊 STATYSTYKI", UDim2.new(0.68, 3, 0, 150), UDim2.new(0.32, -3, 0, 30), Theme.StatusMintDark)
    State._ui.copyStatsBtn.TextSize = 8
    State._ui.setBtnTheme(State._ui.copyStatsBtn, "copystats", Theme.StatusMintDark, Color3.fromRGB(30, 74, 62), Theme.StatusMint, 0.35)

    -- Card 3 (Bottom Left): Auto Quest
    local questCard = State._ui.makeCard(dash, "🐻 AUTO QUEST", UDim2.new(0, 0, 0, 218), UDim2.new(0, 326, 0, 166), 3)
    QuestLbl = State._ui.makeStatusBox(questCard, State.QuestStatus, UDim2.new(0, 0, 0, 22), UDim2.new(1, 0, 0, 44), Theme.TextPrimary)
    QuestLbl.TextSize = 9
    BearDrawerBtn = makeBtn(questCard, "🐻 Miś: Black Bear  ▼", UDim2.new(0, 0, 0, 72), UDim2.new(1, 0, 0, 30), Theme.BtnBase)
    BearDrawerBtn.TextSize = 10
    BearDrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", BearDrawerBtn).PaddingLeft = UDim.new(0, 10)
    QuestBtn = makeBtn(questCard, "📜 AUTO QUEST: OFF", UDim2.new(0, 0, 0, 108), UDim2.new(1, 0, 0, 34), Theme.BtnBase)
    QuestBtn.TextSize = 10

    -- Card 4 (Bottom Right): Planters & Sprouts
    local ecoCard = State._ui.makeCard(dash, "🌿 PLANTERY & SPROUTY", UDim2.new(0, 338, 0, 218), UDim2.new(0, 298, 0, 166), 3)
    PlantersBtn = makeBtn(ecoCard, "🪴 PLANTERS: ON", UDim2.new(0, 0, 0, 24), UDim2.new(0, 132, 0, 35), Theme.BtnBase)
    PlantersBtn.TextSize = 9
    PlanterLbl  = State._ui.makeStatusBox(ecoCard, State.PlanterStatus, UDim2.new(0, 140, 0, 24), UDim2.new(1, -140, 0, 35), Theme.StatusMint)
    PlanterLbl.TextSize = 8

    SproutBtn   = makeBtn(ecoCard, "🌱 AUTO SPROUT: ON", UDim2.new(0, 0, 0, 65), UDim2.new(0, 132, 0, 35), Theme.BtnBase)
    SproutBtn.TextSize = 9
    SproutLbl   = State._ui.makeStatusBox(ecoCard, State.SproutStatus, UDim2.new(0, 140, 0, 65), UDim2.new(1, -140, 0, 35), Theme.StatusMint)
    SproutLbl.TextSize = 9

    State._ui.specSproutBtn = makeBtn(ecoCard, "🌟 LEG. SPROUT: ON", UDim2.new(0, 0, 0, 106), UDim2.new(0, 132, 0, 35), Theme.BtnBase)
    State._ui.specSproutBtn.TextSize = 9
    State._ui.specSproutLbl = State._ui.makeStatusBox(ecoCard, State.SpecSproutStatus, UDim2.new(0, 140, 0, 106), UDim2.new(1, -140, 0, 35), Theme.StatusAmber)
    State._ui.specSproutLbl.TextSize = 8
end

-- WORLD & BLOOM PAGE: 3 Bento Cards (Bloom Petals + Puffshroom + Session Overview)
local PuffBtn, PuffLbl
do
    local wp = State._ui.pages.world
    local bloomCard = State._ui.makeCard(wp, "🌸 BLOOM PETALS & POLE", UDim2.new(0, 0, 0, 0), UDim2.new(0, 374, 0, 244), 3)

    local bDrawerBtn = makeBtn(bloomCard, "🌸 Kolor Blooma: Any  ▼", UDim2.new(0, 0, 0, 26), UDim2.new(1, 0, 0, 34), Theme.BtnBase)
    bDrawerBtn.TextSize = 10
    bDrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", bDrawerBtn).PaddingLeft = UDim.new(0, 10)

    local bBtn = makeBtn(bloomCard, "🌸 BLOOM PETALS: OFF", UDim2.new(0, 0, 0, 70), UDim2.new(0, 166, 0, 66), Theme.BtnBase)
    bBtn.TextSize = 10
    local bLbl = State._ui.makeStatusBox(bloomCard, State.BloomStatus, UDim2.new(0, 174, 0, 70), UDim2.new(1, -174, 0, 66), Theme.StatusRose)
    bLbl.TextSize = 9

    local bfBtn = makeBtn(bloomCard, "🌺 BLOOMS ON FIELD: OFF", UDim2.new(0, 0, 0, 146), UDim2.new(0, 166, 0, 66), Theme.BtnBase)
    bfBtn.TextSize = 9
    local bfLbl = State._ui.makeStatusBox(bloomCard, State.BloomsOnFieldStatus, UDim2.new(0, 174, 0, 146), UDim2.new(1, -174, 0, 66), Theme.StatusRose)
    bfLbl.TextSize = 9

    local puffCard = State._ui.makeCard(wp, "🍄 PUFFSHROOM HUNTER", UDim2.new(0, 386, 0, 0), UDim2.new(0, 250, 0, 116), 3)
    PuffBtn = makeBtn(puffCard, "🍄 PUFFSHROOM: OFF", UDim2.new(0, 0, 0, 22), UDim2.new(1, 0, 0, 32), Theme.BtnBase)
    PuffBtn.TextSize = 10
    PuffLbl = State._ui.makeStatusBox(puffCard, State.PuffStatus, UDim2.new(0, 0, 0, 60), UDim2.new(1, 0, 0, 32), Theme.CardStroke)
    PuffLbl.TextSize = 9

    local meteorCard = State._ui.makeCard(wp, "☄️ METEOR & 🎋 RUNES", UDim2.new(0, 386, 0, 128), UDim2.new(0, 250, 0, 116), 3)
    State._ui.meteorBtn = makeBtn(meteorCard, "☄️ METEOR: OFF", UDim2.new(0, 0, 0, 22), UDim2.new(0.5, -3, 0, 32), Theme.BtnBase)
    State._ui.meteorBtn.TextSize = 8
    State._ui.meteorLbl = State._ui.makeStatusBox(meteorCard, State.MeteorStatus, UDim2.new(0, 0, 0, 60), UDim2.new(0.5, -3, 0, 32), Theme.StatusAmber)
    State._ui.meteorLbl.TextSize = 8
    State._ui.runesBtn = makeBtn(meteorCard, "🎋 RUNES: OFF", UDim2.new(0.5, 3, 0, 22), UDim2.new(0.5, -3, 0, 32), Theme.BtnBase)
    State._ui.runesBtn.TextSize = 8
    State._ui.runesLbl = State._ui.makeStatusBox(meteorCard, State.RunesStatus, UDim2.new(0.5, 3, 0, 60), UDim2.new(0.5, -3, 0, 32), Theme.StatusMint)
    State._ui.runesLbl.TextSize = 8

    local ovCard = State._ui.makeCard(wp, "⚡ BOOSTER, ✨ FIREFLIES, ⚔️ VICIOUS, 🌪️ WINDY, 🧠 MEMORY & 🎄 BEESMAS", UDim2.new(0, 0, 0, 256), UDim2.new(1, 0, 0, 128), 3)
    State._ui.boosterDrawerBtn = makeBtn(ovCard, "⚡ Tryb: Wszystkie Boostery  ▼", UDim2.new(0, 0, 0, 22), UDim2.new(0, 104, 0, 24), Theme.BtnBase)
    State._ui.boosterDrawerBtn.TextSize = 7
    State._ui.boosterDrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", State._ui.boosterDrawerBtn).PaddingLeft = UDim.new(0, 4)
    State._ui.boosterBtn = makeBtn(ovCard, "⚡ BOOSTER: ON", UDim2.new(0, 0, 0, 50), UDim2.new(0, 104, 0, 26), Theme.StatusMintDark)
    State._ui.boosterBtn.TextSize = 7
    State._ui.boosterLbl = State._ui.makeStatusBox(ovCard, State.BoosterStatus, UDim2.new(0, 0, 0, 80), UDim2.new(0, 104, 0, 22), Theme.StatusAmber)
    State._ui.boosterLbl.TextSize = 7

    State._ui.fireflyBtn = makeBtn(ovCard, "✨ FIREFLIES: OFF", UDim2.new(0, 110, 0, 22), UDim2.new(0, 78, 0, 36), Theme.BtnBase)
    State._ui.fireflyBtn.TextSize = 7
    State._ui.fireflyLbl = State._ui.makeStatusBox(ovCard, State.FireflyStatus, UDim2.new(0, 110, 0, 62), UDim2.new(0, 78, 0, 40), Theme.StatusAmber)
    State._ui.fireflyLbl.TextSize = 7

    State._ui.viciousBtn = makeBtn(ovCard, "⚔️ VICIOUS: OFF", UDim2.new(0, 194, 0, 22), UDim2.new(0, 78, 0, 36), Theme.BtnBase)
    State._ui.viciousBtn.TextSize = 7
    State._ui.viciousLbl = State._ui.makeStatusBox(ovCard, State.ViciousStatus, UDim2.new(0, 194, 0, 62), UDim2.new(0, 78, 0, 40), Theme.StatusRose)
    State._ui.viciousLbl.TextSize = 7

    State._ui.windyBtn = makeBtn(ovCard, "🌪️ WINDY: OFF", UDim2.new(0, 278, 0, 22), UDim2.new(0, 78, 0, 36), Theme.BtnBase)
    State._ui.windyBtn.TextSize = 7
    State._ui.windyLbl = State._ui.makeStatusBox(ovCard, State.WindyStatus, UDim2.new(0, 278, 0, 62), UDim2.new(0, 78, 0, 40), Theme.CardStroke)
    State._ui.windyLbl.TextSize = 7

    local function makeMiniTile(xOff, w, cap, col)
        local box = Instance.new("Frame")
        box.Position = UDim2.new(0, xOff, 0, 24)
        box.Size = UDim2.new(0, w, 0, 78)
        box.BackgroundColor3 = Theme.GlassStatus
        box.BackgroundTransparency = 0.25
        box.BorderSizePixel = 0
        box.ZIndex = 4
        box.Parent = ovCard
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, Theme.RadiusControl)
        local bs = Instance.new("UIStroke", box)
        bs.Color = Theme.CardStroke
        bs.Thickness = 1
        bs.Transparency = 0.78

        local cl = Instance.new("TextLabel")
        cl.Size = UDim2.new(1, -16, 0, 16)
        cl.Position = UDim2.new(0, 8, 0, 8)
        cl.Text = cap
        cl.TextColor3 = Theme.TextMuted
        cl.TextSize = 9
        cl.Font = Enum.Font.GothamBold
        cl.TextXAlignment = Enum.TextXAlignment.Left
        cl.BackgroundTransparency = 1
        cl.ZIndex = 5
        cl.Parent = box

        local vl = Instance.new("TextLabel")
        vl.Size = UDim2.new(1, -16, 0, 44)
        vl.Position = UDim2.new(0, 8, 0, 26)
        vl.Text = "-"
        vl.TextColor3 = col
        vl.TextSize = 11
        vl.Font = Enum.Font.GothamBold
        vl.TextWrapped = true
        vl.TextXAlignment = Enum.TextXAlignment.Left
        vl.BackgroundTransparency = 1
        vl.ZIndex = 5
        vl.Parent = box
        return vl
    end
    State._ui.memBtn = makeBtn(ovCard, "🧠 MEMORY: ON", UDim2.new(0, 362, 0, 22), UDim2.new(0, 88, 0, 36), Theme.StatusMintDark)
    State._ui.memBtn.TextSize = 7
    State._ui.memLbl = State._ui.makeStatusBox(ovCard, State.MemoryStatus, UDim2.new(0, 362, 0, 62), UDim2.new(0, 88, 0, 40), Theme.StatusMint)
    State._ui.memLbl.TextSize = 7

    State._ui.beesmasDrawerBtn = makeBtn(ovCard, "🎄 Lista (9/9)  ▼", UDim2.new(0, 456, 0, 22), UDim2.new(0, 100, 0, 24), Theme.BtnBase)
    State._ui.beesmasDrawerBtn.TextSize = 7
    State._ui.beesmasDrawerBtn.TextXAlignment = Enum.TextXAlignment.Left
    Instance.new("UIPadding", State._ui.beesmasDrawerBtn).PaddingLeft = UDim.new(0, 4)
    State._ui.beesmasBtn = makeBtn(ovCard, "🎄 BEESMAS: OFF", UDim2.new(0, 456, 0, 50), UDim2.new(0, 100, 0, 26), Theme.BtnBase)
    State._ui.beesmasBtn.TextSize = 7
    State._ui.beesmasLbl = State._ui.makeStatusBox(ovCard, State.BeesmasStatus, UDim2.new(0, 456, 0, 80), UDim2.new(0, 100, 0, 22), Theme.StatusMint)
    State._ui.beesmasLbl.TextSize = 7

    State._ui.wWatchLbl   = makeMiniTile(562, 50, "🛡️ WATCH",     Theme.CardStroke)

    State._bloomUI = {
        drawerBtn = bDrawerBtn,
        drawerFrame = nil,
        colorBtns = {},
        btn = bBtn,
        lbl = bLbl,
        fieldBtn = bfBtn,
        fieldLbl = bfLbl,
    }
end

-- FLOATING GLASS DRAWERS (parented to Main at ZIndex 40 so never clipped by Bento cards)
local DrawerFrame = Instance.new("ScrollingFrame")
DrawerFrame.Size = UDim2.new(0, 350, 0, 224)
DrawerFrame.Position = UDim2.new(0, 24, 0, 212)
DrawerFrame.BackgroundColor3 = Theme.GlassDrawer
DrawerFrame.BackgroundTransparency = Theme.DrawerTrans
DrawerFrame.BorderSizePixel = 0
DrawerFrame.ScrollBarThickness = 5
DrawerFrame.ScrollBarImageColor3 = Theme.AccentViolet
DrawerFrame.CanvasSize = UDim2.new(0, 0, 0, #FIELDS * 28 + 10)
DrawerFrame.Visible = false
DrawerFrame.Active = true
DrawerFrame.ZIndex = 40
DrawerFrame.Parent = Main
Instance.new("UICorner", DrawerFrame).CornerRadius = UDim.new(0, Theme.RadiusCard)
do
    local s = Instance.new("UIStroke", DrawerFrame)
    s.Color = Theme.CardStroke
    s.Thickness = 1.2
    s.Transparency = 0.45
end

local FieldBtns = {}
for i, f in ipairs(FIELDS) do
    local b = makeBtn(DrawerFrame, string.format("  [%s] %s", f.tag, f.name), UDim2.new(0, 8, 0, 6 + (i - 1) * 28), UDim2.new(1, -20, 0, 24), Theme.BtnBase)
    b.TextSize = 10
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.ZIndex = 41
    FieldBtns[f.name] = { btn = b, tag = f.tag }
end

do
    local mfDrawer = Instance.new("ScrollingFrame")
    mfDrawer.Size = UDim2.new(0, 260, 0, 224)
    mfDrawer.Position = UDim2.new(0, 124, 0, 212)
    mfDrawer.BackgroundColor3 = Theme.GlassDrawer
    mfDrawer.BackgroundTransparency = Theme.DrawerTrans
    mfDrawer.BorderSizePixel = 0
    mfDrawer.ScrollBarThickness = 5
    mfDrawer.ScrollBarImageColor3 = Theme.StatusMint
    mfDrawer.CanvasSize = UDim2.new(0, 0, 0, #FIELDS * 28 + 10)
    mfDrawer.Visible = false
    mfDrawer.Active = true
    mfDrawer.ZIndex = 41
    mfDrawer.Parent = Main
    Instance.new("UICorner", mfDrawer).CornerRadius = UDim.new(0, Theme.RadiusCard)
    local s = Instance.new("UIStroke", mfDrawer)
    s.Color = Theme.StatusMint
    s.Thickness = 1.2
    s.Transparency = 0.45
    local mfBtns = {}
    for i, f in ipairs(FIELDS) do
        local b = makeBtn(mfDrawer, string.format("  [%s] %s", f.tag, f.name), UDim2.new(0, 8, 0, 6 + (i - 1) * 28), UDim2.new(1, -20, 0, 24), Theme.BtnBase)
        b.TextSize = 10
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.ZIndex = 42
        mfBtns[f.name] = { btn = b, tag = f.tag }
    end
    State._ui.mainFieldDrawerFrame = mfDrawer
    State._ui.mainFieldBtns = mfBtns
end

local BearDrawerFrame = Instance.new("ScrollingFrame")
BearDrawerFrame.Size = UDim2.new(0, 302, 0, 204)
BearDrawerFrame.Position = UDim2.new(0, 24, 0, 154)
BearDrawerFrame.BackgroundColor3 = Theme.GlassDrawer
BearDrawerFrame.BackgroundTransparency = Theme.DrawerTrans
BearDrawerFrame.BorderSizePixel = 0
BearDrawerFrame.ScrollBarThickness = 5
BearDrawerFrame.ScrollBarImageColor3 = Theme.AccentViolet
BearDrawerFrame.CanvasSize = UDim2.new(0, 0, 0, #QUEST_BEARS * 28 + 10)
BearDrawerFrame.Visible = false
BearDrawerFrame.Active = true
BearDrawerFrame.ZIndex = 42
BearDrawerFrame.Parent = Main
Instance.new("UICorner", BearDrawerFrame).CornerRadius = UDim.new(0, Theme.RadiusCard)
do
    local s = Instance.new("UIStroke", BearDrawerFrame)
    s.Color = Theme.CardStroke
    s.Thickness = 1.2
    s.Transparency = 0.45
end

local BearBtns = {}
for i, bInfo in ipairs(QUEST_BEARS) do
    local b = makeBtn(BearDrawerFrame, string.format("  [%s] %s (%s)", bInfo.tag, bInfo.name, bInfo.note),
        UDim2.new(0, 8, 0, 6 + (i - 1) * 28), UDim2.new(1, -20, 0, 24), Theme.BtnBase)
    b.TextSize = 10
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.ZIndex = 43
    BearBtns[bInfo.name] = { btn = b, tag = bInfo.tag, note = bInfo.note }
end

do
    local bDrawerFrame = Instance.new("ScrollingFrame")
    bDrawerFrame.Size = UDim2.new(0, 350, 0, 224)
    bDrawerFrame.Position = UDim2.new(0, 24, 0, 138)
    bDrawerFrame.BackgroundColor3 = Theme.GlassDrawer
    bDrawerFrame.BackgroundTransparency = Theme.DrawerTrans
    bDrawerFrame.BorderSizePixel = 0
    bDrawerFrame.ScrollBarThickness = 5
    bDrawerFrame.ScrollBarImageColor3 = Theme.StatusRose
    bDrawerFrame.CanvasSize = UDim2.new(0, 0, 0, #State._bloomColors * 26 + 10)
    bDrawerFrame.Visible = false
    bDrawerFrame.Active = true
    bDrawerFrame.ZIndex = 44
    bDrawerFrame.Parent = Main
    Instance.new("UICorner", bDrawerFrame).CornerRadius = UDim.new(0, Theme.RadiusCard)
    local s = Instance.new("UIStroke", bDrawerFrame)
    s.Color = Theme.CardStroke
    s.Thickness = 1.2
    s.Transparency = 0.45

    local cBtns = {}
    for i, cInfo in ipairs(State._bloomColors) do
        local cb = makeBtn(bDrawerFrame, "  " .. cInfo.label,
            UDim2.new(0, 8, 0, 6 + (i - 1) * 26), UDim2.new(1, -20, 0, 22), Theme.BtnBase)
        cb.TextSize = 10
        cb.TextXAlignment = Enum.TextXAlignment.Left
        cb.ZIndex = 45
        cBtns[cInfo.name] = { btn = cb, label = cInfo.label }
    end
    State._bloomUI.drawerFrame = bDrawerFrame
    State._bloomUI.colorBtns = cBtns
end

do
    local bsDrawer = Instance.new("ScrollingFrame")
    bsDrawer.Size = UDim2.new(0, 220, 0, 126)
    bsDrawer.Position = UDim2.new(0, 24, 0, 214)
    bsDrawer.BackgroundColor3 = Theme.GlassDrawer
    bsDrawer.BackgroundTransparency = Theme.DrawerTrans
    bsDrawer.BorderSizePixel = 0
    bsDrawer.ScrollBarThickness = 5
    bsDrawer.ScrollBarImageColor3 = Theme.StatusAmber
    bsDrawer.CanvasSize = UDim2.new(0, 0, 0, #State._booster.options * 28 + 10)
    bsDrawer.Visible = false
    bsDrawer.Active = true
    bsDrawer.ZIndex = 46
    bsDrawer.Parent = Main
    Instance.new("UICorner", bsDrawer).CornerRadius = UDim.new(0, Theme.RadiusCard)
    local bs = Instance.new("UIStroke", bsDrawer)
    bs.Color = Theme.CardStroke
    bs.Thickness = 1.2
    bs.Transparency = 0.45

    local opts = {}
    for i, opt in ipairs(State._booster.options) do
        local ob = makeBtn(bsDrawer, "  " .. opt.name,
            UDim2.new(0, 8, 0, 6 + (i - 1) * 28), UDim2.new(1, -20, 0, 24), Theme.BtnBase)
        ob.TextSize = 10
        ob.TextXAlignment = Enum.TextXAlignment.Left
        ob.ZIndex = 47
        opts[opt.name] = { btn = ob, label = opt.name }
    end
    State._ui.boosterDrawerFrame = bsDrawer
    State._ui.boosterOptBtns = opts
end

do
    local bmDrawer = Instance.new("ScrollingFrame")
    bmDrawer.Size = UDim2.new(0, 290, 0, 210)
    bmDrawer.Position = UDim2.new(0, 360, 0, 124)
    bmDrawer.BackgroundColor3 = Theme.GlassDrawer
    bmDrawer.BackgroundTransparency = Theme.DrawerTrans
    bmDrawer.BorderSizePixel = 0
    bmDrawer.ScrollBarThickness = 5
    bmDrawer.ScrollBarImageColor3 = Theme.StatusMint
    bmDrawer.CanvasSize = UDim2.new(0, 0, 0, #State._beesmas.items * 28 + 10)
    bmDrawer.Visible = false
    bmDrawer.Active = true
    bmDrawer.ZIndex = 48
    bmDrawer.Parent = Main
    Instance.new("UICorner", bmDrawer).CornerRadius = UDim.new(0, Theme.RadiusCard)
    local bms = Instance.new("UIStroke", bmDrawer)
    bms.Color = Theme.CardStroke
    bms.Thickness = 1.2
    bms.Transparency = 0.45

    local bmOpts = {}
    for i, item in ipairs(State._beesmas.items) do
        local tag = item.dropsTokens and " [20s]" or ""
        local ob = makeBtn(bmDrawer, "  ☑ " .. item.label .. tag,
            UDim2.new(0, 8, 0, 6 + (i - 1) * 28), UDim2.new(1, -20, 0, 24), Theme.BtnBase)
        ob.TextSize = 9
        ob.TextXAlignment = Enum.TextXAlignment.Left
        ob.ZIndex = 49
        bmOpts[item.name] = { btn = ob, label = item.label .. tag }
    end
    State._ui.beesmasDrawerFrame = bmDrawer
    State._ui.beesmasOptBtns = bmOpts
end

-- PERFORMANCE PAGE: Glassmorphic Bento Grid
do
    local pFrame = Instance.new("Frame")
    pFrame.Size = UDim2.new(1, -24, 1, -92)
    pFrame.Position = UDim2.new(0, 12, 0, 62)
    pFrame.BackgroundTransparency = 1
    pFrame.Visible = false
    pFrame.ZIndex = 20
    pFrame.Parent = Main
    State._ui.pages.perf = pFrame

    local hero, hs = State._ui.makeCard(pFrame, "🍯 ŚREDNIA MIODU / H", UDim2.new(0, 0, 0, 0), UDim2.new(0, 276, 0, 108), 21)
    hs.Color = Theme.AccentViolet
    hs.Transparency = 0.42

    local heroVal = Instance.new("TextLabel")
    heroVal.Size = UDim2.new(1, 0, 0, 56)
    heroVal.Position = UDim2.new(0, 0, 0, 24)
    heroVal.Text = "+0 / h"
    heroVal.TextColor3 = Theme.StatusAmber
    heroVal.TextSize = 28
    heroVal.Font = Enum.Font.GothamBlack
    heroVal.TextXAlignment = Enum.TextXAlignment.Left
    heroVal.BackgroundTransparency = 1
    heroVal.ZIndex = 22
    heroVal.Parent = hero

    local function makeStatCard(xPos, titleTxt, accent)
        local c = State._ui.makeCard(pFrame, titleTxt, UDim2.new(0, xPos, 0, 0), UDim2.new(0, 108, 0, 108), 21)
        local vLbl = Instance.new("TextLabel")
        vLbl.Size = UDim2.new(1, 0, 0, 52)
        vLbl.Position = UDim2.new(0, 0, 0, 26)
        vLbl.Text = "0"
        vLbl.TextColor3 = accent
        vLbl.TextSize = 15
        vLbl.Font = Enum.Font.GothamBlack
        vLbl.TextWrapped = true
        vLbl.TextXAlignment = Enum.TextXAlignment.Left
        vLbl.BackgroundTransparency = 1
        vLbl.ZIndex = 22
        vLbl.Parent = c
        return vLbl
    end

    local timeLbl = makeStatCard(288, "⏱️ SESJA",     Theme.TextPrimary)
    local totLbl  = makeStatCard(408, "💰 ZDOBYTO",   Theme.StatusMint)
    local minLbl  = makeStatCard(528, "⚡ MIÓD / M",  Theme.CardStroke)

    local listCard = State._ui.makeCard(pFrame, "🎒 PRZYBYŁE ITEMY  (Łącznie | /min | /h)", UDim2.new(0, 0, 0, 120), UDim2.new(1, 0, 0, 264), 21)

    local resetBtn = makeBtn(listCard, "🔄 Reset", UDim2.new(1, -84, 0, -4), UDim2.new(0, 84, 0, 24), Theme.StatusDanger)
    resetBtn.TextSize = 10
    resetBtn.ZIndex = 23
    State._ui.setBtnTheme(resetBtn, "reset", Theme.StatusDanger, Color3.fromRGB(245, 78, 88), Theme.StatusDanger, 0.45)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -26)
    scroll.Position = UDim2.new(0, 0, 0, 26)
    scroll.BackgroundColor3 = Theme.GlassStatus
    scroll.BackgroundTransparency = 0.35
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 5
    scroll.ScrollBarImageColor3 = Theme.AccentViolet
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ZIndex = 22
    scroll.Parent = listCard
    Instance.new("UICorner", scroll).CornerRadius = UDim.new(0, Theme.RadiusControl)

    local layout = Instance.new("UIListLayout", scroll)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 6)

    local pad = Instance.new("UIPadding", scroll)
    pad.PaddingTop = UDim.new(0, 6)
    pad.PaddingLeft = UDim.new(0, 6)
    pad.PaddingRight = UDim.new(0, 10)
    pad.PaddingBottom = UDim.new(0, 6)

    local emptyLbl = Instance.new("TextLabel")
    emptyLbl.Size = UDim2.new(1, -16, 0, 56)
    emptyLbl.Position = UDim2.new(0, 8, 0, 32)
    emptyLbl.Text = "Brak przybyłych itemów w tej sesji.\nZbieraj pyłek, tokeny, moby lub plantery!"
    emptyLbl.TextColor3 = Theme.TextMuted
    emptyLbl.TextSize = 11
    emptyLbl.Font = Enum.Font.GothamMedium
    emptyLbl.TextWrapped = true
    emptyLbl.BackgroundTransparency = 1
    emptyLbl.ZIndex = 23
    emptyLbl.Parent = scroll

    State._perf.ui.frame = pFrame
    State._perf.ui.heroVal = heroVal
    State._perf.ui.timeLbl = timeLbl
    State._perf.ui.totLbl = totLbl
    State._perf.ui.minLbl = minLbl
    State._perf.ui.resetBtn = resetBtn
    State._perf.ui.scroll = scroll
    State._perf.ui.emptyLbl = emptyLbl
end

State._perf.render = function()
    local p = State._perf
    local ui = p.ui
    if not ui.frame then return end

    local activeTab = p.tab or "farm"
    if State._ui.tabActive ~= activeTab then
        State._ui.tabActive = activeTab
        for key, pg in pairs(State._ui.pages) do
            pg.Visible = (key == activeTab)
        end
        for key, tInfo in pairs(State._ui.tabBtns) do
            local isSel = (key == activeTab)
            State._ui.tween(tInfo.btn, Theme.TweenMed, {
                TextColor3 = isSel and Theme.TextPrimary or Theme.TextMuted,
            })
            if isSel and State._ui.tabPill then
                State._ui.tween(State._ui.tabPill, Theme.TweenMed, {
                    Position = UDim2.new(0, tInfo.x, 0.5, -12),
                    Size = UDim2.new(0, tInfo.w, 0, 24),
                })
            end
        end
    end
    if activeTab ~= "perf" then return end

    local elapsedSec = p.ready and math.max(1, os.clock() - p.startedAt) or 0
    local rateSec = p.ready and math.max(3, elapsedSec) or 1
    local hPerMin = p.ready and (p.earnedHoney / (rateSec / 60)) or 0
    local hPerHr  = p.ready and (p.earnedHoney / (rateSec / 3600)) or 0

    ui.heroVal.Text = p.ready and ("+" .. formatNum(hPerHr) .. " / h") or "Ładowanie..."
    ui.timeLbl.Text = p.fmtTime(elapsedSec)
    ui.totLbl.Text  = "+" .. formatNum(p.earnedHoney)
    ui.minLbl.Text  = "+" .. formatNum(hPerMin) .. "/m"

    local sorted = {}
    for k, amt in pairs(p.gainedItems) do
        if amt > 0 then
            table.insert(sorted, { key = k, amt = amt })
        end
    end
    table.sort(sorted, function(a, b)
        if a.amt ~= b.amt then return a.amt > b.amt end
        return a.key < b.key
    end)

    ui.emptyLbl.Visible = (#sorted == 0)
    local activeSet = {}
    for idx, entry in ipairs(sorted) do
        activeSet[entry.key] = true
        local r = p.rowMap[entry.key]
        if not r then
            local rf = Instance.new("Frame")
            rf.Size = UDim2.new(1, 0, 0, 26)
            rf.BackgroundColor3 = Theme.BtnBase
            rf.BackgroundTransparency = 0.28
            rf.BorderSizePixel = 0
            rf.ZIndex = 23
            rf.Parent = ui.scroll
            Instance.new("UICorner", rf).CornerRadius = UDim.new(0, 7)
            local rs = Instance.new("UIStroke", rf)
            rs.Color = Theme.CardStroke
            rs.Thickness = 1
            rs.Transparency = 0.80

            local nl = Instance.new("TextLabel")
            nl.Size = UDim2.new(0.46, -8, 1, 0)
            nl.Position = UDim2.new(0, 8, 0, 0)
            nl.Text = p.prettyItemName(entry.key)
            nl.TextColor3 = Theme.TextPrimary
            nl.TextSize = 10
            nl.Font = Enum.Font.GothamBold
            nl.TextXAlignment = Enum.TextXAlignment.Left
            nl.TextTruncate = Enum.TextTruncate.AtEnd
            nl.BackgroundTransparency = 1
            nl.ZIndex = 24
            nl.Parent = rf

            local vl = Instance.new("TextLabel")
            vl.Size = UDim2.new(0.54, -8, 1, 0)
            vl.Position = UDim2.new(0.46, 0, 0, 0)
            vl.TextColor3 = Theme.StatusMint
            vl.TextSize = 9
            vl.Font = Enum.Font.GothamBold
            vl.TextXAlignment = Enum.TextXAlignment.Right
            vl.BackgroundTransparency = 1
            vl.ZIndex = 24
            vl.Parent = rf

            r = { frame = rf, valLbl = vl }
            p.rowMap[entry.key] = r
        end
        r.frame.LayoutOrder = idx
        local perM = p.ready and (entry.amt / (rateSec / 60)) or 0
        local perH = p.ready and (entry.amt / (rateSec / 3600)) or 0
        r.valLbl.Text = string.format("+%s  (%s/m | %s/h)", formatNum(entry.amt), p.fmtRate(perM), p.fmtRate(perH))
    end
    for k, r in pairs(p.rowMap) do
        if not activeSet[k] and r and r.frame then
            r.frame:Destroy()
            p.rowMap[k] = nil
        end
    end
    ui.scroll.CanvasSize = UDim2.new(0, 0, 0, #sorted * 32 + 12)
end

local Footer = Instance.new("TextLabel")
Footer.Size = UDim2.new(1, -24, 0, 18)
Footer.Position = UDim2.new(0, 12, 1, -24)
Footer.Text = "[–] Minimalizuj • [End] Wyłącz • [Right Ctrl] Ukryj  |  🛡️ Watchdog 5m"
Footer.TextColor3 = Theme.TextMuted
Footer.TextSize = 9
Footer.Font = Enum.Font.GothamMedium
Footer.TextXAlignment = Enum.TextXAlignment.Left
Footer.BackgroundTransparency = 1
Footer.ZIndex = 4
Footer.Parent = Main

local function refreshUI()
    local pol, cap, hon = getCoreStats()
    local ratio = math.clamp(pol / math.max(1, cap), 0, 1)
    local pct = math.floor(ratio * 100 + 0.5)
    StatsLbl.Text = string.format("Plecak: %s / %s  |  Miód: %s  |  Oddane Q: %d",
        formatNum(pol), formatNum(cap), formatNum(hon), State.QuestsDone)
    if State._ui.pctBadge then
        State._ui.pctBadge.Text = pct .. "%"
        State._ui.pctBadge.TextColor3 = (pct >= 90) and Theme.StatusAmber or Theme.StatusMint
    end
    if State._ui.polFill then
        State._ui.polFill.Size = UDim2.new(ratio, 0, 1, 0)
        State._ui.polFill.BackgroundColor3 = (pct >= 90) and Theme.StatusMint or Theme.AccentViolet
    end

    StatusBox.Text = State.Status
    QuestLbl.Text = State.QuestStatus
    PlanterLbl.Text = State.PlanterStatus
    SproutLbl.Text = State.SproutStatus
    if State._ui.specSproutLbl then State._ui.specSproutLbl.Text = State.SpecSproutStatus end
    PuffLbl.Text = State.PuffStatus
    if State._ui.meteorLbl then State._ui.meteorLbl.Text = State.MeteorStatus end
    if State._ui.fireflyLbl then State._ui.fireflyLbl.Text = State.FireflyStatus end
    if State._ui.viciousLbl then State._ui.viciousLbl.Text = State.ViciousStatus end
    if State._ui.windyLbl then State._ui.windyLbl.Text = State.WindyStatus end
    if State._ui.runesLbl then State._ui.runesLbl.Text = State.RunesStatus end
    if State._ui.memLbl then State._ui.memLbl.Text = State.MemoryStatus end
    if State._ui.beesmasLbl then State._ui.beesmasLbl.Text = State.BeesmasStatus end
    if State._ui.beesmasDrawerBtn then
        local bmSelCnt = 0
        for _, it in ipairs(State._beesmas.items) do
            if State.BeesmasSelected[it.name] then bmSelCnt = bmSelCnt + 1 end
        end
        State._ui.beesmasDrawerBtn.Text = string.format("🎄 Lista (%d/%d)  %s", bmSelCnt, #State._beesmas.items, State.BeesmasDrawerOpen and "▲" or "▼")
    end
    if State._ui.beesmasDrawerFrame then
        State._ui.beesmasDrawerFrame.Visible = State.BeesmasDrawerOpen
        for name, info in pairs(State._ui.beesmasOptBtns or {}) do
            local sel = (State.BeesmasSelected[name] == true)
            info.btn.Text = string.format(" %s %s", sel and "☑" or "☐", info.label)
            State._ui.setBtnTheme(info.btn, sel and "on" or "off",
                sel and Theme.StatusMintDark or Theme.BtnBase,
                sel and Color3.fromRGB(30, 74, 62) or Theme.BtnHover,
                Theme.CardStroke, sel and 0.30 or 0.78)
        end
    end
    if State._ui.boosterLbl then State._ui.boosterLbl.Text = State.BoosterStatus end
    if State._ui.boosterDrawerBtn then
        State._ui.boosterDrawerBtn.Text = string.format("⚡ %s  %s", State.SelectedBooster, State.BoosterDrawerOpen and "▲" or "▼")
    end
    if State._ui.boosterDrawerFrame then
        State._ui.boosterDrawerFrame.Visible = State.BoosterDrawerOpen
        for name, info in pairs(State._ui.boosterOptBtns or {}) do
            local sel = (State.SelectedBooster == name)
            info.btn.Text = string.format(" %s %s", sel and "●" or " ", info.label)
            State._ui.setBtnTheme(info.btn, sel and "on" or "off",
                sel and Theme.AccentViolet or Theme.BtnBase,
                sel and Theme.AccentHover or Theme.BtnHover,
                Theme.CardStroke, sel and 0.30 or 0.78)
        end
    end
    if State._bloomUI.lbl then State._bloomUI.lbl.Text = State.BloomStatus end
    if State._ui.wFieldLbl then State._ui.wFieldLbl.Text = tostring(State.SelectedField) end
    if State._ui.wPlanterLbl then State._ui.wPlanterLbl.Text = tostring(State.PlanterStatus) end
    if State._ui.wWatchLbl then
        local wd = State._watchdog
        local idleRem = (wd and wd.armed) and math.max(0, math.ceil(300 - (os.clock() - wd.lastActAt))) or 300
        State._ui.wWatchLbl.Text = string.format("Aktywny (%ds) • Resety: %d", idleRem, wd and wd.resets or 0)
    end

    DrawerBtn.Text = string.format("🗺️ Kraina: %s  %s", State.SelectedField, State.DrawerOpen and "▲" or "▼")
    DrawerFrame.Visible = State.DrawerOpen
    for name, info in pairs(FieldBtns) do
        local sel = (State.SelectedField == name)
        info.btn.Text = string.format(" %s [%s] %s", sel and "●" or " ", info.tag, name)
        State._ui.setBtnTheme(info.btn, sel and "on" or "off",
            sel and Theme.AccentViolet or Theme.BtnBase,
            sel and Theme.AccentHover or Theme.BtnHover,
            Theme.CardStroke, sel and 0.30 or 0.78)
    end
    if State._ui.mainFieldBtn and State._ui.mainFieldDrawerFrame then
        local mfName = State.MainField or "Pine Tree Forest"
        State._ui.mainFieldBtn.Text = string.format("🎯 Main: %s  %s", mfName:sub(1, 14), State.MainFieldDrawerOpen and "▲" or "▼")
        State._ui.mainFieldDrawerFrame.Visible = State.MainFieldDrawerOpen
        for name, info in pairs(State._ui.mainFieldBtns) do
            local sel = (mfName == name)
            info.btn.Text = string.format(" %s [%s] %s", sel and "●" or " ", info.tag, name)
            State._ui.setBtnTheme(info.btn, sel and "on" or "off",
                sel and Theme.StatusMintDark or Theme.BtnBase,
                sel and Theme.AccentHover or Theme.BtnHover,
                Theme.StatusMint, sel and 0.30 or 0.78)
        end
    end

    BearDrawerBtn.Text = string.format("🐻 Miś: %s  %s", State.SelectedQuestBear, State.BearDrawerOpen and "▲" or "▼")
    BearDrawerFrame.Visible = State.BearDrawerOpen
    for name, info in pairs(BearBtns) do
        local sel = (State.SelectedQuestBear == name)
        info.btn.Text = string.format(" %s [%s] %s (%s)", sel and "●" or " ", info.tag, name, info.note)
        State._ui.setBtnTheme(info.btn, sel and "on" or "off",
            sel and Theme.AccentViolet or Theme.BtnBase,
            sel and Theme.AccentHover or Theme.BtnHover,
            Theme.CardStroke, sel and 0.30 or 0.78)
    end

    if State._bloomUI.drawerBtn then
        State._bloomUI.drawerBtn.Text = string.format("🌸 Kolor Blooma: %s  %s", State.SelectedBloomColor, State.BloomDrawerOpen and "▲" or "▼")
        State._bloomUI.drawerFrame.Visible = State.BloomDrawerOpen
        for name, info in pairs(State._bloomUI.colorBtns) do
            local sel = (State.SelectedBloomColor == name)
            info.btn.Text = string.format(" %s %s", sel and "●" or " ", info.label)
            State._ui.setBtnTheme(info.btn, sel and "on" or "off",
                sel and Theme.AccentViolet or Theme.BtnBase,
                sel and Theme.AccentHover or Theme.BtnHover,
                Theme.CardStroke, sel and 0.30 or 0.78)
        end
    end

    FarmBtn.Text = State.AutoFarm and "⏸️ AUTO FARM: ON" or "🌾 AUTO FARM: OFF"
    State._ui.setBtnTheme(FarmBtn, State.AutoFarm and "on" or "off",
        State.AutoFarm and Theme.StatusMintDark or Theme.AccentViolet,
        State.AutoFarm and Color3.fromRGB(30, 74, 62) or Theme.AccentHover,
        State.AutoFarm and Theme.StatusMint or Theme.CardStroke,
        State.AutoFarm and 0.25 or 0.40)

    local function syncPill(btn, on, onText, offText, onCol, onStroke)
        btn.Text = on and onText or offText
        State._ui.setBtnTheme(btn, on and "on" or "off",
            on and (onCol or Theme.AccentViolet) or Theme.BtnBase,
            on and Theme.AccentHover or Theme.BtnHover,
            on and (onStroke or Theme.CardStroke) or Theme.CardStroke,
            on and 0.32 or 0.76)
    end

    syncPill(ConvBtn,        State.AutoConvert,     "🍯 CONVERT: ON",     "🍯 CONVERT: OFF")
    syncPill(TokBtn,         State.CollectTokens,   "🪙 TOKENY: ON",      "🪙 TOKENY: OFF")
    syncPill(AttachBtn,      State.AutoAttach,      "🔄 ATTACH: ON",      "🔄 ATTACH: OFF")
    syncPill(ClaimHiveBtn,   State.AutoClaimHive,   "🏠 HIVE: ON",        "🏠 HIVE: OFF", Theme.StatusMintDark, Theme.StatusMint)
    syncPill(AllTokensBtn,   State.AllTokens,       "🧲 ALL TOK: ON",     "🧲 ALL TOK: OFF")
    syncPill(WealthClockBtn, State.AutoWealthClock, "⏰ WEALTH: ON",      "⏰ WEALTH: OFF")
    if State._ui.speedBtn then
        syncPill(State._ui.speedBtn, State.SpeedHaste, "💨 SPEED x10: ON", "💨 SPEED x10: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end
    if State._ui.optBtn then
        syncPill(State._ui.optBtn, State.LowFpsOpt, "⚡ OPT 30FPS: ON", "⚡ OPT 30FPS: OFF", Theme.StatusMintDark, Theme.StatusAmber)
    end
    if State._ui.sprinklerBtn then
        syncPill(State._ui.sprinklerBtn, State.AutoSprinkler, "🚿 SPRINKLER: ON", "🚿 SPRINKLER: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end
    syncPill(QuestBtn,       State.AutoQuest,       "📜 AUTO QUEST (" .. State.SelectedQuestBear .. "): ON", "📜 AUTO QUEST: OFF")
    syncPill(PlantersBtn,    State.AutoPlanters,    "🪴 PLANTERS: ON",    "🪴 PLANTERS: OFF", Theme.StatusMintDark, Theme.StatusMint)
    syncPill(SproutBtn,      State.AutoSprout,      "🌱 AUTO SPROUT: ON", "🌱 AUTO SPROUT: OFF", Theme.StatusMintDark, Theme.StatusMint)
    if State._ui.specSproutBtn then
        syncPill(State._ui.specSproutBtn, State.AutoSpecSprout, "🌟 LEG. SPROUT: ON", "🌟 LEG. SPROUT: OFF", Theme.AccentViolet, Theme.StatusAmber)
    end
    syncPill(PuffBtn,        State.AutoPuffshroom,  "🍄 PUFFSHROOM: ON",  "🍄 PUFFSHROOM: OFF")
    if State._ui.meteorBtn then
        syncPill(State._ui.meteorBtn, State.AutoMeteor, "☄️ AUTO METEOR: ON", "☄️ AUTO METEOR: OFF", Theme.AccentViolet, Theme.StatusAmber)
    end
    if State._ui.fireflyBtn then
        syncPill(State._ui.fireflyBtn, State.AutoFireflies, "✨ FIREFLIES: ON", "✨ FIREFLIES: OFF", Theme.AccentViolet, Theme.StatusAmber)
    end
    if State._ui.viciousBtn then
        syncPill(State._ui.viciousBtn, State.AutoVicious, "⚔️ VICIOUS: ON", "⚔️ VICIOUS: OFF", Theme.AccentViolet, Theme.StatusRose)
    end
    if State._ui.windyBtn then
        syncPill(State._ui.windyBtn, State.AutoWindy, "🌪️ WINDY: ON", "🌪️ WINDY: OFF", Theme.AccentViolet, Theme.CardStroke)
    end
    if State._ui.runesBtn then
        syncPill(State._ui.runesBtn, State.AutoRunes, "🎋 RUNES: ON", "🎋 RUNES: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end
    if State._ui.memBtn then
        syncPill(State._ui.memBtn, State.AutoMemoryMatch, "🧠 MEMORY: ON", "🧠 MEMORY: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end
    if State._ui.beesmasBtn then
        syncPill(State._ui.beesmasBtn, State.AutoBeesmas, "🎄 BEESMAS: ON", "🎄 BEESMAS: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end
    if State._ui.boosterBtn then
        syncPill(State._ui.boosterBtn, State.AutoBooster, "⚡ BOOSTER: ON", "⚡ BOOSTER: OFF", Theme.StatusMintDark, Theme.StatusMint)
    end

    if State._bloomUI.btn then
        syncPill(State._bloomUI.btn, State.AutoBloom, "🌸 BLOOM PETALS: ON", "🌸 BLOOM PETALS: OFF")
    end
    if State._bloomUI.fieldBtn then
        syncPill(State._bloomUI.fieldBtn, State.BloomsOnField, "🌺 BLOOMS FIELD: ON", "🌺 BLOOMS FIELD: OFF")
    end
    if State._bloomUI.fieldLbl then
        State._bloomUI.fieldLbl.Text = State.BloomsOnFieldStatus
    end

    pcall(State._perf.tick, false)
    pcall(State._perf.render)
end

local function shutdownAll()
    saveConfig(false)
    Active = false
    State.AutoFarm = false
    State.AutoQuest = false
    State.AutoPlanters = false
    State.AutoSprout = false
    State.AutoSpecSprout = false
    State.AutoPuffshroom = false
    State.AutoMeteor = false
    State.AutoFireflies = false
    State.AutoVicious = false
    State.AutoWindy = false
    State.AutoRunes = false
    State.AutoBooster = false
    State.AutoMemoryMatch = false
    State.AutoBeesmas = false
    State.AutoBloom = false
    State.BloomsOnField = false
    State.SpeedHaste = false
    State.AutoSprinkler = false
    if State._speed and State._speed.restore then pcall(State._speed.restore) end
    State.ForceConvert = false
    BusyWithPlanter = false
    BusyWithSprout = false
    PuffState.busy = false
    State._meteor.busy = false
    State._meteor.summonBusy = false
    State._meteor.summonRetryAt = 0
    State._meteor.target = nil
    State._meteor.lootUntil = 0
    State._firefly.busy = false
    State._firefly.field = nil
    State._firefly.lootUntil = 0
    table.clear(State._firefly.touched)
    State._vicious.busy = false
    State._vicious.field = nil
    State._vicious.targetPos = nil
    State._vicious.isThorn = false
    State._vicious.lootUntil = 0
    State._vicious.wasFighting = false
    State._vicious.model = nil
    State._windy.busy = false
    State._windy.field = nil
    State._windy.targetPos = nil
    State._windy.prevPos = nil
    State._windy.isCloud = false
    State._windy.lootUntil = 0
    State._windy.lootPos = nil
    State._windy.lootField = nil
    State._windy.wasFighting = false
    State._windy.lastHp = nil
    State._windy.lastMaxHp = nil
    State._windy.model = nil
    State._runes.busy = false
    State._runes.grabbingTop = false
    State._runes.lootUntil = 0
    State._runes.lootField = nil
    State._runes.lastMode = nil
    State._sprinkler.lastField = nil
    State._sprinkler.placedAt = 0
    State._sprinkler.busy = false
    State._booster.busy = false
    State._specSprout.busy = false
    State._bloom.busy = false
    GuiBusy = false
    State._setPlatformStand(select(2, getCharParts()), false)
    State._setWalkAnim(nil, false)
    setCollectorActive(false)
    setCharNoclip(false)
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if gui and gui.Parent then gui:Destroy() end
    _G.__BSS_SCRIPT_RUNNING = false
end
_G.__BSS_SCRIPT_SHUTDOWN = shutdownAll

MinBtn.MouseButton1Click:Connect(function() State._ui.setMinimized(true) end)
Pill.MouseButton1Click:Connect(function()
    if State._ui.pillDragged then State._ui.pillDragged = false; return end
    State._ui.setMinimized(false)
end)
CloseBtn.MouseButton1Click:Connect(shutdownAll)

if State._perf.ui.farmTabBtn then
    State._perf.ui.farmTabBtn.MouseButton1Click:Connect(function()
        State._perf.tab = "farm"
        State.DrawerOpen = false
        State.BearDrawerOpen = false
        State.BloomDrawerOpen = false
        State.BoosterDrawerOpen = false
        State.BeesmasDrawerOpen = false
        State.MainFieldDrawerOpen = false
        refreshUI()
    end)
end
if State._perf.ui.worldTabBtn then
    State._perf.ui.worldTabBtn.MouseButton1Click:Connect(function()
        State._perf.tab = "world"
        State.DrawerOpen = false
        State.BearDrawerOpen = false
        State.BloomDrawerOpen = false
        State.BoosterDrawerOpen = false
        State.BeesmasDrawerOpen = false
        State.MainFieldDrawerOpen = false
        refreshUI()
    end)
end
if State._perf.ui.perfTabBtn then
    State._perf.ui.perfTabBtn.MouseButton1Click:Connect(function()
        State._perf.tab = "perf"
        State.DrawerOpen = false
        State.BearDrawerOpen = false
        State.BloomDrawerOpen = false
        State.BoosterDrawerOpen = false
        State.BeesmasDrawerOpen = false
        State.MainFieldDrawerOpen = false
        pcall(State._perf.tick, true)
        refreshUI()
    end)
end
if State._perf.ui.resetBtn then
    State._perf.ui.resetBtn.MouseButton1Click:Connect(function()
        State._perf.reset()
        pcall(State._perf.tick, true)
        refreshUI()
    end)
end

State._opt = {
    applied = false,
    conn = nil,
    origShadows = nil,
    origFogEnd = nil,
    origEffects = setmetatable({}, { __mode = "k" }),
    origEmit = setmetatable({}, { __mode = "k" }),
}
State._opt.killFx = function(inst)
    if not inst then return end
    if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Smoke") or inst:IsA("Fire") or inst:IsA("Sparkles") then
        if State._opt.origEmit[inst] == nil then
            State._opt.origEmit[inst] = inst.Enabled
        end
        inst.Enabled = false
    elseif inst:IsA("BasePart") and inst.CastShadow then
        inst.CastShadow = false
    elseif inst:IsA("PostEffect") or inst:IsA("Atmosphere") then
        if State._opt.origEffects[inst] == nil then
            pcall(function() State._opt.origEffects[inst] = inst.Enabled end)
        end
        pcall(function() inst.Enabled = false end)
    end
end
State._opt.apply = function(enable)
    local opt = State._opt
    local lighting = game:GetService("Lighting")
    if enable then
        if opt.origShadows == nil then opt.origShadows = lighting.GlobalShadows end
        if opt.origFogEnd == nil then opt.origFogEnd = lighting.FogEnd end
        pcall(function()
            lighting.GlobalShadows = false
            lighting.FogEnd = 9e9
        end)
        local terrain = workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            pcall(function()
                terrain.WaterWaveSize = 0
                terrain.WaterWaveSpeed = 0
                terrain.WaterReflectance = 0
                terrain.WaterTransparency = 0
                terrain.Decoration = false
            end)
        end
        pcall(function()
            for _, fx in ipairs(lighting:GetChildren()) do
                opt.killFx(fx)
            end
        end)
        pcall(function()
            local pFolder = workspace:FindFirstChild("Particles")
            if pFolder then
                for _, d in ipairs(pFolder:GetDescendants()) do
                    opt.killFx(d)
                end
            end
        end)
        if not opt.conn then
            local pFolder = workspace:FindFirstChild("Particles")
            if pFolder then
                opt.conn = pFolder.DescendantAdded:Connect(function(d)
                    if State.LowFpsOpt then
                        pcall(opt.killFx, d)
                    end
                end)
            end
        end
        if type(setfpscap) == "function" then
            pcall(setfpscap, 30)
        end
        opt.applied = true
        State.Status = "⚡ Optymalizacja ON (limit 30 FPS)"
    else
        if opt.conn then
            pcall(function() opt.conn:Disconnect() end)
            opt.conn = nil
        end
        if opt.origShadows ~= nil then pcall(function() lighting.GlobalShadows = opt.origShadows end) end
        if opt.origFogEnd ~= nil then pcall(function() lighting.FogEnd = opt.origFogEnd end) end
        for fx, wasOn in pairs(opt.origEffects) do
            if fx and fx.Parent then pcall(function() fx.Enabled = wasOn end) end
        end
        for em, wasOn in pairs(opt.origEmit) do
            if em and em.Parent then pcall(function() em.Enabled = wasOn end) end
        end
        if type(setfpscap) == "function" then
            pcall(setfpscap, 60)
        end
        opt.applied = false
        State.Status = "⚡ Optymalizacja OFF (przywrócono 60 FPS)"
    end
end

if State._ui.optBtn then
    State._ui.optBtn.MouseButton1Click:Connect(function()
        State.LowFpsOpt = not State.LowFpsOpt
        State._opt.apply(State.LowFpsOpt)
        saveConfig(true)
        refreshUI()
    end)
end
if State.LowFpsOpt then
    task.defer(function() pcall(State._opt.apply, true) end)
end

DrawerBtn.MouseButton1Click:Connect(function()
    State.DrawerOpen = not State.DrawerOpen
    if State.DrawerOpen then State.BearDrawerOpen = false; State.BloomDrawerOpen = false; State.MainFieldDrawerOpen = false end
    refreshUI()
end)

for name, info in pairs(FieldBtns) do
    info.btn.MouseButton1Click:Connect(function()
        State.SavedField = name
        State.SelectedField = name
        State.DrawerOpen = false
        State._sprinkler.lastField = nil
        State.Status = "🗺️ Wybrano krainę: " .. name
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.mainFieldBtn and State._ui.mainFieldBtns then
    State._ui.mainFieldBtn.MouseButton1Click:Connect(function()
        State.MainFieldDrawerOpen = not State.MainFieldDrawerOpen
        if State.MainFieldDrawerOpen then State.DrawerOpen = false; State.BearDrawerOpen = false; State.BloomDrawerOpen = false end
        refreshUI()
    end)
    for name, info in pairs(State._ui.mainFieldBtns) do
        info.btn.MouseButton1Click:Connect(function()
            State.MainField = name
            State.SavedField = name
            State.SelectedField = name
            State.MainFieldDrawerOpen = false
            State._sprinkler.lastField = nil
            State.Status = "🎯 Ustawiono Main Field: " .. name
            saveConfig(true)
            refreshUI()
        end)
    end
end

BearDrawerBtn.MouseButton1Click:Connect(function()
    State.BearDrawerOpen = not State.BearDrawerOpen
    if State.BearDrawerOpen then State.DrawerOpen = false; State.BloomDrawerOpen = false end
    refreshUI()
end)

for name, info in pairs(BearBtns) do
    info.btn.MouseButton1Click:Connect(function()
        State.SelectedQuestBear = name
        State.BearDrawerOpen = false
        ActiveSubTask = nil
        NpcWaitUntil[name] = nil
        State.QuestStatus = "🐻 Wybrano misia: " .. name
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

if State._ui.copyBeesBtn then
    State._ui.copyBeesBtn.MouseButton1Click:Connect(function()
        local stats = fetchPlayerStatsSafe(true)
        local hc = stats and stats.Honeycomb
        if type(hc) ~= "table" then
            State.Status = "❌ Nie udało się odczytać ula (Honeycomb)!"
            refreshUI()
            return
        end
        local entries = {}
        local function visit(keyStr, cell)
            if type(cell) ~= "table" then return end
            local rawType = cell.Type or cell.BeeType or cell.Name
            if not rawType then return end
            local xs, ys = tostring(keyStr):match("x(%d+)[^%d]*y(%d+)")
            local x = tonumber(xs) or 0
            local y = tonumber(ys) or 0
            local bName = tostring(rawType):lower()
            if not bName:find("bee$", 1, false) then
                bName = bName .. " bee"
            end
            local isGifted = (cell.Gifted == true)
            if not isGifted and type(cell.Traits) == "table" then
                for _, tr in pairs(cell.Traits) do
                    if tostring(tr):lower() == "gifted" then
                        isGifted = true
                        break
                    end
                end
            end
            if isGifted then
                bName = "gifted " .. bName
            end
            table.insert(entries, { x = x, y = y, label = bName })
        end
        for k, v in pairs(hc) do
            if type(v) == "table" then
                if v.Type or v.BeeType or v.Name then
                    visit(k, v)
                else
                    for k2, v2 in pairs(v) do
                        visit(tostring(k) .. "." .. tostring(k2), v2)
                    end
                end
            end
        end
        -- Sort bottom-to-top (y ascending), left-to-right (x ascending)
        table.sort(entries, function(a, b)
            if a.y ~= b.y then return a.y < b.y end
            return a.x < b.x
        end)
        local lines = {}
        for i, e in ipairs(entries) do
            table.insert(lines, string.format("%d %s", i, e.label))
        end
        local outTxt = table.concat(lines, "\n")
        if type(setclipboard) == "function" then
            pcall(setclipboard, outTxt)
        end
        if type(writefile) == "function" then
            pcall(writefile, "BSS_HiveBees.txt", outTxt)
        end
        State.Status = string.format("🐝 Skopiowano %d pszczół do schowka!", #entries)
        State._ui.copyBeesBtn.Text = string.format("✅ %d PSZCZÓŁ!", #entries)
        task.delay(1.8, function()
            if State._ui.copyBeesBtn and State._ui.copyBeesBtn.Parent then
                State._ui.copyBeesBtn.Text = "🐝 PSZCZOŁY"
            end
        end)
        refreshUI()
    end)
end

if State._ui.copyStatsBtn then
    State._ui.copyStatsBtn.MouseButton1Click:Connect(function()
        local sg = PG and PG:FindFirstChild("ScreenGui")
        local menus = sg and sg:FindFirstChild("Menus")
        local children = menus and menus:FindFirstChild("Children")
        local settingsMenu = nil
        if children then
            settingsMenu = children:FindFirstChild("Settings")
                or children:FindFirstChild("Stats")
                or children:FindFirstChild("Modifiers")
        end
        if not settingsMenu and menus then
            settingsMenu = menus:FindFirstChild("Settings", true) or menus:FindFirstChild("Stats", true)
        end

        local lines = {}
        local seen = {}
        local function addLine(txt)
            txt = tostring(txt or ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
            if #txt < 3 or seen[txt] then return end
            local low = txt:lower()
            if low == "settings" or low == "options" or low == "close" or low == "music" or low == "sound"
                or low == "sfx" or low == "redeem" or low == "submit" or low == "enter code" or low == "promo codes" then
                return
            end
            seen[txt] = true
            table.insert(lines, txt)
        end

        local function isMultiplierLike(s)
            local low = tostring(s or ""):lower()
            if low:find("%%") or low:find("x%d") or low:find("%+") then return true end
            if low:find("convert", 1, true) or low:find("pollen", 1, true) or low:find("capacity", 1, true)
                or low:find("honey", 1, true) or low:find("critical", 1, true) or low:find("attack", 1, true)
                or low:find("defense", 1, true) or low:find("speed", 1, true) or low:find("loot", 1, true)
                or low:find("goo", 1, true) or low:find("instant", 1, true) or low:find("bond", 1, true)
                or low:find("energy", 1, true) or low:find("bee ", 1, true) or low:find("ability", 1, true)
                or low:find("flame", 1, true) or low:find("bubble", 1, true) or low:find("buzz", 1, true)
                or low:find("bomb", 1, true) or low:find("rate", 1, true) or low:find("luck", 1, true) then
                return true
            end
            return false
        end

        local function scanContainer(root)
            if not root then return end
            local rows = {}
            local handledLabels = {}
            for _, obj in ipairs(root:GetDescendants()) do
                if obj:IsA("GuiObject") and not obj:IsA("TextLabel") and not obj:IsA("TextButton") then
                    local directLabels = {}
                    for _, ch in ipairs(obj:GetChildren()) do
                        if ch:IsA("TextLabel") and ch.Text and #ch.Text > 0 then
                            table.insert(directLabels, ch)
                        end
                    end
                    if #directLabels == 2 then
                        table.sort(directLabels, function(a, b)
                            return a.AbsolutePosition.X < b.AbsolutePosition.X
                        end)
                        local kTxt = tostring(directLabels[1].Text):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
                        local vTxt = tostring(directLabels[2].Text):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
                        if #kTxt > 0 and #vTxt > 0 and (vTxt:find("%d") or isMultiplierLike(kTxt)) then
                            handledLabels[directLabels[1]] = true
                            handledLabels[directLabels[2]] = true
                            local sep = kTxt:find(":$", 1, false) and " " or ": "
                            table.insert(rows, { y = obj.AbsolutePosition.Y, lo = obj.LayoutOrder or 0, text = kTxt .. sep .. vTxt })
                        end
                    end
                end
            end
            for _, lbl in ipairs(root:GetDescendants()) do
                if lbl:IsA("TextLabel") and not handledLabels[lbl] and lbl.Text and #lbl.Text > 0 then
                    local t = tostring(lbl.Text):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
                    if t:find("%d") and (isMultiplierLike(t) or t:find(":", 1, true)) then
                        table.insert(rows, { y = lbl.AbsolutePosition.Y, lo = lbl.LayoutOrder or 0, text = t })
                    end
                end
            end
            table.sort(rows, function(a, b)
                if math.abs(a.y - b.y) > 2 then return a.y < b.y end
                return a.lo < b.lo
            end)
            for _, r in ipairs(rows) do
                addLine(r.text)
            end
        end

        -- 1) Prefer the visible Settings/Stats menu first
        scanContainer(settingsMenu)

        -- 2) If empty, check any open Stats/Settings menu child inside Menus.Children
        if #lines == 0 and children then
            for _, ch in ipairs(children:GetChildren()) do
                if ch.Visible then
                    scanContainer(ch)
                end
            end
        end

        -- 3) Fallback ONLY to Modifiers (multipliers/buffs), NEVER stats.Totals (lifetime counts)
        if #lines == 0 then
            local stats = fetchPlayerStatsSafe(true)
            local mods = stats and (stats.Modifiers or stats.Stats)
            if type(mods) == "table" then
                local keys = {}
                for k in pairs(mods) do
                    table.insert(keys, tostring(k))
                end
                table.sort(keys)
                for _, k in ipairs(keys) do
                    local v = mods[k]
                    if type(v) == "number" or type(v) == "string" then
                        addLine(k .. ": " .. tostring(v))
                    end
                end
            end
        end

        if #lines == 0 then
            local dbg = {}
            if children then
                for _, ch in ipairs(children:GetChildren()) do
                    table.insert(dbg, ch.Name .. (ch.Visible and "[VIS]" or ""))
                end
            end
            local msg = "Brak statystyk. Otworz zakladke Settings (zebatka) w grze! Menus: " .. table.concat(dbg, ", ")
            if type(setclipboard) == "function" then pcall(setclipboard, msg) end
            State.Status = "❌ Otwórz menu Settings (zębatka) i kliknij ponownie!"
            State._ui.copyStatsBtn.Text = "❌ OTWÓRZ"
        else
            local outTxt = table.concat(lines, "\n")
            if type(setclipboard) == "function" then
                pcall(setclipboard, outTxt)
            end
            if type(writefile) == "function" then
                pcall(writefile, "BSS_Stats.txt", outTxt)
            end
            State.Status = string.format("📊 Skopiowano %d mnożników/statystyk!", #lines)
            State._ui.copyStatsBtn.Text = string.format("✅ %d STAT!", #lines)
        end
        task.delay(1.8, function()
            if State._ui.copyStatsBtn and State._ui.copyStatsBtn.Parent then
                State._ui.copyStatsBtn.Text = "📊 STATYSTYKI"
            end
        end)
        refreshUI()
    end)
end

QuestBtn.MouseButton1Click:Connect(function()
    State.AutoQuest = not State.AutoQuest
    ActiveSubTask = nil
    NpcWaitUntil[State.SelectedQuestBear] = nil
    if State.AutoQuest then
        State.QuestStatus = "📜 Skanuję questy: " .. State.SelectedQuestBear .. "..."
    else
        setCharNoclip(false)
        State.SelectedField = State.SavedField or State.SelectedField
        State.QuestStatus = "📜 Auto Quest wyłączony."
    end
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

if State._ui.speedBtn then
    State._ui.speedBtn.MouseButton1Click:Connect(function()
        State.SpeedHaste = not State.SpeedHaste
        if State._speed then
            if State.SpeedHaste then
                pcall(State._speed.apply)
            else
                pcall(State._speed.restore)
            end
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.sprinklerBtn then
    State._ui.sprinklerBtn.MouseButton1Click:Connect(function()
        State.AutoSprinkler = not State.AutoSprinkler
        if State._sprinkler then
            State._sprinkler.lastField = nil
            State._sprinkler.lastPlacedField = nil
            State._sprinkler.placedAt = 0
        end
        saveConfig(true)
        refreshUI()
    end)
end

PlantersBtn.MouseButton1Click:Connect(function()
    State.AutoPlanters = not State.AutoPlanters
    table.clear(PlanterRetryAt)
    PlanterInterruptAt = 0
    if State.AutoPlanters then
        State.PlanterStatus = "Skanuję plantery (100%)..."
    else
        State.PlanterStatus = "Plantery: OFF"
    end
    saveConfig(true)
    refreshUI()
end)

SproutBtn.MouseButton1Click:Connect(function()
    State.AutoSprout = not State.AutoSprout
    if not State.AutoSprout then
        BusyWithSprout = false
        SproutState.model = nil
        SproutState.field = nil
        SproutState.lootUntil = 0
        State.SproutStatus = "Sprouty: OFF"
    else
        State.SproutStatus = "Sprouty: Szukam..."
    end
    saveConfig(true)
    refreshUI()
end)

PuffBtn.MouseButton1Click:Connect(function()
    State.AutoPuffshroom = not State.AutoPuffshroom
    if not State.AutoPuffshroom then
        PuffState.busy = false
        PuffState.model = nil
        PuffState.field = nil
        PuffState.pos = nil
        PuffState.lootUntil = 0
        State.PuffStatus = "Puffshroom: OFF"
    else
        State.PuffStatus = "Puffshroom: Szukam..."
    end
    saveConfig(true)
    refreshUI()
end)

if State._ui.meteorBtn then
    State._ui.meteorBtn.MouseButton1Click:Connect(function()
        State.AutoMeteor = not State.AutoMeteor
        if not State.AutoMeteor then
            State._meteor.busy = false
            State._meteor.summonBusy = false
            State._meteor.summonRetryAt = 0
            State._meteor.summonLastScanAt = 0
            State._meteor.target = nil
            State._meteor.field = nil
            State._meteor.targetPos = nil
            State._meteor.lootUntil = 0
            State._meteor.lootPos = nil
            if State._meteor.ignored then table.clear(State._meteor.ignored) end
            State.MeteorStatus = "Meteor: OFF"
        else
            if State._meteor.ignored then table.clear(State._meteor.ignored) end
            State.MeteorStatus = string.format("Meteor: Szukam... (#%d)", State._meteor.hits or 0)
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.runesBtn then
    State._ui.runesBtn.MouseButton1Click:Connect(function()
        State.AutoRunes = not State.AutoRunes
        if not State.AutoRunes then
            State._runes.busy = false
            State._runes.grabbingTop = false
            State.RunesStatus = "Runes: OFF"
        else
            State.RunesStatus = string.format("Runes: Szukam... (#%d)", State._runes.completed or 0)
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.boosterDrawerBtn then
    State._ui.boosterDrawerBtn.MouseButton1Click:Connect(function()
        State.BoosterDrawerOpen = not State.BoosterDrawerOpen
        if State.BoosterDrawerOpen then
            State.DrawerOpen = false
            State.BearDrawerOpen = false
            State.BloomDrawerOpen = false
            State.BeesmasDrawerOpen = false
        end
        refreshUI()
    end)
    for name, info in pairs(State._ui.boosterOptBtns or {}) do
        info.btn.MouseButton1Click:Connect(function()
            State.SelectedBooster = name
            State.BoosterDrawerOpen = false
            State._booster.lastScanAt = 0
            table.clear(State._booster.retryAt)
            State.BoosterStatus = State.AutoBooster and ("Booster: " .. name) or "Booster: OFF"
            saveConfig(true)
            refreshUI()
        end)
    end
end

if State._ui.boosterBtn then
    State._ui.boosterBtn.MouseButton1Click:Connect(function()
        State.AutoBooster = not State.AutoBooster
        State._booster.lastScanAt = 0
        table.clear(State._booster.retryAt)
        if not State.AutoBooster then
            State._booster.busy = false
            State.BoosterStatus = "Booster: OFF"
        else
            State.BoosterStatus = "Booster: Skanuję..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.beesmasDrawerBtn then
    State._ui.beesmasDrawerBtn.MouseButton1Click:Connect(function()
        State.BeesmasDrawerOpen = not State.BeesmasDrawerOpen
        if State.BeesmasDrawerOpen then
            State.DrawerOpen = false
            State.BearDrawerOpen = false
            State.BloomDrawerOpen = false
            State.BoosterDrawerOpen = false
        end
        refreshUI()
    end)
    for name, info in pairs(State._ui.beesmasOptBtns or {}) do
        info.btn.MouseButton1Click:Connect(function()
            State.BeesmasSelected[name] = not (State.BeesmasSelected[name] == true)
            State._beesmas.lastScanAt = 0
            State._beesmas.retryAt[name] = nil
            saveConfig(true)
            refreshUI()
        end)
    end
end

if State._ui.beesmasBtn then
    State._ui.beesmasBtn.MouseButton1Click:Connect(function()
        State.AutoBeesmas = not State.AutoBeesmas
        State._beesmas.lastScanAt = 0
        table.clear(State._beesmas.retryAt)
        if not State.AutoBeesmas then
            State._beesmas.busy = false
            State.BeesmasStatus = "Beesmas: OFF"
        else
            State.BeesmasStatus = "Beesmas: Skanuję..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.specSproutBtn then
    State._ui.specSproutBtn.MouseButton1Click:Connect(function()
        State.AutoSpecSprout = not State.AutoSpecSprout
        State._specSprout.lastScanAt = 0
        State._specSprout.retryAt = 0
        if not State.AutoSpecSprout then
            State._specSprout.busy = false
            State.SpecSproutStatus = "Summon: OFF"
        else
            State.SpecSproutStatus = "Summon: Skanuję..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.fireflyBtn then
    State._ui.fireflyBtn.MouseButton1Click:Connect(function()
        State.AutoFireflies = not State.AutoFireflies
        if not State.AutoFireflies then
            State._firefly.busy = false
            State._firefly.field = nil
            State._firefly.lootUntil = 0
            table.clear(State._firefly.touched)
            State.FireflyStatus = "Fireflies: OFF"
        else
            State.FireflyStatus = string.format("Fireflies: Szukam... (#%d)", State._firefly.touchedCount or 0)
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.viciousBtn then
    State._ui.viciousBtn.MouseButton1Click:Connect(function()
        State.AutoVicious = not State.AutoVicious
        if not State.AutoVicious then
            State._vicious.busy = false
            State._vicious.field = nil
            State._vicious.targetPos = nil
            State._vicious.isThorn = false
            State.ViciousStatus = "Vicious: OFF"
        else
            State.ViciousStatus = "Vicious: Szukam..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.windyBtn then
    State._ui.windyBtn.MouseButton1Click:Connect(function()
        State.AutoWindy = not State.AutoWindy
        if not State.AutoWindy then
            State._windy.busy = false
            State._windy.field = nil
            State._windy.targetPos = nil
            State._windy.prevPos = nil
            State._windy.isCloud = false
            State._windy.lootUntil = 0
            State._windy.lootPos = nil
            State._windy.lootField = nil
            State._windy.wasFighting = false
            State._windy.lastHp = nil
            State._windy.lastMaxHp = nil
            State._windy.model = nil
    State._runes.busy = false
    State._runes.grabbingTop = false
            State.WindyStatus = "Windy: OFF"
        else
            State.WindyStatus = "Windy: Szukam..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._ui.memBtn then
    State._ui.memBtn.MouseButton1Click:Connect(function()
        State.AutoMemoryMatch = not State.AutoMemoryMatch
        State._memory.lastScanAt = 0
        table.clear(State._memory.retryAt)
        if not State.AutoMemoryMatch then
            State._memory.busy = false
            State.MemoryStatus = "Memory: OFF"
        else
            State.MemoryStatus = "Memory: Skanuję..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._bloomUI.drawerBtn then
    State._bloomUI.drawerBtn.MouseButton1Click:Connect(function()
        State.BloomDrawerOpen = not State.BloomDrawerOpen
        if State.BloomDrawerOpen then State.DrawerOpen = false; State.BearDrawerOpen = false end
        refreshUI()
    end)
    for name, info in pairs(State._bloomUI.colorBtns) do
        info.btn.MouseButton1Click:Connect(function()
            State.SelectedBloomColor = name
            State.BloomDrawerOpen = false
            State._bloom.busy = false
            State._bloom.model = nil
            State._bloom.sweepUntil = 0
            State.BloomStatus = State.AutoBloom and ("Bloom (" .. name .. "): Szukam...") or "Bloom: OFF"
            saveConfig(true)
            refreshUI()
        end)
    end
end

if State._bloomUI.btn then
    State._bloomUI.btn.MouseButton1Click:Connect(function()
        State.AutoBloom = not State.AutoBloom
        if not State.AutoBloom then
            if State._bloom.mode ~= "field" then
                State._bloom.busy = false
                State._bloom.model = nil
                State._bloom.field = nil
                State._bloom.pos = nil
                State._bloom.sweepPos = nil
                State._bloom.sweepUntil = 0
            end
            State.BloomStatus = "Bloom: OFF"
        else
            State.BloomStatus = "Bloom (" .. State.SelectedBloomColor .. "): Szukam..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

if State._bloomUI.fieldBtn then
    State._bloomUI.fieldBtn.MouseButton1Click:Connect(function()
        State.BloomsOnField = not State.BloomsOnField
        if not State.BloomsOnField then
            if State._bloom.mode == "field" then
                State._bloom.busy = false
                State._bloom.model = nil
                State._bloom.field = nil
                State._bloom.pos = nil
                State._bloom.sweepPos = nil
                State._bloom.sweepUntil = 0
            end
            State.BloomsOnFieldStatus = "Blooms Field: OFF"
        else
            State.BloomsOnFieldStatus = State.AutoQuest and "Pauza (Auto Quest ON)" or "Pole: Szukam..."
        end
        saveConfig(true)
        refreshUI()
    end)
end

-- First 10s after execute/rejoin: verify every 0.5s that AutoFarm is enabled; afterwards leave it alone
task.spawn(function()
    local checkEnd = os.clock() + 10.0
    while Active and os.clock() < checkEnd do
        if not State.AutoFarm then
            State.AutoFarm = true
            State.SelectedField = State.SavedField or State.SelectedField
            State.Status = "▶️ Auto-Start (10s): Auto Farm -> " .. State.SelectedField
            saveConfig(true)
            pcall(refreshUI)
        end
        task.wait(0.5)
    end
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
            State._ui.setMinimized(Main.Visible)
        end
    end
end))

-- 5-minute inactivity watchdog: if no movement/TP (>12 studs), <=1000 pollen gained, and 0 mob kills -> reset all & restart Pine Tree Forest defaults
State._watchdog.sumKills = function(st)
    if not (st and type(st.Totals) == "table" and type(st.Totals.Kills) == "table") then return nil end
    local s = 0
    for _, v in pairs(st.Totals.Kills) do
        if type(v) == "number" then s = s + v end
    end
    return s
end

State._watchdog.recover = function()
    local wd = State._watchdog
    State.AutoFarm = false
    State.AutoQuest = false
    State.AutoConvert = false
    State.CollectTokens = false
    State.AllTokens = false
    State.AutoWealthClock = false
    State.AutoPlanters = false
    State.AutoSprout = false
    State.AutoSpecSprout = false
    State.AutoPuffshroom = false
    State.AutoMeteor = false
    State.AutoFireflies = false
    State.AutoVicious = false
    State.AutoWindy = false
    State.AutoRunes = false
    State.AutoBooster = false
    State.AutoMemoryMatch = false
    State.AutoBeesmas = false
    State.AutoBloom = false
    State.BloomsOnField = false
    State.AutoAttach = false
    State.AutoClaimHive = false
    State.ForceConvert = false
    State.Converting = false

    BusyWithQuestAction = false
    BusyWithPlanter = false
    BusyWithSprout = false
    ClaimingHiveNow = false
    GuiBusy = false
    PlanterInterruptAt = 0
    SproutState.model = nil
    SproutState.field = nil
    SproutState.lootUntil = 0
    PuffState.busy = false
    PuffState.model = nil
    PuffState.field = nil
    PuffState.pos = nil
    PuffState.lootUntil = 0
    State._meteor.busy = false
    State._meteor.summonBusy = false
    State._meteor.summonRetryAt = 0
    State._meteor.target = nil
    State._meteor.field = nil
    State._meteor.targetPos = nil
    State._meteor.lootUntil = 0
    State._meteor.lootPos = nil
    if State._meteor.ignored then table.clear(State._meteor.ignored) end
    State._firefly.busy = false
    State._firefly.field = nil
    State._firefly.lootUntil = 0
    table.clear(State._firefly.touched)
    State._vicious.busy = false
    State._vicious.field = nil
    State._vicious.targetPos = nil
    State._vicious.isThorn = false
    State._vicious.lootUntil = 0
    State._vicious.wasFighting = false
    State._vicious.model = nil
    State._windy.busy = false
    State._windy.field = nil
    State._windy.targetPos = nil
    State._windy.prevPos = nil
    State._windy.isCloud = false
    State._windy.lootUntil = 0
    State._windy.lootPos = nil
    State._windy.lootField = nil
    State._windy.wasFighting = false
    State._windy.lastHp = nil
    State._windy.lastMaxHp = nil
    State._windy.model = nil
    State._runes.busy = false
    State._runes.grabbingTop = false
    State._runes.lootUntil = 0
    State._runes.lootField = nil
    State._runes.lastMode = nil
    State._sprinkler.lastField = nil
    State._sprinkler.busy = false
    State._booster.busy = false
    table.clear(State._booster.retryAt)
    State._memory.busy = false
    table.clear(State._memory.retryAt)
    State._beesmas.busy = false
    table.clear(State._beesmas.retryAt)
    State._specSprout.busy = false
    State._specSprout.retryAt = 0
    State._bloom.busy = false
    State._bloom.model = nil
    State._bloom.field = nil
    State._bloom.pos = nil
    State._bloom.sweepPos = nil
    State._bloom.sweepUntil = 0
    ActiveSubTask = nil
    table.clear(PlanterRetryAt)
    table.clear(GooStuckUntil)
    table.clear(NpcWaitUntil)

    local r, h = getCharParts()
    State._setPlatformStand(h, false)
    State._setWalkAnim(h, false)
    setCollectorActive(false)
    setCharNoclip(false)
    if r then zeroVel(r) end

    State.Status = "⚠️ Watchdog 5m: brak akcji — wyłączam i restartuję..."
    pcall(saveConfig, true)
    pcall(refreshUI)

    task.wait(1.2)
    if not Active then return end

    local mfWd = State.MainField or "Pine Tree Forest"
    State.SavedField = mfWd
    State.SelectedField = mfWd
    State.AutoAttach = true
    State.AutoFarm = true
    State.AutoPlanters = true
    State.AutoSprout = true
    State.AutoSpecSprout = true
    State._specSprout.lastScanAt = 0
    State.AutoWealthClock = true
    State.AutoBooster = true
    State.SelectedBooster = "Wszystkie Boostery"
    State._booster.lastScanAt = 0
    State.AutoBeesmas = false
    State.AutoConvert = true
    State.AutoClaimHive = true
    State.CollectTokens = true

    State.PlanterStatus = "Skanuję plantery (100%)..."
    State.SproutStatus = "Sprouty: Szukam..."
    State.SpecSproutStatus = "Summon: Skanuję..."
    State.QuestStatus = "Questy: Wyłączone (Watchdog reset)"
    State.PuffStatus = "Puffshroom: OFF"
    State.MeteorStatus = "Meteor: OFF"
    State.FireflyStatus = "Fireflies: OFF"
    State.ViciousStatus = "Vicious: OFF"
    State.WindyStatus = "Windy: OFF"
    State.MemoryStatus = "Memory: OFF"
    State.BeesmasStatus = "Beesmas: OFF"
    State.BoosterStatus = "Booster: Skanuję..."
    State.BloomStatus = "Bloom: OFF"
    State.BloomsOnFieldStatus = "Blooms Field: OFF"

    wd.resets = wd.resets + 1
    wd.armed = false
    table.clear(RecentlyTouchedTokens)
    if State._meteor and State._meteor.ignored then table.clear(State._meteor.ignored) end
    if State._firefly and State._firefly.touched then table.clear(State._firefly.touched) end
    if State._tokPrio and State._tokPrio.tokCache then table.clear(State._tokPrio.tokCache) end
    if State._planterCache then
        table.clear(State._planterCache.foreign)
    end
    State.Status = "🔄 Watchdog #" .. tostring(wd.resets) .. ": wznowiono " .. tostring(State.MainField or "Pine Tree Forest")
    pcall(saveConfig, true)
    pcall(refreshUI)
end

task.spawn(function()
    local wd = State._watchdog
    while Active do
        local shouldWatch = isFarmingActive() or BusyWithPlanter or BusyWithQuestAction or State.ForceConvert or ClaimingHiveNow
        if not shouldWatch then
            wd.armed = false
            wd.anchorPos = nil
            wd.prevPol = nil
            wd.polGain = 0
            wd.prevKills = nil
        else
            local now = os.clock()
            local root = select(1, getCharParts())
            local pol = select(1, getCoreStats())
            if (now - wd.lastStatsAt) >= 20.0 then
                wd.lastStatsAt = now
                pcall(fetchPlayerStatsSafe, false)
            end
            local kills = State._watchdog.sumKills(CachedStats)

            if not wd.armed then
                wd.armed = true
                wd.lastActAt = now
                wd.anchorPos = root and root.Position or nil
                wd.prevPol = pol
                wd.polGain = 0
                wd.prevKills = kills
            else
                if root then
                    if not wd.anchorPos then
                        wd.anchorPos = root.Position
                    elseif (root.Position - wd.anchorPos).Magnitude > 12 then
                        wd.anchorPos = root.Position
                        wd.lastActAt = now
                    end
                end
                if wd.prevPol ~= nil and pol > wd.prevPol then
                    wd.polGain = wd.polGain + (pol - wd.prevPol)
                    if wd.polGain > 1000 then
                        wd.polGain = 0
                        wd.lastActAt = now
                    end
                end
                wd.prevPol = pol
                if kills ~= nil then
                    if wd.prevKills ~= nil and kills > wd.prevKills then
                        wd.lastActAt = now
                    end
                    wd.prevKills = kills
                end
                if (now - wd.lastActAt) >= 300.0 then
                    pcall(State._watchdog.recover)
                end
            end
        end
        task.wait(1.0)
    end
end)

State._speed = {
    baseWS = nil,
    savedWS = nil,
    applied = false,
}
State._speed.getTarget = function(hum)
    local cur = (hum and hum.WalkSpeed) or 28
    -- Track unbuffed baseline while SpeedHaste is off or below known base
    if not State._speed.applied and cur > 10 and cur <= 42 then
        if not State._speed.baseWS or cur < State._speed.baseWS then
            State._speed.baseWS = cur
        end
    end
    local base = State._speed.baseWS or 30
    -- BSS Haste x10 = 2.0x base speed (clamped to safe 56..72 range)
    return math.clamp(math.floor(base * 2.0 + 0.5), 56, 72)
end
State._speed.apply = function()
    local _, hum = getCharParts()
    if not (hum and hum.Parent and hum.Health > 0) then return end
    local target = State._speed.getTarget(hum)
    if hum.WalkSpeed >= target then
        -- Already at Haste x10 (or faster from Oil/Super Smoothie): do not touch
        return
    end
    if not State._speed.applied or hum.WalkSpeed < target then
        State._speed.savedWS = hum.WalkSpeed
    end
    hum.WalkSpeed = target
    State._speed.applied = true
end
State._speed.restore = function()
    local _, hum = getCharParts()
    if State._speed.applied and hum and hum.Parent and hum.Health > 0 then
        local ws = State._speed.savedWS or State._speed.baseWS or 28
        if hum.WalkSpeed > ws then
            pcall(function() hum.WalkSpeed = ws end)
        end
    end
    State._speed.applied = false
end

task.spawn(function()
    while Active do
        if State.SpeedHaste then
            pcall(State._speed.apply)
        elseif State._speed.applied then
            pcall(State._speed.restore)
        else
            local _, hum = getCharParts()
            if hum and hum.Parent and hum.WalkSpeed > 10 and hum.WalkSpeed <= 42 then
                State._speed.baseWS = hum.WalkSpeed
            end
        end
        task.wait(0.1)
    end
end)

pcall(refreshUI)
task.spawn(function()
    local lastCfgPing = os.clock()
    local lastScalePing = os.clock()
    while Active do
        pcall(refreshUI)
        local now = os.clock()
        if (now - lastScalePing) >= 1.5 then
            lastScalePing = now
            pcall(updateScale)
        end
        if (now - lastCfgPing) >= 15.0 then
            lastCfgPing = now
            saveConfig(true)
        end
        task.wait(0.4)
    end
end)
