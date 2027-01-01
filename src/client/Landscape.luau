local R = require(game.ReplicatedStorage.Shared.Rules)
local A = require(script.Parent.Art)
local Nature = require(script.Parent.Nature)
local Frontier = require(script.Parent.Frontier)
local M, C, F, T, V = Enum.Material, A.C, CFrame.new, CFrame.Angles, Vector3.new
local land = workspace.Terrain
local L = { data = {}, seen = {}, nodes = {}, resources = {}, props = {}, colors = {} }
local scenery = Instance.new("Folder")
scenery.Name = "Vale dos Três Vaus"
scenery.Parent = workspace
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { land }
params.IgnoreWater = true
function L.height(x, z)
    local result = workspace:Raycast(V(x, 60, z), V(0, -100, 0), params)
    return result and result.Position.Y or 0
end
function L.pick(point)
    local ray = workspace.CurrentCamera:ScreenPointToRay(point.X, point.Y)
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 2600, params)
    if hit then
        return hit.Position
    end
    return ray.Origin - ray.Direction * ray.Origin.Y / math.min(ray.Direction.Y, -0.01)
end
function L.init()
    local sun = game:GetService("Lighting")
    sun.ClockTime = 15.2
    sun.Brightness = 2.72
    sun.GlobalShadows = true
    sun.ShadowSoftness = 0.36
    sun.Ambient = C("585970")
    sun.OutdoorAmbient = C("858F99")
    sun.EnvironmentDiffuseScale = 0.35
    sun.EnvironmentSpecularScale = 0.28
    local light = Instance.new("ColorCorrectionEffect")
    light.Contrast = 0.042
    light.Saturation = 0.045
    light.TintColor = C("FFF5E3")
    light.Parent = sun
    land.WaterColor = C("367883")
    land.WaterReflectance = 0.24
    land.WaterTransparency = 0.34
    land.WaterWaveSize = 0.12
    land.WaterWaveSpeed = 9
    for mat, hex in
        {
            [M.Grass] = "819C58",
            [M.Ground] = "AB8554",
            [M.LeafyGrass] = "627E42",
            [M.Sand] = "C7B58B",
            [M.Rock] = "85857D",
            [M.Slate] = "42534E",
            [M.Basalt] = "37444B",
        }
    do
        land:SetMaterialColor(mat, C(hex))
    end
    for x = -1, 1 do
        for z = -1, 1 do
            local p = A.block(
                scenery,
                "Terra incognita",
                x * 2048,
                -18,
                z * 2048,
                2048,
                2,
                2048,
                "152530",
                M.SmoothPlastic
            )
            p.CastShadow = false
        end
    end
end

local homeX, homeZ
local function paint(id)
    local data = L.data[id]
    local x, z = R.origin(id)
    local lit = L.seen[id]
    local maxY = 0
    for j = 1, 64 do
        maxY = math.max(maxY, data:byte(j) - 64)
    end
    local levels = math.ceil(maxY / 4) + 5
    local materials, occupancy = {}, {}
    for i = 1, 8 do
        local mats, occ = {}, {}
        materials[i], occupancy[i] = mats, occ
        for y = 1, levels do
            mats[y], occ[y] = {}, {}
        end
        for k = 1, 8 do
            local h = data:byte((k - 1) * 8 + i) - 64
            local noise = math.noise((x + i * 4) / 43, (z + k * 4) / 43, 0.48)
            local dx, dz = x + i * 4 - 2 - homeX, z + k * 4 - 2 - homeZ
            local grit = math.noise(dx / 15, dz / 15, 0.63)
            local trackA = math.abs(dz - math.sin(dx / 17) * 3 - 1.4 * grit)
            local trackB = math.abs(dx - math.sin(dz / 14) * 3.8 + grit * 1.3)
            local path = (trackA < 4.9 + noise * 2 and math.abs(dx) < 88)
                or (trackB < 4.7 + noise * 2 and math.abs(dz) < 89)
                or (dx * dx + dz * dz < (21 + noise * 3) ^ 2)
            local mat
            if not lit then
                mat = if h > 9 or h <= -4 then M.Basalt else M.Slate
            elseif path then
                if dx * dx + dz * dz < 17 ^ 2 then
                    mat = M.Cobblestone
                elseif grit > 0.26 then
                    mat = M.Pebble
                else
                    mat = M.Ground
                end
            elseif h > 11 then
                mat = if h > 32 then M.Snow else M.Rock
            elseif h <= -2 then
                mat = M.Sand
            elseif noise + grit * 0.34 > 0.21 then
                mat = M.LeafyGrass
            elseif noise < -0.41 then
                mat = M.Ground
            else
                mat = M.Grass
            end
            for y = 1, levels do
                local base = -16 + (y - 1) * 4
                local filled = math.clamp((h - base) / 4, 0, 1)
                if filled > 0 then
                    mats[y][k], occ[y][k] = mat, filled
                elseif base < -4 then
                    mats[y][k], occ[y][k] = if lit then M.Water else M.Basalt, 1
                else
                    mats[y][k], occ[y][k] = M.Air, 0
                end
            end
        end
    end
    land:WriteVoxels(Region3.new(V(x, -16, z), V(x + 32, levels * 4 - 16, z + 32)), 4, materials, occupancy)
    local center = data:byte(28) - 64
    L.colors[id] = C(if center <= -4 then "397B90" elseif center > 11 then "A59E8E" else "788C54")
