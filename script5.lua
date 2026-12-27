-- Quick Fly (N = toggle ON/OFF, RightAlt = Self Destruct)
if _G.__QUICK_FLY_SHUTDOWN then
    pcall(_G.__QUICK_FLY_SHUTDOWN)
end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LP = Players.LocalPlayer or Players.PlayerAdded:Wait()

local Active = true
local Flying = false
local Speed = 75
local Conns = {}
local FlyAtt, FlyLV, FlyAO = nil, nil, nil

-- ✅ Śledzimy TYLKO części, którym zmieniliśmy CanCollide z true na false
local NoclipParts = {}

local function applyNoclip()
    local ch = LP.Character
    if not ch then return end
    for _, part in ipairs(ch:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            NoclipParts[part] = true
            pcall(function() part.CanCollide = false end)
        end
    end
end

local function removeNoclip()
    local toRemove = {}
    for part in pairs(NoclipParts) do
        if part and part.Parent then
            local ok = pcall(function() part.CanCollide = true end)
            if ok then
                table.insert(toRemove, part)
            end
        else
            table.insert(toRemove, part)
        end
    end
    for _, part in ipairs(toRemove) do
        NoclipParts[part] = nil
    end
end

local function cleanupPhysics()
    -- ✅ NAJPIERW niszczymy constrainty i zerujemy prędkość,
    --    DOPIERO POTEM przywracamy kolizje — inaczej postać z prędkością 75 studs/s
    --    "przelatuje" przez ściany zanim zdąży się zatrzymać.
    if FlyLV then pcall(function() FlyLV:Destroy() end) FlyLV = nil end
    if FlyAO then pcall(function() FlyAO:Destroy() end) FlyAO = nil end
    if FlyAtt then pcall(function() FlyAtt:Destroy() end) FlyAtt = nil end

    local ch = LP.Character
    if ch then
        local root = ch:FindFirstChild("HumanoidRootPart")
        local hum  = ch:FindFirstChildOfClass("Humanoid")
        if root then
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end)
        end
        removeNoclip()
        if hum then pcall(function() hum.PlatformStand = false end) end
    else
        removeNoclip()
    end
end

local function setFly(enable)
    Flying = enable == true
    if not Flying then
        cleanupPhysics()
        return
    end
    local ch = LP.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if not (root and hum and hum.Health > 0) then
        Flying = false
        return
    end
    cleanupPhysics()
    hum.PlatformStand = true

    FlyAtt = Instance.new("Attachment")
    FlyAtt.Name = "__QuickFlyAtt"
    FlyAtt.Parent = root

    FlyLV = Instance.new("LinearVelocity")
    FlyLV.Name = "__QuickFlyLV"
    FlyLV.Attachment0 = FlyAtt
    FlyLV.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    FlyLV.RelativeTo = Enum.ActuatorRelativeTo.World
    FlyLV.MaxForce = 1e6
    FlyLV.VectorVelocity = Vector3.zero
    FlyLV.Parent = root

    FlyAO = Instance.new("AlignOrientation")
    FlyAO.Name = "__QuickFlyAO"
    FlyAO.Attachment0 = FlyAtt
    FlyAO.Mode = Enum.OrientationAlignmentMode.OneAttachment
    FlyAO.RigidityEnabled = false
    FlyAO.Responsiveness = 45
    FlyAO.MaxTorque = 1e6
    FlyAO.CFrame = root.CFrame
    FlyAO.Parent = root

    applyNoclip()
end

local function shutdownAll()
    if not Active then return end
    Active = false
    Flying = false
    cleanupPhysics()
    for _, c in ipairs(Conns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(Conns)
    _G.__QUICK_FLY_SHUTDOWN = nil
end
_G.__QUICK_FLY_SHUTDOWN = shutdownAll

table.insert(Conns, UserInputService.InputBegan:Connect(function(inp, gp)
    if inp.KeyCode == Enum.KeyCode.RightAlt then
        shutdownAll()
        return
    end
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.N then
        setFly(not Flying)
    end
end))

table.insert(Conns, LP.CharacterAdded:Connect(function()
    if Flying then
        task.wait(0.25)
        if Active and Flying then
            setFly(true)
        end
    end
end))

table.insert(Conns, RunService.RenderStepped:Connect(function()
    if not Active then return end
    if not Flying then
        -- ✅ Safety net: jeśli z jakiegoś powodu zostały części z wyłączoną kolizją,
        --    a lot jest wyłączony — przywracamy je.
        if next(NoclipParts) ~= nil then
            removeNoclip()
        end
        return
    end
    local ch = LP.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local cam = workspace.CurrentCamera
    if not (root and hum and hum.Health > 0 and cam and FlyLV and FlyAO) then
        setFly(false)
        return
    end

    hum.PlatformStand = true
    applyNoclip()

    local move = Vector3.zero
    local cf = cam.CFrame
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cf.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cf.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cf.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cf.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.yAxis end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
        move = move - Vector3.yAxis
    end

    FlyLV.VectorVelocity = (move.Magnitude > 0) and (move.Unit * Speed) or Vector3.zero
    FlyAO.CFrame = CFrame.lookAt(root.Position, root.Position + cf.LookVector)
end))
