local R = require(game.ReplicatedStorage.Shared.Rules)
local Art = require(script.Parent.Art)
local Motion = require(script.Parent.Motion)
local FX = require(script.Parent.BattleFX)
local People = require(script.Parent.People)
local Architecture = require(script.Parent.Architecture)
local Land = require(script.Parent.Landscape)
local V, F, T = Vector3.new, CFrame.new, CFrame.Angles
local S = { units = {}, buildings = {} }
local folder = Instance.new("Folder")
folder.Name = "Povoações"
folder.Parent = workspace
local guides = Instance.new("Folder")
guides.Name = "Ordens"
guides.Parent = workspace

-- InputObject.Position and ScreenPointToRay share the same top-bar and cutout insets.
-- The hit test uses visible roofs and crowns. Terrain-only picking remains available for placement.
function S.target(point)
    local ray = workspace.CurrentCamera:ScreenPointToRay(point.X, point.Y)
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 2600)
    if hit and hit.Instance ~= workspace.Terrain then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local b = model:GetAttribute("Building")
            if b then
                return "building", b
            end
            local r = model:GetAttribute("Resource")
            if r then
                return "resource", r
            end
        end
    end
    return nil, nil
end

local function removeMissing(entries, live)
    for id, v in entries do
        if not live[id] then
            v.model:Destroy()
            if v.mark then
                v.mark:Destroy()
            end
            entries[id] = nil
        end
    end
end

function S.motion(packet)
    for _, p in packet.units do
        local obj = S.units[p[1]]
        if obj then
            Motion.push(obj.track, packet.time, p[2], Land.height(p[2], p[3]), p[3], p[4], "walk")
        end
    end
end
-- Compute only local pairs once per snapshot. Movement paths and exact clicks
-- stay authoritative. Ease a small visual gap in as two units cross.
local function spacing(units)
    local grid = {}
    for _, u in units do
        local obj = S.units[u.id]
        local index = R.cell(u.x, u.z)
        local gx = 0
        local gz = 0
        for _, delta in { -R.side - 1, -R.side, -R.side + 1, -1, 0, 1, R.side - 1, R.side, R.side + 1 } do
            local cell = grid[index + delta]
            if not cell then
                continue
            end
            for _, v in cell do
                local dx, dz = u.x - v.x, u.z - v.z
                local dist = math.sqrt(dx * dx + dz * dz)
                if dist >= 5.6 then
                    continue
                end
                if dist < 0.01 then
                    local a = (v.id + u.id) * 2.4
                    dx, dz, dist = math.cos(a), math.sin(a), 1
                end
                local q = (5.6 - dist) * 0.5 / dist
                gx += q * dx
                gz += q * dz
                local other = S.units[v.id]
                other.ax -= q * dx
                other.az -= q * dz
            end
        end
        obj.ax, obj.az = gx, gz
        grid[index] = grid[index] or {}
        table.insert(grid[index], u)
    end
end
function S.update(packet)
    local live = {}
    for _, u in packet.units do
        live[u.id] = true
        local obj = S.units[u.id]
        local y = if obj and obj.u.x == u.x and obj.u.z == u.z then obj.elevation else Land.height(u.x, u.z)
        local goal = V(u.x, y, u.z)
        if not obj then
            obj = People.make(u)
            S.units[u.id] = obj
            obj.model.Parent = folder
            obj.track = Motion.new(packet.time, u.x, y, u.z, u.yaw, u.action)
            obj.point = goal
            People.animate(obj, u, 0, goal, u.yaw)
        end
        Motion.push(obj.track, packet.time, u.x, y, u.z, u.yaw, u.action)
        obj.elevation, obj.u = y, u
        obj.own = u.owner == packet.nation.id
        FX.health(obj, u, obj.own, obj.mark ~= nil)
    end
    spacing(packet.units)
    for _, b in packet.buildings do
        live[b.id] = true
        local stage = math.floor(b.progress / 20)
        local old = S.buildings[b.id]
        if not old or old.stage ~= stage or old.b.owner ~= b.owner or old.b.kind ~= b.kind then
            if old then
                old.model:Destroy()
            end
            local m = if b.progress == 100 then Architecture.make(b) else Architecture.stage(b, b.progress)
            local frame = F(b.x, b.y or 0, b.z) * T(0, b.rot * math.pi / 2, 0)
            m:PivotTo(frame)
            local pivot = if b.kind == "mill" then frame * F(0, 11.5, 6.72) else frame * F(0, 3.51, 4.12)
            local rotors = {}
            m:SetAttribute("Building", b.id)
            for _, part in m:GetChildren() do
                if part:IsA("BasePart") then
                    part.CanQuery = b.kind ~= "road" or b.progress < 100
                    if part.Name == "Vela" or part.Name == "Dente" then
                        rotors[part] = pivot:ToObjectSpace(part.CFrame)
                    end
                end
            end
            m.Parent = folder
            local cloth = m:FindFirstChild("Standard")
            S.buildings[b.id] = {
                model = m,
                stage = stage,
                pivot = pivot,
                rotors = rotors,
                cloth = cloth,
                base = cloth and cloth.CFrame,
            }
            if old then
                local dust = Art.puff(m:FindFirstChildWhichIsA("BasePart"), "DEB684", 0)
                dust:Emit(11)
                game:GetService("Debris"):AddItem(dust, 2)
            end
        end
        S.buildings[b.id].b = b
        FX.health(S.buildings[b.id], b, b.owner == packet.nation.id, false)
        if R.capture[b.kind] then
            FX.siege(S.buildings[b.id], b, Land.height)
        end
    end
    for _, shot in packet.shots or {} do
        FX.fire(guides, S.units, shot, Land.height)
    end
    removeMissing(S.units, live)
    removeMissing(S.buildings, live)
