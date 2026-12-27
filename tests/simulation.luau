-- Exercise the real server modules with a controllable clock and in-memory Roblox
-- service adapters. Instance construction, geometry and welds use Lune's rbx-dom.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
return function()
	local time = 100
	local users, db, shared = {}, {}, {}
	local serial = 0
	local visits = {}
	local services = {
		AnalyticsService = {
			LogFunnelStepEvent = function(_, _, kind, id, step, label, fields)
				assert(id and label and fields.CustomField01)
				table.insert(visits, { kind, step })
			end,
		},
		ReplicatedStorage = { Shared = shared },
		Players = {
			GetPlayerByUserId = function(_, id)
				return users[id]
			end,
			GetUserIdFromNameAsync = function(_, n)
				return if n == "abgreplicationerr" then 42 else 80
			end,
		},
		DataStoreService = {
			GetDataStore = function(_, name)
				local store = db[name] or {}
				db[name] = store
				return {
					UpdateAsync = function(_, key, f)
						local v = f(store[key])
						if v ~= nil then
							store[key] = v
						end
						return v
					end,
					GetAsync = function(_, key)
						return store[key]
					end,
				}
			end,
		},
		HttpService = {
			GenerateGUID = function()
				serial += 1
				return "session" .. serial
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
		},
		GroupService = {},
		MarketplaceService = {},
		TweenService = {},
	}
	local env = table.clone(r)
	env.game = {
		GetService = function(_, s)
			return assert(services[s], s)
		end,
	}
	env.workspace = {
		GetServerTimeNow = function()
			return time
		end,
	}
	env.require = function(m)
		return assert(m)
	end
	local function load(path)
		return luau.load(
			fs.readFile("src/" .. path .. ".luau"),
			{ debugName = path, environment = env, injectGlobals = true }
		)()
	end
	shared.Config = load("Shared/Config")
	local config = shared.Config
	local store = load("Server/Systems/Storage")
	-- Simulate an old override left by a previous release.
	db.AtlanticRestaurant_Settings_v1 = { restaurant = { version = 4, settings = { groupId = 0, open = false } } }
	local session = assert(store.open(101))
	assert(not store.open(101))
	local data = { session = session, id = 101, points = 55, tips = 14, preferences = { motion = false } }
	assert(store.save(data, false))
	assert(store.save(data, true))
	local nextSession = assert(store.open(101))
	assert(
		nextSession.data.points == 55 and nextSession.data.tips == 14 and nextSession.data.preferences.motion == false
	)
	assert(store.ban(202, 42, -1, "Closed"))
	assert(select(2, store.checkBan(202)).by == 42)
	assert(store.ban(202, 42, os.time() - 1, "Expired"))
	assert(not select(2, store.checkBan(202)))
	for i = 1, 201 do
		store.log(tostring(i))
	end
	store.flush()
	local count = 0
	for _, page in db.AtlanticRestaurant_Audit_v1 do
		count += #page
	end
	assert(count == 201)
	local access = load("Server/Systems/Access")
	access.resolve()
	assert(access.owner({ UserId = 42, Name = "NewName" }))
	for _, name in config.Founders do
		assert(access.owner({ UserId = 103, Name = name:upper() }))
	end
	assert(not access.owner({ UserId = 104, Name = "Guest", DisplayName = config.Founders[1] }))
	assert(access.can({ role = "Management" }, "admin.warn") and not access.can({ role = "Management" }, "admin.ban"))
	assert(not access.can({ role = "Guest", passes = { Security = true } }, "admin.panel"))
	assert(access.owner({ UserId = 15, Name = "AtlanticHolder_0" }))
	assert(access.owner({ UserId = 16, Name = "AtIanticHolder_0" }))
	assert(not access.owner({ UserId = 17, Name = "AtianticHolder_O" }))
	assert(not access.can({ role = "Owner" }, "admin.settings"))
	env.task = {
		spawn = function(cb)
			cb()
		end,
	}
	local metrics = load("Server/Systems/Visits")
	local book = load("Server/Systems/Logbook")
	local service = load("Server/Systems/Service")
	local ware = load("Server/Extras/Serviceware")
	local ctx = {
		social = load("Server/Systems/Social"),
		profiles = {},
		settings = table.clone(config.Defaults),
		maxParty = 4,
		queue = {},
		tables = {},
		seats = {},
		tops = {},
		tickets = {},
		sequence = 0,
		notes = {},
		changes = 0,
	}
	function ctx.work(player, kind)
		book.work(ctx, player, kind)
	end
	function ctx.credit(player, t, staff)
		book.credit(ctx, player, t, staff)
	end
	function ctx.step(player, kind, step)
		metrics.step(ctx, player, kind, step)
	end
	function ctx.award(player, n)
		ctx.step(player, "Shift", 2)
		ctx.profiles[player].points += n
	end
	function ctx.notice(player, n)
		table.insert(ctx.notes, { player, n })
	end
	function ctx.changed()
		ctx.changes += 1
	end
	function ctx.refresh(player)
		access.refresh(player, ctx.profiles[player])
	end
	function ctx.near(player, part)
		return player.near == part
	end
	function ctx.station(player, s)
		return player.station == s
	end
	function ctx.filter(_, str)
		return str
	end
	for id = 1, 2 do
		ctx.tables[id] = { id = id, capacity = 4, status = "Available", vip = id == 2 }
		ctx.seats[id] = {}
		ctx.tops[id] = r.Instance.new("Part")
	end
	ctx.extras = {
		plate = function(id, items)
			ware.plate(ctx.tops[id], items)
		end,
		clear = function(id)
			ware.plate(ctx.tops[id], nil)
		end,
		carry = ware.carry,
		dress = function(player, profile)
			player.title = profile.role
		end,
	}
	local function player(id)
		local char = r.Instance.new("Model")
		local root = r.Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Parent = char
		local user = {
			Name = "User" .. id,
			UserId = id,
			Character = char,
			SetAttribute = function(self, k, v)
				self[k] = v
			end,
		}
		local p = {
			id = id,
			shift = "Guest",
			roleId = if id == 2 then 932316293 else 629523038,
			points = 0,
			tips = 0,
			passes = {},
			activity = time,
		}
		users[id] = user
		p.book = book.load()
		ctx.profiles[user] = p
		ctx.refresh(user)
		return user, p
	end
	local guest, g = player(1)
	local server, s = player(2)
	local function call(action, user, d)
		return service[action](ctx, user, ctx.profiles[user], d)
	end
	local desk, top = ctx.tables[1], ctx.tops[1]
	assert(call("Queue", guest, { size = 3 }))
	assert(not call("Seat", server, { tableId = 1, userId = 1 }))
	assert(not call("Shift", guest, { onDuty = true }))
	assert(not call("Shift", server, { role = "Management" }))
	assert(call("Shift", server, { onDuty = true }))
	assert(s.shift == "Worker" and s.staff and not s.admin)
	assert(not call("Seat", server, { tableId = 2, userId = 1 }))
	assert(call("Seat", server, { tableId = 1, userId = 1 }))
	assert(not g.queued and #ctx.queue == 0 and desk.status == "Seated")
	local order = { tableId = 1, items = { "salmon", "cake", "tea", "fries", "chowder", "lime" }, note = "No ice" }
	assert(not call("Order", server, order))
	server.near, guest.near = top, top
	assert(not call("Order", guest, { tableId = 1, items = { "fries", [3] = "tea" } }))
	assert(not call("Order", server, { tableId = 1, items = { "unknown" } }))
	assert(call("Order", server, order))
	local t = ctx.tickets[1]
	assert(desk.status == "Ordering" and t.note == "No ice" and t.total == 63)
	guest.station = "Prep"
	assert(not call("Cook", guest, { station = "Prep", ticketId = 1 }))
	local function cook()
		return call("Cook", server, { station = t.stage, ticketId = 1 })
	end
	assert(not cook())
	server.station = "Prep"
	assert(cook() and t.quality == "Cooking")
	assert(cook() and t.quality == "Raw")
	assert(cook())
	time += 5
	service.sweep(ctx)
	assert(t.quality == "Burnt")
	for _, station in { "Prep", "Grill", "Oven", "Drink", "Fryer", "Plate" } do
		assert(t.stage == station)
		server.station = station
		assert(cook())
		if station ~= "Plate" then
			time += t.duration + 0.05
			assert(cook())
		end
		assert(t.quality == "Perfect")
	end
	assert(t.stage == "Ready")
	assert(not call("Pickup", guest, { ticketId = 1 }))
	local pass = r.Instance.new("Part")
	ware.display(pass, ctx.tickets)
	assert(pass["Lamp 1"]:GetAttribute("Ticket") == 1)
	ware.display(pass, {})
	assert(not pass:FindFirstChild("Lamp 1"))
	assert(s.shift == "Worker")
	assert(call("Pickup", server, { ticketId = 1 }))
	assert(not call("Pickup", server, { ticketId = 1 }))
	assert(server.Character:GetAttribute("AtlanticTray"))
	for _, part in server.Character["Waiter's tray"]:GetChildren() do
		assert(part.Massless and not part.CanCollide and part.WeldConstraint.Part0 == server.Character.HumanoidRootPart)
	end
	time += 91
	service.sweep(ctx)
	assert(t.stage == "Ready" and not s.tray)
	assert(call("Pickup", server, { ticketId = 1 }))
	assert(not call("Serve", server, { tableId = 2 }))
	assert(call("Serve", server, { tableId = 1 }))
	assert(desk.status == "Served" and top.Supper and not s.tray)
	assert(s.shift == "Worker" and s.points > 0)
	assert(not call("Bill", server, { tableId = 1, tip = 10 }))
	assert(call("Bill", guest, { tableId = 1, tip = 10 }))
	local sequence = {}
	for _, event in visits do
		local kind, step = event[1], event[2]
		sequence[kind] = (sequence[kind] or "") .. step
	end
	assert(sequence.AtlanticMeal == "1234" and sequence.AtlanticShift == "123")
	assert(s.tips == 10 and desk.status == "Needs Cleaning")
	assert(call("Clean", server, { tableId = 1 }))
	assert(not top:FindFirstChild("Supper") and desk.status == "Available")
	assert(call("Shift", server, { onDuty = false }) and not s.staff and s.role == "Worker")
	assert(call("Seat", guest, { tableId = 1 }))
	time += 601
	service.sweep(ctx)
	assert(desk.status == "Available" and not g.tableId)
	for _, item in config.Menu do
		ware.plate(top, { item.id })
		assert(#top.Supper:GetChildren() >= 2)
		for _, part in top.Supper:GetChildren() do
			assert(part.Anchored and not part.CanCollide)
		end
	end
	services.TextChatService = r.Instance.new("TextChatService")
	env.script = { Parent = { Visits = metrics, Service = service, Access = access, Storage = store } }
	local mod = load("Server/Systems/Moderation")
	local owner, op = player(42)
	op.owner = true
	ctx.refresh(owner)
	assert(op.admin and op.role == "Owner")
	local log = {}
	function ctx.can(actor, node)
		return access.can(ctx.profiles[actor], node)
	end
	function ctx.audit(actor, command, details)
		table.insert(log, { actor, command, details })
	end
	function ctx.root(user)
		return user.Character.HumanoidRootPart
	end
	function ctx.teleport(user, pose)
		ctx.root(user).CFrame = pose
	end
	function ctx.banText(record)
		return record.reason
	end
	ctx.markers = { Jail = { CFrame = r.CFrame.new(5, 2, 3) }, Exit = { CFrame = r.CFrame.new(4, 3, 2) } }
	function guest:Kick(reason)
		self.kicked = reason
	end
	function guest:FindFirstChildOfClass(kind)
		return self.Character:FindFirstChildOfClass(kind)
	end
	local function admin(actor, command, target, value)
		local p = ctx.profiles[actor]
		p.commands = p.commands or {}
		return mod.run(ctx, actor, p, { command = command, target = target, value = value })
	end
	local announcements = {}
	ctx.event = {
		FireAllClients = function(_, kind, text)
			assert(kind == "Announcement")
			table.insert(announcements, text)
		end,
	}
	local oldFilter = ctx.filter
	ctx.filter = function(_, value)
		return if value == "hello" then "filtered message" else nil
	end
	local manager, mp = player(646)
	mp.roleId = 932402335
	ctx.refresh(manager)
	assert(not admin(guest, "announce", "", "hello"))
	assert(not admin(manager, "announce", "", ""))
	assert(admin(manager, "announce", "", "hello") and announcements[1] == "filtered message")
	assert(not admin(manager, "announce", "", "hello"))
	assert(not admin(owner, "announce", "", "bad"))
	assert(
		mod.run(ctx, owner, op, { command = "announce", preset = 1 }) and announcements[2] == config.Announcements[1]
	)
	assert(#announcements == 2)
	ctx.filter = oldFilter
	ctx.profiles[manager] = nil
	assert(not admin(guest, "ban", "User42"))
	assert(not admin(owner, "kick", "me"))
	assert(not admin(owner, "warn", "User"))
	op.commands = {}
	assert(admin(owner, "warn", "@uSer1", "House rules"))
	assert(not admin(owner, "warn", "User1", "Again"))
	assert(admin(owner, "freeze", "others") and ctx.root(guest).Anchored and ctx.root(server).Anchored)
	assert(admin(owner, "unfreeze", "all") and not ctx.root(guest).Anchored)
	assert(admin(owner, "mute", "1") and g.muted)
	assert(admin(owner, "unmute", "1") and not g.muted)
	assert(admin(owner, "escort", "user1") and g.escort > time)
	assert(admin(owner, "to", "random"))
	assert(admin(owner, "bring", "User2"))
	assert(admin(owner, "jail", "1") and g.jailed and ctx.root(guest).CFrame == ctx.markers.Jail.CFrame)
	assert(admin(owner, "unjail", "1") and not g.jailed)
	assert(admin(owner, "restock", ""))
	local tool = r.Instance.new("Tool")
	tool.Parent = guest.Character
	assert(admin(owner, "cleartools", "1") and not guest.Character:FindFirstChildOfClass("Tool"))
	assert(admin(owner, "tempban", "1", "15 House rules") and guest.kicked == "House rules")
	assert(select(2, store.checkBan(1)).expires > os.time())
	assert(admin(owner, "unban", "1") and not select(2, store.checkBan(1)))
	assert(#log >= 15)
	require("./quiet")(ctx, call, guest, g, server, s, ware, function(delta)
		time += delta
		service.sweep(ctx)
		return time
	end)
	require("./ranksync")(env, services, load)
	require("./social")()
	require("./session")(env, services, load)
	print("Moderation passed: selectors, permissions, cooldowns, actions, bans and audit")

	print(
		"Simulation passed: persistence, access, seating, kitchen, delivery, billing, cleanup and "
			.. #config.Menu
			.. " dishes"
	)
end
