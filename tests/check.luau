-- Run with luau tests/check.luau, no services or player accounts needed.
local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local Routes = require("../src/server/Routes")
local sim = Sim.new()
local function advance(seconds)
    for i = 1, seconds * 10 do
        sim:step(0.1)
    end
end
local function add(i)
    return sim:found(i, "User" .. i, "Nation" .. i, { i, 1, 2, 3 }, i % 2 + 1)
end
local function order(n, o)
    local err = sim:order(n, o)
    assert(not err, err)
end
local players = {}
for i = 1, 6 do
    local n = add(i)
    players[i] = n
    local s = sim:snapshot(n)
    assert(#s.contacts == 0 and #s.units == 6 and #s.buildings == 1 and #s.terrain > 0)
    assert(#sim:snapshot(n).terrain == 0)
    local resources = 0
    for _, t in s.nodes do
        resources += #t[2]
    end
    assert(resources >= 18)
    assert(n.units[6].kind == "scout" and s.year == 1800 and s.cap == 15)
end
assert(not add(7))
local a, b = players[1], players[2]
local worker, scout = a.units[1], a.units[6]
local function build(kind, x, z, j, rot)
    return { op = "build", ids = { a.units[j or 1].id }, kind = kind, x = a.x + x, z = a.z + z, rot = rot or 0 }
end
assert(sim:order(a, build("hall", 80, 0)))
assert(sim:order(a, build("home", 0, 0)))
assert(sim:order(a, build("farm", 128, 0)))
assert(sim:order(a, build("depot", -48, -16)))
assert(sim:order(a, build("home", 88, 0, 6)))
assert(sim:order(a, build("home", 0 / 0, 0)))
assert(sim:order(a, { op = "move", ids = { b.units[1].id }, x = 1, z = 2 }))
assert(sim:order(a, { op = "gather", ids = { worker.id }, id = R.cell(b.x - 44, b.z - 20) }))
assert(a.stock == 500 and a.cash == 1000)
order(a, build("home", 40, 0))
advance(6)
local house = a.buildings[2]
assert(house.progress > 0 and house.progress < 1)
order(a, { op = "stop", ids = { worker.id } })
local percent = house.progress
advance(1)
assert(house.progress == percent)
order(a, { op = "assist", id = house.id, ids = { worker.id, a.units[2].id } })
advance(9)
assert(a.cap == 20 and house.progress == 1)
order(a, build("depot", -40, 0, 2, 1))
order(a, build("farm", 0, 64, 3, 1))
order(a, { op = "train", kind = "worker" })
advance(24)
assert(a.buildings[3].progress == 1 and #a.units == 7 and a.buildings[4].progress == 1)
assert(a.food > 255)
local old = a.stock
local tree = R.cell(a.x - 44, a.z - 20)
order(a, { op = "gather", ids = { worker.id }, id = tree })
advance(2)
assert(a.stock == old)
advance(65)
assert(a.stock >= old + 140 and not sim.map.nodes[tree])
assert(sim:snapshot(a).year == 1801)
print("PASS economy, construction, recruitment, validation, harvesting")
for _, p in players do
    for _, q in players do
        if p == q then
            continue
        end
        local path = Routes.find(sim.map.blocked, p.units[6], q.x, q.z, q.buildings[1])
        assert(path and #path > 0, "Unreachable " .. p.name .. " to " .. q.name)
        for _, cell in path do
            assert(not sim.map.blocked[cell])
        end
    end
end
print("PASS all 30 inter-capital paths")
order(a, { op = "move", ids = { scout.id }, x = b.x + 32, z = b.z })
for i = 1, 120 do
    advance(1)
    sim:snapshot(a)
end
local contact = sim:snapshot(a)
assert(a.contacts[b.id] and not a.contacts[b.id].cash and not a.contacts[b.id].x)
assert(#contact.units > 7)
assert(not b.contacts[a.id])
order(a, { op = "move", ids = { scout.id }, x = a.x + 32, z = a.z })
advance(130)
local after = sim:snapshot(a)
assert(#after.units == 7 and #after.dim > 0 and #after.contacts > 0)
assert(a.explored[R.tile(b.x, b.z)] and not a.view[R.tile(b.x, b.z)])
sim:remove(b.id)
assert(not a.contacts[b.id] and add(7))
print("PASS first contact, stale sight, seat reuse")
local units = a.units
local ids = {}
for i = 1, 5 do
    ids[i] = units[i].id
end
order(a, { op = "move", ids = ids, x = 660, z = -304 })
advance(170)
local reached = {}
for _, id in ids do
    local u = units[id - 1]
    local cell = R.cell(u.x, u.z)
    assert(not sim.map.blocked[cell], "Formation walked into water")
    assert(R.dist(u.x, u.z, 660, -304) < 170 ^ 2, "Formation failed to reach the shore")
    reached[cell] = true
end
local count = 0
for _ in reached do
    count += 1
end
assert(count == 5, "Formation destinations overlap")
local saved = a.cash
assert(sim:order(a, { op = "train", kind = "hall" }))
assert(sim:order(a, { op = "move", ids = {}, x = 0, z = 0 }))
assert(sim:order(a, { op = "build", ids = { ids[1] }, kind = "farm", x = 0, z = math.huge, rot = 0 }))
assert(a.cash == saved)
a.cap = #a.units + 1
order(a, { op = "train", kind = "scout" })
assert(sim:order(a, { op = "train", kind = "worker" }))
advance(13)
assert(#a.units == a.cap and a.units[#a.units].kind == "scout")
print("PASS shared routing to water, invalid orders, reserved population")
