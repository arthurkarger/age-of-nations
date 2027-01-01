local R = require(game.ReplicatedStorage.Shared.Rules)
local C = Color3.fromHex
local B = {}
local function band(root, x, y, w, h, color, rotation)
    local f = Instance.new("Frame")
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.fromScale(x, y)
    f.Size = UDim2.fromScale(w, h)
    f.BorderSizePixel = 0
    f.BackgroundColor3 = color
    f.Rotation = rotation or 0
    f.Parent = root
    return f
end
function B.draw(root, flag)
    root:ClearAllChildren()
    local base, trim = C(R.colors[flag[1]]), C(R.trims[flag[2]])
    local dark = base:Lerp(C("081325"), 0.42)
    band(root, 0.5, 0.5, 1, 1, base)
    if flag[3] == 1 then
        band(root, 0.5, 0.5, 1, 0.42, trim)
    elseif flag[3] == 2 then
        band(root, 0.5, 0.5, 0.34, 1, trim)
        band(root, 0.835, 0.5, 0.33, 1, dark)
    elseif flag[3] == 3 then
        band(root, 0.5, 0.5, 0.12, 1, trim)
        band(root, 0.5, 0.5, 1, 0.18, trim)
    else
        band(root, 0.5, 0.75, 1, 0.5, dark)
        band(root, 0.5, 0.5, 1, 0.052, trim)
    end
    local function disc(w, color)
        local f = band(root, 0.5, 0.5, w / 1.6, w, color)
        Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
    end
    disc(0.58, trim)
    disc(0.53, dark)
    if flag[4] == 1 then
        for i = 0, 3 do
            band(root, 0.5, 0.5, 0.05, if i % 2 == 0 then 0.4 else 0.3, trim, 45 * i)
        end
        disc(0.17, trim)
    elseif flag[4] == 2 then
        for i = 0, 7 do
            band(root, 0.5, 0.5, 0.014, 0.42, trim, i * 22.5)
        end
        disc(0.29, dark)
        disc(0.24, trim)
    elseif flag[4] == 3 then
        band(root, 0.5, 0.53, 0.13, 0.21, trim)
        band(root, 0.5, 0.61, 0.17, 0.05, trim)
        for i = -1, 1 do
            band(root, 0.5 + i * 0.064, 0.41, 0.044, 0.09, trim)
        end
        band(root, 0.5, 0.59, 0.04, 0.1, dark)
    else
        band(root, 0.5, 0.5, 0.16, 0.256, trim, 45)
        band(root, 0.5, 0.5, 0.072, 0.115, dark, 45)
    end
end
function B.hoist(p, flag)
    for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
        local surface = Instance.new("SurfaceGui")
        surface.Face = face
        surface.CanvasSize = Vector2.new(320, 200)
        surface.LightInfluence = 0.32
        surface.Active = false
        surface.Parent = p
        B.draw(surface, flag)
    end
end
return B
