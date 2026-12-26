local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local venue = workspace:WaitForChild("Atlantic")

local function artwork(label)
	local function load()
		local image = label.Image
		label.Visible = false
		if image == "" then
			return
		end
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ label }, function(_, result)
					if label.Parent and label.Image == image and result == Enum.AssetFetchStatus.Success then
						label.Visible = true
					end
				end)
			end)
		end)
	end
	label:GetPropertyChangedSignal("Image"):Connect(load)
	load()
end

local function watch(p)
	local drift = p:GetAttribute("Drift")
	if drift then
		local info = TweenInfo.new(2.1 + drift * 0.39, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
		TweenService:Create(p, info, {
			Transparency = 0.93,
			CFrame = p.CFrame + Vector3.new(drift * 0.51, 0.022, 1.6),
		}):Play()
	elseif p:GetAttribute("ImageSlot") then
		artwork(p)
	end
end

venue.DescendantAdded:Connect(watch)
for _, p in venue:GetDescendants() do
	watch(p)
end

local reef = venue:WaitForChild("Reception"):WaitForChild("Reef")
local Fish = require(game:GetService("ReplicatedStorage"):WaitForChild("Fish"))
local school = {}
local queue = {}
local seen = {}
local function enlist(model)
	if not model:GetAttribute("Swim") or seen[model] then
		return
	end
	seen[model] = true
	task.spawn(function()
		while
			model.Parent
			and (
				#model:GetDescendants() < model:GetAttribute("PartCount")
				or not model.PrimaryPart
				or not model.Tail.PrimaryPart
			)
		do
			task.wait(0.12)
		end
		if not model.Parent then
			return
		end
		table.insert(school, {
			model = model,
			tail = model.Tail,
			lane = model:GetAttribute("Lane"),
			radius = model:GetAttribute("Swim"),
			phase = model:GetAttribute("Phase"),
			speed = model:GetAttribute("Speed"),
			length = model:GetAttribute("Length"),
			nextMove = 0,
		})
		table.insert(queue, model)
	end)
end
reef.ChildAdded:Connect(enlist)
for _, model in reef:GetChildren() do
	enlist(model)
end
-- Serialize editable requests so all instances of a species reuse one skin.
task.spawn(function()
	while reef.Parent do
		local model = table.remove(queue, 1)
		if model and model.Parent then
			pcall(Fish.refine, model)
		end
		task.wait(if model then 0.15 else 1)
	end
end)

-- Spread fallback geometry work across frames. Never update obscured or distant
-- schools at full frequency. Static placements remain visible in Studio.
local cursor = 0
local mobile = game:GetService("UserInputService").TouchEnabled
game:GetService("RunService").Heartbeat:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera or #school == 0 then
		return
	end
	local time = workspace:GetServerTimeNow()
	local remaining = if mobile then 2 else 4
	for _ = 1, #school do
		cursor = cursor % #school + 1
		local f = school[cursor]
		if f.nextMove > time or not f.model.Parent then
			continue
		end
		local distance = (f.lane.Position - camera.CFrame.Position).Magnitude
		if distance > 94 or camera.CFrame:PointToObjectSpace(f.lane.Position).Z > 7 then
			f.nextMove = time + 0.4
			continue
		end
		local fine = not f.model:FindFirstChild("Facets")
		local frequency = if distance > 52 then 6 elseif fine then 26 elseif mobile then 10 else 17
		f.nextMove = time + 1 / frequency
		local pose = Fish.pose(f.lane, f.radius, f.phase, time, f.speed)
		f.model:PivotTo(pose)
		f.tail:PivotTo(pose * CFrame.new(-f.length, 0, 0) * CFrame.Angles(0, 0.37 * math.sin(time * 6.5 + f.phase), 0))
		remaining -= if fine then 0.34 else 1
		if remaining <= 0 then
			break
		end
	end
end)
