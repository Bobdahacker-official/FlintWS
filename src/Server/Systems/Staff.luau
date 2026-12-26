-- The first option is the model answer. Shuffle a private copy on each attempt.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Staff = {}
local courses = {
	Application = {
		{
			"A guest mentions a shellfish allergy. What do you do first?",
			"Record the allergy and confirm it with the chef.",
			"Assume the steak is safe.",
			"Remove only the garnish.",
			"Always check ingredients with the kitchen.",
		},
		{
			"A guest asks you to silence another diner. Who can intervene?",
			"The supervisor on duty.",
			"Anyone carrying a tray.",
			"The longest-serving guest.",
			"Report disruptive behavior to a supervisor.",
		},
		{
			"A colleague asks you to finish a guest's check. What can you do?",
			"Ask the guest to choose their own tip.",
			"Set a standard tip.",
			"Collect a second payment.",
			"Only guests decide whether to tip.",
		},
	},
	Host = {
		{
			"A party of four arrives during a rush. What do you ask for?",
			"Their party size and a spot on the waiting list.",
			"Their private contact details.",
			"An advance tip.",
			"Record party size on the waiting list.",
		},
		{
			"Table 9 needs cleaning. Table 12 is available. Where do you seat a party?",
			"At table 12.",
			"At table 9.",
			"At a table marked Served.",
			"Use a clean, available table.",
		},
		{
			"The only free tables are upstairs. The guest has no VIP pass.",
			"Keep their place on the waiting list.",
			"Offer a staff pass.",
			"Seat them upstairs anyway.",
			"Offer the next available public table.",
		},
	},
	Server = {
		{
			"Table 3 is ready to order. Where do you submit the ticket?",
			"Beside table 3.",
			"Inside the cooler.",
			"Beside the piano.",
			"Take orders at the guest's table.",
		},
		{
			"You're carrying table 6's meal. Table 2 is ready for pickup.",
			"Serve table 6 first.",
			"Pick up both trays.",
			"Leave the first tray at table 2.",
			"Deliver one tray at a time.",
		},
		{
			"The party settles their check. What is your last task?",
			"Clear the table or wash the dishes.",
			"Mark another table as available.",
			"Start a new order on the same ticket.",
			"Reset the table after payment.",
		},
	},
	Chef = {
		{
			"A salmon ticket has just arrived. Where does it start?",
			"Prep island.",
			"Drink machine.",
			"Plating counter.",
			"Begin at Prep before moving to the grill.",
		},
		{
			"The grill marker reaches the green band. What's next?",
			"Finish this station now.",
			"Leave it until the band turns red.",
			"Restart the ticket.",
			"Finish in the green band.",
		},
		{
			"A batch burns before you return. How do you recover?",
			"Repeat that station.",
			"Plate it immediately.",
			"Remove the guest's order.",
			"Remake the spoiled batch before plating.",
		},
	},
}
local function nextQuestion(p, course, index)
	local list = courses[course]
	local row = list[index]
	local order = { 2, 3, 4 }
	for i = 3, 2, -1 do
		local k = math.random(i)
		order[i], order[k] = order[k], order[i]
	end
	p.serial = (p.serial or 0) + 1
	p.answer = table.find(order, 2)
	p.lesson = {
		course = course,
		index = index,
		total = #list,
		question = row[1],
		token = p.serial,
		options = { row[order[1]], row[order[2]], row[order[3]] },
	}
end
local function grade(p)
	local career = p.career
	local target = Config.ServiceGrades[career.grade + 1]
	if not target or not p.eligible or p.points < target.points then
		return nil
	end
	local passed = 0
	for job, count in career.counts do
		if career.certified[job] and count >= target.count then
			passed += 1
		end
	end
	if passed >= target.jobs then
		return target
	end
	return nil
end
local function announce(ctx, p, text)
	for player, other in ctx.profiles do
		if other ~= p and other.admin then
			ctx.notice(player, text)
		end
	end
end
local function promote(ctx, actor, target, p, nextGrade)
	p.career.grade += 1
	p.review = nil
	ctx.refresh(target)
	ctx.extras.dress(target, p, ctx.settings)
	ctx.audit(actor, "promotion", target.Name .. " — " .. nextGrade.title)
	ctx.notice(target, "You've earned the title of " .. nextGrade.title .. ".")
	return true, target.Name .. " earned " .. nextGrade.title .. "."
end
local function closeClass(ctx)
	for player, member in ctx.profiles do
		if member.attending then
			ctx.notice(player, "Class has ended. Finish the lesson at your own pace.")
		end
		member.attending = nil
	end
	ctx.training = nil
	ctx.changed()
end
function Staff.sweep(ctx, leaving)
	if not ctx.training then
		return
	end
	local class = ctx.training
	local leader = ctx.profiles[ctx.leader]
	if
		not leader
		or leader == leaving
		or not leader.admin
		or leader.jailed
		or workspace:GetServerTimeNow() >= class.ends
	then
		closeClass(ctx)
		ctx.leader = nil
	end
end
function Staff.summary(p, me)
	local target = grade(p)
	me.ready = target ~= nil
	me.independent = target ~= nil and p.points >= 2 * target.points
