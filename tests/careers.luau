-- Exercise the real remote dispatcher with simulated positions at each counter.
return function(ctx, services, send, user, manager)
	local players = services.Players
	local trainee, worker, top, customer = user(86, "Morgan"), user(87, "Avery"), user(88, "Riley"), user(89, "Quinn")
	local roster = { trainee, worker, top, customer }
	for _, person in roster do
		players.PlayerAdded.fire(person)
	end
	local p = ctx.profiles[trainee]
	assert(p.role == "Trainee" and p.basic and not p.trained and ctx.profiles[worker].role == "Worker")
	assert(ctx.profiles[top].role == "Top Management" and ctx.profiles[top].admin)
	assert(ctx.profiles[customer].role == "Customer" and not ctx.profiles[customer].eligible)
	ctx.trainingSpots = { Training = 1, Welcome = 2, Order = 3, Serve = 4 }
	ctx.near = function(person, part, distance)
		return person.location == part and distance == 9
	end
	local trays = {}
	ctx.extras.carry = function(person, items)
		trays[person] = items
	end
	local function act(actor, verb, fields)
		-- Reset the network bucket only. Application-specific cooldowns stay active.
		ctx.profiles[actor].rates.requests = nil
		local data = table.clone(fields or {})
		data.verb = verb
		return send(actor, "Career", data).ok
	end
	for _, person in roster do
		person.location = 1
	end
	require("./schedule")(ctx, send, act, manager, top, trainee, worker, customer)
	assert(not act(worker, "Open") and not act(trainee, "Open"))
	assert(not act(manager, "Open"))
	manager.location = 1
	assert(act(manager, "Open") and ctx.leader == manager)
	assert(not act(top, "Open") and not act(customer, "Join"))
	trainee.location = 2
	assert(not act(trainee, "Join", { acceptWarning = true }))
	trainee.location = 1
	local early = send(trainee, "Career", { verb = "Join" })
	assert(not early.ok and early.message:find("promotion") and not p.practice)
	assert(not act(trainee, "Join", { acceptWarning = "true" }))
	p.party = 42
	assert(not act(trainee, "Join", { acceptWarning = true }))
	p.party = nil
	assert(act(trainee, "Join", { acceptWarning = true }) and p.practice.stage == "Waiting" and p.practice.early)
	assert(not send(trainee, "Shift", { onDuty = true }).ok)
	assert(not send(trainee, "Queue", { size = 1 }).ok)
	local function exercise(trainer)
		local p = ctx.profiles[trainee]
		local other = if trainer == manager then top else manager
		local attempt = p.practice.attempt
		local row = { id = p.id, attempt = attempt, main = "salmon", drink = "tea" }
		assert(not act(other, "Call", row) and not act(trainee, "Pass", row))
		assert(act(trainer, "Call", row) and not act(trainer, "Pass", row))
		trainee.location = 1
		assert(not act(trainee, "Greet", row))
		trainee.location = 2
		assert(act(trainee, "Greet", row))
		assert(not act(trainer, "Assign", { id = p.id, attempt = attempt, main = "cake", drink = "tea" }))
		assert(act(trainer, "Assign", row))
		assert(not act(trainee, "Ticket", row))
		trainee.location = 3
		assert(act(trainee, "Ticket", { attempt = attempt, main = "cod", drink = "tea" }))
		assert(p.practice.errors == 1 and not trays[trainee])
		assert(act(trainee, "Ticket", row) and trays[trainee][1] == "salmon")
		assert(not p.tray and not next(ctx.tickets))
		assert(not act(trainee, "Deliver", row))
		trainee.location = 4
		assert(act(trainee, "Deliver", row) and not trays[trainee] and p.practice.stage == "Review")
		return row
	end
	local first = exercise(manager)
	assert(act(manager, "Retry", first) and p.basic and not p.trained and p.practice.early)
	assert(p.practice.attempt ~= first.attempt and not act(manager, "Call", first))
	local second = exercise(manager)
	assert(act(manager, "Pass", second) and not p.practice and p.trained and not p.basic and trainee.Trained)
	assert(not act(manager, "Pass", second) and p.role == "Trainee" and not p.admin)
	assert(not act(trainee, "End") and act(manager, "End"))
	players.PlayerRemoving.fire(trainee)
	players.PlayerAdded.fire(trainee)
	local history = ctx.profiles[trainee].career.history
	assert(
		#history == 2
			and history[1].result == "Passed"
			and history[2].result == "Retry"
			and history[1].trainer == manager.Name
	)
	require("./logbook")(ctx, services, send, trainee, worker, manager, top, customer, act, exercise)
	assert(act(worker, "Join", { acceptWarning = true }))
	players.PlayerRemoving.fire(top)
	assert(not ctx.training and not ctx.profiles[worker].practice)
	for _, person in roster do
		if ctx.profiles[person] then
			players.PlayerRemoving.fire(person)
		end
	end
	print("Pier training passed: group access, positions, register, tray, retry, review, persistence and trainer exit")
end
