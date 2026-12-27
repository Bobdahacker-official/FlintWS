local luau = require("@lune/luau")
local fs = require("@lune/fs")
return function(game)
	assert(game.HttpService.HttpEnabled)
	local music = game.SoundService.BackgroundMusic
	assert(music:IsA("Sound") and music.SoundId == "rbxassetid://7023887630")
	assert(music.Looped and math.abs(music.Volume - 0.2) < 0.001)
	local venue = game.Workspace.Atlantic
	require("./walk")(venue)
	require("./arrival")(venue)
	require("./doors")(game)
	assert(venue and game.Workspace.CurrentCamera)
	local server = game.ServerScriptService
	assert(
		server.Bootstrap:IsA("Script") and server.World.Runtime and server.Systems.Main and server.Extras.Serviceware
	)
	local client = game.StarterPlayer.StarterPlayerScripts
	for _, name in { "Atlantic", "Arrival", "ChefView", "HarborUI", "Desk", "Dining", "Kitchen", "Leisure", "Piano" } do
		assert(client:FindFirstChild(name), "Missing client " .. name)
	end
	assert(game.StarterGui and game.ReplicatedStorage.Shared.Config)
	assert(game.ReplicatedStorage.Shared.Social:IsA("ModuleScript"))
	assert(game.ReplicatedStorage.Shared.Careers:IsA("ModuleScript"))
	for _, name in
		{
			"Service",
			"Storage",
			"Staff",
			"Access",
			"Guard",
			"Moderation",
			"Social",
			"Logbook",
			"RankSync",
			"Preview",
			"Visits",
		}
	do
		assert(server.Systems:FindFirstChild(name), "Missing server module " .. name)
	end
	for _, name in { "Atmosphere", "BloomEffect", "SunRaysEffect", "DepthOfFieldEffect", "ColorCorrectionEffect" } do
		assert(game.Lighting:FindFirstChildOfClass(name), name)
	end
	local parts, seats, prompts, scripts, signs = 0, 0, 0, 0, 0
	local tables, chairs, actions, stations, widgets, slots = {}, {}, {}, {}, {}, {}
	local plantings, training, plants = {}, {}, 0
	local spawn, piano
	for _, obj in game:GetDescendants() do
		if obj:GetAttribute("Planting") then
			local kind = obj:GetAttribute("Planting")
			plants += 1
			plantings[kind] = (plantings[kind] or 0) + 1
			assert(obj:FindFirstChildOfClass("WedgePart"), "Missing foliage in " .. kind)
		end
		if obj:IsA("LuaSourceContainer") then
			scripts += 1
			assert(#obj.Source > 0 and luau.compile(obj.Source), obj:GetFullName())
		elseif obj:IsA("BasePart") then
			parts += 1
			local size = obj.Size
			assert(obj.Anchored and math.min(size.X, size.Y, size.Z) > 0, obj:GetFullName())
			assert(obj.CFrame.Position.Magnitude < 2000, obj:GetFullName())
			if obj:GetAttribute("Jukebox") then
				piano = obj
			end
			if obj:IsA("SpawnLocation") then
				spawn = obj
			end
			local id = obj:GetAttribute("TableTop")
			if id then
				assert(not tables[id], "Duplicate table " .. id)
				tables[id] = obj
			end
			if obj:IsA("Seat") then
				seats += 1
				local tableId = obj:GetAttribute("TableId")
				if tableId then
					chairs[tableId] = chairs[tableId] or {}
					table.insert(chairs[tableId], obj)
				end
			end
		elseif obj:IsA("ProximityPrompt") then
			prompts += 1
			local action = assert(obj:GetAttribute("Action"), obj:GetFullName())
			local id = obj:GetAttribute("Id")
			actions[action] = (actions[action] or 0) + 1
			assert(obj.MaxActivationDistance > 0 and obj.ActionText ~= "" and obj.ObjectText ~= "")
			if action == "Training" then
				assert(not training[id] and obj.MaxActivationDistance <= 9)
				training[id] = obj.Parent
			end
			if action == "Station" then
				stations[id] = true
			end
			if action == "Table" then
				widgets[id] = obj.Parent
			end
		elseif obj:IsA("SurfaceGui") then
			assert(obj.Parent:IsA("BasePart") and #obj:GetChildren() > 0)
			signs += 1
		elseif obj:GetAttribute("ImageSlot") then
			slots[obj:GetAttribute("ImageSlot")] = true
		end
	end
	for _, kind in { "Beach rose", "Kentia palm", "Sea oats", "Bird of paradise", "Mixed border", "Cut flowers" } do
		assert(plantings[kind], "Missing planting: " .. kind)
	end
	for _, post in { "Training", "Welcome", "Order", "Serve" } do
		assert(training[post] and training[post]:IsDescendantOf(venue["Service school"]), post)
	end
	assert(actions.Training == 4)
	print("Checked four practice stations and " .. plants .. " planting groups")
	assert(piano and spawn and spawn.Neutral)
	for id = 1, 28 do
		local top = tables[id]
		assert(top and widgets[id] == top and #chairs[id] == 4, "Table " .. id)
		for _, chair in chairs[id] do
			local offset = top.CFrame:PointToObjectSpace(chair.CFrame.Position)
			assert(
				math.abs(math.abs(offset.X) - 1.86) < 0.05 and math.abs(math.abs(offset.Z) - 3.77) < 0.05,
				"Chair offset " .. id
			)
			assert(
				chair.CFrame.LookVector:Dot((top.CFrame.Position - chair.CFrame.Position).Unit) > 0.75,
				"Chair orientation " .. id
			)
		end
	end
	for _, key in { "Prep", "Grill", "Fryer", "Oven", "Drink", "Plate", "Wash" } do
		assert(stations[key], key)
	end
	assert(actions.Door == #venue.Doors:GetChildren())
	assert(slots.Logo and slots.Frame and slots.Menu and slots.Emblem)
	assert(piano == venue.Reception["Piano lounge"].Keybed)
	for _, key in { "Host", "Shift", "Admin", "Security", "KDS", "Jukebox", "Lounge", "Tip", "Menu", "Store" } do
		assert(actions[key], key)
	end
	print(
		string.format(
			"Read back %d scripts, %d parts, %d seats, %d prompts and %d signs",
			scripts,
			parts,
			seats,
			prompts,
			signs
		)
	)
	for key, name in { banner = "atlantic-banner", icon = "atlantic-icon" } do
		local png = fs.readFile("assets/" .. name .. ".png")
		local w, h = string.unpack(">I4I4", png, 17)
		assert(w == (if key == "banner" then 1920 else 512) and h == (if key == "banner" then 1080 else 512))
	end
end
