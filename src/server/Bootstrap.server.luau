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
baseplate.TopSurface = Enum.SurfaceType.Smooth
baseplate.BottomSurface = Enum.SurfaceType.Smooth
baseplate.Parent = Workspace

-- Temporary camera-test reference grid. Collision-free and intentionally
-- separate from future game terrain. High contrast makes panning and zoom
-- obvious even on a small screen.
local guides = Instance.new("Folder")
guides.Name = "CameraTestGuides"
guides.Parent = Workspace

local function guide(name: string, size: Vector3, pos: Vector3, color: Color3): Part
    local part = Instance.new("Part")
    part.Name = name
    part.Anchored = true
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.CastShadow = false
    part.Material = Enum.Material.SmoothPlastic
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Size = size
    part.Position = pos
    part.Color = color
    part.Parent = guides
    return part
end

local half = config.MapSize / 2
local gridHalf = math.floor(half / 24) * 24
for coord = -gridHalf, gridHalf, 24 do
    local major = math.abs(coord % 96) < 0.01
    local width = if major then 0.55 else 0.3
    local lineColor = if major then Color3.fromRGB(173, 188, 154) else Color3.fromRGB(76, 93, 73)
    guide("GridX", Vector3.new(width, 0.04, config.MapSize), Vector3.new(coord, 0.03, 0), lineColor)
    guide("GridZ", Vector3.new(config.MapSize, 0.04, width), Vector3.new(0, 0.035, coord), lineColor)
end

guide("NorthSouthAxis", Vector3.new(0.9, 0.06, config.MapSize), Vector3.new(0, 0.05, 0), Color3.fromRGB(214, 196, 138))
guide("EastWestAxis", Vector3.new(config.MapSize, 0.06, 0.9), Vector3.new(0, 0.055, 0), Color3.fromRGB(214, 196, 138))

local function marker(name: string, x: number, z: number, color: Color3)
    local post = guide(name, Vector3.new(7, 8, 7), Vector3.new(x, 4, z), color)
    post.CastShadow = true
end
marker("Center", 0, 0, Color3.fromRGB(224, 194, 107))
marker("North", 0, -34, Color3.fromRGB(87, 170, 219))
marker("East", 34, 0, Color3.fromRGB(219, 108, 84))
marker("South", 0, 34, Color3.fromRGB(105, 177, 135))
marker("West", -34, 0, Color3.fromRGB(179, 142, 217))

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
