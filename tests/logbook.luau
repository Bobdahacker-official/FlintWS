-- Exercise recommendations and approvals through the production request handler.
return function(ctx, services, send, trainee, worker, manager, top, customer, act, exercise)
	local players = services.Players
	local function reconnect()
		players.PlayerRemoving.fire(trainee)
		players.PlayerAdded.fire(trainee)
		return ctx.profiles[trainee]
	end
	local function request(actor, action, data)
		local p = ctx.profiles[actor]
		p.rates.requests, p.rates.Sync = nil, nil
		return send(actor, action, data or {})
	end
	local function status()
		return request(trainee, "Sync").state.me.progress
	end
	local function review(actor, verb, progress, title)
		return request(
			actor,
			"Book",
			{ verb = verb, id = trainee.UserId, title = title or progress.target, token = progress.token }
		).ok
	end
	local function row(actor)
		for _, person in request(actor, "Sync").state.players do
			if person.id == trainee.UserId then
				return person
			end
		end
		error("Missing trainee")
	end
	local first = status()
	assert(first.target == "Worker" and first.passed and first.early and first.tasks == 0 and not first.ready)
	assert(first.errors == 1 and first.trainerId == manager.UserId and ctx.profiles[trainee].trained)
	assert(not row(customer).progress and not row(worker).progress and row(top).progress.passed)
	assert(not review(manager, "Promote", first))
	assert(not review(trainee, "Recommend", first) and not review(worker, "Recommend", first))
	assert(not review(top, "Recommend", first) and not review(manager, "Recommend", first, "Management"))
	assert(review(manager, "Recommend", first) and not review(manager, "Recommend", first))
	assert(not review(top, "Promote", first))
	local p = reconnect()
	local proposed = status()
	assert(proposed.review.by == manager.Name and proposed.token ~= first.token)
	assert(not review(trainee, "Promote", proposed) and not review(manager, "Promote", proposed, "Senior Worker"))
	p.jailed = true
	assert(not review(top, "Promote", proposed))
	p.jailed = nil
	assert(review(top, "Promote", proposed))
	assert(not review(top, "Promote", proposed) and not review(manager, "Hold", proposed))
	local pendingSync = { id = trainee.UserId, title = "Worker" }
	assert(not request(customer, "RankRetry", pendingSync).ok)
	assert(not request(manager, "RankRetry", { id = trainee.UserId, title = "Senior Worker" }).ok)
	assert(request(top, "RankRetry", pendingSync).ok and row(top).pendingRank == "in game only")
	assert(not row(customer).pendingRank)
	assert(trainee.Role == "Worker" and trainee.GroupRole == "Trainee" and not p.admin)
	p = reconnect()
	assert(p.role == "Worker" and p.career.history[1].result == "Promoted" and p.book.trained)
	assert(status().target == "Senior Worker" and not status().passed and status().tasks == 0)
	ctx.work(trainee, "seat")
	assert(status().tasks == 0)
	assert(request(trainee, "Shift", { onDuty = true }).ok)
	assert(not request(trainee, "Book", { verb = "Work", kind = "seat" }).ok)
	ctx.work(trainee, "idle")
	assert(status().tasks == 0)
	for _, kind in { "seat", "order", "cook", "deliver", "clean", "order", "cook", "deliver" } do
		assert(not status().ready)
		ctx.work(trainee, kind)
	end
	p = reconnect()
	local ready = status()
	assert(ready.ready and ready.tasks == 8 and ready.days == 1 and ready.counts.cook == 2 and p.book.deliveries == 2)
	trainee.location = 1
	assert(act(top, "Open", { scope = "Worker" }) and act(trainee, "Join") and not p.practice.early)
	local attempt = exercise(top)
	assert(act(top, "Pass", attempt))
	assert(review(top, "Recommend", status()))
	local pending = status()
	assert(review(manager, "Hold", pending) and not review(manager, "Promote", pending))
	assert(not status().passed and p.trained and p.career.history[1].result == "On hold")
	p = reconnect()
	trainee.location = 1
	assert(act(trainee, "Join"))
	attempt = exercise(top)
	assert(act(top, "Pass", attempt))
	assert(review(top, "Recommend", status()) and review(manager, "Promote", status()))
	p = reconnect()
	assert(not status() and p.role == "Senior Worker" and not p.admin and #p.career.history == 10)
	assert(not review(manager, "Promote", pending, "Management"))
	print("Activity goals, early training, trainer signatures, holds, role limits and persistent promotions passed")
end
