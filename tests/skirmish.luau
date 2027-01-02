local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local V = require("../src/server/Vision")
local Combat = require("../src/server/Combat")
-- Vary the actual assignment of the six starting regions as well as the terrain.
local total = 0
for _, seed in { 173, 2345, 25016, 898, 468712, 9876543, 137204, 534, 123456, 786458, 9999999, 1 } do
    local state = seed
    local rng = {}
    function rng:NextInteger(a, b)
        state = state * 48271 % 2147483647
        return a + state % (b - a + 1)
    end
    local sim = Sim.new(rng, seed)
    local human = assert(sim:found(1, "P", "Vale", { 1, 1, 1, 1 }, 1))
    sim:populate()
    local initial = sim:snapshot(human)
    assert(initial.bots == 2 and #initial.contacts == 0 and #initial.buildings == 1)
    local explored, war, march, siege = false, false, false, false
    for _, n in sim.players do
        assert(n.cash == 1000 and n.food == 300 and n.stock == 500 and #n.units == 6)
        if n.bot then
            assert(not next(n.bot.memory))
        end
    end
    for tick = 1, 10800 do
        sim:step(0.1)
        if tick % 10 == 0 then
            if sim.players[1] then
                human.view = V.sight(human)
                V.discover(sim, human)
                if human.buildings[1].siege then
                    siege = true
                end
            end
            for _, n in sim.players do
                if not n.bot then
                    continue
                end
                assert(
                    n.cash >= 0 and n.stock >= 0 and n.food >= 0 and #n.units + Combat.reserved(n) <= R.maxPopulation
                )
                if next(n.bot.memory) then
                    explored = true
                end
                if next(n.wars) then
                    assert(tick >= 1800, "unprovoked early attack")
                    war = true
                end
                if n.bot.target then
                    assert(n.wars[n.bot.target] and n.bot.memory[n.bot.target], "no blind invasions")
                    march = true
                end
                if tick == 1800 then
                    local types = {}
                    for _, b in n.buildings do
                        if b.progress == 1 then
                            types[b.kind] = true
                        end
                    end
                    assert(types.farm and types.home and types.post and types.barracks, "missing city " .. seed)
                    local army = {}
                    for _, u in n.units do
                        army[u.kind] = true
                    end
                    assert(army.cavalry and army.cannon and army.musketeer)
                end
            end
        end
        if sim.finished then
            break
        end
    end
    print("Seed", seed, "seat", human.seat, "siege", siege, "end", sim.finished, math.floor(sim.time))
    assert(explored and war and march)
    if sim.finished and sim.results[1] and siege then
        total += 1
    end
end
assert(total == 12, "An undefended capital should eventually fall")
print("PASS 12 skirmishes, economies, scouting, declarations, invasions. Capitals lost", total)
