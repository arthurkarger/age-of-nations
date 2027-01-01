local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local sim = Sim.new()
local total = 0
local group = {}
for i = 1, 6 do
    group[i] = sim:found(i, "test" .. i, "country" .. i, { i, 1, 1, 1 }, 1)
end
for i, n in group do
    for j, g in group do
        if i == j then
            continue
        end
        local ids = {}
        for k, u in n.units do
            u.x = n.x + k * 8 - 20
            u.z = n.z + 20
            ids[k] = u.id
        end
        local x, z = g.x + 21.12, g.z + 20.51
        assert(not sim:order(n, { op = "move", ids = ids, x = x, z = z }))
        for t = 1, 2000 do
            sim:step(0.1)
            local done = true
            for _, u in n.units do
                assert(not sim.map.blocked[R.cell(u.x, u.z)], "Blocked " .. i .. " to " .. j)
                if u.action == "walk" then
                    done = false
                end
            end
            if done then
                break
            end
        end
        for _, u in n.units do
            if R.dist(u.x, u.z, x, z) > 20 ^ 2 then
                print("Stuck!", i, j, u.x, u.z, u.action, x, z)
            else
                total += 1
            end
        end
    end
end
print("Crossings", total)
assert(total == 180)
