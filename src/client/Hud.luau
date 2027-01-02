local Players = game:GetService("Players")
local R = require(game.ReplicatedStorage.Shared.Rules)
local fit = require(game.ReplicatedStorage.Shared:WaitForChild("Insets"))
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
local top = Instance.new("ScreenGui")
top.Name = "AONTop"
top.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
top.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
top.ResetOnSpawn = false
top.Enabled = false
top.Parent = gui.Parent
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
local bar = W.panel(gameUI, 0, 0, 376, 36)
local stats = {}
for i, key in { "cash", "stock", "food", "population" } do
    local x = 8 + (i - 1) * 78
    local icon = W.frame(bar, x, 9, 22, 22)
    Instance.new("UIScale", icon).Scale = 0.85
    W.icon(icon, 0, 0, key)
    stats[key] = W.label(bar, x + 23, 1, 52, 34, "0", 14, "F3E9D1", true, true)
    if i < 4 then
        W.frame(bar, x + 71, 9, 1, 18, "47515A")
    end
end
W.frame(bar, 312, 7, 1, 22, "90764F")
local year = W.label(bar, 313, 1, 62, 34, "1800", 22, "ECCA87", "title")
local toggleBudget = W.button(bar, 0, 0, 376, 36, "", command("economy"))
toggleBudget.Name = "Orçamento"
toggleBudget.BackgroundTransparency = 1
toggleBudget.ZIndex = 3
local rail = W.panel(gameUI, 0, 0, 212, 40)
local nation = W.button(rail, 0, 0, 123, 40, "", command("capital"))
local flagHolder = W.frame(nation, 8, 10, 32, 20)
local nationName = W.label(nation, 47, 2, 70, 36, "", 14, "F3DFB4", true, true)
local known = W.button(rail, 124, 0, 88, 40, "Nações", command("contacts"))
known.TextSize = 13
nation.BackgroundTransparency = 1
known.BackgroundTransparency = 0.72
local mapPanel = W.panel(gameUI, 0, 0, 116, 116)
local map
map = W.button(mapPanel, 4, 4, 108, 108, "", function(input)
    local abs, size = map.AbsolutePosition, map.AbsoluteSize
    local x = (input.Position.X - abs.X) / size.X
    local y = (input.Position.Y - abs.Y) / size.Y
    call("map", Vector2.new(math.clamp(x, 0.003, 0.997), math.clamp(y, 0.003, 0.997)))
end)
map.BackgroundColor3 = Color3.fromHex("07111B")
map.AutoButtonColor = false
map.ClipsDescendants = true
local tiles, markers, claimed = {}, {}, {}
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
local tray = W.panel(gameUI, 0, 0, 396, 62)
tray.Visible = false
local badge = W.frame(tray, 7, 7, 48, 48, "0D1922")
W.stroke(badge, "9B8151")
local title = W.label(tray, 65, 5, 143, 27, "", 19, "EFD299", "title", true)
local hint = W.label(tray, 65, 31, 143, 23, "", 13, "D2DEDD", false, true)
local actions = W.frame(tray, 209, 10, 139, 42)
local clear = W.button(tray, 355, 10, 34, 42, "×", command("clear"))
clear.TextSize = 21
local picker = W.panel(gameUI, 0, 0, 396, 150)
picker.Visible = false
local entries, tabs = {}, {}
local guide = W.frame(picker, 141, 40, 245, 100)
W.label(guide, 4, 0, 236, 20, "Recrutamento no quartel", 15, "F5D482", true, true)
for j, role in
    {
        "Mosqueteiros detêm a cavalaria.",
        "Cavaleiros investem contra canhões.",
        "Canhões atingem grupos e quartéis.",
    }
do
    W.label(guide, 4, j * 22, 237, 21, role, 12, "E7E2D2", false, true)
end
local function category(page)
    guide.Visible = page == 4
    for i, kinds in R.catalog do
        tabs[i].BackgroundColor3 = Color3.fromHex(if i == page then "906739" else "243D4F")
        for _, kind in kinds do
            entries[kind].Visible = i == page
        end
    end
