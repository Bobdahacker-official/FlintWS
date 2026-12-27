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
			"%d of %d tasks   /   %d active %s",
			progress.tasks,
			progress.goal,
			progress.days,
			progress.days == 1 and "day" or "days"
		)
		local counts = progress.counts
		if counts then
			details ..= string.format(
				"\nSeated %d     Orders %d     Cooked %d\nServed %d     Cleared %d",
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
		b:heading(me.role .. " to " .. progress.target)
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
			b:copy("You're ready to train. Your trainer can recommend you to management after you pass.")
		elseif not me.practice then
			b:copy(
				"Clock in to seat parties, take orders or reset tables. Your trainer will see your activity when you check in."
			)
		end
	end

	local function reviews(b, me)
		b:heading("Promotion desk")
		b:copy("Review staff in this server. " .. (a.state.rankSync or "In-game ranks only."))
		for _, person in a.state.players do
			if person.pendingRank then
				b:card(person.name .. "   /   " .. person.role, "Roblox group — " .. person.pendingRank)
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
				details ..= "\nRegister corrections   " .. progress.errors
			end
			if progress.review then
				details ..= "\nRecommended by " .. progress.review.by
			end
			b:card(person.name .. "   /   " .. person.role .. " to " .. progress.target, details)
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
		b:copy(
			"Act as the guest. Call a trainee, listen to their greeting, then place an order and watch them serve it."
		)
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
				details ..= "\nRegister corrections   " .. work.errors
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
			b:copy("The desk is open. Trainees can check in here on the pier.")
		end
	end

	local stops = {
		Training = "Trainer's desk",
		Welcome = "Welcome bell",
		Order = "Practice register",
		Serve = "Practice table",
	}
	local function trainee(b, me)
		local step = me.practice
		if step.stage == "Waiting" then
			b:heading("Checked in")
			b:copy("Wait by the welcome bell. Your trainer will call you by name.")
		elseif step.stage == "Welcome" then
			b:heading("1    Welcome your guest")
			b:copy("Meet your trainer at the bell. Greet them as a guest and ask what they would like to order.")
			b:primary("Ring welcome bell", function()
				send("Greet", me)
			end)
		elseif step.stage == "Greeted" then
			b:copy("Listen to your guest's order. It will appear here when your trainer sends it.")
		elseif step.stage == "Order" then
			b:heading("2    Take the order")
			b:copy("Your guest asked for " .. meal(step.items) .. ". Walk over to the register and enter both items.")
			pair(b)
			b:primary("Enter order", function()
				send("Ticket", me)
			end)
		elseif step.stage == "Serve" then
			b:heading("3    Serve the table")
			b:copy("Carry the tray to the practice table. Confirm the order with your guest before serving.")
			b:card("On the tray", meal(step.items))
			b:primary("Serve guest", function()
				send("Deliver", me)
			end)
		elseif step.stage == "Review" then
			b:heading("Service complete")
			b:copy("Ask your trainer for feedback. Your result will appear below.")
		end
		b:primary("Leave practice", function()
			send("Leave", me)
		end, U.white)
	end
	local lastSession, lastAttempt
	function a.pages.Careers(b, f)
		local me, class = a.state.me, a.state.training
		local session = class and class.ends
		local attempt = me.practice and me.practice.attempt
		if lastSession ~= session or lastAttempt ~= attempt then
			table.clear(order)
			selected = nil
			lastSession, lastAttempt = session, attempt
		end
		local post = stops[a.trainingStation]
		if not me.practice then
			personalRecord(b, me)
		end
		b:heading(post or "West pier pavilion")
		if not class then
			b:copy(
				"The pavilion is just beyond the terrace, at the north end of the west pier. Check in at the desk under the blue sign."
			)
			if me.admin then
				b:copy(
					"At the trainer's desk, open a 30-minute session to practise greetings, orders and table service."
				)
				b:primary("Open session", function()
					send("Open")
				end)
			elseif me.eligible then
				b:copy("No session is running. Management will announce the next one.")
			else
				b:copy("After dinner, apply in the staff room to join as a Trainee.")
			end
		else
			b:card("Service practice", "Led by " .. class.host)
			if class.id == me.id then
				trainer(b)
			elseif me.practice then
				trainee(b, me)
			elseif me.eligible then
				if me.progress and me.progress.review then
					b:copy("Your promotion is under review. No further practice is needed.")
				else
					b:copy("Finish table service and meet " .. class.host .. " at the trainer's desk.")
					if me.progress and not me.progress.ready then
						b:copy(
							"You can still earn a promotion. Training early with fewer tasks may reduce your chances.",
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
			else
				b:copy("Trainees and higher can check in here.")
			end
			if class.id == me.id or me.owner then
				b:primary("End session", function()
					send("End")
				end, U.white)
			end
		end
		if me.admin and not me.practice then
			reviews(b, me)
		end
		local history = me.career.history
		if #history > 0 then
			b:heading("Your latest results")
			for _, entry in history do
				b:card(
					entry.trainer .. (entry.role and "   /   " .. entry.role or ""),
					os.date("!%d %b %Y   %H:%M UTC", entry.at),
					entry.result,
					nil,
					entry.result == "Passed" and U.sea or U.brass
				)
			end
		end
		f:primary("Staff room", function()
			a.go("Shift")
		end, U.navy)
	end
end
