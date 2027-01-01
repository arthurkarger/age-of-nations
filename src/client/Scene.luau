local R = require(game.ReplicatedStorage.Shared.Rules)
local Art = require(script.Parent.Art)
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

function S.update(packet)
    local live = {}
    for _, u in packet.units do
        live[u.id] = true
        local obj = S.units[u.id]
        local goal = V(u.x, Land.height(u.x, u.z), u.z)
        if not obj then
            obj = People.make(u)
            S.units[u.id] = obj
            obj.model.Parent = folder
            obj.yaw = u.yaw
            obj.point = goal
            People.animate(obj, u, 0, goal, u.yaw)
        end
        obj.goal, obj.u = goal, u
    end
    for _, b in packet.buildings do
        live[b.id] = true
        local stage = math.floor(b.progress / 20)
        local old = S.buildings[b.id]
        if not old or old.stage ~= stage then
            if old then
                old.model:Destroy()
            end
            local m = if b.progress == 100 then Architecture.make(b) else Architecture.stage(b, b.progress)
            m:PivotTo(F(b.x, 0, b.z) * T(0, b.rot * math.pi / 2, 0))
            m.Parent = folder
            S.buildings[b.id] = { model = m, stage = stage }
            if old then
                local dust = Art.puff(m:FindFirstChildWhichIsA("BasePart"), "DEB684", 0)
                dust:Emit(11)
                game:GetService("Debris"):AddItem(dust, 2)
            end
        end
        S.buildings[b.id].b = b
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
    local total = workspace.CurrentCamera.Focus.Position
    clock += dt
    local tickIdle = clock >= 0.12
    if tickIdle then
        clock = 0
    end
    for id, obj in S.units do
        local u = obj.u
        local near = (total - obj.point).Magnitude < 530
        if obj.model.Parent == nil and near then
            obj.model.Parent = folder
        end
        if not near then
            if obj.model.Parent then
                obj.model.Parent = nil
            end
            obj.point = obj.goal
            if obj.mark then
                obj.mark.Transparency = 1
            end
            continue
        end
        if tickIdle or u.action ~= "idle" or (obj.point - obj.goal).Magnitude > 0.06 then
            local alpha = 1 - math.exp(-16 * dt)
            obj.point = obj.point:Lerp(obj.goal, alpha)
            local d = u.yaw - obj.yaw
            obj.yaw += math.atan2(math.sin(d), math.cos(d)) * alpha
            People.animate(obj, u, os.clock(), obj.point, obj.yaw)
        end
        if ids[id] then
            if not obj.mark then
                obj.mark = Art.post(guides, "Seleção", 0, 0, 0, 5.4, 0.13, "F5D683", Enum.Material.Neon)
                obj.mark.CastShadow = false
            end
            obj.mark.Transparency = 0.42
            obj.mark.CFrame = F(obj.point + V(0, 0.17, 0)) * T(0, 0, math.pi / 2)
        elseif obj.mark then
            obj.mark:Destroy()
            obj.mark = nil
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
    for _, u in s.units do
        if math.abs(u.x - b.x) < w / 2 + 1 and math.abs(u.z - b.z) < d / 2 + 1 then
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
    ghost:PivotTo(F(b.x, 0, b.z) * T(0, b.rot * math.pi / 2, 0))
end
local sound = Instance.new("Sound")
sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
sound.Volume = 0.13
sound.PlaybackSpeed = 1.24
sound.Parent = game:GetService("SoundService")
function S.ping(x, z)
    local marker =
        Art.post(guides, "Destino", x, Land.height(x, z) + 0.3, z, 5, 0.18, "FFE4A6", Enum.Material.Neon)
    marker.CastShadow = false
    game:GetService("TweenService")
        :Create(marker, TweenInfo.new(0.7), { Transparency = 1, Size = V(0.18, 13, 13) })
        :Play()
    game:GetService("Debris"):AddItem(marker, 0.75)
    sound:Play()
end
return S
