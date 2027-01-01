local Players = game:GetService("Players")
local R = require(game.ReplicatedStorage.Shared.Rules)
local W = require(script.Parent.Widgets)
local B = require(script.Parent.Banner)
local Art = require(script.Parent.Architecture)
local Founding = require(script.Parent.Founding)
local H = {}
local gui = Instance.new("ScreenGui")
gui.Name = "AgeOfNations"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local root = W.frame(gui, 0, 0, 0, 0)
local scale = Instance.new("UIScale", root)
local gameUI = W.frame(root, 0, 0, 0, 0)
gameUI.Size = UDim2.fromScale(1, 1)
gameUI.Visible = false
local call
local function command(op, id)
    return function()
        call(op, id)
    end
end
local function position(object, x, y)
    object.Position = UDim2.fromOffset(x, y)
end
local bar = W.panel(gameUI, 0, 0, 480, 45)
local stats = {}
for i, key in { "cash", "stock", "food", "population" } do
    local x = 12 + (i - 1) * 98
    W.icon(bar, x, 11, key)
    stats[key] = W.label(bar, x + 27, 4, 65, 36, "0", 16, "EFE4C9", true, true)
end
W.frame(bar, 391, 9, 1, 26, "917346")
local year = W.label(bar, 396, 2, 79, 41, "1800", 26, "E5C07D", "title")
local rail = W.frame(gameUI, 0, 0, 180, 100)
local nation = W.button(rail, 0, 0, 174, 44, "", command("capital"))
local flagHolder = W.frame(nation, 8, 10, 40, 25)
local nationName = W.label(nation, 56, 2, 112, 40, "", 15, "F3DFB4", true, true)
local known = W.button(rail, 0, 51, 174, 41, "Nações", command("contacts"))
local shortcuts = W.frame(gameUI, 0, 0, 143, 100)
W.button(shortcuts, 0, 0, 143, 42, "Explorador", command("scout"))
W.button(shortcuts, 0, 49, 143, 42, "Trabalhadores", command("workers"))
local mapPanel = W.panel(gameUI, 0, 0, 164, 164)
local map = W.button(mapPanel, 5, 5, 154, 154, "", function(input)
    local abs, size = mapPanel.AbsolutePosition, mapPanel.AbsoluteSize
    local x = (input.Position.X - abs.X) / size.X
    local y = (input.Position.Y - abs.Y) / size.Y
    call(
        "map",
        Vector2.new(math.clamp((x * 164 - 5) / 154, 0.01, 0.99), math.clamp((y * 164 - 5) / 154, 0.01, 0.99))
    )
end)
map.BackgroundColor3 = Color3.fromHex("07111B")
map.AutoButtonColor = false
map.ClipsDescendants = true
local tiles, markers = {}, {}
local eye = W.frame(map, 0, 0, 20, 12)
eye.AnchorPoint = Vector2.new(0.5, 0.5)
eye.ZIndex = 5
W.stroke(eye, "F2E4BF")
local function cell(t, col)
    if not tiles[t] then
        local p = W.frame(map, 0, 0, 0, 0, "FFFFFF")
        p.Position = UDim2.fromScale((t - 1) % R.tiles / R.tiles, math.floor((t - 1) / R.tiles) / R.tiles)
        p.Size = UDim2.new(1 / R.tiles, 0, 1 / R.tiles, 0)
        tiles[t] = p
    end
    tiles[t].BackgroundColor3 = col
end
function H.eye(camera)
    local focus = camera.Focus.Position
    local size = camera.ViewportSize
    eye.Position = UDim2.fromScale((focus.X / R.half + 1) / 2, (focus.Z / R.half + 1) / 2)
    local h = math.max(0.028, camera.CFrame.Position.Y * 1.25 / (2 * R.half))
    eye.Size = UDim2.fromScale(h * size.X / math.max(1, size.Y), h)
