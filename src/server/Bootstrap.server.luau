local Players=game:GetService("Players")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Config=require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Flags=require(ReplicatedStorage.Shared:WaitForChild("Flags"))
Players.CharacterAutoLoads=false

local function folder(name,parent)
    local f=Instance.new("Folder"); f.Name=name; f.Parent=parent; return f
end
local map=folder("RTSMap",workspace)
local unitsFolder=folder("RTSUnits",workspace)
local resourcesFolder=folder("RTSResources",workspace)
local buildingsFolder=folder("RTSBuildings",workspace)
local remotes=folder("RTSRemotes",ReplicatedStorage)
local command=Instance.new("RemoteEvent"); command.Name="Command"; command.Parent=remotes
local feedback=Instance.new("RemoteEvent"); feedback.Name="Feedback"; feedback.Parent=remotes
local claim=folder("Claims",remotes)
local year=Config.StartYear
workspace:SetAttribute("Year",year)
local states,owners,units,nodes,territories,towns={},{},{},{},{},{}
local nextUnit,nextNode=0,0
local random=Random.new(1800)
local FLOOR=0.5
local function part(parent,name,size,position,color,shape)
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.CFrame=CFrame.new(position); p.Anchored=true
    p.CanCollide=false; p.CanTouch=false
    p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
    if shape then p.Shape=shape end
    p.Parent=parent; return p
end
local function model(parent,name,position)
    local m=Instance.new("Model"); m.Name=name
    local anchor=part(m,"Pivot",Vector3.new(1,1,1),position,Color3.new())
    anchor.Transparency=1; anchor.CanQuery=false; anchor.CastShadow=false
    m.PrimaryPart=anchor; m.Parent=parent
    return m
end
local function point(n,x,z)
    return Vector3.new(n.X+x,FLOOR,n.Z+z)
end
local function planar(a,b)
    local x,z=a.X-b.X,a.Z-b.Z
    return math.sqrt(x*x+z*z)
end
local function inBounds(n,pos,margin)
    margin=margin or 0
    return math.abs(pos.X-n.X)<=n.W/2-margin and math.abs(pos.Z-n.Z)<=n.D/2-margin
end
local function clamp(n,pos,margin)
    margin=margin or 5
    return Vector3.new(math.clamp(pos.X,n.X-n.W/2+margin,n.X+n.W/2-margin),FLOOR,
        math.clamp(pos.Z,n.Z-n.D/2+margin,n.Z+n.D/2-margin))
end
local function getPoint(v)
    if typeof(v)~="Vector3" then return nil end
    if v.X~=v.X or v.Z~=v.Z or math.abs(v.X)>2000 or math.abs(v.Z)>2000 then return nil end
    return Vector3.new(v.X,FLOOR,v.Z)
end
local function say(player,message)
    feedback:FireClient(player,message)
end
local function makeLabel(anchor,key,n)
    local bb=Instance.new("BillboardGui")
    bb.Name="CountryFlag"; bb.Size=UDim2.fromOffset(158,64); bb.StudsOffsetWorldSpace=Vector3.new(0,17,0)
    bb.AlwaysOnTop=false; bb.MaxDistance=400; bb.Adornee=anchor; bb.Parent=anchor
    local panel=Instance.new("Frame"); panel.BackgroundColor3=Color3.fromRGB(24,33,38)
    panel.BackgroundTransparency=0.12; panel.Size=UDim2.fromScale(1,1); panel.BorderSizePixel=0; panel.Parent=bb
    local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,5); corner.Parent=panel
    Flags.draw(panel,key,UDim2.fromOffset(5,7),UDim2.fromOffset(53,32))
    local label=Instance.new("TextLabel"); label.BackgroundTransparency=1; label.TextColor3=Color3.fromRGB(243,232,207)
    label.Font=Enum.Font.GothamBold; label.TextScaled=true; label.TextWrapped=true
    label.Text=n.Name.."\n"..n.Capital; label.Position=UDim2.fromOffset(62,5); label.Size=UDim2.new(1,-67,1,-10); label.Parent=panel
