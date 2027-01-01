local player = game:GetService("Players").LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local R = require(Shared:WaitForChild("Rules"))
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local H = require(script.Parent.Hud)
local S = require(script.Parent.Scene)
local Land = require(script.Parent.Landscape)
local remote = Shared:WaitForChild("Orders")
local state
local selection = {}
local enqueue = false
local building, ghost
local mode = "normal"
local Selection = require(script.Parent.Selection)
local previous
local revision = 0
local V2 = Vector2.new

local function focus(x, z)
    revision += 1
    player:SetAttribute("AONFocus", Vector3.new(x, 0, z))
    player:SetAttribute("AONFocusRevision", revision)
end
local function send(o)
    if o.op == "move" or o.op == "gather" or o.op == "assist" or o.op == "build" then
        o.append = enqueue
    end
    remote:FireServer(o)
end
local function ids()
    local list = {}
    for id in selection do
        table.insert(list, id)
    end
    return list
end
local function reset()
    ghost = nil
    mode = "normal"
    S.cancel()
end
local function clear()
    enqueue = false
    reset()
    table.clear(selection)
    building = nil
    previous = nil
end
local verbs = {
    walk = "Em marcha",
    idle = "À espera de ordens",
    build = "Construindo",
    tree = "Cortando madeira",
    rock = "Minerando",
    drop = "Descarregando",
    farm = "Cultivando",
}
local function refresh()
    if not state then
        return
    end
    local selected = building and S.buildings[building]
    if ghost then
        local info = ghost.error or R.explanation[ghost.kind]
        H.commands(
            R.houses[ghost.kind].label,
            info,
            { { "Girar", "rotate" }, { "Confirmar", "confirm", nil, true } },
            "place"
        )
    elseif mode == "pick" then
        H.commands("", "", {}, "pick")
    elseif selected then
        local b = selected.b
        local name = R.houses[b.kind].label
        if b.kind == "hall" then
            local note = if state.queue > 0
                then "Fila  " .. state.queue .. "    •    " .. state.training .. " s"
                else "Moedas / alimentos"
            H.commands(name, note, {
                { "Trabalhador", "train", "worker", true },
                {
                    "Explorador",
                    "train",
                    "scout",
                },
            }, "hall")
        elseif b.progress == 100 and b.kind == "market" then
            H.commands(name, R.explanation.market, { { "Vender 50", "sell", b.id, true } }, "market" .. b.id)
        else
            local info = if b.progress < 100
                then "Envie trabalhadores para terminar a obra."
                else R.explanation[b.kind]
            H.commands(name .. (if b.progress < 100 then "  " .. b.progress .. "%" else ""), info, {}, "info")
        end
    elseif next(selection) then
        local count, workers, first, queued = 0, 0, nil, 0
        for id in selection do
            local obj = S.units[id]
            if not obj then
                selection[id] = nil
                continue
            end
            first = obj.u
            queued = math.max(queued, first.queued or 0)
            count += 1
            if first.kind == "worker" then
                workers += 1
            end
        end
        if not first then
            clear()
            refresh()
            return
        end
        local caption = if count == 1
            then R.jobs[first.kind].label
            elseif workers == count then count .. " trabalhadores"
            elseif workers == 0 then count .. " exploradores"
            else count .. " unidades"
        local info = if count == 1 and (first.load or 0) > 0
            then "Carga " .. first.load
            elseif count == 1 and first.action ~= "idle" then verbs[first.action]
            elseif workers > 0 then "Mover ou coletar"
            else "Explorar o mapa"
        if queued > 0 then
            info = "Na fila  " .. queued .. "/" .. R.orderLimit
        end
        local actions = { { "Fila", "enqueue", nil, enqueue }, { "Parar", "stop" } }
        if workers > 0 then
            table.insert(actions, { "Construir", "build", nil, true })
        end
        H.commands(caption, info, actions, if workers > 0 then "worker" else "scout")
    else
        H.commands("", "", {}, "empty")
    end
end
local function move(x, z)
    if not next(selection) then
        return
    end
    x = math.clamp(x, 4 - R.half, R.half - 4)
    z = math.clamp(z, 4 - R.half, R.half - 4)
    send({ op = "move", x = x, z = z, ids = ids() })
    S.ping(x, z)
    previous = nil
