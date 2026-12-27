local U = require(script.Parent:WaitForChild("HarborUI"))
-- Match the builder's rows as seen from the host stand facing the kitchen.
local zones = { { "Dining room", 1, 18, 6 }, { "Terrace", 19, 24, 2 }, { "VIP balcony", 25, 28, 1 } }
local statusColors = {
	Available = U.sea,
	Seated = U.navy,
	Ordering = U.blue,
	Preparing = U.brass,
	Served = U.slate,
	["Needs Cleaning"] = U.rose,
}
local jarColors = { Brass = U.gold, ["Sea glass"] = Color3.fromHex("89CBB6"), Coral = Color3.fromHex("E68D72") }
return function(a)
	local pages = a.pages
	local function total()
		local sum = 0
		for _, id in a.cart do
			sum += a.config.ById[id].price
		end
		return sum
	end
	local function openTable(id)
		a.tableId = id
		a.tip = 0
		a.go("Table")
	end
	local function current()
		return a.tableById(a.tableId or a.state.me.tableId)
	end
	function pages.Host(b, f)
		local me = a.state.me
		local size = 1
		for _, desk in a.state.tables do
			size = math.max(desk.capacity, size)
		end
		if not a.state.settings.open then
			b:copy("We're closed for new parties. Please check back later.", 17, U.rose)
		end
		if not me.tableId and a.state.settings.open then
			b:heading("How many in your party?")
			local choices = {}
			for i = 1, size do
				table.insert(choices, {
					tostring(i),
					function()
						a.partySize = i
						a.redraw()
					end,
					if i == a.partySize then U.gold else U.white,
				})
			end
			b:actions(choices, math.min(size, 6))
			local actions = {
				{
					me.queued and "Update party" or "Join waiting list",
					function()
						a.send("Queue", { size = a.partySize })
					end,
					U.gold,
				},
			}
			if me.queued then
				table.insert(actions, {
					"Leave list",
					function()
						a.send("Queue", { size = 0 })
					end,
				})
			end
			b:actions(actions)
		elseif me.tableId then
			b:primary("My table   " .. me.tableId, function()
				openTable(me.tableId)
			end)
		elseif me.queued then
			b:primary("Leave waiting list", function()
				a.send("Queue", { size = 0 })
			end)
		end
		b:heading("Waiting list  (" .. #a.state.queue .. ")")
		if #a.state.queue == 0 then
			b:copy("No one is waiting. Guests can also walk up to an open table and take a seat.")
		end
		if #a.state.queue > 0 and me.shift == "Guest" and me.eligible then
			b:primary("Clock in to seat parties", function()
				a.go("Shift")
			end, U.white)
		end
		local selected
		for i, entry in a.state.queue do
			local canAssign = me.shift ~= "Guest" and entry.id ~= a.player.UserId
			local active = canAssign and entry.id == a.party
			if active then
				selected = entry
			end
			local label = if canAssign
				then (active and "Cancel" or "Seat party")
				elseif entry.id == a.player.UserId then "Your party"
				else nil
			b:card(i .. "    " .. entry.name, "Party of " .. entry.size, label, canAssign and function()
				a.party = if active then nil else entry.id
				a.redraw()
			end or nil, active and U.gold or U.navy)
		end
		if not selected then
			a.party = nil
		end
		b:copy(
			if selected
				then "Choose an open table for " .. selected.name .. "."
				else "Green tables are open. Select a table to see its check."
		)
		for _, zone in zones do
			local rows = {}
			for _, desk in a.state.tables do
				if desk.id < zone[2] or desk.id > zone[3] then
					continue
				end
				local free = desk.status == "Available"
				local compact = zone[4] == 6 and b.w < 468
				local status = if free then desk.capacity .. " seats" else desk.status
				if compact then
					status = ({
						Available = "Open",
						Seated = "Sat",
						Ordering = "Sent",
						Preparing = "Prep",
						Served = "Served",
						["Needs Cleaning"] = "Clear",
					})[desk.status]
				end
				local color = statusColors[desk.status]
				if selected and free and selected.size > desk.capacity then
					color = U.slate
				end
				table.insert(rows, {
					"T" .. desk.id .. "\n" .. status,
					function()
						if selected then
							if not free or selected.size > desk.capacity then
								a.toast("Choose an open table with enough seats.", "Error")
								return
							end
							a.send("Seat", { tableId = desk.id, userId = selected.id }, function()
								a.party = nil
								a.redraw()
							end)
						else
							openTable(desk.id)
						end
					end,
					color,
				})
			end
			if #rows > 0 then
				b:heading(zone[1])
				local columns = zone[4]
				local gutter = if columns == 6 then 12 else 0
				local gap = if columns == 6 then 4 else 8
				local cell = math.floor((b.w - gutter - gap * (columns - 1)) / columns)
				local row
				for i, entry in rows do
					local col = (i - 1) % columns
					if col == 0 then
						row = b:row(56)
					end
					local x = col * (cell + gap) + (if col >= 3 then gutter else 0)
					U.button(row, x, 0, cell, 56, entry[1], entry[2], entry[3], U.white, 6)
				end
				if columns == 6 then
					local line = b:row(14)
					U.label(line, 0, 0, b.w, 14, "HOST STAND", 11, U.brass, U.bold, Enum.TextXAlignment.Center)
				end
			end
		end
		f:primary(selected and ("Cancel seating " .. selected.name) or "Back to Atlantic", function()
			if selected then
				a.party = nil
				a.redraw()
			else
				a.go("Home")
			end
		end, U.navy)
	end

	function pages.Menu(b, f)
		local desk = current()
		local categories = { "Starters", "Seafood", "Steaks", "Sides", "Drinks", "Desserts" }
		local cols = b.w < 512 and 3 or 6
		local tab
		local step = b.w / cols
		for i, name in categories do
			local position = (i - 1) % cols
			if position == 0 then
				tab = b:row(42)
			end
			local active = a.category == name
			U.button(tab, position * step, 0, step - 2, 41, name, function()
				a.category = name
				a.redraw(true)
			end, active and U.navy or U.paper, active and U.white or U.slate, 3)
			U.box(tab, position * step, 40, step - 2, active and 3 or 1, active and U.gold or U.hair)
		end
		local feature = b:row(71)
		local scale = b.w < 440 and 0.77 or 1
		local course = table.find(categories, a.category)
		local names =
			{ "For the table", "Atlantic seafood", "From the grill", "On the side", "House drinks", "Something sweet" }
		local indent = 110 * scale + 14
		U.cut(feature, a.category, 1, (70 - 64 * scale) / 2, scale)
		U.label(feature, indent, 7, b.w - indent, 16, string.format("COURSE   %02d", course), 12, U.brass, U.bold)
		U.fit(U.label(feature, indent, 24, b.w - indent, 40, names[course], 32, U.navy, U.serif), 16, 32)
		U.box(feature, 0, 69, b.w, 1, U.brass)
		U.box(feature, 0, 72, b.w, 1, U.hair)
		for _, item in a.config.Menu do
			if item.category ~= a.category then
				continue
			end
			local count = 0
			for _, id in a.cart do
				if id == item.id then
					count += 1
				end
			end
			local stock = a.state.stock and a.state.stock[item.id]
			local sold = stock and count >= stock
			local detail = item.description
			if stock and stock <= 5 then
				detail ..= if stock == 0 then "  Awaiting a fresh batch." else "  " .. stock .. " left."
			end
			local bw = if b.w < 440 then 78 else 106
			local priceWidth = if b.w < 440 then 40 else 62
			local textWidth = b.w - bw - 15
			local nameWidth = textWidth - priceWidth
			local measure = game:GetService("TextService")
				:GetTextSize(detail, 16, U.regular, Vector2.new(textWidth - 3, 1000))
			local height = math.max(77, measure.Y + 48)
			local row = b:row(height)
			U.fit(U.label(row, 0, 3, nameWidth, 32, item.name, 24, U.navy, U.serif), 14, 24)
			U.label(
				row,
				nameWidth,
				5,
				priceWidth,
				28,
				"$" .. item.price,
				17,
				U.brass,
				U.medium,
				Enum.TextXAlignment.Right
			)
			U.label(row, 0, 35, textWidth, height - 41, detail, 16, U.slate)
			U.box(row, 0, height - 1, b.w, 1, U.hair)
			local top = (height - 44) / 2
			if sold then
				U.label(
					row,
					b.w - bw,
					top,
					bw,
					44,
					stock == 0 and "Sold out" or "All chosen",
					14,
					U.slate,
					U.medium,
					Enum.TextXAlignment.Center
				)
			else
				U.button(row, b.w - bw, top, bw, 44, count > 0 and "Add (" .. count .. ")" or "+ Add", function()
					if #a.cart >= 6 then
						a.toast("The kitchen takes up to six dishes per ticket.", "Error")
						return
					end
					table.insert(a.cart, item.id)
					a.redraw()
				end, count > 0 and U.sea or U.white)
			end
		end
		b:copy("Tell us about allergies or substitutions on the order pad.", 15)
		f:actions({
			{
				desk and "Table " .. desk.id or "Find a table",
				function()
					if desk then
						openTable(desk.id)
					else
						a.go("Host")
					end
				end,
			},
			{
				"Order pad (" .. #a.cart .. ")   $" .. total(),
				function()
					a.go("Order")
				end,
				U.gold,
			},
		})
	end
	function pages.Order(b, f)
		local desk = current()
		local permitted = desk
			and desk.status == "Seated"
			and (desk.userId == a.player.UserId or a.state.me.shift ~= "Guest")
		b:heading(desk and ("Table " .. desk.id .. "    /    " .. (desk.guest or desk.status)) or "Your selections")
		if #a.cart == 0 then
			b:copy("Pick a dish from the menu to start a ticket.")
		end
		for i, id in a.cart do
			local dish = a.config.ById[id]
			b:card(dish.name, dish.category .. "    $" .. dish.price, "Remove", function()
				table.remove(a.cart, i)
				a.redraw()
			end, U.white)
		end
		b:heading("Kitchen note")
		b:field(a.note, "Allergies or substitutions", function(v)
			a.note = v
		end)
		if not permitted then
			b:copy(
				if a.state.me.eligible
					then "Take a seat to send your order. Clock in to order for another party."
					else "Take a seat to send your order."
			)
			if a.state.me.shift == "Guest" and a.state.me.eligible then
				b:primary("Visit staff room", function()
					a.go("Shift")
				end, U.white)
			end
		end
		local actions = { {
			"Add dishes",
			function()
				a.go("Menu")
			end,
		} }
		if permitted and #a.cart > 0 then
			table.insert(actions, {
				"Send ticket   $" .. total(),
				function()
					local sent = a.cart
					a.send("Order", { tableId = desk.id, items = sent, note = a.note }, function()
						if a.cart == sent then
							a.cart = {}
							a.note = ""
						end
						if a.route == "Order" then
							openTable(desk.id)
						end
					end)
				end,
				U.gold,
			})
		elseif not permitted then
			table.insert(actions, {
				"Tables",
				function()
					a.go("Host")
				end,
				U.gold,
			})
		end
		f:actions(actions)
	end
	local function check(b, t)
		for i, id in t.items do
			local dish = a.config.ById[id]
			local line = b:row(26)
			U.label(line, 0, 0, b.w - 75, 26, i .. "    " .. dish.name, 17, U.navy, U.medium)
			U.label(line, b.w - 75, 0, 75, 26, "$" .. dish.price, 17, U.navy, U.medium, Enum.TextXAlignment.Right)
		end
		if t.note and t.note ~= "" then
			b:copy(t.note)
		end
		b:row(1, U.hair)
		b:heading("Subtotal    $" .. t.total)
	end
	function pages.Table(b, f)
		local d = current()
		if not d then
			b:copy("Stop by the host stand or choose a table.")
			f:primary("Host stand", function()
				a.go("Host")
			end)
			return
		end
		local me = a.state.me
		local own = d.userId == a.player.UserId
		local staff = me.shift ~= "Guest"
		local t = a.ticket(d.ticket)
		b:card(
			d.guest or (d.vip and "VIP balcony" or "Walk-in table"),
			d.capacity .. " seats",
			d.status,
			nil,
			statusColors[d.status]
		)
		if t then
			b:heading("Check #" .. t.id .. "    /    " .. t.stage)
			check(b, t)
		end
		local actions = { {
			"Table map",
			function()
				a.go("Host")
			end,
		} }
		if d.status == "Available" and not me.tableId then
			b:copy("Stand beside the table to reserve it for your party.")
			table.insert(actions, {
				"Take this table",
				function()
					a.send("Seat", { tableId = d.id, userId = a.player.UserId }, function()
						if a.route == "Table" then
							a.go("Menu")
						end
					end)
				end,
				U.gold,
			})
		elseif d.status == "Seated" and (staff or own) then
			table.insert(actions, {
				"Take order",
				function()
					a.go("Menu")
				end,
				U.gold,
			})
		elseif d.status == "Needs Cleaning" and staff then
			table.insert(actions, {
				"Clear table",
				function()
					a.send("Clean", { tableId = d.id }, a.close)
				end,
				U.gold,
			})
		elseif t and t.stage == "Delivery" and me.tray == t.id then
			table.insert(actions, {
				"Serve",
				function()
					a.send("Serve", { tableId = d.id }, a.close)
				end,
				U.gold,
			})
		elseif t and t.stage == "Served" and (own or staff) then
			table.insert(actions, {
				"Settle bill",
				function()
					a.tip = 0
					a.go("Tip")
				end,
				U.gold,
			})
		elseif t and t.stage ~= "Served" then
			if t.carrier then
				b:copy(t.carrier .. " is bringing your order.")
			end
			if staff then
				table.insert(actions, {
					"Kitchen",
					function()
						a.go("KDS")
					end,
					U.gold,
				})
			elseif own then
				if me.eligible then
					b:copy("Waiting on the kitchen? You can clock in to prepare your own order.")
					table.insert(actions, {
						"Staff room",
						function()
							a.go("Shift")
						end,
						U.gold,
					})
				else
					b:copy("We'll bring your order to the table when it's ready.")
				end
			end
		end
		if
			me.eligible
			and not staff
			and (d.status == "Needs Cleaning" or (not own and (d.status == "Seated" or d.status == "Served")))
		then
			table.insert(actions, {
				"Staff room",
				function()
					a.go("Shift")
				end,
				U.gold,
			})
		end
		f:actions(actions)
		return "Table " .. d.id
	end

	function pages.Tip(b, f)
		local d = current()
		local t = d and a.ticket(d.ticket)
		if not t or t.stage ~= "Served" then
			b:heading("Your tips   $" .. a.state.me.tips)
			b:copy("When your food arrives, open the check at your table to thank your server.")
			f:primary("Host stand", function()
				a.go("Host")
			end)
			return
		end
		local tipping = t.server and t.server ~= a.player.Name and d.userId == a.player.UserId
		b:heading("Table " .. d.id .. "   /   Check #" .. t.id)
		check(b, t)
		if tipping then
			local jar = b:row(76, U.navy)
			local color = jarColors[t.jar] or U.gold
			U.box(jar, 21, 20, 40, 44, color, 10)
			U.box(jar, 25, 13, 32, 8, U.paper, 4)
			U.label(jar, 21, 20, 40, 44, "$", 23, U.navy, U.bold, Enum.TextXAlignment.Center)
			U.fit(
				U.label(
					jar,
					79,
					5,
					b.w - 95,
					66,
					"Thank " .. t.server .. "\nTips stay in the game.",
					16,
					U.paper,
					U.medium
				),
				12,
				17
			)
			local choices = {}
			for _, tip in { 0, 5, 10, 20, 50, 100 } do
				table.insert(choices, {
					"$" .. tip,
					function()
						a.tip = tip
						a.redraw()
					end,
					a.tip == tip and U.gold or U.white,
				})
			end
			b:actions(choices, 6)
		else
			b:copy("This check can be closed without a tip.")
		end
		local tip = if tipping then a.tip else 0
		f:primary("Settle check    $" .. (t.total + tip), function()
			a.send("Bill", { tableId = d.id, tip = tip }, function()
				a.tip = 0
				a.tableId = nil
				if a.route == "Tip" then
					a.close()
				end
			end)
		end)
		return "Your check"
	end
end
