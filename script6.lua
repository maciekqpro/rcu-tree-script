--[[
    ╔══════════════════════════════════════════════════════════════╗
    ║         DRIVING SIMULATOR — EDUKACYJNY SKRYPT GUI           ║
    ║         Język: Luau (Roblox)                                ║
    ║         Wersja: v3.0 (Memory Hack & Tuning PRO)             ║
    ╚══════════════════════════════════════════════════════════════╝

    ═══════════════════════════════════════════════════════════════
    ZMIANY W WERSJI 3.0 (ULTIMATE PRO):
    1. TUNING PAMIĘCI (GC SCAN): Odejście od zewnętrznych BodyVelocity.
       Skrypt wyszukuje tabele statystyk auta bezpośrednio w RAMie (getgc).
    2. PRAWDZIWE NITRO: Nitro zamraża oryginalny pasek w grze na 100%.
    3. ZAAWANSOWANY TUNING: Dodano 4 suwaki do modyfikacji statystyk:
       - Top Speed (Prędkość Max)
       - Acceleration (Czas do 60mph)
       - Handling (Przyczepność)
       - Brakes (Moc hamulców)
    4. MEGA-FARM: Prędkość farma podkręcona z ~116km/h do potężnych 450km/h.
    ═══════════════════════════════════════════════════════════════
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- =================================================================
-- ANTI-AFK (Ochrona przed wyrzuceniem po 20 minutach)
-- =================================================================
local VirtualUser = game:GetService("VirtualUser")
LocalPlayer.Idled:Connect(function()
    VirtualUser:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
    task.wait(1)
    VirtualUser:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
end)

-- ════════════════════════════════════════════════════════════════
-- SEKCJA 1: KONFIGURACJA
-- ════════════════════════════════════════════════════════════════
local Config = {
    FarmSpeed             = 480,   -- MEGA SZYBKO (odpowiada ~450km/h)
    WaypointReachDistance = 60,    -- Zwiększone bo przy tej prędkości może przelatywać
    
    Colors = {
        ON     = Color3.fromRGB(39,  174, 96),
        OFF    = Color3.fromRGB(231,  76, 60),
        BG     = Color3.fromRGB(20,   20, 30),
        Panel  = Color3.fromRGB(30,   30, 45),
        Accent = Color3.fromRGB(88,  101, 242),
        Text   = Color3.fromRGB(235, 235, 245),
        Slider = Color3.fromRGB(255, 180, 50),
    }
}

local Waypoints = {}

local State = {
    FarmEnabled    = false,
    NitroEnabled   = false,
    WaypointIndex  = 1,
    Connections    = {},
    PhysicsObjects = {},
    
    -- Tuning States
    Tuning = {
        Speed = 150,     -- MPH
        Accel = 5,       -- Sec (0-60)
        Handling = 50,   -- %
        Brakes = 50      -- %
    }
}

local function IsTyping() return UserInputService:GetFocusedTextBox() ~= nil end

local function SetPhysicsObject(name, obj)
    if State.PhysicsObjects[name] then State.PhysicsObjects[name]:Destroy() end
    State.PhysicsObjects[name] = obj
end

local function ClearPhysicsObject(name)
    if State.PhysicsObjects[name] then
        State.PhysicsObjects[name]:Destroy()
        State.PhysicsObjects[name] = nil
    end
end

local function ClearAllPhysics()
    for k, v in pairs(State.PhysicsObjects) do v:Destroy() end
    State.PhysicsObjects = {}
end

local function Tween(obj, goal, t) TweenService:Create(obj, TweenInfo.new(t or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play() end
local function GetDist(a, b) return (a - b).Magnitude end
local function Log(msg, lvl) print(string.format("[DS_v3][%s] %s", lvl or "INFO", msg)) end
local function New(cls, props, parent) local obj = Instance.new(cls); for k, v in pairs(props) do obj[k] = v end; if parent then obj.Parent = parent end; return obj end

local function FindChassis()
    local cam = workspace.CurrentCamera
    if cam and cam.CameraSubject and cam.CameraSubject:IsA("BasePart") then
        if LocalPlayer.Character and cam.CameraSubject:IsDescendantOf(LocalPlayer.Character) then return nil end
        return cam.CameraSubject
    end
    return nil
end

-- =================================================================
-- SYSTEM ZAPISU/ODCZYTU TRAS (JSON)
-- =================================================================
local RouteFileName = "DS_Route.json"

local function SaveRoute()
    if not writefile then return false, "Brak funkcji writefile!" end
    if #Waypoints == 0 then return false, "Trasa jest pusta!" end
    local data = {}
    for _, wp in ipairs(Waypoints) do table.insert(data, {x = wp.pos.X, y = wp.pos.Y, z = wp.pos.Z, label = wp.label}) end
    local s, e = pcall(function() writefile(RouteFileName, HttpService:JSONEncode(data)) end)
    return s, s and ("Zapisano: " .. #Waypoints .. " pkt") or tostring(e)
end

local function LoadRoute()
    if not readfile or not isfile then return false, "Brak funkcji readfile!" end
    if not isfile(RouteFileName) then return false, "Brak zapisu!" end
    local s, data = pcall(function() return HttpService:JSONDecode(readfile(RouteFileName)) end)
    if s and type(data) == "table" then
        local newWaypoints = {}
        for _, item in ipairs(data) do
            if item.x and item.y and item.z then
                table.insert(newWaypoints, { pos = Vector3.new(item.x, item.y, item.z), label = item.label or "Punkt" })
            end
        end
        if #newWaypoints > 0 then
            Waypoints = newWaypoints; State.WaypointIndex = 1
            return true, "Wczytano: " .. #Waypoints .. " pkt"
        end
    end
    return false, "Błąd odczytu!"
end

-- ════════════════════════════════════════════════════════════════
-- SEKCJA 2: MODUŁ PAMIĘCI (GC HACK) - NITRO I TUNING
-- ════════════════════════════════════════════════════════════════
local ActiveVehicleTable = nil
local OriginalVehicleStats = {}

-- Funkcja szukająca tabeli pojazdu w pamięci (Garbage Collector)
local function FindVehicleTable()
    if not getgc then return false end
    -- Szukamy tabeli, która ma typowe statystyki z Driving Simulator
    for _, v in ipairs(getgc(true)) do
        if type(v) == "table" and rawget(v, "Speed") and rawget(v, "Handling") and rawget(v, "Nitro") then
            -- Sprawdzamy czy to NASZ pojazd (czy mamy nad nim kontrolę)
            if rawget(v, "Owner") == LocalPlayer or rawget(v, "IsLocallyOwned") == true or rawget(v, "Active") == true then
                ActiveVehicleTable = v
                
                -- Zapisz oryginalne statystyki przy pierwszym znalezieniu
                if not OriginalVehicleStats.Speed then
                    OriginalVehicleStats.Speed = rawget(v, "Speed")
                    OriginalVehicleStats.Acceleration = rawget(v, "Acceleration")
                    OriginalVehicleStats.Handling = rawget(v, "Handling")
                    OriginalVehicleStats.Brakes = rawget(v, "Brakes")
                    OriginalVehicleStats.MaxNitro = rawget(v, "MaxNitro") or 100
                end
                return true
            end
        end
    end
    return false
end

local function StartMemoryHacks(nitroStatusLabel)
    State.Connections["MemoryLoop"] = RunService.Heartbeat:Connect(function()
        if not getgc then 
            if nitroStatusLabel then nitroStatusLabel.Text = "❌ Twój executor nie wspiera getgc!" end
            return 
        end
        
        local chassis = FindChassis()
        if not chassis then 
            ActiveVehicleTable = nil 
            return 
        end
        
        -- Zaktualizuj lub znajdź tabelę
        if not ActiveVehicleTable then FindVehicleTable() end
        
        if ActiveVehicleTable then
            -- 1. INFINITE NITRO (Zamrożenie w RAM)
            if State.NitroEnabled then
                local maxN = rawget(ActiveVehicleTable, "MaxNitro") or 100
                rawset(ActiveVehicleTable, "Nitro", maxN) -- Cały czas wlewamy paliwo do 100%
                if nitroStatusLabel then nitroStatusLabel.Text = "🔥 Prawdziwe Nitro (Memory Hack)\nAktywne i pełne!" end
            end
            
            -- 2. TUNING STATYSTYK (Modyfikacja na żywo)
            rawset(ActiveVehicleTable, "Speed", State.Tuning.Speed)
            
            -- W grach Roblox im wyższe accel (0-60 time), tym słabiej auto przyspiesza.
            -- Przeliczamy nasz suwak.
            rawset(ActiveVehicleTable, "Acceleration", State.Tuning.Accel)
            
            -- Handling i Brakes
            local baseHand = OriginalVehicleStats.Handling or 1
            local baseBrake = OriginalVehicleStats.Brakes or 1
            rawset(ActiveVehicleTable, "Handling", baseHand * (State.Tuning.Handling / 50))
            rawset(ActiveVehicleTable, "Brakes", baseBrake * (State.Tuning.Brakes / 50))
        end
    end)
end

local function StopMemoryHacks()
    if State.Connections["MemoryLoop"] then State.Connections["MemoryLoop"]:Disconnect() end
    -- Przywracamy statystyki jeśli się wyłącza
    if ActiveVehicleTable and OriginalVehicleStats.Speed then
        rawset(ActiveVehicleTable, "Speed", OriginalVehicleStats.Speed)
        rawset(ActiveVehicleTable, "Acceleration", OriginalVehicleStats.Acceleration)
        rawset(ActiveVehicleTable, "Handling", OriginalVehicleStats.Handling)
        rawset(ActiveVehicleTable, "Brakes", OriginalVehicleStats.Brakes)
    end
end

-- ════════════════════════════════════════════════════════════════
-- SEKCJA 3: MECHANIKA FARM (Potężny tuning)
-- ════════════════════════════════════════════════════════════════
local function StartFarm(statusLabel)
    if #Waypoints == 0 then
        if statusLabel then statusLabel.Text = "❌ Brak punktów trasy!" end
        task.wait(2); State.FarmEnabled = false; return
    end

    State.WaypointIndex = 1

    while State.FarmEnabled do
        local chassis = FindChassis()
        if not chassis then
            if statusLabel then statusLabel.Text = "🚗 Wsiądź do auta!" end
            task.wait(1); continue
        end

        local wp = Waypoints[State.WaypointIndex]
        local flatCar = Vector3.new(chassis.Position.X, 0, chassis.Position.Z)
        local flatTgt = Vector3.new(wp.pos.X, 0, wp.pos.Z)
        local dist = GetDist(flatCar, flatTgt)

        if statusLabel then statusLabel.Text = string.format("🚀 MEGA-FARM: %d/%d (%s)\n📏 Dystans: %.0f", State.WaypointIndex, #Waypoints, wp.label, dist) end

        if dist < Config.WaypointReachDistance then
            State.WaypointIndex = State.WaypointIndex + 1
            if State.WaypointIndex > #Waypoints then State.WaypointIndex = 1 end
        else
            local direction = (flatTgt - flatCar).Unit
            
            -- BodyVelocity: Bardzo stabilne i błyskawiczne (nie dachuje, trzyma ziemi)
            local bv = State.PhysicsObjects["FarmBV"]
            if not bv or bv.Parent ~= chassis then
                bv = Instance.new("BodyVelocity")
                bv.Name = GenerateRandomString(8)
                -- Ograniczamy ruch na osi Y, żeby auto nie wylatywało w górę na hopkach
                bv.MaxForce = Vector3.new(1e8, 1000, 1e8) 
                bv.P = 20000
                bv.Parent = chassis
                SetPhysicsObject("FarmBV", bv)
            end
            bv.Velocity = Vector3.new(direction.X * Config.FarmSpeed, -10, direction.Z * Config.FarmSpeed) -- -10 pcha auto w dół do asfaltu
            
            -- BodyGyro: Błyskawiczny obrót
            local bg = State.PhysicsObjects["FarmBG"]
            if not bg or bg.Parent ~= chassis then
                bg = Instance.new("BodyGyro")
                bg.Name = GenerateRandomString(8)
                bg.MaxTorque = Vector3.new(0, 1e8, 0)
                bg.P = 30000
                bg.Parent = chassis
                SetPhysicsObject("FarmBG", bg)
            end
            bg.CFrame = CFrame.new(flatCar, flatTgt)
        end
        task.wait(0.05) -- Szybsza aktualizacja
    end
    ClearPhysicsObject("FarmBV")
    ClearPhysicsObject("FarmBG")
end


-- ════════════════════════════════════════════════════════════════
-- SEKCJA 4: BUDOWA GUI (TUNING PANEL)
-- ════════════════════════════════════════════════════════════════
local function GenerateRandomString(len)
    local res = ""
    for i = 1, len do
        res = res .. string.char(math.random(97, 122))
    end
    return res
end

local CoreGui = game:GetService("CoreGui")
local ParentGui = (gethui and gethui()) or (syn and syn.protect_gui and (function(g) syn.protect_gui(g); return CoreGui end)) or CoreGui or PlayerGui

local ScreenGui = New("ScreenGui", { Name = GenerateRandomString(12), ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, ParentGui)

local MainFrame = New("Frame", { Name = "MainFrame", Size = UDim2.new(0, 340, 0, 0), Position = UDim2.new(0, 20, 0.5, -280), BackgroundColor3 = Config.Colors.BG, BorderSizePixel = 0, ClipsDescendants = true }, ScreenGui)
New("UICorner", { CornerRadius = UDim.new(0, 12) }, MainFrame)
New("UIStroke", { Color = Config.Colors.Accent, Thickness = 1.5, Transparency = 0.4 }, MainFrame)

local TitleBar = New("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Config.Colors.Panel, BorderSizePixel = 0 }, MainFrame)
New("UICorner", { CornerRadius = UDim.new(0, 12) }, TitleBar)
New("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Config.Colors.Accent), ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 50, 100)) }), Rotation = 90 }, TitleBar)

New("TextLabel", { Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 14, 0, 0), BackgroundTransparency = 1, Text = "🏎️ DS Script v3.0 (PRO Tuning)", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 15, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, TitleBar)
local CloseBtn = New("TextButton", { Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -40, 0.5, -16), BackgroundColor3 = Color3.fromRGB(231, 76, 60), Text = "✕", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 16, Font = Enum.Font.GothamBold, BorderSizePixel = 0, AutoButtonColor = false }, TitleBar)
New("UICorner", { CornerRadius = UDim.new(0, 8) }, CloseBtn)

local Content = New("ScrollingFrame", { Size = UDim2.new(1, 0, 1, -44), Position = UDim2.new(0, 0, 0, 44), BackgroundTransparency = 1, ScrollBarThickness = 4, CanvasSize = UDim2.new(0,0,0,500) }, MainFrame)
New("UIListLayout", { Padding = UDim.new(0, 8), FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, Content)
New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }, Content)

local function MakeSection(icon, title, height, order)
    local card = New("Frame", { Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = Config.Colors.Panel, BorderSizePixel = 0, LayoutOrder = order }, Content)
    New("UICorner", { CornerRadius = UDim.new(0, 10) }, card)
    New("TextLabel", { Size = UDim2.new(1, -110, 0, 28), Position = UDim2.new(0, 12, 0, 8), BackgroundTransparency = 1, Text = icon .. "  " .. title, TextColor3 = Config.Colors.Text, TextSize = 14, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left }, card)
    return card
end
local function MakeToggle(parent)
    local btn = New("TextButton", { Size = UDim2.new(0, 80, 0, 30), Position = UDim2.new(1, -90, 0, 8), BackgroundColor3 = Config.Colors.OFF, Text = "OFF", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 14, Font = Enum.Font.GothamBold, BorderSizePixel = 0, AutoButtonColor = false }, parent)
    New("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
    return btn
end
local function SetToggle(btn, on) Tween(btn, { BackgroundColor3 = on and Config.Colors.ON or Config.Colors.OFF }); btn.Text = on and "ON" or "OFF" end

-- --- 1. SEKCJA FARM ---
local FarmCard = MakeSection("🚀", "MEGA AUTO-FARM", 135, 1)
local FarmToggle = MakeToggle(FarmCard)
local FarmStatus = New("TextLabel", { Size = UDim2.new(1, -16, 0, 58), Position = UDim2.new(0, 8, 0, 34), BackgroundTransparency = 1, Text = "Trasa: 0 pkt\nF8=Start F9=Punkt F10=Meta", TextColor3 = Color3.fromRGB(140, 140, 160), TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, FarmCard)
local SaveBtn = New("TextButton", { Size = UDim2.new(0.5, -16, 0, 26), Position = UDim2.new(0, 8, 0, 98), BackgroundColor3 = Color3.fromRGB(60, 100, 180), Text = "💾 Zapisz", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 12, Font = Enum.Font.GothamBold, BorderSizePixel = 0 }, FarmCard)
New("UICorner", { CornerRadius = UDim.new(0, 6) }, SaveBtn)
local LoadBtn = New("TextButton", { Size = UDim2.new(0.5, -16, 0, 26), Position = UDim2.new(0.5, 8, 0, 98), BackgroundColor3 = Color3.fromRGB(60, 140, 90), Text = "📂 Wczytaj", TextColor3 = Color3.fromRGB(255, 255, 255), TextSize = 12, Font = Enum.Font.GothamBold, BorderSizePixel = 0 }, FarmCard)
New("UICorner", { CornerRadius = UDim.new(0, 6) }, LoadBtn)

-- --- 2. SEKCJA TUNING (Nowość) ---
local TuningCard = MakeSection("🔧", "PERFORMANCE TUNING", 220, 2)

local function MakeSlider(parent, yPos, label, min, max, default, formatStr, stateKey)
    local lbl = New("TextLabel", { Size = UDim2.new(0, 100, 0, 16), Position = UDim2.new(0, 10, 0, yPos), BackgroundTransparency = 1, Text = label, TextColor3 = Color3.fromRGB(200, 200, 200), TextSize = 12, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left }, parent)
    local valLbl = New("TextLabel", { Size = UDim2.new(0, 100, 0, 16), Position = UDim2.new(1, -110, 0, yPos), BackgroundTransparency = 1, Text = string.format(formatStr, default), TextColor3 = Config.Colors.Slider, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right }, parent)
    
    local bg = New("Frame", { Size = UDim2.new(1, -20, 0, 6), Position = UDim2.new(0, 10, 0, yPos + 20), BackgroundColor3 = Color3.fromRGB(50, 50, 70), BorderSizePixel = 0 }, parent)
    New("UICorner", { CornerRadius = UDim.new(1, 0) }, bg)
    local fill = New("Frame", { Size = UDim2.new((default-min)/(max-min), 0, 1, 0), BackgroundColor3 = Config.Colors.Slider, BorderSizePixel = 0 }, bg)
    New("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
    local handle = New("Frame", { Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new((default-min)/(max-min), -7, 0.5, -7), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0 }, bg)
    New("UICorner", { CornerRadius = UDim.new(1, 0) }, handle)
    
    local isDrag = false
    local function update(posX)
        local relX = math.clamp((posX - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
        local val = min + (relX * (max - min))
        if max > 50 then val = math.floor(val) else val = math.floor(val * 10) / 10 end -- decimal
        State.Tuning[stateKey] = val
        handle.Position = UDim2.new(relX, -7, 0.5, -7)
        fill.Size = UDim2.new(relX, 0, 1, 0)
        valLbl.Text = string.format(formatStr, val)
    end
    
    bg.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then isDrag = true; update(inp.Position.X) end end)
    handle.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then isDrag = true end end)
    UserInputService.InputChanged:Connect(function(inp) if isDrag and inp.UserInputType == Enum.UserInputType.MouseMovement then update(inp.Position.X) end end)
    UserInputService.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then isDrag = false end end)
end

-- Parametry: (parent, Y, text, min, max, def, format, stateKey)
MakeSlider(TuningCard, 35, "Top Speed", 50, 310, 150, "%d mph", "Speed")
MakeSlider(TuningCard, 75, "0-60 Time", 2.2, 8.0, 5.0, "%.1f s", "Accel")
MakeSlider(TuningCard, 115, "Handling", 0, 100, 50, "%d %%", "Handling")
MakeSlider(TuningCard, 155, "Brakes", 0, 100, 50, "%d %%", "Brakes")

local TuneWarn = New("TextLabel", { Size = UDim2.new(1, -20, 0, 20), Position = UDim2.new(0, 10, 0, 190), BackgroundTransparency = 1, Text = "Tuning aplikuje się automatycznie w tle.", TextColor3 = Color3.fromRGB(100, 150, 100), TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Center }, TuningCard)

-- --- 3. SEKCJA NITRO ---
local NitroCard = MakeSection("🔥", "INFINITE NITRO (GC Hack)", 85, 3)
local NitroToggle = MakeToggle(NitroCard)
local NitroStatus = New("TextLabel", { Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 0, 34), BackgroundTransparency = 1, Text = "💤 Nitro zamrożone (WYŁ)", TextColor3 = Color3.fromRGB(140, 140, 160), TextSize = 11, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, NitroCard)

-- ════════════════════════════════════════════════════════════════
-- SEKCJA 5: NAGRYWANIE TRAS I KLAWISZE
-- ════════════════════════════════════════════════════════════════
local function NotifyRoute(msg) if not State.FarmEnabled then FarmStatus.Text = msg; FarmStatus.TextColor3 = Color3.fromRGB(200, 200, 255) end end

UserInputService.InputBegan:Connect(function(inp, gp)
    if IsTyping() then return end
    if inp.KeyCode == Enum.KeyCode.F8 then
        local c = FindChassis()
        if c then Waypoints = {{ pos = c.Position, label = "Start" }}; State.WaypointIndex = 1; NotifyRoute("🏁 Ustawiono START (F8)") else NotifyRoute("❌ F8: Wsiądź do auta!") end
    elseif inp.KeyCode == Enum.KeyCode.F9 then
        local c = FindChassis()
        if c and #Waypoints > 0 then table.insert(Waypoints, { pos = c.Position, label = "Punkt " .. #Waypoints }); NotifyRoute("📍 Dodano Waypoint (Razem: " .. #Waypoints .. ")") end
    elseif inp.KeyCode == Enum.KeyCode.F10 then
        local c = FindChassis()
        if c and #Waypoints > 0 then table.insert(Waypoints, { pos = c.Position, label = "Meta" }); NotifyRoute("🏆 Ustawiono METĘ! (Gotowe)") end
    end
end)

-- ════════════════════════════════════════════════════════════════
-- SEKCJA 6: EVENTY GUI
-- ════════════════════════════════════════════════════════════════
SaveBtn.MouseButton1Click:Connect(function() local ok, msg = SaveRoute(); NotifyRoute(ok and "✅ " .. msg or "❌ " .. msg) end)
LoadBtn.MouseButton1Click:Connect(function() local ok, msg = LoadRoute(); NotifyRoute(ok and "📂 " .. msg or "❌ " .. msg) end)

FarmToggle.MouseButton1Click:Connect(function()
    State.FarmEnabled = not State.FarmEnabled
    SetToggle(FarmToggle, State.FarmEnabled)
    if State.FarmEnabled then FarmStatus.TextColor3 = Config.Colors.ON; task.spawn(StartFarm, FarmStatus) 
    else FarmStatus.TextColor3 = Color3.fromRGB(140, 140, 160); FarmStatus.Text = "Trasa: " .. #Waypoints .. " pkt\nF8=Start F9=Punkt F10=Meta" end
end)

NitroToggle.MouseButton1Click:Connect(function()
    State.NitroEnabled = not State.NitroEnabled
    SetToggle(NitroToggle, State.NitroEnabled)
    if State.NitroEnabled then NitroStatus.TextColor3 = Color3.fromRGB(255, 140, 0); NitroStatus.Text = "🔥 GC Hack: Pasek Nitro wymuszony na 100%"
    else NitroStatus.TextColor3 = Color3.fromRGB(140, 140, 160); NitroStatus.Text = "💤 GC Hack: Zatrzymany" end
end)

CloseBtn.MouseButton1Click:Connect(function()
    State.FarmEnabled, State.NitroEnabled = false, false
    StopMemoryHacks(); ClearAllPhysics()
    for _, conn in pairs(State.Connections) do if conn and conn.Connected then conn:Disconnect() end end
    Tween(MainFrame, { Size = UDim2.new(0, 340, 0, 0) }, 0.25); task.wait(0.3); ScreenGui:Destroy()
end)

-- Przesuwanie okna
local winDragging, winDragStart, winStartPos = false, Vector2.new(0, 0), MainFrame.Position
TitleBar.InputBegan:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then winDragging, winDragStart, winStartPos = true, Vector2.new(inp.Position.X, inp.Position.Y), MainFrame.Position end end)
UserInputService.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.MouseButton1 then winDragging = false end end)
UserInputService.InputChanged:Connect(function(inp) if winDragging and inp.UserInputType == Enum.UserInputType.MouseMovement then local delta = Vector2.new(inp.Position.X, inp.Position.Y) - winDragStart; MainFrame.Position = UDim2.new(winStartPos.X.Scale, winStartPos.X.Offset + delta.X, winStartPos.Y.Scale, winStartPos.Y.Offset + delta.Y) end end)

-- Uruchomienie ukrytego skanera pamięci
task.spawn(StartMemoryHacks, NitroStatus)

task.wait(0.1); Tween(MainFrame, { Size = UDim2.new(0, 340, 0, 520) }, 0.4)
Log("=== DS Script v3.0 PRO ZAŁADOWANY ===")
