-- Private rehearsals use the public restaurant, social and training logic
-- against temporary tables and actors, without storage or group access.
local Access = require(script.Parent.Access)
local Staff = require(script.Parent.Staff)
local Service = require(script.Parent.Service)
local Social = require(script.Parent.Social)
local Logbook = require(script.Parent.Logbook)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Preview = {}
local modes = {
	First = { "Guest" },
	Dinner = { "Member", "Customer" },
	Training = { "Management", "Trainee" },
	Senior = { "Management", "Worker" },
}
local function add(room, role, i, pref)
	local id = -9000 - i
	local user = { Name = "Player" .. i, UserId = id, attributes = {} }
	function user:SetAttribute(name, value)
		self.attributes[name] = value
	end
	function user:GetAttribute(name)
		return self.attributes[name]
	end
	local p = {
		id = id,
		points = 0,
		tips = 0,
		role = role,
		shift = "Guest",
		rates = {},
		passes = {},
		book = Logbook.load(),
		preferences = table.clone(pref),
		career = { history = {} },
		activity = workspace:GetServerTimeNow(),
	}
	p.preferences.tutorialDone = room.mode ~= "First"
	p.roleId = Config.GroupRoles[Access.ranks[role]].id
	room.users[id] = user
	room.cast[i] = user
	room.profiles[user] = p
	Access.refresh(user, p)
end
function Preview.allowed(p)
	return p and not p.jailed and (p.role == "Top Management" or p.role == "Owner")
end
function Preview.start(ctx, host, p, mode)
	if not Preview.allowed(p) or p.room or not modes[mode] then
		return false, "This preview is unavailable."
	end
	if p.tray or p.practice or p.tableId or p.queued or p.party or ctx.leader == host or p.shift ~= "Guest" then
		return false, "Finish your table, shift or training session before starting a preview."
	end
	local room = {
		mode = mode,
		profiles = {},
		users = {},
		cast = {},
		index = 1,
		social = Social,
		tables = {},
		tops = ctx.tops,
		tickets = {},
		seats = {},
		sequence = 0,
		queue = {},
		history = {},
		settings = ctx.settings,
		maxParty = ctx.maxParty,
		trainingSpots = { Training = true, Welcome = true, Order = true, Serve = true },
		allow = ctx.allow,
		rankSync = "Practice only. Roblox ranks stay the same.",
		expires = workspace:GetServerTimeNow() + 1200,
	}
	for i, desk in ctx.tables do
		room.tables[i] = { id = i, status = "Available", capacity = desk.capacity, vip = desk.vip }
		room.seats[i] = {}
	end
	for i, role in modes[mode] do
		add(room, role, i, p.preferences)
	end
	room.near = function(_, part, distance)
		return room.mode ~= "First" or ctx.near(host, part, distance)
	end
	room.station = function(_, station)
		return ctx.stations[station] ~= nil
	end
	room.filter = function(_, value)
		return type(value) == "string" and value == "" and "" or nil
	end
	room.changed = function()
		room.dirty = true
	end
	room.refresh = function(user)
		Access.refresh(user, room.profiles[user])
	end
	room.notice = function(user, msg)
		if user == room.cast[room.index] and p.room == room then
			ctx.notice(host, msg)
		end
	end
	room.audit = function(user, kind, msg)
		table.insert(room.history, 1, user.Name .. "  " .. kind .. "  " .. msg)
		room.changed()
	end
	room.award = function(user, n)
		room.profiles[user].points += n
	end
	room.credit = function(user, t, staff)
		Logbook.credit(room, user, t, staff)
	end
	room.work = function(user, kind)
		Logbook.work(room, user, kind)
	end
	room.step = function(user, kind, step)
		local other = room.profiles[user]
		if other then
			other[kind .. "Step"] = step
		end
	end
	room.props = { plates = {}, regulars = {}, trays = {} }
	room.extras = {
		carry = function(user, items)
			room.props.trays[user.Name] = items
		end,
		plate = function(id, items)
			room.props.plates[id] = items
		end,
		runner = function(id)
			room.props.served = id
		end,
		regular = function(id, name)
			room.props.regulars[id] = name
		end,
		clear = function(id)
			room.props.plates[id] = nil
		end,
		dress = function(user, profile)
			user.badge = profile.role
		end,
	}
	room.promote = function(actor, candidate, title)
		local other = room.profiles[candidate]
		if
			not room.profiles[actor].admin
			or actor == candidate
			or not other.book.review
			or other.book.review.title ~= title
			or (title ~= "Worker" and title ~= "Senior Worker")
		then
			return false, "Check the review."
		end
		other.book.baseRoleId, other.book.localRole = other.roleId, title
		room.refresh(candidate)
		return true, candidate.Name .. " is now a " .. title .. " in this preview."
	end
	Service.restock(room)
	p.room = room
	return true, ""
end
function Preview.sweep(ctx, host, p)
	local room = p.room
	if not room then
		return
	end
	if not Preview.allowed(p) or workspace:GetServerTimeNow() >= room.expires then
		p.room = nil
		ctx.notice(host, "Preview ended. Your live role is back.")
		ctx.changed()
		return
	end
	Staff.sweep(room)
	Social.sweep(room)
	Service.sweep(room)
	if room.dirty then
		room.dirty = false
		ctx.event:FireClient(host, "State", ctx.view(p))
	end
end
function Preview.control(ctx, host, p, data)
	if data.verb == "Start" then
		return Preview.start(ctx, host, p, data.mode)
	end
	local room = p.room
	if not room then
		return false, "Preview ended."
	end
	if data.verb == "End" then
		p.room = nil
		return true, ""
	end
	if data.verb == "Switch" and room.cast[2] and Preview.allowed(p) then
		room.index = 3 - room.index
		return true, ""
	end
	return false, "Choose a preview."
end
function Preview.act(room, action, data, run, actions)
	local user = room.cast[room.index]
	local p = room.profiles[user]
	p.activity = workspace:GetServerTimeNow()
	if action == "Career" and data.verb == "Refresh" then
		if p.role == "Guest" then
			p.roleId = Config.GroupRoles[2].id
			room.refresh(user)
		end
		return true, "Preview rank updated."
	end
	if action == "Order" and data.note and data.note ~= "" then
		return false, "Leave the note blank in a preview."
	end
	if
		action == "Book"
		or action == "Career"
		or action == "Social"
		or action == "Apply"
		or action == "Preferences"
		or actions[action]
	then
		return run(room, user, p, action, data)
	end
	return false, "This action is only available outside the preview."
end
return Preview
