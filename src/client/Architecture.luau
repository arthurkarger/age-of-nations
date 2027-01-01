local R = require(game.ReplicatedStorage.Shared.Rules)
local A = require(script.Parent.Art)
local Banner = require(script.Parent.Banner)
local B = {}
local M, V, F, T = Enum.Material, Vector3.new, CFrame.new, CFrame.Angles
local block = A.block
local beam, oak, brick, stone, gilt = "4E392B", "926744", "8F4833", "9C9485", "E0B564"

-- Pitched roofs with separate courses, ridge caps, fascia and triangular gables.
local function roof(m, x, y, z, w, d, rise, slate, wall)
    local pitch = math.atan2(rise, d / 2)
    local slope = math.sqrt(rise ^ 2 + (d / 2) ^ 2)
    for _, s in { -1, 1 } do
        local tilt = T(s * pitch, 0, 0)
        local center = F(x, y + rise / 2, z + s * d / 4) * tilt
        A.part(
            m,
            "Eave",
            V(w, 0.82, slope + 0.6),
            center,
            slate,
            if slate == "395E5C" then M.RoofShingles else M.ClayRoofTiles
        )
        for j = -2, 2 do
            A.part(
                m,
                "Course",
                V(w + 0.14, 0.18, 0.2),
                center * F(0, 0.44, j * slope / 5),
                A.C(slate):Lerp(A.C("24191A"), 0.24),
                M.Slate
            )
        end
        for _, endSide in { -1, 1 } do
            A.part(m, "Fascia", V(0.32, 1, slope + 0.65), center * F(endSide * w / 2, 0, 0), beam)
        end
        block(
            m,
            "Gable",
            x,
            y + rise / 2 - 0.24,
            z + s * (d - 1.5) / 4,
            w - 1.55,
            rise - 0.15,
            (d - 1.5) / 2,
            wall,
            M.WoodPlanks,
            T(0, if s == 1 then math.pi else 0, 0),
            "wedge"
        )
    end
    block(m, "Ridge", x, y + rise + 0.32, z, w + 0.7, 0.75, 0.8, slate, M.Slate)
end
local function room(m, x, y, z, w, h, d, rus, slate, door, open)
    local wall = if rus then "AB7950" else "E0CDA3"
    if not open then
        block(m, "Facade", x, y + h / 2, z, w, h, d, wall, if rus then M.WoodPlanks else M.Plaster)
    end
    for _, s in { -1, 1 } do
        for _, r in { -1, 1 } do
            block(m, "Corner", x + s * (w / 2 - 0.23), y + h / 2, z + r * (d / 2 - 0.18), 0.72, h, 0.68, beam)
        end
        block(m, "Cornice", x, y + h - 0.44, z + s * d / 2, w + 0.55, 0.6, 0.52, beam)
        if not open then
            for _, f in { -0.29, 0.29 } do
                local wx, wz = x + w * f, z + s * (d / 2 + 0.04)
                block(m, "Shutters", wx, y + h * 0.55, wz, 2.84, 2.66, 0.24, if rus then "416559" else beam)
                block(m, "Window", wx, y + h * 0.55, wz + s * 0.15, 1.72, 2.34, 0.15, "475459", M.Glass)
                block(m, "Mullion", wx, y + h * 0.55, wz + s * 0.26, 0.12, 2.45, 0.12, "DDC596")
                block(m, "Sill", wx, y + h * 0.55 - 1.31, wz + s * 0.24, 3.1, 0.26, 0.54, oak)
            end
        end
    end
    if door then
        block(m, "Frame", x, y + 2.7, z + d / 2 + 0.05, 3.8, 5.4, 0.48, beam)
        block(m, "Entry", x, y + 2.51, z + d / 2 + 0.34, 3, 5, 0.2, oak, M.WoodPlanks)
        block(m, "Knocker", x + 1, y + 2.6, z + d / 2 + 0.49, 0.25, 0.32, 0.16, gilt, M.Metal)
        for i = 1, 3 do
            block(
                m,
                "Stairs",
                x,
                y - 0.18 - i * 0.14,
                z + d / 2 + 0.5 + i * 0.61,
                5.4,
                0.63,
                0.85,
                stone,
                M.Cobblestone
            )
        end
    end
    roof(m, x, y + h, z, w + 1.7, d + 1.7, if rus then d * 0.43 else d * 0.31, slate, wall)