end
local function action(op, id)
    if not state then
        return
    end
    previous = nil
    if op == "economy" then
        H.budget()
        return
    elseif op == "tax" then
        send({ op = "tax", kind = id })
        return
    elseif op == "contacts" then
        H.toggle()
        return
    end
    if H.modal() then
        return
    end
    if op == "clear" then
        if ghost or mode ~= "normal" then
            reset()
        else
            clear()
        end
    elseif op == "capital" then
        clear()
        focus(state.x, state.z)
        for _, b in state.buildings do
            if b.owner == state.nation.id and b.kind == "hall" then
                building = b.id
                break
            end
        end
    elseif op == "enqueue" then
        enqueue = not enqueue
        H.note(
            if enqueue
                then "Fila ativa. Toque nos destinos em ordem."
                else "A próxima ordem substituirá a fila."
        )
    elseif op == "sell" then
        send({ op = "sell", id = id })
    elseif op == "train" then
        send({ op = "train", kind = id })
    elseif op == "stop" then
        enqueue = false
        send({ op = "stop", ids = ids() })
        reset()
    elseif op == "build" and next(selection) then
        mode = "pick"
    elseif op == "place" then
        mode = "place"
        local center = workspace.CurrentCamera.Focus.Position
        local near = R.dist(center.X, center.Z, state.x, state.z) < 80 ^ 2
        ghost = {
            kind = id,
            rot = 0,
            x = if near then state.x - (if id == "post" then 104 else 64) else R.snap(center.X),
            z = if near then state.z else R.snap(center.Z),
        }
        S.preview(state, ghost)
    elseif op == "rotate" and ghost then
        ghost.rot = (ghost.rot + 1) % 4
        S.preview(state, ghost)
    elseif op == "confirm" and ghost then
        if ghost.error then
            H.note(ghost.error)
            return
        end
        send({ op = "build", kind = ghost.kind, ids = ids(), x = ghost.x, z = ghost.z, rot = ghost.rot })
        S.ping(ghost.x, ghost.z)
        reset()
    elseif op == "map" then
        local x, z = (id.X * 2 - 1) * R.half, (id.Y * 2 - 1) * R.half
        if mode == "normal" and next(selection) then
            move(x, z)
        else
            focus(x, z)
        end
    end
    refresh()
end
local function unitAt(pos, touch)
    local cam = workspace.CurrentCamera
    local pixels = cam.ViewportSize.Y
        / (2 * math.max(cam.CFrame.Position.Y, 1) * math.tan(math.rad(cam.FieldOfView * 0.5)))
    local nearest, best = nil, math.clamp(2.7 * pixels, if touch then 17 else 9, if touch then 36 else 29)
    for id, obj in S.units do
        if obj.u.owner ~= state.nation.id then
            continue
        end
        local p, ok = workspace.CurrentCamera:WorldToScreenPoint(obj.point + Vector3.new(0, 3.65, 0))
        local d = (V2(p.X, p.Y) - pos).Magnitude
        if ok and d < best then
            nearest, best = id, d
        end
    end
    return nearest
end
local function hit(pos, right, touch)
    if not state or H.modal() or mode == "pick" then
        return
    end
    local point = Land.pick(pos)
    local x, z = point.X, point.Z
    if ghost then
        ghost.x, ghost.z = R.snap(x), R.snap(z)
        S.preview(state, ghost)
        refresh()
        return
    end
    local id = unitAt(pos, touch)
    if id and not right then
        building = nil
        enqueue = false
        previous = Selection.tap(
            selection,
            S.units,
            state.nation.id,
            id,
            UIS:IsKeyDown(Enum.KeyCode.LeftShift),
            os.clock(),
            previous
        )
        refresh()
        return
    end
    previous = nil
    local targetType, targetId = S.target(pos)
    local worker = false
    for i in selection do
        if S.units[i].u.kind == "worker" then
            worker = true
            break
        end
    end
    for _, b in state.buildings do
        if b.owner ~= state.nation.id or (b.kind == "road" and b.progress == 100 and next(selection)) then
            continue
        end
        local w, d = R.dimension(b.kind, b.rot)
        if
            (targetType == "building" and targetId == b.id)
            or (not targetType and math.abs(x - b.x) <= w / 2 and math.abs(z - b.z) <= d / 2)
        then
            if
                worker
                and (
                    b.progress < 100
                    or b.kind == "farm"
                    or (right and (b.kind == "depot" or b.kind == "hall" or b.kind == "post"))
                )
            then
                send({ op = "assist", ids = ids(), id = b.id })
                S.ping(b.x, b.z)
            else
                clear()
                building = b.id
            end
            refresh()
            return
        end
    end
    if worker then
        local nearest = if targetType == "resource" then Land.nodes[targetId] else nil
        if not targetType then
            local best = 4.2 ^ 2
            for _, node in Land.nodes do
                local d = R.dist(x, z, node.x, node.z)
                if d < best then
                    nearest, best = node, d
                end
            end
        end
        if nearest then
            send({ op = "gather", ids = ids(), id = nearest.id })
            S.ping(nearest.x, nearest.z)
            return
        end
    end
    if next(selection) then
        move(x, z)
    else
        clear()
    end
    refresh()
