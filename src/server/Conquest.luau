-- Sovereignty, relations and occupation are decided on the server.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local Routes = require(if script then script.Parent.Routes else "./Routes")
local D = require(if script then script.Parent.Development else "./Development")
local C = {}

function C.notify(n, text)
    if n.bot then
        return
    end
    n.noticeId = (n.noticeId or 0) + 1
    n.notice = text
end

function C.hostile(n, p)
    return p and n ~= p and n.ally ~= p.id and (not (n.bot or p.bot) or n.wars[p.id] == true)
end

function C.relation(n, p)
    if n.ally == p.id then
        return "ally"
    end
    return if C.hostile(n, p) then "war" else "neutral"
end

-- An alliance is a defensive pact with a single AI nation. Existing enemies
-- are inherited. No vision is shared and neutral armies are never splash targets.
function C.declare(sim, n, p)
    for _, a in { n, sim.players[n.ally] } do
        for _, b in { p, sim.players[p.ally] } do
            if a == b or a.ally == b.id or a.wars[b.id] then
                continue
            end
            a.wars[b.id], b.wars[a.id] = true, true
            for _, pair in { { a, b }, { b, a } } do
                local side, foe = pair[1], pair[2]
                local name = if side.contacts[foe.id] then foe.name else "uma nação desconhecida"
                C.notify(side, "Guerra com " .. name .. ". Proteja sua capital!")
            end
        end
    end
end

function C.relate(sim, n, op, id)
    local p = sim.players[id]
    if not p or not p.bot or not n.contacts[id] or n.bot then
        return "Visite primeiro uma nação da IA."
    end
    if C.relation(n, p) ~= "neutral" then
        return "Esse país já é aliado ou inimigo."
    end
    if op == "war" then
        C.declare(sim, n, p)
    else
        if n.ally or p.ally then
            return "Uma das nações já tem uma aliança."
        end
        local rival = false
        for _, other in sim.players do
            if other ~= p and other ~= n then
                rival = true
            end
        end
        if not rival then
            return "A última nação rival não aceita uma aliança."
        end
        n.ally, p.ally = p.id, n.id
        for _, other in sim.players do
            if other ~= p and other ~= n and (C.hostile(n, other) or C.hostile(p, other)) then
                C.declare(sim, n, other)
            end
        end
        C.notify(n, p.name .. " aceitou a aliança. Vocês compartilham inimigos.")
    end
    return nil
end

-- A defeated capital becomes a provincial post. It keeps its old territory
-- and reserves the original seat until the province leaves the game.
local function transfer(sim, old, new, b)
    table.remove(old.buildings, table.find(old.buildings, b))
    if b.kind == "hall" then
        Routes.reserve(sim.map.blocked, b, nil)
        b.kind, b.province = "post", old.seat
        Routes.reserve(sim.map.blocked, b, true)
    else
        for i, post in old.posts do
            if post.id == b.id then
                table.remove(old.posts, i)
                break
            end
        end
    end
    b.owner, b.siege = new.id, nil
    table.insert(new.buildings, b)
    D.complete(sim, new, b)
    sim.serial += 1
end

local function eliminate(sim, n, winner, voluntary)
    if winner then
        for j = #n.buildings, 1, -1 do
            local b = n.buildings[j]
            if (b.kind == "hall" or b.kind == "post") and b.progress == 1 then
                transfer(sim, n, winner, b)
            end
        end
        C.notify(winner, "Capital conquistada! " .. n.name .. " agora faz parte do seu território.")
    end
    if not n.bot then
        sim.results[n.id] = if voluntary
            then "Você se rendeu."
            else "Sua capital foi conquistada por " .. winner.name .. "."
    end
    sim:remove(n.id)
    if winner then
        sim.reserved[n.seat] = true
    end
    sim.checkVictory = true
end

function C.surrender(sim, n)
    -- Never let a client choose the beneficiary of a surrender.
    local hall = n.buildings[1]
    local winner = hall.siege and sim.players[hall.siege.side]
    if winner and (hall.siege.blocked or not C.hostile(n, winner)) then
        winner = nil
    end
    eliminate(sim, n, winner, true)
end

function C.check(sim)
    if not sim.checkVictory then
        return
    end
    sim.checkVictory = nil
    local humans, count, last = 0, 0, nil
    for _, p in sim.players do
        count += 1
        if not p.bot then
            humans += 1
            last = p
        end
    end
    if humans == 0 or count == 1 or (count == 2 and last and last.ally) then
        sim.finished = true
        if last then
            sim.results[last.id] = if last.ally
                then "Vitória em aliança com " .. sim.players[last.ally].name .. "!"
                else "Sua nação domina o vale!"
            sim.winner = last.id
        end
    end
end

local function pressure(sim, n, b, dt)
    local rule = R.capture[b.kind]
    local defending, contested = false, false
    local side
    for _, p in sim.players do
        local guard = n == p or n.ally == p.id
        if not guard and not C.hostile(n, p) then
            continue
        end
        local total = 0
        for _, u in p.units do
            if u.hp and u.hp > 0 and R.dist(u.x, u.z, b.x, b.z) <= rule.radius ^ 2 then
                total += 1
            end
        end
        if total == 0 then
            continue
        end
        if guard then
            defending = true
        elseif total >= rule.minimum then
            if side and side.ally ~= p.id then
                contested = true
            end
            if not side or (side.bot and not p.bot) then
                side = p
            end
        end
    end
    local s = b.siege
    if s and (not side or side.id ~= s.side) then
        s.elapsed = math.max(0, s.elapsed - 2 * dt)
        s.blocked = true
        if s.elapsed <= 0 then
            b.siege = nil
        end
        return
    end
    if not side then
        return
    end
    if not s then
        s = { side = side.id, elapsed = 0 }
        b.siege = s
        C.notify(
            n,
            if b.kind == "hall" then "Capital sob cerco! Envie tropas para o centro." else "Um posto está sob ataque!"
        )
    end
    s.blocked = defending or contested
    if not s.blocked then
        s.elapsed += dt
    end
    if s.elapsed + 1e-6 >= rule.seconds then
        return side
    end
end

-- Finish damage first, so casualties cannot capture on their final tick.
-- Defer transfers while iterating and revalidate both participants.
function C.step(sim, dt)
    local pending = {}
    for _, n in sim.players do
        for _, b in n.buildings do
            if R.capture[b.kind] and b.progress == 1 then
                local winner = pressure(sim, n, b, dt)
                if winner then
                    table.insert(pending, { n, b, winner })
                end
            end
        end
    end
    for _, v in pending do
        local n, b, winner = v[1], v[2], v[3]
        if sim.players[n.id] ~= n or sim.players[winner.id] ~= winner or b.owner ~= n.id then
            continue
        end
        if b.kind == "hall" then
            eliminate(sim, n, winner)
        else
            transfer(sim, n, winner, b)
            C.notify(winner, "Posto capturado. Sua fronteira avançou.")
            C.notify(n, "Você perdeu um posto avançado.")
        end
    end
    C.check(sim)
end
return C
