-- Parties live only on this server. The leader owns the reservation and check.
-- Player references stay out of the public table and ticket snapshots.
local Social = {}
local INVITE_SECONDS, TOAST_SECONDS, ROUND_SECONDS = 60, 30, 900
local themes = {
	{ key = "sail", title = "Harbor regatta", subject = "fair winds" },
	{ key = "light", title = "Lighthouse supper", subject = "a safe voyage home" },
	{ key = "moon", title = "Moonlight on the pier", subject = "old friends and new ones" },
}

local function current(ctx, stamp)
	local index = math.floor(stamp / ROUND_SECONDS)
	if not ctx.supper or ctx.supper.index ~= index then
		local theme = themes[index % #themes + 1]
		ctx.supper = {
			index = index,
			key = theme.key,
			title = theme.title,
			subject = theme.subject,
			description = "Share a meal and raise a glass to " .. theme.subject .. " to collect this postcard.",
			ends = (index + 1) * ROUND_SECONDS,
			nextTitle = themes[(index + 1) % #themes + 1].title,
			meals = 0,
			toasts = 0,
		}
	end
	return ctx.supper
end

local function dining(p)
	return p and p.shift == "Guest" and not p.practice and not p.jailed and not p.tray
end
local function free(p)
	return dining(p) and not p.party and not p.queued and not p.tableId and not p.ignoreInvites and not p.muted
end
function Social.isFollower(p)
	return p.party ~= nil and p.party.leader.UserId ~= p.id
end
function Social.partySize(p)
	return p.party and #p.party.members
end
local function leaderAvailable(ctx, p)
	return dining(p)
		and not p.muted
		and not p.tableId
		and not Social.isFollower(p)
		and (Social.partySize(p) or 1) < math.min(4, ctx.maxParty)
end
local function find(ctx, id)
	for player, p in ctx.profiles do
		if p.id == id then
			return player, p
		end
	end
end
local function syncQueue(ctx, p)
	if p.queued then
		for _, entry in ctx.queue do
			if entry.id == p.id then
				entry.size = Social.partySize(p) or 1
			end
		end
	end
end
local function withdrawAll(ctx, player)
	for _, p in ctx.profiles do
		if p.invites then
			p.invites[player] = nil
		end
	end
end

local function notify(ctx, party, message, except)
	for _, member in party.members do
		if member ~= except and ctx.profiles[member] then
			ctx.notice(member, message)
		end
	end
end
local function disband(ctx, party)
	if party.tableId then
		ctx.diningParties[party.tableId] = nil
		ctx.tables[party.tableId].size = 1
	end
	withdrawAll(ctx, party.leader)
	for _, member in party.members do
		local p = ctx.profiles[member]
		if p then
			p.party = nil
			if member ~= party.leader then
				p.tableId = nil
			else
				syncQueue(ctx, p)
			end
		end
	end
end
function Social.leave(ctx, player)
	local p = ctx.profiles[player]
	if not p then
		return
	end
	withdrawAll(ctx, player)
	p.invites = nil
	local party = p.party
	if not party then
		return
	end
	if party.leader == player then
		notify(ctx, party, "The group has ended. You can choose your own table.", player)
		disband(ctx, party)
	else
		p.party, p.tableId = nil, nil
		table.remove(party.members, table.find(party.members, player))
		if party.raised then
			party.raised[player] = nil
		end
		notify(ctx, party, player.Name .. " left the group.")
		if #party.members == 1 then
			disband(ctx, party)
		else
			if party.tableId then
				ctx.tables[party.tableId].size = #party.members
			end
			syncQueue(ctx, ctx.profiles[party.leader])
		end
	end
end

function Social.canSeat(ctx, p, desk)
	if not p.party then
		return true
	end
	if Social.isFollower(p) then
		return false, "Your group leader can choose a table for everyone."
	end
	if #p.party.members > desk.capacity then
		return false, "Your group needs a larger table."
	end
	for _, member in p.party.members do
		local guest = ctx.profiles[member]
		if not dining(guest) or guest.party ~= p.party or guest.tableId then
			return false, "A member of your party is unavailable."
		end
		if desk.vip and not (guest.passes.VIP or guest.admin) then
			return false, "Everyone needs mezzanine access to sit here."
		end
	end
	return true
end
function Social.seated(ctx, p, desk)
	local party = p.party
	-- Closing the guest list here prevents stale invitations reopening after a quick release.
	p.invites = nil
	withdrawAll(ctx, party and party.leader or find(ctx, p.id))
	if not party then
		return
	end
	ctx.diningParties = ctx.diningParties or {}
	ctx.diningParties[desk.id] = party
	party.tableId, desk.size = desk.id, #party.members
	for _, member in party.members do
		ctx.profiles[member].tableId = desk.id
	end
	notify(
		ctx,
		party,
		"Meet your group at table " .. desk.id .. ". " .. party.leader.Name .. " will order.",
		party.leader
	)
end
function Social.release(ctx, desk)
	local party = ctx.diningParties and ctx.diningParties[desk.id]
	if not party then
		return
	end
	ctx.diningParties[desk.id] = nil
	for _, member in party.members do
		local p = ctx.profiles[member]
		if p and p.tableId == desk.id then
			p.tableId = nil
		end
	end
	party.tableId, party.raised, party.deadline, party.toast, party.paid = nil, nil, nil, nil, nil
end

local function atTable(ctx, member, desk)
	local p = ctx.profiles[member]
	return dining(p) and p.tableId == desk.id and ctx.near(member, ctx.tops[desk.id], 15)
end
local function toast(ctx, player, p, stamp)
	local party = p.party
	local desk = party and ctx.tables[party.tableId]
	if not desk or not desk.ticket or not atTable(ctx, player, desk) then
		return false, "Join your group at the table after ordering."
	end
	if not party.deadline or (not party.toast and stamp >= party.deadline) then
		party.raised, party.deadline = {}, stamp + TOAST_SECONDS
	end
	if party.raised[player] then
		return false, "Your glass is already raised."
	end
	if not ctx.allow(p, "raiseGlass", 1, TOAST_SECONDS) then
		return false, "Give the others a moment."
	end
	party.raised[player] = true
	if party.toast then
		return true, "You joined the toast."
	end
	local round = current(ctx, stamp)
	for other in party.raised do
		if other ~= player and atTable(ctx, other, desk) then
			party.toast = round
			round.toasts += 1
			notify(ctx, party, "To " .. round.subject .. "! Stay for the check to collect your postcard.", player)
			return true, "To " .. round.subject .. "! Stay for the check to collect your postcard."
		end
	end
	notify(ctx, party, player.Name .. " raised a glass. Join the toast in Table party.", player)
	return true, "Waiting for someone to join your toast."
end
function Social.billed(ctx, desk)
	local party = ctx.diningParties and ctx.diningParties[desk.id]
	local ticket = ctx.tickets[desk.ticket]
	if not party or party.paid or not ticket or desk.status ~= "Served" then
		return
	end
	party.paid = true
	local present = {}
	for _, member in party.members do
		if
			atTable(ctx, member, desk)
			or (
				ctx.till
				and dining(ctx.profiles[member])
				and ctx.profiles[member].tableId == desk.id
				and ctx.near(member, ctx.till, 10)
			)
		then
			table.insert(present, member)
			if member ~= party.leader then
				ctx.credit(member, ticket, false)
			end
		end
	end
	if #present < 2 then
		return
	end
	local round = party.toast or current(ctx, os.time())
	round.meals += 1
	for _, member in present do
		local profile = ctx.profiles[member]
		if party.toast and party.raised[member] then
			local book = profile.book
			book.postcards = book.postcards or {}
			if not book.postcards[round.key] then
				book.postcards[round.key] = os.time()
				ctx.notice(member, "Postcard collected — " .. round.title .. ".")
			else
				ctx.notice(member, "Cheers! You shared another " .. round.title .. " dinner.")
			end
		elseif member ~= party.leader then
			ctx.notice(member, "Dinner is on your guest record. Thank you for joining us.")
		end
	end
end

local function invite(ctx, player, p, target, guest, stamp)
	if not leaderAvailable(ctx, p) or not free(guest) then
		return false, "That invitation is unavailable."
	end
	guest.invites = guest.invites or {}
	guest.inviteAfter = guest.inviteAfter or {}
	if
		(guest.inviteAfter[p.id] or 0) > stamp
		or not ctx.allow(p, "invite", 3, 15)
		or not ctx.allow(guest, "receiveInvite", 3, 15)
	then
		return false, "Please wait before inviting again."
	end
	guest.invites[player] = stamp + INVITE_SECONDS
	guest.inviteAfter[p.id] = stamp + INVITE_SECONDS
	ctx.notice(target, player.Name .. " invited you to dinner. Open Table party to reply.")
	return true, "Invitation sent to " .. target.Name .. "."
end
local function accept(ctx, player, p, target, host, stamp)
	if not free(p) or not leaderAvailable(ctx, host) or not p.invites or (p.invites[target] or 0) <= stamp then
		return false, "This invitation is no longer available."
	end
	p.invites, host.invites = nil, nil
	withdrawAll(ctx, player)
	local party = host.party or { leader = target, members = { target } }
	p.party, host.party = party, party
	table.insert(party.members, player)
	syncQueue(ctx, host)
	if not leaderAvailable(ctx, host) then
		withdrawAll(ctx, target)
	end
	notify(ctx, party, player.Name .. " joined your group.", player)
	return true, "You joined " .. target.Name .. "'s group."
end
function Social.run(ctx, player, p, data)
	local verb = data.verb
	if verb == "Leave" and p.party then
		Social.leave(ctx, player)
		return true, "You left the group."
	elseif verb == "Invitations" and type(data.open) == "boolean" then
		p.ignoreInvites = not data.open
		if p.ignoreInvites then
			p.invites = nil
		end
		return true, data.open and "Invitations are on." or "Invitations are off for this visit."
	end
	if not dining(p) then
		return false, "You can join a group when you're free to dine."
	end
	local stamp = os.time()
	if verb == "Toast" then
		return toast(ctx, player, p, stamp)
	end
	local target, other = find(ctx, data.id)
	if not target or target == player then
		return false, "Choose another guest."
	end
	if verb == "Invite" then
		return invite(ctx, player, p, target, other, stamp)
	end
	if verb == "Accept" then
		return accept(ctx, player, p, target, other, stamp)
	end
	if verb == "Decline" and p.invites and p.invites[target] then
		p.invites[target] = nil
		return true, "Invitation declined."
	end
	if verb == "Withdraw" and other.invites and other.invites[player] then
		other.invites[player] = nil
		return true, "Invitation withdrawn."
	end
	return false, "That invitation is no longer available."
end

function Social.sweep(ctx)
	local stamp = os.time()
	local round = current(ctx, stamp)
	local changed = ctx.supperPublished ~= round.index
	ctx.supperPublished = round.index
	for player, p in ctx.profiles do
		if p.party and not dining(p) then
			Social.leave(ctx, player)
			changed = true
		end
		local party = p.party
		if party and not party.toast and party.deadline and stamp >= party.deadline then
			party.deadline, party.raised = nil, nil
			changed = true
		end
		if p.invites then
			for leader, expires in p.invites do
				local host = ctx.profiles[leader]
				if stamp >= expires or not free(p) or not leaderAvailable(ctx, host) then
					p.invites[leader] = nil
					changed = true
				end
			end
		end
		if p.inviteAfter then
			for id, after in p.inviteAfter do
				if stamp >= after then
					p.inviteAfter[id] = nil
					changed = true
				end
			end
		end
	end
	if changed then
		ctx.changed()
	end
end

function Social.summary(ctx, p, me)
	local stamp = os.time()
	local state = {
		event = current(ctx, stamp),
		invites = {},
		sent = {},
		members = {},
		available = {},
		canInvite = leaderAvailable(ctx, p),
		open = not p.ignoreInvites,
	}
	me.social = state
	local party = p.party
	if party then
		state.leaderId = party.leader.UserId
		state.toast = party.toast and party.toast.title
		state.deadline = not state.toast and party.deadline or nil
		for _, member in party.members do
			local raised = party.raised and party.raised[member] or false
			table.insert(state.members, { id = member.UserId, name = member.Name, raised = raised })
			if member.UserId == p.id then
				state.raised = raised
			end
		end
	end
	local player = find(ctx, p.id)
	for other, guest in ctx.profiles do
		if guest == p then
			continue
		end
		local deadline = p.invites and p.invites[other]
		local sent = guest.invites and guest.invites[player]
		if deadline and deadline > stamp and free(p) and leaderAvailable(ctx, guest) then
			table.insert(state.invites, { name = other.Name, id = guest.id, expires = deadline })
		elseif sent and sent > stamp and state.canInvite and free(guest) then
			table.insert(state.sent, { name = other.Name, id = guest.id, expires = sent })
		elseif
			state.canInvite
			and free(guest)
			and (not guest.inviteAfter or (guest.inviteAfter[p.id] or 0) <= stamp)
		then
			table.insert(state.available, { name = other.Name, id = guest.id })
		end
	end
	for _, list in { state.invites, state.sent, state.available } do
		table.sort(list, function(a, b)
			return a.name < b.name
		end)
	end
end
return Social
