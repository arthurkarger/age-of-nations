-- Every harvestable keeps its server id. Only its local appearance varies.
local A = require(script.Parent.Art)
local storage = game:GetService("ReplicatedStorage")
local dimensions = require(storage.Shared:WaitForChild("Woodland"))
local V, T, F, M = Vector3.new, CFrame.Angles, CFrame.new, Enum.Material
local Nature = {}
local templates = {}
local complete = false
local trees = { "oak", "elm", "poplar", "pine" }
local rocks = { "granite", "slate" }

-- The folder, MeshParts and SurfaceAppearances can arrive in different frames.
-- Keep rendering terrain and accepting orders while they replicate.
function Nature.ready()
    if complete then
        return true
    end
    local folder = storage:FindFirstChild("NatureMeshes")
    if not folder then
        return false
    end
    local parts = folder:GetChildren()
    if #parts ~= folder:GetAttribute("Count") then
        return false
    end
    for _, part in parts do
        if part:GetAttribute("HasSurface") and not part:FindFirstChildOfClass("SurfaceAppearance") then
            return false
        end
    end
    for _, part in parts do
        templates[part.Name] = part
    end
    complete = true
    return true
end

local function plant(model, key, base, k, detail)
    local template = templates[key]
    if not template then
        return
    end
    local dim = dimensions[key]
    local mesh = template:Clone()
    -- The bounding box centre differs from the root, especially for outcrops.
    mesh.Size = V(dim[1], dim[2], dim[3]) * k
    mesh.PivotOffset = CFrame.identity
    mesh.CFrame = base * F(dim[4] * k, dim[5] * k, dim[6] * k)
    mesh.CanQuery = not detail
    mesh.CastShadow = not detail
    if not mesh:GetAttribute("HasSurface") and mesh.TextureID == "" then
        local plain = {
            horse = "905134",
            horsefore = "75432D",
            horsehind = "75432D",
            stag = "B18252",
            staghind = "97643E",
            stagfore = "97643E",
            hare = "AF8658",
            bronze = "CD994C",
            wheel = "52402E",
            carriage = "7A4C38",
            granite = "9C998F",
            slate = "92989B",
        }
        mesh.Color = A.C(plain[key] or "627C49")
    end
    mesh.Parent = model
    return mesh
end

function Nature.part(model, key, k)
    if not Nature.ready() or not templates[key] then
        return nil
    end
    local part = plant(model, key, CFrame.identity, k, true)
    part.CastShadow = true
    return { mesh = part, rest = part.CFrame }
end

local function species(n, roll, biome)
    if n.kind == "rock" then
        return if roll < 0.56 then "granite" else "slate"
    end
    if biome == "taiga" and roll < 0.72 then
        return "pine"
    end
    if biome == "steppe" then
        return if roll < 0.58 then "elm" elseif roll < 0.85 then "poplar" else "oak"
    end
    local cool = math.noise(n.x / 128, n.z / 128, 0.57)
    if roll < math.clamp(0.2 + cool * 0.6, 0.07, 0.66) then
        return "pine"
    elseif roll > 0.86 then
        return "poplar"
    elseif roll > 0.59 then
        return "elm"
    end
    return "oak"
end

-- Small supply markers preserve selection even during an InsertService outage.
-- There is no second tree/stone model set.
local function supplyMarker(m, tree)
    if tree then
        for i = -1, 1 do
            local p = A.block(
                m,
                "Lenha",
                i * 1.22,
                0.61,
                0,
                4.9,
                1.26,
                1.26,
                "845533",
                M.Wood,
                T(0, math.pi / 2, 0),
                Enum.PartType.Cylinder
            )
            p.CanQuery = true
        end
    else
        A.block(m, "Pedra", 0, 0.65, 0, 4.5, 1.65, 3.8, "A8A496", M.Slate, T(0.13, 0, -0.08)).CanQuery = true
    end
end

function Nature.make(n, y, biome)
    local model = A.model(n.kind)
    local rng = Random.new(n.id)
    local tree = n.kind == "tree"
    local key = species(n, rng:NextNumber(), biome)
    if not templates[key] then
        for _, other in (if tree then trees else rocks) do
            if templates[other] then
                key = other
                break
            end
        end
    end
    local root = F(n.x, y, n.z) * T(0, rng:NextNumber(0, math.pi * 2), 0)
    local sway
    if templates[key] then
        local k = if tree then rng:NextNumber(0.82, 1.05) else rng:NextNumber(0.94, 1.12)
        local part = plant(model, key, CFrame.identity, k, false)
        if tree and biome == "steppe" then
            part.Color = A.C("FFDC9C")
        elseif tree and biome == "taiga" then
            part.Color = A.C("E3F2FF")
        end
        if tree then
            sway = root
        end
    else
        supplyMarker(model, tree)
    end
    model:PivotTo(root)
    model:SetAttribute("Resource", n.id)
    return model, sway
end

-- Small, deterministic patches in the grass, with open paths and a clear plaza.
function Nature.scatter(id, ox, oz, height, originX, originZ, biome)
    local m = A.model("Sub-bosque")
    local rng = Random.new(73001 + id)
    for i = 1, 3 do
        local x, z = ox + rng:NextNumber(3, 29), oz + rng:NextNumber(3, 29)
        local dx, dz = x - originX, z - originZ
        if
            dx * dx + dz * dz < 24 ^ 2
            or (math.abs(dx) < 7 and math.abs(dz) < 90)
            or (math.abs(dz) < 7 and math.abs(dx) < 90)
        then
            continue
        end
        local y = height(x, z)
        if y < -3.5 or y > 11 then
            continue
        end
        local patch = math.noise(x / 34, z / 34, 0.72)
        local key
        if y < -1.2 then
            key = "reeds"
        elseif biome == "steppe" then
            key = if i == 1 and patch > 0.1 then "bloom" else "meadow"
        elseif biome == "taiga" and i == 1 then
            key = "fern"
        elseif i == 1 and patch > 0.19 then
            key = "heather"
        elseif i == 1 and patch < -0.11 then
            key = "fern"
        elseif i == 2 and patch > 0.03 then
            key = "bloom"
        else
            key = "meadow"
        end
        local angle = rng:NextNumber(0, math.pi * 2)
        plant(m, key, F(x, y, z) * T(0, angle, 0), rng:NextNumber(0.78, 1.17), true)
        if i == 1 and y >= -1.2 then
            local xx, zz = x + 2.15 * math.cos(angle), z + 2.15 * math.sin(angle)
            local yy = height(xx, zz)
            if math.abs(yy - y) < 0.85 then
                plant(m, "meadow", F(xx, yy, zz) * T(0, angle + 1.86, 0), 0.87, true)
            end
        end
    end
    return m
end
return Nature