end
function Staff.row(ctx, p, admin)
	local row = { id = p.id, role = p.role, shift = p.shift, badge = p.badge, groupRole = p.groupRole }
	if admin then
		row.attending = p.attending
		if p.attending and ctx.training then
			row.passed = p.career.certified[ctx.training.job]
			row.lesson = p.lesson and p.lesson.course .. "    " .. p.lesson.index .. "/" .. p.lesson.total
		end
		if p.review and grade(p) then
			row.review = grade(p).title
			row.points = p.points
			row.grade = p.career.grade
		end
	end
	return row
end
function Staff.run(ctx, player, p, data)
	local verb, job, record = data.verb, data.job, p.career
	if verb == "Start" then
		if not courses[job] or p.lesson then
			return false, "Finish your current exercise first."
		end
		if
			(job == "Application" and record.applied)
			or (job ~= "Application" and not record.applied)
			or record.certified[job]
		then
			return false, "Check your training record."
		end
		nextQuestion(p, job, 1)
		return true, ""
	elseif verb == "Cancel" then
		p.lesson, p.answer = nil, nil
		return true, ""
	elseif verb == "Answer" then
		local item = p.lesson
		if not item or item.token ~= data.token or type(data.choice) ~= "number" or not item.options[data.choice] then
			return false, "Choose an answer on the current exercise."
		end
		p.lesson = nil
		local course = item.course
		if data.choice ~= p.answer then
			p.answer = nil
			return true, courses[course][item.index][5] .. " Please try again."
		end
		p.answer = nil
		if item.index < item.total then
			nextQuestion(p, course, item.index + 1)
			return true, ""
		end
		if course == "Application" then
			record.applied = true
			ctx.audit(player, "interview", "Passed")
			return true, "Welcome to Atlantic. Choose your first job."
		end
		record.certified[course] = true
		ctx.refresh(player)
		ctx.extras.dress(player, p, ctx.settings)
		ctx.audit(player, "certified", course)
		if p.attending and ctx.training and ctx.training.job == course then
			ctx.notice(ctx.leader, player.Name .. " passed " .. course .. " training.")
		end
		return true, course .. " certificate earned."
	elseif verb == "Refresh" then
		if ctx.settings.groupId <= 0 or not ctx.allow(p, "recheck", 1, 20) then
			return false, "Please wait before checking your rank again."
		end
		ctx.assignRank(ctx, player, p)
		return true,
			p.eligible and "You're eligible for staff shifts." or "Your group rank hasn't reached the staff minimum."
	elseif verb == "Join" then
		if not ctx.training or ctx.leader == player or p.attending then
			return false, "Check the class list."
		end
		p.attending = true
		if not p.lesson and record.applied and not record.certified[ctx.training.job] then
			nextQuestion(p, ctx.training.job, 1)
		end
		return true, "Meet " .. ctx.training.host .. " at the staff clock."
	elseif verb == "Leave" then
		p.attending = nil
		return true, "You left the class."
	elseif verb == "Class" and p.admin then
		if ctx.training or not courses[job] or job == "Application" or not ctx.allow(p, "class", 1, 30) then
			return false, "Only one class can run at a time. Allow 30 seconds between sessions."
		end
		ctx.training = { id = p.id, host = player.Name, job = job, ends = workspace:GetServerTimeNow() + 600 }
		ctx.leader = player
		for guest in ctx.profiles do
			if guest ~= player then
				ctx.notice(guest, player.Name .. " opened " .. job .. " training. Join through the staff office.")
			end
		end
		ctx.audit(player, "class", job)
		return true, "Your class is open for ten minutes."
	elseif verb == "End" and p.admin and ctx.training then
		if ctx.leader ~= player and not p.owner then
			return false, "Only the trainer or a founder may end this class."
		end
		closeClass(ctx)
		ctx.leader = nil
		ctx.audit(player, "class", "Ended")
		return true, "Class ended."
	elseif verb == "Withdraw" then
		p.review = nil
		return true, "Request withdrawn."
	elseif verb == "Request" then
		local title = grade(p)
		if not title or p.review or not ctx.allow(p, "review", 1, 30) then
			return false, "Check your progress. Allow 30 seconds between requests."
		end
		p.review = true
		announce(ctx, p, player.Name .. " requested a promotion. Review it in the Team tab.")
		ctx.audit(player, "review", title.title)
		return true, "A supervisor can review your work in this server."
	elseif verb == "Collect" then
		local title = grade(p)
		if not title or p.points < 2 * title.points then
			return false, "Finish your independent requirements first."
		end
		return promote(ctx, player, player, p, title)
	elseif (verb == "Approve" or verb == "Coach") and p.admin then
		for other, recipient in ctx.profiles do
			if
				other == player
				or recipient.id ~= data.id
				or not recipient.review
				or recipient.career.grade ~= data.grade
			then
				continue
			end
			local target = grade(recipient)
			if not target or recipient.jailed then
				break
			end
			if verb == "Approve" then
				return promote(ctx, player, other, recipient, target)
			end
			recipient.review = nil
			ctx.audit(player, "coaching", other.Name)
			ctx.notice(other, player.Name .. " recommends more practice before your next review.")
			return true, "Feedback sent."
		end
	end
	return false, "This action is unavailable."
end
return Staff
