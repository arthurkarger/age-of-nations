local R = require(game.ReplicatedStorage.Shared.Rules)
local A = require(script.Parent.Art)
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
    local ray = workspace.CurrentCamera:ViewportPointToRay(point.X, point.Y)
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 2600, params)
    if hit then
        return hit.Position
    end
    return ray.Origin - ray.Direction * ray.Origin.Y / math.min(ray.Direction.Y, -0.01)
end
function L.init()
    local sun = game:GetService("Lighting")
    sun.ClockTime = 14.65
    sun.Brightness = 2.45
    sun.GlobalShadows = true
    sun.ShadowSoftness = 0.45
    sun.Ambient = C("696677")
    sun.OutdoorAmbient = C("949BA1")
    sun.EnvironmentDiffuseScale = 0.35
    sun.EnvironmentSpecularScale = 0.28
    local light = Instance.new("ColorCorrectionEffect")
    light.Contrast = 0.065
    light.Saturation = -0.04
    light.TintColor = C("FFF5E3")
    light.Parent = sun
    land.WaterColor = C("367883")
    land.WaterReflectance = 0.24
    land.WaterTransparency = 0.34
    land.WaterWaveSize = 0.12
    land.WaterWaveSpeed = 9
    for mat, hex in
        {
            [M.Grass] = "839658",
            [M.Ground] = "AF9267",
            [M.LeafyGrass] = "647E48",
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
                "0D171F",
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
            local path = (math.abs(dz) < 4 + noise * 4 and math.abs(dx) < 78)
                or (math.abs(dx - math.sin(dz / 21) * 4) < 4.2 + noise * 3 and math.abs(dz) < 79)
                or (dx * dx + dz * dz < (21 + noise * 3) ^ 2)
            local mat
            if not lit then
                mat = if h > 9 or h <= -4 then M.Basalt else M.Slate
            elseif path then
                mat = M.Ground
            elseif h > 11 then
                mat = if h > 32 then M.Snow else M.Rock
            elseif h <= -2 then
                mat = M.Sand
            elseif noise > 0.27 then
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
local function resource(n)
    local m = A.model(n.kind)
    local rand = Random.new(n.id)
    local h = rand:NextNumber(11, 18)
    if n.kind == "rock" then
        for j = 1, 5 do
            local scale = rand:NextNumber(2.3, 4.5)
            A.block(
                m,
                "Granite",
                rand:NextNumber(-2.4, 2.4),
                0.63,
                rand:NextNumber(-2, 2),
                scale,
                scale * 1.14,
                scale,
                if j % 2 == 0 then "847F76" else "9B9A90",
                M.Rock,
                T(rand:NextNumber(-0.42, 0.42), j, 0.3)
            )
        end
    else
        A.post(m, "Bark", 0, h * 0.32 - 0.4, 0, 1.24, h * 0.74, "61432D", M.Wood)
        local pine = rand:NextNumber() < 0.46
        if pine then
            for j = 1, 5 do
                local w = (6 - j) * 1.44 + 1.35
                A.round(
                    m,
                    "Fir",
                    0,
                    h * (0.25 + 0.137 * j),
                    0,
                    w,
                    h * 0.36,
                    w,
                    ({ "294233", "365739", "385E40", "466942", "56794A" })[j],
                    M.LeafyGrass
                )
            end
        else
            local leaf = ({ "758541", "638044", "4B743C", "7E873E" })[rand:NextInteger(1, 4)]
            for j = 1, 4 do
                local x, z = 2.25 * math.sin(j * 2.1), 2.25 * math.cos(j * 2.1)
                A.round(
                    m,
                    "Oak",
                    if j == 4 then 0 else x,
                    h * (if j == 4 then 0.86 else 0.65),
                    if j == 4 then 0 else z,
                    7.6,
                    6.9,
                    7.4,
                    if j == 4 then leaf else "4D6A38",
                    M.LeafyGrass
                )
            end
        end
        for j = 1, 2 do
            A.round(m, "Fern", math.cos(j * 3) * 2, 0.48, j - 1, 2.7, 1.94, 2.4, "64703A", M.LeafyGrass)
        end
    end
    m:PivotTo(F(n.x, L.height(n.x, n.z), n.z) * T(0, n.id % 13, 0))
    m.Parent = scenery
    return m
end
local function forget(t)
    for _, node in L.resources[t] or {} do
        L.nodes[node.id] = nil
        L.props[node.id]:Destroy()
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
    local count = 0
    local t = os.clock()
    for id, node in L.nodes do
        if node.kind == "tree" and R.dist(focus.X, focus.Z, node.x, node.z) < 116 ^ 2 then
            local crown = node.crown
            if not crown then
                local model = L.props[id]
                crown = model:FindFirstChild("Oak") or model:FindFirstChild("Fir")
                if not crown then
                    continue
                end
                node.crown = crown
                node.crownCF = crown.CFrame
            end
            crown.CFrame = node.crownCF * F(0.18 * math.sin(t * 1.65 + id), 0, 0.09 * math.sin(t + id))
            count += 1
            if count >= 36 then
                break
            end
        end
    end
end
local borders = {}
function L.update(s)
    homeX, homeZ = s.x, s.z
    for _, v in s.terrain do
        L.data[v[1]] = v[2]
    end
    for _, id in s.lit do
        L.seen[id] = true
        paint(id)
    end
    for _, id in s.dim do
        L.seen[id] = nil
        forget(id)
        paint(id)
    end
    for _, v in s.nodes do
        local t, nodes = v[1], v[2]
        forget(t)
        L.resources[t] = nodes
        for _, n in nodes do
            L.nodes[n.id] = n
            L.props[n.id] = resource(n)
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
