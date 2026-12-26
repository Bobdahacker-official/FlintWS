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
		local desk = a.tableById(me.tableId)
		b:card(
			"Welcome, " .. a.player.DisplayName,
			a.state.settings.open and "We're seating parties now." or "We're closed for new parties.",
			desk and ("Table " .. desk.id) or (me.queued and "Waiting list" or "Host stand"),
			function()
				a.tableId = me.tableId
				a.go(desk and "Table" or "Host")
			end,
			U.gold
		)
		if me.tray then
			local t = a.ticket(me.tray)
			if t then
				b:primary("Deliver to table " .. t.tableId, function()
					a.tableId = t.tableId
					a.go("Table")
				end, U.sea)
			end
		end
		b:heading("Dining")
		b:actions({
			{
				"Menu",
				function()
					a.tableId = me.tableId
					a.go("Menu")
				end,
			},
			{ "Order pad", route("Order") },
			{ "Table map", route("Host") },
			{
				"Tip jar",
				function()
					a.tableId = me.tableId
					a.tip = 0
					a.go("Tip")
				end,
			},
		})
		b:heading("Around the restaurant")
		local list =
			{ { "Staff room", route("Shift") }, { "Greetings", route("Emotes") }, { "Piano", route("Jukebox") } }
		if me.shift ~= "Guest" then
			table.insert(list, { "Kitchen", route("KDS") })
		end
		if me.passes.Segway then
			table.insert(list, {
				"Segway",
				function()
					a.send("Segway", {}, a.close)
				end,
			})
		end
		b:actions(list)
		b:heading("Preferences")
		b:actions({
			{
				U.sound and "Sound on" or "Sound off",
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
		f:primary("View passes", route("Store"))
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
		f:primary("Back to Atlantic", route("Home"), U.white)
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
		f:primary("Back to Atlantic", route("Home"), U.white)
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
		f:primary("Back to Atlantic", route("Home"), U.white)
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
