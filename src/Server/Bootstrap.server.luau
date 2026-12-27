local services = script.Parent
local world = services.World
local lighting = game:GetService("Lighting")
local fish = world.Fish:Clone()
fish.Parent = game:GetService("ReplicatedStorage")
services.Extras.Serviceware:Clone().Parent = fish.Parent

-- The release includes the entire venue. The same builder also supports a fresh Rojo session.
if not workspace:FindFirstChild("Atlantic") then
	require(world.Build)(workspace, lighting)
end
require(world.Runtime).start()
require(services.Systems.Main).start(require(services.Extras))
