local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local UserInputService=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local Config=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Flags=require(ReplicatedStorage.Shared:WaitForChild("Flags"))
local remotes=ReplicatedStorage:WaitForChild("RTSRemotes")
local command=remotes:WaitForChild("Command")
local feedback=remotes:WaitForChild("Feedback")
local claims=remotes:WaitForChild("Claims")
local units=workspace:WaitForChild("RTSUnits")
local selected={}
local highlights={}
local multi=false
local buildMode=nil
local C={Panel=Color3.fromRGB(29,39,41),Button=Color3.fromRGB(56,77,72),
    Text=Color3.fromRGB(246,239,215),Gold=Color3.fromRGB(222,188,109)}
local old=playerGui:FindFirstChild("RTSHUD")
if old then old:Destroy() end
local gui=Instance.new("ScreenGui"); gui.Name="RTSHUD"; gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true; gui.DisplayOrder=10; gui.Parent=playerGui
local function frame(parent,name,pos,size,color,active)
    local f=Instance.new("Frame"); f.Name=name; f.Position=pos; f.Size=size
    f.BackgroundColor3=color; f.BorderSizePixel=0; f.Active=active==true; f.Parent=parent
    return f
end
local function rounded(obj,r)
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,r or 7); corner.Parent=obj
end
local function txt(parent,name,text,pos,size,bold,max)
    local t=Instance.new("TextLabel"); t.Name=name; t.BackgroundTransparency=1
    t.Position=pos; t.Size=size; t.TextColor3=C.Text; t.Text=text; t.TextScaled=true
    t.TextWrapped=true; t.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham
    local c=Instance.new("UITextSizeConstraint"); c.MinTextSize=9; c.MaxTextSize=max or 17; c.Parent=t
    t.Parent=parent; return t
end
local function button(parent,name,text,pos,size,callback)
    local b=Instance.new("TextButton"); b.Name=name; b.Text=text; b.Position=pos; b.Size=size
    b.TextColor3=C.Text; b.TextScaled=true; b.TextWrapped=true; b.Font=Enum.Font.GothamBold
    b.BorderSizePixel=0; b.BackgroundColor3=C.Button; b.Active=true
    local c=Instance.new("UITextSizeConstraint"); c.MinTextSize=9; c.MaxTextSize=15; c.Parent=b
    rounded(b,5); b.Parent=parent; b.Activated:Connect(callback)
    return b
end

local top=frame(gui,"Statistics",UDim2.new(0.5,0,0,54),UDim2.new(0.94,0,0,46),C.Panel,true)
top.AnchorPoint=Vector2.new(0.5,0); rounded(top)
local topLimit=Instance.new("UISizeConstraint"); topLimit.MaxSize=Vector2.new(980,46); topLimit.Parent=top
local nationName=txt(top,"Nation","Escolha um país",UDim2.fromScale(0.075,0),UDim2.fromScale(0.19,1),true,16)
local stats={
    Money=txt(top,"Money","Dinheiro: 0",UDim2.fromScale(0.265,0),UDim2.fromScale(0.16,1),true,15),
    Food=txt(top,"Food","Comida: 0",UDim2.fromScale(0.425,0),UDim2.fromScale(0.15,1),true,15),
    Resources=txt(top,"Resources","Recursos: 0",UDim2.fromScale(0.575,0),UDim2.fromScale(0.16,1),true,15),
    Population=txt(top,"Population","Pop: 0/0",UDim2.fromScale(0.735,0),UDim2.fromScale(0.14,1),true,15),
    Year=txt(top,"Year","1800",UDim2.fromScale(0.875,0),UDim2.fromScale(0.12,1),true,17)
}
stats.Year.TextColor3=C.Gold
local flagContainer=frame(top,"NationFlag",UDim2.fromScale(0.012,0.16),UDim2.fromScale(0.060,0.68),C.Panel,false)
flagContainer.BackgroundTransparency=1

