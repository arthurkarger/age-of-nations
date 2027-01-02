local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
Players.CharacterAutoLoads = false
local function clear(p)
    if p.Character then
        p.Character:Destroy()
    end
end
Players.PlayerAdded:Connect(clear)
for _, p in Players:GetPlayers() do
    clear(p)
end
local R = require(Shared:WaitForChild("Rules"))
local Sim = require(script.Parent.Simulation)
local sim = Sim.new(Random.new())
local event = Instance.new("RemoteEvent")
event.Name = "Orders"
local busy, limit, pending = {}, {}, {}
-- Losing a match never silently re-founds a new nation in that same round.
local retired = {}
local function index(a, v)
    return type(v) == "number" and v % 1 == 0 and v >= 1 and v <= #a
end
local function launch(player, o)
    if not index(R.cultures, o.culture) or type(o.flag) ~= "table" then
        return "Escolha uma cultura e uma bandeira."
    end
    local flag = {}
    for j, options in { R.colors, R.trims, R.patterns, R.symbols } do
        if not index(options, o.flag[j]) then
            return "Bandeira inválida."
        end
        flag[j] = o.flag[j]
    end
    local name
    if index(R.starts, o.a) and index(R.endings, o.b) then
        name = R.name(o.a, o.b)
    elseif type(o.name) == "string" and #o.name <= 96 then
        local raw = o.name:match("^%s*(.-)%s*$")
        local len = utf8.len(raw)
        if not len or len < 3 or len > 24 or raw:find("%c") then
            return "Use de 3 a 24 caracteres."
        end
        local ok, filtered = pcall(function()
            return TextService:FilterStringAsync(raw, player.UserId):GetNonChatStringForBroadcastAsync()
        end)
        if not ok or not filtered or filtered == "" or filtered:find("#") then
            return "Nome indisponível. Tente outro ou use Gerar."
        end
        name = filtered
    else
        return "Use de 3 a 24 caracteres."
    end
    if player.Parent ~= Players then
        return
    end
    if sim.finished then
        return "O vale está mudando. Tente novamente."
    end
    local n, err = sim:found(player.UserId, player.Name, name, flag, o.culture)
    if n then
        sim:populate()
    end
    return err
end
event.OnServerEvent:Connect(function(p, o)
    if type(o) ~= "table" or busy[p] then
        return
    end
    if retired[p] then
        if retired[p] == "ready" and o.op == "replay" then
            retired[p], limit[p], pending[p] = nil, nil, nil
            event:FireClient(p, "reset")
        end
        return
    end
    if sim.results[p.UserId] then
        return
    end
    local n = sim.players[p.UserId]
    local now = os.clock()
    if pending[p] or (limit[p] or 0) > now then
        if not n then
            event:FireClient(p, "note", "Aguarde um instante e tente novamente.")
            return
        end
        local queue = pending[p] or {}
        local last = queue[#queue]
        if last and not last.append and last.op == "move" and not o.append and (o.op == "move" or o.op == "stop") then
            queue[#queue] = o
        elseif #queue < R.orderLimit then
            table.insert(queue, o)
        elseif o.op == "stop" then
            queue = { o }
        else
            event:FireClient(p, "note", "Aguarde o envio das ordens.")
        end
        pending[p] = queue
        return
    end
    limit[p] = now + (if not n then 1 else 0.095)
    local err
    if not n and o.op == "found" then
        busy[p] = true
        err = launch(p, o)
        if sim.players[p.UserId] then
            limit[p] = nil
        end
        busy[p] = nil
    elseif n then
        err = sim:order(n, o)
    end
    if err and p.Parent == Players then
        event:FireClient(p, "note", err)
    end
end)
Players.PlayerRemoving:Connect(function(p)
    busy[p], limit[p], pending[p] = nil, nil, nil
    retired[p] = nil
    local active = sim.players[p.UserId]
    sim:remove(p.UserId)
    sim.results[p.UserId] = nil
    if active then
        sim.checkVictory = true
    end
end)
local elapsed, frames = 0, 0
RunService.Heartbeat:Connect(function(dt)
    elapsed += math.min(dt, 0.35)
    while elapsed >= 0.1 do
        elapsed -= 0.1
        local now = os.clock()
        for player, queue in pending do
            if now >= (limit[player] or 0) then
                local order = table.remove(queue, 1)
                if #queue == 0 then
                    pending[player] = nil
                end
                local n = sim.players[player.UserId]
                if n then
                    limit[player] = now + 0.095
                    local err = sim:order(n, order)
                    if err then
                        event:FireClient(player, "note", err)
                    end
                end
            end
        end
        sim:step(0.1)
        frames += 1
        for _, p in Players:GetPlayers() do
            local result = sim.results[p.UserId]
            if result then
                local state = if sim.finished then "ready" else "waiting"
                if retired[p] ~= state then
                    if p.UserId == sim.winner then
                        event:FireClient(p, "state", sim:snapshot(sim.players[p.UserId]))
                    end
                    retired[p] = state
                    pending[p] = nil
                    event:FireClient(
                        p,
                        "result",
                        { win = p.UserId == sim.winner, reason = result, ready = sim.finished }
                    )
                end
                continue
            end
            local n = sim.players[p.UserId]
            if not n then
                continue
            end
            if frames % 2 == 0 then
                event:FireClient(p, "state", sim:snapshot(n))
            else
                -- Small intermediate updates only for this player's moving units.
                local units = {}
                for _, u in n.units do
                    if u.action == "walk" then
                        table.insert(units, { u.id, u.x, u.z, u.yaw })
                    end
                end
                if #units > 0 then
                    event:FireClient(p, "motion", { time = sim.time, units = units })
                end
            end
        end
        if sim.finished then
            sim = Sim.new(Random.new())
            frames, elapsed = 0, 0
        end
    end
end)
event.Parent = Shared

-- Never hold up the simulation or the nation editor during an asset request.
task.spawn(require(script.Parent.WoodlandLoader))
