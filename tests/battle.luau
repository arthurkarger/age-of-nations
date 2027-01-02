local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local Routes = require("../src/server/Routes")
local sim = Sim.new()
local a = sim:found(1, "Alice", "Vale", { 1, 1, 1, 1 }, 1)
local b = sim:found(2, "Ben", "Alto", { 2, 1, 1, 1 }, 2)
local c = sim:found(3, "Cora", "Costa", { 3, 1, 1, 1 }, 3)
local function advance(t)
    for j = 1, math.round(10 * t) do
        sim:step(0.1)
    end
end
local function order(n, o)
    local err = sim:order(n, o)
    assert(not err, err)
end
local function train(n, k, barracks)
    order(n, { op = "train", kind = k, id = barracks.id })
end
local function attack(n, u, target)
    return sim:order(n, { op = "attack", ids = { u.id }, id = target.id })
end
local function stop(n, u)
    order(n, { op = "stop", ids = { u.id } })
end
for _, n in { a, b } do
    sim:snapshot(n)
    order(n, { op = "build", kind = "barracks", x = n.x - 64, z = n.z, rot = 0, ids = { n.units[1].id } })
    assert(sim:order(n, { op = "train", kind = "cannon", id = n.buildings[2].id }))
end
advance(26)
local fort, enemy = a.buildings[2], b.buildings[2]
assert(fort.progress == 1 and enemy.progress == 1)
assert(sim:order(a, { op = "train", kind = "musketeer", id = enemy.id }))
assert(sim:order(a, { op = "train", kind = "musketeer" }))
for _, n in { a, b } do
    for _, k in { "musketeer", "cavalry", "cannon" } do
        train(n, k, n.buildings[2])
    end
    n.cap = 9
    assert(sim:order(n, { op = "train", kind = "worker" }))
    assert(sim:snapshot(n).reserved == 3)
end
advance(38)
local mus, horse, gun = a.units[7], a.units[8], a.units[9]
local foe, rider, art = b.units[7], b.units[8], b.units[9]
assert(gun.kind == "cannon" and gun.hp > 0 and sim:snapshot(a).reserved == 0)
assert(R.dist(mus.x, mus.z, fort.x, fort.z) < 30 ^ 2)
assert(attack(a, gun, foe) and attack(a, gun, mus) and attack(a, a.units[1], mus))
print("PASS barracks, unit costs, training permissions, hidden and friendly targets")
local function pos(u, x, z)
    u.x, u.z = a.x + x, a.z + z
end
pos(gun, 0, 84)
pos(mus, 0, -32)
pos(horse, -18, 81)
pos(foe, 22, 82)
pos(rider, 27, 84)
pos(art, 30, 84)
pos(b.units[1], 25, 84)
sim:snapshot(a)
assert(attack(a, gun, b.units[1]))
assert(not attack(a, gun, foe))
advance(0.6)
assert(foe.hp == 42 and rider.hp == 117 and art.hp == 87)
assert(gun.hp == 115 and horse.hp == 145)
local shots = sim:snapshot(a).shots
assert(#shots == 1 and shots[1].source == gun.id)
assert(#sim:snapshot(a).shots == 0 and #sim:snapshot(c).shots == 0)
assert(not attack(a, gun, foe))
advance(0.6)
assert(foe.hp == 42)
foe.x, foe.z = b.x, b.z + 32
sim:snapshot(a)
advance(0.1)
assert(not gun.target)
print("PASS splash, reload, single delivery of events, retreat into fog")
pos(horse, 25, 84)
assert(not attack(a, horse, art))
advance(0.4)
assert(art.hp == 41)
advance(1.4)
assert(art.hp == 0 and #b.units == 8)
pos(mus, 0, 45)
pos(rider, 0, 51)
assert(not attack(a, mus, rider))
advance(2.6)
assert(rider.hp <= 85)
sim:remove(b.id)
advance(1)
assert(not horse.target)
stop(a, mus)
order(a, { op = "drill", ids = { mus.id }, x = a.x + 12, z = a.z + 40 })
advance(2.6)
assert(not mus.job)
local before = sim.shotId
assert(sim:order(a, { op = "drill", ids = { mus.id }, x = b.x, z = b.z }))
advance(2)
assert(before == sim.shotId)
print("PASS mounted attack, casualties, anti-cavalry damage and practice")
-- A visible enemy barracks may be besieged without targeting its capital.
local old = c.buildings[1]
gun.x, gun.z = c.x + 40, c.z + 8
sim:snapshot(a)
assert(attack(a, gun, old))
order(c, { op = "build", kind = "barracks", x = c.x + 64, z = c.z, rot = 0, ids = { c.units[1].id } })
advance(24)
local target = c.buildings[2]
sim:snapshot(a)
assert(not attack(a, gun, target))
target.hp = 90
train(c, "cannon", target)
local cash = c.cash
advance(0.6)
assert(#c.buildings == 1 and c.cash == cash + 140 and target.hp == 0)
assert(not sim.map.blocked[R.cell(target.x, target.z)])
print("PASS artillery, siege cleanup and refund")
local troops = {}
for i = 1, 8 do
    table.insert(troops, { id = i, x = -40, z = i * 8 - 36 })
end
local function bounds(formation)
    local paths = Routes.group({}, troops, 164, 4, formation)
    local xs, zs, used = {}, {}, {}
    for _, p in paths do
        assert(not used[p[1]])
        used[p[1]] = true
        table.insert(xs, p.x)
        table.insert(zs, p.z)
    end
    return math.max(unpack(xs)) - math.min(unpack(xs)), math.max(unpack(zs)) - math.min(unpack(zs))
end
local x1, z1 = bounds(1)
local x2, z2 = bounds(2)
local x3, z3 = bounds(3)
assert(z1 >= 48 and x1 <= 8 and x2 > z2 and z3 >= 28 and x3 >= 28)
print("PASS oriented line, column and dispersed slots")
