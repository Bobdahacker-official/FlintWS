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
	services.GroupService.GetRolesInGroupAsync = function(_, id)
		return { Roles = { { Rank = if id == 85 then 110 else 1 } } }
	end
	local modules = env.script.Parent
	modules.Guard = {
		bind = function(ctx)
			ctx.maxParty = 4
		end,
	}
	modules.Moderation = {
		bind = function(ctx)
			ctx.moderationBound = true
		end,
	}
	modules.Staff = load("Server/Systems/Staff")
	local main = load("Server/Systems/Main")
	local extras = {
		bind = function(ctx)
			ctx.ready = true
		end,
		dress = function(player, p)
			player.dressed = p.shift
		end,
		settings = function(s)
			founder.group = s.groupId
		end,
		refresh = function()
			founder.refreshed = true
		end,
	}
	local ctx = main.start(extras)
	assert(ctx.ready and ctx.moderationBound)
	local send = request.OnServerInvoke
	local profile = send(founder, "Sync", {}).state.me
	assert(profile.owner and profile.admin and profile.setup)
	assert(not send(guest, "Settings", {}).ok)
	local settings =
		{ groupId = 14, minRank = 4, level = 3, open = true, images = { Logo = "128", Emblem = "rbxassetid://111" } }
	assert(send(founder, "Setup", settings).ok)
	assert(founder.group == 14 and ctx.settings.images.Logo == "rbxassetid://128")
	assert(not send(founder, "Setup", settings).ok)
	assert(send(guest, "Sync", {}).state.me.role == "Supervisor")
	assert(not send(guest, "Purchase", { pass = "VIP" }).ok)
	assert(not send(guest, "Preferences", { jar = "Coral" }).ok)
	assert(send(guest, "Preferences", { sound = false }).ok and guest.AtlanticAudio == false)
	players.PlayerRemoving.fire(founder)
	players.PlayerAdded.fire(founder)
	local again = send(founder, "Sync", {}).state.me
	assert(again.owner and again.admin and not again.setup)
	assert(not send(founder, "Sync", {}).ok)
	assert(not send(founder, "Queue", { size = math.huge }).ok)
	require("./careers")(ctx, services, send, user, guest, modules.Staff)
	env.game.shutdown()
	assert(next(ctx.profiles) == nil)
	print("Join, founder setup, rank refresh, preferences, remote cooldown and shutdown passed")
end
