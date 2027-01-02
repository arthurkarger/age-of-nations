local Art = require(script.Parent.Art)
local R = require(game.ReplicatedStorage.Shared.Rules)
local debris = game:GetService("Debris")
local tweens = game:GetService("TweenService")
local FX = {}
local V, F, T, M = Vector3.new, CFrame.new, CFrame.Angles, Enum.Material
local flying = {}

-- Bar attached directly to the rig, never to the touch surface.
function FX.health(entry, u, own, selected)
    if not u.hp or (u.progress and u.progress < 100) then
        return
    end
    local ratio = u.hp / (R.jobs[u.kind] or R.houses[u.kind]).hp
    local visible = (not own and (not u.progress or u.kind == "barracks") and u.relation == "war")
        or selected
        or ratio < 1
    if visible and not entry.gauge then
        local part = entry.model.PrimaryPart or entry.model:FindFirstChildWhichIsA("BasePart")
        if not part then
            return
        end
        local gauge = Instance.new("BillboardGui")
        gauge.Active = false
        gauge.AlwaysOnTop = true
        gauge.MaxDistance = 430
        gauge.Size = UDim2.fromOffset(if u.progress then 54 else 28, 5)
        if u.progress then
            local h = if u.kind == "farm" then 7 elseif u.kind == "mill" then 22 else 19
            gauge.StudsOffsetWorldSpace =
                V(u.x - part.Position.X, (u.y or 0) + h - part.Position.Y, u.z - part.Position.Z)
        else
            gauge.StudsOffsetWorldSpace = V(0, 5.27, 0)
        end
        local back = Instance.new("Frame")
        back.Size = UDim2.fromScale(1, 1)
        back.BackgroundColor3 = Art.C("13202B")
        back.BorderSizePixel = 0
        back.Parent = gauge
        local line = Instance.new("Frame")
        line.Position = UDim2.fromOffset(1, 1)
        line.BackgroundColor3 = Art.C(if own then "98CF88" else "EC755C")
        line.BorderSizePixel = 0
        line.Parent = back
        gauge.Parent = part
        entry.gauge, entry.life = gauge, line
    end
    if entry.gauge then
        entry.gauge.Enabled = visible
        entry.life.Size = UDim2.new(ratio, -2 * ratio, 1, -2)
    end
end

local function puff(parent, position, heavy, hit)
    local core = Art.part(parent, "Estopim", V(0.3, 0.3, 0.3), F(position), "FFDB82", M.Neon, Enum.PartType.Ball)
    core.CastShadow = false
    local radius = if heavy then 3.4 else 1.38
    tweens:Create(core, TweenInfo.new(0.18), { Transparency = 1, Size = V(radius, radius, radius) }):Play()
    local smoke = Art.puff(core, if hit then "B39C7B" else "DAD5C9", 0)
    smoke.Lifetime = NumberRange.new(0.43, if heavy then 1.5 else 0.86)
    smoke.Speed = NumberRange.new(1.2, if heavy then 6.3 else 3.5)
    smoke.SpreadAngle = Vector2.new(52, 52)
    smoke.Size = NumberSequence.new(if heavy then 1.5 else 0.6, if heavy then 6.8 else 3.3)
    smoke:Emit(if heavy then 13 else 6)
    debris:AddItem(core, 1.7)
end
function FX.fire(parent, units, shot, height)
    local source = units[shot.source]
    if source then
        source.fired = os.clock()
    end
    local endY = height(shot.tx, shot.tz) + (if shot.drill then 0.3 elseif shot.siege then 5 else 2.7)
    local impact = V(shot.tx, endY, shot.tz)
    if shot.kind == "cavalry" then
        local arc = Art.part(parent, "Golpe", V(0.14, 0.23, 3.8), F(impact) * T(0.35, shot.id, 0), "F7EAC9", M.Neon)
        arc.CastShadow = false
        tweens:Create(arc, TweenInfo.new(0.17), { Transparency = 1, CFrame = arc.CFrame * T(0, 1.5, 0) }):Play()
        debris:AddItem(arc, 0.2)
        return
    end
    local heavy = shot.kind == "cannon"
    local origin = V(shot.x, height(shot.x, shot.z) + (if heavy then 3.35 else 4.78), shot.z)
    local muzzle = origin
    if R.dist(shot.x, shot.z, shot.tx, shot.tz) > 36 then
        local yaw = math.atan2(shot.x - shot.tx, shot.z - shot.tz)
        muzzle = (F(origin) * T(0, yaw, 0) * F(if heavy then 0 else 1, 0, if heavy then -4.56 else -5.8)).Position
    end
    puff(parent, muzzle, heavy, false)
    if #flying >= 70 then
        return
    end
    local part = Art.part(
        parent,
        "Projétil",
        if heavy then V(0.93, 0.93, 0.93) else V(0.12, 0.12, 2.38),
        F(muzzle),
        if heavy then "34343A" else "FFD587",
        if heavy then M.Metal else M.Neon,
        if heavy then Enum.PartType.Ball else nil
    )
    part.CastShadow = false
    table.insert(flying, { model = part, start = muzzle, goal = impact, t = 0, heavy = heavy })