end
W.button(picker, 320, 4, 69, 31, "Voltar", command("clear"))
for i, label in { "Vila", "Produção", "Expansão", "Militar" } do
    tabs[i] = W.button(picker, 8 + (i - 1) * 78, 4, 74, 31, label, function()
        category(i)
    end)
    tabs[i].TextSize = 12
    for j, kind in R.catalog[i] do
        local name = R.houses[kind]
        local btn = W.button(picker, 8 + (j - 1) * 129, 40, 122, 102, "", command("place", kind))
        W.label(btn, 2, 1, 118, 20, name.label, 12, "EBD5A9", true)
        for k, key in { "cash", "stock" } do
            local x = 8 + (k - 1) * 55
            local coin = W.frame(btn, x, 82, 22, 22)
            Instance.new("UIScale", coin).Scale = 0.72
            W.icon(coin, 0, 0, key)
            W.label(btn, x + 17, 78, 35, 22, tostring(name[key]), 13, "EFE1BB", true)
        end
        entries[kind] = btn
    end
end
category(1)
local budget = W.panel(gameUI, 0, 0, 376, 236)
budget.Visible = false
budget.ZIndex = 7
W.label(budget, 14, 6, 255, 34, "Orçamento da nação", 23, "EDCD8F", "title", true)
W.button(budget, 282, 7, 84, 32, "Fechar", command("economy"))
local balance = W.label(budget, 14, 44, 348, 27, "", 15, "EFD299", true, true)
local flows = W.label(budget, 14, 72, 348, 24, "", 13, "F3E9D1", false, true)
local supplies = W.label(budget, 14, 96, 348, 24, "", 13, "F3E9D1", false, true)
W.frame(budget, 14, 126, 348, 1, "766646")
W.label(budget, 14, 131, 348, 23, "Impostos por habitante", 14, "D1DFDF", true, true)
local rates = {}
for i, rate in R.taxRates do
    rates[i] = W.button(budget, 14 + (i - 1) * 118, 158, 111, 39, rate.name, command("tax", i))
end
local effect = W.label(budget, 12, 200, 352, 30, "", 13, "F2DAA8", false, true)
local function economy(s)
    local b = s.budget
    local rate = R.taxRates[b.rate]
    balance.Text = string.format("Saldo   %+d moedas/min", b.net)
    flows.Text = string.format("Impostos  +%d/min      Manutenção  −%d/min", b.income, b.expense)
    local idle = 0
    for _, unit in s.units do
        if unit.owner == s.nation.id and unit.kind == "worker" and unit.action == "idle" then
            idle += 1
        end
    end
    supplies.Text = string.format("Consumo  %d alimentos/min    •    Ociosos  %d", b.food, idle)
    for i, btn in rates do
        btn.BackgroundColor3 = Color3.fromHex(if i == b.rate then "906739" else "243D4F")
    end
    effect.Text = if s.food == 0
        then "Sem alimentos. Coleta reduzida em 35%."
        else string.format(
            "%d moedas por pessoa/min    •    Coleta %d%%",
            rate.coins * 6,
            math.round(rate.yield * 100)
        )
end
local contacts = W.panel(gameUI, 0, 0, 496, 420)
contacts.Visible = false
contacts.ZIndex = 7
W.label(contacts, 14, 5, 356, 30, "Nações conhecidas", 24, "EDCD8F", "title", true)
local overview = W.label(contacts, 15, 33, 362, 21, "", 13, "ABC3CC", false, true)
W.button(contacts, 388, 10, 94, 36, "Fechar", command("contacts"))
local list = W.frame(contacts, 12, 62, 472, 270)
W.frame(contacts, 12, 337, 472, 1, "92764A")
W.label(contacts, 14, 344, 322, 22, "Ocupe um posto com 1 tropa por 12 s.", 13, "F3DFB4", false, true)
W.label(contacts, 14, 367, 322, 22, "Cerque a capital com 3 tropas por 30 s.", 13, "F3DFB4", false, true)
W.label(contacts, 14, 389, 450, 21, "Defensores na área interrompem a ocupação.", 12, "ABC3CC", false, true)
local decision = W.panel(contacts, 52, 101, 392, 180)
decision.ZIndex = 9
decision.Visible = false
local question = W.label(decision, 12, 9, 368, 40, "", 25, "EFCE91", "title")
local warning = W.label(decision, 16, 53, 360, 56, "", 15, "F6EACF")
warning.TextWrapped = true
local requested, recipient
W.button(decision, 12, 121, 178, 43, "Cancelar", function()
    decision.Visible = false
end)
local accept = W.button(decision, 201, 121, 178, 43, "Confirmar", function()
    decision.Visible = false
    contacts.Visible = false
    call(requested, recipient)
end, true)
local function confirm(op, c)
    if decision.Visible then
        return
    end
    requested, recipient = op, c and c.id
    question.Text = if op == "war"
        then "Declarar guerra?"
        elseif op == "ally" then "Firmar aliança?"
        else "Render sua nação?"
    warning.Text = if op == "war"
        then "Suas tropas e as de " .. c.name .. " poderão se atacar. A guerra dura até a derrota de um dos lados."
        elseif op == "ally" then "Você e "
            .. c.name
            .. " terão os mesmos inimigos e poderão vencer juntos. Só é possível ter um aliado."
        else "Você perderá a nação e ficará fora da disputa até o fim da rodada."
    accept.Text = if op == "war"
        then "Declarar guerra"
        elseif op == "ally" then "Propor aliança"
        else "Confirmar rendição"
    decision.Visible = true
