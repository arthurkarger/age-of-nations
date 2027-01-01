--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local function onInterface(input)
    local gui = playerGui:FindFirstChild("RTSHUD")
    if not gui then return false end
    for _, obj in playerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) do
        if obj:IsDescendantOf(gui) and obj.Active then return true end
    end
    return false
end

local target = Vector3.zero
local focus = Vector3.zero
local height = config.CameraHeight
local targetHeight = height
local rightDrag = false
local middleDrag = false
local touchPositions: {[InputObject]: Vector2} = {}
local touchOrder: {InputObject} = {}

-- Disable the standard character movement controller (including its mobile
-- thumbstick), without making camera initialization wait on PlayerModule.
task.spawn(function()
    local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
    if module and module:IsA("ModuleScript") then
        local ok, controller = pcall(require, module)
        if ok and controller then
            pcall(function()
                controller:GetControls():Disable()
            end)
        end
    end
end)

local function clampTarget(position: Vector3): Vector3
    local limit = config.MapSize * 0.5 - 35
    return Vector3.new(math.clamp(position.X, -limit, limit), 0,
        math.clamp(position.Z, -limit, limit))
end

local function focusNation()
    local n = config.Nations[player:GetAttribute("Country") or ""]
    if n then target = Vector3.new(n.X,0,n.Z); focus=target; targetHeight=config.CameraHeight; height=targetHeight end
end
player:GetAttributeChangedSignal("Country"):Connect(focusNation)
focusNation()

local function zoom(factor: number)
    targetHeight = math.clamp(targetHeight * factor, config.MinCameraHeight, config.MaxCameraHeight)
end

local function pan(delta: Vector2)
    local cam = Workspace.CurrentCamera
    local viewportHeight = if cam then math.max(cam.ViewportSize.Y, 1) else 720
    local scale = (2 * height * math.sqrt(1 + config.CameraTiltOffset^2)
        * math.tan(math.rad(config.CameraFov * 0.5))) / viewportHeight
    target = clampTarget(target + Vector3.new(-delta.X * scale, 0, -delta.Y * scale / 0.88))
end

local function touchPoint(input: InputObject): Vector2
    return Vector2.new(input.Position.X, input.Position.Y)
end

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        rightDrag = true
    elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
        middleDrag = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        rightDrag = false
    elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
        middleDrag = false
    end
end)

UserInputService.InputChanged:Connect(function(input, processed)
    if input.UserInputType == Enum.UserInputType.MouseMovement and (rightDrag or middleDrag) then
        pan(Vector2.new(input.Delta.X, input.Delta.Y))
    elseif not processed and input.UserInputType == Enum.UserInputType.MouseWheel then
        zoom(math.exp(-input.Position.Z * 0.15))
    end
end)

UserInputService.TouchStarted:Connect(function(input, processed)
    -- The default mobile controller can mark world touches as processed. We
    -- have no game UI; only ignore processed touches near Roblox's top bar.
    if onInterface(input) or touchPositions[input] ~= nil then return end
    if processed and input.Position.Y < 100 then return end
    touchPositions[input] = touchPoint(input)
    table.insert(touchOrder, input)
end)

UserInputService.TouchMoved:Connect(function(input)
    local old = touchPositions[input]
    if old == nil then return end
    local current = touchPoint(input)
    if #touchOrder == 1 then
        pan(current - old)
    elseif #touchOrder >= 2 then
        local a, b = touchOrder[1], touchOrder[2]
        if input == a or input == b then
            local p1, p2 = touchPositions[a], touchPositions[b]
            if p1 and p2 then
                local q1 = if input == a then current else p1
                local q2 = if input == b then current else p2
                local before = (p1 - p2).Magnitude
                local after = (q1 - q2).Magnitude
                pan((q1 + q2 - p1 - p2) * 0.5)
                if before > 12 and after > 12 then
                    zoom(math.clamp(before / after, 0.75, 1.33))
                end
            end
        end
    end
    touchPositions[input] = current
end)

UserInputService.TouchEnded:Connect(function(input)
    touchPositions[input] = nil
    local index = table.find(touchOrder, input)
    if index then table.remove(touchOrder, index) end
end)
UserInputService.WindowFocusReleased:Connect(function()
    rightDrag, middleDrag = false, false
    table.clear(touchPositions)
    table.clear(touchOrder)
end)

local function pressed(a: Enum.KeyCode, b: Enum.KeyCode): boolean
    return UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b)
end

RunService:BindToRenderStep("RTSCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if UserInputService:GetFocusedTextBox() == nil then
        local x = (if pressed(Enum.KeyCode.D, Enum.KeyCode.Right) then 1 else 0)
            - (if pressed(Enum.KeyCode.A, Enum.KeyCode.Left) then 1 else 0)
        local z = (if pressed(Enum.KeyCode.S, Enum.KeyCode.Down) then 1 else 0)
            - (if pressed(Enum.KeyCode.W, Enum.KeyCode.Up) then 1 else 0)
        local direction = Vector3.new(x, 0, z)
        if direction.Magnitude > 0 then
            target = clampTarget(target + direction.Unit * height * 0.78 * math.min(dt, 0.1))
        end
    end

    local smooth = 1 - math.exp(-14 * math.min(dt, 0.1))
    focus = focus:Lerp(target, smooth)
    height += (targetHeight - height) * smooth
    cam.CameraType = Enum.CameraType.Scriptable
    cam.FieldOfView = config.CameraFov
    cam.CFrame = CFrame.lookAt(focus + Vector3.new(0, height, height * config.CameraTiltOffset), focus)
    cam.Focus = CFrame.new(focus)
end)
