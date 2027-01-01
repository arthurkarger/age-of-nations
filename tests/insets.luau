local fit = require("../src/shared/Insets")
local count = 0
for _, size in
    { { 284, 520 }, { 320, 630 }, { 390, 775 }, { 620, 290 }, { 720, 305 }, { 850, 350 }, { 1024, 733 }, {
        1536,
        652,
    }, {
        1920,
        1020,
    } }
do
    local w, h = table.unpack(size)
    for _, reserved in { 0, 128, 175, 235, 350, 470, w } do
        for _, height in { 0, 32, 36, 44, 58 } do
            local width = math.max(0, w - reserved)
            local scale, a, b = fit(w, h, width, height)
            local function check(box, x, y)
                assert(box.x >= 0 and box.y >= 0 and box.k > 0)
                assert(box.x + x * box.k <= (if box.top then width else w) + 1e-4)
                assert(box.y + y * box.k <= (if box.top then height else h) + 1e-4)
            end
            check(a, 376, 36)
            check(b, 212, 40)
            if a.top == b.top then
                assert(a.x + 376 * a.k <= b.x or a.y + 36 * a.k <= b.y)
            end
            if width >= 500 and height >= 36 then
                assert(a.top and a.y == 1)
            end
            if width >= 600 and height >= 40 then
                assert(a.top and b.top)
            end
            assert(scale <= 1 and 396 * scale <= w and 236 * scale <= h)
            count += 1
        end
    end
end
print("PASS responsive HUD and safe bounds", count)
