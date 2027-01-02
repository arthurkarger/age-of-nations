-- Interpolate visibility between sector centres at terrain resolution. Nothing
-- outside the server's discovery set is sampled, including terrain heights.
local A = require(script.Parent.Art)
local R = require(game.ReplicatedStorage.Shared.Rules)
local Frontier = {}
local edges = {}
local function value(set, x, z)
    return if math.abs(x) < R.half and math.abs(z) < R.half and set[R.tile(x, z)] then 1 else 0
end

function Frontier.cover(set, x, z)
    local a, b = math.floor((x - 16) / 32) * 32 + 16, math.floor((z - 16) / 32) * 32 + 16
    local u, v = (x - a) / 32, (z - b) / 32
    return (1 - v) * ((1 - u) * value(set, a, b) + u * value(set, a + 32, b))
        + v * ((1 - u) * value(set, a, b + 32) + u * value(set, a + 32, b + 32))
end

local function veil(parent, x, y, z, seed, dim)
    local anchor = A.block(parent, "Bruma", x, y, z, 0.1, 0.1, 0.1, "152530")
    anchor.Transparency = 1
    anchor.CastShadow = false
    local patch = Instance.new("BillboardGui")
    patch.Active = false
    patch.LightInfluence = 0
    patch.MaxDistance = 790
    patch.Size = UDim2.fromScale(58 + seed % 8, 48 + seed % 9)
    patch.Parent = anchor
    for j = 1, 2 do
        local cloud = Instance.new("ImageLabel")
        cloud.BackgroundTransparency = 1
        cloud.AnchorPoint = Vector2.new(0.5, 0.5)
        cloud.Position = UDim2.fromScale(0.5, 0.5)
        cloud.Size = UDim2.fromScale(1.44 - j * 0.21, 1.41 - j * 0.19)
        cloud.Image = "rbxasset://textures/particles/smoke_main.dds"
        cloud.ImageColor3 = A.C(if dim then "405256" elseif j == 1 then "293F4B" else "142531")
        cloud.Rotation = (seed * 47 + j * 89) % 360
        cloud.ImageTransparency = if dim then 0.53 else 0.04
        cloud.Parent = patch
    end
    if not dim then
        local core = Instance.new("Frame")
        core.AnchorPoint = Vector2.new(0.5, 0.5)
        core.Size = UDim2.fromScale(0.36, 0.34)
        core.Position = UDim2.fromScale(0.5, 0.5)
        core.BackgroundColor3 = A.C("152530")
        core.BackgroundTransparency = 0.39
        core.BorderSizePixel = 0
        Instance.new("UICorner", core).CornerRadius = UDim.new(1, 0)
        core.Parent = patch
    end
end

-- March the contour between the four neighbours of a corner. Adjacent
-- crossings form a diagonal arc instead of following two straight tile edges.
local offsets = { { -16, -16 }, { 16, -16 }, { 16, 16 }, { -16, 16 } }
local function contour(parent, data, set, x, z, dim)
    local key = (x + R.half) / 32 + (R.tiles + 1) * (z + R.half) / 32 + (if dim then 5000 else 0)
    local mask, level = 0, -4
    local bits = {}
    for j, d in offsets do
        local px, pz = x + d[1], z + d[2]
        bits[j] = value(set, px, pz)
        mask += bits[j] * 2 ^ (j - 1)
        if bits[j] == 1 then
            level = math.max(level, R.elevation(data, x + d[1] / 8, z + d[2] / 8) or -4)
        end
    end
    local old = edges[key]
    if old and old.mask == mask then
        return
    end
    if old then
        old.folder:Destroy()
        edges[key] = nil
    end
    if mask == 0 or mask == 15 then
        return
    end
    local points = {}
    for j, d in offsets do
        local nextIndex = j % 4 + 1
        if bits[j] ~= bits[nextIndex] then
            local e = offsets[nextIndex]
            table.insert(points, { (d[1] + e[1]) * 0.5, (d[2] + e[2]) * 0.5 })
        end
    end
    local folder = Instance.new("Folder")
    folder.Name = "Névoa"
    for i = 1, #points, 2 do
        local a, b = points[i], points[i + 1]
        for _, f in { 0.24, 0.76 } do
            local px, pz = x + a[1] * (1 - f) + b[1] * f, z + a[2] * (1 - f) + b[2] * f
            local drift = math.noise(px / 43, pz / 43, 0.46) * 4
            veil(folder, px + drift, level + 4.2, pz - drift, key + i + math.round(f * 10), dim)
        end
    end
    folder.Parent = parent
    edges[key] = { folder = folder, mask = mask }
end
function Frontier.update(parent, data, lit, added, removed)
    local dirty, visited = {}, {}
    for _, list in { added, removed } do
        for _, id in list do
            local x, z = R.origin(id)
            for a = 0, 32, 32 do
                for b = 0, 32, 32 do
                    local px, pz = x + a, z + b
                    local key = (px + R.half) / 32 + (R.tiles + 1) * (pz + R.half) / 32
                    if visited[key] then
                        continue
                    end
                    visited[key] = true
                    contour(parent, data, data, px, pz, false)
                    contour(parent, data, lit, px, pz, true)
                    for _, d in offsets do
                        local sx, sz = px + d[1], pz + d[2]
                        if value(data, sx, sz) == 1 then
                            dirty[R.tile(sx, sz)] = true
                        end
                    end
                end
            end
        end
    end
    return dirty
end
function Frontier.reset()
    table.clear(edges)
end
return Frontier