end

local water=part(map,"Water",Vector3.new(1024,1,1024),Vector3.new(0,-0.55,0),Color3.fromRGB(63,111,132))
water.Material=Enum.Material.SmoothPlastic
local function createBuilding(key,kind,pos,owner)
    local n=Config.Nations[key]
    local m=model(buildingsFolder,kind,pos)
    m:SetAttribute("Country",key); m:SetAttribute("BuildingKind",kind); m:SetAttribute("OwnerId",owner or 0)
    local function block(name,size,delta,color)
        return part(m,name,size,pos+delta,color)
    end
    local plaster=Color3.fromRGB(214,199,161)
    local dark=Color3.fromRGB(99,70,51)
    if kind=="Town" then
        block("Foundation",Vector3.new(17,1,14),Vector3.new(0,0.5,0),Color3.fromRGB(153,140,113))
        block("MainHall",Vector3.new(13,9,10),Vector3.new(0,5,0),plaster)
        block("Roof",Vector3.new(15,2.2,12),Vector3.new(0,10.1,0),n.Color)
        block("Tower",Vector3.new(4,13,4),Vector3.new(0,6.5,1),dark)
        block("TowerTop",Vector3.new(4.8,2,4.8),Vector3.new(0,13.5,1),n.Color)
        block("Door",Vector3.new(3,5,0.25),Vector3.new(0,3.5,5.1),dark)
        makeLabel(m.PrimaryPart,key,n)
    elseif kind=="Farm" then
        block("Soil",Vector3.new(19,0.5,16),Vector3.new(0,0.25,0),Color3.fromRGB(99,67,43))
        for row=-7,7,3.5 do
            block("Crop",Vector3.new(1.6,0.7,13),Vector3.new(row,0.8,0),Color3.fromRGB(193,165,67))
        end
    else
        local w=kind=="Barracks" and 17 or 11
        block("Walls",Vector3.new(w,6,9),Vector3.new(0,3,0),plaster)
        block("Roof",Vector3.new(w+1.5,1.7,10.5),Vector3.new(0,6.5,0),dark)
        block("Door",Vector3.new(2.8,4,0.25),Vector3.new(0,2,4.65),n.Color)
        if kind=="Barracks" then block("Banner",Vector3.new(3,4,0.25),Vector3.new(-5,4,4.8),n.Color) end
    end
    return m
end

local function createNode(key,kind,pos)
    nextNode+=1
    local m=model(resourcesFolder,kind.."_"..nextNode,pos)
    m:SetAttribute("NodeId",nextNode); m:SetAttribute("Country",key); m:SetAttribute("Kind",kind)
    if kind=="Wood" then
        part(m,"Trunk",Vector3.new(1.9,7,1.9),pos+Vector3.new(0,3.5,0),Color3.fromRGB(105,78,51))
        part(m,"Crown",Vector3.new(7.5,8.5,7.5),pos+Vector3.new(0,9,0),Color3.fromRGB(67,105,63),Enum.PartType.Ball)
    else
        part(m,"Stone",Vector3.new(6.8,4.9,5.8),pos+Vector3.new(0,2.4,0),Color3.fromRGB(126,133,128),Enum.PartType.Ball)
        part(m,"Stone2",Vector3.new(4,2.5,4.5),pos+Vector3.new(2.8,1.1,1.8),Color3.fromRGB(148,147,134),Enum.PartType.Ball)
    end
    nodes[nextNode]={model=m,country=key,pos=pos,remaining=240}
    m:SetAttribute("Remaining",240)
end

