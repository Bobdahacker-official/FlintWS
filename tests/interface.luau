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
	player.DisplayName = "Founder"
	player.UserId, player.Name, player.PlayerGui = 42, "abgreplicationerr", node("PlayerGui")
	local config = require("../src/Shared/Config")
	local me = {
		id = 42,
		shift = "Chef",
		rank = 0,
		badge = "Trainee",
		groupRole = "Owner",
		jobs = { Host = true, Server = true, Chef = true },
		career = { applied = false, certified = {}, counts = { Host = 0, Server = 0, Chef = 0 }, grade = 0 },
		role = "Owner",
		owner = true,
		admin = true,
		security = true,
		staff = true,
		eligible = true,
		setup = true,
		access = {},
		preferences = { motion = false, sound = false, jar = "Brass" },
		passes = {},
		points = 14,
		nextPoints = 20,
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
	function net.Request:InvokeServer(action, data)
		table.insert(calls, action)
		if action == "Setup" then
			me.setup = false
		end
		return { ok = true, state = state, message = "" }
	end
	net.Event = node("RemoteEvent")
	local rs = node("ReplicatedStorage")
	rs.Atlantic = net
	rs.Shared = node("Folder")
	rs.Shared.Config = config
	rs.Shared.Careers = require("../src/Shared/Careers")
	local run, input = node("RunService"), node("UserInputService")
	function input:GetFocusedTextBox()
		return nil
	end
	local services = {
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
	env.Instance = { new = node }
	env.game = {
		GetService = function(_, name)
			return assert(services[name], name)
		end,
	}
	local workspace = node("Workspace")
	workspace.Atlantic = node("Model")
	workspace.CurrentCamera = node("Camera")
	function workspace:GetServerTimeNow()
		return 100
	end
	env.workspace = workspace
	env.require = function(value)
		return value
	end
	env.script = { Parent = node("Scripts") }
	local function load(name, suffix)
		local src = fs.readFile("src/Client/" .. name .. ".luau")
		return luau.load(src .. (suffix or ""), { debugName = name, environment = env, injectGlobals = true })()
	end
	for _, name in { "HarborUI", "Dining", "Kitchen", "Desk", "Leisure" } do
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
	assert(a.route == "Setup")
	click("Use current settings")
	assert(calls[#calls] == "Setup" and not a.route)
	net.Event.OnClientEvent.fire("State", state)
	run.Heartbeat.fire()
	assert(not a.route)
	local function f2()
		input.InputBegan.fire({ KeyCode = r.Enum.KeyCode.F2 }, false)
	end
	f2()
	assert(a.route == "Admin")
	click("Manage")
	click("Warn")
	assert(calls[#calls] == "Admin")
	for _, tab in { "Server", "Audit", "Settings", "Players" } do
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
	click("Training and promotions")
	assert(a.route == "Careers")
	click("Start interview")
	assert(calls[#calls] == "Career")
	me.lesson = {
		course = "Application",
		index = 1,
		total = 3,
		token = 1,
		question = "A guest has an allergy. How do you help?",
		options = { "Check with the kitchen", "Guess", "Ignore" },
	}
	a.redraw(true)
	click("Choose")
	assert(calls[#calls] == "Career")
	me.lesson = nil
	me.career.applied = true
	a.redraw(true)
	click("Train")
	assert(calls[#calls] == "Career")
	click("Progress")
	click("Team")
	click("Host")
	assert(calls[#calls] == "Career")
	click("Training")
	a.go("Menu")
	click("+ Add")
	assert(#a.cart == 1)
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
	net.Event.OnClientEvent.fire("Prompt", { action = "Station", id = "Grill" })
	assert(#a.timers > 0)
	for _, fn in a.timers do
		fn(102.5)
		fn(105)
	end
	t.stage, t.server, state.tables[1].status = "Served", "Staff", "Served"
	a.go("Table")
	click("Settle bill")
	click("$20")
	assert(a.tip == 20)
	click("Settle check    $35")
	assert(calls[#calls] == "Bill")
	me.admin = false
	f2()
	assert(not a.route)
	print(string.format("Client %dx%d: founder setup, management, careers, orders, timer and tips passed", w, h))
end
