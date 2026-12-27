-- Start the production dispatcher and drive connection and shutdown events.
return function(env, services, load)
	local function signal()
		return {
			Connect = function(self, callback)
				self.fire = callback
			end,
		}
	end
	local request
	env.Instance = {
		new = function(class)
			if class == "RemoteFunction" then
				request = { ClassName = class }
				return request
			end
			if class == "RemoteEvent" then
				return {
					FireClient = function(self, _, kind)
						self.last = kind
					end,
				}
			end
			return { ClassName = class }
		end,
	}
	env.task = {
		delay = function(_, callback)
			callback()
		end,
		spawn = function(callback, ...)
			callback(...)
		end,
		wait = function()
			return false
		end,
	}
	local function user(id, name)
		local u = {
			UserId = id,
			Name = name,
			Parent = services.Players,
			CharacterAdded = signal(),
			CharacterRemoving = signal(),
		}
		function u:SetAttribute(k, v)
			self[k] = v
		end
		function u:GetAttribute(k)
			return self[k]
		end
		function u:Kick(reason)
			error(reason)
		end
		return u
	end
	local founder = user(80, "miaplayzzofficial_yt")
	local guest = user(85, "Diner")
	local players = services.Players
	players.PlayerAdded, players.PlayerRemoving = signal(), signal()
	function players:GetPlayers()
		return { founder, guest }
	end
	function env.game:BindToClose(callback)
		self.shutdown = callback
	end
	services.MarketplaceService.PromptGamePassPurchaseFinished = signal()
	services.TextService = {}
	local assignments = {
		[85] = { 932618391, 932402335, 932468405 },
		[86] = { 932468405 },
		[87] = { 932316293 },
		[88] = { 932046319, 932402335 },
		[89] = { 932618391 },
		[90] = {},
		[91] = { 932510357 },
		[92] = { 12884901889 },
		[93] = { 777777 },
	}
	services.GroupService.GetRolesInGroupAsync = function(_, id, groupId)
		assert(groupId == 247504929)
		if id == 94 then
			error("Group lookup unavailable")
		end
		local result = { IsMember = assignments[id] ~= nil, Roles = {} }
		for _, roleId in assignments[id] or {} do
			table.insert(result.Roles, { Id = roleId, Rank = 1, Name = "Role" })
		end
		return result
	end
	local modules = env.script.Parent
	modules.Guard = {
		bind = function(ctx)
			ctx.maxParty = 4
			ctx.tops = {}
		end,
	}
	modules.Moderation = {
		bind = function(ctx)
			ctx.moderationBound = true
		end,
	}
	modules.RankSync = load("Server/Systems/RankSync")
	modules.Social = load("Server/Systems/Social")
	modules.Logbook = load("Server/Systems/Logbook")
	modules.Staff = load("Server/Systems/Staff")
	modules.Preview = load("Server/Systems/Preview")
	local main = load("Server/Systems/Main")
	local extras = {
		bind = function(ctx)
			ctx.ready = true
		end,
		dress = function(player, p)
			player.dressed = p.shift
		end,
		refresh = function()
			founder.refreshed = true
		end,
	}
	local ctx = main.start(extras)
	assert(ctx.ready and ctx.moderationBound)
	local send = request.OnServerInvoke
	local profile = send(founder, "Sync", {}).state.me
	assert(profile.owner and profile.admin and profile.setup == nil)
	for _, action in { "Settings", "Setup" } do
		assert(not send(guest, action, {}).ok)
		assert(not send(founder, action, { groupId = 0, open = false }).ok)
	end
	assert(ctx.settings.groupId == 247504929 and ctx.settings.open and table.isfrozen(ctx.settings))
	assert(send(guest, "Sync", {}).state.me.role == "Management")
	for id, expected in
		{ [90] = "Member", [91] = "Senior Worker", [92] = "Member", [93] = "Member", [94] = "Guest", [95] = "Guest" }
	do
		local trainee = user(id, "visitor" .. id)
		players.PlayerAdded.fire(trainee)
		local bound = ctx.profiles[trainee]
		assert(bound.role == expected and not bound.admin)
		assert(send(trainee, "Shift", { onDuty = true }).ok == (id == 91))
		if id == 91 then
			assignments[id] = { 932618391 }
			local sync = send(trainee, "Career", { verb = "Refresh" })
			assert(sync.ok and sync.state.me.role == "Customer" and sync.state.me.shift == "Guest" and not bound.staff)
		end
		players.PlayerRemoving.fire(trainee)
	end
	assert(not send(guest, "Purchase", { pass = "VIP" }).ok)
	assert(not send(guest, "Preferences", { jar = "Coral" }).ok)
	assert(send(guest, "Preferences", { sound = false }).ok and guest.AtlanticAudio == false)
	assert(profile.preferences.music == true)
	assert(send(founder, "Preferences", { music = false }).ok)
	assert(ctx.profiles[guest].preferences.music and not ctx.profiles[guest].preferences.sound)
	players.PlayerRemoving.fire(founder)
	players.PlayerAdded.fire(founder)
	local again = send(founder, "Sync", {}).state.me
	assert(again.owner and again.admin and not again.setup)
	assert(not send(founder, "Sync", {}).ok)
	assert(not send(founder, "Queue", { size = math.huge }).ok)
	assert(again.preferences.music == false and again.preferences.sound)
	assert(send(founder, "Preferences", { music = true }).state.me.preferences.music)
	local applicant = user(92, "DinerTwo")
	players.PlayerAdded.fire(applicant)
	assert(not send(applicant, "Apply", {}).ok)
	assert(not send(applicant, "Sync", {}).state.rankSync)
	ctx.credit(applicant, {}, false)
	local application = send(applicant, "Apply", { role = "Management" })
	assert(application.ok and application.state.me.role == "Trainee" and application.state.me.basic)
	assert(not send(applicant, "Apply", {}).ok)
	players.PlayerRemoving.fire(applicant)
	players.PlayerAdded.fire(applicant)
	assert(ctx.profiles[applicant].role == "Trainee" and ctx.profiles[applicant].groupRole == "Member")
	assert(send(applicant, "Shift", { onDuty = true }).ok)
	assignments[92] = nil
	local revoked = send(applicant, "Career", { verb = "Refresh" })
	assert(revoked.ok and revoked.state.me.role == "Guest" and revoked.state.me.shift == "Guest")
	players.PlayerRemoving.fire(applicant)
	require("./careers")(ctx, services, send, user, guest)
	require("./preview")(ctx, send, founder, guest, modules.Preview)
	env.game.shutdown()
	assert(next(ctx.profiles) == nil)
	print(
		"Fixed house policy, multi-role membership, duty loss, independent music preferences and session restore passed"
	)
end
