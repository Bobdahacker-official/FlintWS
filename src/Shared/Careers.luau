-- The server keeps answer keys and grades. Only the current exercise is replicated.
return function(a, U)
	local jobs = { "Host", "Server", "Chef" }
	local practical = {
		Host = "Seat a waiting party. Credit comes when the food arrives.",
		Server = "Deliver an order to its table.",
		Chef = "Plate a finished order at the pass.",
	}
	local tab = "Training"
	local function send(verb, options)
		local data = options or {}
		data.verb = verb
		a.send("Career", data, function()
			if a.route == "Careers" then
				a.redraw(true)
			end
		end)
	end
	local joining = false
	local function join(id)
		if joining then
			return
		end
		joining = true
		local ok, status = pcall(function()
			return game:GetService("GroupService"):PromptJoinAsync(id)
		end)
		joining = false
		if not ok or not status then
			a.toast("Roblox could not open this group.", "Error")
		elseif status.Name == "JoinRequestPending" then
			a.toast("The group has your request.")
		elseif status.Name == "Joined" or status.Name == "AlreadyMember" then
			send("Refresh")
		end
	end
	local function lesson(b, item)
		b:heading(item.course .. "    " .. item.index .. " of " .. item.total)
		b:bar((item.index - 1) / item.total)
		b:copy(item.question, 18, U.navy, U.medium)
		for i, choice in item.options do
			b:card(choice, "", "Choose", function()
				send("Answer", { token = item.token, choice = i })
			end, U.navy)
		end
		b:primary("Leave exercise", function()
			send("Cancel")
		end, U.white)
	end
	local function training(b, me)
		local s = a.state.settings
		local record = me.career
		if me.lesson then
			lesson(b, me.lesson)
			return
		end
		if s.groupId > 0 then
			b:heading("Roblox group " .. s.groupId)
			b:copy(
				"Your rank is "
					.. me.rank
					.. ". Shifts start at rank "
					.. s.minRank
					.. ". Training and service titles stay here at Atlantic."
			)
			if me.rank == 0 and not me.eligible then
				b:actions({
					{
						"Join group",
						function()
							join(s.groupId)
						end,
						U.gold,
					},
					{
						"Check rank",
						function()
							send("Refresh")
						end,
					},
				})
			elseif not me.owner then
				b:primary("Check rank", function()
					send("Refresh")
				end, U.white)
			end
		elseif s.groupId == 0 then
			b:copy("Open hiring today. You can start a shift right away or take a class for a certificate.")
		end
		local class = a.state.training
		if class then
			b:heading("Live class")
			b:copy(
				class.host .. " is leading " .. class.job .. " training. Meet at the staff clock to practice together."
			)
			if class.id ~= me.id then
				if me.attending then
					b:primary("Leave class", function()
						send("Leave")
					end, U.white)
				else
					b:primary("Join class", function()
						send("Join")
					end, U.gold)
				end
			end
		end
		if not record.applied then
			b:heading("Apply for a job")
			b:copy("Answer three questions about guest service. You can try again after reading the feedback.")
			b:primary("Start interview", function()
				send("Start", { job = "Application" })
			end, U.gold)
			return
		end
		b:heading("Job certificates")
		for _, job in jobs do
			local passed = record.certified[job]
			if passed then
				b:card(job, practical[job], "Passed", nil, U.sea)
			else
				b:card(job, practical[job], "Train", function()
					send("Start", { job = job })
				end, U.navy)
			end
		end
	end
	local function progress(b, me)
		local record = me.career
		b:heading(me.badge)
		b:copy(me.points .. " shift points earned. Your completed tasks are shown below.")
		for _, job in jobs do
			b:card(
				job,
				practical[job],
				tostring(record.counts[job]) .. (record.certified[job] and " done" or " done\nTrain first"),
				nil,
				U.navy
			)
		end
		local target = a.config.ServiceGrades[record.grade + 1]
		if not target then
			b:copy("You've earned every service title at Atlantic.")
			return
		end
		b:heading("Next title   /   " .. target.title)
		local work = if target.jobs == 1 then "one certified job" else target.jobs .. " certified jobs"
		local taskCount = if target.count == 1 then "one task" else target.count .. " tasks"
		b:copy(
			"Earn "
				.. target.points
				.. " points and complete "
				.. taskCount
				.. " in "
				.. (target.jobs > 1 and "each of " or "")
				.. work
				.. "."
		)
		b:bar(math.min(1, me.points / target.points))
		if me.review then
			b:copy("Your review is waiting at the staff desk.")
			b:primary("Withdraw request", function()
				send("Withdraw")
			end, U.white)
		elseif me.ready then
			b:primary("Request review", function()
				send("Request")
			end, U.gold)
		end
		if me.independent then
			b:primary("Collect title", function()
				send("Collect")
			end, U.sea)
		else
			b:copy("You can also earn this title on your own with twice those points and the same practical work.", 15)
		end
	end
	local function team(b, me)
		local active = 0
		for _, p in a.state.players do
			if p.shift ~= "Guest" then
				active += 1
				b:card(
					p.name,
					p.groupRole == "Guest" and p.badge or p.groupRole .. "   /   " .. p.badge,
					p.shift,
					nil,
					U.navy
				)
			end
		end
		if active == 0 then
			b:copy("No one has clocked in yet.")
		end
		if not me.admin then
			return
		end
		b:heading("Lead a class")
		if a.state.training then
			local class = a.state.training
			b:copy(class.host .. " is teaching " .. class.job .. ". The session runs for ten minutes.")
			for _, p in a.state.players do
				if p.attending then
					b:card(p.name, p.lesson or "In class", p.passed and "Passed" or "Training", nil, U.sea)
				end
			end
			if me.owner or class.id == me.id then
				b:primary("End class", function()
					send("End")
				end, U.white)
			end
		else
			b:copy("Invite staff to the clock. Follow their progress here while they practice.")
			local buttons = {}
			for _, job in jobs do
				table.insert(buttons, {
					job,
					function()
						send("Class", { job = job })
					end,
					U.gold,
				})
			end
			b:actions(buttons, 3)
		end
		b:heading("Promotion reviews")
		local waiting = false
		for _, p in a.state.players do
			if p.review and p.id ~= me.id then
				waiting = true
				b:card(p.name, p.points .. " points earned. Practical work complete.", p.review, nil, U.sea)
				b:actions({
					{
						"Promote",
						function()
							send("Approve", { id = p.id, grade = p.grade })
						end,
						U.gold,
					},
					{
						"More practice",
						function()
							send("Coach", { id = p.id, grade = p.grade })
						end,
						U.white,
					},
				})
			end
		end
		if not waiting then
			b:copy("No promotion requests to review.")
		end
	end
	function a.pages.Careers(b, f)
		local me = a.state.me
		local buttons = {}
		for _, name in { "Training", "Progress", "Team" } do
			table.insert(buttons, {
				name,
				function()
					tab = name
					a.redraw(true)
				end,
				tab == name and U.gold or U.white,
			})
		end
		b:actions(buttons, 3)
		if tab == "Training" then
			training(b, me)
		elseif tab == "Progress" then
			progress(b, me)
		else
			team(b, me)
		end
		f:primary("Staff room", function()
			a.go("Shift")
		end, U.navy)
	end
end
