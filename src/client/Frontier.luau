-- Soft veil at the limit of discovered land, without sampling a neighboring
-- sector's height before its contents have been released by the server.
local A = require(script.Parent.Art)
local R = require(game.ReplicatedStorage.Shared.Rules)
local Frontier = {}
local edges = {}
local directions = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local function veil(parent, x, y, z, seed)
    local anchor = A.block(parent, "Bruma", x, y, z, 0.1, 0.1, 0.1, "141F2A")
    anchor.Transparency = 1
    anchor.CastShadow = false
    local patch = Instance.new("BillboardGui")
    patch.Active = false
    patch.LightInfluence = 0
    patch.MaxDistance = 880
    patch.Size = UDim2.fromScale(65 + seed % 9, 53 + seed % 13)
    patch.Parent = anchor
    for j = 1, 2 do
        local cloud = Instance.new("ImageLabel")
        cloud.BackgroundTransparency = 1
        cloud.AnchorPoint = Vector2.new(0.5, 0.5)
        cloud.Position = UDim2.fromScale(0.5 + 0.06 * math.sin(seed * j), 0.52 + 0.06 * math.cos(seed * j))
        cloud.Size = UDim2.fromScale(1.24 - j * 0.13, 1.19 - j * 0.12)
        cloud.Image = "rbxasset://textures/particles/smoke_main.dds"
        cloud.ImageColor3 = A.C(if j == 1 then "304452" else "132330")
        cloud.Rotation = (seed * 31 + j * 83) % 360
        cloud.ImageTransparency = 0.08
        cloud.Parent = patch
    end
    return anchor
end
local function edge(parent, data, id, dir)
    local d = directions[dir]
    local x, z = R.origin(id)
    local px, pz = x + 16 + d[1] * 16, z + 16 + d[2] * 16
    local outsideX, outsideZ = px + d[1] * 4, pz + d[2] * 4
    local neighbor = math.abs(outsideX) < R.half
        and math.abs(outsideZ) < R.half
        and data[R.tile(outsideX, outsideZ)]
    local key = id * 4 + dir
    if neighbor then
        if edges[key] then
            edges[key]:Destroy()
            edges[key] = nil
        end
    elseif not edges[key] then
        local index = if dir == 1 then 25 elseif dir == 2 then 32 elseif dir == 3 then 4 else 60
        local h = math.max(-4, data[id]:byte(index) - 64)
        edges[key] = veil(parent, px, h + 4, pz, key)
    end
end
function Frontier.update(parent, data, new)
    for _, t in new do
        local id = t[1]
        local x, z = R.origin(id)
        for j, d in directions do
            edge(parent, data, id, j)
            local px, pz = x + 16 + d[1] * 32, z + 16 + d[2] * 32
            if math.abs(px) < R.half and math.abs(pz) < R.half then
                local n = R.tile(px, pz)
                if data[n] then
                    edge(parent, data, n, if j % 2 == 0 then j - 1 else j + 1)
                end
            end
        end
    end
end
return Frontier
