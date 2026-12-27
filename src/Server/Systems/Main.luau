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
	p.roleId = id
	ctx.refresh(player)
	if wasOnDuty and not p.eligible then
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
	for _, key in { "motion", "sound", "music" } do
		if type(data[key]) == "boolean" then
			p.preferences[key] = data[key]
		end
	end
	player:SetAttribute("AtlanticAudio", p.preferences.sound)
	return true, "Preferences saved."
end
local function snapshot(ctx, p)
	local me = {}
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
		}
	do
		me[key] = p[key]
	end
	Staff.summary(p, me)
	local players, tickets = {}, {}
	for player, other in ctx.profiles do
		local row = Staff.row(ctx, other, p.admin)
		row.name = player.Name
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
		players = players,
		tables = ctx.tables,
		tickets = tickets,
		queue = ctx.queue,
		training = ctx.training,
		stock = ctx.stock,
		settings = ctx.settings,
		audit = p.admin and ctx.history or {},
	}
end

local function run(ctx, player, p, action, data)
	if action == "Sync" then
		return true, ""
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
	if ok and action ~= "Sync" and action ~= "Preferences" and action ~= "Emote" and action ~= "Segway" then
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
	Service.leave(ctx, p)
	ctx.profiles[player] = nil
	Storage.save(p, true)
	ctx.saving -= 1
end
local function jobs(ctx)
	task.spawn(function()
		while task.wait(1) and not ctx.closing do
			Staff.sweep(ctx)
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
		while task.wait(120) and not ctx.closing do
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
	local folder = Instance.new("Folder")
	folder.Name = "Atlantic"
	local event = Instance.new("RemoteEvent")
	event.Name = "Event"
	event.Parent = folder
	ctx.event = event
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
	ctx.award = function(player, amount)
		local p = ctx.profiles[player]
		if not p or p.shift == "Guest" then
			return
		end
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
