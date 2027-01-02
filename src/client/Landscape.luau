local R = require(game.ReplicatedStorage.Shared.Rules)
local A = require(script.Parent.Art)
local Nature = require(script.Parent.Nature)
local Wildlife = require(script.Parent.Wildlife)
local Frontier = require(script.Parent.Frontier)
local M, C, F, T, V = Enum.Material, A.C, CFrame.new, CFrame.Angles, Vector3.new
local land = workspace.Terrain
local L = { data = {}, biomes = {}, seen = {}, nodes = {}, resources = {}, props = {}, colors = {} }
local scenery = Instance.new("Folder")
scenery.Name = "Vale dos Três Vaus"
scenery.Parent = workspace
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { land }
params.IgnoreWater = true
local spans = {}
local function deck(x, z)
    return L.seen[R.tile(x, z)] and R.onBridge(x, z)
end
function L.height(x, z)
    if deck(x, z) then
        return 0.32
    end
    local result = workspace:Raycast(V(x, 60, z), V(0, -100, 0), params)
    return result and result.Position.Y or 0
end
function L.pick(point)
    local ray = workspace.CurrentCamera:ScreenPointToRay(point.X, point.Y)
    local bridge = ray.Origin + ray.Direction * ((0.32 - ray.Origin.Y) / math.min(ray.Direction.Y, -0.01))
    if deck(bridge.X, bridge.Z) then
        return bridge
    end
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 2600, params)
    if hit then
        return hit.Position
    end
    return ray.Origin - ray.Direction * ray.Origin.Y / math.min(ray.Direction.Y, -0.01)
end
-- Reveal individual bridge sections with the banks, never a whole distant crossing.
local function revealBridge(tile)
    local x, z = R.origin(tile)
    for _, b in R.bridges do
        local left = math.max(x, b.x - b.width / 2)
        local right = math.min(x + 32, b.x + b.width / 2)
        if b.z >= z and b.z < z + 32 and right > left then
            local section = A.model("Ponte")
            local w = right - left
            local cx = (right + left) / 2
            A.block(section, "Tabuleiro", cx, -0.4, b.z, w, 1.42, b.depth, "906642", M.WoodPlanks)
            for i = left + 2, right - 1, 4 do
                A.block(
                    section,
                    "Travessa",
                    i,
                    0.24,
                    b.z,
                    3.86,
                    0.18,
                    b.depth,
                    if i % 12 == 2 then "A47850" else "916543",
                    M.Wood
                )
            end
            for _, s in { -1, 1 } do
                local edge = b.z + s * 7.8
                A.block(section, "Guarda", cx, 2.21, edge, w, 0.45, 0.47, "68503A", M.Wood)
                for i = left + 4, right - 1, 8 do
                    A.block(section, "Estaca", i, 0.76, edge, 0.68, 3.68, 0.68, "5C422C")
                    if (i - b.x) % 16 == 4 then
                        A.block(section, "Pilar", i, -7, edge, 3.7, 13.5, 2.4, "79746C", M.Cobblestone)
                        A.block(section, "Coroa", i, -0.62, edge, 4.5, 1.28, 2.96, "938D7D", M.Slate)
                    end
                end
            end
            section.Parent = scenery
            spans[tile] = section
        end
    end
end
local function loop(file, speed)
    local sound = Instance.new("Sound")
    sound.SoundId = "rbxasset://sounds/" .. file
    sound.Volume = 0
    sound.PlaybackSpeed = speed
    sound.Looped = true
    sound.Parent = game:GetService("SoundService")
    sound:Play()
    return sound
