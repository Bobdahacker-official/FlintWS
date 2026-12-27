local TweenService = game:GetService("TweenService")
local ware = require(script.Serviceware)
local config = require(game:GetService("ReplicatedStorage").Shared.Config)
local venue = require(script.Parent.World.Runtime)
local Extras = { carry = ware.carry }
local tops, context, piano = {}, nil, nil
local counter
local gestures = { Wave = true, Cheer = true, Dance = true, Dance2 = true, Dance3 = true, Laugh = true, Point = true }
local busy = setmetatable({}, { __mode = "k" })
local lastSong = -math.huge
local resumeAt = 0

function Extras.bind(ctx)
	context = ctx
	for _, part in workspace.Atlantic:GetDescendants() do
		local id = part:GetAttribute("TableTop")
		if id then
			tops[id] = part
		end
		if part:GetAttribute("Counter") then
			counter = part
		end
		if part:GetAttribute("Jukebox") then
			piano = part
		end
	end
	Extras.settings(ctx.settings)
end
local helpers = {}
local function animate(body)
	local motion = {}
	for _, joint in body:GetDescendants() do
		if not joint:IsA("Motor6D") then
			continue
		end
		local pose = joint:GetAttribute("Travel")
		if pose then
			local timing =
				TweenInfo.new(joint:GetAttribute("Period"), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			local tween = TweenService:Create(joint, timing, { C0 = pose })
			tween:Play()
			table.insert(motion, tween)
		end
	end
	body.Destroying:Once(function()
		for _, tween in motion do
			tween:Cancel()
		end
	end)
end
function Extras.cloneChef(station, item)
	local top = context.stations[station][1]
	local model = ware.crew(top, station, item)
	-- A private preview can reuse the live cook without searching the restaurant.
	local location = Instance.new("ObjectValue")
	location.Name = "Worktop"
	location.Value = top
	location.Parent = model
	return model
end
local function cookingItem(ticket)
	for _, item in ticket.items do
		if config.ById[item].station == ticket.stage then
			return item
		end
	end
	return ticket.items[1]
end
local function kitchenStaff()
	-- Share one cook per station. A human taking the ticket releases the rig.
	local active = {}
	for _, t in context.tickets do
		local stations = context.stations[t.stage]
		local desk = context.tables[t.tableId]
		if stations and desk and not t.started and (not desk.regular or not context.kitchenCovered or t.assisted) then
			local top = stations[1]
			if not active[top] or t.id < active[top].id then
				active[top] = t
			end
		end
	end
	for top, ticket in active do
		local item = cookingItem(ticket)
		if not helpers[top] or helpers[top]:GetAttribute("Dish") ~= item then
			helpers[top] = ware.person(top, "Remy", ticket.stage, item)
			animate(helpers[top])
		end
	end
	for top, helper in helpers do
		if not active[top] then
			helper:Destroy()
			helpers[top] = nil
		end
	end
end
function Extras.refresh()
	kitchenStaff()
	if counter then
		ware.display(counter, context.tickets)
	end
end
function Extras.plate(id, items)
	if tops[id] then
		ware.plate(tops[id], items)
	end
end
function Extras.regular(id, name)
	for _, seat in context.seats[id] do
		seat.Disabled = name ~= nil
	end
	ware.person(tops[id], name)
end
function Extras.runner(id)
	local server = ware.person(tops[id], "Jules")
	animate(server)
	game:GetService("Debris"):AddItem(server, 5)
end
function Extras.clear(id)
	Extras.plate(id, nil)
end

local function remove(parent, name)
	local part = parent:FindFirstChild(name)
	if part then
		part:Destroy()
	end
end
function Extras.dress(player, profile, settings)
	local vip = profile.passes.VIP == true
	player:SetAttribute("AtlanticVIP", vip)
	player:SetAttribute("AtlanticAudio", profile.preferences.sound ~= false)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local title = if profile.role == "Guest" then "" else profile.role
	if profile.shift ~= "Guest" then
		title ..= if profile.basic
			then "   /   Learning"
			elseif profile.role == "Trainee" then "   /   Trained"
			else "   /   On duty"
	end
	if vip then
		title = if title == "" then "VIP" else "VIP   /   " .. title
	end
	local logo = if profile.staff then settings.images.Emblem else ""
	local key = title .. "|" .. logo
	if head:GetAttribute("HouseTitle") == key then
		return
	end
	head:SetAttribute("HouseTitle", key)
	remove(head, "House badge")
	if title == "" then
		return
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "House badge"
	tag.MaxDistance = 40
	tag.Size = UDim2.fromOffset(math.clamp(#title * 8 + 36, 116, 220), 23)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 2.65, 0)
	local text = Instance.new("TextLabel")
	text.BackgroundColor3 = Color3.fromRGB(13, 38, 56)
	text.BackgroundTransparency = 0.12
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	local bounds = Instance.new("UITextSizeConstraint")
	bounds.MinTextSize = 9
	bounds.MaxTextSize = 12
	bounds.Parent = text
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, logo ~= "" and 26 or 7)
	padding.PaddingRight = UDim.new(0, 7)
	padding.Parent = text
	text.TextColor3 = Color3.fromRGB(252, 219, 143)
	text.Text = string.upper(title)
	text.Parent = tag
	Instance.new("UICorner", text).CornerRadius = UDim.new(0.5, 0)
	if logo ~= "" then
		local mark = Instance.new("ImageLabel")
		mark.Size = UDim2.fromOffset(16, 16)
		mark.Position = UDim2.fromOffset(6, 3)
		mark.ZIndex = 2
		mark.BackgroundTransparency = 1
		mark.Image = logo
		mark.Parent = tag
	end
	tag.Parent = head
end
function Extras.settings(settings)
	venue.images(settings.images)
	for player, p in context.profiles do
		Extras.dress(player, p, settings)
	end
end

local function ride(char, h, root)
	if char:FindFirstChild("Segway") then
		remove(char, "Segway")
		if h.WalkSpeed == 22 then
			h.WalkSpeed = 16
		end
		char:SetAttribute("Riding", nil)
		return true, "Segway parked."
	end
	if h.Sit or h.WalkSpeed ~= 16 or root.Anchored then
		return false, "Stand up in a clear spot first."
	end
	local scooter = Instance.new("Model")
	scooter.Name = "Segway"
	local height = root.Size.Y / 2 + h.HipHeight
	if h.RigType == Enum.HumanoidRigType.R6 then
		height += 2
	end
	local base = root.CFrame * CFrame.new(0, -height, 0)
	local function add(name, x, y, z, w, ht, d, c, shape)
		return ware.piece(
			scooter,
			name,
			base * CFrame.new(x, y, z),
			Vector3.new(w, ht, d),
			c,
			shape,
			root,
			Enum.Material.Metal
		)
	end
	local disc = Enum.PartType.Cylinder
	add("Footboard", 0, 0.14, 0, 2.5, 0.24, 1.4, "153445")
	for _, side in { -1, 1 } do
		add("Tyre", 1.42 * side, 0.61, 0, 0.32, 1.22, 1.22, "1c2730", disc).Material = Enum.Material.Rubber
		add("Hub", 1.6 * side, 0.61, 0, 0.06, 0.72, 0.72, "c28c47", disc)
		add("Axle", 1.65 * side, 0.61, 0, 0.06, 0.27, 0.27, "153445", disc)
		add("Grip", side * 0.83, 2.84, -0.62, 0.64, 0.18, 0.18, "153445", disc)
	end
	add("Handlebar", 0, 2.84, -0.62, 1.2, 0.14, 0.14, "c28c47", disc)
	add("Stem", 0, 1.49, -0.62, 0.14, 2.62, 0.14, "c28c47")
	scooter.Parent = char
	h.WalkSpeed = 22
	char:SetAttribute("Riding", true)
	local conn
	conn = h.Seated:Connect(function(seated)
		if seated and scooter.Parent then
			ride(char, h, root)
		end
	end)
	scooter.Destroying:Once(function()
		conn:Disconnect()
	end)
	return true, "Segway ready."
end

-- Pose shoulders relative to each rig's rest frames. No external animation ownership is required.
local function gesture(char, name)
	local joints = {}
	for _, motor in char:GetDescendants() do
		if motor:IsA("Motor6D") then
			local side = string.match(motor.Name, "^(%a+)%s*Shoulder$")
			if side == "Right" or side == "Left" then
				joints[motor] = { side = if side == "Right" then 1 else -1, rest = motor.C0 }
			end
		end
	end
	if not next(joints) then
		return false, "Your character is still loading."
	end
	busy[char] = true
	task.spawn(function()
		for i = 1, 7 do
			local beat = if i % 2 == 0 then -1 else 1
			for joint, j in joints do
				if not joint.Parent then
					continue
				end
				local side = j.side
				local pitch, roll = 0, 0
				if name == "Wave" and side == 1 then
					roll = 2.5 + 0.34 * beat
				elseif name == "Point" and side == 1 then
					pitch = 1.55
				elseif name == "Cheer" then
					roll = side * (2.38 + beat * 0.29)
				elseif name == "Laugh" then
					pitch = 1.23 + beat * 0.13
					roll = -0.32 * side
				elseif name == "Dance" then
					roll = side * 1.44 + beat * 0.85
				elseif name == "Dance2" then
					pitch = 1.2 + side * beat * 1.1
				elseif name == "Dance3" then
					roll = side * (1.1 + beat * 0.77)
					pitch = beat * 0.8
				end
				local target = if i == 7
					then j.rest
					else CFrame.new(j.rest.Position) * CFrame.Angles(pitch, 0, roll) * j.rest.Rotation
				TweenService:Create(joint, TweenInfo.new(0.18), { C0 = target }):Play()
			end
			task.wait(0.2)
		end
		busy[char] = nil
	end)
	return true, ""
end

function Extras.action(player, action, data)
	local p = context.profiles[player]
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not p or not root or not h or h.Health <= 0 then
		return false, "Please wait for your character."
	end
	if action == "Segway" and p.passes.Segway then
		if p.tray then
			return false, "Deliver your tray before riding."
		end
		return ride(char, h, root)
	elseif action == "Jukebox" and p.passes.Jukebox and piano then
		local now = workspace:GetServerTimeNow()
		if now - lastSong < 4 then
			return false, "Give the pianist a moment."
		end
		lastSong = now
		local start = piano:GetAttribute("FirstBeat")
		if start then
			resumeAt = (now - start) % 24
			piano:SetAttribute("FirstBeat", nil)
			return true, "The pianist is taking a break."
		end
		piano:SetAttribute("FirstBeat", now + 0.3 - resumeAt)
		return true, "Now playing Harbor at the grand piano."
	elseif
		action == "Emote"
		and gestures[data.name]
		and (p.passes.Social or data.name == "Wave" or data.name == "Point")
	then
		if busy[char] or p.tray then
			return false, "Free your hands first."
		end
		return gesture(char, data.name)
	end
	return false, "That option is unavailable."
end
return Extras
