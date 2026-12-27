local Players = game:GetService("Players")
local GroupService = game:GetService("GroupService")
local Marketplace = game:GetService("MarketplaceService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Access = {}
local ids = {}
local roles, ranks, names = {}, {}, {}
for order, role in Config.GroupRoles do
	roles[role.id] = role.name
	ranks[role.name] = order
end
ranks.Owner = #Config.GroupRoles + 1
Access.ranks = ranks
for _, name in Config.Founders do
	names[string.lower(name)] = true
end
-- Named permissions and separate command cooldowns follow the EssentialsX
-- permission model. Paid perks never add moderation permissions.
Access.nodes = {
	["admin.panel"] = "Management",
	["admin.warn"] = "Management",
	["admin.mute"] = "Management",
	["admin.unmute"] = "Management",
	["admin.freeze"] = "Management",
	["admin.unfreeze"] = "Management",
	["admin.jail"] = "Management",
	["admin.unjail"] = "Management",
	["admin.escort"] = "Management",
	["admin.to"] = "Management",
	["admin.bring"] = "Management",
	["admin.restock"] = "Management",
	["admin.cleartools"] = "Management",
	["admin.respawn"] = "Management",
	["admin.kick"] = "Top Management",
	["admin.tempban"] = "Top Management",
	["admin.announce"] = "Top Management",
	["admin.ban"] = "Top Management",
	["admin.unban"] = "Top Management",
	["admin.group"] = "Top Management",
}
function Access.can(profile, node)
	local required = Access.nodes[node]
	return required ~= nil and profile ~= nil and (ranks[profile.role] or 0) >= ranks[required]
end
function Access.resolve(onResolved)
	for _, name in Config.Founders do
		local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, name)
		if ok then
			ids[id] = true
			if onResolved then
				onResolved(id)
			end
		end
	end
end
function Access.owner(player)
	return ids[player.UserId] == true or names[string.lower(player.Name)] == true
end

-- GetRolesInGroupAsync can omit the base membership role. Match only IDs
-- belonging to this group, even when the same legacy rank appears repeatedly.
local guestId, memberId = Config.GroupRoles[1].id, Config.GroupRoles[2].id
function Access.group(player)
	local ok, result = pcall(function()
		return GroupService:GetRolesInGroupAsync(player.UserId, Config.Defaults.groupId)
	end)
	if not ok or type(result) ~= "table" or type(result.IsMember) ~= "boolean" then
		return guestId, false
	end
	if not result.IsMember then
		return guestId, true
	end
	if type(result.Roles) ~= "table" then
		return guestId, false
	end
	local best = memberId
	for _, entry in result.Roles do
		if type(entry) == "table" then
			local role = roles[entry.Id]
			if role and ranks[role] > ranks[roles[best]] then
				best = entry.Id
			end
		end
	end
	return best, true
end

function Access.refresh(player, p)
	p.groupRole = roles[p.roleId] or "Guest"
	p.role = if p.owner then "Owner" else p.groupRole
	local book = p.book
	if book and book.baseRoleId == p.roleId and p.groupRole ~= "Guest" then
		local rank = ranks[book.localRole]
		if rank and rank > ranks[p.role] and rank <= ranks["Senior Worker"] then
			p.role = book.localRole
		end
	end
	p.trained = ranks[p.role] >= ranks.Worker or (p.role == "Trainee" and book ~= nil and book.trained == true)
	p.basic = p.role == "Trainee" and not p.trained
	player:SetAttribute("Trained", p.trained)
	p.eligible = ranks[p.role] >= ranks.Trainee
	if p.shift ~= "Guest" then
		p.shift = if p.eligible then p.role else "Guest"
	end
	player:SetAttribute("GroupRoleId", p.roleId)
	player:SetAttribute("GroupRole", p.groupRole)
	p.admin = Access.can(p, "admin.panel")
	p.staff = p.admin or p.shift ~= "Guest"
	p.security = p.admin or p.passes.Security == true
	p.access = {}
	for node in Access.nodes do
		p.access[node:sub(7)] = Access.can(p, node)
	end
	player:SetAttribute("Role", p.role)
	player:SetAttribute("Shift", p.shift)
	player:SetAttribute("VIP", p.passes.VIP == true)
	player:SetAttribute("Muted", p.muted == true)
	player:SetAttribute("Security", p.security)
end

function Access.collect(player, p)
	for name, pass in Config.Passes do
		if pass.id > 0 then
			local ok, owns = pcall(Marketplace.UserOwnsGamePassAsync, Marketplace, player.UserId, pass.id)
			if ok and owns then
				p.passes[name] = true
			end
		end
	end
end
function Access.purchase(player, p, data)
	local pass = Config.Passes[data.pass]
	if not pass or pass.id <= 0 then
		return false, "This pass is off sale."
	end
	if p.passes[data.pass] then
		return false, "You already own this pass."
	end
	local ok = pcall(Marketplace.PromptGamePassPurchase, Marketplace, player, pass.id)
	if not ok then
		return false, "The store is busy. Please try again shortly."
	end
	return true, ""
end
function Access.bind(ctx)
	Marketplace.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		local p = ctx.profiles[player]
		if not bought or not p or id <= 0 then
			return
		end
		for name, pass in Config.Passes do
			if id == pass.id then
				p.passes[name] = true
				Access.refresh(player, p)
				ctx.extras.dress(player, p, ctx.settings)
				ctx.notice(player, pass.name .. " is ready.")
				ctx.changed()
			end
		end
	end)
end
return Access