end
W.button(contacts, 348, 348, 133, 38, "Render-se", function()
    confirm("surrender")
end).BackgroundColor3 =
    Color3.fromHex("743C36")
local function contactsPanel(packet)
    list:ClearAllChildren()
    if #packet.contacts == 0 then
        local tip = W.label(
            list,
            33,
            52,
            406,
            110,
            "Envie o explorador para além da fronteira. Ao entrar em outra nação, você verá a bandeira e o governante aqui.",
            18,
            "E3D5B6"
        )
        tip.TextWrapped = true
        local sub = W.label(
            list,
            22,
            167,
            426,
            67,
            "Países da IA começam neutros. Visite um deles para propor uma aliança ou declarar guerra.",
            15,
            "ABC3CC"
        )
        sub.TextWrapped = true
    end
    for j, c in packet.contacts do
        local y = (j - 1) * 54
        B.draw(W.frame(list, 4, y + 8, 57, 36), c.flag)
        W.label(list, 71, y, 227, 27, c.name, 17, "F4E0B8", true, true)
        W.label(
            list,
            71,
            y + 25,
            226,
            21,
            (if c.ai then "IA" else "@" .. c.leader) .. "   /   " .. R.cultures[c.culture],
            12,
            "ABC3CC",
            false,
            true
        )
        if c.relation == "neutral" then
            if c.canAlly then
                W.button(list, 303, y + 7, 83, 39, "Aliança", function()
                    confirm("ally", c)
                end).TextSize =
                    13
            else
                W.label(list, 301, y + 7, 84, 39, "Neutra", 13, "D1D7C7", true)
            end
            W.button(list, 393, y + 7, 76, 39, "Guerra", function()
                confirm("war", c)
            end).TextSize =
                13
        else
            local ally = c.relation == "ally"
            W.label(
                list,
                304,
                y + 7,
                164,
                38,
                if ally then "Aliada" else "Em guerra",
                15,
                if ally then "9CD1A6" else "F2977F",
                true
            )
        end
        W.frame(list, 0, y + 53, 472, 1, "43515A")
    end
