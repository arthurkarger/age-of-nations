-- All prop coordinates use the model's local ground plane as Y=0.
local A = {}
local C, F, V, M = Color3.fromHex, CFrame.new, Vector3.new, Enum.Material
A.C = C
function A.model(name)
    local m = Instance.new("Model")
    m.Name = name
    m.WorldPivot = CFrame.identity
    return m
end
function A.part(parent, name, size, cf, color, material, shape)
    local p = Instance.new(if shape == "wedge" then "WedgePart" else "Part")
    p.Name = name
    p.Anchored = true
    p.CanCollide = false
    p.CanTouch = false
    p.CanQuery = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Size = size
    p.CFrame = cf
    p.Color = if type(color) == "string" then C(color) else color
    p.Material = material or M.Wood
    if shape and shape ~= "wedge" then
        p.Shape = shape
    end
    p.Parent = parent
    return p
end
function A.block(m, name, x, y, z, w, h, d, c, mat, angle, shape)
    return A.part(m, name, V(w, h, d), F(x, y, z) * (angle or CFrame.identity), c, mat, shape)
end
function A.round(m, name, x, y, z, w, h, d, c, mat)
    return A.block(m, name, x, y, z, w, h, d, c, mat, nil, Enum.PartType.Ball)
end
function A.post(m, name, x, y, z, r, h, c, mat)
    return A.block(m, name, x, y, z, h, r, r, c, mat, CFrame.Angles(0, 0, math.pi / 2), Enum.PartType.Cylinder)
end
function A.puff(p, color, rate)
    local e = Instance.new("ParticleEmitter")
    e.Name = "Dust"
    e.Texture = "rbxasset://textures/particles/smoke_main.dds"
    e.Color = ColorSequence.new(C(color))
    e.Transparency =
        NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
    e.Size = NumberSequence.new(0.4, if rate > 0 then 5 else 2)
    e.Lifetime = if rate > 0 then NumberRange.new(2, 3) else NumberRange.new(0.35, 0.68)
    e.Speed = NumberRange.new(2.4, 4.4)
    e.SpreadAngle = Vector2.new(18, 18)
    e.Acceleration = V(1.3, 1, 0)
    e.Rate = rate
    e.Parent = p
    return e
end
return A
