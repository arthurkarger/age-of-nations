--!strict
local config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
print(("%s %s: server initialized"):format(config.Name, config.Version))
