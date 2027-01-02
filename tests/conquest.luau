local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local C = require("../src/server/Conquest")
local D = require("../src/server/Development")
local V = require("../src/server/Vision")

local function add(s, i)
    return assert(s:found(i, "P" .. i, "Nação " .. i, { i, 1, 1, 1 }, i % 4 + 1))
end
local function ok(s, n, o)
    local err = s:order(n, o)
    assert(not err, err)
end
local function advance(s, seconds)
    for _ = 1, math.round(seconds * 10) do
        s:step(0.1)
    end
end
local function construct(s, n, k, x, z)
    ok(s, n, { op = "build", kind = k, x = n.x + x, z = n.z + z, rot = 0, ids = { n.units[1].id } })
    local b = n.buildings[#n.buildings]
    advance(s, 32)
    assert(b.progress == 1, k)
    return b
end
local function troops(s, n, types)
    local b = construct(s, n, "barracks", -64, 0)
    local ids = {}
    for _, k in types do
        ok(s, n, { op = "train", id = b.id, kind = k })
    end
    advance(s, 53)
    for _, u in n.units do
        if u.hp then
            table.insert(ids, u.id)
        end
    end
    assert(#ids == #types)
    return ids
end
local function siege(s, n, b)
    for i = 7, 9 do
        n.units[i].x, n.units[i].z = b.x + (i - 8) * 8, b.z + 28
    end
    s:snapshot(n)
end
do
    local s = Sim.new()
    local a, b, other = add(s, 1), add(s, 2), add(s, 3)
    local ids = troops(s, a, { "musketeer", "cavalry", "cannon" })
    local post = construct(s, b, "post", 104, 0)
    local h = b.buildings[1]
    assert(s:order(a, { op = "capture", id = h.id, ids = ids }), "hidden capital")
    assert(s:order(b, { op = "capture", id = h.id, ids = { b.units[6].id } }))
    local first = a.units[7]
    first.x, first.z = post.x + 60, post.z + 4
    a.view = V.sight(a)
    ok(s, a, { op = "capture", id = post.id, ids = { first.id } })
    advance(s, 7)
    assert(post.siege and not post.siege.blocked and post.owner == b.id)
    local w = b.units[2]
    w.x, w.z, w.load, w.cargo = post.x - 50, post.z + 4, 10, "stock"
    -- Worker approaching a depot that changes hands must return home.
    advance(s, 7)
    ok(s, b, { op = "assist", id = post.id, ids = { w.id } })
    advance(s, 3)
    assert(post.owner == a.id and #a.posts == 1 and #b.posts == 0)
    assert(w.target ~= post)
    assert(R.contains(a, post.x + 55, post.z) and not R.contains(b, post.x + 55, post.z))
    assert(D.site(s, b, "home", post.x, post.z + 32, 0))
    assert(not D.site(s, a, "home", post.x + 40, post.z, 0))
    assert(not D.site(s, b, "home", b.x - 64, b.z, 0))
    assert(not s:snapshot(other).contacts[1])
    local packet = s:snapshot(a)
    assert(packet.borders and #packet.posts == 1)
    advance(s, 4)
    assert(w.load == 0)
    print("PASS contested territory, outpost ownership, supply rerouting and fog")

    siege(s, a, h)
    -- A scout cannot count as a third besieger. Frozen military responses
    -- below isolate contest and decay from damage and movement.
    a.units[9].x = h.x + 57
    C.step(s, 1)
    assert(not h.siege)
    siege(s, a, h)
    C.step(s, 7)
    assert(h.siege.elapsed == 7)
    local guard = { x = h.x + 30, z = h.z, kind = "cavalry", hp = 145 }
    table.insert(b.units, guard)
    C.step(s, 4)
    assert(h.siege.blocked and h.siege.elapsed == 7)
    table.remove(b.units)
    a.units[9].x = h.x + 80
    C.step(s, 1)
    assert(h.siege.elapsed == 5)
    siege(s, a, h)
    C.step(s, 24.9)
    assert(s.players[b.id])
    C.step(s, 0.1)
    assert(not s.players[b.id] and s.results[2] and not s.finished)
    assert(h.kind == "post" and h.owner == a.id and h.province == b.seat and s.reserved[b.seat])
    assert(R.contains(a, b.x - 120, b.z))
    assert(s:order(b, { op = "train", kind = "worker" }))
    assert(s:order(other, { op = "surrender" }) and s.players[3])
    ok(s, other, { op = "surrender", confirm = true, id = 1 })
    assert(s.finished and s.winner == a.id and s.results[3] and #a.posts == 2)
    print("PASS minimum force, defender pause, decay, annexation, confirmed surrender and victory")
end
do
    local s = Sim.new()
    local a, b = add(s, 1), add(s, 2)
    local ids = troops(s, a, { "cannon" })
    local farm = construct(s, b, "farm", 0, -56)
    local home = construct(s, b, "home", 64, 0)
    assert(b.cap == 20)
    local u = a.units[7]
    local worker = b.units[2]
    ok(s, b, { op = "assist", id = farm.id, ids = { worker.id } })
    ok(s, b, { op = "assist", id = farm.id, ids = { worker.id }, append = true })
    for _, target in { farm, home } do
        u.x, u.z = target.x + 4, target.z - 40
        s:snapshot(a)
        ok(s, a, { op = "attack", ids = ids, id = target.id })
        advance(s, 15)
        assert(target.hp == 0 and not s.map.blocked[R.cell(target.x, target.z)])
    end
    assert(worker.target ~= farm and not worker.job and b.cap == 15)
    print("PASS razing farms, orphaned tasks, house capacity and path reopening")
end
do
    local s = Sim.new()
    local a = add(s, 1)
    s:populate()
    local b, c = s.players[-100001], s.players[-100002]
    assert(s:order(a, { op = "ally", id = b.id }) and s:order(a, { op = "war", id = c.id }))
    assert(not C.hostile(a, b) and not next(a.contacts))
    local scout = a.units[6]
    scout.x, scout.z = b.x + 24, b.z + 16
    local contact = s:snapshot(a).contacts[1]
    assert(contact.ai and contact.relation == "neutral" and contact.canAlly and not contact.x)
    ok(s, a, { op = "ally", id = b.id })
    assert(s:order(a, { op = "war", id = b.id }))
    scout.x, scout.z = c.x + 28, c.z + 24
    s:snapshot(a)
    assert(s:order(a, { op = "ally", id = c.id }))
    ok(s, a, { op = "war", id = c.id })
    assert(C.hostile(c, a) and C.hostile(c, b) and not C.hostile(b, a))
    local ids = troops(s, a, { "cannon" })
    local gun = a.units[7]
    gun.x, gun.z = c.x + 72, c.z + 24
    local ally, enemy = b.units[#b.units], c.units[#c.units]
    assert(ally.hp and enemy.hp)
    ally.x, ally.z = c.x + 24, c.z + 22
    enemy.x, enemy.z = c.x + 24, c.z + 24
    s:snapshot(a)
    assert(s:order(a, { op = "attack", id = ally.id, ids = ids }))
    local hp = ally.hp
    ok(s, a, { op = "attack", id = enemy.id, ids = ids })
    -- Suppress bot orders to isolate splash from other military responses.
    s.campaign = false
    b.view, c.view = {}, {}
    advance(s, 0.6)
    assert(ally.hp == hp and enemy.hp < R.jobs[enemy.kind].hp)
    ok(s, c, { op = "surrender", confirm = true })
    assert(s.finished and s.winner == a.id)
    print("PASS AI contact, treaty, common enemies, friendly fire and joint victory")
end
do
    local s = Sim.new()
    add(s, 1)
    s:populate()
    for i = 2, 6 do
        add(s, i)
    end
    assert(not s.players[-100001] and not s.players[-100002])
    for i = 1, 6 do
        assert(s.players[i] and not s.players[i].bot)
    end
    print("PASS human players take priority in a six-nation server")
end
