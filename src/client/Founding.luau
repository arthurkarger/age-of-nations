local R = require(game.ReplicatedStorage.Shared.Rules)
local W = require(script.Parent.Widgets)
local B = require(script.Parent.Banner)
local Art = require(script.Parent.Architecture)
return function(root, send)
    local rng = Random.new()
    local a, b, culture, flag = 1, 1, 1, { 1, 1, 1, 1 }
    local page = W.frame(root, 0, 0, 0, 0, "FFFFFF")
    page.Size = UDim2.fromScale(1, 1)
    page.Active = true
    W.shade(page, "1C3545", "07121C", 58)
    local card = W.panel(page, 0, 0, 780, 448)
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.5)
    local left = W.frame(card, 0, 0, 388, 438)
    local right = W.frame(card, 392, 0, 388, 438)
    W.label(left, 16, 16, 356, 26, "A G E   O F   N A T I O N S", 15, "E7BF76", true)
    W.label(left, 16, 42, 356, 49, "Funde sua nação", 41, "FFF0CA", "title")
    W.label(left, 16, 90, 356, 19, "VALE DOS TRÊS VAUS     /     1800", 12, "99B3B7", true)
    local plinth = W.frame(left, 18, 119, 352, 218, "FFFFFF")
    W.shade(plinth, "546977", "253844")
    W.stroke(plinth)
    local view
    local flagbox = W.frame(plinth, 12, 12, 104, 65)
    local name = W.input(right, 20, 50, 252, 44)
    W.label(right, 20, 18, 340, 23, "NOME DA NAÇÃO", 13, "D9B876", true, true)
    local function rollName()
        local old = name.Text
        repeat
            a, b = rng:NextInteger(1, #R.starts), rng:NextInteger(1, #R.endings)
            name.Text = R.name(a, b)
        until name.Text ~= old
    end
    W.button(right, 280, 50, 88, 44, "Gerar", rollName)
    local cultureButton
    local values = {}
    local function refresh()
        if view then
            view:Destroy()
        end
        view =
            W.view(plinth, 0, 0, 352, 218, Art.make({ kind = "hall", culture = culture, flag = flag }), 50, 12)
        flagbox.ZIndex = 3
        B.draw(flagbox, flag)
        cultureButton.Text = "<    " .. R.cultures[culture] .. "    >"
        local labels = {
            { "Safira", "Carmim", "Musgo", "Ametista", "Âmbar", "Petróleo", "Vinho", "Aço" },
            { "Linho", "Marfim", "Ouro", "Azul-noite" },
            R.patterns,
            R.symbols,
        }
        for i, v in values do
            v.Text = labels[i][flag[i]] .. "   >"
            if i < 3 then
                local hex = if i == 1 then R.colors[flag[i]] else R.trims[flag[i]]
                v.Swatch.BackgroundColor3 = Color3.fromHex(hex)
            end
        end
    end
    W.label(left, 18, 343, 352, 26, "ESTILO CULTURAL", 12, "D9B876", true)
    cultureButton = W.button(left, 18, 373, 352, 46, "", function()
        culture = culture % #R.cultures + 1
        refresh()
    end)
    local function rollFlag()
        for i, set in { R.colors, R.trims, R.patterns, R.symbols } do
            flag[i] = rng:NextInteger(1, #set)
        end
        refresh()
    end
    W.label(right, 20, 109, 175, 33, "BANDEIRA", 13, "D9B876", true, true)
    W.button(right, 192, 109, 176, 35, "Gerar bandeira", rollFlag)
    for i, label in { "Cor nacional", "Contraste", "Padrão", "Emblema" } do
        local y = 155 + (i - 1) * 42
        W.label(right, 20, y, 125, 36, label, 15, "D7E0DA", false, true)
        values[i] = W.button(right, 150, y, 218, 36, "", function()
            local set = ({ R.colors, R.trims, R.patterns, R.symbols })[i]
            flag[i] = flag[i] % #set + 1
            refresh()
        end)
        if i < 3 then
            local s = W.frame(values[i], 10, 9, 18, 18, "FFFFFF")
            s.Name = "Swatch"
            W.stroke(s, "D0BC91")
        end
    end
    W.button(right, 20, 335, 139, 52, "Sortear tudo", function()
        rollName()
        culture = rng:NextInteger(1, #R.cultures)
        rollFlag()
    end)
    local start
    local waiting = false
    start = W.button(right, 167, 335, 201, 52, "Fundar nação", function()
        if waiting then
            return
        end
        local data = { op = "found", name = name.Text, flag = flag, culture = culture }
        if name.Text == R.name(a, b) then
            data.a, data.b = a, b
        end
        waiting = true
        start.Text = "Fundando..."
        send(data)
    end, true)
    W.label(right, 20, 392, 348, 27, "A cultura só muda a aparência.", 13, "ABC0C2")
    rollName()
    rollFlag()
    return {
        page = page,
        retry = function()
            waiting = false
            start.Text = "Fundar nação"
        end,
        layout = function(w, h)
            local tall = w < h
            local width, height = if tall then 390 else 780, if tall then 868 else 448
            card.Size = UDim2.fromOffset(width, height)
            right.Position = UDim2.fromOffset(if tall then 0 else 392, if tall then 432 else 0)
            local scale = card:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", card)
            scale.Scale = math.min(1.23, (w - 16) / width, (h - 14) / height)
        end,
    }
end
