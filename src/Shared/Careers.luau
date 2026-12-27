-- A single hosted session, with a private register for each trainee.
return function(a, U)
	local order = {}
	local function send(verb, person, acceptWarning)
		local practice = person and person.practice
		local data = {
			verb = verb,
			acceptWarning = acceptWarning,
			id = person and person.id,
			attempt = practice and practice.attempt,
		}
		if verb == "Assign" or verb == "Ticket" then
			if not order.main or not order.drink then
				a.toast("Choose a main dish and a drink.", "Error")
				return
			end
			data.main, data.drink = order.main, order.drink
		end
		a.send("Career", data, function()
			table.clear(order)
			if a.route == "Careers" then
				a.redraw(true)
			end
		end)
	end
	local function pair(b)
		local function line(label, key)
			b:heading(label)
			local options = {}
			for _, dish in a.config.Menu do
				local category = dish.category
				if
					(key == "main" and (category == "Seafood" or category == "Steaks"))
					or (key == "drink" and category == "Drinks")
				then
					table.insert(options, {
						dish.name,
						function()
							order[key] = dish.id
							a.redraw()
						end,
						order[key] == dish.id and U.gold or U.white,
					})
				end
			end
			b:actions(options, 2, 51)
		end
		line("Main dish", "main")
		line("Drink", "drink")
	end
	local function meal(items)
		return a.config.ById[items[1]].name .. " and " .. a.config.ById[items[2]].name
	end
	local labels = {
		Waiting = "Waiting",
		Welcome = "Called",
		Greeted = "At bell",
		Order = "At register",
		Serve = "Carrying",
		Review = "Delivered",
	}
	local function activity(progress)
		local details = string.format(
			"%d of %d tasks / %d active %s",
			progress.tasks,
			progress.goal,
			progress.days,
			progress.days == 1 and "day" or "days"
		)
		local counts = progress.counts
		if counts then
			details ..= string.format(
				"\nSeated %d, ordered %d, cooked %d, served %d, cleared %d",
				counts.seat,
				counts.order,
				counts.cook,
				counts.deliver,
				counts.clean
			)
		end
		return details
	end

	local function personalRecord(b, me)
		local progress = me.progress
		if not progress then
			return
		end
		local class = a.state.training
		if not class or class.scope ~= me.role then
			b:heading(me.role .. " to " .. progress.target)
		end
		b:bar(progress.tasks / progress.goal)
		b:copy(activity(progress))
		if progress.review then
			b:copy(progress.review.by .. " recommended you. Join a manager in the restaurant for a decision.")
		elseif progress.passed then
			b:copy(
				"You passed with "
					.. progress.trainer
					.. ". Ask your trainer for a recommendation. Another assessment will replace this result."
			)
		elseif progress.ready then
			b:copy("You're ready to train. Your trainer can recommend you after a pass.")
		elseif not me.practice then
			b:copy("Seat parties, take orders or clear tables to build experience.")
		end
	end

	local function reviews(b, me)
		b:heading("Promotion desk")
		b:copy(a.state.rankSync or "In-game ranks only.", 16)
		for _, person in a.state.players do
			if person.pendingRank then
				b:card(person.name .. " / " .. person.role, "Roblox group — " .. person.pendingRank)
				if person.pendingRank ~= "updating" and person.pendingRank ~= "group updated" and a.state.canSync then
					b:primary("Sync " .. person.name, function()
						a.send("RankRetry", { id = person.id, title = person.role })
					end)
				end
			end
		end
		for _, person in a.state.players do
			local progress = person.progress
			if
				not progress
				or not progress.passed
				or person.practice
				or person.id == me.id
				or (not progress.review and progress.trainerId ~= me.id)
			then
				continue
			end
			local function decide(verb)
				a.send("Book", { verb = verb, id = person.id, title = progress.target, token = progress.token })
			end
			local details = activity(progress)
			if progress.early then
				details ..= "\nAttended before meeting the task goal"
			end
			if (progress.errors or 0) > 0 then
				details ..= "\nRegister corrections — " .. progress.errors
			end
			if progress.review then
				details ..= "\nRecommended by " .. progress.review.by
			end
			b:card(person.name .. " / " .. person.role .. " to " .. progress.target, details)
			if progress.review then
				b:actions({
					{
						"Promote " .. person.name,
						function()
							decide("Promote")
						end,
						U.gold,
					},
					{
						"Hold",
						function()
							decide("Hold")
						end,
						U.white,
					},
				}, 1)
				b:copy("Hold requests another assessment. Staff keep their station access.", 15)
			else
				b:primary("Recommend " .. person.name, function()
					decide("Recommend")
				end)
			end
		end
	end

	local selected
	local function trainer(b)
		local count = 0
		b:copy("Play the guest. Listen for a greeting and check the order.")
		for _, person in a.state.players do
			local work = person.practice
			if not work then
				continue
			end
			count += 1
			local details = work.items and meal(work.items) or person.role
			if person.progress then
				details ..= "\n" .. activity(person.progress)
				if work.early then
					details ..= "\nAttending early"
				end
			end
			if work.errors > 0 then
				details ..= "\nRegister corrections — " .. work.errors
			end
			b:card(person.name, details, labels[work.stage], nil, U.sea)
			if work.stage == "Waiting" then
				b:primary("Call to welcome bell", function()
					send("Call", person)
				end)
			elseif work.stage == "Greeted" then
				if selected ~= person.id then
					b:primary("Choose an order", function()
						selected = person.id
						table.clear(order)
						a.redraw()
					end)
				else
					pair(b)
					b:primary("Send order to " .. person.name, function()
						send("Assign", person)
						selected = nil
					end)
				end
			elseif work.stage == "Review" then
				b:copy("Consider the greeting, order accuracy and handoff before deciding.")
				b:actions({
					{
						"Pass",
						function()
							send("Pass", person)
						end,
						U.sea,
					},
					{
						"Retry",
						function()
							send("Retry", person)
						end,
						U.white,
					},
				})
			end
		end
		if count == 0 then
			b:copy(
				if a.preview
					then "Switch to Player2 and join the session."
					else "Waiting for staff at the west pier desk."
			)
		end
	end

	local function trainee(b, me)
		local step = me.practice
		if step.stage == "Waiting" then
			b:heading("Checked in")
			b:copy(
				if a.preview
					then "Switch to Player1 to call this trainee."
					else "Wait by the welcome bell. Your trainer will call you by name."
			)
		elseif step.stage == "Welcome" then
			b:heading("1. Welcome your guest")
			b:copy("Greet your trainer at the bell and ask for their order.")
			b:primary("Ring welcome bell", function()
				send("Greet", me)
			end)
		elseif step.stage == "Greeted" then
			b:copy(
				if a.preview
					then "Switch to Player1 to place the order."
					else "Listen to your guest's order. It will appear here when your trainer sends it."
			)
		elseif step.stage == "Order" then
			b:heading("2. Take the order")
			b:copy(
				"Your guest asked for "
					.. meal(step.items)
					.. (if a.preview then ". Choose both items below." else ". Enter both at the register.")
			)
			pair(b)
			b:primary("Enter order", function()
				send("Ticket", me)
			end)
		elseif step.stage == "Serve" then
			b:heading("3. Serve the table")
			b:copy("Confirm the order at the practice table.")
			b:card("On the tray", meal(step.items))
			b:primary("Serve guest", function()
				send("Deliver", me)
			end)
		elseif step.stage == "Review" then
			b:heading("Service complete")
			b:copy(
				if a.preview
					then "Switch to Player1 to review the meal and decide the promotion."
					else "Wait for your trainer’s decision."
			)
		end
		b:primary("Leave practice", function()
			send("Leave", me)
		end, U.white)
	end
	local scopes = {
		All = "All staff",
		Trainee = "Trainee to Worker",
		Worker = "Worker to Senior Worker",
	}
	local scope, minutes = "All", 0
	local function setup(b)
		if a.preview then
			local rank = if a.preview.mode == "Senior" then "Worker" else "Trainee"
			b:heading(scopes[rank])
			b:copy("Start the test, then use Player2 to join as a " .. rank .. ". You can do every step here.")
			b:primary("Open session", function()
				a.send("Career", { verb = "Open", scope = rank })
			end)
			return
		end
		b:heading("New session")
		local groups, times = {}, {}
		for _, key in { "All", "Trainee", "Worker" } do
			table.insert(groups, {
				scopes[key],
				function()
					scope = key
					a.redraw()
				end,
				scope == key and U.sea or U.white,
			})
		end
		for _, delay in { 0, 5, 10, 15 } do
			table.insert(times, {
				if delay == 0 then "Now" else delay .. " min",
				function()
					minutes = delay
					a.redraw()
				end,
				minutes == delay and U.sea or U.white,
			})
		end
		b:actions(groups, if b.w >= 570 then 3 else 1, 43)
		b:actions(times, 4)
		b:copy(
			if minutes == 0
				then "Start at the west pier desk. Sessions last 30 minutes."
				else "Training opens in " .. minutes .. " minutes on this server. Meet your class at the west pier.",
			16
		)
		b:primary(if minutes == 0 then "Open session" else "Schedule session", function()
			a.send(
				"Career",
				{ verb = if minutes == 0 then "Open" else "Schedule", scope = scope, minutes = minutes },
				function()
					scope, minutes = "All", 0
					if a.route == "Careers" then
						a.redraw(true)
					end
				end
			)
		end)
	end
	local function session(b, class, me)
		local scheduled = class.phase == "Scheduled"
		local lead = class.id == me.id
		local title = scopes[class.scope or "All"]
		local deadline = if scheduled then class.starts else class.ends
		local text = if scheduled then "Starts in " else "Ends in "
		b:heading(title)
		local label = b:copy(text .. "30:00", 18, U.sea, U.bold)
		local previous
		local function tick(now)
			local left = math.max(0, math.ceil(deadline - now))
			if previous ~= left then
				previous = left
				label.Text = string.format("%s%d:%02d", text, math.floor(left / 60), left % 60)
			end
		end
		tick(workspace:GetServerTimeNow())
		table.insert(a.timers, tick)
		if lead then
			if scheduled then
				b:copy(
					(class.waiting or 0)
						.. " reminders set. Meet your class at the west pier desk. Leaving this server cancels training."
				)
			else
				trainer(b)
			end
		elseif me.practice then
			trainee(b, me)
		elseif not me.eligible then
			b:copy("Apply after dinner to join the team.")
		elseif class.scope and class.scope ~= "All" and class.scope ~= me.role then
			b:copy(class.host .. " is training another rank.")
		elseif me.progress and me.progress.review then
			b:copy("No further practice needed.")
		elseif scheduled then
			b:copy("Meet " .. class.host .. " at the west pier desk when training opens.")
			if me.waitingTraining then
				b:primary("Cancel reminder", function()
					send("Unwait")
				end, U.white)
			else
				b:primary("Remind me", function()
					send("Wait")
				end)
			end
		else
			b:copy(
				if a.preview
					then "Join as Player2, then switch to Player1."
					else "Check in with " .. class.host .. " at the west pier desk."
			)
			if me.progress and not me.progress.ready then
				b:copy(
					"Training early may reduce your chances of promotion. You can still be recommended.",
					16,
					U.brass
				)
				b:primary("Attend anyway", function()
					send("Join", nil, true)
				end)
			else
				b:primary("Join session", function()
					send("Join")
				end)
			end
		end
		if lead or me.owner then
			b:primary(if scheduled then "Cancel session" else "End session", function()
				send("End")
			end, U.white)
		end
	end

	local lastSession, lastAttempt
	local showHistory = false
	function a.pages.Careers(b, f)
		local me, class = a.state.me, a.state.training
		local key = class and class.ends
		local attempt = me.practice and me.practice.attempt
		if lastSession ~= key or lastAttempt ~= attempt then
			table.clear(order)
			selected = nil
			lastSession, lastAttempt = key, attempt
			showHistory = false
		end
		if class then
			session(b, class, me)
		elseif me.admin then
			setup(b)
		elseif me.eligible then
			b:heading("No session scheduled")
			b:copy("Watch for the next session at the west pier.")
		else
			b:copy("Apply after dinner to join the team.")
		end
		if not me.practice then
			if me.admin then
				reviews(b, me)
			else
				personalRecord(b, me)
			end
			local history = me.career.history
			if #history > 0 then
				b:primary(if showHistory then "Hide history" else "Training history", function()
					showHistory = not showHistory
					a.redraw()
				end, U.white)
				if showHistory then
					for _, entry in history do
						b:card(
							entry.trainer .. (entry.role and " / " .. entry.role or ""),
							os.date("!%d %b %Y %H:%M UTC", entry.at),
							entry.result,
							nil,
							entry.result == "Passed" and U.sea or U.brass
						)
					end
				end
			end
		end
		if not a.preview then
			f:primary("Staff room", function()
				a.go("Shift")
			end, U.navy)
		end
		return "Training"
	end
end
