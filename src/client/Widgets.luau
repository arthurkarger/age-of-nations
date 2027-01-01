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
    W.shade(f, "203343", "0D1925")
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
return W
