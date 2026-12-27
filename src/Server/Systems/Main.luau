local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local Config = require(ReplicatedStorage.Shared.Config)
local Access = require(script.Parent.Access)
local Guard = require(script.Parent.Guard)
local Moderation = require(script.Parent.Moderation)
local Service = require(script.Parent.Service)
local Staff = require(script.Parent.Staff)
local Storage = require(script.Parent.Storage)
local Logbook = require(script.Parent.Logbook)
local Visits = require(script.Parent.Visits)
local Social = require(script.Parent.Social)
local RankSync = require(script.Parent.RankSync)
local Preview = require(script.Parent.Preview)
local Main = {}
local actions = {
	Shift = true,
	Queue = true,
	Seat = true,
	Order = true,
	Cook = true,
	Pickup = true,
	Serve = true,
	Bill = true,
	Clean = true,
}
local cooldowns = {
	Purchase = 3,
	Pickup = 1,
	Admin = 0.25,
	Order = 1.5,
	Queue = 0.5,
	Sync = 1,
	Emote = 1.4,
	Segway = 1,
	Shift = 0.75,
}
local function allow(p, key, capacity, period)
	local stamp = os.clock()
	local bucket = p.rates[key] or { at = stamp, left = capacity }
	bucket.left = math.min(capacity, bucket.left + (stamp - bucket.at) / period)
	bucket.at = stamp
	p.rates[key] = bucket
	if bucket.left < 1 then
		return false
	end
	bucket.left -= 1
	return true
end
local function filter(player, raw: any, max)
	if type(raw) ~= "string" or #raw > max or not utf8.len(raw) then
		return nil
	end
	raw = raw:gsub("%c", " "):match("^%s*(.-)%s*$")
	if raw == "" then
		return ""
	end
	if player:GetAttribute("Muted") then
		return nil
	end
	local ok, text = pcall(function()
		local safe = TextService:FilterStringAsync(raw, player.UserId, Enum.TextFilterContext.PublicChat)
		return safe:GetNonChatStringForBroadcastAsync()
	end)
	if ok then
		return text
	end
	return nil
end
-- Role checks yield. Only the latest request for the current session may
-- update access, and losing eligibility must return a carried order.
local function assignRole(ctx, player, p)
	p.lookup = (p.lookup or 0) + 1
	local serial = p.lookup
	local id, ok = Access.group(player)
	if ctx.profiles[player] ~= p or p.lookup ~= serial then
		return false
	end
	local wasOnDuty = p.shift ~= "Guest"
	if ok and p.book.baseRoleId ~= id then
		-- A confirmed change of membership retires any in-game appointment.
		p.book.localRole = nil
		p.rankResult = nil
		p.book.baseRoleId = id
		p.book.trained = false
		p.book.review, p.book.pass = nil, nil
	end
	p.roleId = id
	ctx.refresh(player)
	if not Preview.allowed(p) then
		p.room = nil
	end
	if wasOnDuty and (not p.eligible or p.basic and p.tray) then
		Service.Shift(ctx, player, p, { onDuty = false })
	else
		ctx.extras.dress(player, p, ctx.settings)
	end
	Staff.sweep(ctx)
	ctx.changed()
	return ok
end

local function preferences(player, p, data)
	local jar = data.jar
	if jar ~= nil then
		if not table.find({ "Brass", "Sea glass", "Coral" }, jar) or (jar ~= "Brass" and not p.passes.Social) then
			return false, "That jar is unavailable."
		end
		p.preferences.jar = jar
	end
	for _, key in { "motion", "sound", "music", "tutorialDone" } do
		if type(data[key]) == "boolean" then
			p.preferences[key] = data[key]
		end
	end
	player:SetAttribute("AtlanticAudio", p.preferences.sound)
	return true, ""
