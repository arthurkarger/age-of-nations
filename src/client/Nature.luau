-- Deterministic island vegetation. Non-interactive detail stays below unit height.
local A = require(script.Parent.Art)
local models = require(script.Parent.BotanicalModels)
local Nature = {}
local templates = game:GetService("ReplicatedStorage"):WaitForChild("NatureMeshes", 12)
local V, T, F, M = Vector3.new, CFrame.Angles, CFrame.new, Enum.Material
-- The exporter stores each primitive relative to the model's ground plane.
local function plant(m, key, base, k, detail)
    local template = templates and templates:FindFirstChild(key)
    if template and template:IsA("MeshPart") then
        local piece = template:Clone()
        local heights = {oak=18, poplar=22, cedar=21, granite=6, reeds=4, heather=2.5, fern=2.5}
        local scale = heights[key] * k / math.max(piece.Size.Y, 0.01)
        piece.Size *= scale
        piece.PivotOffset = CFrame.identity
        piece.CFrame = base * F(0, piece.Size.Y * 0.5, 0)
        piece.CastShadow = not detail
        piece.Parent = m
        return
    end
    for _, v in models[key] do
        local shape = if v[2] == "wedge" then "wedge" else Enum.PartType[v[2]]
        local localCF = F(v[8] * k, v[9] * k, v[10] * k, table.unpack(v, 11, 19))
        local piece = A.part(m, v[1], V(v[5] * k, v[6] * k, v[7] * k), base * localCF, v[4], M[v[3]], shape)
        piece.CastShadow = not detail
    end
end
local function limb(m, from, to, w)
    local mid = (from + to) * 0.5
    A.part(m, "Branch", V(w, w, (to - from).Magnitude), CFrame.lookAt(mid, to), "644330", M.Wood)
end
local function fir(m, rng, h)
    -- Interleaved whorls of sloping boughs with exposed trunk under the canopy.
    local palette = if rng:NextNumber() < 0.5
        then { "254137", "305947", "457359", "698861" }
        else { "263F31", "3C5635", "536F43", "748B4F" }
    for level = 1, 4 do
        local r = h * (0.334 - level * 0.052)
        local height = h * (if level == 4 then 0.28 else 0.315)
        local y = h * (0.15 + level * 0.145) + height / 2
        for j = 1, 4 do
            local angle = j * math.pi / 2 + level * 0.57
            local cf = T(0, angle, 0) * F(0, y + rng:NextNumber(-0.38, 0.38), -r * 0.45)
            A.part(
                m,
                if level == 4 and j == 1 then "Crown" else "Needles",
                V(r * rng:NextNumber(1.13, 1.5), height, r * 1.21),
                cf,
                palette[level],
                M.LeafyGrass,
                "wedge"
            )
        end
    end
end
local function broadleaf(m, rng, h, birch)
    local tones = if birch then { "7D8F43", "9B9F45", "B0AB56" } else { "435F38", "5B7A40", "819747" }
    local count = if birch then 4 else 5
    for j = 1, count do
        local theta = 2 * math.pi * j / count + rng:NextNumber(-0.41, 0.41)
        local r = h * rng:NextNumber(0.13, 0.225) * (if birch then 0.76 else 1)
        local x, z = math.cos(theta) * r, math.sin(theta) * r
        local y = rng:NextNumber(0.51, 0.78) * h
        limb(m, V(0, 0.29 * h, 0), V(x, y, z), 0.54)
        local width = h * rng:NextNumber(0.32, 0.47)
        A.block(
            m,
            "Leaves",
            x,
            y,
            z,
            width,
            width * (if birch then 1.24 else 0.8),
            width * 0.91,
            tones[if y < h * 0.64 then 1 else 2],
            M.LeafyGrass,
            T(0.29, theta, 0.32),
            Enum.PartType.Ball
        )
        if j % 2 == 0 then
            A.block(
                m,
                "Leaf tips",
                x * 1.15,
                y + width * 0.23,
                z * 1.13,
                width * 0.76,
                width * 0.57,
                width * 0.68,
                tones[3],
                M.LeafyGrass,
                T(-0.18, theta, -0.22),
                Enum.PartType.Ball
            )
        end
    end
    A.block(
        m,
        "Crown",
        0.37,
        h * 0.82,
        0,
        h * 0.49,
        h * 0.39,
        h * 0.46,
        tones[3],
        M.LeafyGrass,
        T(0.09, 0.67, 0.16),
        Enum.PartType.Ball
    )