end
local wind, water
function L.init()
    wind = loop("action_falling.mp3", 0.67)
    water = loop("action_swim.mp3", 0.63)
    local sun = game:GetService("Lighting")
    sun.ClockTime = 15.2
    sun.Brightness = 2.72
    sun.GlobalShadows = true
    sun.ShadowSoftness = 0.36
    sun.Ambient = C("585970")
    sun.OutdoorAmbient = C("858F99")
    sun.EnvironmentDiffuseScale = 0.35
    sun.EnvironmentSpecularScale = 0.20
    local light = Instance.new("ColorCorrectionEffect")
    light.Contrast = 0.025
    light.Saturation = 0.005
    light.TintColor = C("FFF5E3")
    light.Parent = sun
    land.WaterColor = C("367883")
    land.WaterReflectance = 0.24
    land.WaterTransparency = 0.34
    land.WaterWaveSize = 0.12
    land.WaterWaveSpeed = 9
    for mat, hex in
        {
            [M.Mud] = "685742",
            [M.Salt] = "D8CB9D",
            [M.Snow] = "DCE1D9",
            [M.Grass] = "829B60",
            [M.Ground] = "AB8554",
            [M.LeafyGrass] = "708B50",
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
            local p =
                A.block(scenery, "Terra incognita", x * 2048, -18, z * 2048, 2048, 2, 2048, "152530", M.SmoothPlastic)
            p.CastShadow = false
        end
    end
end

local homeX, homeZ
local function paint(id)
    local data = L.data[id]
    local x, z = R.origin(id)
    local lit = L.seen[id]
    local biome = L.biomes[id]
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
            local px, pz = x + i * 4 - 2, z + k * 4 - 2
            local sight = Frontier.cover(L.seen, px, pz) + noise * 0.08
            if Frontier.cover(L.data, px, pz) < 0.60 + grit * 0.08 then
                mat = M.Basalt
            elseif lit and sight < 0.61 then
                mat = M.Slate
            elseif not lit then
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
            elseif biome == "taiga" and noise + grit * 0.33 > -0.11 then
                mat = if h > 7 then M.Snow elseif grit < -0.32 then M.Mud else M.LeafyGrass
            elseif biome == "steppe" and noise + grit * 0.25 < 0.21 then
                mat = if grit < -0.37 then M.Sand elseif noise > -0.12 then M.Ground else M.Salt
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
    L.colors[id] = C(
        if center <= -4
            then "397B90"
            elseif center > 11 then "A59E8E"
            elseif biome == "taiga" then "477060"
            elseif biome == "steppe" then "B49C61"
            else "788C54"
    )
end
local details = {}
local function removeDetail(t)
    if details[t] then
        details[t]:Destroy()
        details[t] = nil
    end
end
local markerDeadline
local function spawnResource(n, ready)
    local model, root = Nature.make(n, L.height(n.x, n.z), L.biomes[R.tile(n.x, n.z)])
    local previous = L.props[n.id]
    if previous then
        previous:Destroy()
    end
    n.root = root
    n.pendingMesh = not ready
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
-- Tilt a few nearby trees around their planted roots.
local windTime = 0
function L.breeze(dt, focus)
    windTime += dt
    if windTime < 0.1 then
        Wildlife.draw(L)
        return
    end
    windTime = 0
    -- Upper bounds on new props per frame prevent a minimap jump from
    -- rebuilding distant meadows and forests in a single frame.
    local ready = Nature.ready()
    local count = 0
    local budget = 8
    local river = 0
    for tile in L.seen do
        local x, z = R.origin(tile)
        local distance = R.dist(focus.X, focus.Z, x + 16, z + 16)
        if distance < 116 ^ 2 and L.data[tile]:byte(28) < 60 then
            river = math.max(river, 1 - math.sqrt(distance) / 116)
        end
        if distance > 210 ^ 2 then
            removeDetail(tile)
        elseif ready and not details[tile] and distance < 160 ^ 2 and budget > 0 then
            details[tile] = Nature.scatter(tile, x, z, L.height, homeX, homeZ, L.biomes[tile])
            details[tile].Parent = scenery
            budget -= 1
        end
    end
    if ready then
        Wildlife.step(L, scenery, focus, homeX, homeZ)
    end
    Wildlife.draw(L)
    local range = math.clamp(workspace.CurrentCamera.CFrame.Position.Y * 2.15, 225, 730)
    local t = os.clock()
    if wind and water then
        wind.Volume = 0.026 + 0.009 * math.sin(t * 0.7)
        water.Volume += (river * 0.085 - water.Volume) * 0.2
    end
    local remaining = 25
    local canSpawn = ready or (markerDeadline and t >= markerDeadline)
    for id, node in L.nodes do
        local d = R.dist(focus.X, focus.Z, node.x, node.z)
        if d > (range + 55) ^ 2 and L.props[id] then
            L.props[id]:Destroy()
            L.props[id] = nil
            node.root = nil
        elseif canSpawn and d < range ^ 2 and remaining > 0 and (not L.props[id] or (ready and node.pendingMesh)) then
            spawnResource(node, ready)
            remaining -= 1
        end
        if node.root and L.props[id] and count < 36 and d < 116 ^ 2 then
            local phase = 1.45 * t + node.x * 0.044 + node.z * 0.031
            local tilt = T(0.005 * math.cos(phase), 0, 0.009 * math.sin(phase + id % 5 * 0.31))
            L.props[id]:PivotTo(node.root * tilt)
            count += 1
        end
    end
end
local borders = {}
function L.update(s)
    homeX, homeZ = s.x, s.z
    L.structures = s.buildings
    for _, v in s.terrain do
        L.data[v[1]] = v[2]
        L.biomes[v[1]] = v[3]
    end
    for _, id in s.lit do
        L.seen[id] = true
        revealBridge(id)
    end
    for _, id in s.dim do
        L.seen[id] = nil
        if spans[id] then
            spans[id]:Destroy()
            spans[id] = nil
        end
        removeDetail(id)
        forget(id)
    end
    local dirty = Frontier.update(scenery, L.data, L.seen, s.lit, s.dim)
    for id in dirty do
        paint(id)
    end
    local ready = Nature.ready()
    if #s.nodes > 0 and not markerDeadline then
        markerDeadline = os.clock() + 2
    end
    for _, v in s.nodes do
        local t, nodes = v[1], v[2]
        forget(t)
        L.resources[t] = nodes
        for _, n in nodes do
            L.nodes[n.id] = n
            if ready and R.dist(n.x, n.z, homeX, homeZ) < 132 ^ 2 then
                spawnResource(n, ready)
            end
        end
    end
    if not s.borders then
        return
    end
    for i, v in s.borders do
        local p = borders[i] or A.block(scenery, "Fronteira", 0, 0, 0, 1.13, 0.17, 10.2, "FFFFFF", M.Neon)
        p.Color = C(R.colors[v[4]])
        p.Transparency = 0.2
        p.CastShadow = false
        p.CFrame = F(v[1], math.max(-4, L.height(v[1], v[2])) + 0.24, v[2]) * T(0, -v[3], 0)
        borders[i] = p
    end
    for j = #borders, #s.borders + 1, -1 do
        table.remove(borders):Destroy()
    end
end
function L.reset()
    -- Only the client-created game board occupies Terrain in this place.
    land:Clear()
    for _, item in scenery:GetChildren() do
        if item.Name ~= "Terra incognita" then
            item:Destroy()
        end
    end
    for _, cache in { spans, details, borders, L.data, L.biomes, L.seen, L.nodes, L.resources, L.props, L.colors } do
        table.clear(cache)
    end
    Wildlife.draw(L)
    Frontier.reset()
    markerDeadline = nil
    L.structures = {}
    wind.Volume, water.Volume = 0, 0
end
return L
