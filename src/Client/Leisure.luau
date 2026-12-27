local U = require(script.Parent:WaitForChild("HarborUI"))
return function(a)
	local function route(page)
		return function()
			a.go(page)
		end
	end
	local function preferences(key, value)
		a.send("Preferences", { [key] = value })
	end
	function a.pages.Home(b, f)
		local me = a.state.me
		b:primary(me.tableId and ("Table " .. me.tableId) or "Find a table", a.findTable)
		b:actions({
			{ "Table map", route("Host"), U.white },
			{ "Dining party", route("Social"), U.white },
			{ "Greetings", route("Emotes"), U.white },
			{ "Piano lounge", route("Jukebox"), U.white },
		}, 2)
		if me.passes.Segway then
			b:primary("Segway", function()
				a.send("Segway", {}, a.close)
			end, U.blue)
		end
		if me.security then
			b:primary("Security cameras", route("Camera"), U.blue)
		end
		f:primary("Passes", route("Store"), U.navy)
	end
	function a.pages.Settings(b, f)
		local me = a.state.me
		local musicOn = me.preferences.music == true
		b:card("Background music", "Expedition by Hyper Potions & Nokae", musicOn and "Mute" or "Unmute", function()
			preferences("music", not musicOn)
		end, musicOn and U.white or U.gold)
		b:actions({
			{
				U.sound and "Effects on" or "Effects off",
				function()
					preferences("sound", not U.sound)
				end,
				U.white,
			},
			{
				U.motion and "Motion on" or "Motion off",
				function()
					preferences("motion", not U.motion)
				end,
				U.white,
			},
		})
		if me.passes.Social then
			b:heading("Your tip jar")
			local choices = {}
			for _, name in { "Brass", "Sea glass", "Coral" } do
				table.insert(choices, {
					name,
					function()
						preferences("jar", name)
					end,
					name == me.preferences.jar and U.gold or U.white,
				})
			end
			b:actions(choices, 3)
		end
		if not me.tableId and me.shift == "Guest" and not me.practice and not me.queued and not a.follower() then
			b:primary("Replay tutorial", function()
				a.resetArrival(true)
				a.diningUpdate(nil, me)
				a.close()
			end, U.blue)
		end
		f:primary("Done", a.close, U.navy)
	end
	function a.pages.Emotes(b, f)
		local social = a.state.me.passes.Social
		local actions = {}
		for _, name in { "Wave", "Point", "Cheer", "Laugh", "Dance", "Dance2", "Dance3" } do
			if not social and #actions >= 2 then
				break
			end
			table.insert(actions, {
				name:gsub("(%d)", " %1"),
				function()
					a.send("Emote", { name = name }, a.close)
				end,
			})
		end
		b:actions(actions, 2, 56)
		if not social then
			b:card(
				"More greetings",
				"The Social pass adds five emotes and colored tip jars.",
				"Passes",
				route("Store"),
				U.gold
			)
		end
		f:primary("More", route("Home"), U.white)
	end
	function a.pages.Store(b, f)
		for _, key in { "VIP", "Chef", "Double", "Segway", "Social", "Jukebox", "Security" } do
			local pass = a.config.Passes[key]
			local owned = a.state.me.passes[key]
			local enabled = not owned and pass.id > 0
			local label = if owned then "Owned" elseif enabled then "View price" else "Off sale"
			local purchase = enabled and function()
				a.send("Purchase", { pass = key })
			end or nil
			b:card(
				pass.name,
				pass.description,
				label,
				purchase,
				if owned then U.sea elseif enabled then U.navy else U.slate
			)
		end
		f:primary("More", route("Home"), U.white)
	end
	function a.pages.Jukebox(b, f)
		local playing = false
		for _, part in workspace.Atlantic:GetDescendants() do
			if part:GetAttribute("Jukebox") then
				playing = part:GetAttribute("FirstBeat")
				break
			end
		end
		b:heading("Harbor")
		b:copy("An original piano piece for the dining room. Pull up a chair near the stage to listen.")
		if a.state.me.passes.Jukebox then
			b:primary(playing and "Pause the piano" or "Play Harbor", function()
				a.send("Jukebox", {}, function()
					if a.route == "Jukebox" then
						a.redraw()
					end
				end)
			end)
		else
			b:card(
				playing and "Now playing" or "The pianist is on break",
				"Jukebox pass holders can start the music.",
				"Passes",
				route("Store")
			)
		end
		f:primary("More", route("Home"), U.white)
	end

	function a.pages.Camera(_, f)
		local camera = workspace.CurrentCamera
		if not a.stopCamera then
			local mode, location, focus = camera.CameraType, camera.CFrame, camera.Focus
			a.stopCamera = function()
				camera.CameraType = mode
				camera.CFrame = location
				camera.Focus = focus
				a.stopCamera = nil
			end
		end
		local feeds = {}
		for _, part in workspace.Atlantic:GetDescendants() do
			local feed = part:GetAttribute("Camera")
			if feed and part:IsA("BasePart") then
				feeds[feed] = part
			end
		end
		local buttons = {}
		for _, name in { "Lobby", "Kitchen", "Dining", "Pier" } do
			local part = feeds[name]
			if not part then
				continue
			end
			if not feeds[a.feed] then
				a.feed = name
			end
			table.insert(buttons, {
				name,
				function()
					a.feed = name
					a.redraw()
				end,
				name == a.feed and U.gold or U.navy,
			})
		end
		local active = feeds[a.feed]
		if not active then
			f:primary("Leave monitors", a.close)
			return "No live feeds"
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = active.CFrame
		camera.Focus = active.CFrame * CFrame.new(0, 0, -30)
		f:actions(buttons, 4)
		return "Live   /   " .. a.feed
	end
end
