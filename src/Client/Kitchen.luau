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
	local function display(b, f)
		local station = if a.route == "Station" then a.station else nil
		if a.state.me.shift == "Guest" then
			b:copy(
				if a.state.me.eligible
					then "Clock in to start cooking and serving."
					else "The kitchen opens to staff ranked Trainee and above."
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
		else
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
		if station then
			f:primary("All kitchen tickets", function()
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
		return nil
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
		U.fit(U.label(title, 15, 30, space, 34, me.groupRole, 29, U.paper, U.serif), 15, 29)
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
		elseif me.eligible then
			b:primary(onDuty and "Clock out" or "Clock in", function()
				a.send("Shift", { onDuty = not onDuty })
			end, onDuty and U.white or U.gold)
			if onDuty then
				b:copy("You can seat parties, take orders, work the kitchen and deliver plates.")
				b:actions({
					{
						"Host stand",
						function()
							a.go("Host")
						end,
						U.navy,
					},
					{
						"Kitchen tickets",
						function()
							a.go("KDS")
						end,
						U.navy,
					},
				})
			else
				b:copy("Clock in to work anywhere from the host stand to the kitchen.")
			end
		else
			b:copy("Shifts open at Trainee rank in the Atlantic Roblox group.")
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
