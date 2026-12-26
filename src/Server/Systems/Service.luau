-- Restaurant state machine. Every mutation checks the live ticket and the
-- actor's position. Filtering notes may yield, so the order is checked again.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Players = game:GetService("Players")
local Service = {}
local function now()
	return workspace:GetServerTimeNow()
end
local temperatures = { Grill = 200, Oven = 180, Fryer = 170 }
local function refill(ctx)
	ctx.stock = {}
	for _, dish in Config.Menu do
		ctx.stock[dish.id] = 24
	end
	ctx.deliveryAt = now() + 300
end
local function integer(n, lower, upper)
	return type(n) == "number" and n >= lower and n <= upper and n % 1 == 0
end
local function menu(items)
	if type(items) ~= "table" then
		return nil
	end
	local count, total = 0, 0
	local stations = { "Prep" }
	local times = { Prep = 3 }
	for i, id in items do
		count += 1
		if count > 6 or not integer(i, 1, 6) or type(id) ~= "string" or not Config.ById[id] then
			return nil
		end
	end
	if count < 1 then
		return nil
	end
	for i = 1, count do
		local dish = Config.ById[items[i]]
		if not dish then
			return nil
		end
		total += dish.price
		if not times[dish.station] then
			table.insert(stations, dish.station)
		end
		times[dish.station] = math.max(dish.duration, times[dish.station] or 0)
	end
	table.insert(stations, "Plate")
	return stations, times, total
end
local function member(id)
	if id then
		return Players:GetPlayerByUserId(id)
	end
	return nil
end
local function onDuty(p)
	return p.shift ~= "Guest"
end
local function findQueue(ctx, id)
	for i, entry in ctx.queue do
		if entry.id == id then
			return i, entry
		end
	end
	return nil, nil
end
local function dequeue(ctx, p)
	local i = findQueue(ctx, p.id)
	if i then
		table.remove(ctx.queue, i)
	end
	p.queued = false
end
local function returnTray(ctx, p)
	local t = ctx.tickets[p.tray]
	if not t then
		return
	end
	if t.stage == "Delivery" then
		t.stage = "Ready"
	end
	t.carrier, t.carrierId, t.carried = nil, nil, nil
	p.tray = nil
	local player = member(p.id)
	if player then
		ctx.extras.carry(player, nil)
	end
end

local function release(ctx, desk, dirty)
	local t = ctx.tickets[desk.ticket]
	if t then
		local carrier = ctx.profiles[member(t.carrierId)]
		if carrier then
			returnTray(ctx, carrier)
		end
		ctx.tickets[t.id] = nil
	end
	local p = ctx.profiles[member(desk.userId)]
	if p then
		p.tableId = nil
	end
	desk.userId, desk.guest, desk.ticket, desk.size = nil, nil, nil, nil
	desk.hostId = nil
	desk.status = dirty and "Needs Cleaning" or "Available"
	desk.updated = now()
	if not dirty then
		ctx.extras.clear(desk.id)
		for _, seat in ctx.seats[desk.id] do
			if seat.Occupant then
				seat.Occupant.Sit = false
			end
		end
	end
end
local function byTable(ctx, player, id)
	return ctx.near(player, ctx.tops[id], 15)
end

function Service.Shift(ctx, player, p, data)
	local role = data.role
	if role ~= "Guest" and role ~= "Host" and role ~= "Server" and role ~= "Chef" then
		return false, "Choose a shift first."
	end
	if role ~= "Guest" and not p.eligible then
		return false, "A staff rank is required to clock in."
	end
	if role ~= "Guest" and not p.jobs[role] then
		return false, "Complete " .. role .. " training in the staff office."
	end
	if role ~= "Server" then
		returnTray(ctx, p)
	end
	p.shift = role
	ctx.refresh(player)
	ctx.extras.dress(player, p, ctx.settings)
	return true, role == "Guest" and "Your shift has ended." or ("Clocked in as " .. role .. ".")
end

