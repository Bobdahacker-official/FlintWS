-- Advance server deadlines while exercising the real Career request dispatcher.
return function(ctx, send, act, manager, top, trainee, worker, customer)
	local function plan(host, scope, minutes)
		return act(host, "Schedule", { scope = scope, minutes = minutes })
	end
	local function snapshot(player)
		local p = ctx.profiles[player]
		p.rates.Sync, p.rates.requests = nil, nil
		return send(player, "Sync", {}).state
	end
	local function advance(host)
		ctx.profiles[host].rates.session = nil
	end
	local function checkIn(player)
		return act(player, "Join", { acceptWarning = true })
	end
	assert(not plan(trainee, "Trainee", 5) and not plan(worker, "Worker", 5))
	assert(not plan(manager, "Management", 5) and not plan(manager, false, 5))
	for _, value in { 0, -10, 30, math.huge, "5" } do
		assert(not plan(manager, "Trainee", value))
	end
	assert(not ctx.training)
	local function resetReminders()
		for _, person in { trainee, worker } do
			ctx.profiles[person].rates.reminder = nil
		end
	end
	assert(plan(manager, "Trainee", 5))
	local class = ctx.training
	assert(class and class.phase == "Scheduled" and class.scope == "Trainee" and class.ends - class.starts == 1800)
	assert(snapshot(trainee).training.starts == class.starts)
	assert(not act(top, "Open") and not plan(top, "All", 10) and not act(top, "End"))
	assert(not act(worker, "Wait") and not act(manager, "Wait") and not act(customer, "Wait"))
	assert(not checkIn(trainee))
	assert(act(trainee, "Wait") and not act(trainee, "Wait") and class.waiting == 1)
	assert(snapshot(trainee).me.waitingTraining and not snapshot(worker).me.waitingTraining)
	assert(act(trainee, "Unwait") and class.waiting == 0 and act(trainee, "Wait"))
	class.starts -= 241
	assert(not checkIn(trainee) and class.reminded and class.waiting == 1)
	class.starts -= 60
	assert(not act(worker, "Wait") and class.phase == "Open")
	assert(class.waiting == 0 and not snapshot(trainee).me.waitingTraining)
	assert(not checkIn(worker) and not checkIn(customer) and checkIn(trainee))
	class.ends = 0
	assert(not act(trainee, "Greet") and not ctx.training and not ctx.profiles[trainee].practice)
	ctx.profiles[trainee].rates.enroll = nil
	assert(not plan(manager, "All", 10))
	resetReminders()
	assert(plan(top, "Worker", 10))
	assert(not act(trainee, "Wait") and act(worker, "Wait"))
	ctx.training.starts -= 601
	assert(not checkIn(trainee) and checkIn(worker))
	assert(act(worker, "Leave") and act(top, "End"))
	ctx.profiles[worker].rates.enroll = nil
	advance(manager)
	resetReminders()
	assert(plan(manager, "All", 15))
	assert(act(worker, "Wait") and act(trainee, "Wait") and ctx.training.waiting == 2)
	ctx.profiles[worker].jailed = true
	assert(not act(trainee, "Wait") and ctx.training.waiting == 1 and not snapshot(worker).me.waitingTraining)
	ctx.profiles[worker].jailed = nil
	assert(act(manager, "End") and not ctx.training and not snapshot(trainee).me.waitingTraining)
	advance(top)
	assert(plan(top, "Worker", 5) and act(worker, "Wait"))
	ctx.profiles[top].admin = false
	assert(not act(worker, "Wait") and not ctx.training and not snapshot(worker).me.waitingTraining)
	ctx.profiles[top].admin = true
	advance(manager)
	advance(top)
	print("Training schedule passed — authority, rank groups, reminders, automatic opening, expiry and cancellation")
end
