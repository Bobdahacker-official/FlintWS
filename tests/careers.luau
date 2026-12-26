-- Drive the production dispatcher. Refill only the transport bucket between
-- long exercises. The training and review limits remain in effect.
return function(ctx, services, send, user, supervisor, staff)
	local person = user(86, "LineCook")
	local players = services.Players
	players.PlayerAdded.fire(person)
	local function career(player, verb, fields)
		ctx.profiles[player].rates.requests = nil
		local payload = fields or {}
		payload.verb = verb
		return send(player, "Career", payload)
	end
	local function answer(course)
		local p = ctx.profiles[person]
		for i = 1, 3 do
			local lesson = p.lesson
			assert(lesson.course == course and lesson.index == i)
			local response = career(person, "Answer", { token = lesson.token, choice = p.answer })
			assert(response.ok, response.message)
			assert(not response.state.me.answer)
			assert(not career(person, "Answer", { token = lesson.token, choice = 1 }).ok)
		end
	end
	local p = ctx.profiles[person]
	assert(not p.eligible and not p.admin and not p.jobs.Host)
	assert(not career(person, "Start", { job = "Chef" }).ok)
	assert(career(person, "Start", { job = "Application" }).ok)
	assert(career(person, "Answer", { token = p.lesson.token, choice = p.answer % 3 + 1 }).ok and not p.career.applied)
	assert(career(person, "Start", { job = "Application" }).ok)
	answer("Application")
	assert(p.career.applied)
	assert(not career(person, "Class", { job = "Server" }).ok)
	assert(career(supervisor, "Class", { job = "Server" }).ok)
	assert(career(person, "Join").ok and p.attending)
	answer("Server")
	assert(p.career.certified.Server)
	assert(staff.row(ctx, p, true).passed and not staff.row(ctx, p, false).passed)
	assert(not send(person, "Shift", { role = "Server" }).ok)
	assert(career(supervisor, "End").ok and not p.attending and not ctx.training)
	local previous = services.GroupService.GetRolesInGroupAsync
	services.GroupService.GetRolesInGroupAsync = function(self, id, group)
		if id == 86 then
			return { Roles = { { Rank = 1 }, { Rank = 5 } } }
		end
		return previous(self, id, group)
	end
	assert(career(person, "Refresh").ok and p.eligible and p.jobs.Server)
	assert(not p.jobs.Chef and not p.admin and p.rank == 5)
	p.rates.Shift = nil
	assert(not send(person, "Shift", { role = "Chef" }).ok)
	p.rates.Shift = nil
	assert(send(person, "Shift", { role = "Server" }).ok)
	assert(not career(person, "Request").ok)
	p.career.counts.Server = 1
	ctx.award(person, 20)
	assert(career(person, "Request").ok)
	local target = { id = 86, grade = 0 }
	assert(not career(person, "Approve", target).ok)
	assert(career(supervisor, "Approve", target).ok)
	assert(not career(supervisor, "Approve", target).ok)
	assert(p.badge == "Colleague" and not p.admin)
	players.PlayerRemoving.fire(person)
	players.PlayerAdded.fire(person)
	p = ctx.profiles[person]
	assert(p.career.applied and p.jobs.Server and p.badge == "Colleague" and p.career.counts.Server == 1)
	assert(career(person, "Start", { job = "Chef" }).ok)
	answer("Chef")
	assert(p.jobs.Chef)
	p.points = 160
	p.career.counts.Server = 3
	assert(not career(person, "Collect").ok)
	p.career.counts.Chef = 3
	assert(career(person, "Collect").ok and p.badge == "Senior")
	assert(not p.admin and p.groupRole == "Trainee" and p.rank == 5)
	assert(career(person, "Start", { job = "Host" }).ok)
	answer("Host")
	assert(p.jobs.Host)
	players.PlayerRemoving.fire(person)
	print("Applications, class attendance, restricted jobs, certificates, reviews and independent promotions passed")
end