local controls=frame(gui,"Actions",UDim2.new(0.5,0,1,-12),UDim2.new(0.94,0,0,116),C.Panel,true)
controls.AnchorPoint=Vector2.new(0.5,1); rounded(controls)
local limit=Instance.new("UISizeConstraint"); limit.MaxSize=Vector2.new(780,116); limit.Parent=controls
local hint=txt(controls,"Hint","Selecione uma unidade.",UDim2.fromScale(0.01,0.01),UDim2.fromScale(0.98,0.22),false,14)
local grid=frame(controls,"Buttons",UDim2.fromScale(0.015,0.24),UDim2.fromScale(0.97,0.72),C.Panel,true)
grid.BackgroundTransparency=1
local layout=Instance.new("UIGridLayout"); layout.CellSize=UDim2.new(0.25,-4,0.333,-3)
layout.CellPadding=UDim2.fromOffset(4,3); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=grid
local buttons={}
local function action(name,label,cb)
    local b=button(grid,name,label,UDim2.new(),UDim2.new(),cb)
    b.LayoutOrder=#buttons+1; table.insert(buttons,b); return b
end
local function clearSelection()
    for id,h in highlights do if h.Parent then h:Destroy() end; highlights[id]=nil end
    table.clear(selected)
end
local function unitById(id)
    local m=units:FindFirstChild("Unit_"..id)
    if m and m:GetAttribute("OwnerId")==player.UserId then return m end
    return nil
end
local function ids()
    local result={}
    for id in selected do if unitById(id) then table.insert(result,id) else selected[id]=nil; highlights[id]=nil end end
    table.sort(result); return result
end
local function updateHint()
    if buildMode then
        hint.Text="Construir "..Config.Buildings[buildMode].Name..": toque no terreno."
    elseif #ids()>0 then hint.Text=#ids().." unidade(s) • toque no chão para mover ou em árvore/pedra para coletar."
    else hint.Text="Toque em um aldeão ou soldado para selecionar. Arraste para mover a câmera." end
end
local function selectUnit(m,add,toggle)
    if not m or m:GetAttribute("OwnerId")~=player.UserId then return end
    local id=m:GetAttribute("UnitId")
    if type(id)~="number" then return end
    if not add then clearSelection() end
    if selected[id] and toggle then
        if highlights[id] then highlights[id]:Destroy(); highlights[id]=nil end
        selected[id]=nil
    elseif not selected[id] then
        selected[id]=true
        local h=Instance.new("Highlight"); h.Name="LocalSelection"; h.Adornee=m; h.FillTransparency=0.76
        h.FillColor=C.Gold; h.OutlineColor=C.Gold; h.OutlineTransparency=0; h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent=m; highlights[id]=h
    end
    updateHint()
end
local function selectGroup(kind)
    clearSelection(); buildMode=nil
    for _,m in units:GetChildren() do
        if m:GetAttribute("OwnerId")==player.UserId and (not kind or m:GetAttribute("Kind")==kind) then selectUnit(m,true,false) end
    end
    updateHint()
end
action("Workers","Aldeões",function()selectGroup("Villager")end)
action("Army","Soldados",function()selectGroup("Soldier")end)
local multiBtn
multiBtn=action("Multi","Multi: OFF",function()
    multi=not multi; multiBtn.Text="Multi: "..(multi and "ON" or "OFF")
    multiBtn.BackgroundColor3=multi and Color3.fromRGB(132,107,65) or C.Button
end)
action("Clear","Limpar",function()clearSelection();buildMode=nil;updateHint()end)
local function selectBuild(kind)
    buildMode=kind; updateHint()
end
action("House","Casa 25R",function()selectBuild("House")end)
action("Farm","Fazenda 30R/10$",function()selectBuild("Farm")end)
action("Barracks","Quartel 50R/15$",function()selectBuild("Barracks")end)
action("CancelBuild","Cancelar obra",function()buildMode=nil;updateHint()end)
action("TrainWorker","Aldeão 20C",function()command:FireServer("Train","Villager")end)
action("TrainSoldier","Soldado 25C/20$",function()command:FireServer("Train","Soldier")end)
action("All","Selecionar todos",function()selectGroup(nil)end)
action("Help","Como jogar",function()
    hint.Text="R=recursos • C=comida • $=dinheiro. Colete madeira/pedra. Casas: +5 população."
end)

