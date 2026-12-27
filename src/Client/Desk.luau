local U = require(script.Parent:WaitForChild("HarborUI"))
local commands = {
	{ "warn", "Warn" },
	{ "mute", "Mute" },
	{ "freeze", "Freeze" },
	{ "jail", "Time-out" },
	{ "unmute", "Unmute" },
	{ "unfreeze", "Unfreeze" },
	{ "unjail", "Release" },
	{ "escort", "Escort" },
	{ "bring", "Bring" },
	{ "to", "Go to" },
	{ "respawn", "Respawn" },
	{ "cleartools", "Clear tools" },
	{ "kick", "Kick" },
	{ "tempban", "Temp ban" },
	{ "ban", "Ban" },
	{ "unban", "Unban" },
}

return function(a)
	local function moderate(command, target, value)
		a.send("Admin", { command = command, target = target or "", value = value or "" })
	end

	local function directory(b)
		if a.target ~= "" then
			b:card("Managing " .. a.targetName, "User ID  " .. a.target, "Change", function()
				a.target = ""
				a.redraw(true)
			end)
			b:heading("Reason")
			b:field(a.reason, "Message or reason for removal", function(v)
				a.reason = v
			end)
			if a.state.me.access.tempban then
				b:heading("Temporary ban length in minutes")
				b:field(a.minutes, "1 to 43200", function(v)
					a.minutes = v
				end)
			end
			b:heading("Actions")
			local list = {}
			for _, pair in commands do
				local id = pair[1]
				if not a.state.me.access[id] then
					continue
				end
				local strong = id == "kick" or id == "tempban" or id == "ban"
				table.insert(list, {
					pair[2],
					function()
						local reason = if id == "tempban"
							then a.minutes .. " " .. a.reason
							elseif strong or id == "warn" then a.reason
							else ""
						moderate(id, a.target, reason)
					end,
					strong and U.rose or U.navy,
				})
			end
			b:actions(list, b.w < 460 and 3 or 4)
			return
		end
		b:heading("Find a player")
		local rerender
		b:field(a.filter, "Username or user ID", function(v)
			a.filter = v
			if rerender then
				rerender()
			end
		end)
		local top = b.y
		local rows = U.box(b.frame, 2, top, b.w, 0)
		rerender = function()
			rows:ClearAllChildren()
			local list = U.body(rows, b.w - 4)
			local q = a.filter:lower()
			for _, p in a.state.players do
				if p.name:lower():find(q, 1, true) or tostring(p.id):find(q, 1, true) then
					list:card(p.name, p.role .. (p.shift ~= "Guest" and "   On duty" or ""), "Manage", function()
						a.target = tostring(p.id)
						a.targetName = p.name
						a.reason = ""
						a.redraw(true)
					end)
				end
			end
			if list.y == 0 then
				list:copy("No players match that search.")
			end
			b.y = top + list.y
			rows.Size = U.px(b.w, list.y)
			b.frame.CanvasSize = U.px(0, b.y)
		end
		rerender()
	end

	local function operations(b)
		local access = a.state.me.access
		if access.restock then
			b:heading("Dining room and kitchen")
			b:copy("Refill the pantry, clear used tables and replace spoiled dishes.")
			b:primary("Restock kitchen", function()
				moderate("restock")
			end, U.navy)
		end
		if access.unban then
			b:heading("Lift a ban")
			b:field(a.offline, "Username or user ID", function(v)
				a.offline = v
			end)
			b:primary("Unban player", function()
				moderate("unban", a.offline)
			end, U.white)
		end
	end

	local function move(page)
		return function()
			a.adminPage = page
			a.target = ""
			a.redraw(true)
		end
	end
	local function announcements(b)
		b:field(a.announcement, "Message for this server", function(v)
			a.announcement = v
		end)
		b:primary("Send announcement", function()
			if not a.announcement or not a.announcement:find("%S") then
				a.toast("Write a message first.", "Error")
				return
			end
			a.send("Admin", { command = "announce", value = a.announcement }, function()
				a.announcement = ""
				a.redraw(true)
			end)
		end)
		b:heading("Quick announcements")
		for i, text in a.config.Announcements do
			b:card(text, "Everyone in this server", "Send", function()
				a.send("Admin", { command = "announce", preset = i })
			end, U.blue)
		end
	end
	local function simulations(b)
		b:copy("Private test. Switch between players on one device. Nothing is saved.")
		local function show(name, desc, mode)
			b:card(name, desc, "Start", function()
				a.send("Preview", { verb = "Start", mode = mode })
			end, U.blue)
		end
		show("New player", "Follow the arrows and order dinner.", "First")
		show("Two diners", "Invite the other player to your table.", "Dinner")
		show("Manager and Trainee", "Practice the Worker promotion.", "Training")
		show("Manager and Worker", "Practice the Senior Worker promotion.", "Senior")
		b:copy("In two-player tests you can use any station without walking there.", 15)
	end
	function a.pages.Admin(b, f)
		local me = a.state.me
		local page = a.adminPage
		if page == "Overview" then
			b:primary("Training", function()
				a.trainingStation = nil
				a.go("Careers")
			end)
			if me.access.announce and not a.preview then
				b:primary("Announcements", move("Announcements"), U.blue)
			end
			if me.canPreview then
				b:primary("Test as a player", move("Preview"), U.sea)
			end
			if not a.preview then
				b:actions({
					{ "Players", move("Players"), U.white },
					{ "Server", move("Server"), U.white },
					{ "Audit", move("Audit"), U.white },
				}, 3)
				b:card("Group ranking", a.state.rankSync or "Checking the server…")
			end
			local class = a.state.training
			if class then
				b:copy(
					class.host
						.. " has a "
						.. (class.phase == "Scheduled" and "scheduled" or "live")
						.. " training session."
				)
			end
			return "Management"
		end
		if page == "Players" then
			directory(b)
		elseif page == "Announcements" and me.access.announce then
			announcements(b)
		elseif page == "Preview" and me.canPreview then
			simulations(b)
		elseif page == "Server" then
			operations(b)
		elseif page == "Audit" then
			if #a.state.audit == 0 then
				b:copy("No staff actions yet.")
			end
			for _, line in a.state.audit do
				b:copy(line, 16, U.navy)
				b:row(1, U.hair)
			end
		end
		f:primary("Back to management", move("Overview"), U.white)
		return if page == "Preview" then "Test as a player" else page
	end
end
