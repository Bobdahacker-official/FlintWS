-- Doors remain authoritative. Cosmetic movement and artwork readiness are local to each viewer.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Runtime = {}
local started = false
local images = {}
local motion = TweenInfo.new(0.64, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function bindDoor(pair)
	local anchor = pair.Threshold
	local prompt = anchor.Door
	local leaves = {}
	local width = math.abs(pair.Left:GetAttribute("Travel"))
	for _, wing in { pair.Left, pair.Right } do
		local offset = anchor.CFrame.RightVector * wing:GetAttribute("Travel")
		for _, p in wing:GetChildren() do
			table.insert(leaves, {
				part = p,
				solid = p.CanCollide,
				open = TweenService:Create(p, motion, { CFrame = p.CFrame + offset }),
				close = TweenService:Create(p, motion, { CFrame = p.CFrame }),
			})
		end
	end

	local opened = false
	local moving = false
	local serial = 0
	local function occupied(range)
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local pos = anchor.CFrame:PointToObjectSpace(root.Position)
				if math.abs(pos.X) < width + 1 and math.abs(pos.Y) < 6 and math.abs(pos.Z) < (range or 2.75) then
					return true
				end
			end
		end
		return false
	end

	local function slide(wantOpen)
		if moving or wantOpen == opened or (not wantOpen and occupied()) then
			return
		end
		moving = true
		prompt.Enabled = false
		serial += 1
		local current = serial
		for _, leaf in leaves do
			leaf.part.CanCollide = false
			if wantOpen then
				leaf.open:Play()
			else
				leaf.close:Play()
			end
		end
		task.delay(motion.Time + 0.05, function()
			if not pair.Parent then
				return
			end
			moving = false
			opened = wantOpen
			-- A guest might enter during the close. Reopen before restoring collisions.
			if not opened and occupied() then
				slide(true)
				return
			end
			for _, leaf in leaves do
				leaf.part.CanCollide = leaf.solid and not opened
			end
			prompt.ActionText = opened and "Close" or "Open"
			prompt.Enabled = true
			if opened then
				task.delay(5, function()
					while pair.Parent and current == serial and occupied() do
						task.wait(0.6)
					end
					if pair.Parent and current == serial then
						slide(false)
					end
				end)
			end
		end)
	end

	if pair.Name == "Main entrance" then
		task.spawn(function()
			while pair.Parent and task.wait(0.2) do
				if not opened and not moving and occupied(10) then
					slide(true)
				end
			end
		end)
	end
	prompt.Triggered:Connect(function(player)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local human = char and char:FindFirstChildOfClass("Humanoid")
		if
			root
			and human
			and human.Health > 0
			and (root.Position - anchor.Position).Magnitude <= prompt.MaxActivationDistance + 1
		then
			slide(not opened)
		end
	end)
end

local function decorate(player)
	local gui = player:WaitForChild("PlayerGui", 15)
	if not gui or gui:FindFirstChild("AtlanticScenery") then
		return
	end
	local holder = Instance.new("ScreenGui")
	holder.ResetOnSpawn = false
	holder.Name = "AtlanticScenery"
	script.Parent.Ambient:Clone().Parent = holder
	holder.Parent = gui
end

function Runtime.start()
	if started then
		return
	end
	started = true
	local venue = workspace:WaitForChild("Atlantic")
	for _, p in venue:GetDescendants() do
		if p:GetAttribute("ImageSlot") then
			table.insert(images, p)
		end
	end
	for _, door in venue.Doors:GetChildren() do
		bindDoor(door)
	end
	Players.PlayerAdded:Connect(decorate)
	for _, player in Players:GetPlayers() do
		task.spawn(decorate, player)
	end
end

function Runtime.images(settings)
	for _, label in images do
		local source = settings[label:GetAttribute("ImageSlot")]
		label.Image = if type(source) == "string" and source:match("^rbxassetid://%d+$") then source else ""
	end
end

return Runtime
