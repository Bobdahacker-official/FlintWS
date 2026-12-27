local serde = require("@lune/serde")
return function(env, services, load)
	local original, scriptBefore = services.HttpService, env.script
	local key, requests = {}, {}
	local bridge, fail, checked, missing, wrong, repeatRole
	env.script = {
		GetAttribute = function(_, name)
			assert(name == "BridgeUrl")
			return bridge
		end,
	}
	local http = {
		HttpEnabled = true,
		GetSecret = function(_, name)
			assert(name == (bridge and "AtlanticRankBridge" or "AtlanticGroupRoles"))
			if missing then
				error("not configured")
			end
			return key
		end,
		UrlEncode = function(_, s)
			assert(s == "user == 'users/107'")
			return "user%20%3D%3D%20%27users%2F107%27"
		end,
		JSONEncode = function(_, t)
			return serde.encode("json", t)
		end,
		JSONDecode = function(_, s)
			return serde.decode("json", s)
		end,
	}
	services.HttpService = http
	local ranks = load("Server/Systems/RankSync")
	local target = "groups/247504929/roles/932316293"
	local path = "groups/247504929/memberships/84"
	function http:RequestAsync(data)
		table.insert(requests, data)
		if fail then
			return { Success = false, StatusCode = 403 }
		end
		local body
		if data.Method == "GET" then
			body = {
				groupMemberships = {
					{ user = wrong and "users/8" or "users/107", path = path, roles = repeatRole and { target } or {} },
				},
			}
		else
			body = { user = "users/107", roles = { target } }
		end
		return { Success = true, Body = serde.encode("json", body) }
	end
	local function assign()
		return ranks.assign(107, "Worker", function()
			return checked ~= false or #requests == 0
		end)
	end
	missing = true
	assert(ranks.status():find("secret missing") and not select(2, ranks.status()))
	assert(assign() == "in game only" and #requests == 0)
	missing = false
	local studio = services.RunService.IsStudio
	services.RunService.IsStudio = function()
		return true
	end
	assert(ranks.status():find("Studio secret found") and assign() == "in game only" and #requests == 0)
	services.RunService.IsStudio = studio
	assert(ranks.assign(107, "Management", function()
		return true
	end) == "invalid appointment")
	assert(
		ranks.status():find("secret found")
			and ranks.status():find("Open Cloud")
			and assign() == "group updated"
			and #requests == 2
	)
	assert(requests[1].Headers["x-api-key"] == key and requests[1].Url:find("memberships?filter=", 1, true))
	assert(requests[2].Url == "https://apis.roblox.com/cloud/v2/" .. path .. ":assignRole")
	assert(requests[2].Method == "POST" and serde.decode("json", requests[2].Body).role == target)
	requests, repeatRole = {}, true
	assert(assign() == "group updated" and #requests == 1)
	requests, repeatRole, wrong = {}, false, true
	assert(assign() == "membership not confirmed" and #requests == 1)
	requests, wrong, checked = {}, false, false
	assert(assign() == "review changed" and #requests == 1)
	fail, checked = true, true
	assert(assign() == "request declined (403)")
	fail, bridge, requests = false, "https://atlas.example.test/promote", {}
	assert(assign() == "group updated" and #requests == 1)
	assert(
		requests[1].Url == bridge
			and requests[1].Headers["X-Atlantic-Token"] == key
			and not requests[1].Headers["x-api-key"]
	)
	assert(serde.decode("json", requests[1].Body).userId == 107)
	env.script, services.HttpService = scriptBefore, original
	print(
		"Rank sync passed — direct and bridge routes, approval recheck, duplicate roles, missing key and denied access"
	)
end
