-- Completed service counts towards training. Points confer no authority.
local Logbook = {}
local goals = {
	Trainee = { target = "Worker", goal = 3 },
	Worker = { target = "Senior Worker", goal = 8 },
}
local kinds = { "seat", "order", "cook", "deliver", "clean" }

local function count(value)
	return if type(value) == "number" and value > 0 and value < math.huge then math.floor(value) else 0
end

local function activity(saved)
	local source = if type(saved) == "table" then saved else {}
	local totals = { days = count(source.days), worked = count(source.worked) }
	for _, kind in kinds do
		totals[kind] = count(source[kind])
	end
	return totals
end

function Logbook.load(saved)
	local r = if type(saved) == "table" then saved else {}
	local book = {
		meals = count(r.meals),
		deliveries = count(r.deliveries),
		trained = r.trained == true,
		applied = r.applied == true,
		baseRoleId = count(r.baseRoleId),
		localRole = r.localRole,
		postcards = type(r.postcards) == "table" and r.postcards or {},
		activityRole = r.activityRole,
		activity = activity(r.activity),
		token = count(r.token),
	}
	local pass = r.pass
	local goal = goals[book.activityRole]
	if
		goal
		and book.trained
		and type(pass) == "table"
		and type(pass.trainerId) == "number"
		and type(pass.trainer) == "string"
		and pass.title == goal.target
	then
		book.pass = table.clone(pass)
		local review = r.review
		if
			type(review) == "table"
			and review.title == goal.target
			and review.byId == pass.trainerId
			and review.by == pass.trainer
		then
			book.review = table.clone(review)
		end
	end
	return book
end

local function reset(book, role)
	book.activityRole = role
	book.activity = activity()
	book.pass, book.review = nil, nil
	book.token += 1
end

function Logbook.status(p)
	local goal = goals[p.role]
	if not goal or not p.book then
		return nil
	end
	local book = p.book
	local current = book.activityRole == p.role
	local a = if current then book.activity else activity()
	local tasks = 0
	for _, kind in kinds do
		tasks += a[kind]
	end
	local pass = if current then book.pass else nil
	return {
		target = goal.target,
		tasks = tasks,
		goal = goal.goal,
		ready = tasks >= goal.goal,
		counts = a,
		days = a.days,
		passed = pass ~= nil,
		trainer = pass and pass.trainer or nil,
		trainerId = pass and pass.trainerId or nil,
		early = pass and pass.early or false,
		errors = pass and count(pass.errors) or 0,
		review = if current then book.review else nil,
		token = book.token,
	}
end

function Logbook.work(ctx, player, kind)
	local p = ctx.profiles[player]
	if
		not p
		or not p.book
		or not p.eligible
		or p.shift == "Guest"
		or p.jailed
		or p.practice
		or not table.find(kinds, kind)
	then
		return
	end
	local book = p.book
	if book.activityRole ~= p.role then
		reset(book, p.role)
	end
	local a = table.clone(book.activity)
	book.activity = a
	a[kind] += 1
	if kind == "deliver" then
		book.deliveries += 1
	end
	local day = math.floor(os.time() / 86400)
	if a.worked < day then
		a.days += 1
		a.worked = day
	end
	local progress = Logbook.status(p)
	if progress and progress.tasks == progress.goal and not progress.passed then
		ctx.notice(player, "You're ready for " .. progress.target .. " training. Watch for a session at the west pier.")
	end
end

function Logbook.credit(ctx, player, _ticket, staff)
	local p = ctx.profiles[player]
	if p and p.book and not staff then
		p.book.meals += 1
	end
end

local function record(p, actor, result, role)
	local history = p.career.history
	table.insert(history, 1, {
		at = os.time(),
		trainer = actor.Name,
		result = result,
		role = role,
	})
	while #history > 10 do
		table.remove(history)
	end
end

function Logbook.assess(p, trainer, passed)
	local book = p.book
	if book.activityRole ~= p.role then
		reset(book, p.role)
	end
	local goal = goals[p.role]
	book.token += 1
	book.pass, book.review = nil, nil
	if passed then
		book.trained = true
		if goal then
			book.pass = {
				title = goal.target,
				trainer = trainer.Name,
				trainerId = trainer.UserId,
				early = p.practice.early,
				errors = p.practice.errors,
			}
		end
	end
	record(p, trainer, if passed then "Passed" else "Retry", p.role)
end

local function decide(ctx, player, candidate, other, data, progress)
	local book = other.book
	local title = progress.target
	if data.verb == "Recommend" and not progress.review then
		if player.UserId ~= progress.trainerId then
			return false, "Only the trainer who passed this practice may recommend it."
		end
		book.review = { title = title, by = player.Name, byId = player.UserId, at = os.time() }
		book.token += 1
		record(other, player, "Recommended", title)
		ctx.audit(player, "recommend", candidate.Name .. " for " .. title)
		ctx.notice(
			candidate,
			player.Name .. " recommended you for " .. title .. ". Management will review your record."
		)
		for reviewer, profile in ctx.profiles do
			if reviewer ~= player and profile.admin and not profile.jailed then
				ctx.notice(
					reviewer,
					candidate.Name .. " was recommended for " .. title .. ". Review the promotion in Staff training."
				)
			end
		end
		return true, "Sent to management for review."
	end
	if not progress.review then
		return false, "A trainer must recommend this promotion first."
	end
	if data.verb == "Hold" then
		book.pass, book.review = nil, nil
		book.token += 1
		record(other, player, "On hold", title)
		ctx.audit(player, "hold", candidate.Name .. " for " .. title)
		ctx.notice(candidate, "Management held your promotion. Keep working and attend another practice for review.")
		return true, "The employee can practise again."
	end
	if data.verb == "Promote" then
		local ok, message = ctx.promote(player, candidate, title)
		if not ok then
			return false, message
		end
		reset(book, title)
		record(other, player, "Promoted", title)
		ctx.audit(player, "promote", candidate.Name .. " to " .. title)
		ctx.notice(candidate, "Congratulations! You're now a " .. title .. " at Atlantic.")
		return true, message
	end
	return false, "Choose a promotion decision."
end

function Logbook.run(ctx, player, p, data)
	if not p.admin or p.jailed or p.practice then
		return false, "Only management can review promotions."
	end
	for candidate, other in ctx.profiles do
		if
			other.id ~= data.id
			or candidate == player
			or other.admin
			or not other.eligible
			or other.jailed
			or other.practice
		then
			continue
		end
		local progress = Logbook.status(other)
		if progress and progress.passed and progress.target == data.title and progress.token == data.token then
			return decide(ctx, player, candidate, other, data, progress)
		end
		break
	end
	return false, "That training record has changed. Check the promotion list."
end

return Logbook
