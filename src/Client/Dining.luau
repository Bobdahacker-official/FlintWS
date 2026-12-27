local Arrival = require(script.Parent:WaitForChild("Arrival"))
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
	local guide = Arrival.bind(a, U)
	local skipped, replay, afterDinner = false, false, false
	local hiddenAssignment, nextCheck
	function a.resetArrival(force)
		guide.stop()
		skipped, replay, afterDinner = false, force == true, false
		hiddenAssignment, nextCheck = nil, nil
		if replay and a.state then
			a.diningUpdate(nil, a.state.me)
		end
	end

	function a.follower()
		local me = a.state.me
		return me.social and me.social.leaderId and me.social.leaderId ~= me.id
	end
	function a.canApply()
		local me = a.state.me
		return not me.eligible
			and not me.queued
			and not me.tableId
			and not me.practice
			and me.book
			and me.book.meals > 0
			and not me.book.applied
	end
	local function tutorial(me)
		return not skipped
			and (replay or (not me.preferences.tutorialDone and me.book and me.book.meals == 0 and not me.eligible))
	end
	local function available(me)
		return me.shift == "Guest"
			and not me.queued
			and not me.practice
			and not me.jailed
			and not a.follower()
			and a.state.settings.open
	end
	function a.diningUpdate(old, me)
		local prior = guide.id
		if old and old.book and a.canApply() and old.book.meals == 0 then
			afterDinner = true
		end
		if not me.tableId then
			hiddenAssignment = nil
		end
		if me.tableId then
			local desk = a.tableById(me.tableId)
			if desk and desk.status == "Seated" and me.tableId ~= hiddenAssignment then
				if not guide.assigned or guide.id ~= me.tableId or not guide.top or not guide.top.Parent then
					guide.mark(me.tableId, true)
				end
			else
				guide.stop()
				replay = false
			end
		elseif not available(me) then
			guide.stop()
		else
			local target = guide.id and a.tableById(guide.id)
			if
				guide.id
				and (
					guide.assigned
					or not target
					or target.status ~= "Available"
					or not guide.top
					or not guide.top.Parent
				)
			then
				guide.stop()
			end
			if not guide.id and tutorial(me) then
				local id = guide.nearest()
				if id then
					guide.mark(id, false)
				end
			end
		end
		return guide.id ~= prior
	end
	function a.arrivalTick()
		if not a.state then
			return
		end
		local me = a.state.me
		-- Allow for late-replicating tables or a character respawn.
		if (not guide.top or not guide.top.Parent) and (guide.id or tutorial(me) and available(me)) then
			local now = os.clock()
			if not nextCheck or now >= nextCheck then
				nextCheck = now + 1
				local previous = guide.top
				local changed = a.diningUpdate(nil, me)
				if not a.route and (changed or previous ~= guide.top) then
					a.redraw()
				end
			end
		end
		guide.tick()
	end
	function a.findTable()
		local me = a.state.me
		if me.tableId then
			openTable(me.tableId)
		elseif a.follower() then
			a.go("Social")
		else
			local id = available(me) and guide.nearest()
			if id then
				guide.mark(id, false)
				a.close()
			else
				a.go("Host")
			end
		end
	end
	local function book(id)
		a.send("Seat", { tableId = id, userId = a.state.me.id }, function()
			a.tableId = id
			a.category = "Seafood"
			a.go("Menu")
		end)
	end
	local function dismiss()
		local active = tutorial(a.state.me)
		hiddenAssignment = a.state.me.tableId
		skipped, replay, afterDinner = true, false, false
		guide.stop()
		a.redraw()
		if active and not a.preview then
			a.send("Preferences", { tutorialDone = true })
		end
	end
	function a.greeting(parent, x, w, y)
		y = y or 10
		local me = a.state.me
		local function card(title, detail, label, press, wid, other)
			local bw = wid or 115
			local row = U.box(parent, x, y, w, 66, U.navy, 18)
			local area = w - bw - 34 - (other or 0)
			U.fit(U.label(row, 16, detail and 8 or 10, area, detail and 25 or 46, title, 19, U.white, U.bold), 13, 19)
			if detail then
				U.fit(U.label(row, 16, 33, area, 24, detail, 15, U.paper, U.medium), 12, 15)
			end
			U.button(row, w - bw - 9, 10, bw, 46, label, press, U.gold, U.navy, 13)
			return row
		end
		if me.shift ~= "Guest" or me.practice then
			local tasks = me.progress and (me.progress.tasks .. " of " .. me.progress.goal .. " tasks")
			card(me.practice and "In training" or me.role, tasks or "On duty", "My shift", function()
				a.go(me.practice and "Careers" or "Shift")
			end, 101)
			return
		end
		local desk = a.tableById(me.tableId)
		local ticket = desk and a.ticket(desk.ticket)
		if ticket then
			local served = desk.status == "Served"
			local ready = ticket.stage == "Delivery" or ticket.stage == "Ready"
			local title = if served then "Dinner is served" elseif ready then "On the way" else "Cooking your order"
			local detail = "Table " .. desk.id
			local social = me.social
			if social and social.leaderId and not social.raised and not served then
				card(
					title,
					detail,
					(social.deadline or social.toast) and "Join the toast" or "Raise a glass",
					function()
						a.send("Social", { verb = "Toast" }, function()
							if not a.route then
								a.go("Social")
							end
						end)
					end
				)
			elseif served and not a.follower() then
				card(title, detail, "View check", function()
					a.tableId, a.tip = desk.id, 0
					a.go("Tip")
				end)
			elseif not ready and not served then
				card(title, detail, "Watch chef", function()
					a.watchChef(ticket)
				end)
			else
				card(title, detail, "View table", function()
					openTable(desk.id)
				end)
			end
			return
		end
		if guide.id then
			local id = guide.id
			local title = "Table " .. id
			if not guide.near then
				local detail = if guide.top and id < 25 then "Follow the arrows" else "Follow the marker"
				card(title, detail, tutorial(me) and "Skip tutorial" or "Hide guide", dismiss)
			elseif guide.assigned then
				if a.follower() then
					card(title, "Your host will order", "Browse menu", function()
						a.go("Menu")
					end)
				else
					card(title, "What would you like?", "Menu", function()
						a.tableId = id
						a.go("Menu")
					end, 94)
				end
			else
				local row = card(title, nil, "Book", function()
					book(id)
				end, 90, tutorial(me) and 108 or 0)
				if tutorial(me) then
					local skip = U.button(row, w - 207, 11, 103, 44, "Skip tutorial", dismiss, U.blue, U.white, 11)
					skip.Name = "Skip"
				end
			end
		elseif afterDinner and a.canApply() then
			local row = card("Join the team?", nil, "Staff application", function()
				afterDinner = false
				a.go("Shift")
			end, 137, 43)
			local button = U.button(row, w - 192, 11, 40, 44, "×", function()
				afterDinner = false
				a.redraw()
			end, U.navy, U.paper)
			button.Name = "Dismiss application"
		elseif me.queued then
			card("You're on the list", "We'll call your table.", "View list", function()
				a.go("Host")
			end)
		elseif tutorial(me) and available(me) then
			local row = card("All tables taken", nil, "Wait list", function()
				a.go("Host")
			end, 90, 108)
			U.button(row, w - 207, 11, 103, 44, "Skip tutorial", dismiss, U.blue, U.white, 11)
		end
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
		if a.follower() then
			b:copy("Your host will book and order for everyone.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			if me.tableId then
				b:primary("Table " .. me.tableId, function()
					openTable(me.tableId)
				end)
			end
			return
		end
		local party = me.social and me.social.leaderId
		b:primary("Table party", function()
			a.go("Social")
		end, U.white)
		if not me.tableId and a.state.settings.open then
			if not me.queued and me.shift == "Guest" then
				b:primary("Show an open table", a.findTable)
			end
			if party then
				b:heading("Your party of " .. #me.social.members)
			else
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
			end
			local actions = {
				{
					me.queued and "Update party" or "Join waiting list",
					function()
						a.send("Queue", { size = if party then #me.social.members else a.partySize })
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
		if #a.state.queue > 0 then
			b:heading("Waiting list (" .. #a.state.queue .. ")")
		end
		if #a.state.queue > 0 and me.shift == "Guest" and me.eligible then
			b:primary("Clock in to seat parties", function()
				a.go("Shift")
			end, U.white)
		end
		local selected
		for i, entry in a.state.queue do
			local canAssign = me.shift ~= "Guest" and entry.id ~= a.state.me.id
			local active = canAssign and entry.id == a.party
			if active then
				selected = entry
			end
			local label = if canAssign
				then (active and "Cancel" or "Seat party")
				elseif entry.id == a.state.me.id then "Your party"
				else nil
			b:card(i .. "    " .. entry.name, "Party of " .. entry.size, label, canAssign and function()
				a.party = if active then nil else entry.id
				a.redraw()
			end or nil, active and U.gold or U.navy)
		end
		if not selected then
			a.party = nil
		end
		b:copy(if selected then "Choose an open table for " .. selected.name .. "." else "Green tables are open.")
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
					U.label(line, 0, 0, b.w, 14, "Host stand", 11, U.brass, U.bold, Enum.TextXAlignment.Center)
				end
			end
		end
		f:primary(selected and ("Cancel seating " .. selected.name) or "Done", function()
			if selected then
				a.party = nil
				a.redraw()
			else
				a.close()
			end
		end, U.navy)
	end

	local function placeOrder(desk)
		local sent = a.cart
		a.send("Order", { tableId = desk.id, items = sent, note = a.note }, function()
			if a.cart == sent then
				a.cart = {}
				a.note = ""
			end
			if a.route ~= "Menu" and a.route ~= "Order" then
				return
			end
			if desk.userId == a.state.me.id then
				local currentDesk = a.tableById(desk.id)
				local ticket = currentDesk and a.ticket(currentDesk.ticket)
				a.close()
				if ticket then
					a.watchChef(ticket)
				end
			else
				openTable(desk.id)
			end
		end)
	end

	function pages.Menu(b, f)
		local me = a.state.me
		local desk = if me.shift == "Guest" then a.tableById(me.tableId) else current()
		if me.shift == "Guest" then
			a.tableId = me.tableId
		end
		local categories = { "Seafood", "Steaks", "Starters", "Sides", "Drinks", "Desserts" }
		local cols = b.w < 512 and 3 or 6
		local tab
		local step = b.w / cols
		for i, name in categories do
			local position = (i - 1) % cols
			if position == 0 then
				tab = b:row(43)
			end
			local active = a.category == name
			U.button(tab, position * step, 0, step - 5, 43, name, function()
				a.category = name
				a.redraw(true)
			end, active and U.sea or U.white, active and U.white or U.navy, 13)
		end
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
			local bw = if desk and desk.ticket then 0 elseif b.w < 440 then 78 else 106
			local priceWidth = if b.w < 440 then 40 else 62
			local art = if b.w > 495 then 85 else 0
			local textWidth = b.w - bw - 30 - art
			local nameWidth = textWidth - priceWidth
			local measure = game:GetService("TextService")
				:GetTextSize(detail, 16, U.regular, Vector2.new(textWidth - 3, 1000))
			local height = math.max(77, measure.Y + 48)
			local row = b:row(height, count > 0 and U.mist or U.white, count > 0 and U.sea or U.hair)
			if art > 0 then
				U.cut(row, a.category, 10, (height - 43) / 2, 0.68)
			end
			U.fit(U.label(row, 12 + art, 5, nameWidth, 32, item.name, 19, U.navy, U.bold), 14, 19)
			U.label(
				row,
				12 + art + nameWidth,
				6,
				priceWidth,
				28,
				"$" .. item.price,
				17,
				U.brass,
				U.medium,
				Enum.TextXAlignment.Right
			)
			U.label(row, 12 + art, 35, textWidth, height - 41, detail, 16, U.slate)
			local top = (height - 44) / 2
			if desk and desk.ticket then
				continue
			end
			if a.follower() then
				U.label(
					row,
					b.w - bw - 9,
					top,
					bw,
					44,
					"Ask your host",
					14,
					U.slate,
					U.medium,
					Enum.TextXAlignment.Center
				)
			elseif sold then
				U.label(
					row,
					b.w - bw - 9,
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
				U.button(row, b.w - bw - 9, top, bw, 44, count > 0 and "Add (" .. count .. ")" or "+ Add", function()
					if #a.cart >= 6 then
						a.toast("The kitchen takes up to six dishes per ticket.", "Error")
						return
					end
					table.insert(a.cart, item.id)
					a.redraw()
				end, count > 0 and U.sea or U.gold, nil, 13)
			end
		end
		if a.follower() then
			b:copy("Tell your host what you’d like.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return
		end
		if me.shift == "Guest" then
			if not desk then
				f:primary("Find a table", a.findTable)
			elseif desk.status ~= "Seated" then
				f:primary("View order", function()
					openTable(desk.id)
				end)
			elseif #a.cart > 0 then
				f:actions({
					{
						"Review (" .. #a.cart .. ")",
						function()
							a.go("Order")
						end,
						U.white,
					},
					{
						"Place order  $" .. total(),
						function()
							placeOrder(desk)
						end,
						U.gold,
					},
				})
			else
				local row = f:row(44, U.mist)
				U.label(
					row,
					8,
					0,
					f.w - 16,
					44,
					"Tap + Add to choose a dish.",
					16,
					U.navy,
					U.medium,
					Enum.TextXAlignment.Center
				)
			end
			return desk and "Menu for table " .. desk.id or "Menu"
		end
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
		if a.follower() then
			b:copy("Your host will place the order.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return
		end
		local desk = current()
		local permitted = desk
			and desk.status == "Seated"
			and not desk.regular
			and (desk.userId == a.state.me.id or a.state.me.shift ~= "Guest")
		b:heading(desk and ("Table " .. desk.id) or "Your selections")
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
		b:heading("Kitchen note (optional)")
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
				(if desk.userId == a.state.me.id then "Place order  $" else "Send ticket   $") .. total(),
				function()
					placeOrder(desk)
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
		local own = d.userId == a.state.me.id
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
			b:heading("Order #" .. t.id)
			check(b, t)
		end
		local actions = { {
			"Table map",
			function()
				a.go("Host")
			end,
		} }
		if a.follower() then
			if t and t.stage ~= "Served" and t.stage ~= "Delivery" and t.stage ~= "Ready" then
				b:primary("Watch chef", function()
					a.watchChef(t)
				end)
			end
			b:copy("Your host looks after the order and check.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return "Table " .. d.id
		end
		if d.status == "Available" and not me.tableId and a.state.settings.open then
			b:copy("Book this table when you arrive.")
			b:primary("Show me the way", function()
				guide.mark(d.id, false)
				a.close()
			end, U.white)
			table.insert(actions, {
				"Book",
				function()
					book(d.id)
				end,
				U.gold,
			})
		elseif d.status == "Seated" and d.regular and staff and d.request then
			local names = {}
			for _, id in d.request do
				table.insert(names, a.config.ById[id].name)
			end
			b:heading("Requested at this table")
			b:copy(table.concat(names, ", "))
			b:copy("Take this order beside the table.", 15)
			table.insert(actions, {
				"Take order",
				function()
					a.send("Order", { tableId = d.id, items = d.request, note = "" }, a.close)
				end,
				U.gold,
			})
		elseif d.status == "Seated" and not d.regular and (staff or own) then
			table.insert(actions, {
				if own then "Menu" else "Take order",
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
		elseif t and t.stage == "Delivery" and not me.basic and me.tray == t.id then
			table.insert(actions, {
				"Serve",
				function()
					a.send("Serve", { tableId = d.id }, a.close)
				end,
				U.gold,
			})
		elseif t and t.stage == "Served" and d.regular then
			b:copy("Our regulars pay when they finish eating. Clear the table once they leave.")
		elseif t and t.stage == "Served" and (own or (staff and not me.basic)) then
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
			if staff and not me.basic then
				table.insert(actions, {
					"Kitchen",
					function()
						a.go("KDS")
					end,
					U.gold,
				})
			elseif own and t.stage ~= "Delivery" and t.stage ~= "Ready" then
				table.insert(actions, {
					"Watch chef",
					function()
						a.watchChef(t)
					end,
					U.gold,
				})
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
		if own and not staff and #actions > 1 then
			table.remove(actions, 1)
		end
		f:actions(actions)
		return "Table " .. d.id
	end

	function pages.Tip(b, f)
		local d = current()
		local t = d and a.ticket(d.ticket)
		if a.follower() then
			b:copy("Your party leader will settle the check.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return
		end
		local me = a.state.me
		if not t or t.stage ~= "Served" or d.regular or (d.userId ~= me.id and (me.basic or me.shift == "Guest")) then
			b:heading("Your tips   $" .. a.state.me.tips)
			b:copy("When your food arrives, open the check at your table to thank your server.")
			f:primary("Host stand", function()
				a.go("Host")
			end)
			return
		end
		local tipping = t.server and t.serverId ~= me.id and t.server ~= a.player.Name and d.userId == me.id
		b:heading("Table " .. d.id)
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