function Service.Queue(ctx, player, p, data)
	if data.size == 0 then
		dequeue(ctx, p)
		return true, "You left the waiting list."
	end
	if not ctx.settings.open then
		return false, "We're closed for new parties."
	end
	if p.tableId then
		return false, "You already have a table."
	end
	if not integer(data.size, 1, ctx.maxParty) then
		return false, "Our largest table seats " .. ctx.maxParty .. "."
	end
	local _, entry = findQueue(ctx, p.id)
	if entry then
		entry.size = data.size
	else
		table.insert(ctx.queue, { id = p.id, name = player.Name, size = data.size })
	end
	p.queued = true
	return true, "Your party is on the waiting list."
end
function Service.Seat(ctx, player, p, data)
	if not ctx.settings.open then
		return false, "We're closed for new parties."
	end
	local desk = ctx.tables[data.tableId]
	if not desk or desk.status ~= "Available" then
		return false, "That table is taken."
	end
	local id = data.userId or p.id
	if not integer(id, -1e6, 9e15) then
		return false, "Choose a party."
	end
	local guest = member(id)
	local gp = ctx.profiles[guest]
	if not gp or gp.tableId or gp.jailed then
		return false, "That guest is unavailable."
	end
	local _, entry = findQueue(ctx, id)
	if id ~= p.id then
		if p.shift ~= "Host" or not entry then
			return false, "Clock in as Host to seat a waiting party."
		end
	elseif not byTable(ctx, player, desk.id) then
		return false, "Walk over to that table to take a seat."
	end
	if desk.vip and not (gp.passes.VIP or gp.admin) then
		return false, "A VIP pass is required for this table."
	end
	local size = entry and entry.size or 1
	if size > desk.capacity then
		return false, "That party needs more seats."
	end
	dequeue(ctx, gp)
	gp.tableId = desk.id
	desk.guest, desk.userId, desk.size, desk.status = guest.Name, id, size, "Seated"
	desk.updated = now()
	if guest ~= player then
		desk.hostId = p.id
		ctx.notice(guest, "Your party has table " .. desk.id .. ".")
	end
	return true, "Table " .. desk.id .. " is yours for service."
end
local function orderAllowed(ctx, player, p, desk)
	return ctx.profiles[player] == p
		and not p.jailed
		and desk
		and desk.status == "Seated"
		and (desk.userId == p.id or p.shift == "Server")
		and byTable(ctx, player, desk.id)
end
function Service.Order(ctx, player, p, data)
	local desk = ctx.tables[data.tableId]
	if not orderAllowed(ctx, player, p, desk) then
		return false, "Take the order beside a seated party."
	end
	local stations, times, total = menu(data.items)
	if not stations then
		return false, "Choose one to six dishes."
	end
	local id, assigned = desk.userId, desk.updated
	local note = ctx.filter(player, data.note or "", 120)
	if not note then
		return false, "We couldn't check the note. Please try again."
	end
	if not orderAllowed(ctx, player, p, desk) or id ~= desk.userId or assigned ~= desk.updated then
		return false, "The table changed. Check its order again."
	end
	if not ctx.stock then
		refill(ctx)
	end
	local required = {}
	for _, key in data.items do
		required[key] = (required[key] or 0) + 1
		if required[key] > ctx.stock[key] then
			return false, Config.ById[key].name .. " needs a fresh batch. Ask a supervisor to restock."
		end
	end
	for key, count in required do
		ctx.stock[key] -= count
	end
	ctx.sequence += 1
	local ticket = {
		id = ctx.sequence,
		tableId = desk.id,
		items = table.clone(data.items),
		total = total,
		note = note,
		stations = stations,
		stage = "Prep",
		step = 1,
		quality = "Fresh",
		times = times,
		duration = times.Prep,
	}
	if onDuty(p) then
		ticket.server = player.Name
		ticket.serverId = p.id
	end
	ctx.tickets[ticket.id] = ticket
	desk.ticket, desk.status, desk.updated = ticket.id, "Ordering", now()
	return true, "Ticket " .. ticket.id .. " sent to the kitchen."