end

local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.88
highlight.OutlineTransparency = 0.15
highlight.OutlineColor = Art.C("F6CE78")
highlight.FillColor = Art.C("F2C67C")
highlight.DepthMode = Enum.HighlightDepthMode.Occluded
highlight.Enabled = false
highlight.Parent = guides
local clock = 0
function S.draw(dt, ids, selected)
    FX.draw(guides, dt)
    local total = workspace.CurrentCamera.Focus.Position
    clock += dt
    local tickIdle = clock >= 0.12
    if tickIdle then
        clock = 0
    end
    for id, obj in S.units do
        local u = obj.u
        local x, y, z, yaw, action = Motion.step(obj.track, dt)
        local weight = 1 - math.exp(-13 * dt)
        local clamp = math.max(1, math.sqrt(obj.ax ^ 2 + obj.az ^ 2) / 2.34)
        obj.dx = (obj.dx or 0) * (1 - weight) + obj.ax * weight / clamp
        obj.dz = (obj.dz or 0) * (1 - weight) + obj.az * weight / clamp
        if math.abs(obj.dx) < 0.005 then
            obj.dx = 0
        end
        if math.abs(obj.dz) < 0.005 then
            obj.dz = 0
        end
        x += obj.dx
        z += obj.dz
        local last = obj.point
        obj.point = V(x, y, z)
        local near = (total - obj.point).Magnitude < 530
        if obj.model.Parent == nil and near then
            obj.model.Parent = folder
        end
        if not near then
            if obj.model.Parent then
                obj.model.Parent = nil
            end

            if obj.mark then
                obj.mark.Transparency = 1
                obj.beacon.Enabled = false
            end
            continue
        end
        if obj.idle then
            obj.idle.Enabled = obj.own and not ids[id] and action == "idle" and u.action == "idle"
        end
        if
            tickIdle
            or action ~= "idle"
            or obj.last ~= action
            or obj.blend > 0.01
            or (obj.fired and os.clock() - obj.fired < 1.52)
        then
            local distance = math.sqrt((last.X - x) ^ 2 + (last.Z - z) ^ 2)
            obj.phase += math.min(2, distance) * 0.87
            local walking = if action == "walk" and distance > 0.001 then 1 else 0
            obj.blend += (walking - obj.blend) * (1 - math.exp(-18 * dt))
            People.animate(obj, u, os.clock(), obj.point, yaw, action)
        end
        if ids[id] then
            if not obj.mark then
                obj.mark = Art.post(guides, "Seleção", 0, 0, 0, 6.2, 0.11, "F5D683", Enum.Material.Neon)
                obj.mark.CastShadow = false
                local beacon = Instance.new("BillboardGui")
                beacon.Name = "Selected"
                beacon.Size = UDim2.fromOffset(13, 13)
                beacon.StudsOffsetWorldSpace = V(0, if u.kind == "cavalry" then 13.6 elseif u.hp then 11 else 8.6, 0)
                beacon.AlwaysOnTop = true
                beacon.Active = false
                beacon.Parent = obj.mark
                local diamond = Instance.new("Frame")
                diamond.Position = UDim2.fromOffset(3, 3)
                diamond.Size = UDim2.fromOffset(7, 7)
                diamond.Rotation = 45
                diamond.BackgroundColor3 = Art.C("FFE2A0")
                diamond.BorderSizePixel = 1
                diamond.BorderColor3 = Art.C("422F18")
                diamond.Parent = beacon
                obj.beacon = beacon
            end
            obj.beacon.Enabled = true
            obj.mark.Transparency = 0.56
            obj.mark.CFrame = F(obj.point + V(0, 0.17, 0)) * T(0, 0, math.pi / 2)
        elseif obj.mark then
            obj.mark:Destroy()
            obj.mark = nil
            obj.beacon = nil
        end
    end
    for _, entry in S.buildings do
        local b = entry.b
        if next(entry.rotors) and R.dist(b.x, b.z, total.X, total.Z) < 370 ^ 2 then
            local basis = entry.pivot
                * (if b.kind == "mill" then T(0, 0, os.clock() * 0.66) else T(os.clock() * 3.3, 0, 0))
            for part, offset in entry.rotors do
                part.CFrame = basis * offset
            end
        end
        if tickIdle then
            local cloth = entry.cloth
            if cloth then
                local wave = math.sin(os.clock() * 3.5 + entry.b.id)
                cloth.CFrame = entry.base * F(-3.05, 0, 0) * T(0, wave * 0.16, 0.045 * wave) * F(3.05, 0, 0)
            end
        end
    end
    local picked = selected and S.buildings[selected]
    highlight.Enabled = picked ~= nil
    highlight.Adornee = if picked then picked.model else nil