end
local tray = W.panel(gameUI, 0, 0, 538, 112)
local title = W.label(tray, 13, 6, 342, 26, "", 21, "E5C07D", "title", true)
local hint = W.label(tray, 13, 32, 400, 22, "", 14, "D4DDD8", false, true)
local actions = W.frame(tray, 10, 60, 514, 43)
local clear = W.button(tray, 418, 7, 108, 36, "Limpar", command("clear"))
local picker = W.panel(gameUI, 0, 0, 536, 196)
picker.Visible = false
W.label(picker, 12, 5, 306, 30, "Construir", 22, "E7C27E", "title", true)
W.button(picker, 418, 6, 108, 32, "Voltar", command("clear"))
local entries = {}
for j, kind in { "home", "farm", "depot" } do
    local name = R.houses[kind]
    local btn = W.button(picker, 10 + (j - 1) * 175, 46, 166, 140, "", command("place", kind))
    W.label(btn, 2, 2, 162, 25, name.label, 14, "EBD5A9", true)
    W.label(btn, 2, 110, 162, 22, name.cash .. " $   /   " .. name.stock .. " rec.", 13, "DDD2B9")
    entries[kind] = btn
end
local contacts = W.panel(gameUI, 0, 0, 496, 420)
contacts.Visible = false
contacts.ZIndex = 7
W.label(contacts, 16, 10, 344, 35, "Nações conhecidas", 28, "EDCD8F", "title", true)
W.button(contacts, 380, 10, 100, 36, "Fechar", command("contacts"))
local list = W.frame(contacts, 12, 56, 472, 351)
local function contactsPanel(packet)
    list:ClearAllChildren()
    if #packet.contacts == 0 then
        local tip = W.label(
            list,
            18,
            24,
            436,
            104,
            "Envie o explorador para dentro da fronteira de outra nação. Os dados do primeiro contato aparecerão aqui.",
            18,
            "E3D5B6"
        )
        tip.TextWrapped = true
    end
    for j, c in packet.contacts do
        local y = (j - 1) * 69
        B.draw(W.frame(list, 4, y + 9, 80, 50), c.flag)
        W.label(list, 101, y, 365, 33, c.name, 21, "F4E0B8", true, true)
        W.label(
            list,
            101,
            y + 31,
            365,
            25,
            "@" .. c.leader .. "   /   " .. R.cultures[c.culture],
            14,
            "ABC3CC",
            false,
            true
        )
        W.frame(list, 0, y + 66, 472, 1, "43515A")
    end
end

local toast = W.panel(root, 0, 0, 390, 54)
toast.ZIndex = 20
toast.Visible = false
local message = W.label(toast, 8, 0, 374, 54, "", 15, "F8DEAB", true)
message.TextWrapped = true
local expiry = 0
function H.note(text)
    message.Text = text
    toast.Visible = true
    expiry += 1
    local id = expiry
    task.delay(3.4, function()
        if id == expiry then
            toast.Visible = false
        end
    end)
end
local founder
local portrait = false
local function layout()
    local s = gui.AbsoluteSize
    if s.X < 1 or s.Y < 1 then
        return
    end
    portrait = s.Y > s.X
    local factor = if portrait
        then math.min(s.X / 430, s.Y / 650, 1.2)
        else math.min(s.X / 740, s.Y / 355, 1.22)
    local w, h = s.X / factor, s.Y / factor
    scale.Scale = factor
    root.Size = UDim2.fromOffset(w, h)
    if founder then
        founder.layout(w, h)
    end
    local barScale = bar:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", bar)
    local trayScale = tray:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", tray)
    local pickerScale = picker:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", picker)
    local listScale = contacts:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", contacts)
    barScale.Scale = math.min(1, (w - 16) / 480)
    trayScale.Scale = math.min(1, (w - 16) / 538)
    pickerScale.Scale = math.min(1, (w - 16) / 536)
    listScale.Scale = math.min(1, (w - 24) / 496, (h - 30) / 420)
    position(bar, 9, 8)
    position(rail, w - 184, if portrait then 62 else 8)
    position(shortcuts, 10, if portrait then 62 else 61)
    position(tray, 9, h - 112 * trayScale.Scale - 10)
    position(picker, 9, h - 196 * pickerScale.Scale - 10)
    position(mapPanel, w - 174, if portrait then h - 290 else h - 174)
    position(contacts, (w - 496 * listScale.Scale) / 2, (h - 420 * listScale.Scale) / 2)
    position(toast, (w - 390) / 2, if portrait then 170 else 60)