for _,key in Config.NationOrder do
    local n=Config.Nations[key]
    claim:SetAttribute(key,0)
    local land=part(map,key,Vector3.new(n.W,0.7,n.D),Vector3.new(n.X,0.15,n.Z),Color3.fromRGB(118,148,94))
    land:SetAttribute("Country",key); territories[key]=land
    local trim=n.Color
    part(map,key.."_BorderN",Vector3.new(n.W,0.12,1.4),point(n,0,-n.D/2+0.8),trim)
    part(map,key.."_BorderS",Vector3.new(n.W,0.12,1.4),point(n,0,n.D/2-0.8),trim)
    part(map,key.."_BorderW",Vector3.new(1.4,0.12,n.D),point(n,-n.W/2+0.8,0),trim)
    part(map,key.."_BorderE",Vector3.new(1.4,0.12,n.D),point(n,n.W/2-0.8,0),trim)
    towns[key]=createBuilding(key,"Town",point(n,0,0),0)
    -- Fixed clear central area; resource clusters at outer corners.
    for i=1,9 do
        createNode(key,"Wood",point(n,-n.W/2+18+(i%3)*11+random:NextNumber(-2,2),-n.D/2+18+math.floor((i-1)/3)*12))
    end
    for i=1,6 do
        createNode(key,"Stone",point(n,n.W/2-20-(i%3)*11,n.D/2-22-math.floor((i-1)/3)*11))
    end
end

local function sync(s)
    local p=s.player
    p:SetAttribute("Money",s.money); p:SetAttribute("Food",s.food)
    p:SetAttribute("Resources",s.resources); p:SetAttribute("Population",s.population)
    p:SetAttribute("Capacity",s.capacity); p:SetAttribute("Farms",s.farms)
    p:SetAttribute("Barracks",s.barracks)
end

local function spawnUnit(s,kind,pos)
    local n=Config.Nations[s.country]
    nextUnit+=1
    local m=model(unitsFolder,"Unit_"..nextUnit,pos)
    m:SetAttribute("UnitId",nextUnit); m:SetAttribute("Kind",kind)
    m:SetAttribute("OwnerId",s.player.UserId); m:SetAttribute("Country",s.country)
    local body=kind=="Soldier" and n.Color or Color3.fromRGB(142,100,61)
    part(m,"BootL",Vector3.new(0.7,1.2,0.8),pos+Vector3.new(-0.43,0.6,0),Color3.fromRGB(56,52,48))
    part(m,"BootR",Vector3.new(0.7,1.2,0.8),pos+Vector3.new(0.43,0.6,0),Color3.fromRGB(56,52,48))
    part(m,"Torso",Vector3.new(1.45,1.6,0.95),pos+Vector3.new(0,2,0),body)
    part(m,"ArmL",Vector3.new(0.48,1.45,0.55),pos+Vector3.new(-0.97,2,0),body)
    part(m,"ArmR",Vector3.new(0.48,1.45,0.55),pos+Vector3.new(0.97,2,0),body)
    part(m,"Head",Vector3.new(0.9,0.9,0.9),pos+Vector3.new(0,3.28,0),Color3.fromRGB(213,172,132),Enum.PartType.Ball)
    part(m,"Cap",Vector3.new(1.1,0.32,1.1),pos+Vector3.new(0,3.7,0),kind=="Soldier" and Color3.fromRGB(53,59,64) or Color3.fromRGB(102,77,49))
    local u={id=nextUnit,model=m,state=s,kind=kind,pos=pos,goal=nil,gather=nil,phase=nil,wait=0,carry=0,dir=Vector3.new(0,0,-1)}
    units[nextUnit]=u; s.unitIds[nextUnit]=true; s.population+=1
    return u
end

local function choose(player,key)
    if states[player] then say(player,"Você já escolheu seu país."); return end
    local n=Config.Nations[key]
    if not n then return end
    if owners[key] then say(player,"Este país já foi escolhido por outro jogador."); return end
    owners[key]=player; claim:SetAttribute(key,player.UserId)
    local s={player=player,country=key,money=Config.StartingMoney,food=Config.StartingFood,
        resources=Config.StartingResources,population=0,capacity=Config.StartingCapacity,
        farms=0,barracks=0,unitIds={},buildings={},last=0}
    states[player]=s
    towns[key]:SetAttribute("OwnerId",player.UserId)
    for i=1,4 do spawnUnit(s,"Villager",point(n,-12+(i-1)*6,17)) end
    spawnUnit(s,"Soldier",point(n,14,20))
    sync(s); player:SetAttribute("Country",key)
    say(player,"Bem-vindo a "..n.Name..". Selecione aldeões e toque nas árvores ou pedras.")