end
local details = {}
local function removeDetail(t)
    if details[t] then
        details[t]:Destroy()
        details[t] = nil
    end
end
local function spawnResource(n)
    local model = Nature.make(n, L.height(n.x, n.z))
    model.Parent = scenery
    L.props[n.id] = model
end
local function forget(t)
    for _, node in L.resources[t] or {} do
        L.nodes[node.id] = nil
        if L.props[node.id] then
            L.props[node.id]:Destroy()
        end
        L.props[node.id] = nil
    end
    L.resources[t] = nil
end
-- Only animate a few crowns near the current camera. The tree bases do not move.
local windTime = 0
function L.breeze(dt, focus)
    windTime += dt
    if windTime < 0.1 then
        return
    end
    windTime = 0
    -- Upper bounds on new props per frame prevent a minimap jump from
    -- rebuilding distant meadows and forests in a single frame.
    local count = 0
    local budget = 8
    for tile in L.seen do
        local x, z = R.origin(tile)
        local distance = R.dist(focus.X, focus.Z, x + 16, z + 16)
        if distance > 210 ^ 2 then
            removeDetail(tile)
        elseif not details[tile] and distance < 160 ^ 2 and budget > 0 then
            details[tile] = Nature.scatter(tile, x, z, L.height, homeX, homeZ)
            details[tile].Parent = scenery
            budget -= 1
        end
    end
    local range = math.clamp(workspace.CurrentCamera.CFrame.Position.Y * 2.15, 225, 730)
    local t = os.clock()
    local remaining = 25
    for id, node in L.nodes do
        local d = R.dist(focus.X, focus.Z, node.x, node.z)
        if d > (range + 55) ^ 2 and L.props[id] then
            L.props[id]:Destroy()
            L.props[id] = nil
            node.crown = nil
        elseif d < range ^ 2 and not L.props[id] and remaining > 0 then
            spawnResource(node)
            remaining -= 1
        end
        if L.props[id] and count < 36 and node.kind == "tree" and d < 116 ^ 2 then
            local crown = node.crown
            if not crown then
                local model = L.props[id]
                crown = model:FindFirstChild("Crown")
                if not crown then
                    continue
                end
                node.crown = crown
                node.crownCF = crown.CFrame
            end
            crown.CFrame = node.crownCF * F(0.18 * math.sin(t * 1.65 + id), 0, 0.09 * math.sin(t + id))
            count += 1
        end
    end
end
local borders = {}
function L.update(s)
    homeX, homeZ = s.x, s.z
    for _, v in s.terrain do
        L.data[v[1]] = v[2]
    end
    Frontier.update(scenery, L.data, s.terrain)
    for _, id in s.lit do
        L.seen[id] = true
        paint(id)
    end
    for _, id in s.dim do
        L.seen[id] = nil
        removeDetail(id)
        forget(id)
        paint(id)
    end
    for _, v in s.nodes do
        local t, nodes = v[1], v[2]
        forget(t)
        L.resources[t] = nodes
        for _, n in nodes do
            L.nodes[n.id] = n
            if R.dist(n.x, n.z, homeX, homeZ) < 132 ^ 2 then
                spawnResource(n)
            end
        end
    end
    if not s.borders then
        return
    end
    for i, v in s.borders do
        local p = borders[i] or A.block(scenery, "Fronteira", 0, 0, 0, 0.8, 0.14, 10, "FFFFFF", M.Neon)
        p.Color = C(R.colors[v[4]])
        p.Transparency = 0.3
        p.CastShadow = false
        p.CFrame = F(v[1], 0.22, v[2]) * T(0, -v[3], 0)
        borders[i] = p
    end
    for j = #borders, #s.borders + 1, -1 do
        table.remove(borders):Destroy()
    end
end
return L
