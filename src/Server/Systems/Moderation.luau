local Players = game:GetService("Players")
local Chat = game:GetService("TextChatService")
local Access = require(script.Parent.Access)
local Storage = require(script.Parent.Storage)
local Service = require(script.Parent.Service)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Moderation = {}
local intervals = { announce = 12, ban = 3, tempban = 3, unban = 3, restock = 10, respawn = 3, kick = 2 }
local function resolve(ctx, actor, q)
	local single, matches, exact = {}, {}, {}
	if q == "me" then
		return { actor }
	end
	local many = q == "all" or q == "others" or q == "random"
	if many and not ctx.can(actor, "admin.group") then
		return {}
	end
	for player in ctx.profiles do
		local name = player.Name:lower()
		if many then
			if q == "all" or player ~= actor then
				table.insert(matches, player)
			end
		elseif name == q or tostring(player.UserId) == q then
			return { player }
		elseif name:sub(1, #q) == q then
			table.insert(exact, player)
		elseif name:find(q, 1, true) then
			table.insert(single, player)
		end
	end
	if q == "random" and #matches > 0 then
		return { matches[math.random(#matches)] }
	end
	if many then
		return matches
	end
	if #exact == 1 then
		return exact
	end
	if #exact == 0 and #single == 1 then
		return single
	end
	return {}
end
local function destroyTools(player)
	for _, container in { player.Character, player:FindFirstChildOfClass("Backpack") } do
		for _, child in container:GetChildren() do
			if child:IsA("Tool") then
				child:Destroy()
			end
		end
	end
end

function Moderation.mute(player, p, value)
	p.muted = value
	player:SetAttribute("Muted", value)
	for _, source in Chat:GetDescendants() do
		if source:IsA("TextSource") and source.UserId == p.id then
			if value then
				if source.CanSend then
					source:SetAttribute("AtlanticHeld", true)
					source.CanSend = false
				end
			elseif source:GetAttribute("AtlanticHeld") then
				source:SetAttribute("AtlanticHeld", nil)
				source.CanSend = true
			end
		end
	end
end

local selfSafe = { respawn = true, cleartools = true, unjail = true, unfreeze = true, unmute = true, escort = true }
local function apply(ctx, actor, target, command, reason, expiry)
	local tp, ap = ctx.profiles[target], ctx.profiles[actor]
	if not tp or not ap or not ctx.can(actor, "admin." .. command) then
		return false
	end
	if
		Access.ranks[tp.role] >= Access.ranks[ap.role]
		and (target ~= actor or not selfSafe[command])
		and command ~= "to"
	then
		return false
	end
	if command == "warn" then
		ctx.notice(target, "Staff notice from " .. actor.Name .. " — " .. reason)
	elseif command == "kick" then
		target:Kick(reason)
	elseif command == "ban" or command == "tempban" then
		if not Storage.ban(tp.id, ap.id, expiry, reason) then
			return false
		end
		target:Kick(ctx.banText({ reason = reason, expires = expiry }))
	elseif command == "mute" or command == "unmute" then
		Moderation.mute(target, tp, command == "mute")
		ctx.notice(target, tp.muted and "Staff paused your chat." or "You may chat again.")
	elseif command == "freeze" or command == "unfreeze" then
		tp.frozen = command == "freeze"
		local root = ctx.root(target)
		if root then
			root.Anchored = tp.frozen
		end
		ctx.notice(target, tp.frozen and "Please wait here for staff." or "You're free to move.")
	elseif command == "jail" or command == "unjail" then
		tp.jailed = command == "jail"
		tp.untilTime = tp.jailed and workspace:GetServerTimeNow() + 120 or nil
		if tp.jailed then
			ctx.social.leave(ctx, target)
			Service.leave(ctx, tp)
			Service.Shift(ctx, target, tp, { onDuty = false })
			tp.frozen = false
			local root = ctx.root(target)
			if root then
				root.Anchored = false
			end
		end
		ctx.teleport(target, ctx.markers[tp.jailed and "Jail" or "Exit"].CFrame)
		ctx.notice(
			target,
			tp.jailed and "Take two minutes in the lounge. Try the breathing exercise." or "Welcome back."
		)
	elseif command == "bring" or command == "to" then
		local destination = ctx.root(command == "bring" and actor or target)
		if not destination then
			return false
		end
		ctx.teleport(command == "bring" and target or actor, destination.CFrame * CFrame.new(3, -2, 0))
	elseif command == "respawn" then
		task.spawn(function()
			local ok = pcall(target.LoadCharacterAsync, target)
			if not ok then
				ctx.notice(actor, "Could not respawn " .. target.Name .. ".")
			end
		end)
	elseif command == "cleartools" then
		Service.drop(ctx, tp)
		destroyTools(target)
	elseif command == "escort" then
		tp.escort = workspace:GetServerTimeNow() + 120
		ctx.notice(target, "You have a two-minute staff area escort.")
	else
		return false
	end
	return true
end

function Moderation.run(ctx, actor, p, data)
	local command = data.command
	if type(command) ~= "string" or #command > 24 then
		return false, "Choose a command."
	end
	command = command:lower()
	if not ctx.can(actor, "admin." .. command) then
		return false, "Your rank cannot use this command."
	end
	local now = os.clock()
	if (p.commands[command] or 0) > now then
		return false, "Please wait before using that command again."
	end
	if command ~= "announce" then
		p.commands[command] = now + (intervals[command] or 0.8)
	end
	local value, target = data.value or "", data.target or ""
	if type(value) ~= "string" or type(target) ~= "string" or #target > 32 or #value > 180 then
		return false, "Check the command and its length."
	end
	target = target:lower():match("^%s*@?([%w_%-]+)%s*$") or ""
	if command == "announce" then
		if p.muted or p.announcing or p.jailed then
			return false, "Announcements are unavailable right now."
		end
		local text
		if data.preset ~= nil then
			text = Config.Announcements[data.preset]
			if not text then
				return false, "Choose an announcement."
			end
		else
			if not value:find("%S") then
				return false, "Write a message first."
			end
			p.announcing = true
			local checked, result = pcall(ctx.filter, actor, value, 180)
			p.announcing = nil
			if not checked or not result or not result:find("[^%s#]") then
				return false, "Roblox couldn't filter that message. Try a quick announcement."
			end
			text = result
		end
		if ctx.profiles[actor] ~= p or p.muted or p.jailed or p.room or not ctx.can(actor, "admin.announce") then
			return false, "Check your permissions."
		end
		p.commands.announce = os.clock() + intervals.announce
		ctx.event:FireAllClients("Announcement", text)
		ctx.audit(actor, "announce", text)
		return true, ""
	elseif command == "restock" then
		Service.restock(ctx)
		ctx.audit(actor, "restock", "Kitchen")
		return true, "The kitchen is restocked."
	end
	if target == "" then
		return false, "Enter a username."
	end
	if command == "unban" then
		local id = tonumber(target)
		if not id then
			local ok, num = pcall(Players.GetUserIdFromNameAsync, Players, target)
			if ok then
				id = num
			end
		end
		if
			not id
			or id < 1
			or id % 1 ~= 0
			or id > 9e15
			or not ctx.can(actor, "admin.unban")
			or not Storage.ban(id, p.id, 0, "")
		then
			return false, "Could not clear that ban."
		end
		ctx.audit(actor, command, tostring(id))
		return true, "Ban cleared."
	end
	local targets = resolve(ctx, actor, target)
	if #targets == 0 then
		return false, "Choose a unique player name or user ID."
	end
	local expiry = -1
	if command == "tempban" then
		local minutes, reason = value:match("^%s*(%d+)%s*(.*)$")
		minutes = tonumber(minutes)
		if not minutes or minutes < 1 or minutes > 43200 then
			return false, "Enter 1 to 43200 minutes, then a reason."
		end
		expiry = os.time() + minutes * 60
		value = reason
	end
	local reason = ""
	if command == "warn" or command == "kick" or command == "ban" or command == "tempban" then
		reason = ctx.filter(actor, value, 180)
		if not reason then
			return false, "We couldn't check the reason. Please try again."
		end
		if reason == "" then
			reason = "Please follow restaurant rules and respect other guests."
		end
	end
	local count = 0
	for _, player in targets do
		local ok = apply(ctx, actor, player, command, reason, expiry)
		if ok then
			count += 1
			local details = player.Name .. " (" .. player.UserId .. ")"
			if expiry > 0 then
				details ..= " until " .. os.date("!%Y-%m-%d %H:%M UTC", expiry)
			end
			if reason ~= "" then
				details ..= " — " .. reason
			end
			ctx.audit(actor, command, details)
		end
	end
	if count == 0 then
		return false, "No eligible targets. Check ranks and availability."
	end
	return true, command .. " applied to " .. count .. "."
end

-- Throttle once per message, even on a busy server where delivery is checked
-- separately for each recipient. Retain Roblox's team and whisper rules.
local function attach(ctx, object)
	if object:IsA("TextSource") then
		local player = Players:GetPlayerByUserId(object.UserId)
		local p = ctx.profiles[player]
		if p and p.muted and object.CanSend then
			object:SetAttribute("AtlanticHeld", true)
			object.CanSend = false
		end
	elseif object:IsA("TextChatCommand") and (object.Name == "RBXMuteCommand" or object.Name == "RBXUnmuteCommand") then
		object.PrimaryAlias = object.Name == "RBXMuteCommand" and "/localmute" or "/localunmute"
	elseif object:IsA("TextChannel") and object.Name == "RBXGeneral" then
		object.ShouldDeliverCallback = function(message)
			local source = message.TextSource
			if not source then
				return true
			end
			local player = Players:GetPlayerByUserId(source.UserId)
			local p = ctx.profiles[player]
			if not p or p.muted then
				return false
			end
			if ctx.settings.level == 0 then
				return true
			end
			local id = message.MessageId
			if p.delivery[id] ~= nil then
				return p.delivery[id]
			end
			local allowed = ctx.allow(p, "chat", 7 - ctx.settings.level, 0.7 + ctx.settings.level * 0.35)
			p.delivery[id] = allowed
			task.delay(10, function()
				p.delivery[id] = nil
			end)
			return allowed
		end
	end
end
function Moderation.bind(ctx)
	Chat.DescendantAdded:Connect(function(child)
		attach(ctx, child)
	end)
	for _, child in Chat:GetDescendants() do
		attach(ctx, child)
	end
	for node in Access.nodes do
		local name = node:sub(7)
		if name == "panel" or name == "group" then
			continue
		end
		local command = Instance.new("TextChatCommand")
		command.Name = "Atlantic_" .. name
		command.PrimaryAlias = "/" .. name
		command.SecondaryAlias = ":" .. name
		command.AutocompleteVisible = false
		command.Triggered:Connect(function(source, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player or #text > 240 then
				return
			end
			local rest = text:match("^%S+%s*(.*)$") or ""
			local target, value = rest:match("^(%S*)%s*(.*)$")
			if name == "announce" then
				target, value = "", rest
			end
			local response = ctx.dispatch(player, "Admin", { command = name, target = target, value = value })
			ctx.notice(player, response.message)
		end)
		command.Parent = Chat
	end
end
return Moderation
