-- Classic six-part rig. Movement is deterministic on the server. Only the root is
-- anchored, so Motor6Ds carry clothing, tools and equipment through the work cycle.
local A = require(script.Parent.Art)
local R = require(game.ReplicatedStorage.Shared.Rules)
local P = {}
local F, T, V, M = CFrame.new, CFrame.Angles, Vector3.new, Enum.Material
local function motor(p, q, name, axis)
    local j = Instance.new("Motor6D")
    j.Name = name
    j.Part0, j.Part1 = p, q
    j.C0 = p.CFrame:ToObjectSpace(axis)
    j.C1 = q.CFrame:ToObjectSpace(axis)
    j.Parent = p
    q.Anchored = false
    return { j, j.C0 }
end
local function pose(pair, angle)
    pair[1].C0 = pair[2] * angle
end
function P.make(u)
    local model = A.model(u.kind)
    local rus, scout = u.culture == 1, u.kind == "scout"
    local tint = R.colors[u.color]
    local skin = ({ "CE9268", "E3B485", "AB704C", "F0C395", "89563E" })[u.id % 5 + 1]
    local cloth = if scout then "3B504B" elseif rus then "CFC3A5" else "DFD3BC"
    if not scout then
        if u.culture == 3 then
            cloth = if u.id % 2 == 0 then "F4E6C7" else "C8B790"
        elseif u.culture == 4 then
            cloth = if u.id % 2 == 0 then "F0C79F" else "F6E0B3"
        elseif u.id % 3 == 0 then
            cloth = "C1AC8B"
        end
    end
    local brown, brass = "483123", "DCB85F"
    local function base(n, x, y, z, w, h, d, c, mat)
        return A.block(model, n, x, y, z, w, h, d, c, mat or M.Fabric)
    end
    local root = base("HumanoidRootPart", 0, 3, 0, 2, 2, 1, tint)
    root.Transparency = 1
    model.PrimaryPart = root
    local torso = base("Torso", 0, 3, 0, 2, 2, 1, if rus and not scout then cloth else tint)
    local head = base("Head", 0, 4.5, 0, 2, 1, 1, skin, M.SmoothPlastic)
    local mesh = Instance.new("SpecialMesh")
    mesh.MeshType = Enum.MeshType.Head
    mesh.Scale = V(1.22, 1.22, 1.22)
    mesh.Parent = head
    local r = { model = model, parts = {}, tools = {}, blend = 0, phase = u.id }
    r.body = motor(root, torso, "RootJoint", F(0, 3, 0))
    r.neck = motor(torso, head, "Neck", F(0, 4, 0))
    local function wear(p, n, x, y, z, w, h, d, c, mat, cf, shape)
        local part = A.block(model, n, x, y, z, w, h, d, c, mat or M.Fabric, cf, shape)
        local weld = Instance.new("WeldConstraint")
        weld.Part0, weld.Part1 = p, part
        weld.Parent = part
        part.Massless = true
        part.Anchored = false
        return part
    end
    for _, s in { -1, 1 } do
        local side = if s == 1 then "Right" else "Left"
        local arm = base(side .. " Arm", s * 1.5, 3, 0, 1, 2, 1, cloth)
        local leg = base(side .. " Leg", s * 0.5, 1, 0, 1, 2, 1, if rus then "504138" else "434852")
        r.parts[side .. "Arm"] = motor(torso, arm, side .. " Shoulder", F(s * 1.5, 3.62, 0))
        r.parts[side .. "Leg"] = motor(torso, leg, side .. " Hip", F(s * 0.5, 2, 0))
        wear(arm, "Hand", s * 1.5, 2.22, 0, 1.01, 0.47, 1.01, skin, M.SmoothPlastic)
        wear(arm, "Cuff", s * 1.5, 2.57, 0, 1.045, 0.21, 1.045, tint)
        wear(leg, "Boot", s * 0.5, 0.39, -0.06, 1.01, 0.79, 1.14, brown, M.Leather)
        wear(head, "Eye", s * 0.22, 4.55, -0.59, 0.096, 0.14, 0.075, "251F1A", M.SmoothPlastic)
    end
    wear(torso, "Sash", 0, 2.45, 0, 2.06, 0.35, 1.06, if rus then tint else brown, M.Leather)
    wear(torso, "Buckle", 0, 2.44, -0.57, 0.4, 0.28, 0.1, brass, M.Metal)
    wear(torso, "Collar", 0, 3.92, 0, 1.32, 0.23, 1.09, tint)
    wear(torso, "Bandolier", 0, 3.14, -0.54, 0.24, 2.28, 0.095, brown, M.Leather, T(0, 0, -0.72))
    wear(head, "Hair", 0, 4.68, 0.33, 1.18, 0.88, 0.78, if u.id % 2 == 1 then "503828" else "865537")
    local turn = T(0, 0, math.pi / 2)
    if u.culture == 3 then
        wear(head, "Linho", 0, 5.06, 0, 1.73, 0.91, 1.72, "F2E3C1", M.Fabric, nil, Enum.PartType.Ball)
        wear(head, "Faixa", 0, 5.08, 0, 0.23, 1.81, 1.81, tint, M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Véu", 0.45, 4.39, 0.67, 0.88, 1.67, 0.18, "E2CEAA", M.Fabric, T(0, 0, 0.12))
        wear(torso, "Cinto", 0, 2.33, 0, 2.14, 0.26, 1.16, "B2392F")
    elseif u.culture == 4 then
        wear(head, "Palha", 0, 5, 0, 0.19, 2.6, 2.6, "D6AB6A", M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Copa", 0, 5.27, 0, 0.65, 1.48, 1.48, "E3BC79", M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Fita", 0, 5.18, 0, 0.18, 1.55, 1.55, tint, M.Fabric, turn, Enum.PartType.Cylinder)
        wear(torso, "Poncho", 0, 3.66, 0, 2.68, 0.59, 1.31, if scout then tint else "A54631")
        wear(torso, "Bordado", 0, 3.45, 0, 2.72, 0.11, 1.34, brass)
    elseif rus then
        wear(head, "Cap", 0, 5.14, 0, 0.69, 1.42, 1.42, tint, M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Fur band", 0, 4.97, 0, 0.37, 1.58, 1.58, "443D36", M.Fabric, turn, Enum.PartType.Cylinder)
    else
        local hat = if scout then "373C38" else "BC9053"
        wear(head, "Brim", 0, 4.98, 0, 0.12, 2.02, 2.02, hat, M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Felt", 0, 5.23, 0, 0.48, 1.36, 1.36, hat, M.Fabric, turn, Enum.PartType.Cylinder)
        wear(head, "Ribbon", 0, 5.1, 0, 0.16, 1.39, 1.39, tint, M.Fabric, turn, Enum.PartType.Cylinder)
    end
    r.bag = wear(torso, "Satchel", 0, 3, 0.83, 1.42, 1.56, 0.69, "846342", M.Leather)
    if scout then
        wear(torso, "Bedroll", 0, 3.91, 0.87, 1.95, 0.61, 0.61, "CFB67A", M.Fabric, nil, Enum.PartType.Cylinder)
        wear(
            model["Right Arm"],
            "Spyglass",
            1.5,
            2.37,
            -0.76,
            1.47,
            0.35,
            0.35,
            brass,
            M.Metal,
            T(0, math.pi / 2, 0),
            Enum.PartType.Cylinder
        )
    else
        r.handle = wear(model["Right Arm"], "Handle", 1.5, 2.4, -1.04, 0.18, 0.18, 2.58, "86613B", M.Wood)
        for job, values in
            {
                tree = { 0.42, 1, 0.6 },
                rock = { 0.21, 1.6, 0.25 },
                build = { 0.51, 0.89, 0.48 },
                farm = {
                    0.98,
                    0.63,
                    0.15,
                },
            }
        do
            local w, h, d = table.unpack(values)
            local tool = wear(model["Right Arm"], job, 1.5, 2.46, -2.12, w, h, d, "A7A59C", M.Metal)
            tool.Transparency = 1
            r.tools[job] = tool
        end
    end
    if scout then
        wear(torso, "Mantle", 0, 3.58, 0.59, 2.32, 0.82, 0.24, tint, M.Fabric)
        wear(head, "Cockade", -0.55, 5.42, -0.13, 0.31, 1.16, 0.32, "EDCA75", M.Fabric, T(0, 0, 0.37))
        wear(torso, "Compass", 0.53, 3.47, -0.65, 0.34, 0.34, 0.15, brass, M.Metal)
    else
        wear(torso, "Apron", 0, 2.94, -0.55, 1.24, 1.18, 0.1, if rus then "805539" else "956E4E", M.Leather)
        wear(torso, "Pocket", -0.14, 2.84, -0.62, 0.72, 0.42, 0.07, "63402D", M.Leather)
    end
    if not scout then
        r.loads = {
            tree = {
                wear(
                    torso,
                    "Lenha",
                    0,
                    2.91,
                    -1.22,
                    3.35,
                    0.74,
                    0.74,
                    "74482A",
                    M.Wood,
                    nil,
                    Enum.PartType.Cylinder
                ),
                wear(
                    torso,
                    "Lenha",
                    0,
                    3.52,
                    -1.12,
                    3.16,
                    0.65,
                    0.65,
                    "BC8553",
                    M.Wood,
                    nil,
                    Enum.PartType.Cylinder
                ),
            },
            rock = {
                wear(torso, "Caixote", 0, 2.86, -1.18, 2.55, 0.77, 1.09, "946139", M.WoodPlanks),
                wear(torso, "Pedra", -0.54, 3.35, -1.21, 1.05, 0.86, 0.88, "898881", M.Rock, T(0, 0.2, 0.36)),
                wear(torso, "Pedra", 0.5, 3.34, -1.18, 0.85, 0.74, 0.77, "BCB8A6", M.Rock, T(0, -0.23, -0.21)),
            },
            farm = {
                wear(
                    torso,
                    "Feixe",
                    0,
                    3.15,
                    -1.31,
                    2.98,
                    1.14,
                    1.13,
                    "E1B94C",
                    M.Grass,
                    nil,
                    Enum.PartType.Cylinder
                ),
                wear(
                    torso,
                    "Cordão",
                    0,
                    3.15,
                    -1.31,
                    0.37,
                    1.2,
                    1.2,
                    brown,
                    M.Fabric,
                    nil,
                    Enum.PartType.Cylinder
                ),
            },
        }
        r.shown = false
        r.idle = Instance.new("BillboardGui")
        r.idle.Size = UDim2.fromOffset(13, 16)
        r.idle.StudsOffsetWorldSpace = V(0, 1.9, 0)
        r.idle.AlwaysOnTop = true
        r.idle.Active = false
        r.idle.Enabled = false
        r.idle.MaxDistance = 235
        r.idle.Parent = head
        local symbol = Instance.new("TextLabel")
        symbol.BackgroundTransparency = 1
        symbol.Text = "!"
        symbol.Size = UDim2.fromScale(1, 1)
        symbol.TextSize = 14
        symbol.Font = Enum.Font.GothamBold
        symbol.TextColor3 = A.C("EFD083")
        symbol.TextStrokeTransparency = 0.26
        symbol.Parent = r.idle
    end
    model:ScaleTo(1.25)
    for _, pair in r.parts do
        pair[2] = pair[1].C0
    end
    r.body[2] = r.body[1].C0
    r.neck[2] = r.neck[1].C0
    local humanoid = Instance.new("Humanoid")
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    humanoid.EvaluateStateMachine = false
    humanoid.Parent = model
    r.dust = A.puff(root, "D9BC8C", 0)

    return r
end
function P.animate(r, u, t, point, yaw, action)
    action = action or u.action
    local working = r.tools[action] ~= nil
    local walk = math.sin(r.phase) * r.blend * 0.68
    local sway = math.cos(r.phase) * r.blend
    local pace = if action == "build" then 8 elseif action == "farm" then 4 else 5.7
    local strike = if working then (0.5 + 0.5 * math.sin(pace * t + u.id)) ^ 0.7 else 0
    local carrying = u.carry ~= nil and not working
    local bounce = 0.19 * r.blend * math.sin(r.phase) ^ 2
    if r.last ~= action then
        for job, tool in r.tools do
            tool.Transparency = if job == action then 0 else 1
        end
        if r.handle then
            r.handle.Transparency = if working then 0 else 1
        end
        r.last = action
    end
    if u.kind == "worker" and r.shown ~= (if carrying then u.carry else nil) then
        r.shown = if carrying then u.carry else nil
        r.bag.Transparency = 1
        for key, parts in r.loads do
            for _, part in parts do
                part.Transparency = if key == r.shown then 0 else 1
            end
        end
    end
    if working and strike < 0.12 and not r.low then
        r.dust:Emit(3)
    end
    r.low = strike < 0.12
    pose(
        r.body,
        T(
            if working then -0.42 * (1 - strike) elseif carrying then 0.08 else -0.11 * r.blend,
            if working then 0.25 * (strike - 0.5) else -walk * 0.14,
            sway * 0.042
        )
    )
    pose(r.parts.LeftLeg, T(walk, 0, 0))
    pose(r.parts.RightLeg, T(-walk, 0, 0))
    pose(r.parts.LeftArm, T(if working then 0.58 + strike elseif carrying then 1.31 else -walk, 0, 0))
    pose(r.parts.RightArm, T(if working then 1.95 * strike elseif carrying then 1.31 else walk, 0, 0))
    pose(r.neck, T(math.sin(t * 2 + u.id) * 0.04, 0, 0))
    r.model:PivotTo(F(point + V(0, 3.75 + bounce, 0)) * T(0, yaw, 0))
end
return P
