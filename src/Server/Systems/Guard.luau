local Physics = game:GetService("PhysicsService")
local Service = require(script.Parent.Service)
local Guard = {}
local group = "AtlanticGuests"
local function inside(zone, position)
	local pos = zone.CFrame:PointToObjectSpace(position)
	local half = zone.Size / 2
	return math.abs(pos.X) <= half.X and math.abs(pos.Y) <= half.Y and math.abs(pos.Z) <= half.Z
end
local function stand(character)
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if human and human.Sit then
		human.Sit = false
		human:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end
local function isolate(part)
	if part:IsA("BasePart") then
		part.CollisionGroup = group
	end
end
function Guard.character(ctx, player, character)
	local p = ctx.profiles[player]
	if not p or p.character == character then
		return
	end
	p.character = character
	p.lastPos = nil
	character.DescendantAdded:Connect(isolate)
	for _, part in character:GetDescendants() do
		isolate(part)
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local human = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if not root or not human or player.Character ~= character or p ~= ctx.profiles[player] then
		return
	end
	root.Anchored = p.frozen or false
	if p.jailed then
		ctx.teleport(player, ctx.markers.Jail.CFrame)
	end
	human.Died:Connect(function()
		if p.character == character then
			Service.drop(ctx, p)
		end
	end)
	human.Seated:Connect(function(seated, seat)
		p.satAt = seated and workspace:GetServerTimeNow() or nil
		if not seated or not seat then
			return
		end
		local id = seat:GetAttribute("TableId")
		local desk = ctx.tables[id]
		if desk then
			if p.room then
				stand(character)
				ctx.event:FireClient(player, "Prompt", { action = "Table", id = id })
				return
			end
			if desk.vip and not (p.passes.VIP or p.admin) then
				stand(character)
				return
			end
			if
				desk.status == "Available"
				and not p.tableId
				and p.shift == "Guest"
				and not p.jailed
				and not p.practice
			then
				local ok, msg = Service.Seat(ctx, player, p, { userId = p.id, tableId = id })
				ctx.notice(player, msg)
				if ok then
					ctx.changed()
				end
			end
			if p.tableId ~= id then
				stand(character)
			else
				ctx.event:FireClient(player, "Prompt", { action = "Table", id = id })
			end
		end
	end)
	ctx.extras.dress(player, p, ctx.settings)
end
local function move(ctx, player, p, marker, text)
	ctx.teleport(player, ctx.markers[marker].CFrame)
	if os.clock() > (p.nextNotice or 0) then
		p.nextNotice = os.clock() + 4
		ctx.notice(player, text)
	end
end
local function inspect(ctx, player, p, now)
	local root = ctx.root(player)
	if not root then
		return
	end
	local pos = root.Position
	local level = ctx.settings.level
	if p.jailed and now >= p.untilTime then
		p.jailed = false
		move(ctx, player, p, "Exit", "Your time-out has ended. Welcome back.")
		ctx.changed()
		return
	end
	local inLounge = false
	local escorted = (p.escort or 0) > now
	for _, zone in ctx.zones do
		if not inside(zone, pos) then
			continue
		end
		local area = zone:GetAttribute("Zone")
		if area == "Jail" then
			inLounge = true
		elseif p.jailed then
			continue
		elseif area == "VIP" then
			if not p.staff and not p.passes.VIP then
				move(
					ctx,
					player,
					p,
					ctx.markers.VIPExit and "VIPExit" or "Exit",
					"The mezzanine is reserved for VIP guests and staff."
				)
				return
			end
		elseif area == "Office" then
			if not escorted and not p.security and not p.staff then
				move(ctx, player, p, "Exit", "Please ask a manager to escort you to the office.")
				return
			end
		elseif (area == "Kitchen" or area == "Freezer") and not p.staff and not escorted then
			move(
				ctx,
				player,
				p,
				ctx.markers.StaffExit and "StaffExit" or "Exit",
				"For your safety, please wait outside the kitchen."
			)
			return
		end
	end
	if inLounge and not p.jailed then
		move(ctx, player, p, "Exit", "The quiet lounge is reserved for time-outs.")
		return
	end
	if p.jailed and not inLounge then
		move(ctx, player, p, "Jail", "Please stay in the lounge until your break ends.")
		return
	end
	if p.frozen and not root.Anchored then
		root.Anchored = true
	end
	local last = p.lastPos
	if last then
		local dt = math.max(0.1, now - p.movedAt)
		local diff = pos - last
		local horizontal = Vector3.new(diff.X, 0, diff.Z).Magnitude
		local speed = root.AssemblyLinearVelocity.Magnitude
		local human = root.Parent:FindFirstChildOfClass("Humanoid")
		local maxSpeed = math.clamp(human and human.WalkSpeed or 16, 16, 42)
		if level > 0 and (horizontal > (maxSpeed + 10) * dt + (18 - 4 * level) or diff.Y > 44 or speed > 155) then
			ctx.teleport(player, CFrame.new(last - Vector3.new(0, 3, 0)))
			return
		end
		if horizontal > 0.8 then
			p.activity = now
		end
	end
	p.lastPos, p.movedAt = pos, now
	if p.satAt and now - p.satAt > 180 and now - p.activity > 150 then
		stand(player.Character)
		p.satAt = nil
		ctx.notice(player, "We freed your chair while you were away.")
	end
