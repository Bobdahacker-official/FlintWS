local U = require(script.Parent:WaitForChild("HarborUI"))
local labels = {
	Prep = "Prep island",
	Grill = "Grill",
	Oven = "Ovens",
	Drink = "Drinks bar",
	Plate = "Plating counter",
	Fryer = "Fryer",
	Wash = "Dish pit",
}
local verbs = { Prep = "Prep", Grill = "Grill", Oven = "Bake", Drink = "Pour", Fryer = "Fry", Plate = "Plate order" }
local function gauge(a, b, t)
	local band = b:row(56, U.white, U.hair)
	local label = U.label(band, 10, 3, b.w - 20, 28, "", 16, U.navy, U.bold, Enum.TextXAlignment.Center)
	local length = b.w - 26
	local strip = U.box(band, 13, 33, length, 12, U.gold, 5)
	U.box(strip, length / 1.5, 0, length * 0.3 / 1.5, 12, U.sea)
	U.box(strip, length * 1.3 / 1.5, 0, length * 0.2 / 1.5, 12, U.rose)
	local cursor = U.box(strip, -3, -5, 6, 22, U.navy, 3, U.white)
	local last
	local function step(time)
		local elapsed = math.max(0, time - t.started)
		local ratio = elapsed / t.duration
		cursor.Position = U.px(length * math.clamp(ratio / 1.5, 0, 1) - 3, -5)
		local tenth = math.floor(elapsed * 10)
		if tenth == last then
			return
		end
		last = tenth
		if ratio < 1 then
			label.Text = string.format("%s     %.1fs to go", labels[t.stage], t.duration - elapsed)
		elseif ratio <= 1.3 then
			label.TextColor3 = U.sea
			label.Text = string.format("Finish now     %.1fs", t.duration * 1.3 - elapsed)
		else
			label.TextColor3 = U.rose
			label.Text = "Missed the window"
		end
		if t.targetTemp then
			label.Text ..= string.format("   /   %d°C", math.floor(t.targetTemp * math.min(ratio, 1.5)))
		end
	end
	step(workspace:GetServerTimeNow())
	table.insert(a.timers, step)
