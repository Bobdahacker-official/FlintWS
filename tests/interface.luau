-- Runs the client against a signal and text measurement adapter.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local function signal()
	local listeners = {}
	return {
		Connect = function(_, fn)
			table.insert(listeners, fn)
		end,
		fire = function(...)
			for _, fn in listeners do
				fn(...)
			end
		end,
	}
end
return function(w, h)
	local env = table.clone(r)
	local calls, buttons = {}, {}
	local function node(kind)
		local obj = {
			ClassName = kind,
			Name = kind,
			children = {},
			AbsoluteSize = r.Vector2.new(w, h),
			CanvasPosition = r.Vector2.zero,
			Visible = true,
		}
		for _, event in
			{
				"Activated",
				"MouseEnter",
				"MouseLeave",
				"SelectionGained",
				"SelectionLost",
				"MouseButton1Down",
				"MouseButton1Up",
				"CharacterRemoving",
				"CharacterAdded",
				"OnClientEvent",
				"InputBegan",
				"InputEnded",
				"WindowFocusReleased",
				"Heartbeat",
				"PreSimulation",
			}
		do
			obj[event] = signal()
		end
		function obj:GetAttribute(key)
			return self[key]
		end
		function obj:GetPropertyChangedSignal(key)
			self[key .. "Changed"] = signal()
			return self[key .. "Changed"]
		end
		function obj:FindFirstChild(name)
			for _, v in self.children do
				if v.Name == name then
					return v
				end
			end
			return nil
		end
		function obj:WaitForChild(name)
			return assert(self[name], name)
		end
		function obj:Destroy()
			self.Parent = nil
			self:ClearAllChildren()
		end
		function obj:ClearAllChildren()
			for _, child in self.children do
				child:Destroy()
			end
			table.clear(self.children)
		end
		function obj:GetDescendants()
			return self.children
		end
		if kind == "TextButton" then
			table.insert(buttons, obj)
		end
		return setmetatable(obj, {
			__newindex = function(self, key, value)
				if key == "Parent" and value then
					table.insert(value.children, self)
				end
				rawset(self, key, value)
			end,
		})
	end
	local player = node("Player")
	player.DisplayName = "Marina"
	player.UserId, player.Name, player.PlayerGui = 42, "Marina", node("PlayerGui")
	local config = require("../src/Shared/Config")
	local me = {
		id = 42,
		shift = "Guest",
		groupRole = "Owner",
		career = { history = {} },
		role = "Owner",
		owner = true,
		admin = true,
		security = true,
		staff = true,
		eligible = true,
		access = {},
		preferences = { motion = false, sound = false, music = false, jar = "Brass" },
		passes = {},
		points = 14,
		tips = 75,
	}
	for n in config.Passes do
		me.passes[n] = true
	end
	for _, k in { "warn", "kick", "tempban", "mute", "announce", "unban", "restock", "freeze", "jail", "ban" } do
		me.access[k] = true
	end
	local state = {
		me = me,
		settings = table.clone(config.Defaults),
		tables = {},
		queue = { { name = "Guest", id = 1, size = 2 } },
		players = { { id = 1, name = "Guest", role = "Guest", shift = "Guest" } },
		tickets = {},
		audit = { "Manager opened the dining room." },
	}
	for i = 1, 28 do
		table.insert(state.tables, { id = i, status = "Available", capacity = 4, vip = i >= 25 })
	end
	local net = node("Folder")
	net.Request = node("RemoteFunction")
	-- Simulate Roblox's remote serialization. Server-side mutations only become
	-- visible on a new snapshot, including changes nested inside live sessions.
	local function clone(root)
		if type(root) ~= "table" then
			return root
		end
		local out = {}
		for k, v in root do
			out[k] = clone(v)
		end
		return out
	end
	local sent
	function net.Request:InvokeServer(action, data)
		table.insert(calls, action)
		sent = clone(data)
		if action == "Shift" then
			assert(me.eligible and type(data.onDuty) == "boolean" and data.role == nil)
			me.shift = data.onDuty and me.role or "Guest"
			me.staff = data.onDuty or me.admin
		elseif action == "Apply" then
			assert(me.book.meals > 0 and not me.book.applied and not me.tableId)
			me.book.applied = true
			me.role, me.basic, me.eligible = "Trainee", true, true
			me.progress = { tasks = 0, days = 0, goal = 3, target = "Worker", ready = false, token = 1 }
		elseif action == "Preferences" then
			if data.music ~= nil then
				me.preferences.music = data.music
			end
			if data.tutorialDone ~= nil then
				me.preferences.tutorialDone = data.tutorialDone
			end
		end
		return { ok = true, state = clone(state), message = "" }
	end
	net.Event = node("RemoteEvent")
	local rs = node("ReplicatedStorage")
	rs.Atlantic = net
	rs.Shared = node("Folder")
	rs.Shared.Config = config
	local run, input = node("RunService"), node("UserInputService")
	function input:GetFocusedTextBox()
		return nil
	end
	local services = {
		GroupService = {
			PromptJoinAsync = function(_, id)
				assert(id == 247504929)
				return { Name = "Joined" }
			end,
		},
		ReplicatedStorage = rs,
		RunService = run,
		UserInputService = input,
		TextChatService = {},
		Players = { LocalPlayer = player },
		TweenService = {},
		SoundService = node("SoundService"),
		TextService = {
			GetTextSize = function(_, txt, sz, _, area)
				assert(type(txt) == "string" and area.X > 0)
				return r.Vector2.new(area.X, math.ceil((#txt + 1) * sz * 0.53 / area.X) * sz * 1.15)
			end,
		},
	}
	local music = node("Sound")
	services.SoundService.BackgroundMusic = music
	env.task = {
		delay = function(seconds, fn)
			env.later = fn
		end,
		defer = function(fn)
			fn()
		end,
	}
	env.Instance = { new = node }
	env.game = {
		GetService = function(_, name)
			return assert(services[name], name)
		end,
	}
	local workspace = node("Workspace")
	workspace.Atlantic = node("Model")
	workspace.Atlantic.Name, workspace.Atlantic.Parent = "Atlantic", workspace
	local hall = node("Model")
	hall.Name, hall.Parent = "Dining", workspace.Atlantic
	local tableModel = node("Model")
	tableModel.Name, tableModel.Parent = "Table 15", hall
	local linen = node("Part")
	linen.Name, linen.Parent = "Linen", tableModel
	linen.Position = r.Vector3.new(-25, 3, 24)
	player.Character = node("Model")
	local avatar = node("Part")
	avatar.Name, avatar.Parent, avatar.Position = "HumanoidRootPart", player.Character, r.Vector3.new(0, 3, 97)
	workspace.CurrentCamera = node("Camera")
	local camera = workspace.CurrentCamera
	camera.CFrame = r.CFrame.new(4, 7, 2)
	camera.CameraType = r.Enum.CameraType.Custom
	camera.ViewportSize = r.Vector2.new(w, h)
	camera.FieldOfView = 70
	local chefs = node("Folder")
	chefs.Name, chefs.Parent = "PreviewChefs", net
	local chef = node("Model")
	chef.Name, chef.Parent, chef.ChefCamera = "Grill", chefs, r.CFrame.new(10, 4, 20)
	function workspace:GetServerTimeNow()
		return 100
	end
	env.workspace = workspace
	env.require = function(value)
		return value
	end
	env.script = { Parent = node("Scripts") }
	for _, name in { "Careers", "Social" } do
		rs.Shared[name] = luau.load(
			fs.readFile("src/Shared/" .. name .. ".luau"),
			{ debugName = name, environment = env, injectGlobals = true }
		)()
	end
	local function load(name, suffix)
		local src = fs.readFile("src/Client/" .. name .. ".luau")
		return luau.load(src .. (suffix or ""), { debugName = name, environment = env, injectGlobals = true })()
	end
	for _, name in { "HarborUI", "ChefView", "Arrival", "Dining", "Kitchen", "Desk", "Leisure" } do
		env.script.Parent[name] = load(name)
	end
	local a = load("Atlantic.client", "\nreturn app")
	local function click(name)
		for i = #buttons, 1, -1 do
			local b = buttons[i]
			if b.Parent and b.Text == name then
				b.Activated.fire()
				return
			end
		end
		error("Missing button " .. name)
	end
	local function update()
		net.Event.OnClientEvent.fire("State", clone(state))
		run.Heartbeat.fire()
	end
	local function shownText(root, phrase)
		if not root.Visible then
			return false
		end
		if root.ClassName == "TextLabel" and root.Text:find(phrase, 1, true) then
			return true
		end
		for _, child in root.children do
			if child.Parent == root and shownText(child, phrase) then
				return true
			end
		end
		return false
	end
	local function visible(name)
		for _, button in buttons do
			local live = button
			if button.Text == name then
				while live and live.Visible and live ~= player.PlayerGui do
					live = live.Parent
				end
				if live == player.PlayerGui then
					return true
				end
			end
		end
		return false
	end
	run.Heartbeat.fire()
	assert(not a.route and calls[1] == "Sync" and #calls == 1)
	assert(visible("Management") and visible("Staff") and visible("Settings"))
	assert(music.Playing == false)
	net.Event.OnClientEvent.fire("Announcement", "Dinner is open")
	net.Event.OnClientEvent.fire("Notice", "Ordinary notification")
	assert(shownText(player.PlayerGui, "Dinner is open"))
	click("Settings")
	click("Unmute")
	run.Heartbeat.fire()
	assert(music.Playing and not me.preferences.sound and calls[#calls] == "Preferences")
	click("Mute")
	run.Heartbeat.fire()
	assert(not music.Playing and not me.preferences.sound)
	a.close()
	update()
	assert(not a.route)
	local function f2()
		input.InputBegan.fire({ KeyCode = r.Enum.KeyCode.F2 }, false)
	end
	f2()
	assert(a.route == "Admin")
	assert(not visible("Test as a player"))
	me.canPreview = true
	update()
	click("Test as a player")
	click("Start")
	assert(calls[#calls] == "Preview" and sent.verb == "Start" and sent.mode == "Senior")
	state.preview = { index = 1, name = "Player1", mode = "Senior", other = "Player2" }
	me.canPreview = nil
	update()
	assert(a.route == "Careers" and visible("Use Player2"))
	click("Use Player2")
	assert(sent.verb == "Switch")
	state.preview = { index = 2, name = "Player2", mode = "Senior", other = "Player1" }
	me.admin, me.owner, me.role = false, false, "Worker"
	update()
	assert(a.route == "Careers" and not visible("Open session") and visible("Use Player1"))
	click("End test")
	assert(sent.verb == "End")
	state.preview = nil
	me.admin, me.owner, me.role = true, true, "Owner"
	update()
	assert(not a.route and not visible("End test"))
	click("Management")
	click("Announcements")
	click("Send")
	assert(calls[#calls] == "Admin" and sent.command == "announce" and sent.preset == 2)
	click("Back to management")
	click("Players")
	click("Manage")
	click("Warn")
	assert(calls[#calls] == "Admin")
	assert(not visible("Settings"))
	for _, tab in { "Server", "Audit", "Players" } do
		click("Back to management")
		click(tab)
	end
	f2()
	assert(not a.route)
	for _, route in
		{ "Home", "Shift", "Menu", "Host", "Order", "Table", "Tip", "KDS", "Store", "Emotes", "Jukebox", "Admin" }
	do
		a.go(route)
		assert(a.route == route, route)
	end
	a.go("Shift")
	click("Check role")
	assert(calls[#calls] == "Career" and sent.verb == "Refresh")
	click("Training")
	assert(a.route == "Careers")
	click("Trainee to Worker")
	click("10 min")
	click("Schedule session")
	assert(sent.verb == "Schedule" and sent.scope == "Trainee" and sent.minutes == 10)
	state.training = {
		id = me.id,
		scope = "Trainee",
		host = player.Name,
		phase = "Scheduled",
		starts = 1500,
		ends = 3300,
		waiting = 1,
	}
	update()
	assert(not visible("Open session") and #a.timers > 0)
	click("Cancel session")
	assert(sent.verb == "End")
	state.training = nil
	update()
	click("Now")
	click("Open session")
	assert(calls[#calls] == "Career" and sent.verb == "Open")
	state.training = { id = me.id, host = player.Name, phase = "Open", ends = 1400 }
	local member = state.players[1]
	member.practice = { stage = "Waiting", errors = 0, attempt = 2 }
	update()
	click("Call to welcome bell")
	assert(sent.verb == "Call" and sent.id == member.id and sent.attempt == 2)
	member.practice.stage = "Greeted"
	update()
	click("Choose an order")
	click("Cedar plank salmon")
	click("Peach iced tea")
	click("Send order to " .. member.name)
	assert(sent.verb == "Assign" and sent.main == "salmon" and sent.drink == "tea")
	member.practice.stage = "Review"
	member.practice.items = { "salmon", "tea" }
	update()
	click("Pass")
	assert(sent.verb == "Pass" and sent.id == member.id)
	member.practice = nil
	state.training = nil
	member.progress =
		{ target = "Worker", tasks = 2, days = 1, goal = 3, passed = true, trainerId = me.id, early = true, token = 41 }
	update()
	state.rankSync = "Automatic group ranking enabled"
	update()
	assert(shownText(player.PlayerGui, state.rankSync))
	click("Recommend " .. member.name)
	assert(calls[#calls] == "Book" and sent.verb == "Recommend" and sent.title == "Worker" and sent.token == 41)
	member.progress.review = { title = "Worker", by = player.Name }
	member.progress.token += 1
	update()
	click("Promote " .. member.name)
	assert(calls[#calls] == "Book" and sent.verb == "Promote" and sent.id == member.id and sent.token == 42)
	click("Hold")
	assert(sent.verb == "Hold")
	me.admin, me.owner = false, false
	update()
	assert(not visible("Hold") and not shownText(player.PlayerGui, state.rankSync))
	member.progress = nil
	state.rankSync = nil
	a.close()
	local function rank(name, eligible, admin)
		me.role, me.groupRole = name, name
		me.shift = "Guest"
		me.eligible, me.admin, me.staff, me.owner = eligible, admin, admin, name == "Owner"
		update()
	end
	for _, name in { "Guest", "Member", "Customer" } do
		rank(name, false, false)
		f2()
		assert(not a.route and not visible("Management"))
		a.go("Shift")
		assert(not visible("Clock in"))
		if name == "Guest" then
			click("Join group")
			assert(calls[#calls] == "Career" and sent.verb == "Refresh")
		end
		a.close()
	end
	for i, name in { "Management", "Top Management", "Owner", "Senior Worker", "Worker", "Trainee" } do
		rank(name, true, i <= 3)
		assert(visible("Management") == (i <= 3))
		a.go("Shift")
		assert(visible("Clock in"))
		click("Clock in")
		run.Heartbeat.fire()
		assert(me.shift == name and visible("Clock out") and visible("Kitchen tickets"))
		click("Clock out")
		run.Heartbeat.fire()
		assert(me.shift == "Guest" and visible("Clock in"))
		a.close()
	end
	state.training = { id = 888, host = "Trainer", phase = "Open", ends = 1500 }
	update()
	for _, post in { "Training", "Welcome", "Order", "Serve" } do
		net.Event.OnClientEvent.fire("Prompt", { action = "Training", id = post })
		assert(a.route == "Careers")
	end
	state.training.phase = "Scheduled"
	state.training.starts = 1400
	state.training.scope = "Worker"
	update()
	assert(not visible("Remind me") and not visible("Join session"))
	state.training.scope = "Trainee"
	update()
	click("Remind me")
	assert(sent.verb == "Wait")
	me.waitingTraining = true
	update()
	click("Cancel reminder")
	assert(sent.verb == "Unwait")
	state.training.phase = "Open"
	me.waitingTraining = false
	me.progress = { tasks = 0, goal = 3, days = 0, target = "Worker", ready = false }
	update()
	assert(not visible("Join session"))
	click("Attend anyway")
	assert(calls[#calls] == "Career" and sent.verb == "Join" and sent.acceptWarning)
	me.progress.tasks, me.progress.ready = 3, true
	update()
	click("Join session")
	assert(calls[#calls] == "Career" and sent.verb == "Join" and not sent.acceptWarning)
	me.practice = { stage = "Welcome", attempt = 43, errors = 0 }
	update()
	click("Ring welcome bell")
	assert(sent.verb == "Greet" and sent.attempt == 43)
	me.practice.stage = "Order"
	me.practice.items = { "salmon", "tea" }
	update()
	click("Cedar plank salmon")
	click("Peach iced tea")
	click("Enter order")
	assert(sent.verb == "Ticket" and sent.main == "salmon" and sent.drink == "tea" and sent.attempt == 43)
	me.practice.stage = "Serve"
	update()
	click("Serve guest")
	assert(sent.verb == "Deliver" and sent.attempt == 43)
	me.practice = nil
	me.career.history = { { at = os.time(), result = "Passed", trainer = "Trainer" } }
	state.training = nil
	update()
	a.go("Shift")
	click("Clock in")
	run.Heartbeat.fire()
	click("Host stand")
	click("Seat party")
	click(if visible("T1\nOpen") then "T1\nOpen" else "T1\n4 seats")
	assert(calls[#calls] == "Seat" and sent.userId == 1 and sent.tableId == 1)
	state.tables[1] = { id = 1, status = "Seated", guest = "Guest", userId = 1, capacity = 4 }
	state.queue = {}
	update()
	net.Event.OnClientEvent.fire("Prompt", { action = "Table", id = 1 })
	click("Take order")
	click("+ Add")
	assert(#a.cart == 1)
	local dish = a.cart[1]
	local price = config.ById[dish].price
	click("Order pad (1)   $" .. price)
	click("Send ticket   $" .. price)
	assert(calls[#calls] == "Order" and sent.tableId == 1 and sent.items[1] == dish and #a.cart == 0)
	local t = {
		id = 1,
		tableId = 1,
		items = { "tea", "cake" },
		total = 15,
		stage = "Grill",
		quality = "Cooking",
		duration = 5,
		started = 97,
		stations = { "Prep", "Grill", "Plate" },
	}
	state.tickets = { t }
	state.tables[1] = { id = 1, ticket = 1, userId = 42, guest = player.Name, capacity = 4, status = "Preparing" }
	a.tableId = 1
	update()
	local start = camera.CFrame
	a.watchChef(t)
	assert(a.route == "Chef" and camera.CameraType == r.Enum.CameraType.Scriptable and camera.CFrame == chef.ChefCamera)
	assert(camera.FieldOfView == (h > w and 76 or 52))
	click("Back to table 1")
	assert(
		not a.route
			and camera.CameraType == r.Enum.CameraType.Custom
			and camera.CFrame == start
			and camera.FieldOfView == 70
	)
	net.Event.OnClientEvent.fire("Prompt", { action = "Station", id = "Grill" })
	assert(#a.timers > 0)
	for _, fn in a.timers do
		fn(102.5)
		fn(105)
	end
	click("Finish")
	assert(calls[#calls] == "Cook" and sent.station == "Grill")
	t.stage = "Ready"
	update()
	a.go("KDS")
	click("Pick up at the counter")
	assert(calls[#calls] == "Pickup")
	t.stage = "Delivery"
	me.tray = t.id
	update()
	a.go("Table")
	click("Serve")
	assert(calls[#calls] == "Serve" and sent.tableId == 1)
	me.tray = nil
	t.stage, t.server, state.tables[1].status = "Served", "Staff", "Served"
	update()
	a.go("Table")
	click("Settle bill")
	click("$20")
	assert(a.tip == 20)
	click("Settle check    $35")
	assert(calls[#calls] == "Bill")
	state.tables[1].status = "Needs Cleaning"
	state.tables[1].ticket = nil
	state.tickets = {}
	update()
	net.Event.OnClientEvent.fire("Prompt", { action = "Station", id = "Wash" })
	click("Wash")
	assert(calls[#calls] == "Clean")
	a.close()
	f2()
	assert(not a.route)
	-- A first visit starts with dinner, before the application is available.
	me.progress = nil
	me.book = { meals = 0, applied = false, postcards = {} }
	local social = {
		open = true,
		canInvite = true,
		members = {},
		available = { { id = 35, name = "Ray" } },
		invites = {},
		sent = {},
		event = {
			key = "sail",
			title = "Harbor regatta",
			description = "Share a meal.",
			nextTitle = "Lighthouse supper",
			ends = 800,
			meals = 0,
			toasts = 0,
		},
	}
	me.social = social
	rank("Guest", false, false)
	assert(visible("Skip tutorial") and not visible("Book"))
	local marker = linen:FindFirstChild("Directions")
	assert(marker and marker.Parent == linen)
	click("Skip tutorial")
	assert(calls[#calls] == "Preferences" and sent.tutorialDone and not marker.Parent)
	a.resetArrival(true)
	update()
	assert(visible("Skip tutorial"))
	state.tables[15].status = "Needs Cleaning"
	update()
	assert(not visible("Book"))
	state.tables[15].status = "Available"
	update()
	avatar.Position = r.Vector3.new(-16, 3, 24)
	run.Heartbeat.fire()
	assert(visible("Book"))
	click("Book")
	assert(calls[#calls] == "Seat" and sent.tableId == 15 and sent.userId == me.id and a.route == "Menu")
	me.tableId = 15
	state.tables[15] = { status = "Seated", guest = "Guest", id = 15, userId = 42, capacity = 4 }
	update()
	click("+ Add")
	local selected = a.cart[1]
	click("Review (1)")
	assert(visible("Place order  $" .. config.ById[selected].price))
	click("Add dishes")
	click("Place order  $" .. config.ById[selected].price)
	assert(calls[#calls] == "Order" and sent.tableId == 15 and sent.items[1] == selected)
	me.tableId = nil
	state.tables[15] = { id = 15, status = "Available", capacity = 4 }
	update()
	a.close()
	click("Party")
	assert(a.route == "Social")
	click("Invite")
	assert(calls[#calls] == "Social" and sent.verb == "Invite" and sent.id == 35)
	social.invites = { { id = 35, name = "Ray", expires = 160 } }
	social.available = {}
	update()
	click("Join group")
	assert(sent.verb == "Accept" and sent.id == 35)
	social.leaderId, social.invites, social.canInvite = 35, {}, false
	social.members = { { id = 35, name = "Ray" }, { id = 42, name = "Marina" } }
	update()
	click("Browse menu")
	assert(not visible("+ Add"))
	a.go("Host")
	assert(not visible("Join waiting list"))
	a.tableId = 15
	a.go("Table")
	assert(not visible("Book"))
	me.tableId = 15
	t.stage, t.tableId = "Grill", 15
	state.tickets = { t }
	state.tables[15] = { id = 15, capacity = 4, userId = 35, guest = "Ray", status = "Preparing", ticket = t.id }
	update()
	a.close()
	click("Raise a glass")
	assert(a.route == "Social")
	assert(calls[#calls] == "Social" and sent.verb == "Toast")
	t.stage, state.tables[15].status = "Served", "Served"
	update()
	click("Table 15")
	assert(not visible("Settle bill"))
	a.go("Tip")
	assert(not visible("Settle check    $15"))
	a.close()
	me.tableId, me.book.meals = nil, 1
	state.tickets = {}
	state.tables[15] = { id = 15, capacity = 4, status = "Available" }
	update()
	assert(visible("Staff application"))
	click("Staff application")
	assert(visible("Join group") and not visible("Apply as Trainee"))
	rank("Customer", false, false)
	click("Apply as Trainee")
	run.Heartbeat.fire()
	assert(calls[#calls] == "Apply" and me.role == "Trainee" and me.groupRole == "Customer")
	assert(visible("Table party") and not visible("Clock in"))
	social.members, social.leaderId = {}, nil
	update()
	click("Clock in")
	run.Heartbeat.fire()
	assert(not visible("Kitchen tickets") and shownText(player.PlayerGui, "Wait for Management"))
	state.tables[1] =
		{ id = 1, capacity = 4, guest = "Bay", regular = true, status = "Seated", request = { "cod", "tea" } }
	update()
	click("Dining floor")
	click("View table")
	click("Take order")
	assert(calls[#calls] == "Order" and sent.tableId == 1 and sent.items[1] == "cod" and sent.items[2] == "tea")
	t.tableId, t.stage = 1, "Ready"
	state.tickets = { t }
	state.tables[1].status, state.tables[1].ticket = "Preparing", t.id
	update()
	a.go("KDS")
	assert(not visible("Pick up at the counter"))
	t.stage, state.tables[1].status = "Served", "Served"
	update()
	a.go("Table")
	assert(not visible("Settle bill"))
	state.tables[1].status = "Needs Cleaning"
	state.tables[1].ticket = nil
	state.tickets = {}
	update()
	click("Clear table")
	assert(calls[#calls] == "Clean" and sent.tableId == 1)
	me.trained, me.basic = true, false
	me.progress.passed, me.progress.trainer = true, "Trainer"
	update()
	click("My shift")
	assert(visible("Kitchen tickets"))
	print(
		string.format(
			"Client %dx%d: new HUD, chef camera, private previews, guest arrival, table marker, shared dinner, application, floor duties, training, promotions, management and music passed",
			w,
			h
		)
	)
end
