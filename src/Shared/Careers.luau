-- A single hosted session, with a private register for each trainee.
return function(a, U)
	local order = {}
	local function send(verb, person)
		local practice = person and person.practice
		local data = { verb = verb, id = person and person.id, attempt = practice and practice.attempt }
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
				b:copy("Staff training is open to Trainee and higher group roles.")
			end
		else
			b:card("Service practice", "Led by " .. class.host)
			if class.id == me.id then
				trainer(b)
			elseif me.practice then
				trainee(b, me)
			elseif me.eligible then
				b:copy("Meet " .. class.host .. " at the trainer's desk to check in. Finish any table service first.")
				b:primary("Join session", function()
					send("Join")
				end)
			else
				b:copy("Trainees and higher group roles can check in here.")
			end
			if class.id == me.id or me.owner then
				b:primary("End session", function()
					send("End")
				end, U.white)
			end
		end
		local history = me.career.history
		if #history > 0 then
			b:heading("Your latest results")
			for _, entry in history do
				b:card(
					entry.trainer,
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