end
local alert = W.button(gameUI, 0, 0, 238, 34, "", function()
    if not contacts.Visible and not budget.Visible then
        call("capital")
    end
end)
alert.BackgroundColor3 = Color3.fromHex("803B32")
alert.Visible = false
alert.TextSize = 13
local result = W.frame(root, 0, 0, 0, 0, "08121B")
result.Size = UDim2.fromScale(1, 1)
result.BackgroundTransparency = 0.29
result.Visible = false
result.Active = true
result.ZIndex = 28
local card = W.panel(result, 0, 0, 398, 220)
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
W.label(card, 12, 12, 374, 25, "A G E   O F   N A T I O N S", 13, "BD9C65", true)
local outcome = W.label(card, 10, 39, 378, 51, "", 40, "F9D888", "title")
local reason = W.label(card, 20, 90, 358, 54, "", 16, "ECE4D0")
reason.TextWrapped = true
local replay = W.button(card, 88, 158, 222, 43, "Nova partida", command("replay"), true)
local waiting = W.label(card, 10, 155, 378, 50, "Aguarde o fim da rodada para jogar de novo.", 14, "ABC3CC")
local toast = W.panel(root, 0, 0, 370, 40)
toast.Active = false
toast.ZIndex = 20
toast.Visible = false
local message = W.label(toast, 8, 0, 354, 40, "", 13, "F8DEAB", true)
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
local founder, sendOrder
local portrait = false
local function layout()
    local s = gui.AbsoluteSize
    if s.X < 1 or s.Y < 1 then
        return
    end
    portrait = s.Y > s.X
    local space = top.AbsoluteSize
    local factor, barFit, railFit = fit(s.X, s.Y, space.X, space.Y)
    local w, h = s.X / factor, s.Y / factor
    scale.Scale = factor
    root.Size = UDim2.fromOffset(w, h)
    if founder then
        founder.layout(w, h)
    end
    local bottom = 0
    local function dock(panel, box, height)
        local target = if box.top then top else gameUI
        if panel.Parent ~= target then
            panel.Parent = target
        end
        local k = if box.top then 1 else factor
        local scaler = panel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", panel)
        scaler.Scale = box.k / k
        position(panel, box.x / k, box.y / k)
        if not box.top then
            bottom = math.max(bottom, (box.y + height * box.k) / factor)
        end
    end
    dock(bar, barFit, 36)
    dock(rail, railFit, 40)
    local trayScale = tray:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", tray)
    local pickerScale = picker:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", picker)
    local listScale = contacts:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", contacts)
    trayScale.Scale = math.min(1, (w - 16) / 396)
    pickerScale.Scale = math.min(1, (w - 16) / 396)
    listScale.Scale = math.min(1, (w - 24) / 496, (h - 30) / 420)
    position(budget, (w - 376) / 2, (h - 236) / 2)
    position(tray, 9, h - 62 * trayScale.Scale - 9)
    position(picker, 9, h - 150 * pickerScale.Scale - 9)
    position(mapPanel, w - 125, if portrait then h - 284 else h - 125)
    position(contacts, (w - 496 * listScale.Scale) / 2, (h - 420 * listScale.Scale) / 2)
    position(toast, (w - 370) / 2, bottom + 7)
    position(alert, (w - 238) / 2, bottom + 7)
end
function H.init(handler, send)
    call = handler
    sendOrder = send
    founder = Founding(root, send)
    top:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
    layout()
end
function H.retry()
    if founder then
        founder.retry()
    end
end
function H.budget()
    decision.Visible = false
    contacts.Visible = false
    budget.Visible = not budget.Visible
    toast.Visible = false
end
function H.toggle()
    decision.Visible = false
    budget.Visible = false
    contacts.Visible = not contacts.Visible
    toast.Visible = false
end
function H.modal()
    return founder ~= nil or result.Visible or contacts.Visible or budget.Visible
end
local lastContacts, relations, lastNotice = "", "", nil
function H.result(s)
    contacts.Visible, budget.Visible, decision.Visible = false, false, false
    gameUI.Visible, top.Enabled = false, false
    result.Visible = true
    outcome.Text = if s.win then "Vitória" else "Derrota"
    reason.Text = s.reason
    replay.Visible = s.ready
    waiting.Visible = not s.ready
end
function H.reset()
    result.Visible, alert.Visible, toast.Visible = false, false, false
    lastContacts, relations, lastNotice = "", "", nil
    for _, set in { markers, tiles, claimed } do
        if set ~= claimed then
            for _, item in set do
                item:Destroy()
            end
        end
        table.clear(set)
    end
    flagHolder:ClearAllChildren()
    for _, btn in entries do
        for _, child in btn:GetChildren() do
            if child.ClassName == "ViewportFrame" then
                child:Destroy()
            end
        end
    end
    category(1)
    founder = Founding(root, sendOrder)
    layout()
