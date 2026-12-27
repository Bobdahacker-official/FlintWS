-- Practice uses separate tickets. Only a signed-off review changes rank.
local Staff = {}
local Logbook = require(script.Parent.Logbook)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local function now()
	return workspace:GetServerTimeNow()
end
local function near(ctx, player, key)
	return ctx.trainingSpots[key] and ctx.near(player, ctx.trainingSpots[key], 9)
end
local function atPavilion(ctx, player)
	for key in ctx.trainingSpots do
		if near(ctx, player, key) then
			return true
		end
	end
	return false
end
local scopes = {
	All = "All staff",
	Trainee = "Trainee to Worker",
	Worker = "Worker to Senior Worker",
}

local function eligible(class, p)
	return p.eligible and not p.jailed and p.id ~= class.id and (class.scope == "All" or class.scope == p.role)
end

local function forget(class, p)
	if p.waitingTraining then
		class.waiting -= 1
		p.waitingTraining = nil
	end
end

local function open(ctx, class)
	class.phase = "Open"
	for guest, other in ctx.profiles do
		if eligible(class, other) then
			ctx.notice(
				guest,
				scopes[class.scope] .. " training is open. Check in with " .. class.host .. " at the west pier desk."
			)
		end
		forget(class, other)
	end
	ctx.notice(ctx.leader, "Training is open. Meet your class at the west pier desk.")
	ctx.audit(ctx.leader, "training", "Opened — " .. scopes[class.scope])
	ctx.changed()
end

local function schedule(ctx, player, p, data)
	if not p.admin or p.jailed or ctx.training or p.practice then
		return false, "Management can lead one session at a time."
	end
	local scope = if data.scope == nil then "All" else data.scope
	if not scopes[scope] then
		return false, "Choose a training group."
	end
	local minutes = 0
	if data.verb == "Schedule" then
		if not table.find({ 5, 10, 15 }, data.minutes) then
			return false, "Choose a start time."
		end
		minutes = data.minutes
	elseif not near(ctx, player, "Training") then
		return false, "Start at the west pier desk or schedule a later session."
	end
	if not ctx.allow(p, "session", 1, 30) then
		return false, "Wait 30 seconds between sessions."
	end
	local start = now() + minutes * 60
	local class = {
		id = p.id,
		host = player.Name,
		phase = "Scheduled",
		scope = scope,
		starts = start,
		ends = start + 1800,
		waiting = 0,
	}
	ctx.training, ctx.leader = class, player
	ctx.attempt = ctx.attempt or 0
	if minutes == 0 then
		open(ctx, class)
		return true, ""
	end
	local notice = scopes[scope] .. " training starts in " .. minutes .. " minutes at the west pier."
	for guest, other in ctx.profiles do
		if eligible(class, other) then
			ctx.notice(guest, notice)
		end
	end
	ctx.audit(player, "training", "Scheduled — " .. notice)
	return true, notice
end

local function checkIn(ctx, p, early)
	ctx.attempt += 1
	p.practice = { stage = "Waiting", attempt = ctx.attempt, touched = now(), errors = 0, early = early, role = p.role }
end
local function drop(ctx, player, p)
	if p.practice and p.practice.stage == "Serve" then
		ctx.extras.carry(player, nil)
	end
	p.practice = nil
end
local function close(ctx)
	local class = ctx.training
	if not class then
		return
	end
	ctx.training, ctx.leader = nil, nil
	for player, p in ctx.profiles do
		if class.phase == "Scheduled" and eligible(class, p) then
			ctx.notice(player, "The upcoming training session was cancelled.")
		end
		forget(class, p)
		if p.practice then
			drop(ctx, player, p)
			ctx.notice(player, "The training session has ended.")
		end
	end
	ctx.changed()
end
function Staff.leave(ctx, player)
	local p = ctx.profiles[player]
	if p and p.waitingTraining and ctx.training then
		forget(ctx.training, p)
		ctx.changed()
	end
	if p and p.practice then
		drop(ctx, player, p)
		ctx.changed()
	end
	if ctx.leader == player then
		close(ctx)
	end
