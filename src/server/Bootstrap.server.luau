--!strict
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
Players.CharacterAutoLoads = false
local config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- Only a test surface; this place intentionally has no gameplay systems.
local baseplate = Instance.new("Part")
baseplate.Name = "Baseplate"
baseplate.Anchored = true
baseplate.Size = Vector3.new(config.MapSize, 1, config.MapSize)
baseplate.Position = Vector3.new(0, -0.5, 0)
baseplate.Color = Color3.fromRGB(108, 126, 100)
baseplate.Material = Enum.Material.SmoothPlastic
baseplate.TopSurface = Enum.SurfaceType.Studs
baseplate.BottomSurface = Enum.SurfaceType.Smooth
baseplate.Parent = Workspace
-- A fresh published place has no legacy avatars; remove any character that
-- might have been spawned by Studio's play-test initialization.
local function clearCharacter(player: Player)
    if player.Character then
        player.Character:Destroy()
    end
end
for _, player in Players:GetPlayers() do
    clearCharacter(player)
end
Players.PlayerAdded:Connect(clearCharacter)