end
local function snapshot(ctx, p)
	local preview
	if p.room and Preview.allowed(p) then
		local room = p.room
		local actor = room.cast[room.index]
		preview = {
			mode = room.mode,
			index = room.index,
			name = actor.Name,
			other = room.cast[3 - room.index] and room.cast[3 - room.index].Name,
		}
		local tableId = room.profiles[actor].tableId
		local desk = room.tables[tableId]
		if desk and desk.ticket and desk.status == "Served" then
			preview.dinner = { id = desk.id, ticket = desk.ticket, items = room.props.plates[desk.id] }
		end
		preview.tray = room.props.trays[actor.Name]
		ctx, p = room, room.profiles[actor]
	end
	local me = { canPreview = not preview and Preview.allowed(p) }
	for _, key in
		{
			"id",
			"role",
			"shift",
			"points",
			"tips",
			"access",
			"passes",
			"admin",
			"security",
			"owner",
			"staff",
			"eligible",
			"tray",
			"tableId",
			"queued",
			"preferences",
			"muted",
			"jailed",
			"frozen",
			"groupRole",
			"roleId",
			"trained",
			"basic",
		}
	do
		me[key] = p[key]
	end
	Staff.summary(p, me)
	Social.summary(ctx, p, me)
	me.book = p.book
	me.progress = Logbook.status(p)

	local players, tickets = {}, {}
	for player, other in ctx.profiles do
		local row = Staff.row(ctx, other, p.admin)
		row.name = player.Name
		if p.admin then
			row.progress = Logbook.status(other)
			if other.role == other.book.localRole and (other.role == "Worker" or other.role == "Senior Worker") then
				row.pendingRank = if other.syncing then "updating" else other.rankResult or "in game only"
			end
		end
		table.insert(players, row)
	end
	table.sort(players, function(a, b)
		return a.name < b.name
	end)
	for _, ticket in ctx.tickets do
		local copy = table.clone(ticket)
		if not p.staff and p.tableId ~= copy.tableId then
			copy.note = ""
		end
		table.insert(tickets, copy)
	end
	table.sort(tickets, function(a, b)
		return a.id < b.id
	end)
	return {
		me = me,
		preview = preview,

		players = players,
		tables = ctx.tables,
		tickets = tickets,
		queue = ctx.queue,
		training = ctx.training,
		stock = ctx.stock,
		settings = ctx.settings,
		rankSync = p.admin and ctx.rankSync or nil,
		canSync = p.admin and ctx.canSync or nil,
		audit = p.admin and ctx.history or {},
	}
end

local function appoint(ctx, player, p, title)
	p.book.localRole, p.book.baseRoleId = title, p.roleId
	ctx.refresh(player)
	ctx.extras.dress(player, p, ctx.settings)
	ctx.changed()
end
local function syncRole(ctx, actor, candidate, p)
	local manager = ctx.profiles[actor]
	local title = p.role
	p.syncing = true
	task.spawn(function()
		local result = RankSync.assign(p.id, title, function()
			return ctx.profiles[actor] == manager
				and manager.admin
				and not manager.jailed
				and ctx.profiles[candidate] == p
				and not p.jailed
				and p.book.localRole == title
				and p.role == title
		end)
		p.syncing = nil
		if p.book.localRole == title then
			p.rankResult = result
		end
		ctx.audit(actor, "groupRank", candidate.Name .. "  " .. title .. "  " .. result)
		if result == "group updated" then
			ctx.notice(actor, candidate.Name .. " now has the " .. title .. " group role.")
		elseif result ~= "in game only" then
			ctx.notice(actor, candidate.Name .. " has the Atlantic rank. Roblox sync result — " .. result .. ".")
		end
		ctx.changed()
	end)
end

local function retryRank(ctx, actor, manager, data)
	if not manager.admin or manager.practice or not ctx.allow(manager, "rankRetry", 1, 5) then
		return false, "Group sync requires management access and a short wait between requests."
	end
	for candidate, p in ctx.profiles do
		if
			candidate ~= actor
			and p.id == data.id
			and not p.jailed
			and not p.syncing
			and p.rankResult ~= "group updated"
			and p.book.localRole == p.role
			and p.role == data.title
			and (p.role == "Worker" or p.role == "Senior Worker")
		then
			syncRole(ctx, actor, candidate, p)
			return true, "Checking the approved rank for " .. candidate.Name .. "."
		end
	end
	return false, "There is no pending group update for this appointment."
end

