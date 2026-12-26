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

-- ✅ Pamiętamy pierwotne wartości CanCollide, żeby przywrócić je po locie
local SavedCollisions = {}

local function applyNoclip()
    local ch = LP.Character
    if not ch then return end
    for _, part in ipairs(ch:GetDescendants()) do
        if part:IsA("BasePart") then
            if SavedCollisions[part] == nil then
                SavedCollisions[part] = part.CanCollide
            end
            if part.CanCollide then
                pcall(function() part.CanCollide = false end)
            end
        end
    end
end

local function restoreCollisions()
    for part, val in pairs(SavedCollisions) do
        if part and part.Parent then
            pcall(function() part.CanCollide = val end)
        end
    end
    table.clear(SavedCollisions)
end

local function cleanupPhysics()
    -- ✅ Przywracamy kolizje przy każdym kończeniu lotu / czyszczeniu
    restoreCollisions()
    if FlyLV then pcall(function() FlyLV:Destroy() end) FlyLV = nil end
    if FlyAO then pcall(function() FlyAO:Destroy() end) FlyAO = nil end
    if FlyAtt then pcall(function() FlyAtt:Destroy() end) FlyAtt = nil end
    local ch = LP.Character
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    if hum then pcall(function() hum.PlatformStand = false end) end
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

    -- ✅ Noclip tylko w momencie włączenia lotu
    applyNoclip()
end

local function shutdownAll()
    if not Active then return end
    Active = false
    Flying = false
    cleanupPhysics() -- ✅ przywraca kolizje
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
    if not Active or not Flying then return end
    local ch = LP.Character
    local root = ch and ch:FindFirstChild("HumanoidRootPart")
    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
    local cam = workspace.CurrentCamera
    if not (root and hum and hum.Health > 0 and cam and FlyLV and FlyAO) then
        setFly(false)
        return
    end

    hum.PlatformStand = true

    -- ✅ Noclip utrzymywany tylko gdy Flying == true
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
