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
		local cover = b:row(98, U.navy)
		U.bookplate(cover, b.w, 98)
		local space = b.w - 151
		U.label(
			cover,
			15,
			10,
			space,
			19,
			a.state.settings.open and "OPEN FOR DINNER" or "CLOSED FOR SEATING",
			12,
			U.gold,
			U.bold
		)
		U.fit(U.label(cover, 15, 31, space, 53, "Welcome, " .. a.player.DisplayName, 27, U.paper, U.serif), 15, 29)
		if me.tray then
			local t = a.ticket(me.tray)
			if t then
				b:primary("Deliver to table " .. t.tableId, function()
					a.tableId = t.tableId
					a.go("Table")
				end, U.sea)
			end
		end
		local function myTable()
			a.tableId = me.tableId
			a.findTable()
		end
		local function menu()
			a.tableId = me.tableId
			a.go("Menu")
		end
		b:actions({
			{
				desk and ("Table " .. desk.id)
					or (a.follower() and "My party" or me.queued and "Waiting list" or "Find a table"),
				myTable,
				U.gold,
			},
			{ "Read the menu", menu, U.navy },
		}, 2, 47)
		if a.canApply() then
			b:card("Work at Atlantic", "Join us for a shift as a Trainee.", "Staff application", route("Shift"), U.sea)
		end
		local social = me.social
		if social then
			local event = social.event
			local count = #social.invites
			local prompt = if count > 0 then "Invites (" .. count .. ")" else "Table party"
			b:card(event.title, event.description, prompt, route("Social"), U.navy)
		end
		local function directory(title, links)
			local line = b:row(30)
			U.label(line, 2, 0, b.w - 4, 28, title, 21, U.navy, U.serif)
			U.box(line, 0, 30, b.w, 1, U.brass)
			local columns = if b.w >= 470 then 3 else 2
			local width = b.w / columns
			local row
			for i, item in links do
				local col = (i - 1) % columns
				if col == 0 then
					row = b:row(43)
					U.box(row, 0, 44, b.w, 1, U.hair)
				end
				local x = col * width
				local name = item[1]
				local go = item[2]
				local button = U.button(row, x, 0, width - 2, 43, name, go, U.paper, U.navy, 2)
				button.TextXAlignment = Enum.TextXAlignment.Left
				U.label(row, x + width - 21, 4, 16, 31, "›", 23, U.brass, U.serif)
			end
		end
		local links = {
			{
				"Order pad",
				function()
					a.tableId = me.tableId
					a.go("Order")
				end,
			},
			{ "Table map", route("Host") },
			{
				"Tip jar",
				function()
					a.tableId = me.tableId
					a.tip = 0
					a.go("Tip")
				end,
			},
			{ "Greetings", route("Emotes") },
			{ "Piano lounge", route("Jukebox") },
			{ "Passes", route("Store") },
		}
		if a.follower() then
			links[1] = { "My party", route("Social") }
			table.remove(links, 3)
		end
		directory("At your table", links)
		local staff = {}
		if me.eligible then
			table.insert(staff, { "Staff room", route("Shift") })
			table.insert(staff, { "Training", route("Careers") })
			table.insert(staff, { me.basic and "Dining floor" or "Kitchen", route("KDS") })
		end
		if me.admin then
			table.insert(staff, { "Management", route("Admin") })
		end
		if me.passes.Segway then
			table.insert(staff, {
				"Segway",
				function()
					a.send("Segway", {}, a.close)
				end,
			})
		end
		if #staff > 0 then
			directory("Staff and benefits", staff)
		end
		b:heading("Settings")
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
		f:primary("Return to the restaurant", a.close, U.navy)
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