end

local ghost, outline
function S.cancel()
    if ghost then
        ghost:Destroy()
        outline:Destroy()
        ghost, outline = nil, nil
    end
end
function S.preview(s, b)
    if not ghost then
        ghost = Architecture.make({ kind = b.kind, culture = s.nation.culture, flag = s.nation.flag })
        for _, part in ghost:GetDescendants() do
            if part:IsA("BasePart") then
                part.Transparency = 0.48
                part.CastShadow = false
            elseif part:IsA("ParticleEmitter") then
                part.Enabled = false
            end
        end
        ghost.Parent = guides
        outline = Instance.new("Highlight")
        outline.Adornee = ghost
        outline.FillTransparency = 0.54
        outline.Parent = guides
    end
    local err = R.fit(s, b.kind, b.x, b.z, b.rot, s.buildings, Land.nodes)
    local w, d = R.dimension(b.kind, b.rot)
    local level = R.foundation(Land.data, b.x, b.z, w, d)
    if not err and not level then
        err = "Escolha um terreno seco e plano."
    end
    for _, u in s.units do
        if b.kind ~= "road" and math.abs(u.x - b.x) < w / 2 + 1 and math.abs(u.z - b.z) < d / 2 + 1 then
            err = "Afaste as unidades da obra."
        end
    end
    local cost = R.houses[b.kind]
    if s.cash < cost.cash or s.stock < cost.stock then
        err = "Faltam moedas ou recursos."
    end
    b.error = err
    outline.FillColor = Art.C(if err then "FC715E" else "88EBAB")
    outline.OutlineColor = outline.FillColor
    ghost:PivotTo(F(b.x, level or Land.height(b.x, b.z), b.z) * T(0, b.rot * math.pi / 2, 0))
end
local sound = Instance.new("Sound")
sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
sound.Volume = 0.13
sound.PlaybackSpeed = 1.24
sound.Parent = game:GetService("SoundService")
function S.ping(x, z, enemy)
    local marker = Art.post(
        guides,
        "Destino",
        x,
        Land.height(x, z) + 0.3,
        z,
        5,
        0.18,
        if enemy then "EA6B4D" else "FFE4A6",
        Enum.Material.Neon
    )
    marker.CastShadow = false
    game:GetService("TweenService")
        :Create(marker, TweenInfo.new(0.7), { Transparency = 1, Size = V(0.18, 13, 13) })
        :Play()
    game:GetService("Debris"):AddItem(marker, 0.75)
    sound:Play()
end
function S.reset()
    S.cancel()
    highlight.Enabled = false
    highlight.Adornee = nil
    removeMissing(S.units, {})
    removeMissing(S.buildings, {})
    FX.reset()
end
return S