end
function FX.draw(parent, dt)
    for i = #flying, 1, -1 do
        local s = flying[i]
        s.t = math.min(1, s.t + dt / (if s.heavy then 0.32 else 0.109))
        if s.t == 1 then
            s.model:Destroy()
            if s.heavy then
                puff(parent, s.goal, true, true)
            end
            table.remove(flying, i)
        else
            local pos = s.start:Lerp(s.goal, s.t)
            s.model.CFrame = if s.heavy then F(pos + V(0, 21 * s.t * (1 - s.t), 0)) else CFrame.lookAt(pos, s.goal)
        end
    end
end
function FX.siege(entry, b, height)
    local s = b.siege
    if not s then
        if entry.siege then
            entry.siege:Destroy()
            for _, piece in entry.ring do
                piece:Destroy()
            end
            entry.ring, entry.siege, entry.siegeFill, entry.siegeTitle = nil, nil, nil, nil
        end
        return
    end
    if not entry.siege then
        local part = entry.model.PrimaryPart or entry.model:FindFirstChildWhichIsA("BasePart")
        if not part then
            return
        end
        local board = Instance.new("BillboardGui")
        board.Active = false
        board.AlwaysOnTop = true
        board.MaxDistance = 690
        board.Size = UDim2.fromOffset(114, 26)
        board.StudsOffsetWorldSpace = V(
            b.x - part.Position.X,
            (b.y or 0) + (if b.kind == "hall" then 31 else 24) - part.Position.Y,
            b.z - part.Position.Z
        )
        local title = Instance.new("TextLabel")
        title.BackgroundColor3 = Art.C("11232F")
        title.BorderSizePixel = 0
        title.Size = UDim2.fromScale(1, 1)
        title.Font = Enum.Font.GothamBold
        title.TextSize = 12
        title.TextColor3 = Art.C("FFE5B2")
        title.Parent = board
        local fill = Instance.new("Frame")
        fill.BorderSizePixel = 0
        fill.Position = UDim2.new(0, 0, 1, -4)
        fill.Parent = title
        board.Parent = part
        entry.siege, entry.siegeTitle, entry.siegeFill = board, title, fill
        local radius = R.capture[b.kind].radius
        entry.ring = {}
        for i = 1, 32 do
            local a = i * math.pi / 16 - math.pi / 2
            local x, z = b.x + math.cos(a) * radius, b.z + math.sin(a) * radius
            local segment = Art.part(
                entry.model,
                "Ocupação",
                V(1, 0.2, radius * 0.16),
                F(x, height(x, z) + 0.34, z) * T(0, -a, 0),
                "EACD87",
                M.Neon
            )
            segment.CastShadow = false
            entry.ring[i] = segment
        end
    end
    entry.siege.Enabled = true
    entry.siegeTitle.Text = (if s.blocked then "Disputa" elseif s.ours then "Ocupando" else "Cerco")
        .. "  "
        .. s.percent
        .. "%"
    entry.siegeFill.BackgroundColor3 = Art.C(if s.blocked then "E2B662" elseif s.ours then "93D696" else "EC755C")
    entry.siegeFill.Size = UDim2.new(s.percent / 100, 0, 0, 4)
    for i, piece in entry.ring do
        piece.Color = entry.siegeFill.BackgroundColor3
        piece.Transparency = if (i - 1) * 100 < 32 * s.percent then 0.1 else 0.64
    end
end
function FX.reset()
    for _, v in flying do
        v.model:Destroy()
    end
    table.clear(flying)
end
return FX