end
local function chimney(m, x, y, z)
    block(m, "Flue", x, y - 2.6, z, 1.6, 5.2, 1.75, brick, M.Brick)
    local p = block(m, "Chimney", x, y, z, 2, 0.58, 2, stone, M.Cobblestone)
    A.puff(p, "E2D4BC", 1.7)
end
local function tower(m, rus, slate, flag)
    local y = if rus then 22 else 20
    block(m, "Belfry", 0, 14, 0, 7, 10, 7, if rus then oak else "DBCBAC", if rus then M.WoodPlanks else M.Brick)
    block(m, "Balcony", 0, 18.9, 0, 8.4, 0.75, 8.4, beam)
    for i = 0, 3 do
        local cf = T(0, i * math.pi / 2, 0)
        A.part(m, "Pillar", V(0.65, 4.6, 0.65), cf * F(3.25, 20.8, 3.25), oak)
        local face = cf * F(0, 16, 3.56)
        A.part(
            m,
            "Clock",
            V(0.34, 3.62, 3.62),
            face * T(0, math.pi / 2, 0),
            "EBDAAA",
            M.Marble,
            Enum.PartType.Cylinder
        )
        A.part(m, "Hours", V(0.19, 1.3, 0.19), face * F(0, 0.55, 0.21), beam)
        A.part(m, "Minutes", V(1.34, 0.17, 0.16), face * F(0.52, 0, 0.21) * T(0, 0, 0.36), beam)
    end
    A.post(m, "Bell", 0, 21, 0, 2, 2, gilt, M.Metal)
    if rus then
        for j = 0, 5 do
            A.post(m, "Spire", 0, 23 + j * 0.86, 0, 10 - j * 1.52, 1.18, slate, M.Slate)
        end
        A.round(m, "Finial", 0, 28.2, 0, 1.8, 2, 1.8, gilt, M.Metal)
    else
        roof(m, 0, 23, 0, 9.3, 9.3, 3.5, slate, "DDC69E")
    end
    A.post(m, "Mast", 0, y + 7.5, 0, 0.28, 10, beam)
    local cloth = block(m, "Standard", 3.05, y + 10.3, 0, 6.1, 3.82, 0.1, R.colors[flag[1]], M.Fabric)
    Banner.hoist(cloth, flag)
    A.round(m, "Mast cap", 0, y + 12.66, 0, 0.78, 0.88, 0.78, gilt, M.Metal)
end
-- Raised dormers and projecting balconies keep their silhouettes at an RTS zoom.
local function dormer(m, x, y, z, rus, slate)
    local wall = if rus then "AF794E" else "DABC89"
    block(m, "Dormer", x, y, z, 3.55, 2.73, 2.78, wall, M.WoodPlanks)
    block(m, "Attic", x, y, z + 1.41, 2.47, 1.79, 0.2, "344750", M.Glass)
    block(m, "Crossbar", x, y, z + 1.54, 0.18, 1.92, 0.14, "E5CF95")
    block(m, "Sill", x, y - 1, z + 1.49, 3.36, 0.25, 0.53, beam)
    for _, sign in { -1, 1 } do
        block(
            m,
            "Dormer cap",
            x + sign * 1.04,
            y + 1.88,
            z,
            2.6,
            0.42,
            3.62,
            slate,
            if rus then M.RoofShingles else M.ClayRoofTiles,
            T(0, 0, -sign * 0.58)
        )
        block(
            m,
            "Pediment",
            x + sign * 0.84,
            y + 1.74,
            z,
            2.75,
            1.23,
            1.69,
            wall,
            M.Wood,
            T(0, -sign * math.pi / 2, 0),
            "wedge"
        )
    end
end

local function cask(m, x, z)
    A.post(m, "Staves", x, 2.11, z, 1.92, 2.48, "935E35", M.WoodPlanks)
    A.post(m, "Lid", x, 3.39, z, 1.78, 0.1, "BF9255", M.WoodPlanks)
    for _, y in { 1.33, 2.95 } do
        A.post(m, "Iron band", x, y, z, 1.99, 0.21, "4F4940", M.Metal)
    end
