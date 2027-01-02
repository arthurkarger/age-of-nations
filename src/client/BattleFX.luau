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
    local visible = not own or selected or ratio < 1
    if visible and not entry.gauge then
        local part = entry.model.PrimaryPart or entry.model:FindFirstChildWhichIsA("BasePart")
        if not part then
            return
        end
        local gauge = Instance.new("BillboardGui")
        gauge.Active = false
        gauge.AlwaysOnTop = true
        gauge.MaxDistance = 430
        gauge.Size = UDim2.fromOffset(if u.kind == "barracks" then 54 else 28, 5)
        gauge.StudsOffsetWorldSpace = V(0, if u.kind == "barracks" then 19 else 5.27, 0)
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
return FX
