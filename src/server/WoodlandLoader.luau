-- One approved model for the whole place. The inserted container never enters
-- the DataModel. Only static geometry and its colour maps can replicate.
local Storage = game:GetService("ReplicatedStorage")
local Insert = game:GetService("InsertService")
local dimensions = require(Storage.Shared.Woodland)
local ASSET = 103514898082480

local function identify(part, container)
    local current = part
    while current and current ~= container do
        for word in string.lower(current.Name):gmatch("[a-z]+") do
            if dimensions[word] then
                return word
            end
        end
        current = current.Parent
    end
end

local function extract(container, folder)
    for _, part in container:GetDescendants() do
        if not part:IsA("MeshPart") then
            continue
        end
        local key = identify(part, container)
        if not key or folder:FindFirstChild(key) then
            continue
        end
        local mesh = part:Clone()
        for _, child in mesh:GetChildren() do
            if child:IsA("SurfaceAppearance") then
                child:ClearAllChildren()
                mesh:SetAttribute("HasSurface", true)
            else
                child:Destroy()
            end
        end
        mesh.Name = key
        mesh.Anchored = true
        mesh.CanCollide = false
        mesh.CanTouch = false
        mesh.CanQuery = false
        mesh.Parent = folder
    end
end

return function()
    local folder = Instance.new("Folder")
    folder.Name = "NatureMeshes"
    local expected = 0
    for _ in dimensions do
        expected += 1
    end
    for attempt = 1, 3 do
        local ok, container = pcall(function()
            return Insert:LoadAsset(ASSET)
        end)
        if ok and container then
            local success, reason = pcall(extract, container, folder)
            container:Destroy()
            if not success then
                warn("AON woodland import", reason)
            end
        end
        if #folder:GetChildren() == expected then
            break
        end
        if attempt < 3 then
            task.wait(attempt * 2)
        end
    end
    local count = #folder:GetChildren()
    if count < expected then
        warn("AON woodland templates", count, "of", expected)
    end
    folder:SetAttribute("Count", count)
    folder.Parent = Storage
end
