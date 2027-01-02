-- Weighted A* on eight-stud cells. The same grid drives every unit, including scouts.
local R = require(if script then game.ReplicatedStorage.Shared.Rules else "../shared/Rules")
local N = R.side
local Routes = {}
local offsets = { 1, -1, N, -N, N + 1, -N + 1, N - 1, -N - 1 }
function Routes.reserve(blocked, b, value)
    if b.kind == "road" then
        return
    end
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
                        local cx, cz = R.coords(i)
                        local d = R.dist(x, z, cx, cz)
                        if d < dist then
                            best, dist = i, d
                        end
                    end
                end
            end
        end
        if best and dist <= (r * 8) ^ 2 then
            return best
        end
    end
    return best or start
end
-- Fit oriented ranks to the reachable cells in the shared field. At a cliff,
-- the nearest free slot wins rather than sending a rank into the water.
local function ranks(units, queue, gx, gz, formation)
    local dx, dz = 0, 0
    for _, unit in units do
        dx += gx - unit.x
        dz += gz - unit.z
    end
    local angle = math.atan2(dz, dx)
    local fx, fz = math.cos(angle), math.sin(angle)
    local columns = if formation == 1
        then math.min(9, #units)
        elseif formation == 2 then math.min(2, #units)
        else math.ceil(math.sqrt(#units))
    local spacing = if formation == 3 then 16 else 8
    local result, used = {}, {}
    for i = 1, #units do
        local row = math.floor((i - 1) / columns)
        local across = ((i - 1) % columns - (math.min(columns, #units - row * columns) - 1) / 2) * spacing
        local back = (row - (math.ceil(#units / columns) - 1) / 2) * spacing
        local tx, tz = gx - fz * across - fx * back, gz + fx * across - fz * back
        local best, dist = nil, math.huge
        for j = 1, math.min(#queue, 1600) do
            local cell = queue[j]
            if not used[cell] then
                local a, b = R.coords(cell)
                local d = R.dist(a, b, tx, tz)
                if d < dist then
                    best, dist = cell, d
                end
            end
        end
        if not best then
            break
        end
        result[i], used[best] = best, true
    end
    return result
end
function Routes.group(blocked, units, x, z, formation)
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
    local minimum = if formation then math.min(1600, #units * 40) else #units * 2
    while head <= #queue and (remaining > 0 or #queue < minimum) do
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
    -- The destination stays at the center. Sort a small set of reachable cells into rings.
    local gx, gz = R.coords(goal)
    local offsetX, offsetZ = 0, 0
    if goal == R.cell(x, z) then
        offsetX, offsetZ = x - gx, z - gz
    end
    local slots, paths = {}, {}
    for j = 1, math.min(#units * 2, #queue) do
        table.insert(slots, queue[j])
    end
    table.sort(slots, function(a, b)
        local ax, az = R.coords(a)
        local bx, bz = R.coords(b)
        local da, db = R.dist(ax, az, gx, gz), R.dist(bx, bz, gx, gz)
        return da < db or (da == db and a < b)
    end)
    if formation then
        slots = ranks(units, queue, gx, gz, formation)
    end
    local rank = 0
    for _, u in units do
        local i = R.cell(u.x, u.z)
        rank += 1
        local slot = slots[rank] or goal
        local sx, sz = R.coords(slot)
        local targetX, targetZ = sx + offsetX, sz + offsetZ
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
        while distance[i] and distance[i] > 7 do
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
        -- Give each unit a separate approach, before it enters the destination area.
        local ax, az = R.coords(i)
        local path = {}
        if distance[i] then
            path = Routes.find(blocked, { x = ax, z = az }, targetX, targetZ)
            for j = #track, 1, -1 do
                table.insert(path, track[j])
            end
            if #path == 0 then
                table.insert(path, slot)
            end
            if path[1] == slot then
                path.x, path.z = targetX, targetZ
            end
        end
        paths[u.id] = path
    end
    return paths
end

-- Stop next to a building/resource, or at the nearest reachable point for an order into water.
function Routes.find(blocked, u, x, z, object, busy, limit)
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
        if R.houses[object.kind] and object.kind ~= "road" then
            gx += w % 16 / 2
            gz += d % 16 / 2
        end
    end
    local queue, prev, score = {}, {}, { [start] = 0 }
    local best, remaining = start, math.huge
    push(queue, start, 0, 0)
    local count = 0
    local fallback, deadline = nil, limit or 24000
    while #queue > 0 and count < deadline do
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
            if not busy or not busy[i] then
                best, remaining = i, 0
                break
            end
            -- Prefer a free approach for group work without searching the
            -- entire map when all sides of a tree are already occupied.
            if not fallback then
                fallback, deadline = i, math.min(count + 32, deadline)
            end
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
    if remaining > 0 and fallback then
        best, remaining = fallback, 0
    end
    if remaining > 0 and object then
        return nil
    end
    local path = {}
    local endpoint = best
    while best ~= start do
        table.insert(path, best)
        best = prev[best]
    end
    if not object and endpoint == R.cell(x, z) and not blocked[endpoint] then
        path.x, path.z = x, z
        if #path == 0 then
            path[1] = endpoint
        end
    end
    return path
end

-- Traverse every crossed cell of a segment, including both sides of exact
-- corner crossings. This permits straight walks without clipping through walls.
function Routes.clear(blocked, x, z, tx, tz)
    local i, last = R.cell(x, z), R.cell(tx, tz)
    if blocked[last] then
        return false
    end
    if i == last then
        return true
    end
    local dx, dz = tx - x, tz - z
    local ax, az = math.sign(dx), math.sign(dz)
    local cx, cz = R.coords(i)
    local nextX = if ax == 0 then math.huge else (cx + 4 * ax - x) / dx
    local nextZ = if az == 0 then math.huge else (cz + 4 * az - z) / dz
    local stepX, stepZ = 8 / math.abs(dx), 8 / math.abs(dz)
    local left = math.abs((i - 1) % N - (last - 1) % N)
    local down = math.abs(math.floor((i - 1) / N) - math.floor((last - 1) / N))
    while left + down > 0 do
        if down == 0 or (left > 0 and nextX < nextZ - 1e-7) then
            i += ax
            left -= 1
            nextX += stepX
        elseif left == 0 or nextZ < nextX - 1e-7 then
            i += az * N
            down -= 1
            nextZ += stepZ
        else
            if blocked[i + ax] or blocked[i + az * N] then
                return false
            end
            i += ax + az * N
            left -= 1
            down -= 1
            nextX += stepX
            nextZ += stepZ
        end
        if blocked[i] then
            return false
        end
    end
    return true
end
return Routes