local function promote(ctx, actor, candidate, title)
	local manager, p = ctx.profiles[actor], ctx.profiles[candidate]
	local ladder = { Trainee = "Worker", Worker = "Senior Worker" }
	if
		not manager
		or not manager.admin
		or manager.jailed
		or actor == candidate
		or not p
		or p.jailed
		or p.syncing
		or not title
		or ladder[p.role] ~= title
		or not p.trained
		or not p.book.review
		or p.book.review.title ~= title
	then
		return false, "Check the recommendation and current ranks."
	end
	appoint(ctx, candidate, p, title)
	syncRole(ctx, actor, candidate, p)
	return true, candidate.Name .. " is now a " .. title .. "."
end
local function run(ctx, player, p, action, data)
	if action == "Sync" then
		return true, ""
	end
	if not ctx.mode then
		if action == "Preview" then
			if data.verb == "Act" then
				if
					not p.room
					or not Preview.allowed(p)
					or data.index ~= p.room.index
					or type(data.payload) ~= "table"
				then
					return false, "This view changed."
				end
				return Preview.act(p.room, data.action, data.payload, run, actions)
			end
			return Preview.control(ctx, player, p, data)
		end
		if p.room then
			return false, "Leave the preview first."
		end
	end
	if action == "Preferences" then
		return preferences(player, p, data)
	end
	if p.jailed then
		return false, "Please wait until your time-out ends."
	end
	if p.practice and (actions[action] or action == "Segway") then
		return false, "Finish or leave practice before returning to service."
	end
	if action == "RankRetry" then
		return retryRank(ctx, player, p, data)
	end
	if action == "Social" then
		return Social.run(ctx, player, p, data)
	end
	if action == "Apply" then
		if p.role ~= "Member" and p.role ~= "Customer" then
			return false, "Join Atlantic first and check your group role."
		end
		if p.book.applied then
			return false, "Your previous application was processed. Check with management."
		end
		if p.book.meals < 1 or p.tableId or p.queued or p.practice then
			return false, "Finish dinner before applying."
		end
		p.book.applied = true
		p.book.trained = false
		appoint(ctx, player, p, "Trainee")
		ctx.audit(player, "apply", "Joined as a Trainee")
		return true, "Welcome to the team. Clock in to seat guests, take orders and clear tables."
	end
	if action == "Book" then
		return Logbook.run(ctx, player, p, data)
	end
	if action == "Career" and data.verb == "Refresh" then
		if not ctx.allow(p, "roleCheck", 1, 15) then
			return false, "Wait a moment before checking again."
		end
		if not assignRole(ctx, player, p) then
			return false, "Roblox couldn't confirm group membership. Please check again shortly."
		end
		return true, "Your role is " .. p.role .. "."
	end
	if action == "Career" then
		return Staff.run(ctx, player, p, data)
	end
	if actions[action] then
		return Service[action](ctx, player, p, data)
	end
	if action == "Admin" then
		return Moderation.run(ctx, player, p, data)
	end
	if action == "Purchase" then
		return Access.purchase(player, p, data)
	end
	if action == "Emote" or action == "Jukebox" or action == "Segway" then
		return ctx.extras.action(player, action, data)
	end
	return false, "That option is unavailable."
end
local function dispatch(ctx, player, action, data)
	local p = ctx.profiles[player]
	if not p then
		return { ok = false, message = "" }
	end
	if not allow(p, "requests", 12, 0.2) or p.inFlight >= 3 then
		return { ok = false, message = "Please slow down." }
	end
	if type(data) ~= "table" or type(action) ~= "string" or #action > 16 then
		return { ok = false, message = "Invalid request." }
	end
	if cooldowns[action] and not allow(p, action, 1, cooldowns[action]) then
		return { ok = false, message = "Please wait a moment." }
	end
	p.activity = workspace:GetServerTimeNow()
	p.inFlight += 1
	local ran, ok, message = pcall(run, ctx, player, p, action, data)
	p.inFlight -= 1
	if not ran then
		warn("Atlantic request", action, ok)
		return { ok = false, message = "That request couldn't be completed." }
	end
	if
		ok
		and action ~= "Preview"
		and action ~= "Sync"
		and action ~= "Preferences"
		and action ~= "Emote"
		and action ~= "Segway"
	then
		ctx.changed()
	end
	return { ok = ok, message = message, state = ok and snapshot(ctx, p) or nil }
end

