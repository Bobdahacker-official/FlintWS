-- Credentials stay in the experience secrets store. The optional bridge gets
-- its own restricted token and never receives the direct Open Cloud key.
local http = game:GetService("HttpService")
local run = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local group = "groups/" .. Config.Defaults.groupId
local base = "https://apis.roblox.com/cloud/v2/"
local roles = {}
for _, role in Config.GroupRoles do
	if role.name == "Worker" or role.name == "Senior Worker" then
		roles[role.name] = group .. "/roles/" .. role.id
	end
end
local RankSync = {}
local function credentials(checkOnly)
	if (run:IsStudio() and not checkOnly) or not http.HttpEnabled then
		return nil
	end
	local url = script:GetAttribute("BridgeUrl")
	if url ~= nil and (type(url) ~= "string" or not url:match("^https://[%w%-%.]+/promote$")) then
		return nil
	end
	local ok, key = pcall(function()
		return http:GetSecret(if url then "AtlanticRankBridge" else "AtlanticGroupRoles")
	end)
	if ok and key then
		return key, url
	end
	return nil
end

function RankSync.status()
	if not http.HttpEnabled then
		return "HTTP requests are off. Secret check unavailable."
	end
	local key, url = credentials(true)
	local bridge = script:GetAttribute("BridgeUrl")
	if bridge and (type(bridge) ~= "string" or not bridge:match("^https://[%w%-%.]+/promote$")) then
		return "Bridge address is invalid. Check BridgeUrl."
	end
	local name = bridge and "AtlanticRankBridge" or "AtlanticGroupRoles"
	if run:IsStudio() then
		return (if key then "Studio secret found" else "No Studio secret found")
			.. " for "
			.. name
			.. ". Live sync is off in Studio."
	end
	if not key then
		return name .. " secret missing. In-game ranks only."
	end
	return name .. " secret found. " .. (url and "Bridge enabled." or "Open Cloud enabled."), true
end

local function send(options, stillApproved)
	for attempt = 1, 3 do
		if not stillApproved() then
			return nil, "review changed"
		end
		local ok, response = pcall(http.RequestAsync, http, options)
		if ok then
			if response.Success then
				return http:JSONDecode(response.Body)
			end
			if response.StatusCode ~= 429 and response.StatusCode < 500 then
				return nil, "request declined (" .. response.StatusCode .. ")"
			end
		end
		if attempt < 3 then
			task.wait(2 ^ attempt)
		end
	end
	return nil, "group service unavailable"
end
local function has(row, user, target)
	return row
		and row.user == user
		and (row.role == target or (type(row.roles) == "table" and table.find(row.roles, target) ~= nil))
end
local function assign(userId, title, stillApproved)
	local target = roles[title]
	if not target or userId <= 0 or userId % 1 ~= 0 then
		return "invalid appointment"
	end
	local key, url = credentials()
	if not key then
		return "in game only"
	end
	local user = "users/" .. userId
	if url then
		local receipt, err = send({
			Method = "POST",
			Url = url,
			Headers = { ["X-Atlantic-Token"] = key, ["Content-Type"] = "application/json" },
			Body = http:JSONEncode({ userId = userId, title = title }),
		}, stillApproved)
		return err or (if has(receipt, user, target) then "group updated" else "assignment not confirmed")
	end
	local response, err = send({
		Method = "GET",
		Url = base .. group .. "/memberships?filter=" .. http:UrlEncode("user == '" .. user .. "'"),
		Headers = { ["x-api-key"] = key },
	}, stillApproved)
	if err then
		return err
	end
	local members = response.groupMemberships
	local row = members and members[1]
	if
		not row
		or members[2]
		or row.user ~= user
		or type(row.path) ~= "string"
		or not row.path:match("^" .. group .. "/memberships/[%w_%-]+$")
	then
		return "membership not confirmed"
	end
	if has(row, user, target) then
		return "group updated"
	end
	local receipt, failure = send({
		Method = "POST",
		Url = base .. row.path .. ":assignRole",
		Headers = { ["x-api-key"] = key, ["Content-Type"] = "application/json" },
		Body = http:JSONEncode({ role = target }),
	}, stillApproved)
	if failure then
		return failure
	end
	return if has(receipt, user, target) then "group updated" else "assignment not confirmed"
end

function RankSync.assign(...)
	local ok, result = pcall(assign, ...)
	return if ok then result else "group service unavailable"
end
return RankSync
