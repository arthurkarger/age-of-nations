local R = require("../src/shared/Rules")
local Atlas = require("../src/server/Atlas")
local Routes = require("../src/server/Routes")
local first
local routes, failures = 0, 0
for _, seed in { 173, 1, 2345, 25016, 898, 468712, 9876543, 137204, 534, 123456, 786458, 9999999 } do
    local map = Atlas.new(seed)
    local biomes, trees, mountains, water = {}, 0, 0, 0
    for i, sector in map.sectors do
        assert(#sector == 64)
        biomes[map.biomes[i]] = true
        if sector:byte(28) > 88 then
            mountains += 1
        end
        if sector:byte(28) < 60 then
            water += 1
        end
    end
    for _, node in map.nodes do
        if node.kind == "tree" then
            trees += 1
        end
    end
    assert(biomes.taiga and biomes.prairie and biomes.steppe)
    assert(trees > 3500 and water > 90 and mountains > 8)
    local signature = table.concat(map.sectors)
    if first then
        assert(first ~= signature)
    else
        first = signature
    end
    for j, s in map.seats do
        local wood, rock = 0, 0
        for _, node in map.nodes do
            if R.dist(s[1], s[2], node.x, node.z) < R.radius ^ 2 then
                if node.kind == "tree" then
                    wood += 1
                else
                    rock += 1
                end
            end
        end
        assert(wood == 46 and rock == 4, wood .. " trees, " .. rock .. " rocks")
        Routes.reserve(map.blocked, { kind = "hall", rot = 0, x = s[1], z = s[2] }, true)
    end
    for i, a in map.seats do
        for j, b in map.seats do
            if j == i then
                continue
            end
            local goal = R.cell(b[1] + 4, b[2] + 20)
            local path = Routes.find(map.blocked, { x = a[1] + 4, z = a[2] + 20 }, b[1] + 4, b[2] + 20)
            if not path or path[1] ~= goal then
                failures += 1
                print("Blocked", seed, i, j)
            end
            routes += 1
        end
    end
    for _, b in R.bridges do
        assert(R.elevation(map.sectors, b.x, b.z) < -4)
        for x = b.x - 60, b.x + 60, 8 do
            assert(not map.blocked[R.cell(x, b.z - 4)] and not map.blocked[R.cell(x, b.z + 4)])
        end
    end
    print(seed, trees, water, mountains)
end
assert(first == table.concat(Atlas.new(173).sectors))
assert(failures == 0, failures)
print("PASS seeded worlds, equal supplies, biomes, waterways and routes", routes)
