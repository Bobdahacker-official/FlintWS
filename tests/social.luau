local Social = require("../src/Server/Systems/Social")

-- Roblox owns destination and recipient selection. Opening the page cannot send an invite.
local function promptTest()
	local luau = require("@lune/luau")
	local fs = require("@lune/fs")
	local prompts, alerts = 0, 0
	local eligible, button = true
	local app = { pages = {}, player = {}, state = { me = {} } }
	local service = {}
	function service:CanSendGameInviteAsync(player)
		assert(player == app.player)
		if eligible == nil then
			error("offline")
		end
		return eligible
	end
	function service:PromptGameInvite(player)
		assert(player == app.player)
		prompts += 1
	end
	function app.toast(message, kind)
		assert(kind == "Error" and message ~= "")
		alerts += 1
	end
	local game = {}
	function game:GetService(name)
		assert(name == "SocialService")
		return service
	end
	local render =
		luau.load(fs.readFile("src/Shared/Social.luau"), { environment = { game = game }, injectGlobals = true })()
	render(app, {})
	app.pages.Social({
		copy = function(_, text)
			assert(#text > 0)
		end,
	}, {
		primary = function(_, title, handler)
			assert(title == "Invite Roblox friends")
			button = handler
		end,
	})
	assert(button and prompts == 0)
	button()
	assert(prompts == 1 and alerts == 0)
	eligible = false
	button()
	eligible = nil
	button()
	assert(prompts == 1 and alerts == 2)
	eligible = true
	button()
	assert(prompts == 2)
end

return function()
	promptTest()
	local users, profiles = {}, {}
	local desk = { id = 11, capacity = 4, status = "Available" }
	local ctx = {
		tables = { [desk.id] = desk },
		profiles = profiles,
		queue = {},
		maxParty = 4,
		tickets = {},
		tops = { [desk.id] = "table" },
		till = "till",
	}
	for i, name in { "Bay", "Ocean", "Sandy", "River", "Sky", "Robin" } do
		local user = { Name = name, UserId = i, location = "table" }
		users[i] = user
		profiles[user] = { id = i, shift = "Guest", passes = {}, book = { meals = 0, postcards = {} } }
	end
	local function profile(index)
		return profiles[users[index]]
	end
	local function act(index, verb, id, open)
		return Social.run(ctx, users[index], profile(index), { verb = verb, id = id, open = open })
	end
	local function state(index)
		local me = {}
		Social.summary(ctx, profile(index), me)
		return me.social
	end
	local changes, messages = 0, {}
	function ctx.changed()
		changes += 1
	end
	function ctx.allow(p, key)
		return p.throttled ~= key
	end
	function ctx.notice(player, text)
		assert(profiles[player])
		messages[player] = text
	end
	function ctx.near(player, part)
		return player.location == part
	end
	function ctx.credit(player, ticket, staff)
		assert(ticket == ctx.tickets[desk.ticket] and not staff)
		profiles[player].book.meals += 1
	end
	-- Never form groups through an unsolicited response or a stale invitation.
	assert(not act(1, "Accept", 2) and not act(1, "Invite", 1))
	assert(not act(1, "Invite", 999) and not act(1, "Invite", {}))
	assert(act(2, "Invitations", nil, false) and not act(1, "Invite", 2))
	assert(act(2, "Invitations", nil, true))
	profile(2).throttled = "receiveInvite"
	assert(not act(1, "Invite", 2))
	profile(2).throttled = nil
	profile(1).muted = true
	assert(not act(1, "Invite", 2))
	profile(1).muted = nil
	assert(act(1, "Invite", 2) and not act(1, "Invite", 2))
	assert(state(1).sent[1].id == 2 and state(2).invites[1].id == 1 and #state(3).invites == 0)
	assert(messages[users[2]]:find("Bay"))
	assert(act(2, "Decline", 1) and not act(2, "Accept", 1) and not act(1, "Invite", 2))
	assert(act(4, "Invite", 2) and act(4, "Withdraw", 2) and not act(2, "Accept", 4))
	assert(act(3, "Invite", 2))
	profile(2).invites[users[3]] = os.time() - 1
	assert(not act(2, "Accept", 3))
	Social.sweep(ctx)
	assert(changes > 0 and #state(2).invites == 0 and #state(3).sent == 0)
	assert(act(5, "Invite", 2))
	Social.leave(ctx, users[5])
	assert(not act(2, "Accept", 5))
	assert(act(6, "Invite", 2))
	profile(2).practice = {}
	Social.sweep(ctx)
	profile(2).practice = nil
	assert(not act(2, "Accept", 6))
	-- A late response cannot overfill the table or split a group across reservations.
	local host = profile(1)
	ctx.queue[1] = { id = 1, size = 1 }
	host.queued = true
	profile(2).inviteAfter[1] = nil
	for i = 2, 5 do
		assert(act(1, "Invite", i))
	end
	for i = 2, 4 do
		assert(act(i, "Accept", 1))
		assert(ctx.queue[1].size == i and Social.isFollower(profile(i)))
	end
	assert(not act(5, "Accept", 1) and not act(3, "Invite", 5))
	assert(Social.partySize(host) == 4 and #state(4).members == 4 and state(4).leaderId == 1)
	assert(not Social.canSeat(ctx, profile(2), desk))
	desk.capacity = 3
	assert(not Social.canSeat(ctx, host, desk))
	desk.capacity, desk.vip = 4, true
	host.passes.VIP = true
	assert(not Social.canSeat(ctx, host, desk))
	desk.vip = false
	assert(Social.canSeat(ctx, host, desk))
	host.queued = false
	desk.status = "Seated"
	Social.seated(ctx, host, desk)
	assert(desk.size == 4 and profile(4).tableId == desk.id)
	assert(not act(1, "Toast"))
	desk.ticket, desk.status = 10, "Preparing"
	ctx.tickets[10] = { id = 10, tableId = desk.id, items = { "salmon" } }
	users[2].location = "lobby"
	assert(not act(2, "Toast") and not act(5, "Toast"))
	assert(act(1, "Toast") and not act(1, "Toast"))
	assert(state(2).deadline and not state(2).toast)
	host.party.deadline = os.time() - 1
	Social.sweep(ctx)
	assert(not state(1).raised)
	assert(act(1, "Toast") and act(3, "Toast") and act(4, "Toast"))
	local round = state(1).event
	assert(round.toasts == 1 and state(3).toast == round.title)
	users[4].location = "till"
	Social.billed(ctx, desk)
	assert(profile(3).book.meals == 0)
	desk.status = "Served"
	Social.billed(ctx, desk)
	Social.billed(ctx, desk)
	assert(round.meals == 1 and host.book.meals == 0 and profile(2).book.meals == 0)
	assert(profile(3).book.meals == 1 and profile(4).book.meals == 1)
	assert(host.book.postcards[round.key] and profile(3).book.postcards[round.key])
	assert(profile(4).book.postcards[round.key] and not profile(2).book.postcards[round.key])
	Social.release(ctx, desk)
	assert(not host.tableId and not profile(4).tableId and not state(1).toast)
	assert(act(2, "Leave") and Social.partySize(host) == 3)
	desk.ticket, desk.status = nil, "Seated"
	Social.seated(ctx, host, desk)
	Social.leave(ctx, users[3])
	assert(not profile(3).tableId and desk.size == 2)
	Social.leave(ctx, users[1])
	assert(not profile(4).party and not profile(4).tableId and host.tableId == desk.id)
	assert(not next(ctx.diningParties))
	Social.release(ctx, desk)
	-- Invalidating the old session starts a fresh event and preserves earned cards.
	ctx.supper.index = -1
	Social.sweep(ctx)
	assert(state(1).event ~= round and state(1).event.toasts == 0 and host.book.postcards[round.key])
	print("Social passed — invitations, private guest list, seating, toasts, postcards and departure")
end