end
local function cart(m, x, z)
    block(m, "Cart bed", x, 2.32, z, 4.8, 0.45, 2.4, oak, M.WoodPlanks)
    for _, s in { -1, 1 } do
        block(m, "Cart rail", x, 2.99, z + s * 1.14, 4.8, 1.04, 0.23, oak, M.WoodPlanks)
        block(m, "Shaft", x + 3.15, 1.79, z + s * 0.77, 3.32, 0.23, 0.21, beam, M.Wood, T(0, 0, -0.32))
        block(
            m,
            "Wheel",
            x - 0.49,
            1.97,
            z + s * 1.46,
            0.29,
            2.34,
            2.34,
            beam,
            M.Wood,
            T(0, math.pi / 2, 0),
            Enum.PartType.Cylinder
        )
        block(
            m,
            "Axle",
            x - 0.49,
            1.97,
            z + s * 1.66,
            0.34,
            0.64,
            0.64,
            "B68B57",
            M.Wood,
            T(0, math.pi / 2, 0),
            Enum.PartType.Cylinder
        )
        A.round(m, "Sack", x + s * 0.96, 3.28, z, 2.23, 2.06, 1.99, "CFB887", M.Fabric)
    end
end
local function market(m, rus, slate, flag)
    local accent = R.colors[flag[1]]
    for _, s in { -1, 1 } do
        local center = 9.15 * s
        dormer(m, center, if rus then 14.73 else 13.82, 3.72, rus, slate)
        block(m, "Balustrade", center, 4.31, 7.21, 5.4, 0.51, 1.59, beam)
        for j = -2, 2 do
            block(m, "Baluster", center + j * 1.15, 5.23, 7.91, 0.27, 1.53, 0.24, oak)
        end
        block(m, "Rail", center, 6.06, 7.91, 5.32, 0.23, 0.31, oak)
        block(m, "Corner light", s * 3.7, 5.68, 10.25, 0.78, 1.16, 0.81, "FFD088", M.Neon)
        block(m, "Iron hood", s * 3.7, 6.36, 10.25, 1, 0.22, 1, beam, M.Metal)
    end
    cart(m, -10.6, 9.44)
    cask(m, 7, 9.85)
    cask(m, 9.23, 9.52)
    block(m, "Counter", 12, 1.76, 9.21, 3.6, 1.81, 2.4, oak, M.WoodPlanks)
    for i = 1, 7 do
        block(
            m,
            "Awning",
            6 + i * 1.05,
            4.72,
            9.54,
            1.06,
            0.2,
            3.48,
            if i % 2 == 1 then accent else "EDDCB5",
            M.Fabric,
            T(0.21, 0, 0)
        )
    end
    for _, x in { 6.8, 13.5 } do
        block(m, "Rod", x, 2.45, 10.94, 0.2, 4.3, 0.23, beam)
    end
end

local function crops(m, rus, slate)
    block(m, "Furrows", 0, 0.14, 0, 31, 0.4, 23, "705339", M.Ground)
    for j = 1, 11 do
        local x = -15 + j * 2.52
        local d = if j <= 4 then 9 else 19
        local z = if j <= 4 then 5 else 0
        local h = 1 + 0.28 * math.sin(j * 12)
        block(m, "Barley", x, h / 2 + 0.28, z, 1.88, h, d, "A5964E", M.Grass)
        block(m, "Grain", x, h + 0.33, z, 1.87, 0.28, d, "DAB657", M.LeafyGrass)
    end
    for _, s in { -1, 1 } do
        for j = -2, 2 do
            block(m, "Fence", 7 * j, 1.2, 10.8 * s, 0.42, 2.4, 0.5, oak)
        end
        for j = 1, 2 do
            block(m, "Rail", 0, 0.86 * j, 10.8 * s, 29, 0.29, 0.25, oak)
        end
    end
    for _, z in { -8.8, 8.8 } do
        A.block(
            m,
            "Bale",
            11,
            1.53,
            z,
            3.45,
            2.55,
            2.55,
            "E6B961",
            M.Grass,
            T(0, 0.24, 0),
            Enum.PartType.Cylinder
        )
    end
    room(m, -9, 0.4, -5.5, 9, 5, 8, rus, slate, false, true)
    for i = 1, 3 do
        A.post(m, "Sheaf", -13 + i * 2.1, 1.7, -4, 1.94, 2.68, "D3AD58", M.Grass)
    end