end

local function advance(ctx, t, player)
	t.step += 1
	t.stage = t.stations[t.step] or "Ready"
	t.targetTemp = temperatures[t.stage]
	t.started, t.chefId, t.duration, t.quality = nil, nil, t.times[t.stage], "Perfect"
	ctx.tables[t.tableId].updated = now()
	ctx.award(player, 2)
	if t.stage == "Ready" then
		return true, "Ticket " .. t.id .. " is ready for pickup."
	end
	return true, "Perfect. Next stop is " .. t.stage .. "."
end
function Service.Cook(ctx, player, p, data)
	local t = ctx.tickets[data.ticketId]
	if p.shift ~= "Chef" or not t then
		return false, "Clock in as Chef and choose an active ticket."
	end
	local station = data.station
	if station ~= t.stage or t.stations[t.step] ~= station then
		return false, "Check the next station on the ticket."
	end
	if not ctx.station(player, station) then
		return false, "Move closer to " .. station .. "."
	end
	local desk = ctx.tables[t.tableId]
	if station == "Plate" then
		p.career.counts.Chef += 1
		return advance(ctx, t, player)
	end
	if not t.started then
		desk.status, desk.updated = "Preparing", now()
		if station == "Prep" and p.passes.Chef then
			return advance(ctx, t, player)
		end
		t.started, t.chefId, t.quality = now(), p.id, "Cooking"
		return true, "Finish in the green zone."
	end
	local ratio = (now() - t.started) / t.duration
	if t.chefId ~= p.id and ratio < 1 then
		return false, "Another chef is working on this dish."
	end
	local temperature = ratio * (t.targetTemp or 1)
	if temperature < (t.targetTemp or 1) or temperature > (t.targetTemp or 1) * 1.3 then
		t.quality = ratio < 1 and "Raw" or "Burnt"
		t.started, t.chefId = nil, nil
		return true, t.quality .. ". Start this station again."
	end
	return advance(ctx, t, player)
end
function Service.Pickup(ctx, player, p, data)
	local t = ctx.tickets[data.ticketId]
	if p.shift ~= "Server" or not t or t.stage ~= "Ready" then
		return false, "Clock in as Server to carry a plated order."
	end
	if p.tray then
		return false, "Deliver your tray first."
	end
	if not ctx.station(player, "Plate") then
		return false, "Pick up at the plating counter."
	end
	t.stage, t.carrier, t.carrierId, t.carried = "Delivery", player.Name, p.id, now()
	p.tray = t.id
	ctx.extras.carry(player, t.items)
	return true, "Take this tray to table " .. t.tableId .. "."
end
function Service.Serve(ctx, player, p, data)
	local t = ctx.tickets[p.tray]
	if p.shift ~= "Server" or not t or t.tableId ~= data.tableId or t.stage ~= "Delivery" or t.carrierId ~= p.id then
		return false, "Check the table number on your tray."
	end
	if not byTable(ctx, player, t.tableId) then
		return false, "Bring the tray to table " .. t.tableId .. "."
	end
	local desk = ctx.tables[t.tableId]
	t.stage, t.server, t.serverId = "Served", player.Name, p.id
	t.jar = p.passes.Social and p.preferences.jar or "Brass"
	returnTray(ctx, p)
	desk.status, desk.updated = "Served", now()
	ctx.extras.plate(t.tableId, t.items)
	p.career.counts.Server += 1
	ctx.award(player, 6)
	local host = member(desk.hostId)
	if host and ctx.profiles[host] then
		local hostProfile = ctx.profiles[host]
		hostProfile.career.counts.Host += 1
		ctx.award(host, 3)
	end
	local guest = member(desk.userId)
	if guest then
		ctx.notice(guest, "Dinner is served at table " .. desk.id .. ".")
	end
	return true, "Enjoy your meal."
