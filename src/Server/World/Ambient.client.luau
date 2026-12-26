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
-- Pivot the whole school locally, avoiding replicated position changes to static scenery.
local function swim(fish)
	local distance = fish:GetAttribute("Swim")
	if not distance then
		return
	end
	for _, name in { "Body", "Fin", "Eye" } do
		fish:WaitForChild(name)
	end
	local cf = fish:GetPivot()
	local elapsed = 0
	local duration = 3.8 + math.abs(distance) * 0.41
	while fish.Parent do
		local camera = workspace.CurrentCamera
		if camera and (camera.CFrame.Position - cf.Position).Magnitude < 92 then
			elapsed += task.wait(1 / 30)
			local t = elapsed * math.pi / duration
			local dx = distance * (0.5 - 0.5 * math.cos(t))
			local heading = if math.sin(t) < 0 then math.pi else 0
			fish:PivotTo((cf + Vector3.new(dx, 0.35 * math.sin(t * 2), 0)) * CFrame.Angles(0, heading, 0))
		else
			task.wait(1)
		end
	end
end

reef.ChildAdded:Connect(function(child)
	task.spawn(swim, child)
end)
for _, child in reef:GetChildren() do
	task.spawn(swim, child)
end
