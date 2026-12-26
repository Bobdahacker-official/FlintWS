-- Per-player lease and append-only moderation journal. Store failures in live
-- servers never replace an existing profile with a new, empty profile.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local studio = game:GetService("RunService"):IsStudio()
local Storage = {}
local job = HttpService:GenerateGUID(false)
local stores, memory = {}, {}
local fallback = false
local founderStore = "AtlanticRestaurant_FounderSetup_v1"
local leaseSeconds = 180
local function request(name, key, update)
	local failure
	for attempt = 1, 3 do
		if fallback then
			local path = name .. "/" .. key
			local value = memory[path]
			if update then
				value = update(value)
				if value ~= nil then
					memory[path] = value
				end
			end
			return true, value
		end
		local ok, value = pcall(function()
			local path = name == "FounderSetup" and founderStore or "AtlanticRestaurant_" .. name .. "_v1"
			local store = stores[name] or DataStoreService:GetDataStore(path)
			stores[name] = store
			if update then
				return store:UpdateAsync(key, update)
			end
			return store:GetAsync(key)
		end)
		if ok then
			return true, value
		end
		failure = tostring(value)
		local err = string.lower(failure)
		if studio and (err:find("studio") or err:find("publish") or err:find("403") or err:find("api services")) then
			fallback = true
			warn("Atlantic Restaurant is using local Studio storage.")
			return request(name, key, update)
		end
		if attempt < 3 then
			task.wait(0.35 * 2 ^ (attempt - 1) + math.random() / 4)
		end
	end
	warn("Atlantic Restaurant storage", name, failure)
	return false, nil
end

-- Record the first admission atomically, including disconnects during setup.
function Storage.firstVisit(userId)
	local token = HttpService:GenerateGUID(false)
	local ok, value = request("FounderSetup", tostring(userId), function(old)
		if type(old) == "table" and old.token == token then
			return old
		end
		if old then
			return nil
		end
		return { joined = os.time(), job = job, token = token }
	end)
	return ok and value ~= nil
end

function Storage.loadSettings()
	return request("Settings", "restaurant")
end

function Storage.saveSettings(settings, version)
	local ok, updated = request("Settings", "restaurant", function(old)
		if (old and old.version or 0) ~= version then
			return nil
		end
		return { settings = settings, version = version + 1 }
	end)
	return ok and updated ~= nil
end

function Storage.open(userId)
	local token = HttpService:GenerateGUID(false)
	local ok, record = request("Profiles", tostring(userId), function(old)
		local now = os.time()
		if old and old.token and old.token ~= token and old.expires > now then
			return nil
		end
		return { token = token, expires = now + leaseSeconds, data = old and old.data or {} }
	end)
	if not ok or not record then
		return nil
	end
	return { token = token, expires = record.expires, data = record.data, writing = false }
end

function Storage.save(profile, release)
	local lock = profile.session
	if not lock or lock.released then
		return true
	end
	while lock.writing do
		if not release then
			return false
		end
		task.wait(0.1)
	end
	if lock.released then
		return true
	end
	lock.writing = true
	local data = {
		points = profile.points,
		tips = profile.tips,
		preferences = table.clone(profile.preferences),
		career = profile.career and {
			applied = profile.career.applied,
			grade = profile.career.grade,
			certified = table.clone(profile.career.certified),
			counts = table.clone(profile.career.counts),
		},
		updated = os.time(),
	}
	local ok, result = request("Profiles", tostring(profile.id), function(old)
		if not old or old.token ~= lock.token then
			return nil
		end
		if release then
			return { data = data }
		end
		return { token = lock.token, expires = os.time() + leaseSeconds, data = data }
	end)
	lock.writing = false
	if ok and result then
		lock.expires = result.expires
		lock.released = release
		return true
	end
	if ok then
		lock.expires = 0
	end
	return false
end

function Storage.ban(userId, actor, expires, reason)
	local ok = request("Bans", tostring(userId), function()
		return { by = actor, at = os.time(), expires = expires, reason = reason }
	end)
	return ok
end

function Storage.checkBan(userId)
	local ok, record = request("Bans", tostring(userId))
	if ok and record and (record.expires == -1 or record.expires > os.time()) then
		return true, record
	end
	return ok, nil
end

local page, entries, writes = 1, {}, 0
local sending = false
function Storage.log(line)
	table.insert(entries, line)
end

-- A stable key per server and page makes retrying the same batch idempotent.
function Storage.flush()
	if sending or #entries == writes then
		return
	end
	sending = true
	repeat
		local count = math.min(#entries, 100)
		local batch = table.move(entries, 1, count, 1, {})
		local ok = request("Audit", job .. "_" .. tostring(page), function()
			return batch
		end)
		if not ok then
			break
		end
		if count < 100 then
			writes = count
			break
		end
		entries = table.move(entries, 101, #entries, 1, {})
		page += 1
		writes = 0
	until #entries == 0
	sending = false
end

function Storage.shutdown()
	while sending do
		task.wait(0.1)
	end
	Storage.flush()
end
return Storage
