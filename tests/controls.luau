local Selection = require("../src/client/Selection")
local Motion = require("../src/client/Motion")
local Sim = require("../src/server/Simulation")
local R = require("../src/shared/Rules")
local Routes = require("../src/server/Routes")
local s = {}
local units = {}
for i, v in
    { { 1, "worker" }, { 1, "scout" }, { 2, "worker" }, { 1, "worker" }, { 1, "worker" }, { 1, "scout" } }
do
    units[i] = { u = { owner = v[1], kind = v[2] } }
end
local last = Selection.tap(s, units, 1, 1, false, 1)
assert(s[1] and not s[4])
last = Selection.tap(s, units, 1, 1, false, 1.25, last)
assert(not last and s[1] and s[4] and s[5] and not s[3] and not s[2])
last = Selection.tap(s, units, 1, 2, false, 2)
last = Selection.tap(s, units, 1, 2, false, 2.41, last)
assert(s[2] and not s[6])
last = Selection.tap(s, units, 1, 1, false, 2.45, last)
assert(s[1] and not s[4] and not s[2])
last = Selection.tap(s, units, 1, 4, true, 2.5, last)
assert(s[1] and s[4] and not s[5])
Selection.tap(s, units, 1, 3, false, 3)
assert(not s[3])
print("PASS taps, double taps, additive and foreign selections")
local sim = Sim.new()
local n = sim:found(1, "Test", "Nation", { 1, 2, 3, 4 }, 1)
local w = n.units[3]
local function testMove(list, x, z)
    local ids = {}
    for _, u in list do
        table.insert(ids, u.id)
    end
    local e = sim:order(n, { op = "move", ids = ids, x = x, z = z })
    assert(not e, e)
    for i = 1, 130 do
        sim:step(0.1)
        for _, u in list do
            assert(not sim.map.blocked[R.cell(u.x, u.z)], "Blocked")
        end
    end
    assert(math.abs(list[1].x - x) < 1e-5 and math.abs(list[1].z - z) < 1e-5, "Missed target")
    local seen = {}
    for _, u in list do
        local i = R.cell(u.x, u.z)
        assert(not seen[i], "Units overlapped at arrival")
        seen[i] = true
    end
end
testMove({ w }, w.x + 1.125, w.z - 0.17)
testMove({ w }, n.x - 1.73, n.z - 25.15)
testMove({ w }, n.x + 7, n.z + 32)
testMove({ n.units[1], n.units[5] }, n.x + 18.2, n.z + 42.4)
testMove({ unpack(n.units, 1, 5) }, n.x + 12.25, n.z - 50.65)
assert(not Routes.clear({ [R.cell(12, 4)] = true }, 4, 4, 20, 20))
assert(Routes.clear({}, 4, 4, 20, 20))
print("PASS exact destinations, sub-cell movement, obstruction, formation slots")
for _, fps in { 30, 60, 120 } do
    local track = Motion.new(0, 0, 0, 0, 0, "walk")
    local prev, lo, hi = 0, 1000, 0
    for frame = 1, 5 * fps do
        local t = frame / fps
        if frame % (fps / 10) == 0 then
            Motion.push(track, t, 15 * t, 0, 0, 0, "walk")
        end
        local x = Motion.step(track, 1 / fps)
        if t > 1 then
            lo = math.min(lo, (x - prev) * fps)
            hi = math.max(hi, (x - prev) * fps)
        end
        prev = x
    end
    print("Speed range", fps, lo, hi)
    assert(lo > 13.9 and hi < 16.1)
    for _ = 1, fps do
        prev = Motion.step(track, 1 / fps)
    end
    assert(prev == 75)
end
print("PASS constant marching speed and no extrapolation past the destination")