end
function Staff.sweep(ctx, leaving)
	local class = ctx.training
	if not class then
		return
	end
	local lead = ctx.profiles[ctx.leader]
	if not lead or lead == leaving or not lead.admin or lead.jailed or now() >= class.ends then
		close(ctx)
		return
	end
	if class.phase == "Scheduled" then
		local stamp = now()
		local waiting = class.waiting
		local reminder = not class.reminded and stamp >= class.starts - 60 and stamp < class.starts
		if reminder then
			class.reminded = true
			ctx.notice(ctx.leader, "Training starts in one minute. Head to the west pier desk.")
		end
		for player, p in ctx.profiles do
			if p.waitingTraining then
				if p == leaving or not eligible(class, p) then
					forget(class, p)
				elseif reminder then
					ctx.notice(
						player,
						"Your training starts in one minute. Meet " .. class.host .. " at the west pier."
					)
				end
			end
		end
		if stamp >= class.starts then
			open(ctx, class)
		elseif waiting ~= class.waiting then
			ctx.changed()
		end
		return
	end
	for player, p in ctx.profiles do
		if
			p.practice
			and (
				p == leaving
				or not p.eligible
				or p.jailed
				or p.role ~= p.practice.role
				or now() - p.practice.touched > 420
			)
		then
			Staff.leave(ctx, player)
			ctx.notice(player, "You left training. You can check in again at the pier.")
		end
	end
end
function Staff.summary(p, me)
	me.waitingTraining = p.waitingTraining == true
	me.practice = p.practice
	me.career = p.career
end
function Staff.row(ctx, p, admin)
	local row = { id = p.id, role = p.role, shift = p.shift, groupRole = p.groupRole }
	if admin and p.practice then
		row.practice = p.practice
	end
	return row
end
local function assessment(ctx, trainer, data)
	if ctx.leader ~= trainer or not atPavilion(ctx, trainer) then
		return false, "Review trainees from the training pavilion."
	end
	for guest, p in ctx.profiles do
		local practice = p.practice
		if p.id ~= data.id or not practice or data.attempt ~= practice.attempt or p.jailed then
			continue
		end
		if data.verb == "Call" and practice.stage == "Waiting" then
			practice.stage = "Welcome"
			practice.touched = now()
			ctx.notice(guest, "You're up. Meet your trainer at the welcome bell.")
			return true, "Play the guest and listen to the greeting."
		elseif data.verb == "Assign" and practice.stage == "Greeted" then
			local main, drink = Config.ById[data.main], Config.ById[data.drink]
			if
				not main
				or not drink
				or (main.category ~= "Seafood" and main.category ~= "Steaks")
				or drink.category ~= "Drinks"
			then
				return false, "Choose one main dish and one drink."
			end
			practice.stage = "Order"
			practice.touched = now()
			practice.items = { main.id, drink.id }
			ctx.notice(guest, "At the register, ring up " .. main.name .. " and " .. drink.name .. ".")
			return true, "Watch the order at the register."
		elseif (data.verb == "Pass" or data.verb == "Retry") and practice.stage == "Review" then
			local passed = data.verb == "Pass"
			local result = passed and "Passed" or "Retry"
			Logbook.assess(p, trainer, passed)
			local early = practice.early
			drop(ctx, guest, p)
			if passed then
				ctx.refresh(guest)
				ctx.extras.dress(guest, p, ctx.settings)
			else
				checkIn(ctx, p, early)
			end
			ctx.audit(trainer, "training", guest.Name .. " — " .. result)
			ctx.notice(
				guest,
				passed and "You passed training. You can now work every service station."
					or "Your trainer would like to run another practice. Return to the welcome bell."
			)
			return true, guest.Name .. " — " .. result
		end
	end
	return false, "Check the trainee's current step."