end
function H.init(handler, send)
    call = handler
    founder = Founding(root, send)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
end
function H.retry()
    if founder then
        founder.retry()
    end
end
function H.toggle()
    contacts.Visible = not contacts.Visible
end
function H.modal()
    return founder ~= nil or contacts.Visible
end
local lastContacts = ""
function H.state(s, land)
    if founder then
        founder.page:Destroy()
        founder = nil
        gameUI.Visible = true
        B.draw(flagHolder, s.nation.flag)
        nationName.Text = s.nation.name
        for kind, btn in entries do
            local m = Art.make({ kind = kind, flag = s.nation.flag, culture = s.nation.culture })
            W.view(btn, 0, 24, 166, 85, m, if kind == "farm" then 37 else 29, if kind == "farm" then 2 else 5)
        end
        H.note("Nação fundada! Selecione trabalhadores e toque em uma árvore.")
    end
    for key, label in stats do
        label.Text = tostring(s[key])
    end
    stats.population.Text = s.population .. "/" .. s.cap
    year.Text = tostring(s.year)
    for _, t in s.lit do
        cell(t, land.colors[t])
    end
    for _, t in s.dim do
        cell(t, land.colors[t]:Lerp(Color3.fromHex("152430"), 0.62))
    end
    local total = 0
    for _, items in { s.buildings, s.units } do
        for _, o in items do
            total += 1
            local p = markers[total] or W.frame(map, 0, 0, 4, 4, "FFFFFF")
            markers[total] = p
            p.ZIndex = 4
            p.AnchorPoint = Vector2.new(0.5, 0.5)
            p.Position = UDim2.fromScale((o.x / R.half + 1) / 2, (o.z / R.half + 1) / 2)
            p.BackgroundColor3 =
                Color3.fromHex(if o.owner == s.nation.id then "FFE0A1" else R.colors[o.color or o.flag[1]])
            p.Rotation = if o.kind == "hall" then 45 else 0
            local width = if o.kind == "hall" then 7 elseif o.kind == "scout" then 5 else 3
            p.Size = UDim2.fromOffset(width, width)
        end
    end
    for i = #markers, total + 1, -1 do
        table.remove(markers):Destroy()
    end
    local names = {}
    for _, c in s.contacts do
        names[#names + 1] = tostring(c.id)
        if not string.find(lastContacts, "|" .. c.id .. "|", 1, true) then
            H.note("Primeiro contato com " .. c.name .. "!")
        end
    end
    local summary = "|" .. table.concat(names, "|") .. "|"
    if lastContacts ~= summary then
        lastContacts = summary
        known.Text = "Nações  (" .. #s.contacts .. ")"
        contactsPanel(s)
    end
end
local lastSet
function H.commands(caption, info, buttons, mode)
    picker.Visible = mode == "pick"
    tray.Visible = not picker.Visible
    title.Text = caption
    hint.Text = info
    clear.Visible = mode ~= "empty"
    local signature = mode
    for _, btn in buttons do
        signature ..= "/" .. btn[1]
    end
    if signature == lastSet then
        return
    end
    lastSet = signature
    actions:ClearAllChildren()
    local span = math.floor(524 / math.max(#buttons, 1))
    for i, b in buttons do
        W.button(actions, (i - 1) * span, 0, span - 9, 42, b[1], command(b[2], b[3]), b[4])
    end
end
return H
