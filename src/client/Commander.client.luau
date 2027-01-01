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
local building, ghost
local mode = "normal"
local group = false
local scoutIndex = 0
local revision = 0
local V2 = Vector2.new

local function focus(x, z)
    revision += 1
    player:SetAttribute("AONFocus", Vector3.new(x, 0, z))
    player:SetAttribute("AONFocusRevision", revision)
end
local function send(o)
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
    reset()
    table.clear(selection)
    building = nil
    group = false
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
        local info = ghost.error or "Toque no chão para posicionar e confirme a obra."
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
                then "Fila de " .. state.queue .. "   /   Próxima unidade em " .. state.training .. " s"
                else "Custo em moedas e alimentos"
            H.commands(
                name,
                note,
                { { "Trabalhador   40 / 45", "train", "worker", true }, {
                    "Explorador   60 / 65",
                    "train",
                    "scout",
                } },
                "hall"
            )
        elseif b.progress < 100 then
            H.commands(
                name .. "  " .. b.progress .. "%",
                "Envie trabalhadores para continuar a obra.",
                { { "Enviar trabalhador", "assign", b.id, true } },
                "assist" .. b.id
            )
        elseif b.kind == "farm" then
            H.commands(
                name,
                "Cada trabalhador designado produz alimentos.",
                { { "Enviar trabalhador", "assign", b.id, true } },
                "farm" .. b.id
            )
        elseif b.kind == "depot" then
            H.commands(
                name,
                "Recebe cargas de recursos e alimentos.",
                { { "Selecionar trabalhadores", "workers" } },
                "depot"
            )
        else
            H.commands(
                name,
                "Adiciona 5 vagas. Limite da partida de " .. R.maxPopulation .. ".",
                { { "Recrutar na capital", "capital" } },
                "home"
            )
        end
    elseif next(selection) then
        local count, workers, first = 0, 0, nil
        for id in selection do
            local obj = S.units[id]
            if not obj then
                selection[id] = nil
                continue
            end
            first = obj.u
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
        local caption = if count == 1 then R.jobs[first.kind].label else count .. " unidades"
        local note = if mode == "move"
            then "Toque no terreno ou no minimapa para marchar."
            elseif group then "Toque em unidades para adicionar ou remover do grupo."
            elseif workers > 0 then "Toque na árvore, pedra, fazenda ou destino."
            else "Cruze fronteiras para conhecer outras nações."
        if count == 1 and mode == "normal" and not group then
            local status = if (first.load or 0) > 0 then "Carga " .. first.load else verbs[first.action]
            if first.action ~= "idle" then
                note = status
                    .. "   /   "
                    .. (if workers > 0 then "Toque no chão para mover." else "Exploração")
            end
        end
        local actions =
            { { "Mover", "move" }, { "Parar", "stop" }, { if group then "Concluir" else "Grupo", "group" } }
        if workers > 0 then
            table.insert(actions, { "Construir", "build", nil, true })
        end
        H.commands(caption, note, actions, "unit")
    else
        H.commands(state.nation.name, "Toque em uma unidade ou selecione um grupo.", {
            { "Capital", "capital" },
            { "Explorar", "scout" },
            { "Construir", "build", nil, true },
        }, "empty")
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
    mode, group = "normal", false
end
local function available()
    local fallback
    for _, u in state.units do
        if u.owner == state.nation.id and u.kind == "worker" then
            if u.action == "idle" then
                return u.id
            end
            fallback = fallback or u.id
        end
    end
    return fallback
end
local function action(op, id)
    if not state then
        return
    end
    if op == "contacts" then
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
    elseif op == "scout" or op == "workers" then
        clear()
        local scouts = {}
        for _, u in state.units do
            if u.owner ~= state.nation.id then
                continue
            end
            if u.kind == "scout" then
                table.insert(scouts, u)
            elseif op == "workers" then
                selection[u.id] = true
            end
        end
        if op == "scout" and #scouts > 0 then
            scoutIndex = scoutIndex % #scouts + 1
            local u = scouts[scoutIndex]
            selection[u.id] = true
            focus(u.x, u.z)
        end
    elseif op == "train" then
        send({ op = "train", kind = id })
    elseif op == "assign" then
        local w = available()
        if w then
            send({ op = "assist", id = id, ids = { w } })
        end
    elseif op == "stop" then
        send({ op = "stop", ids = ids() })
        reset()
    elseif op == "group" then
        group = not group
        mode = "normal"
    elseif op == "move" then
        group = false
        mode = "move"
    elseif op == "build" then
        if not next(selection) then
            local w = available()
            if not w then
                return
            end
            selection[w] = true
        end
        group = false
        mode = "pick"
    elseif op == "place" then
        mode = "place"
        ghost = { kind = id, rot = 0, x = state.x - 64, z = state.z }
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
        if mode == "move" then
            move(x, z)
        else
            focus(x, z)
        end
    end
    refresh()
end
local function unitAt(pos)
    local nearest, best = nil, if UIS.TouchEnabled then 25 else 15
    for id, obj in S.units do
        if obj.u.owner ~= state.nation.id then
            continue
        end
        local p, ok = workspace.CurrentCamera:WorldToViewportPoint(obj.point + Vector3.new(0, 3, 0))
        local d = (V2(p.X, p.Y) - pos).Magnitude
        if ok and d < best then
            nearest, best = id, d
        end
    end
    return nearest
end
local function hit(pos, right)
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
    if mode == "move" then
        move(x, z)
        refresh()
        return
    end
    local id = unitAt(pos)
    local add = group or UIS:IsKeyDown(Enum.KeyCode.LeftShift)
    if id and not right then
        if not add then
            clear()
        end
        building = nil
        if add and selection[id] then
            selection[id] = nil
        else
            selection[id] = true
        end
        refresh()
        return
    end
    if group then
        return
    end
    local worker = false
    for i in selection do
        if S.units[i].u.kind == "worker" then
            worker = true
            break
        end
    end
    for _, b in state.buildings do
        if b.owner ~= state.nation.id then
            continue
        end
        local w, d = R.dimension(b.kind, b.rot)
        if math.abs(x - b.x) <= w / 2 and math.abs(z - b.z) <= d / 2 then
            if
                worker and (
                    b.progress < 100
                    or b.kind == "farm"
                    or (right and (b.kind == "depot" or b.kind == "hall"))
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
        local nearest, best = nil, math.max(7, workspace.CurrentCamera.CFrame.Position.Y * 0.046) ^ 2
        for _, n in Land.nodes do
            local d = R.dist(x, z, n.x, n.z - (if n.kind == "tree" then 4 else 1))
            if d < best then
                nearest, best = n, d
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
overlay.IgnoreGuiInset = true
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
        local p, ok = workspace.CurrentCamera:WorldToViewportPoint(obj.point + Vector3.new(0, 3, 0))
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
            table.clear(touches)
        end
        if touchCount == 1 and state and not H.modal() then
            if processed then
                if i.Position.Y < 100 then
                    return
                end
                for _, item in player.PlayerGui:GetGuiObjectsAtPosition(i.Position.X, i.Position.Y) do
                    if item.Active then
                        return
                    end
                end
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
    if touches[i] and (position(i) - touches[i]).Magnitude > 12 then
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
        if touches[i] and (position(i) - touches[i]).Magnitude <= 12 then
            hit(position(i))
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
