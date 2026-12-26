-- Manual Random Server Hopper (No auto-hop, No min-players, Never repeats visited servers, Save + Join Saved)
if _G.__SERVER_HOPPER_SHUTDOWN then
    pcall(_G.__SERVER_HOPPER_SHUTDOWN)
    task.wait(0.15)
end
_G.__SERVER_HOPPER_RUNNING = true

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players          = game:GetService("Players")
local HttpService      = game:GetService("HttpService")
local TeleportService  = game:GetService("TeleportService")
local CoreGui          = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PG = LP:WaitForChild("PlayerGui", 15)

local CONFIG_FILE = "ServerHopper_Config.json"
local SAVED_FILE  = "ServerHopper_Saved.json"
local CACHE_FILE  = "ServerHopper_Cache.json"

local Active      = true
local BusyHop     = false
local RetryLeft   = 0
local Conns       = {}
local Visited     = {}
local SavedServer = nil
local LastApiErr  = ""
local LastApiAt   = 0

local function countVisited()
    local n = 0
    for _ in pairs(Visited) do n = n + 1 end
    return n
end

local function saveConfig()
    if type(writefile) ~= "function" then return end
    pcall(function()
        local now = os.time()
        local list = {}
        for jid, t in pairs(Visited) do
            if type(jid) == "string" and (now - (tonumber(t) or 0)) < 604800 then
                table.insert(list, { id = jid, t = tonumber(t) or now })
            end
        end
        table.sort(list, function(a, b) return a.t > b.t end)
        local trimmed = {}
        for i = 1, math.min(#list, 1000) do
            trimmed[list[i].id] = list[i].t
        end
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            placeId = game.PlaceId,
            ts      = now,
            visited = trimmed,
        }))
    end)
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return end
    if isfile(CONFIG_FILE) then
        local ok, dec = pcall(function() return HttpService:JSONDecode(readfile(CONFIG_FILE)) end)
        if ok and type(dec) == "table" and dec.placeId == game.PlaceId and type(dec.visited) == "table" then
            Visited = dec.visited
        end
    end
    if isfile(SAVED_FILE) then
        local okS, decS = pcall(function() return HttpService:JSONDecode(readfile(SAVED_FILE)) end)
        if okS and type(decS) == "table" and decS.placeId == game.PlaceId and type(decS.jobId) == "string" and decS.jobId ~= "" then
            SavedServer = decS
        end
    end
end

loadConfig()
if game.JobId and game.JobId ~= "" then
    Visited[game.JobId] = os.time()
end
saveConfig()