end
function Nature.make(n, y)
    local m = A.model(n.kind)
    local rng = Random.new(n.id)
    local seed = rng:NextInteger(1, 10)
    if n.kind == "rock" and seed <= 8 then
        plant(m, "granite", CFrame.identity, rng:NextNumber(0.83, 1.2))
    elseif n.kind == "tree" and seed <= 8 then
        local biome = math.noise(n.x / 136, n.z / 136, 0.57)
        local key = if biome > 0.25 or seed == 2 then "cedar" elseif seed % 3 == 0 then "poplar" else "oak"
        plant(m, key, CFrame.identity, rng:NextNumber(0.75, 1.18))
    elseif n.kind == "rock" then
        for j = 1, 6 do
            local r = rng:NextNumber(2, 4.8)
            local kind = if j % 3 == 0 then "wedge" else nil
            A.block(
                m,
                "Granite",
                rng:NextNumber(-2.5, 2.5),
                0.57,
                rng:NextNumber(-2.6, 2.6),
                r * 0.93,
                r * 1.18,
                r,
                ({ "948D7D", "B2B1A6", "847F79" })[j % 3 + 1],
                M.Rock,
                T(rng:NextNumber(-0.5, 0.5), j, 0.31),
                kind
            )
        end
    else
        local species = rng:NextInteger(1, 5)
        local h = rng:NextNumber(13.8, 20.5)
        A.post(
            m,
            "Bark",
            0,
            h * 0.34 - 0.7,
            0,
            if species == 3 then 0.92 else 1.33,
            h * 0.77,
            if species == 3 then "C0BBA0" else "62442E",
            M.Wood
        )
        if species <= 2 then
            fir(m, rng, h)
        else
            broadleaf(m, rng, h, species == 3)
        end
        for j = 1, 3 do
            A.part(m, "Root", V(0.66, 1.54, 2), T(0, j * 2.094, 0) * F(0, 0.49, -1), "62442E", M.Wood, "wedge")
        end
    end
    m:PivotTo(F(n.x, y, n.z) * T(0, n.id % 13, 0))
    m:SetAttribute("Resource", n.id)
    for _, p in m:GetChildren() do
        if p:IsA("BasePart") then
            p.CanQuery = true
        end
    end
    return m
end

local function clump(m, x, y, z, rng)
    local color = "74904B"
    for i = 1, 4 do
        local h = rng:NextNumber(0.89, 1.72)
        local angle = rng:NextNumber(-0.6, 0.6)
        local stalk = A.block(
            m,
            "Meadow",
            x + 0.47 * i,
            y + h * 0.37,
            z + math.sin(i),
            0.28,
            h,
            0.65,
            color,
            M.Grass,
            T(angle, i * 1.75, angle),
            "wedge"
        )
        stalk.CastShadow = false
    end
end
function Nature.scatter(id, ox, oz, height, originX, originZ)
    local m = A.model("Sub-bosque")
    local rng = Random.new(73001 + id)
    for i = 1, 4 do
        local x, z = ox + rng:NextNumber(2, 30), oz + rng:NextNumber(2, 30)
        local dx, dz = x - originX, z - originZ
        if dx * dx + dz * dz < 23 ^ 2 then
            continue
        end
        local y = height(x, z)
        if y < -3.5 or y > 18 then
            continue
        end
        local cf = F(x, y, z) * T(0, rng:NextNumber(0, 6.28), 0)
        if y < -1.2 then
            plant(m, "reeds", cf, rng:NextNumber(0.76, 1.24), true)
        elseif y > 6 or math.abs(dx) < 5 or math.abs(dz) < 5 or rng:NextNumber() < 0.18 then
            for j = 1, 3 do
                local size = rng:NextNumber(0.45, 1.32)
                A.block(
                    m,
                    "Pebble",
                    x + j * 0.7,
                    y,
                    z + math.cos(j),
                    size,
                    size * 0.49,
                    size * 0.83,
                    if j == 1 then "97917B" else "B6A88B",
                    M.Pebble,
                    T(0, j, 0.25)
                )
            end
        elseif i == 1 and id % 3 ~= 0 then
            plant(m, if id % 3 == 1 then "fern" else "heather", cf, rng:NextNumber(0.73, 1.25), true)
        elseif i == 1 then
            for j = 1, 3 do
                A.round(
                    m,
                    "Shrub",
                    x + j - 1,
                    y + 0.43,
                    z + math.sin(3 * j),
                    rng:NextNumber(1.75, 3.25),
                    rng:NextNumber(1.5, 2.34),
                    2.35,
                    if j == 2 then "73833E" else "516931",
                    M.LeafyGrass
                )
            end
        else
            clump(m, x, y, z, rng)
            if i == 3 then
                for j = 1, 4 do
                    A.round(
                        m,
                        "Wildflowers",
                        x + 0.5 * j,
                        y + 0.87,
                        z + math.sin(j),
                        0.48,
                        0.31,
                        0.45,
                        if id % 3 == 1 then "FFDA85" else "EEE6C3",
                        M.SmoothPlastic
                    )
                end
            end
        end
    end
    return m
end
return Nature
