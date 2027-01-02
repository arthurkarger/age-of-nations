-- Mesh offsets are in the same world axes as the R6 rig. The centres of
-- rotation below are the shoulder, hip, axle and trunnion from the Blender file.
local Nature = require(script.Parent.Nature)
local F, T = CFrame.new, CFrame.Angles
local Field = {}

function Field.animal(m, kind, k)
    local body = Nature.part(m, kind, k)
    if not body then
        return
    end
    local rig = { body = body, k = k, legs = {} }
    if kind == "hare" then
        return rig
    end
    for _, side in { -1, 1 } do
        for _, front in { true, false } do
            local leg = Nature.part(m, kind .. (if front then "fore" else "hind"), k)
            if leg then
                local z = if front then -1.49 else 1.62
                leg.anchor = F(0.66 * k * side, 3.47 * k, z * k)
                leg.rest = F(0, -3.47 * k, -z * k) * leg.rest
                leg.sign = if front then side else -side
                table.insert(rig.legs, leg)
            end
        end
    end
    return rig
end

function Field.gait(r, base, phase, stride)
    local swing = math.sin(phase) * stride
    local lift = 0.145 * r.k * math.abs(swing)
    r.body.mesh.CFrame = base * F(0, lift, 0) * r.body.rest
    for _, leg in r.legs do
        local forward = math.max(0, math.cos(phase) * leg.sign)
        leg.mesh.CFrame = base
            * leg.anchor
            * F(0, 0.23 * r.k * forward * stride, 0)
            * T(leg.sign * 0.44 * swing, 0, 0)
            * leg.rest
    end
end

function Field.gun(m)
    local chassis = Nature.part(m, "carriage", 1)
    if not chassis then
        return
    end
    local rig = { body = chassis, barrel = Nature.part(m, "bronze", 1), wheels = {} }
    for _, sign in { -1, 1 } do
        local wheel = Nature.part(m, "wheel", 1)
        if wheel then
            wheel.axis = F(2.2 * sign, 2, 0)
            wheel.rest = F(0, -2, 0) * wheel.rest
            table.insert(rig.wheels, wheel)
        end
    end
    return rig
end

function Field.roll(r, base, angle, recoil)
    r.body.mesh.CFrame = base * r.body.rest
    if r.barrel then
        r.barrel.mesh.CFrame = base * F(0, -recoil * 0.09, recoil) * r.barrel.rest
    end
    for _, wheel in r.wheels do
        wheel.mesh.CFrame = base * wheel.axis * T(-angle, 0, 0) * wheel.rest
    end
end
return Field