end

-- Do not turn drags or either finger of a pinch into world orders.
local touchCount = 0
local touches = {}
local mouseStart, rightStart
local overlay = Instance.new("ScreenGui")
overlay.IgnoreGuiInset = false
overlay.Name = "AONSelection"
overlay.ResetOnSpawn = false
overlay.Parent = player.PlayerGui
local rectangle = Instance.new("Frame")
rectangle.BorderSizePixel = 1
rectangle.BorderColor3 = Color3.fromHex("FFE1A8")
rectangle.BackgroundColor3 = Color3.fromHex("D6BE96")
rectangle.BackgroundTransparency = 0.8
rectangle.Visible = false
rectangle.Parent = overlay
local function position(i)
    return V2(i.Position.X, i.Position.Y)
end
local function drag(a, b)
    clear()
    for id, obj in S.units do
        if obj.u.owner ~= state.nation.id then
            continue
        end
        local p, ok = workspace.CurrentCamera:WorldToScreenPoint(obj.point + Vector3.new(0, 3.65, 0))
        if ok and (p.X - a.X) * (p.X - b.X) <= 0 and (p.Y - a.Y) * (p.Y - b.Y) <= 0 then
            selection[id] = true
        end
    end
    refresh()
end
UIS.InputBegan:Connect(function(i, processed)
    if i.UserInputType == Enum.UserInputType.Touch then
        touchCount += 1
        if touchCount > 1 then
            previous = nil
            table.clear(touches)
        end
        if touchCount == 1 and state and not H.modal() then
            if processed then
                return
            end
            touches[i] = position(i)
        end
        return
    end
    if processed or not state or H.modal() then
        return
    end
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        mouseStart = position(i)
    elseif i.UserInputType == Enum.UserInputType.MouseButton2 then
        rightStart = position(i)
    elseif i.KeyCode == Enum.KeyCode.R and ghost then
        action("rotate")
    elseif i.KeyCode == Enum.KeyCode.Space then
        action("capital")
    elseif i.KeyCode == Enum.KeyCode.X then
        action("clear")
    end
end)
UIS.InputChanged:Connect(function(i)
    if touches[i] and (position(i) - touches[i]).Magnitude > R.dragThreshold then
        previous = nil
        touches[i] = nil
    end
    if i.UserInputType == Enum.UserInputType.MouseMovement then
        local p = position(i)
        if rightStart and (p - rightStart).Magnitude > 6 then
            rightStart = nil
        end
        if mouseStart and not ghost and (p - mouseStart).Magnitude > 7 then
            rectangle.Visible = true
            rectangle.Position = UDim2.fromOffset(math.min(p.X, mouseStart.X), math.min(p.Y, mouseStart.Y))
            rectangle.Size = UDim2.fromOffset(math.abs(p.X - mouseStart.X), math.abs(p.Y - mouseStart.Y))
        end
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.Touch then
        touchCount = math.max(0, touchCount - 1)
        if
            touches[i]
            and i.UserInputState ~= Enum.UserInputState.Cancel
            and (position(i) - touches[i]).Magnitude <= R.dragThreshold
        then
            hit(touches[i], false, true)
        end
        touches[i] = nil
    elseif i.UserInputType == Enum.UserInputType.MouseButton1 and mouseStart then
        local p = position(i)
        if rectangle.Visible then
            drag(mouseStart, p)
        else
            hit(p)
        end
        rectangle.Visible = false
        mouseStart = nil
    elseif i.UserInputType == Enum.UserInputType.MouseButton2 and rightStart then
        if (position(i) - rightStart).Magnitude <= 6 then
            hit(position(i), true)
        end
        rightStart = nil
    end
end)
UIS.WindowFocusReleased:Connect(function()
    previous = nil
    touchCount, mouseStart, rightStart = 0, nil, nil
    table.clear(touches)
    rectangle.Visible = false
end)

pcall(function()
    game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)
Land.init()
H.init(action, send)
remote.OnClientEvent:Connect(function(kind, s)
    if kind == "motion" then
        S.motion(s)
        return
    end
    if kind == "note" then
        H.retry()
        H.note(s)
        return
    end
    if not state then
        focus(s.x, s.z)
    end
    state = s
    Land.update(s)
    S.update(s)
    H.state(s, Land)
    if ghost then
        S.preview(s, ghost)
    end
    refresh()
end)
RunService:BindToRenderStep("AONView", Enum.RenderPriority.Camera.Value + 2, function(dt)
    if not state or not workspace.CurrentCamera then
        return
    end
    Land.breeze(dt, workspace.CurrentCamera.Focus.Position)
    S.draw(dt, selection, building)
    H.eye(workspace.CurrentCamera)
end)
