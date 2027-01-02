-- Local ambient animals stay within a revealed patch. No server population,
-- harvesting or unit targeting. Remove them immediately when sight is lost.
local A = require(script.Parent.Art)
local R = require(game.ReplicatedStorage.Shared.Rules)
local Field = require(script.Parent.Field)
local Wildlife = {}
local animals = {}
local F, T = CFrame.new, CFrame.Angles

local function clear(land, x, z)
    local y = R.elevation(land.data, x, z)
    if not y or y < 0 or y > 9 or R.onBridge(x, z) then
        return false
    end
    for _, n in land.resources[R.tile(x, z)] or {} do
        if R.dist(x, z, n.x, n.z) < 7 ^ 2 then
            return false
        end
    end
    for _, b in land.structures or {} do
        local w, d = R.dimension(b.kind, b.rot)
        if math.abs(b.x - x) < w / 2 + 4 and math.abs(b.z - z) < d / 2 + 4 then
            return false
        end
    end
    return true
end
local function make(land, parent, t, x, z)
    local deer = land.biomes[t] == "taiga" or (t % 3 == 1 and land.biomes[t] ~= "steppe")
    local m = A.model(if deer then "Cervo" else "Lebre")
    local rig = Field.animal(m, if deer then "stag" else "hare", if deer then 0.69 else 0.77)
    if not rig then
        m:Destroy()
        return
    end
    m.Parent = parent
    return { model = m, rig = rig, deer = deer, x = x, z = z }
end

function Wildlife.step(land, parent, focus, hx, hz)
    local count = 0
    for t, v in animals do
        if not land.seen[t] or R.dist(focus.X, focus.Z, v.x, v.z) > 205 ^ 2 or not clear(land, v.x, v.z) then
            v.model:Destroy()
            animals[t] = nil
        else
            count += 1
        end
    end
    local budget = 2
    for t in land.seen do
        if count >= 9 or budget == 0 then
            break
        end
        if animals[t] or (t * 37 + math.floor(t / 64) * 13) % 8 ~= 0 then
            continue
        end
        local x, z = R.origin(t)
        x += 16
        z += 16
        if R.dist(x, z, focus.X, focus.Z) > 168 ^ 2 or R.dist(x, z, hx, hz) < 74 ^ 2 then
            continue
        end
        if clear(land, x, z) and clear(land, x - 5, z) and clear(land, x + 5, z) then
            animals[t] = make(land, parent, t, x, z)
            budget -= 1
            count += 1
        end
    end
end

function Wildlife.draw(land)
    local now = os.clock()
    for t, v in animals do
        if not land.seen[t] then
            v.model:Destroy()
            animals[t] = nil
            continue
        end
        local phase = now * 0.48 + t * 2.37
        local speed = math.cos(phase)
        local x, z = v.x + 5 * math.sin(phase), v.z + 2.2 * math.cos(phase)
        local yaw = math.atan2(-5 * speed, 2.2 * math.sin(phase))
        if not v.heightAt or now - v.heightAt > 0.15 then
            v.elevation = land.height(x, z)
            v.heightAt = now
        end
        local y = v.elevation
        local hop = if v.deer then 0 else math.max(0, math.sin(phase * 16)) * 0.53
        Field.gait(
            v.rig,
            F(x, y + hop, z) * T(0, yaw, 0) * T(-hop * 0.29, 0, 0),
            phase * 9,
            0.49 + 0.35 * math.abs(speed)
        )
    end
end
return Wildlife