local overlay=frame(gui,"CountrySelection",UDim2.fromScale(0,0),UDim2.fromScale(1,1),Color3.fromRGB(20,27,30),true)
overlay.BackgroundTransparency=0.15; overlay.ZIndex=20
local menu=frame(overlay,"Menu",UDim2.fromScale(0.5,0.52),UDim2.fromScale(0.82,0.76),C.Panel,true)
menu.AnchorPoint=Vector2.new(0.5,0.5); menu.ZIndex=21; rounded(menu,10)
local menuLimit=Instance.new("UISizeConstraint"); menuLimit.MaxSize=Vector2.new(780,450); menuLimit.Parent=menu
local title=txt(menu,"Title","AGE OF NATIONS • 1800",UDim2.fromScale(0.04,0.03),UDim2.fromScale(0.92,0.12),true,26); title.ZIndex=22; title.TextColor3=C.Gold
local sub=txt(menu,"Subtitle","Selecione seu país • cenário regional de teste",UDim2.fromScale(0.04,0.16),UDim2.fromScale(0.92,0.09),false,16); sub.ZIndex=22
local choiceButtons={}
for i,key in Config.NationOrder do
    local n=Config.Nations[key]; local nationKey=key
    local x=0.05+((i-1)%2)*0.465; local y=0.28+math.floor((i-1)/2)*0.31
    local b=button(menu,key,"",UDim2.fromScale(x,y),UDim2.fromScale(0.435,0.27),function()
        command:FireServer("Choose",nationKey)
    end)
    b.ZIndex=22; b.BackgroundColor3=C.Button
    Flags.draw(b,key,UDim2.fromScale(0.06,0.2),UDim2.fromScale(0.29,0.59))
    local label=txt(b,"Country",n.Name.."\n"..n.Capital,UDim2.fromScale(0.39,0.05),UDim2.fromScale(0.58,0.88),true,18); label.ZIndex=24
    choiceButtons[key]={button=b,label=label}
end
local function updateClaims()
    for key,data in choiceButtons do
        local n=Config.Nations[key]; local taken=(claims:GetAttribute(key) or 0)~=0
        data.button.Active=not taken; data.button.AutoButtonColor=not taken
        data.button.BackgroundColor3=taken and Color3.fromRGB(57,58,60) or C.Button
        data.label.Text=n.Name.."\n"..(taken and "Ocupado" or n.Capital)
    end
end
for _,key in Config.NationOrder do claims:GetAttributeChangedSignal(key):Connect(updateClaims) end
updateClaims()

local notify=txt(gui,"Notice","",UDim2.fromScale(0.10,0.22),UDim2.fromScale(0.8,0.07),true,16)
notify.TextColor3=C.Gold; notify.ZIndex=30
local noticeId=0
feedback.OnClientEvent:Connect(function(message)
    noticeId+=1; local token=noticeId
    notify.Text=tostring(message)
    task.delay(3,function()if noticeId==token then notify.Text="" end end)
end)
local lastCountry=""
local function update()
    local key=player:GetAttribute("Country") or ""
    local n=Config.Nations[key]
    if key~=lastCountry then
        lastCountry=key
        flagContainer:ClearAllChildren()
        if n then Flags.draw(flagContainer,key,UDim2.new(),UDim2.fromScale(1,1)) end
    end
    overlay.Visible=n==nil; controls.Visible=n~=nil; top.Visible=n~=nil
    nationName.Text=n and n.Name or ""
    stats.Money.Text="Dinheiro: "..(player:GetAttribute("Money") or 0)
    stats.Food.Text="Comida: "..(player:GetAttribute("Food") or 0)
    stats.Resources.Text="Recursos: "..(player:GetAttribute("Resources") or 0)
    stats.Population.Text="Pop: "..(player:GetAttribute("Population") or 0).."/"..(player:GetAttribute("Capacity") or 0)
    stats.Year.Text=tostring(workspace:GetAttribute("Year") or Config.StartYear)
end
for _,key in {"Country","Money","Food","Resources","Population","Capacity"} do player:GetAttributeChangedSignal(key):Connect(update) end
workspace:GetAttributeChangedSignal("Year"):Connect(update)
update()

local function blocked(p)
    for _,g in playerGui:GetGuiObjectsAtPosition(p.X,p.Y) do
        if g:IsDescendantOf(gui) and g.Active then return true end
    end
    return false
end
local function ancestor(instance,attribute)
    while instance and instance~=workspace do
        if instance:GetAttribute(attribute)~=nil then return instance end
        instance=instance.Parent
    end
