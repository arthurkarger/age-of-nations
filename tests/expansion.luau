local Sim = require("../src/server/Simulation")
local D = require("../src/server/Development")
local R = require("../src/shared/Rules")
local sim = Sim.new()
local n = sim:found(1, "a", "Sul", { 1, 2, 3, 4 }, 4)
local other = sim:found(2, "b", "Norte", { 4, 3, 2, 1 }, 3)
local a = n.units[1]
local function advance(seconds)
    for _ = 1, math.round(seconds * 10) do
        sim:step(0.1)
    end
end
local function order(o)
    o.ids = o.ids or { a.id }
    local err = sim:order(n, o)
    assert(not err, err)
end
local function build(kind, x, z, queue, rot)
    order({ op = "build", kind = kind, x = n.x + x, z = n.z + z, rot = rot or 0, append = queue })
    return n.buildings[#n.buildings]
end
local function move(x, z, queue)
    order({ op = "move", x = n.x + x, z = n.z + z, append = queue })
end
local function close(x, y)
    return math.abs(x - y) < 0.001
end
local initial = sim:snapshot(n)
assert(#initial.contacts == 0 and #initial.posts == 0 and initial.budget.net == 102)
assert(sim:order(n, { op = "tax", kind = 4 }) and sim:order(n, { op = "tax", kind = "2" }))
order({ op = "tax", kind = 1 })
advance(10)
assert(n.cash == 1011 and n.food == 298)
assert(D.harvest(n, { kind = "tree" }) == 24)
order({ op = "tax", kind = 3 })
advance(10)
assert(n.cash == 1040 and D.harvest(n, { kind = "tree" }) == 16)
order({ op = "tax", kind = 2 })
print("PASS rates, yields, taxes, food and upkeep")
move(0, 40)
move(24, 40, true)
move(16, 64, true)
assert(#a.orders == 2)
advance(1.8)
assert(a.z >= n.z + 39.99 and a.x < n.x + 20)
advance(5)
assert(#a.orders == 0 and a.action == "idle" and close(a.z, n.z + 64) and close(a.x, n.x + 16))
move(-24, 72)
for i = 1, 8 do
    move(0, 20 + i, true)
end
assert(sim:order(n, { op = "move", ids = { a.id }, x = n.x, z = n.z, append = true }))
order({ op = "stop" })
assert(not a.job and #a.orders == 0)
local tree = R.cell(n.x - 44, n.z - 20)
order({ op = "gather", id = tree })
move(-32, 40, true)
local sawLoad = false
for _ = 1, 200 do
    advance(0.1)
    if a.carry == "tree" then
        sawLoad = true
    end
end
assert(sawLoad and not a.carry and n.stock == 520 and a.action == "idle" and close(a.x, n.x - 32))
print("PASS ordered destinations, limits, cancellation and finishing a delivery")
assert(D.site(sim, n, "post", n.x, n.z + 48, 0))
assert(D.site(sim, n, "home", n.x, n.z + 144, 0))
local outpost = build("post", 0, 104)
assert(#n.posts == 0 and D.site(sim, n, "home", n.x, n.z + 144, 0))
advance(31)
local visible = sim:snapshot(n)
assert(outpost.progress == 1 and #visible.posts == 1 and #visible.terrain > 0 and #visible.borders > 80)
local distant = sim:snapshot(other)
assert(#distant.posts == 0 and #distant.buildings == 1 and not other.view[R.tile(outpost.x, outpost.z)])
local homeX, homeZ
for dz = 136, 168, 8 do
    for dx = -48, 48, 8 do
        if not D.site(sim, n, "home", n.x + dx, n.z + dz, 0) then
            homeX, homeZ = dx, dz
            break
        end
    end
    if homeX then
        break
    end
end
assert(homeX)
local home = build("home", homeX, homeZ)
advance(32)
assert(home.progress == 1 and n.cap == 20)
print("PASS post completion, expanded vision and construction outside original border")
n.stock = 5000
n.cash = 5000
local saw = build("sawmill", -40, 0)
local mine = build("mine", 40, 0, true)
assert(#a.orders == 1 and mine.progress == 0)
advance(55)
assert(saw.progress == 1 and mine.progress == 1)
assert(D.harvest(n, sim.map.nodes[tree]) == 30)
assert(D.harvest(n, sim.map.nodes[R.cell(n.x + 52, n.z - 28)]) == 30)
local mill = build("mill", -40, 64)
local market = build("market", 0, -56, true)
assert(sim:order(n, { op = "sell", id = market.id }))
advance(65)
assert(mill.progress == 1 and market.progress == 1)
assert(D.harvest(n, { kind = "farm", x = n.x - 40, z = n.z + 44 }) == 24)
assert(D.harvest(n, { kind = "farm", x = n.x + 80, z = n.z }) == 16)
local cash, stock = n.cash, n.stock
assert(sim:order(other, { op = "sell", id = market.id }))
order({ op = "sell", id = market.id })
assert(n.cash == cash + 75 and n.stock == stock - 50)
assert(sim:order(n, { op = "sell", id = mill.id }))
local road = build("road", 0, 48)
advance(20)
assert(
    road.progress == 1 and D.roadBonus(sim, road.x, road.z) == 1.4 and D.roadBonus(sim, road.x, road.z + 6) == 1
)
assert(not sim.map.blocked[R.cell(road.x, road.z)])
move(-12, 48)
advance(5)
move(12, 48)
advance(1)
assert(close(a.x, n.x + 9))
for _, b in R.bridges do
    for x = b.x - b.width / 2 + 4, b.x + b.width / 2, 8 do
        for z = b.z - 4, b.z + 4, 8 do
            assert(not sim.map.blocked[R.cell(x, z)] and R.onBridge(x, z))
        end
    end
    assert(R.elevation(sim.map.sectors, b.x, b.z) < -4)
end
print("PASS six new buildings, market ownership, production, road speed and bridges")
local t = sim.map.nodes[tree]
t.left = 1
order({ op = "gather", id = tree, ids = { a.id, n.units[2].id } })
advance(20)
assert(t.left == 0 and not sim.map.nodes[tree])
assert(a.target ~= t and n.units[2].target ~= t and (a.job or n.units[2].job))
local p = other.units[6]
p.x, p.z = outpost.x, outpost.z + 36
local packet = sim:snapshot(other)
assert(#packet.contacts == 1 and not packet.contacts[1].cash)
for _, u in packet.units do
    if u.owner ~= other.id then
        assert(not u.queued and not u.load)
    end
end
sim:remove(n.id)
assert(D.roadBonus(sim, road.x, road.z) == 1 and not other.contacts[1])
print("PASS concurrent depletion, renewed gathering, contact at outpost and cleanup")