end
function Service.Bill(ctx, player, p, data)
	local desk = ctx.tables[data.tableId]
	local t = desk and ctx.tickets[desk.ticket]
	if
		not t
		or desk.status ~= "Served"
		or not (byTable(ctx, player, desk.id) or (ctx.till and ctx.near(player, ctx.till, 10) and desk.userId == p.id))
	then
		return false, "Settle the bill at the table or by the host stand."
	end
	local tip = data.tip or 0
	if not integer(tip, 0, 100) then
		return false, "Choose a whole tip from 0 to 100."
	end
	if desk.userId ~= p.id and (p.shift ~= "Server" or tip ~= 0) then
		return false, "Only the seated guest may add a tip."
	end
	local server = member(t.serverId)
	local recipient = ctx.profiles[server]
	if tip > 0 and (not recipient or t.serverId == p.id) then
		return false, "Choose zero to close a self-service or unattended bill."
	end
	if tip > 0 then
		recipient.tips += tip
		ctx.notice(server, "Table " .. desk.id .. " left you a tip of " .. tip .. ".")
	end
	release(ctx, desk, true)
	return true, "Bill settled for " .. (t.total + tip) .. ". Thank you for dining with us."
end
function Service.Clean(ctx, player, p, data)
	local desk = ctx.tables[data.tableId]
	if p.shift ~= "Server" or not desk or desk.status ~= "Needs Cleaning" then
		return false, "Clock in as Server to clear a used table."
	end
	if not byTable(ctx, player, desk.id) and not ctx.station(player, "Wash") then
		return false, "Clean at the table or dish pit."
	end
	release(ctx, desk, false)
	ctx.award(player, 3)
	return true, "Table " .. desk.id .. " is ready."
end
function Service.drop(ctx, p)
	if p.tray then
		returnTray(ctx, p)
		ctx.changed()
	end
end
function Service.leave(ctx, p)
	dequeue(ctx, p)
	Service.drop(ctx, p)
	if p.tableId then
		local desk = ctx.tables[p.tableId]
		release(ctx, desk, desk.status == "Served")
	end
	ctx.changed()
end
function Service.sweep(ctx)
	local stamp = now()
	if not ctx.stock or stamp >= ctx.deliveryAt then
		refill(ctx)
		ctx.changed()
	end
	for _, desk in ctx.tables do
		local t = ctx.tickets[desk.ticket]
		if t and t.started and stamp - t.started > t.duration * 1.3 + 0.5 then
			t.quality, t.started, t.chefId = "Burnt", nil, nil
			ctx.changed()
		end
		if t and t.carried and stamp - t.carried > 90 then
			local p = ctx.profiles[member(t.carrierId)]
			if p then
				Service.drop(ctx, p)
			end
		end
		if desk.status == "Needs Cleaning" then
			if stamp - desk.updated > 90 then
				release(ctx, desk, false)
				ctx.changed()
			end
		elseif desk.status ~= "Available" then
			local guest = member(desk.userId)
			local gp = ctx.profiles[guest]
			local age = stamp - desk.updated
			local absent = guest and not byTable(ctx, guest, desk.id) and (not gp or not onDuty(gp))
			if not gp or age > 600 or (absent and age > 120) or (stamp - gp.activity > 240 and age > 180) then
				release(ctx, desk, false)
				if guest then
					ctx.notice(guest, "Your table has been reset. Ask the host for a new seat anytime.")
				end
				ctx.changed()
			end
		end
	end
	for _, p in ctx.profiles do
		if p.queued and stamp - p.activity > 300 then
			dequeue(ctx, p)
			ctx.changed()
		end
	end
end
function Service.restock(ctx)
	refill(ctx)
	local reset = 0
	for _, t in ctx.tickets do
		if t.quality == "Raw" or t.quality == "Burnt" then
			t.quality = "Fresh"
			reset += 1
		end
	end
	for _, desk in ctx.tables do
		if desk.status == "Needs Cleaning" then
			release(ctx, desk, false)
			reset += 1
		end
	end
	return reset
end
return Service
