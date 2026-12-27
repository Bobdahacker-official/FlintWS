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
	-- A local marker points the way without reserving a table across the room.
	local marker, destination, assigned
	local dismissed, afterDinner = false, false
	local function tableTop(id)
		local restaurant = workspace:FindFirstChild("Atlantic")
		local section = restaurant
			and restaurant:FindFirstChild(if id >= 25 then "Mezzanine" elseif id >= 19 then "Promenade" else "Dining")
		local model = section and section:FindFirstChild("Table " .. id)
		return model and model:FindFirstChild("Linen")
	end
	local function unmark()
		if marker then
			marker:Destroy()
		end
		marker, destination, assigned = nil, nil, nil
	end
	local function mark(id, mine)
		unmark()
		destination, assigned = id, mine
		local top = tableTop(id)
		if not top then
			return
		end
		marker = U.make("BillboardGui", top, {
			Name = "Directions",
			Size = U.px(118, 42),
			StudsOffsetWorldSpace = Vector3.new(0, 5, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
		})
		local sign = U.box(marker, 1, 1, 116, 32, U.navy, 6, U.gold)
		U.label(sign, 3, 0, 110, 32, "Table " .. id, 16, U.paper, U.medium, Enum.TextXAlignment.Center)
		U.box(marker, 55, 30, 8, 8, U.gold).Rotation = 45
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
	function a.diningUpdate(old, me)
		if old and old.book and a.canApply() and old.book.meals == 0 then
			afterDinner = true
		end
		if me.tableId and (not old or old.tableId ~= me.tableId) then
			mark(me.tableId, true)
		elseif destination then
			local desk = a.tableById(destination)
			if
				not desk
				or (assigned and (me.tableId ~= destination or desk.status ~= "Seated"))
				or (not assigned and (desk.status ~= "Available" or a.follower() or not a.state.settings.open))
			then
				unmark()
				return true
			elseif not marker or not marker.Parent then
				mark(destination, assigned)
			end
		end
	end
	function a.findTable()
		local me = a.state.me
		if me.tableId then
			openTable(me.tableId)
			return
		elseif a.follower() then
			a.go("Social")
			return
		elseif not a.state.settings.open or me.queued then
			a.go("Host")
			return
		end
		local character = a.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local target, best = nil, math.huge
		local size = if me.social and me.social.leaderId then #me.social.members else 1
		for _, desk in a.state.tables do
			if desk.status == "Available" and not desk.vip and desk.capacity >= size then
				local top = tableTop(desk.id)
				if top then
					local distance = if root then (top.Position - root.Position).Magnitude else math.abs(desk.id - 15)
					if distance < best then
						target, best = desk.id, distance
					end
				end
			end
		end
		if target then
			mark(target, false)
			a.close()
		else
			a.go("Host")
		end
	end
	function a.greeting(parent, x, w)
		local me = a.state.me
		if me.shift ~= "Guest" or me.practice then
			local line = U.box(parent, x, 69, w, 31, U.blue, 7)
			local summary = me.role .. (me.practice and "    /    In training" or "    /    On duty")
			if me.progress then
				summary ..= "      " .. me.progress.tasks .. " of " .. me.progress.goal .. " tasks"
			end
			U.fit(U.label(line, 10, 0, w - 94, 31, summary, 14, U.paper, U.medium), 11, 14)
			U.button(line, w - 80, 0, 80, 31, "My shift", function()
				a.go("Shift")
			end, U.blue, U.gold)
			return
		end
		local desk = a.tableById(me.tableId)
		if desk and desk.ticket then
			local line = U.box(parent, x, 70, w, 44, U.paper, 7, U.gold)
			local status = if desk.status == "Served"
				then "Dinner is served"
				elseif desk.status == "Ordering" then "Order received"
				else "In the kitchen"
			local group = me.social and me.social.leaderId
			local prompt = if group
				then (if me.social.raised
					then "Table party"
					elseif me.social.deadline or me.social.toast then "Join the toast"
					else "Raise a glass")
				elseif desk.status == "Served" then "View check"
				else "View order"
			U.fit(U.label(line, 11, 0, w - 152, 44, status, 17, U.navy, U.medium), 12, 17)
			U.button(line, w - 136, 1, 135, 42, prompt, function()
				if group and not me.social.raised then
					a.send("Social", { verb = "Toast" }, function()
						if not a.route then
							a.go("Social")
						end
					end)
				elseif group then
					a.go("Social")
				elseif desk.status == "Served" then
					a.tableId, a.tip = desk.id, 0
					a.go("Tip")
				else
					openTable(desk.id)
				end
			end, U.navy, U.gold)
			return
		end
		local heading, detail, action, press
		if destination then
			local id = destination
			heading = (assigned and "Your table   " or "Open table   ") .. id
			detail = if assigned and a.follower()
				then "Join your party by the gold marker."
				elseif assigned then "Order from the menu beside your table."
				else "Walk to the marker, then take the table."
			action, press =
				if assigned and not a.follower() then "Order here" else "Table " .. id, function()
					if assigned and not a.follower() then
						a.tableId = id
						a.go("Menu")
					else
						openTable(id)
					end
				end
		elseif afterDinner and a.canApply() then
			heading, detail = "Thanks for dining with us", "Enjoyed dinner? Try a shift as a Trainee."
			action, press = "Staff application", function()
				a.go("Shift")
			end
		elseif
			not dismissed
			and not me.eligible
			and me.book
			and me.book.meals == 0
			and not me.tableId
			and not me.queued
			and not a.follower()
			and a.state.settings.open
		then
			heading, detail = "Welcome to Atlantic", "We’ll mark a free table. Bring friends along."
			action, press = "Find a table", a.findTable
		else
			return
		end
		local note = U.box(parent, x, 72, w, 126, U.paper, 8, U.gold)
		U.fit(U.label(note, 13, 7, w - 65, 31, heading, 24, U.navy, U.serif), 16, 24)
		U.label(note, 13, 36, w - 25, 33, detail, 15, U.slate)
		U.button(note, w - 43, 2, 41, 41, "×", function()
			dismissed, afterDinner = true, false
			unmark()
			a.redraw()
		end, U.paper, U.navy)
		U.button(note, 10, 73, w / 2 - 14, 43, action, press, U.gold)
		local showParty = me.tableId or me.eligible
		U.button(note, w / 2 + 4, 73, w / 2 - 14, 43, if showParty then "Table party" else "Table map", function()
			a.go(if showParty then "Social" else "Host")
		end)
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
			b:copy("Your party leader will choose a table, place the order and settle the check.")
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
			if a.follower() then
				U.label(
					row,
					b.w - bw,
					top,
					bw,
					44,
					"Ask your leader",
					14,
					U.slate,
					U.medium,
					Enum.TextXAlignment.Center
				)
			elseif sold then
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
		if a.follower() then
			b:copy("Tell your party leader what you’d like. They’ll send one ticket for the table.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return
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
		if a.follower() then
			b:copy("Your party leader will send a single order for everyone at the table.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return
		end
		local desk = current()
		local permitted = desk
			and desk.status == "Seated"
			and not desk.regular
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
		if a.follower() then
			b:copy("Your party leader handles seating, orders and the check.")
			f:primary("Table party", function()
				a.go("Social")
			end)
			return "Table " .. d.id
		end
		if d.status == "Available" and not me.tableId and a.state.settings.open then
			b:copy("Stand beside the table to reserve it for your party.")
			b:primary("Show me the way", function()
				mark(d.id, false)
				a.close()
			end, U.white)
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
		elseif d.status == "Seated" and d.regular and staff and d.request then
			local names = {}
			for _, id in d.request do
				table.insert(names, a.config.ById[id].name)
			end
			b:heading("Requested at this table")
			b:copy(table.concat(names, ", "))
			b:copy("Stand by the table to send this order to the kitchen.", 15)
			table.insert(actions, {
				"Take order",
				function()
					a.send("Order", { tableId = d.id, items = d.request, note = "" }, a.close)
				end,
				U.gold,
			})
		elseif d.status == "Seated" and not d.regular and (staff or own) then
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
			elseif own then
				if me.eligible and not me.basic and not (me.social and me.social.leaderId) then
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
		if own or not staff then
			b:primary("Table party", function()
				a.go("Social")
			end, U.white)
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