end
return function(a)
	local function ticket(b, t)
		local me = a.state.me
		local dishes = {}
		for _, item in t.items do
			table.insert(dishes, a.config.ById[item].name)
		end
		local subtitle = table.concat(dishes, ", ")
		if t.note and t.note ~= "" then
			subtitle ..= "\nKitchen note — " .. t.note
		end
		local label = if t.carrier then "With " .. t.carrier else t.stage .. "   /   " .. t.quality
		b:card("#" .. t.id .. "    Table " .. t.tableId, subtitle, label, nil, t.quality == "Burnt" and U.rose or U.sea)
		if t.stage == "Delivery" then
			if t.id == me.tray then
				b:primary("Serve at table " .. t.tableId, function()
					a.send("Serve", { tableId = t.tableId }, a.close)
				end)
			end
		elseif t.stage == "Ready" then
			b:primary("Pick up at the counter", function()
				a.send("Pickup", { ticketId = t.id }, function()
					if a.route == "Station" or a.route == "KDS" then
						a.close()
					end
				end)
			end)
		elseif labels[t.stage] then
			if t.started and t.duration then
				gauge(a, b, t)
			end
			local action = if t.started
				then "Finish"
				elseif t.stage == "Plate" then verbs.Plate
				else "Start " .. verbs[t.stage]
			if t.duration and not t.started and not (me.passes.Chef and t.stage == "Prep") then
				action ..= "   /   " .. t.duration .. "s"
			end
			b:primary(action, function()
				a.send("Cook", { ticketId = t.id, station = t.stage })
			end, t.started and U.sea or U.gold)
			b:copy(table.concat(t.stations, "  →  "), 15, U.slate)
		end
		b:row(1, U.hair)
	end
	local function floor(b, basic)
		local waiting = #a.state.queue
		if waiting > 0 then
			b:card("Waiting list", waiting .. (waiting == 1 and " party" or " parties"), "Seat guests", function()
				a.go("Host")
			end, U.gold)
		end
		local count = 0
		for _, desk in a.state.tables do
			local order = desk.status == "Seated"
			if (basic and (order or desk.status == "Needs Cleaning")) or (desk.regular and order) then
				count += 1
				local zone = if desk.vip then "Balcony" elseif desk.id >= 19 then "Terrace" else "Dining room"
				local detail = if order then "Take an order for " .. desk.guest else "Clear the table"
				b:card(zone .. "    /    Table " .. desk.id, detail, "View table", function()
					a.tableId = desk.id
					a.go("Table")
				end, U.navy)
			end
		end
		if basic and count == 0 and waiting == 0 then
			b:copy("All caught up. Check back as guests arrive.")
		end
	end
	local function display(b, f)
		local station = if a.route == "Station" then a.station else nil
		local me = a.state.me
		if me.shift == "Guest" then
			b:copy(
				if me.basic
					then "Clock in to work on the dining floor."
					elseif me.eligible then "Clock in to start cooking and serving."
					else "Kitchen shifts are open to trained staff."
			)
			f:primary("Go to staff room", function()
				a.go("Shift")
			end)
			return
		end
		local count = 0
		if station == "Wash" then
			for _, d in a.state.tables do
				if d.status == "Needs Cleaning" then
					count += 1
					b:card("Table " .. d.id, "Dishes to wash", "Wash", function()
						a.send("Clean", { tableId = d.id })
					end)
				end
			end
			if count == 0 then
				b:copy("All dishes are clean.")
			end
		elseif me.basic then
			b:copy("Seat waiting parties, take orders and clear tables. Pass training to work in the kitchen.")
			floor(b, true)
		else
			if not station then
				floor(b, false)
			end
			for _, t in a.state.tickets do
				if t.stage == "Served" then
					continue
				end
				if station and t.stage ~= station and not (station == "Plate" and t.stage == "Ready") then
					continue
				end
				count += 1
				ticket(b, t)
			end
			if count == 0 then
				b:copy(
					station and "No orders at this station." or "No open tickets. Take an order beside a seated party."
				)
			elseif station ~= "Plate" then
				b:copy("Work beside the station on the ticket. Press Finish when the marker reaches green.")
			end
		end
		if station and (not me.basic or station == "Wash") then
			f:primary(me.basic and "Dining floor" or "All kitchen tickets", function()
				a.go("KDS")
			end, U.navy)
			return labels[station]
		else
			f:actions({
				{
					"Staff room",
					function()
						a.go("Shift")
					end,
				},
				{
					"Table map",
					function()
						a.go("Host")
					end,
					U.gold,
				},
			})
		end
		return me.basic and "Dining floor" or nil
	end
	a.pages.KDS = display
	a.pages.Station = display

	local function refresh()
		a.send("Career", { verb = "Refresh" })
	end
	local joining = false
	local function joinGroup()
		if joining then
			return
		end
		joining = true
		local ok, status = pcall(function()
			return game:GetService("GroupService"):PromptJoinAsync(a.state.settings.groupId)
		end)
		joining = false
		if not ok or not status then
			a.toast("Roblox couldn’t open the group. Try again shortly.", "Error")
		elseif status.Name == "JoinRequestPending" then
			a.toast("The group has your request.")
		elseif status.Name == "Joined" or status.Name == "AlreadyMember" then
			refresh()
		end
	end

	function a.pages.Shift(b, f)
		local me = a.state.me
		local onDuty = me.shift ~= "Guest"
		local title = b:row(98, U.navy)
		U.bookplate(title, b.w, 98)
		local space = b.w - 153
		local status = if me.practice
			then "IN TRAINING"
			elseif onDuty then "ON DUTY"
			elseif me.eligible then "OFF DUTY"
			else "GUEST ACCESS"
		U.fit(U.label(title, 15, 11, space, 18, status, 14, U.gold, U.bold), 11, 14)
		U.fit(U.label(title, 15, 30, space, 34, me.role, 29, U.paper, U.serif), 15, 29)
		U.fit(
			U.label(
				title,
				15,
				65,
				space,
				22,
				me.points .. " points     $" .. me.tips .. " in tips",
				15,
				U.white,
				U.medium
			),
			11,
			15
		)
		if me.practice then
			b:copy("You're in a training session. Finish or leave practice to return to service.")
		elseif me.eligible and me.social and me.social.leaderId and not onDuty then
			b:copy("Leave your dining group before clocking in. You can finish your meal first.")
			b:primary("Table party", function()
				a.go("Social")
			end)
		elseif me.eligible then
			b:primary(onDuty and "Clock out" or "Clock in", function()
				a.send("Shift", { onDuty = not onDuty })
			end, onDuty and U.white or U.gold)
			if me.basic then
				b:copy(
					"Start by seating guests, taking orders and clearing tables. Pass training to cook and deliver dishes."
				)
			elseif me.trained and me.role == "Trainee" then
				b:copy("Training passed. You can now work in the kitchen and carry trays.")
			elseif onDuty then
				b:copy("You can seat parties, take orders, work the kitchen and deliver plates.")
			else
				b:copy("Clock in to work anywhere from the host stand to the kitchen.")
			end
			if onDuty then
				b:actions({
					{
						"Host stand",
						function()
							a.go("Host")
						end,
						U.navy,
					},
					{
						me.basic and "Dining floor" or "Kitchen tickets",
						function()
							a.go("KDS")
						end,
						U.navy,
					},
				})
			end
		elseif a.canApply() then
			b:heading("Staff application")
			b:copy(
				"Start as a Trainee at Atlantic. Learn the dining room on your first shift, then join a training session."
			)
			if me.groupRole == "Member" or me.groupRole == "Customer" then
				b:primary("Apply as Trainee", function()
					a.send("Apply", {}, function()
						if a.route == "Shift" then
							a.redraw(true)
						end
					end)
				end)
				b:copy("You can clock in immediately. Your first shift starts when you’re ready.", 15)
			else
				b:copy(
					"Join the Atlantic group below to apply. If Roblox still shows Guest, wait a moment and tap Check role."
				)
			end
		elseif me.book and me.book.applied then
			b:copy("We have your application. Check your Atlantic group role below to restore shift access.")
		else
			b:copy(
				"Join us for dinner first. A staff application will be available after your party settles the check."
			)
			b:primary("Find a table", a.findTable)
		end
		local progress = me.progress
		if progress then
			b:heading("Working toward " .. progress.target)
			b:copy(
				string.format(
					"%d of %d tasks    /    %d active %s",
					progress.tasks,
					progress.goal,
					progress.days,
					progress.days == 1 and "day" or "days"
				),
				16,
				U.navy,
				U.medium
			)
			b:bar(progress.tasks / math.max(progress.goal, 1))
			if progress.review then
				b:copy(
					progress.review.by
						.. " recommended you for "
						.. progress.review.title
						.. ". Management will review your promotion."
				)
			elseif progress.passed then
				b:copy("You passed training. Your trainer can now recommend you to Management.")
			elseif progress.ready then
				b:copy("Activity goal reached. Join training at the west pier pavilion.")
			else
				b:copy(
					"You can attend early. Less activity may lower your chance of promotion, but you can still be recommended."
				)
			end
		end
		b:heading("Group access")
		b:card("Rank    " .. me.groupRole, "Roblox group " .. a.state.settings.groupId, "Check role", refresh, U.white)
		if me.groupRole == "Guest" then
			b:primary("Join group", joinGroup, U.gold)
		end
		if me.admin then
			b:primary("Management", function()
				a.go("Admin")
			end, U.white)
		end
		local team = {}
		for _, p in a.state.players do
			if p.shift ~= "Guest" then
				table.insert(team, p.name .. "  (" .. p.role .. ")")
			end
		end
		b:heading("On duty now")
		b:copy(#team > 0 and table.concat(team, "\n") or "No one has clocked in yet.")
		if not me.eligible then
			f:primary("Guest book", function()
				a.go("Home")
			end, U.navy)
			return
		end
		f:actions({
			{
				"Guest book",
				function()
					a.go("Home")
				end,
				U.white,
			},
			{
				"Staff training",
				function()
					a.trainingStation = nil
					a.go("Careers")
				end,
				U.navy,
			},
		})
	end
end
