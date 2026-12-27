-- Use serialized leaf positions and collision flags. Simulate the callbacks at
-- the end of each tween, including a guest walking into a closing door.
local r = require("@lune/roblox")
local luau = require("@lune/luau")
return function(game)
	local venue = game.Workspace.Atlantic
	local doors, callbacks, guests = {}, {}, {}
	local env = table.clone(r)
	local players = {
		GetPlayers = function()
			return guests
		end,
		PlayerAdded = {
			Connect = function(self, fn)
				self.add = fn
			end,
		},
	}
	local tween = {
		Create = function(_, p, _, goal)
			return {
				Play = function()
					p.CFrame = goal.CFrame
				end,
			}
		end,
	}
	env.game = {
		GetService = function(_, key)
			return if key == "Players" then players else tween
		end,
	}
	env.TweenInfo = {
		new = function(t)
			return { Time = t }
		end,
	}
	local watch
	env.task = {
		spawn = function(fn)
			watch = coroutine.create(fn)
			assert(coroutine.resume(watch))
		end,
		wait = function()
			return coroutine.yield()
		end,
		delay = function(delay, fn)
			callbacks[delay] = fn
		end,
	}
	env.workspace = {
		WaitForChild = function()
			return {
				Doors = {
					GetChildren = function()
						return doors
					end,
				},
				GetDescendants = function()
					return venue:GetDescendants()
				end,
			}
		end,
	}
	for _, door in venue.Doors:GetChildren() do
		local trigger = {
			Connect = function(self, fn)
				self.fire = fn
			end,
		}
		local anchor = {
			CFrame = door.Threshold.CFrame,
			Position = door.Threshold.CFrame.Position,
			Door = { Triggered = trigger, MaxActivationDistance = door.Threshold.Door.MaxActivationDistance },
		}
		table.insert(
			doors,
			{ Name = door.Name, Threshold = anchor, Left = door.Left, Right = door.Right, Parent = venue }
		)
	end
	local runtime =
		luau.load(game.ServerScriptService.World.Runtime.Source, { environment = env, injectGlobals = true })()
	runtime.start()
	local root = {}
	local char = {
		FindFirstChild = function()
			return root
		end,
		FindFirstChildOfClass = function()
			return { Health = 100 }
		end,
	}
	local user = { Character = char }
	guests[1] = user
	local function finish()
		local cb = assert(callbacks[0.64 + 0.05])
		callbacks[0.64 + 0.05] = nil
		cb()
	end
	for _, pair in doors do
		local anchor = pair.Threshold
		local door = anchor.Door
		local pos = anchor.Position
		local leaf = pair.Left["Sliding panel"]
		local start = leaf.CFrame
		root.Position = pos + r.Vector3.new(0, 0, 50)
		door.Triggered.fire(user)
		assert(not next(callbacks))
		local approach = pos + anchor.CFrame.LookVector * 5
		root.Position = approach
		if pair.Name == "Main entrance" then
			assert(coroutine.resume(watch, 0.2))
		else
			door.Triggered.fire(user)
		end
		finish()
		assert(not leaf.CanCollide and (start.Position - leaf.CFrame.Position).Magnitude > 3)
		callbacks[5]()
		root.Position = pos
		finish()
		finish()
		assert(door.ActionText == "Close" and not leaf.CanCollide)
		root.Position = approach
		callbacks[5]()
		finish()
		assert(door.Enabled and door.ActionText == "Open" and leaf.CanCollide and leaf.CFrame == start)
		table.clear(callbacks)
	end
	print("Door travel and obstruction recovery passed for " .. #doors .. " pairs")
end