local function join(ctx, player)
	if ctx.loading[player] or ctx.profiles[player] or not player.Parent or ctx.closing then
		return
	end
	ctx.loading[player] = true
	local ok, ban = Storage.checkBan(player.UserId)
	local owner = Access.owner(player)
	if not owner and (not ok or ban) then
		player:Kick(ban and ctx.banText(ban) or "The host desk is busy. Please rejoin shortly.")
		return
	end
	local session = Storage.open(player.UserId)
	if not session then
		player:Kick("Your previous visit is still closing. Please rejoin shortly.")
		return
	end
	local data = session.data
	local pref = data.preferences or {}
	local p = {
		id = player.UserId,
		owner = owner,
		shift = "Guest",
		role = "Guest",
		roleId = Config.GroupRoles[1].id,
		queued = false,
		muted = false,
		session = session,
		points = data.points or 0,
		book = Logbook.load(data.book),
		career = {
			history = if type(data.career) == "table" and type(data.career.history) == "table"
				then data.career.history
				else {},
		},
		tips = data.tips or 0,
		preferences = {
			sound = pref.sound ~= false,
			-- Respect the previous sound setting until this player chooses a music preference.
			music = if type(pref.music) == "boolean" then pref.music else pref.sound ~= false,
			motion = pref.motion ~= false,
			tutorialDone = pref.tutorialDone == true,
			jar = pref.jar or "Brass",
		},
		activity = workspace:GetServerTimeNow(),
		passes = {},
		rates = {},
		commands = {},
		delivery = {},
		inFlight = 0,
	}
	p.owner = owner or Access.owner(player)
	if not player.Parent or ctx.closing then
		Storage.save(p, true)
		return
	end
	ctx.profiles[player] = p
	ctx.loading[player] = nil
	ctx.refresh(player)
	player.CharacterAdded:Connect(function(character)
		Guard.character(ctx, player, character)
	end)
	player.CharacterRemoving:Connect(function(character)
		if p.character == character then
			Staff.leave(ctx, player)
			Service.drop(ctx, p)
		end
	end)
	if player.Character then
		task.spawn(Guard.character, ctx, player, player.Character)
	end
	task.spawn(assignRole, ctx, player, p)
	task.spawn(function()
		Access.collect(player, p)
		if ctx.profiles[player] ~= p then
			return
		end
		ctx.refresh(player)
		ctx.extras.dress(player, p, ctx.settings)
		ctx.changed()
	end)
	ctx.changed()
end
local function leave(ctx, player)
	ctx.loading[player] = nil
	local p = ctx.profiles[player]
	if not p then
		return
	end
	ctx.saving += 1
	Staff.sweep(ctx, p)
	Social.leave(ctx, player)
	Service.leave(ctx, p)
	ctx.profiles[player] = nil
	Storage.save(p, true)
	ctx.saving -= 1
