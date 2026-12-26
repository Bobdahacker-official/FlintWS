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
local images =
	{ { "Logo", "House logo" }, { "Menu", "Menu header" }, { "Frame", "Gallery frames" }, { "Emblem", "Staff emblem" } }

return function(a)
	local function settings(b, f)
		local setup = a.route == "Setup"
		if not a.draft then
			a.draft = table.clone(a.state.settings)
			a.draft.images = table.clone(a.state.settings.images)
		end
		local draft = a.draft
		if setup then
			b:heading("Welcome to Atlantic, " .. a.player.Name .. ".")
			b:copy("Set the house rules here. You can change them any time under Admin, or press F2.")
		end
		b:heading("Roblox group ID")
		b:field(draft.groupId, "0 for open shifts", function(v)
			draft.groupId = v
		end)
		b:copy("Use 0 to let everyone clock in. Only founders have admin access without a group.", 15)
		b:heading("Minimum staff rank")
		b:field(draft.minRank, "1 to 255", function(v)
			draft.minRank = v
		end)
		b:heading("New parties")
		b:actions({
			{
				"Open",
				function()
					draft.open = true
					a.redraw()
				end,
				draft.open and U.sea or U.white,
			},
			{
				"Closed",
				function()
					draft.open = false
					a.redraw()
				end,
				draft.open and U.white or U.rose,
			},
		})
		b:heading("Automatic moderation")
		local levels = {}
		for i, label in { "Off", "Light", "Standard", "Strict" } do
			table.insert(levels, {
				label,
				function()
					draft.level = i - 1
					a.redraw()
				end,
				draft.level == i - 1 and U.navy or U.white,
			})
		end
		b:actions(levels, 4)
		b:heading("House artwork")
		b:copy("Paste a Roblox image ID or rbxassetid:// address. Leave the box empty to use the house design.")
		for _, pair in images do
			local key = pair[1]
			b:copy(pair[2], 15, U.navy, U.medium)
			b:field(draft.images[key], "House design", function(v)
				draft.images[key] = v
			end)
		end
		local function save()
			local payload = table.clone(draft)
			payload.groupId = tonumber(draft.groupId)
			payload.minRank = tonumber(draft.minRank)
			if not payload.groupId or not payload.minRank then
				a.toast("Enter a group ID and a rank.", "Error")
				return
			end
			a.send(setup and "Setup" or "Settings", payload, function()
				a.draft = nil
				if setup and a.route == "Setup" then
					a.route = nil
					a.close()
				elseif a.route == "Admin" then
					a.redraw(true)
				end
			end)
		end
		f:actions({
			{
				setup and "Use current settings" or "Discard edits",
				function()
					a.draft = nil
					if setup then
						a.close()
					else
						a.redraw(true)
					end
				end,
				U.white,
			},
			{ "Save settings", save, U.gold },
		})
	end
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
					list:card(p.name, p.role .. "    /    " .. p.shift, "Manage", function()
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
		if access.announce then
			b:heading("Server announcement")
			b:field(a.announcement, "Write a short announcement", function(v)
				a.announcement = v
			end)
			b:primary("Send announcement", function()
				moderate("announce", "", a.announcement)
			end)
		end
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

	a.pages.Setup = settings
	function a.pages.Admin(b, f)
		local tabs = {}
		for _, name in { "Players", "Server", "Audit", "Settings" } do
			if name == "Settings" and not a.state.me.owner then
				continue
			end
			table.insert(tabs, {
				name,
				function()
					a.adminPage = name
					a.redraw(true)
				end,
				a.adminPage == name and U.gold or U.white,
			})
		end
		b:actions(tabs, 4)
		if a.adminPage == "Players" then
			directory(b)
		elseif a.adminPage == "Server" then
			operations(b)
		elseif a.adminPage == "Audit" then
			if #a.state.audit == 0 then
				b:copy("No staff actions yet.")
			end
			for _, line in a.state.audit do
				b:copy(line, 16, U.navy)
				b:row(1, U.hair)
			end
		elseif a.state.me.owner then
			settings(b, f)
			return
		end
		f:primary("Minimize", a.close, U.navy)
	end
end
