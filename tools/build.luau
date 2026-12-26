-- Run from the project root. Rojo assembles the scripts, Lune bakes the venue in edit mode.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
if not fs.isDir(".build") then
	fs.writeDir(".build")
end
local result = process.exec("rojo", { "build", "default.project.json", "-o", ".build/base.rbxl" })
assert(result.ok, result.stderr)
local model = roblox.deserializePlace(fs.readFile(".build/base.rbxl"))
local world = model.ServerScriptService.World
-- Mirror ModuleScript identity, script.Parent and require caching during the bake.
-- Only World modules can participate. The same Build entry point runs in Studio.
local cache, loading = {}, {}
local function loadWorld(module)
	assert(
		typeof(module) == "Instance" and module:IsA("ModuleScript") and module:IsDescendantOf(world),
		"The world build can only load World ModuleScripts"
	)
	if cache[module] ~= nil then
		return cache[module]
	end
	assert(not loading[module], "Circular world dependency at " .. module.Name)
	loading[module] = true
	local env = table.clone(roblox)
	env.script = module
	env.require = loadWorld
	local chunk = luau.load(module.Source, { environment = env, debugName = module:GetFullName(), injectGlobals = true })
	local value = chunk()
	assert(value ~= nil, module.Name .. " did not return a module")
	cache[module] = value
	loading[module] = nil
	return value
end
local build = loadWorld(world.Build)
build(model.Workspace, model.Lighting)
local camera = roblox.Instance.new("Camera")
local focus = roblox.Vector3.new(0, 12, 61)
camera.CFrame = roblox.CFrame.lookAt(roblox.Vector3.new(32, 23, 139), focus)
camera.Focus = roblox.CFrame.new(focus)
camera.FieldOfView = 65
camera.Parent = model.Workspace
model.Workspace.CurrentCamera = camera
local path = "AtlanticRestaurant.rbxl"
local bytes = roblox.serializePlace(model)
local inspect = require("../tests/inspect")
inspect(roblox.deserializePlace(bytes))
fs.writeFile(path, bytes)
assert(fs.readFile(path) == bytes)
print(string.format("Wrote %s (%d bytes)", path, #bytes))