end
function B.make(b)
    local m = A.model(b.kind)
    local rus = b.culture == 1
    local slate = if rus then "395E5C" else "A45239"
    local w, d = R.dimension(b.kind, 0)
    if b.kind == "farm" then
        crops(m, rus, slate)
    else
        block(m, "Footing", 0, 0.05, 0, w - 1.8, 1.56, d - 1.8, stone, M.Cobblestone)
        if b.kind == "hall" then
            room(m, 0, 0.85, -1, 26, 10, 15, rus, slate, true)
            room(m, 0, 0.86, 7.3, 10, 6.6, 5.2, rus, slate, false, true)
            for _, s in { -1, 1 } do
                block(m, "Drape", s * 5.1, 5.3, 10.2, 1.42, 4.6, 0.15, R.colors[b.flag[1]], M.Fabric)
                block(m, "Fringe", s * 5.1, 3, 10.22, 1.48, 0.34, 0.21, gilt, M.Fabric)
            end
            chimney(m, -9, 17, -3)
            tower(m, rus, slate, b.flag)
            market(m, rus, slate, b.flag)
        elseif b.kind == "home" then
            room(m, 0, 0.85, -1, 12.6, 6.7, 10, rus, slate, true)
            chimney(m, 3.7, 13.4, -3)
            dormer(m, -1.8, if rus then 9.92 else 9.32, 2, rus, slate)
            block(m, "Shrub box", 4.05, 1.32, 5.29, 3.75, 0.93, 1.31, oak, M.WoodPlanks)
            for i = 1, 4 do
                A.round(m, "Hedge", 1.9 + i * 0.85, 2.15, 5.2, 1.33, 1.42, 1.24, "647139", M.LeafyGrass)
            end
            A.post(m, "Cask", -4.4, 2, 5.4, 2, 2.4, oak, M.WoodPlanks)
            A.post(m, "Hoop", -4.4, 2.6, 5.4, 2.06, 0.24, "49463F", M.Metal)
        else
            room(m, -3, 0.8, -0.7, 14.5, 6.5, 10, rus, slate, false, true)
            for i = 0, 5 do
                block(
                    m,
                    "Log",
                    7,
                    1.44 + 1.25 * math.floor(i / 3),
                    i % 3 * 1.5 - 3,
                    7,
                    1.4,
                    1.4,
                    oak,
                    M.Wood,
                    nil,
                    Enum.PartType.Cylinder
                )
            end
            cask(m, 7.45, 3.71)
            cask(m, 9.39, 4.72)
            for i = 0, 2 do
                local x = -7 + 3.7 * i
                block(m, "Crate", x, 2.38, 1, 3.4, 3.2, 3.1, "9D754F", M.WoodPlanks)
                block(m, "Brace", x, 2.38, 2.65, 0.41, 4.2, 0.32, beam, M.Wood, T(0, 0, 0.8))
            end
        end
    end
    return m
end
function B.stage(b, percent)
    local m = A.model("Obra")
    local w, d = R.dimension(b.kind, 0)
    block(m, "Foundation", 0, 0.1, 0, w - 1, 0.45, d - 1, "8C7D67", M.Cobblestone)
    local h = 1 + math.floor(percent / 20) * 1.6
    for _, s in { -1, 1 } do
        for j = -1, 1 do
            block(m, "Scaffold", j * (w / 2 - 1.2), h / 2 + 1, s * (d / 2 - 1.2), 0.65, h + 2, 0.65, oak)
        end
        block(m, "Wall", 0, h / 2, s * (d / 2 - 2), w - 4, h, 0.8, oak, M.WoodPlanks)
        block(m, "Planks", 0, h, s * (d / 2 - 1), w - 1, 0.34, 2, beam)
    end
    return m
end
return B