end
function Staff.run(ctx, player, p, data)
	Staff.sweep(ctx)
	local verb = data.verb
	if
		(verb == "Open" or verb == "Join" or verb == "Schedule")
		and (
			p.party
			or p.tableId
			or p.queued
			or p.tray
			or (player.Character and player.Character:GetAttribute("Riding"))
		)
	then
		return false, "Leave your party, finish service and park your ride before training."
	end
	if verb == "Open" or verb == "Schedule" then
		return schedule(ctx, player, p, data)
	end
	local class = ctx.training
	if not class then
		return false, "Training is closed."
	end
	if verb == "End" then
		if not p.admin or (ctx.leader ~= player and not p.owner) then
			return false, "Only the trainer or an owner may close this session."
		end
		local decision = if class.phase == "Scheduled" then "Cancelled" else "Closed"
		close(ctx)
		ctx.audit(player, "training", decision .. " — " .. scopes[class.scope])
		return true, if decision == "Cancelled" then "Training cancelled." else "Training has ended."
	end
	if class.phase == "Scheduled" then
		if (verb == "Wait" or verb == "Unwait") and not ctx.allow(p, "reminder", 4, 1) then
			return false, "Give your reminder a moment to update."
		end
		if verb == "Unwait" and p.waitingTraining then
			forget(class, p)
			return true, "Reminder cancelled."
		end
		if verb ~= "Wait" or p.waitingTraining or not eligible(class, p) then
			return false, "Wait for your training group to open."
		end
		local progress = Logbook.status(p)
		if progress and progress.review then
			return false, "Your promotion is already under review."
		end
		p.waitingTraining = true
		class.waiting += 1
		return true,
			if class.reminded
				then "Training opens in less than a minute. Head to the west pier."
				else "We'll remind you one minute before training starts."
	end
	if verb == "Join" then
		if not eligible(class, p) or p.practice then
			return false, "You cannot join this training group."
		end
		if not near(ctx, player, "Training") then
			return false, "Check in at the trainer's desk on the west pier."
		end
		local progress = Logbook.status(p)
		if progress and progress.review then
			return false, "Management is already reviewing your promotion."
		end
		local early = progress ~= nil and not progress.ready
		if early and data.acceptWarning ~= true then
			return false, "Attending early may reduce your chances of promotion. Choose Attend anyway to join."
		end
		if not ctx.allow(p, "enroll", 1, 6) then
			return false, "Please wait before checking in again."
		end
		checkIn(ctx, p, early)
		ctx.notice(ctx.leader, player.Name .. " is ready to practice.")
		return true, "Wait for the trainer to call you."
	end
	if p.admin and ctx.leader == player then
		return assessment(ctx, player, data)
	end
	local exercise = p.practice
	if not exercise then
		return false, "Join the trainer at the desk first."
	end
	if verb == "Leave" then
		Staff.leave(ctx, player)
		return true, "You left training."
	end
	if data.attempt ~= exercise.attempt then
		return false, "Check your current practice."
	end
	if verb == "Greet" and exercise.stage == "Welcome" then
		if not near(ctx, player, "Welcome") then
			return false, "Walk to the welcome bell first."
		end
		exercise.stage = "Greeted"
		exercise.touched = now()
		ctx.notice(ctx.leader, player.Name .. " is at the bell. Choose their order after the greeting.")
		return true, "Welcome your trainer as a guest and ask for their order."
	elseif verb == "Ticket" and exercise.stage == "Order" then
		if not near(ctx, player, "Order") then
			return false, "Use the training register beside the menu."
		end
		if data.main ~= exercise.items[1] or data.drink ~= exercise.items[2] then
			exercise.errors += 1
			return true, "The order doesn't match. Check the guest's request and enter it again."
		end
		ctx.extras.carry(player, exercise.items)
		exercise.stage = "Serve"
		exercise.touched = now()
		return true, "Take the tray to the practice table."
	elseif verb == "Deliver" and exercise.stage == "Serve" then
		if not near(ctx, player, "Serve") then
			return false, "Bring the tray to the practice table."
		end
		ctx.extras.carry(player, nil)
		exercise.stage = "Review"
		exercise.touched = now()
		ctx.notice(ctx.leader, player.Name .. " delivered the order. Review their service.")
		return true, "Your trainer will review the service."
	end
	return false, "Follow the current practice step."
end
return Staff