end
function H.state(s, land)
    if founder then
        founder.page:Destroy()
        founder = nil
        gameUI.Visible = true
        top.Enabled = true
        layout()
        B.draw(flagHolder, s.nation.flag)
        nationName.Text = s.nation.name
        for kind, btn in entries do
            local m = Art.make({ kind = kind, flag = s.nation.flag, culture = s.nation.culture })
            W.view(
                btn,
                0,
                18,
                122,
                62,
                m,
                if kind == "mill" or kind == "post" then 45 elseif kind == "farm" or kind == "road" then 37 else 31,
                if kind == "farm" or kind == "road" then 2 elseif kind == "mill" or kind == "post" then 10 else 5
            )
        end
        H.note("Explore o vale. Em Nações, veja como conquistar postos e capitais.")
    end
    economy(s)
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
    if s.claims then
        for t in claimed do
            if land.seen[t] then
                cell(t, land.colors[t])
            end
        end
        table.clear(claimed)
        for _, v in s.claims do
            local t = v[1]
            claimed[t] = true
            cell(t, land.colors[t]:Lerp(Color3.fromHex(R.colors[v[2]]), 0.64))
        end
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
            local width = if o.kind == "hall" then 5 elseif o.kind == "scout" then 3 else 2
            p.Size = UDim2.fromOffset(width, width)
        end
    end
    for i = #markers, total + 1, -1 do
        table.remove(markers):Destroy()
    end
    if s.reserved and s.reserved > 0 then
        stats.population.Text = (s.population + s.reserved) .. "/" .. s.cap
    end
    local names, status = {}, {}
    overview.Text = "Rivais  "
        .. s.rivals
        .. "    /    Países da IA  "
        .. s.bots
        .. "    /    Contatos  "
        .. #s.contacts
    alert.Visible = false
    for _, b in s.buildings do
        if b.owner == s.nation.id and b.kind == "hall" and b.siege then
            alert.Visible = true
            alert.Text = (if b.siege.blocked then "Capital em disputa" else "Capital sob cerco")
                .. "   "
                .. b.siege.percent
                .. "%   ›"
        end
    end
    for _, c in s.contacts do
        names[#names + 1] = tostring(c.id)
        table.insert(status, tostring(c.id) .. c.name .. c.relation .. tostring(c.canAlly))
        if not string.find(lastContacts, "|" .. c.id .. "|", 1, true) then
            H.note("Primeiro contato com " .. c.name .. "!")
        end
    end
    local summary = "|" .. table.concat(names, "|") .. "|"
    local newRelations = table.concat(status, "|")
    if lastContacts ~= summary or relations ~= newRelations then
        relations = newRelations
        lastContacts = summary
        known.Text = "Nações  " .. #s.contacts
        contactsPanel(s)
        if decision.Visible and requested ~= "surrender" then
            decision.Visible = false
        end
    end
    if s.noticeId ~= lastNotice then
        lastNotice = s.noticeId
        if s.notice then
            H.note(s.notice)
        end
    end
end
local lastSet
function H.commands(caption, info, buttons, mode)
    picker.Visible = mode == "pick"
    tray.Visible = mode ~= "empty" and not picker.Visible
    if not tray.Visible then
        return
    end
    title.Text = caption
    hint.Text = info
    local key = mode
    for _, entry in buttons do
        key ..= "/" .. entry[1] .. tostring(entry[3]) .. tostring(entry[4])
    end
    if lastSet == key then
        return
    end
    lastSet = key
    actions:ClearAllChildren()
    local units = mode == "worker" or mode == "scout"
    local training = mode == "hall" or mode == "barracks"
    local start = if units then (if #buttons == 3 then 156 else 190) elseif training then 152 else 195
    if mode == "barracks" then
        start = 110
    end
    if mode == "army" then
        start = 104
    end
    local width = 348 - start
    badge.Visible = units and #buttons < 3
    if badge.Visible then
        W.portrait(badge, mode)
    end
    position(actions, start, 10)
    local x = if badge.Visible then 63 else 11
    local right = if #buttons == 0 then 345 else start - 6
    position(title, x, 3)
    title.Size = UDim2.fromOffset(right - x, 26)
    title.TextSize = if mode == "army" then 14 elseif training or units then 17 else 19
    position(hint, x, 26)
    hint.Size = UDim2.fromOffset(right - x, 33)
    hint.TextSize = if units then 12 else 11
    hint.TextWrapped = true
    local span = math.floor((width + 6) / math.max(#buttons, 1))
    for i, b in buttons do
        local btn =
            W.button(actions, (i - 1) * span, 0, span - 6, 42, if training then "" else b[1], command(b[2], b[3]), b[4])
        btn.TextSize = if mode == "army" and #b[1] > 6 then 9 elseif #buttons >= 3 then 11 else 12
        if training then
            local job = R.jobs[b[3]]
            local col = if b[4] then "16212A" else "FCE6BB"
            W.label(btn, 1, 2, span - 8, 19, job.label, if mode == "barracks" then 10 else 12, col, true)
            W.label(btn, 1, 20, span - 8, 20, job.cash .. " / " .. job.food, if mode == "barracks" then 11 else 12, col)
        end
    end
end
return H
