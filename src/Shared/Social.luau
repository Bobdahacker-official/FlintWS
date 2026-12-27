-- A private guest list and a rotating series of pocket-sized coastal prints.
return function(a, U)
	local prompting = false
	local function inviteFriends()
		if a.preview then
			a.toast("Use Two diners to practice invitations.")
			return
		end
		if prompting then
			return
		end
		prompting = true
		local ok, shown = pcall(function()
			local service = game:GetService("SocialService")
			if not service:CanSendGameInviteAsync(a.player) then
				return false
			end
			service:PromptGameInvite(a.player)
			return true
		end)
		prompting = false
		if not ok or not shown then
			a.toast("Roblox invitations are unavailable right now. You can still invite guests here.", "Error")
		end
	end
	local function send(verb, id, open)
		a.send("Social", { verb = verb, id = id, open = open }, function()
			if a.route == "Social" then
				a.redraw(verb == "Accept" or verb == "Leave")
			end
		end)
	end
	local function countdown(label, prefix, ends)
		local last
		local function tick(now)
			local left = math.max(0, math.ceil(ends - now))
			if last ~= left then
				label.Text = string.format("%s%d:%02d", prefix, math.floor(left / 60), left % 60)
				last = left
			end
		end
		tick(workspace:GetServerTimeNow())
		table.insert(a.timers, tick)
	end
	local function printCard(parent, key, x, y, collected)
		local sky = if key == "moon" then U.navy elseif key == "light" then U.sea else U.blue
		local frame = U.box(parent, x, y, 88, 70, collected and U.gold or U.hair, 3)
		local view = U.box(frame, 3, 3, 82, 64, collected and sky or U.slate)
		U.box(view, 9, 8, 20, 20, key == "moon" and U.white or U.gold, 10)
		U.box(view, 0, 43, 82, 21, key == "moon" and U.blue or U.navy)
		for i = 0, 3 do
			U.box(view, 7 + i * 3, 46 + 4 * i, 24 - i * 5, 1, U.gold)
			U.box(view, 52 - i * 4, 60 - 3 * i, 13 + i * 2, 1, U.mist)
		end
		if key == "sail" then
			U.box(view, 44, 7, 2, 36, U.gold)
			for line = 1, 12 do
				U.box(view, 47, 8 + line * 2, line * 1.5, 2, U.paper)
				U.box(view, 43 - line, 10 + line * 2, line, 2, U.gold)
			end
			U.box(view, 30, 36, 37, 5, U.paper, 3)
			U.box(view, 33, 40, 31, 3, U.rose, 2)
		elseif key == "light" then
			U.box(view, 36, 39, 42, 6, U.slate, 3)
			U.box(view, 50, 15, 12, 26, U.paper)
			U.box(view, 50, 24, 12, 7, U.rose)
			U.box(view, 48, 11, 16, 6, U.gold)
			U.box(view, 46, 8, 20, 4, U.rose, 2)
			U.box(view, 53, 5, 6, 4, U.gold)
			U.box(view, 54, 34, 4, 7, U.blue, 2)
		else
			for _, star in { { 36, 8 }, { 66, 18 }, { 51, 12 }, { 29, 26 }, { 60, 5 } } do
				U.box(view, star[1], star[2], 2, 2, U.paper)
			end
			for i = 0, 3 do
				U.box(view, 35 + i * 14, 30, 3, 22, U.paper)
				U.box(view, 34 + i * 14, 26, 5, 5, U.gold, 2)
			end
			U.box(view, 32, 35, 50, 5, U.brass)
		end
	end
	local prints =
		{ { "sail", "Harbor regatta" }, { "light", "Lighthouse supper" }, { "moon", "Moonlight on the pier" } }
	local function collection(b, book)
		local cards = book and book.postcards or {}
		local count = 0
		for _, card in prints do
			if cards[card[1]] then
				count += 1
			end
		end
		b:heading("Your postcards    " .. count .. " / " .. #prints)
		for _, card in prints do
			local stamp = cards[card[1]]
			local row = b:row(86, U.white, U.hair)
			if stamp then
				printCard(row, card[1], 8, 8, true)
			else
				local blank = U.box(row, 8, 8, 88, 70, U.paper, 3, U.hair)
				U.label(blank, 4, 8, 80, 54, "Atlantic", 19, U.brass, U.serif, Enum.TextXAlignment.Center)
			end
			U.fit(U.label(row, 108, 8, b.w - 116, 40, card[2], 17, U.navy, U.bold), 13, 17)
			local date = if stamp then os.date("!%d %b %Y", stamp) else "Awaiting a toast"
			U.label(row, 108, 48, b.w - 116, 32, date, 15, stamp and U.sea or U.slate)
		end
	end
	local function party(b, me, s, desk)
		local names = {}
		for _, person in s.members do
			local text = person.name
			if person.id == s.leaderId then
				text ..= "  (leader)"
			end
			if person.raised then
				text ..= "  —  glass raised"
			end
			table.insert(names, text)
		end
		b:heading(desk and ("Table " .. desk.id) or ("Party of " .. #names))
		b:copy(table.concat(names, "\n"))
		local ticket = desk and desk.ticket and a.ticket(desk.ticket)
		if ticket then
			local dishes = {}
			for _, id in ticket.items do
				table.insert(dishes, a.config.ById[id].name)
			end
			b:card("Order #" .. ticket.id, table.concat(dishes, ", "), desk.status, nil, U.sea)
			if not s.toast then
				b:copy(
					"Two guests need to raise a glass at the table within 30 seconds. Each person who joins gets a postcard when you settle up together."
				)
			else
				b:copy("A toast for " .. s.toast .. ". Stay together at the table or till until the check is settled.")
			end
			if s.deadline then
				countdown(b:copy("Join by 0:30", 17, U.brass, U.bold), "Toast closes in ", s.deadline)
			end
			if not s.raised then
				b:primary((s.deadline or s.toast) and "Join the toast" or "Raise a glass", function()
					send("Toast")
				end)
			end
		elseif me.id == s.leaderId then
			b:copy(
				if desk
					then "Gather everyone’s choices and send one order for the table."
					else "Choose a table for the group. Invitations close when you take a seat."
			)
		else
			b:copy("Your leader chooses the table and places one order for everyone.")
		end
		b:primary(me.id == s.leaderId and "End group" or "Leave group", function()
			send("Leave")
		end, U.white)
	end
	local function invitations(b, s)
		for _, person in s.invites do
			b:heading(person.name .. " invited you")
			countdown(b:copy("Invitation expires in 1:00"), "Invitation expires in ", person.expires)
			b:actions({
				{
					"Join group",
					function()
						send("Accept", person.id)
					end,
					U.gold,
				},
				{
					"Decline",
					function()
						send("Decline", person.id)
					end,
					U.white,
				},
			}, 2)
		end
	end
	function a.pages.Social(b, f)
		local me = a.state.me
		local s = me.social
		if not s then
			b:copy("Gather up to four guests for dinner.")
			f:primary("Invite Roblox friends", inviteFriends)
			return
		end
		local desk = me.tableId and a.tableById(me.tableId)
		invitations(b, s)
		if s.leaderId then
			party(b, me, s, desk)
		end
		local event = s.event
		local hero = b:row(94, U.navy)
		printCard(hero, event.key, 12, 12, true)
		U.fit(U.label(hero, 113, 6, b.w - 125, 48, event.title, 24, U.white, U.serif), 16, 24)
		countdown(U.label(hero, 113, 55, b.w - 125, 28, "", 16, U.gold, U.medium), "Ends in ", event.ends)
		b:copy(event.description)
		b:copy(
			"Shared meals  " .. event.meals .. "     Toasts  " .. event.toasts .. "\nNext up  " .. event.nextTitle,
			16,
			U.sea,
			U.medium
		)
		if s.canInvite then
			b:heading("Invite a guest here")
			b:copy("Groups seat up to four. Send an invitation before you sit down.")
			for _, person in s.sent do
				b:card(person.name, "Waiting for a reply", "Cancel", function()
					send("Withdraw", person.id)
				end, U.white)
			end
			for _, person in s.available do
				b:card(person.name, "Free for dinner", "Invite", function()
					send("Invite", person.id)
				end, U.gold)
			end
			if #s.sent + #s.available == 0 then
				b:copy("No guests are free right now. Invite a friend to join you here.")
			end
		elseif not s.leaderId then
			b:copy("When you’re free for dinner, form a group before you choose a table.")
		end
		b:primary("Invite Roblox friends", inviteFriends, U.sea)
		b:primary(s.open and "Pause group invitations" or "Allow group invitations", function()
			send("Invitations", nil, not s.open)
		end, U.white)
		collection(b, me.book)
		if desk then
			f:primary("Table " .. desk.id, function()
				a.tableId = desk.id
				a.go("Table")
			end)
		elseif s.leaderId and me.id ~= s.leaderId then
			f:primary("Browse menu", function()
				a.tableId = nil
				a.go("Menu")
			end)
		elseif s.canInvite and not s.leaderId then
			f:primary("More", function()
				a.go("Home")
			end)
		else
			f:primary("Host stand", function()
				a.go("Host")
			end)
		end
	end
end