end
local function lounge(ctx, player, p)
	if not p.jailed then
		ctx.notice(player, "The lounge is a quiet place to take a break.")
		return
	end
	if p.breathing then
		return
	end
	p.breathing = true
	task.spawn(function()
		for _, msg in
			{ "Breathe in slowly for four seconds.", "Hold for four seconds.", "Breathe out slowly for four seconds." }
		do
			if not p.jailed or not player.Parent then
				break
			end
			ctx.notice(player, msg)
			task.wait(4)
		end
		p.breathing = nil
		if p.jailed then
			ctx.notice(
				player,
				tostring(math.ceil(math.max(0, p.untilTime - workspace:GetServerTimeNow())))
					.. " seconds left in the lounge."
			)
		end
	end)
end
local function bindPrompt(ctx, prompt)
	local action, id = prompt:GetAttribute("Action"), prompt:GetAttribute("Id")
	if not action or action == "Door" then
		return
	end
	local part = prompt:FindFirstAncestorWhichIsA("BasePart")
	if not part then
		return
	end
	if action == "Training" then
		ctx.trainingSpots[id] = part
	end
	if action == "Tip" then
		ctx.till = part
	end
	if action == "Station" then
		ctx.stations[id] = ctx.stations[id] or {}
		table.insert(ctx.stations[id], part)
	end
	prompt.Triggered:Connect(function(player)
		local p = ctx.profiles[player]
		if not p or not prompt.Enabled or not ctx.near(player, part, prompt.MaxActivationDistance + 3) then
			return
		end
		if not ctx.allow(p, "prompt", 4, 0.5) then
			return
		end
		p.activity = workspace:GetServerTimeNow()
		if action == "Lounge" then
			lounge(ctx, player, p)
			return
		end
		if p.jailed then
			return
		end
		if action == "Admin" and not p.admin then
			ctx.notice(player, "The terminal is for Management and above.")
			return
		end
		if action == "Security" and not p.security then
			ctx.notice(player, "Ask Management to check the cameras.")
			return
		end
		ctx.event:FireClient(player, "Prompt", { action = action, id = id })
	end)
end

function Guard.bind(ctx)
	if not Physics:IsCollisionGroupRegistered(group) then
		Physics:RegisterCollisionGroup(group)
	end
	Physics:CollisionGroupSetCollidable(group, group, false)
	ctx.zones, ctx.markers, ctx.stations, ctx.tops, ctx.seats = {}, {}, {}, {}, {}
	ctx.trainingSpots = {}
	ctx.maxParty = 1
	for _, part in workspace.Atlantic:GetDescendants() do
		if part:IsA("ProximityPrompt") then
			bindPrompt(ctx, part)
		end
		if not part:IsA("BasePart") then
			continue
		end
		local marker = part:GetAttribute("Marker")
		if marker then
			ctx.markers[marker] = part
		end
		if part:GetAttribute("Zone") then
			table.insert(ctx.zones, part)
		end
		local top = part:GetAttribute("TableTop")
		if top then
			ctx.tops[top] = part
		end
		local id = part:GetAttribute("TableId")
		if part:IsA("Seat") and id then
			ctx.seats[id] = ctx.seats[id] or {}
			table.insert(ctx.seats[id], part)
			ctx.tables[id] =
				{ id = id, status = "Available", vip = part:GetAttribute("VIP") == true, capacity = #ctx.seats[id] }
			ctx.maxParty = math.max(ctx.maxParty, #ctx.seats[id])
		end
	end
	ctx.root = function(player)
		local char = player and player.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end
	ctx.near = function(player, part, range)
		local root = ctx.root(player)
		local human = root and root.Parent:FindFirstChildOfClass("Humanoid")
		return human and human.Health > 0 and part and (root.Position - part.Position).Magnitude <= range
	end
	ctx.station = function(player, id)
		for _, part in ctx.stations[id] or {} do
			if ctx.near(player, part, 13) then
				return true
			end
		end
		return false
	end
	ctx.teleport = function(player, cf)
		local root = ctx.root(player)
		if not root or not ctx.profiles[player] then
			return
		end
		local p = ctx.profiles[player]
		stand(player.Character)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = cf + Vector3.new(0, 3, 0)
		p.lastPos, p.movedAt = root.Position, workspace:GetServerTimeNow()
	end
	task.spawn(function()
		while task.wait(0.4) do
			local now = workspace:GetServerTimeNow()
			for player, p in ctx.profiles do
				local ok, err = pcall(inspect, ctx, player, p, now)
				if not ok then
					warn("Atlantic guard", err)
				end
			end
		end
	end)
end
return Guard
