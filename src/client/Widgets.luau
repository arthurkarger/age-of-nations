-- Brass and ink palette. Button ornaments and resource illustrations are local geometry.
local W = {}
local C = Color3.fromHex
local function put(parent, class, x, y, w, h, bg)
    local node = Instance.new(class)
    node.Size = UDim2.fromOffset(w, h)
    node.Position = UDim2.fromOffset(x, y)
    node.BorderSizePixel = 0
    node.BackgroundTransparency = if bg then 0 else 1
    if bg then
        node.BackgroundColor3 = C(bg)
    end
    node.Parent = parent
    return node
end
function W.frame(parent, x, y, w, h, bg)
    return put(parent, "Frame", x, y, w, h, bg)
end
function W.stroke(p, col, thick)
    local line = Instance.new("UIStroke")
    line.Color = C(col or "89714B")
    line.Thickness = thick or 1
    line.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    line.Parent = p
    return line
end
function W.shade(p, c1, c2, angle)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(C(c1), C(c2))
    g.Rotation = angle or 90
    g.Parent = p
end
function W.panel(parent, x, y, w, h)
    local f = W.frame(parent, x, y, w, h, "FFFFFF")
    W.shade(f, "223543", "0B1522")
    local fillet = W.frame(f, 4, 2, w - 8, 1, "CFAE69")
    fillet.BackgroundTransparency = 0.45
    for _, a in { 3, w - 7 } do
        local pin = W.frame(f, a, 2, 4, 4, "D8B772")
        pin.Rotation = 45
    end
    W.stroke(f)
    f.Active = true
    return f
end
local function style(t, name, size, hex, bold, left)
    t.Text = name
    t.TextColor3 = C(hex or "F6EACF")
    t.TextSize = size
    t.Font = if bold == "title"
        then Enum.Font.Garamond
        elseif bold then Enum.Font.GothamBold
        else Enum.Font.Gotham
    t.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
    t.TextTruncate = Enum.TextTruncate.AtEnd
end
function W.label(p, x, y, w, h, s, size, col, bold, left)
    local t = put(p, "TextLabel", x, y, w, h)
    style(t, s, size, col, bold, left)
    return t
end
function W.button(p, x, y, w, h, text, action, gold)
    local b = put(p, "TextButton", x, y, w, h, if gold then "C69C56" else "243D4F")
    style(b, text, if h < 36 then 13 else 15, if gold then "101C26" else "FAECD0", true)
    W.stroke(b, if gold then "F2D991" else "8D7959")
    b.Activated:Connect(action)
    return b
end
function W.input(p, x, y, w, h)
    local t = put(p, "TextBox", x, y, w, h, "101F2B")
    style(t, "", 19, "F4E2BD", true)
    t.ClearTextOnFocus = false
    t.PlaceholderText = "Nome da nação"
    W.stroke(t)
    return t
end
function W.view(p, x, y, w, h, model, dist, center)
    local v = put(p, "ViewportFrame", x, y, w, h)
    local camera = Instance.new("Camera")
    local target = Vector3.new(0, center, 0)
    camera.CFrame = CFrame.lookAt(target + Vector3.new(0.48, 0.52, 1) * dist, target)
    camera.FieldOfView = 37
    camera.Parent = v
    v.CurrentCamera = camera
    v.LightDirection = Vector3.new(0.6, -0.9, -0.6)
    v.LightColor = C("FFEBBE")
    v.Ambient = C("B6BDC4")
    model.Parent = v
    return v
end
function W.icon(parent, x, y, kind)
    local function rect(a, b, w, h, col, rot, round)
        local f = W.frame(parent, x + a, y + b, w, h, col)
        f.Rotation = rot or 0
        if round then
            Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
        end
    end
    if kind == "cash" then
        for j = 3, 0, -1 do
            rect(1, 2 + j * 3, 20, 10, "A46825", 0, true)
            rect(1, j * 3, 20, 10, "E6B85F", 0, true)
            rect(4, j * 3 + 2, 14, 6, "B7792E", 0, true)
        end
        rect(7, 3, 8, 3, "FFE095", 0, true)
    elseif kind == "stock" then
        for i = 0, 2 do
            rect(0, 4 + i * 5, 20, 6, "8C5838", -18, true)
            rect(15, 2 + i * 5, 7, 7, "E6BB83", 0, true)
            rect(17, 4 + i * 5, 3, 3, "B0744D", 0, true)
        end
    elseif kind == "food" then
        rect(10, 0, 2, 23, "CAA160", 18)
        for i = 0, 2 do
            rect(7 - i * 2, 2 + i * 5, 4, 8, "EFC16D", -22, true)
            rect(14 - i * 2, 4 + i * 5, 4, 8, "D9A449", 54, true)
        end
    else
        for j = 0, 1 do
            local c = if j == 0 then "7796A7" else "DBCBA8"
            rect(12 - j * 9, 2 + j * 2, 8, 8, c, 0, true)
            rect(9 - j * 9, 11 + j * 2, 14, 9, c, 0, true)
        end
    end
end
-- Small illustrated busts distinguish the two civilian roles even when zoomed out.
function W.portrait(holder, mode)
    holder:ClearAllChildren()
    local scout = mode == "scout"
    local function piece(x, y, w, h, color, angle, radius)
        local f = W.frame(holder, x, y, w, h, color)
        f.Rotation = angle or 0
        if radius then
            Instance.new("UICorner", f).CornerRadius = UDim.new(0, radius)
        end
    end
    W.stroke(holder, "977E52")
    piece(2, 2, 44, 44, "2C434A", 0, 22)
    piece(8, 32, 32, 14, if scout then "4A775F" else "BB9C75", 0, 4)
    piece(18, 26, 12, 10, "B7774F")
    piece(13, 12, 22, 18, "E4B183", 0, 4)
    piece(13, 12, 5, 15, "765038")
    piece(21, 20, 2, 4, "342D2A")
    piece(30, 20, 2, 4, "342D2A")
    piece(12, 7, 24, 10, if scout then "244336" else "C89746", 0, 5)
    piece(12, 12, 24, 4, if scout then "C17E4C" else "764E32")
    piece(6, 15, 36, 3, if scout then "17332F" else "E1B567", -4, 2)
    piece(21, 30, 5, 17, "513720", -43)
    if scout then
        piece(11, 3, 4, 13, "F7D387", -30, 2)
    end
end
return W