local function queueHopScript()
    local qFn = (type(queue_on_teleport) == "function" and queue_on_teleport)
        or (type(queueonteleport) == "function" and queueonteleport)
        or (syn and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
        or (fluxus and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
    if not qFn then return end
    pcall(function()
        if type(isfile) == "function" and type(readfile) == "function" and isfile("ServerHopper.lua") then
            qFn("task.wait(2.0); loadstring(readfile('ServerHopper.lua'))()")
        end
    end)
end

local function httpGetJson(url)
    local reqFn = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (syn and type(syn.request) == "function" and syn.request)
    local body = nil
    if reqFn then
        local okR, res = pcall(reqFn, {
            Url = url,
            Method = "GET",
            Headers = { ["User-Agent"] = "Roblox/WinInet" },
        })
        if okR and type(res) == "table" then
            local code = tonumber(res.StatusCode) or 0
            if code == 200 and type(res.Body) == "string" and #res.Body > 0 then
                body = res.Body
                LastApiErr = ""
            elseif code == 429 then
                LastApiErr = "Rate limit (429)"
                return nil, 429
            else
                LastApiErr = "HTTP " .. tostring(code)
            end
        end
    end
    if not body then
        local okG, resG = pcall(function() return game:HttpGet(url) end)
        if okG and type(resG) == "string" and #resG > 0 then
            body = resG
            LastApiErr = ""
        else
            if LastApiErr == "" then LastApiErr = "Brak odpowiedzi API" end
            return nil, 0
        end
    end
    local okD, dec = pcall(function() return HttpService:JSONDecode(body) end)
    if okD and type(dec) == "table" then
        if type(dec.data) == "table" then
            return dec, 200
        end
        if dec.errors then
            LastApiErr = "API limit (429)"
            return nil, 429
        end
    end
    LastApiErr = "Zly JSON"
    return nil, 0
end

local function loadCachedPool(placeId, myJob)
    if type(isfile) ~= "function" or type(readfile) ~= "function" or not isfile(CACHE_FILE) then
        return {}, {}
    end
    local ok, dec = pcall(function() return HttpService:JSONDecode(readfile(CACHE_FILE)) end)
    if not (ok and type(dec) == "table" and dec.placeId == placeId and (os.time() - (tonumber(dec.ts) or 0)) < 1800 and type(dec.servers) == "table") then
        return {}, {}
    end
    local pool = {}
    for _, srv in ipairs(dec.servers) do
        if type(srv) == "table" and type(srv.id) == "string" and srv.id ~= myJob and not Visited[srv.id] then
            local p = tonumber(srv.playing) or 0
            local m = tonumber(srv.maxPlayers) or 0
            if p >= 1 and m > 0 and p < m then
                table.insert(pool, srv)
            end
        end
    end
    return pool, dec.servers
end

local function saveCache(placeId, list)
    if type(writefile) ~= "function" or #list == 0 then return end
    local trimmed = {}
    local startIdx = math.max(1, #list - 400 + 1)
    for i = startIdx, #list do
        table.insert(trimmed, list[i])
    end
    pcall(function()
        writefile(CACHE_FILE, HttpService:JSONEncode({
            placeId = placeId,
            ts      = os.time(),
            servers = trimmed,
        }))
    end)
end

local function pickRandomServer(forceApi)
    local placeId = game.PlaceId
    local myJob   = game.JobId
    math.randomseed(os.time() + math.floor(os.clock() * 1000))

    -- 1. ALWAYS use local cached pool first (0 API calls = instant hop, zero 429!)
    local cachedPool, oldList = loadCachedPool(placeId, myJob)
    if #cachedPool >= 1 then
        return cachedPool[math.random(1, #cachedPool)]
    end

    -- 2. Cache empty -> do at most ONE single API request (limit=100 gives ~100 hops!)
    if not forceApi and LastApiErr ~= "" and (os.clock() - LastApiAt) < 12.0 then
        return nil
    end
    LastApiAt = os.clock()

    local seen = {}
    local merged = {}
    local pool = {}
    for _, srv in ipairs(oldList) do
        if type(srv) == "table" and type(srv.id) == "string" and not seen[srv.id] then
            seen[srv.id] = true
            table.insert(merged, srv)
            if srv.id ~= myJob and not Visited[srv.id] then
                local p = tonumber(srv.playing) or 0
                local m = tonumber(srv.maxPlayers) or 0
                if p >= 1 and m > 0 and p < m then
                    table.insert(pool, srv)
                end
            end
        end
    end

    -- Single request only (never burst 4-8 pages into Roblox's 429 limit!)
    local order = (math.random(1, 2) == 1) and "Desc" or "Asc"
    local url = string.format(
        "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&excludeFullServers=true&limit=100",
        placeId,
        order
    )
    local dec = httpGetJson(url)
    if dec and type(dec.data) == "table" then
        for _, srv in ipairs(dec.data) do
            if type(srv) == "table" and type(srv.id) == "string" and srv.id ~= myJob then
                local p = tonumber(srv.playing) or 0
                local m = tonumber(srv.maxPlayers) or 0
                if p >= 1 and m > 0 and p < m and not seen[srv.id] then
                    seen[srv.id] = true
                    local entry = { id = srv.id, playing = p, maxPlayers = m }
                    table.insert(merged, entry)
                    if not Visited[srv.id] then
                        table.insert(pool, entry)
                    end
                end
            end
        end
    end

    saveCache(placeId, merged)
    if #pool == 0 then
        return nil
    end
    return pool[math.random(1, #pool)]
end

-- ============================================================================
-- GUI (Clean, compact, PC + Mobile draggable)
-- ============================================================================
local guiParent = nil
pcall(function() if type(gethui) == "function" then guiParent = gethui() end end)
if not guiParent then
    local okC = pcall(function() local _ = CoreGui.Name end)
    guiParent = okC and CoreGui or PG
end
pcall(function()
    local old = guiParent:FindFirstChild("ServerHopperGui")
    if old then old:Destroy() end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "ServerHopperGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999999
gui.Parent = guiParent

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 300, 0, 236)
Main.Position = UDim2.new(1, -316, 0, 70)
Main.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", Main)
stroke.Color = Color3.fromRGB(139, 92, 246)
stroke.Thickness = 1.4
stroke.Transparency = 0.25

local Scale = Instance.new("UIScale", Main)
local function updateScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    if vp.Y > 0 and vp.Y < 460 then
        Scale.Scale = math.clamp((vp.Y - 30) / 268, 0.65, 0.95)
    elseif vp.X > 0 and vp.X < 350 then
        Scale.Scale = math.clamp((vp.X - 20) / 320, 0.65, 0.95)
    else
        Scale.Scale = 1
    end
end
updateScale()

local Top = Instance.new("Frame")
Top.Size = UDim2.new(1, 0, 0, 30)
Top.BackgroundColor3 = Color3.fromRGB(28, 23, 46)
Top.BorderSizePixel = 0
Top.Active = true
Top.Parent = Main
Instance.new("UICorner", Top).CornerRadius = UDim.new(0, 12)

-- Smooth PC + Mobile drag on Top bar
do
    local dragging, dragStart, startPos = false, nil, nil
    table.insert(Conns, Top.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = Main.Position
        end
    end))
    table.insert(Conns, UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            local s = math.max(0.5, Scale.Scale)
            Main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X / s,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y / s
            )
        end
    end))
    table.insert(Conns, UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
end

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -40, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.Text = "🌐 SERVER HOPPER"
Title.TextColor3 = Color3.fromRGB(235, 225, 255)
Title.TextSize = 12
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.BackgroundTransparency = 1
Title.Parent = Top

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 24, 0, 22)
CloseBtn.Position = UDim2.new(1, -28, 0, 4)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.new(1, 1, 1)
CloseBtn.TextSize = 11
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.BackgroundColor3 = Color3.fromRGB(185, 50, 65)
CloseBtn.BorderSizePixel = 0
CloseBtn.Parent = Top
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local function makeLbl(y, h, txt, color, size, bold)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -24, 0, h)
    l.Position = UDim2.new(0, 12, 0, y)
    l.Text = txt
    l.TextColor3 = color
    l.TextSize = size
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.BackgroundTransparency = 1
    l.Parent = Main
    return l
end

local GameLbl   = makeLbl(36, 16, string.format("Graczy: %d  |  Odwiedzone: %d", #Players:GetPlayers(), countVisited()), Color3.fromRGB(190, 185, 215), 10, false)
local JobLbl    = makeLbl(54, 18, "ID: " .. tostring(game.JobId):sub(1, 24) .. "...", Color3.fromRGB(255, 225, 130), 9, false)
local StatusLbl = makeLbl(75, 26, "Gotowy — kliknij, aby zmienić serwer", Color3.fromRGB(52, 211, 153), 10, true)

local function makeBtn(y, xScale, xOff, wScale, wOff, h, text, col)
    local b = Instance.new("TextButton")
    b.Position = UDim2.new(xScale, xOff, 0, y)
    b.Size = UDim2.new(wScale, wOff, 0, h)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 10
    b.Font = Enum.Font.GothamBold
    b.BackgroundColor3 = col
    b.BorderSizePixel = 0
    b.Parent = Main
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    return b
end

local HopBtn     = makeBtn(104, 0, 12, 1, -24, 32, "🎲 NOWY LOSOWY SERWER", Color3.fromRGB(139, 92, 246))
local SaveBtn    = makeBtn(142, 0, 12, 0.5, -16, 28, "💾 ZAPISZ SERWER", Color3.fromRGB(36, 145, 98))
local JoinSavBtn = makeBtn(142, 0.5, 4, 0.5, -16, 28, "🚀 DOŁĄCZ ZAPISANY", Color3.fromRGB(60, 115, 200))
local SavedInfo  = makeLbl(174, 18, SavedServer and ("Zapisany: " .. SavedServer.jobId:sub(1, 18) .. "...") or "Brak zapisanego serwera", Color3.fromRGB(165, 160, 190), 9, false)

local PasteBox = Instance.new("TextBox")
PasteBox.Position = UDim2.new(0, 12, 0, 196)
PasteBox.Size = UDim2.new(1, -104, 0, 28)
PasteBox.BackgroundColor3 = Color3.fromRGB(28, 24, 42)
PasteBox.BorderSizePixel = 0
PasteBox.Text = ""
PasteBox.PlaceholderText = "Wklej JobId lub Teleport..."
PasteBox.PlaceholderColor3 = Color3.fromRGB(130, 125, 155)
PasteBox.TextColor3 = Color3.fromRGB(235, 230, 255)
PasteBox.TextSize = 9
PasteBox.Font = Enum.Font.GothamMedium
PasteBox.TextXAlignment = Enum.TextXAlignment.Left
PasteBox.ClearTextOnFocus = false
PasteBox.ClipsDescendants = true
PasteBox.Parent = Main
Instance.new("UICorner", PasteBox).CornerRadius = UDim.new(0, 8)
local pbPad = Instance.new("UIPadding", PasteBox)
pbPad.PaddingLeft = UDim.new(0, 8)
pbPad.PaddingRight = UDim.new(0, 6)
local pbStroke = Instance.new("UIStroke", PasteBox)
pbStroke.Color = Color3.fromRGB(139, 92, 246)
pbStroke.Thickness = 1
pbStroke.Transparency = 0.55

local JoinBoxBtn = makeBtn(196, 1, -86, 0, 74, 28, "DOŁĄCZ", Color3.fromRGB(16, 185, 129))

local function shutdownAll()
    Active = false
    BusyHop = false
    RetryLeft = 0
    saveConfig()
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    table.clear(Conns)
    if gui and gui.Parent then gui:Destroy() end
    _G.__SERVER_HOPPER_RUNNING = false
    _G.__SERVER_HOPPER_SHUTDOWN = nil
end
_G.__SERVER_HOPPER_SHUTDOWN = shutdownAll

local function doManualHop(isRetry)
    if not Active then return end
    if BusyHop and not isRetry then return end
    BusyHop = true
    if not isRetry then RetryLeft = 4 end

    StatusLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
    StatusLbl.Text = "🔍 Szukam nowego losowego serwera..."

    local srv = pickRandomServer(false)
    if not Active then
        BusyHop = false
        return
    end
    if not srv then
        -- Fallback when Roblox API returns 429 and cache is empty: instant native hop (no 30s wait!)
        StatusLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
        StatusLbl.Text = "🚀 Instant skok (API 429 fallback)..."
        queueHopScript()
        local okFb = pcall(function()
            TeleportService:Teleport(game.PlaceId, LP)
        end)
        if not okFb then
            StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
            StatusLbl.Text = "❌ " .. (LastApiErr ~= "" and LastApiErr or "Błąd teleportu")
        end
        task.delay(3.5, function()
            if Active and BusyHop then BusyHop = false end
        end)
        return
    end

    Visited[srv.id] = os.time()
    saveConfig()
    GameLbl.Text = string.format("Graczy: %d  |  Odwiedzone: %d", #Players:GetPlayers(), countVisited())
    StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
    StatusLbl.Text = string.format("🚀 Skaczę (%d/%d): %s...", srv.playing, srv.maxPlayers, srv.id:sub(1, 10))
    queueHopScript()

    local okTp, errTp = pcall(function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LP)
    end)
    if not okTp then
        StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
        StatusLbl.Text = "⚠️ Błąd TP: " .. tostring(errTp):sub(1, 24)
        if RetryLeft > 0 and Active then
            RetryLeft = RetryLeft - 1
            task.wait(0.8)
            doManualHop(true)
            return
        end
    end
    task.delay(4.0, function()
        if Active and BusyHop then
            BusyHop = false
        end
    end)
end

CloseBtn.MouseButton1Click:Connect(shutdownAll)

HopBtn.MouseButton1Click:Connect(function()
    task.spawn(doManualHop, false)
end)

SaveBtn.MouseButton1Click:Connect(function()
    local jid = tostring(game.JobId or "")
    local pid = game.PlaceId
    if jid == "" then
        SavedInfo.Text = "⚠️ Brak JobId (serwer prywatny?)"
        return
    end
    SavedServer = {
        placeId = pid,
        jobId   = jid,
        players = #Players:GetPlayers(),
        ts      = os.time(),
    }
    if type(writefile) == "function" then
        pcall(function() writefile(SAVED_FILE, HttpService:JSONEncode(SavedServer)) end)
    end
    local joinCmd = string.format(
        'game:GetService("TeleportService"):TeleportToPlaceInstance(%d, "%s", game:GetService("Players").LocalPlayer)',
        pid, jid
    )
    if type(setclipboard) == "function" then
        pcall(setclipboard, joinCmd)
    end
    SavedInfo.Text = "Zapisano + skopiowano: " .. jid:sub(1, 16) .. "..."
    SaveBtn.Text = "✅ ZAPISANO!"
    task.delay(1.5, function()
        if SaveBtn and SaveBtn.Parent then SaveBtn.Text = "💾 ZAPISZ SERWER" end
    end)
end)

JoinSavBtn.MouseButton1Click:Connect(function()
    if not (SavedServer and SavedServer.jobId and SavedServer.jobId ~= "") then
        SavedInfo.Text = "⚠️ Najpierw zapisz jakiś serwer!"
        return
    end
    BusyHop = false
    RetryLeft = 0
    StatusLbl.TextColor3 = Color3.fromRGB(96, 165, 250)
    StatusLbl.Text = "🚀 Dołączam do zapisanego: " .. SavedServer.jobId:sub(1, 12) .. "..."
    saveConfig()
    queueHopScript()
    pcall(function()
        TeleportService:TeleportToPlaceInstance(SavedServer.placeId or game.PlaceId, SavedServer.jobId, LP)
    end)
end)

JoinBoxBtn.MouseButton1Click:Connect(function()
    local raw = tostring(PasteBox.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if raw == "" then
        StatusLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
        StatusLbl.Text = "⚠️ Wklej najpierw JobId lub kod ze schowka!"
        return
    end
    -- Support full TeleportToPlaceInstance(placeId, "jobId", ...), placeId:jobId, or raw JobId UUID
    local pidStr, jid = raw:match("TeleportToPlaceInstance%s*%(%s*(%d+)%s*,%s*[\"']([%w%-]+)[\"']")
    if not jid then
        pidStr, jid = raw:match("^(%d+)[:%s]+([%w%-]+)$")
    end
    if not jid then
        jid = raw:match("([0-9a-fA-F]+%-[0-9a-fA-F]+%-[0-9a-fA-F]+%-[0-9a-fA-F]+%-[0-9a-fA-F]+)")
            or raw:match("([%w%-]+)")
    end
    if not jid or #jid < 8 then
        StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
        StatusLbl.Text = "❌ Nieprawidłowy JobId!"
        return
    end
    local targetPid = tonumber(pidStr) or game.PlaceId
    BusyHop = false
    RetryLeft = 0
    StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
    StatusLbl.Text = "🚀 Dołączam: " .. jid:sub(1, 12) .. "..."
    saveConfig()
    queueHopScript()
    local okTp, errTp = pcall(function()
        TeleportService:TeleportToPlaceInstance(targetPid, jid, LP)
    end)
    if not okTp then
        StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
        StatusLbl.Text = "❌ Błąd TP: " .. tostring(errTp):sub(1, 24)
    end
end)

table.insert(Conns, TeleportService.TeleportInitFailed:Connect(function(_, result)
    if not Active or not BusyHop then return end
    if RetryLeft > 0 then
        RetryLeft = RetryLeft - 1
        StatusLbl.TextColor3 = Color3.fromRGB(250, 204, 21)
        StatusLbl.Text = "⚠️ " .. tostring(result) .. " — losuję inny (" .. RetryLeft .. ")..."
        task.wait(1.0)
        if Active and BusyHop then
            task.spawn(doManualHop, true)
        end
    else
        BusyHop = false
        StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
        StatusLbl.Text = "❌ TP odrzucony (" .. tostring(result) .. ")"
    end
end))

task.spawn(function()
    while Active do
        pcall(updateScale)
        GameLbl.Text = string.format("Graczy: %d  |  Odwiedzone: %d", #Players:GetPlayers(), countVisited())
        task.wait(2.0)
    end
end)