end

local function customUnits(s,ids)
    local list,seen={},{}
    if type(ids)~="table" then return list end
    for i=1,math.min(#ids,40) do
        local id=ids[i]
        if type(id)=="number" and s.unitIds[id] and not seen[id] and units[id] then
            seen[id]=true; table.insert(list,units[id])
        end
    end
    return list
end
local function move(s,ids,pos)
    local n=Config.Nations[s.country]
    if not pos or not inBounds(n,pos,2) then say(s.player,"Escolha uma posição no seu território."); return end
    local list=customUnits(s,ids)
    local cols=math.max(1,math.ceil(math.sqrt(#list)))
    for i,u in list do
        local x=((i-1)%cols-(cols-1)/2)*4.5
        local z=math.floor((i-1)/cols)*4.5
        u.gather=nil; u.phase=nil; u.wait=0
        u.goal=clamp(n,pos+Vector3.new(x,0,z),4)
    end
end
local function dropGoal(u)
    local n=Config.Nations[u.state.country]
    return point(n,0,10+(u.id%3)*2)
end
local function gatherGoal(u,node)
    local a=(u.id%9)*math.pi*2/9
    return node.pos+Vector3.new(math.cos(a)*5,0,math.sin(a)*5)
end
local function gather(s,ids,nodeId)
    if type(nodeId)~="number" then return end
    local node=nodes[nodeId]
    if not node or node.country~=s.country or node.remaining<=0 then say(s.player,"Recurso indisponível."); return end
    local count=0
    for _,u in customUnits(s,ids) do
        if u.kind=="Villager" then
            u.gather=nodeId; u.wait=0
            if u.carry>0 then
                u.phase="home"; u.goal=dropGoal(u)
            else
                u.phase="travel"; u.goal=gatherGoal(u,node)
            end
            count+=1
        end
    end
    if count==0 then say(s.player,"Só aldeões podem coletar recursos.") else say(s.player,"Aldeões coletando recursos.") end
end
local function build(s,kind,pos)
    local def=Config.Buildings[kind]; local n=Config.Nations[s.country]
    if not def or not pos or not inBounds(n,pos,def.Radius+2) then say(s.player,"Local de construção inválido."); return end
    if #s.buildings>=40 then say(s.player,"Limite de prédios do protótipo."); return end
    if s.resources<def.Resources or s.money<def.Money then say(s.player,"Recursos insuficientes."); return end
    if planar(pos,towns[s.country]:GetPivot().Position)<def.Radius+12 then say(s.player,"Muito perto do centro urbano."); return end
    for _,b in s.buildings do
        if planar(pos,b.model:GetPivot().Position)<def.Radius+b.radius then say(s.player,"Este local está ocupado."); return end
    end
    for _,node in nodes do
        if node.country==s.country and node.remaining>0 and planar(pos,node.pos)<def.Radius+4 then say(s.player,"Há recursos nesse local."); return end
    end
    for id in s.unitIds do
        if units[id] and planar(pos,units[id].pos)<def.Radius+2 then say(s.player,"Há unidades nesse local."); return end
    end
    s.resources-=def.Resources; s.money-=def.Money
    local b=createBuilding(s.country,kind,pos,s.player.UserId)
    table.insert(s.buildings,{model=b,radius=def.Radius,kind=kind})
    if kind=="House" then s.capacity+=5 elseif kind=="Farm" then s.farms+=1 elseif kind=="Barracks" then s.barracks+=1 end
    sync(s); say(s.player,def.Name.." construída.")
end
local function train(s,kind)
    local def=Config.Troops[kind]
    if not def then return end
    if s.population>=s.capacity or s.population>=50 then say(s.player,"Limite de população. Construa casas."); return end
    if kind=="Soldier" and s.barracks<1 then say(s.player,"Construa um quartel primeiro."); return end
    if s.food<def.Food or s.money<def.Money then say(s.player,"Comida ou dinheiro insuficiente."); return end
    s.food-=def.Food; s.money-=def.Money
    local n=Config.Nations[s.country]
    local pos=point(n,(-10+s.population%5*5),28+math.floor(s.population/5)*4)
    if kind=="Soldier" then
        for _,b in s.buildings do if b.kind=="Barracks" then pos=b.model:GetPivot().Position+Vector3.new(0,0,12); break end end
    end
    spawnUnit(s,kind,clamp(n,pos,4)); sync(s); say(s.player,def.Name.." treinado.")
end

command.OnServerEvent:Connect(function(player,action,a,b)
    if type(action)~="string" then return end
    if action=="Choose" then if type(a)=="string" then choose(player,a) end; return end
    local s=states[player]
    if not s then return end
    local now=os.clock()
    if now-s.last<0.08 then return end
    s.last=now
    if action=="Move" then move(s,a,getPoint(b))
    elseif action=="Gather" then gather(s,a,b)
    elseif action=="Build" and type(a)=="string" then build(s,a,getPoint(b))
    elseif action=="Train" and type(a)=="string" then train(s,a) end
end)

local function arrived(u)
    if not u.gather then return end
    local node=nodes[u.gather]
    if u.phase=="home" then
        if u.carry>0 then u.state.resources+=u.carry; u.carry=0; sync(u.state) end
        if node and node.remaining>0 then u.phase="travel"; u.goal=gatherGoal(u,node)
        else u.gather=nil; u.phase=nil end
    elseif u.phase=="travel" then
        if node and node.remaining>0 then u.phase="working"; u.wait=2.4
        else u.gather=nil; u.phase=nil end
    end
end
local elapsed=0
RunService.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed<0.06 then return end
    local step=math.min(elapsed,0.2); elapsed=0
    for _,u in units do
        if u.goal then
            local delta=u.goal-u.pos
            local distance=delta.Magnitude
            if distance<=0.35 then
                u.pos=u.goal; u.goal=nil; arrived(u)
            else
                u.dir=delta.Unit
                u.pos+=u.dir*math.min(distance,Config.Troops[u.kind].Speed*step)
            end
            u.model:PivotTo(CFrame.lookAt(u.pos,u.pos+u.dir))
        elseif u.phase=="working" then
            u.wait-=step
            if u.wait<=0 then
                local node=nodes[u.gather]
                if node and node.remaining>0 then
                    local n=math.min(8,node.remaining)
                    node.remaining-=n; u.carry+=n
                    node.model:SetAttribute("Remaining",node.remaining)
                    if node.remaining==0 then
                        for _,p in node.model:GetDescendants() do if p:IsA("BasePart") then p.Transparency=1; p.CanQuery=false end end
                    end
                end
                u.phase="home"; u.goal=dropGoal(u)
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(Config.IncomeSeconds)
        for _,s in states do
            s.money+=4; s.food+=2+s.farms*5; sync(s)
        end
    end
end)
task.spawn(function()
    while year<2027 do task.wait(Config.YearSeconds); year+=1; workspace:SetAttribute("Year",year) end
end)
Players.PlayerRemoving:Connect(function(player)
    local s=states[player]
    if not s then return end
    for id in s.unitIds do if units[id] then units[id].model:Destroy(); units[id]=nil end end
    for _,b in s.buildings do b.model:Destroy() end
    towns[s.country]:SetAttribute("OwnerId",0); owners[s.country]=nil; claim:SetAttribute(s.country,0); states[player]=nil
end)
