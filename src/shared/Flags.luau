-- Historical flag motifs drawn directly with GUI rectangles.
local Flags = {}
local WHITE=Color3.fromRGB(244,241,231)
local RED=Color3.fromRGB(188,28,43)
local BLUE=Color3.fromRGB(29,55,100)
local function rect(parent,x,y,w,h,color,z)
    local part=Instance.new("Frame")
    part.BackgroundColor3=color
    part.BorderSizePixel=0
    part.Position=UDim2.fromScale(x,y)
    part.Size=UDim2.fromScale(w,h)
    part.ZIndex=z or (parent.ZIndex+1)
    part.Parent=parent
    return part
end
function Flags.draw(parent,key,position,size)
    local f=Instance.new("Frame")
    f.Name="Flag_"..key
    f.Position=position; f.Size=size; f.BorderSizePixel=0
    f.BackgroundColor3=BLUE; f.ClipsDescendants=true; f.ZIndex=parent.ZIndex+1
    f.Parent=parent
    if key=="FR" then
        rect(f,0,0,1/3,1,BLUE); rect(f,1/3,0,1/3,1,WHITE); rect(f,2/3,0,1/3,1,RED)
    elseif key=="DK" then
        f.BackgroundColor3=RED
        rect(f,0,0.43,1,0.14,WHITE); rect(f,0.31,0,0.1,1,WHITE)
    elseif key=="SE" then
        local gold=Color3.fromRGB(249,208,48)
        f.BackgroundColor3=Color3.fromRGB(25,93,153)
        rect(f,0,0.4,1,0.2,gold); rect(f,0.31,0,0.13,1,gold)
    elseif key=="GB" then
        -- 1606 Union flag: white Saint Andrew saltire and red Saint George cross,
        -- without the red diagonal added in 1801. Rows avoid rotated clip issues.
        local steps=32
        for i=0,steps-1 do
            local y=(i+0.5)/steps
            local w=0.13
            local a=math.max(0,y-w/2)
            local b=math.max(0,1-y-w/2)
            rect(f,a,i/steps,math.min(1,a+w)-a,1/steps+0.001,WHITE)
            rect(f,b,i/steps,math.min(1,b+w)-b,1/steps+0.001,WHITE)
        end
        rect(f,0,0.35,1,0.3,WHITE, f.ZIndex+2)
        rect(f,0.42,0,0.16,1,WHITE, f.ZIndex+2)
        rect(f,0,0.40,1,0.20,RED,f.ZIndex+3)
        rect(f,0.45,0,0.10,1,RED,f.ZIndex+3)
    end
    return f
end
return Flags