end
local function nearestUnit(p)
    local cam=workspace.CurrentCamera
    if not cam then return nil end
    local best,bestD=nil,UserInputService.TouchEnabled and 33 or 18
    for _,m in units:GetChildren() do
        if m:GetAttribute("OwnerId")==player.UserId and m:IsA("Model") then
            local v,visible=cam:WorldToViewportPoint(m:GetPivot().Position+Vector3.new(0,2,0))
            if visible then
                local d=(Vector2.new(v.X,v.Y)-p).Magnitude
                if d<bestD then best=m; bestD=d end
            end
        end
    end
    return best
end
local function clickAt(p,add)
    if not player:GetAttribute("Country") or blocked(p) then return end
    local cam=workspace.CurrentCamera
    if not cam then return end
    local ray=cam:ViewportPointToRay(p.X,p.Y)
    if math.abs(ray.Direction.Y)<0.01 then return end
    local distance=(0.5-ray.Origin.Y)/ray.Direction.Y
    if distance<=0 then return end
    local pos=ray.Origin+ray.Direction*distance
    if buildMode then
        command:FireServer("Build",buildMode,pos); buildMode=nil; updateHint(); return
    end
    local result=workspace:Raycast(ray.Origin,ray.Direction*1500)
    local hit=result and result.Instance
    local chosen=hit and ancestor(hit,"UnitId")
    if chosen and chosen:GetAttribute("OwnerId")==player.UserId then selectUnit(chosen,add,add); return end
    local node=hit and ancestor(hit,"NodeId")
    if node and #ids()>0 then command:FireServer("Gather",ids(),node:GetAttribute("NodeId")); return end
    local near=nearestUnit(p)
    if near then selectUnit(near,add,add); return end
    if #ids()>0 then command:FireServer("Move",ids(),pos) end
end

local box=frame(gui,"SelectionBox",UDim2.fromOffset(0,0),UDim2.fromOffset(0,0),C.Gold,false)
box.BackgroundTransparency=0.86; box.Visible=false; box.ZIndex=15
local stroke=Instance.new("UIStroke"); stroke.Color=C.Gold; stroke.Thickness=1; stroke.Parent=box
local start=nil
local function shift()
    return multi or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end
UserInputService.InputBegan:Connect(function(input,processed)
    if input.UserInputType==Enum.UserInputType.MouseButton1 and not processed and not overlay.Visible then
        local p=UserInputService:GetMouseLocation()
        if not blocked(p) then start=p end
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseMovement and start and not buildMode then
        local p=UserInputService:GetMouseLocation()
        local lo=Vector2.new(math.min(p.X,start.X),math.min(p.Y,start.Y))
        local hi=Vector2.new(math.max(p.X,start.X),math.max(p.Y,start.Y))
        box.Position=UDim2.fromOffset(lo.X,lo.Y); box.Size=UDim2.fromOffset(hi.X-lo.X,hi.Y-lo.Y)
        box.Visible=(p-start).Magnitude>12
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType~=Enum.UserInputType.MouseButton1 or not start then return end
    local p=UserInputService:GetMouseLocation(); local from=start; start=nil; box.Visible=false
    if (p-from).Magnitude>12 and not buildMode then
        local lowX,highX=math.min(p.X,from.X),math.max(p.X,from.X)
        local lowY,highY=math.min(p.Y,from.Y),math.max(p.Y,from.Y)
        if not shift() then clearSelection() end
        local cam=workspace.CurrentCamera
        if cam then
            for _,m in units:GetChildren() do
                if m:IsA("Model") and m:GetAttribute("OwnerId")==player.UserId then
                    local q,visible=cam:WorldToViewportPoint(m:GetPivot().Position)
                    if visible and q.X>=lowX and q.X<=highX and q.Y>=lowY and q.Y<=highY then selectUnit(m,true,false) end
                end
            end
        end
        updateHint()
    else clickAt(p,shift()) end
end)
UserInputService.TouchTap:Connect(function(points,processed)
    if #points~=1 or overlay.Visible then return end
    local p=points[1]
    if processed and p.Y<100 then return end
    clickAt(p,multi)
end)
UserInputService.WindowFocusReleased:Connect(function()start=nil;box.Visible=false end)
units.ChildRemoved:Connect(function(m)
    local id=m:GetAttribute("UnitId")
    if selected[id] then selected[id]=nil; highlights[id]=nil; updateHint() end
end)
