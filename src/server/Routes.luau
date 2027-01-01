-- Weighted A* on eight-stud cells. The same grid drives every unit, including scouts.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local N = R.side
local Routes = {}
local offsets = { 1, -1, N, -N, N + 1, -N + 1, N - 1, -N - 1 }
function Routes.reserve(blocked, b, value)
    local w, d = R.dimension(b.kind, b.rot)
    for x = b.x - w / 2 + 4, b.x + w / 2 - 4, 8 do
        for z = b.z - d / 2 + 4, b.z + d / 2 - 4, 8 do
            blocked[R.cell(x, z)] = value
        end
    end
end
local function cost(x, z, gx, gz)
    local a, b = math.abs(gx - x), math.abs(gz - z)
    return math.max(a, b) + 0.4142 * math.min(a, b)
end
local function push(q, id, f, g)
    local j = #q + 1
    while j > 1 do
        local p = math.floor(j / 2)
        if q[p][2] <= f then
            break
        end
        q[j] = q[p]
        j = p
    end
    q[j] = { id, f, g }
end
local function pop(q)
    local first, last = q[1], table.remove(q)
    if #q > 0 then
        local j = 1
        while j * 2 <= #q do
            local k = j * 2
            if q[k + 1] and q[k + 1][2] < q[k][2] then
                k += 1
            end
            if last[2] <= q[k][2] then
                break
            end
            q[j] = q[k]
            j = k
        end
        q[j] = last
    end
    return first[1], first[3]
end
-- Each group shares a reverse distance field. This bounds the cost of a long march
-- to a single flood, even when all 45 units are sent into a lake or a mountain.
local function nearest(blocked, x, z)
    local start = R.cell(x, z)
    if not blocked[start] then
        return start
    end
    local best, dist = nil, math.huge
    for r = 1, 48 do
        for j = -r, r do
            for _, side in { -r, r } do
                for k = 1, 2 do
                    local a = x + (if k == 1 then j else side) * 8
                    local b = z + (if k == 1 then side else j) * 8
                    local i = R.cell(a, b)
                    if math.abs(a) < R.half and math.abs(b) < R.half and not blocked[i] then
                        local d = R.dist(x, z, a, b)
                        if d < dist then
                            best, dist = i, d
                        end
                    end
                end
            end
        end
        if best then
            return best
        end
    end
    return start
end
function Routes.group(blocked, units, x, z)
    local goal = nearest(blocked, x, z)
    local distance = { [goal] = 0 }
    local queue = { goal }
    local head = 1
    local remaining, starts = 0, {}
    for _, u in units do
        local i = R.cell(u.x, u.z)
        if not starts[i] then
            remaining += 1
            starts[i] = true
        end
    end
    while head <= #queue and remaining > 0 do
        local i = queue[head]
        head += 1
        if starts[i] then
            remaining -= 1
        end
        local d = distance[i] + 1
        for _, j in { i - 1, i + 1, i - N, i + N } do
            if j < 1 or j > N * N or distance[j] or blocked[j] then
                continue
            end
            if (j == i - 1 and i % N == 1) or (j == i + 1 and i % N == 0) then
                continue
            end
            distance[j] = d
            queue[#queue + 1] = j
        end
    end
    local claimed, paths = {}, {}
    for _, u in units do
        local i = R.cell(u.x, u.z)
        local track = {}
        if not distance[i] then
            -- Units between cells may have rounded into a freshly placed obstacle.
            for _, off in offsets do
                if distance[i + off] and math.abs((i + off - 1) % N - (i - 1) % N) <= 1 then
                    i += off
                    table.insert(track, i)
                    break
                end
            end
        end
        while distance[i] and distance[i] > 0 do
            local nextCell, score = nil, 0
            for k, off in offsets do
                local j = i + off
                if not distance[j] or distance[j] >= distance[i] or math.abs((j - 1) % N - (i - 1) % N) > 1 then
                    continue
                end
                local weight = distance[i] - distance[j]
                if k > 4 then
                    local dx = (j - 1) % N - (i - 1) % N
                    if blocked[i + dx] or blocked[j - dx] then
                        continue
                    end
                    weight /= 1.4142
                end
                if weight > score then
                    nextCell, score = j, weight
                end
            end
            if not nextCell then
                break
            end
            table.insert(track, nextCell)
            i = nextCell
        end
        local path = {}
        -- Branch into neighboring slots on approach instead of stacking on one point.
        local idx = #track
        while idx > 0 and claimed[track[idx]] do
            local center = track[idx]
            local alternative = nil
            for k = 1, 4 do
                local j = center + offsets[k]
                if distance[j] and not claimed[j] and math.abs((j - 1) % N - (center - 1) % N) <= 1 then
                    alternative = j
                    break
                end
            end
            if alternative then
                table.insert(path, alternative)
                claimed[alternative] = true
                break
            end
            idx -= 1
        end
        if idx > 0 then
            claimed[track[idx]] = true
        end
        for j = idx, 1, -1 do
            table.insert(path, track[j])
        end
        paths[u.id] = path
    end
    return paths
end

-- Stop next to a building/resource, or at the nearest reachable point for an order into water.
function Routes.find(blocked, u, x, z, object)
    local start = R.cell(u.x, u.z)
    local gx, gz = R.coords(if object then R.cell(x, z) else nearest(blocked, x, z))
    local w, d = 0, 0
    if object then
        if R.houses[object.kind] then
            w, d = R.dimension(object.kind, object.rot)
        else
            w, d = 8, 8
        end
        gx, gz = object.x, object.z
    end
    local queue, prev, score = {}, {}, { [start] = 0 }
    local best, remaining = start, math.huge
    push(queue, start, 0, 0)
    local count = 0
    while #queue > 0 and count < 10000 do
        local i, g = pop(queue)
        if score[i] ~= g then
            continue
        end
        count += 1
        local a, b = R.coords(i)
        local h = cost(a, b, gx, gz)
        if h < remaining then
            best, remaining = i, h
        end
        if math.abs(a - gx) <= w / 2 + 4 and math.abs(b - gz) <= d / 2 + 4 then
            best, remaining = i, 0
            break
        end
        local col = (i - 1) % N
        for k, off in offsets do
            local j = i + off
            if j < 1 or j > N * N or blocked[j] then
                continue
            end
            local dx = (j - 1) % N - col
            if math.abs(dx) > 1 then
                continue
            end
            if k > 4 and (blocked[i + dx] or blocked[j - dx]) then
                continue
            end
            local step = g + (if k > 4 then 11.3137 else 8)
            if step < (score[j] or math.huge) then
                local nx, nz = R.coords(j)
                prev[j], score[j] = i, step
                push(queue, j, step + 1.58 * cost(nx, nz, gx, gz), step)
            end
        end
    end
    if remaining > 0 and object then
        return nil
    end
    local path = {}
    while best ~= start do
        table.insert(path, best)
        best = prev[best]
    end
    return path
end
return Routes