end
local function jobs(ctx)
	task.spawn(function()
		while task.wait(1) and not ctx.closing do
			Staff.sweep(ctx)
			Social.sweep(ctx)
			for host, p in ctx.profiles do
				if p.room then
					local worked, reason = pcall(Preview.sweep, ctx, host, p)
					if not worked then
						warn("Atlantic preview", reason)
						p.room = nil
						ctx.changed()
					end
				end
			end
			local ok, err = pcall(Service.sweep, ctx)
			if not ok then
				warn("Atlantic service", err)
			end
		end
	end)
	task.spawn(function()
		while task.wait(12) and not ctx.closing do
			Storage.flush()
		end
	end)
	task.spawn(function()
		while task.wait(45) and not ctx.closing do
			for player, p in ctx.profiles do
				task.spawn(function()
					local ok = Storage.save(p, false)
					if not ok and ctx.profiles[player] == p and (p.session.expires or 0) < os.time() + 50 then
						player:Kick("Your visit could not be renewed. Please rejoin.")
					end
				end)
			end
		end
	end)
	task.spawn(function()
		while task.wait(60) and not ctx.closing do
			ctx.rankSync, ctx.canSync = RankSync.status()
			for player, p in ctx.profiles do
				task.spawn(assignRole, ctx, player, p)
				task.wait(0.1)
			end
		end
	end)
	game:BindToClose(function()
		ctx.closing = true
		for player in table.clone(ctx.profiles) do
			task.spawn(leave, ctx, player)
		end
		Storage.shutdown()
		local deadline = os.clock() + 25
		while (ctx.saving > 0 or next(ctx.profiles)) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end
function Main.start(extras)
	local ctx = {
		profiles = {},
		social = Social,
		tables = {},
		tickets = {},
		sequence = 0,
		queue = {},
		history = {},
		loading = {},
		saving = 0,
		extras = extras,
		settings = Config.Defaults,
		filter = filter,
		allow = allow,
	}
	ctx.rankSync, ctx.canSync = RankSync.status()
	local folder = Instance.new("Folder")
	folder.Name = "Atlantic"
	local event = Instance.new("RemoteEvent")
	event.Name = "Event"
	event.Parent = folder
	ctx.event = event
	ctx.view = function(p)
		return snapshot(ctx, p)
	end
	local request = Instance.new("RemoteFunction")
	request.Name = "Request"
	request.Parent = folder
	ctx.notice = function(player, text)
		if player and player.Parent and text and text ~= "" then
			event:FireClient(player, "Notice", text)
		end
	end
	ctx.banText = function(ban)
		local ending = ban.expires == -1 and "indefinitely" or os.date("!until %Y-%m-%d %H:%M UTC", ban.expires)
		return "Access suspended " .. ending .. ". " .. ban.reason
	end
	ctx.can = function(player, node)
		return Access.can(ctx.profiles[player], node)
	end
	ctx.refresh = function(player)
		Access.refresh(player, ctx.profiles[player])
	end
	ctx.work = function(player, kind)
		Logbook.work(ctx, player, kind)
	end
	ctx.promote = function(actor, candidate, title)
		return promote(ctx, actor, candidate, title)
	end
	ctx.credit = function(player, t, staff)
		Logbook.credit(ctx, player, t, staff)
	end
	ctx.step = function(player, kind, step)
		Visits.step(ctx, player, kind, step)
	end
	ctx.award = function(player, amount)
		local p = ctx.profiles[player]
		if not p or p.shift == "Guest" then
			return
		end
		ctx.step(player, "Shift", 2)
		p.points += amount * (p.passes.Double and 2 or 1)
	end
	local pending = false
	ctx.changed = function()
		if pending then
			return
		end
		pending = true
		task.delay(0.15, function()
			pending = false
			extras.refresh()
			for player, p in ctx.profiles do
				if player.Parent then
					event:FireClient(player, "State", snapshot(ctx, p))
				end
			end
		end)
	end
	ctx.audit = function(actor, command, details)
		local line = os.date("!%Y-%m-%d %H:%M:%S") .. "  " .. actor.Name .. "  /" .. command .. "  " .. details
		table.insert(ctx.history, 1, line)
		if #ctx.history > 60 then
			table.remove(ctx.history)
		end
		Storage.log(line)
		ctx.changed()
	end
	ctx.dispatch = function(player, action, data)
		return dispatch(ctx, player, action, data)
	end
	task.spawn(Access.resolve, function(id)
		local player = Players:GetPlayerByUserId(id)
		local p = ctx.profiles[player]
		if not p or p.owner then
			return
		end
		p.owner = true
		if ctx.profiles[player] == p then
			ctx.refresh(player)
			extras.dress(player, p, ctx.settings)
			ctx.changed()
		end
	end)
	Guard.bind(ctx)
	Service.restock(ctx)
	Access.bind(ctx)
	Moderation.bind(ctx)
	extras.bind(ctx)
	if extras.cloneChef then
		local chefs = Instance.new("Folder")
		chefs.Name = "PreviewChefs"
		for station, item in
			{ Prep = "salmon", Grill = "salmon", Oven = "lobster", Drink = "tea", Fryer = "cod", Plate = "filet" }
		do
			local model = extras.cloneChef(station, item)
			model.Name = station
			model.Parent = chefs
		end
		chefs.Parent = folder
	end
	request.OnServerInvoke = ctx.dispatch
	folder.Parent = ReplicatedStorage
	Players.PlayerAdded:Connect(function(player)
		join(ctx, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		leave(ctx, player)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, ctx, player)
	end
	jobs(ctx)
	return ctx
end
return Main
