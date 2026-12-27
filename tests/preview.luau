return function(ctx, send, owner, manager, preview)
	local live = ctx.profiles[owner]
	local function request(actor, action, data)
		ctx.profiles[actor].rates.requests = nil
		return send(actor, action, data)
	end
	local function control(verb, mode)
		local reply = request(owner, "Preview", { verb = verb, mode = mode })
		assert(reply.ok, reply.message)
		return reply.state
	end
	local function act(action, data)
		local reply =
			request(owner, "Preview", { verb = "Act", index = live.room.index, action = action, payload = data })
		assert(reply.ok, reply.message)
		return reply.state
	end
	assert(not request(manager, "Preview", { verb = "Start", mode = "First" }).ok)
	assert(not request(owner, "Preview", { verb = "Start", mode = "Owner" }).ok)
	local before = live.book.meals
	local savedTables, savedNear = ctx.tables, ctx.near
	ctx.tables = { { id = 1, status = "Available", capacity = 4 } }
	ctx.near = function()
		return true
	end
	local s = control("Start", "First")
	assert(s.me.role == "Guest" and not s.me.admin and s.preview.index == 1 and not s.me.canPreview)
	assert(not request(owner, "Admin", { command = "restock" }).ok)
	assert(
		not request(owner, "Preview", { verb = "Act", index = 1, action = "Admin", payload = { command = "restock" } }).ok
	)
	act("Preferences", { tutorialDone = true })
	assert(not live.preferences.tutorialDone)
	act("Seat", { tableId = 1 })
	act("Order", { tableId = 1, items = { "salmon" } })
	local room = live.room
	assert(room.tables[1].status == "Ordering" and ctx.tables[1].status == "Available" and not next(ctx.tickets))
	for _ = 1, 5 do
		room.tables[1].updated -= 15
		preview.sweep(ctx, owner, live)
	end
	assert(room.tables[1].status == "Served" and ctx.view(live).preview.dinner.items[1] == "salmon")
	assert(act("Bill", { tableId = 1 }).me.book.meals == 1)
	assert(control("End").me.role == "Owner" and live.book.meals == before)
	control("Start", "Dinner")
	act("Social", { verb = "Invite", id = -9002 })
	assert(#control("Switch").me.social.invites == 1)
	act("Social", { verb = "Accept", id = -9001 })
	control("Switch")
	act("Seat", { tableId = 1 })
	assert(control("Switch").me.tableId == 1)
	assert(not request(owner, "Preview", { verb = "Act", index = 1, action = "Apply", payload = {} }).ok)
	control("End")
	for _, mode in { "Training", "Senior" } do
		local title = if mode == "Training" then "Worker" else "Senior Worker"
		assert(control("Start", mode).me.role == "Management")
		act("Career", { verb = "Open" })
		control("Switch")
		local practice = act("Career", { verb = "Join", acceptWarning = true }).me.practice
		local function step(verb)
			return act(
				"Career",
				{ verb = verb, id = -9002, attempt = practice.attempt, main = "salmon", drink = "tea" }
			)
		end
		control("Switch")
		step("Call")
		control("Switch")
		step("Greet")
		control("Switch")
		step("Assign")
		control("Switch")
		step("Ticket")
		step("Deliver")
		control("Switch")
		local result = step("Pass").players[2].progress
		assert(result.target == title)
		result =
			act("Book", { verb = "Recommend", title = title, token = result.token, id = -9002 }).players[2].progress
		act("Book", { verb = "Promote", title = title, token = result.token, id = -9002 })
		assert(control("Switch").me.role == title)
		assert(not ctx.training and not live.book.localRole)
		control("End")
	end
	control("Start", "Dinner")
	live.role = "Management"
	preview.sweep(ctx, owner, live)
	assert(not live.room)
	ctx.refresh(owner)
	ctx.near, ctx.tables = savedNear, savedTables
	print("Private previews passed — first visit, two diners, both promotions, isolation and revocation")
end
