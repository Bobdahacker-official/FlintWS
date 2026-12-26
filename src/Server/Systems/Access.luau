local Players = game:GetService("Players")
local GroupService = game:GetService("GroupService")
local Marketplace = game:GetService("MarketplaceService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Access = {}
local ids = {}
local ranks = { Guest = 0, Trainee = 1, Server = 2, Chef = 3, Supervisor = 4, Manager = 5, Executive = 6, Owner = 7 }
Access.ranks = ranks
-- Named permissions and separate command cooldowns follow the EssentialsX
-- permission model. Paid perks never add moderation permissions.
Access.nodes = {
	["admin.panel"] = "Supervisor",
	["admin.warn"] = "Supervisor",
	["admin.mute"] = "Supervisor",
	["admin.unmute"] = "Supervisor",
	["admin.freeze"] = "Supervisor",
	["admin.unfreeze"] = "Supervisor",
	["admin.jail"] = "Supervisor",
	["admin.unjail"] = "Supervisor",
	["admin.escort"] = "Supervisor",
	["admin.to"] = "Supervisor",
	["admin.bring"] = "Supervisor",
	["admin.restock"] = "Supervisor",
	["admin.cleartools"] = "Supervisor",
	["admin.respawn"] = "Supervisor",
	["admin.kick"] = "Manager",
	["admin.tempban"] = "Manager",
	["admin.announce"] = "Manager",
	["admin.ban"] = "Executive",
	["admin.unban"] = "Executive",
	["admin.group"] = "Executive",
	["admin.settings"] = "Owner",
}
function Access.can(profile, node)
	local required = Access.nodes[node]
	return required ~= nil and profile ~= nil and ranks[profile.role] >= ranks[required]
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
	return ids[player.UserId] == true or table.find(Config.Founders, string.lower(player.Name)) ~= nil
end

function Access.group(player, settings)
	if settings.groupId <= 0 then
		return 0
	end
	local ok, result = pcall(function()
		return GroupService:GetRolesInGroupAsync(player.UserId, settings.groupId)
	end)
	if ok and type(result) == "table" and type(result.Roles) == "table" then
		local rank = 0
		for _, role in result.Roles do
			rank = math.max(rank, role.Rank)
		end
		return rank
	end
	local oldOk, rank = pcall(function()
		return player:GetRankInGroupAsync(settings.groupId)
	end)
	return oldOk and rank or 0
end
function Access.refresh(player, p, settings)
	local role = "Guest"
	local nextPoints = 0
	local eligible = p.owner or settings.groupId == 0 or p.rank >= settings.minRank
	if eligible then
		for _, title in Config.Promotions do
			if title.points > p.points then
				nextPoints = title.points
				break
			end
			if p.shift ~= "Guest" or p.rank > 0 then
				role = title.role
			end
		end
		for _, title in Config.GroupRoles do
			if title.rank > p.rank then
				break
			end
			if ranks[title.role] > ranks[role] then
				role = title.role
			end
		end
	end
	p.nextPoints = nextPoints
	p.role = p.owner and "Owner" or role
	p.eligible = eligible
	p.admin = Access.can(p, "admin.panel")
	p.staff = p.owner or (p.rank >= settings.minRank) or (eligible and p.shift ~= "Guest")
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
				Access.refresh(player, p, ctx.settings)
				ctx.extras.dress(player, p, ctx.settings)
				ctx.notice(player, pass.name .. " is ready.")
				ctx.changed()
			end
		end
	end)
end
return Access
