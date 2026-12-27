local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Chat = game:GetService("TextChatService")
local localPlayer = Players.LocalPlayer
local U = require(script.Parent:WaitForChild("HarborUI"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local net = ReplicatedStorage:WaitForChild("Atlantic")
local request = net:WaitForChild("Request")
local event = net:WaitForChild("Event")

local screen = U.make("ScreenGui", localPlayer:WaitForChild("PlayerGui"), {
	Name = "Atlantic",
	ResetOnSpawn = false,
	DisplayOrder = 8,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
})
local canvas = U.box(screen, 0, 0, 0, 0) :: Frame
canvas.Size = UDim2.fromScale(1, 1)
local stage = U.box(canvas, 0, 0, 0, 0)
local scale = U.make("UIScale", stage, { Scale = 1 })
local top = U.box(stage, 0, 0, 0, 0)
top.Size = UDim2.new(1, 0, 0, 66)
local shade = U.box(stage, 0, 0, 0, 0, U.navy)
shade.Size = UDim2.fromScale(1, 1)
shade.Active = true
shade.BackgroundTransparency = 0.52
shade.Visible = false
local panel = U.box(shade, 0, 0, 0, 0, U.paper, 9, U.gold)
panel.Active = true
local header = U.box(panel, 0, 0, 0, 0, U.navy, 9)
U.shine(header, U.navy, U.blue)
local masthead = U.label(header, 67, 8, 0, 16, "A T L A N T I C", 12, U.gold, U.bold)
local title = U.label(header, 66, 22, 0, 36, "", 29, U.paper, U.serif)
U.fit(title, 17, 29)
U.box(header, 0, 62, 1, 2, U.gold).Size = UDim2.new(1, 0, 0, 2)
U.box(panel, 8, 66, 1, 1, U.hair).Size = UDim2.new(1, -16, 0, 1)
local bottomRule = U.box(panel, 11, 0, 0, 0, U.hair)
bottomRule.Position = UDim2.new(0, 11, 1, -68)
bottomRule.Size = UDim2.new(1, -22, 0, 1)
local scroll = U.make("ScrollingFrame", panel, {
	Name = "Pages",
	BorderSizePixel = 0,
	BackgroundTransparency = 1,
	CanvasSize = U.px(0, 0),
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = U.brass,
	ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
})
local footer = U.box(panel, 0, 0, 0, 0)
local alerts = U.box(stage, 0, 0, 0, 0)
alerts.ZIndex = 10

local pages = {}
local app = {
	config = Config,
	player = localPlayer,
	pages = pages,
	cart = {},
	note = "",
	category = "Starters",
	partySize = 1,
	tip = 0,
	filter = "",
	target = "",
	reason = "",
	minutes = "15",
	adminPage = "Players",
	timers = {},
	route = nil,
}
local titles = {
	Home = "Guest book",
	Social = "Table party",
	Menu = "Dining menu",
	Order = "Order pad",
	Host = "Host stand",
	Table = "Your table",
	KDS = "Kitchen tickets",
	Station = "Kitchen",
	Shift = "Staff room",
	Careers = "Staff training",
	Store = "Passes",
	Tip = "Tip jar",
	Emotes = "Greetings",
	Jukebox = "Piano lounge",
	Admin = "Management",
	Camera = "Cameras",
}
local W, H, width, height = 0, 0, 0, 0
local busy = {}
local function dimensions()
	local size = canvas.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	scale.Scale = math.clamp(math.min(size.X / 374, size.Y / 364), 0.76, 1.12)
	W, H = math.floor(size.X / scale.Scale), math.floor(size.Y / scale.Scale)
	width, height = math.min(W - 20, 664), math.min(H - 24, 702)
	stage.Size = U.px(W, H)
	panel.Size = U.px(width, height)
	panel.Position = U.px((W - width) / 2, (H - height) / 2)
	header.Size = U.px(width, 64)
	title.Size = U.px(width - 135, 36)
	masthead.Size = U.px(width - 135, 16)
	scroll.Position = U.px(15, 76)
	footer.Position = U.px(17, height - 61)
	footer.Size = U.px(width - 34, 49)
end

function app.toast(message, kind)
	if type(message) ~= "string" or message == "" then
		return
	end
	local bw = math.min(W - 24, 520)
	local note = kind == "Announcement" and ("From the desk   " .. message) or message
	local h = math.clamp(
		game:GetService("TextService"):GetTextSize(note, 16, U.medium, Vector2.new(bw - 45, 300)).Y + 29,
		50,
		180
	)
	alerts:ClearAllChildren()
	local color = if kind == "Error" then U.rose elseif kind == "Announcement" then U.blue else U.navy
	local card = U.box(alerts, (W - bw) / 2, -h, bw, h, color, 12, U.gold)
	U.label(card, 15, 5, bw - 30, h - 10, note, 16, U.paper, U.medium, Enum.TextXAlignment.Center)
	U.ease(card, { Position = U.px((W - bw) / 2, 8) }, 0.23)
	U.ping(if kind == "Error" then 0.78 else 1.62)
	task.delay(if kind == "Announcement" then 7 else 3.4, function()
		if not card.Parent then
			return
		end
		U.ease(card, { Position = U.px((W - bw) / 2, -h - 4) })
		task.wait(0.24)
		card:Destroy()
	end)
end

function app.tableById(id)
	for _, t in app.state.tables do
		if t.id == id then
			return t
		end
	end
	return nil
end
function app.ticket(id)
	for _, v in app.state.tickets do
		if v.id == id then
			return v
		end
	end
	return nil
end
local function topBar()
	top:ClearAllChildren()
	local me = app.state.me
	local barWidth = if W < 520 then W - 22 else (me.admin and 412 or 319)
	local bar = U.box(top, W - barWidth - 11, 10, barWidth, 54, U.navy, 8, U.gold)
	U.brand(bar, app.state.settings.images.Logo, 9, 10, 34)
	U.box(bar, 48, 45, barWidth - 61, 1, U.brass)
	local badge, destination = "Table party", "Social"
	if me.practice then
		badge, destination = "Training", "Careers"
	elseif me.tray then
		badge, destination = "Tray", "Table"
	elseif me.shift ~= "Guest" then
		badge, destination = me.basic and "Floor" or "Tickets", "KDS"
	elseif me.social and #me.social.invites > 0 then
		badge = "Invites (" .. #me.social.invites .. ")"
	elseif me.tableId then
		badge, destination = "Table " .. me.tableId, "Table"
	elseif me.eligible then
		badge, destination = "Shift", "Shift"
	end
	local actions = {
		{ "Atlantic", "Home" },
		{ "Menu", "Menu" },
		{ badge, destination },
	}
	if me.admin then
		table.insert(actions, { "Admin", "Admin", U.white })
	end
	local step = (barWidth - 53) / #actions
	for i, entry in actions do
		local item = U.button(
			bar,
			46 + (i - 1) * step,
			6,
			step - 2,
			42,
			entry[1],
			function()
				if entry[1] == "Tray" then
					local ticket = app.ticket(me.tray)
					if ticket then
						app.tableId = ticket.tableId
					end
				elseif entry[2] == "Menu" or entry[2] == "Table" then
					app.tableId = me.tableId
				end
				app.go(entry[2])
			end,
			entry[2] == "Admin" and U.gold or U.navy,
			entry[2] == "Home" and U.gold or nil,
			entry[2] == "Admin" and 20 or 3
		)
		if entry[2] == "Home" then
			item.Font = U.serif
			item:FindFirstChild("UITextSizeConstraint").MaxTextSize = 22
		end
	end
	app.greeting(top, W - barWidth - 11, barWidth)
end

function app.redraw(reset)
	if not app.state or width == 0 then
		return
	end
	top.Visible = not app.route
	shade.Visible = app.route ~= nil
	if not app.route then
		topBar()
		return
	end
	local route = app.route
	if (route == "Admin" and not app.state.me.admin) or (route == "Camera" and not app.state.me.security) then
		app.close()
		return
	end
	local monitor = route == "Camera"
	shade.BackgroundTransparency = if monitor then 1 else 0.52
	local shownHeight = monitor and 136 or height
	panel.Size = U.px(width, shownHeight)
	panel.Position = U.px((W - width) / 2, monitor and H - 148 or (H - height) / 2)
	footer.Position = U.px(17, shownHeight - 61)
	scroll.Visible = not monitor
	table.clear(app.timers)
	local offset = if reset then 0 else scroll.CanvasPosition.Y
	scroll:ClearAllChildren()
	footer:ClearAllChildren()
	local prior = header:FindFirstChild("Mark")
	if prior then
		prior:Destroy()
	end
	local mark = U.box(header, 12, 11, 42, 42)
	mark.Name = "Mark"
	local images = app.state.settings.images
	U.brand(mark, route == "Menu" and images.Menu ~= "" and images.Menu or images.Logo, 0, 0, 42)
	local b = U.body(scroll, width - 36)
	local f = U.body(footer, width - 38)
	masthead.Text = if route == "Admin"
			or route == "Shift"
			or route == "Careers"
			or route == "KDS"
		then "A T L A N T I C    /    S T A F F"
		else "A T L A N T I C"
	title.Text = titles[route]
	local newTitle = pages[route](b, f)
	if newTitle then
		title.Text = newTitle
	end
	local viewHeight = height - (f.y > 0 and 147 or 89)
	bottomRule.Visible = f.y > 0
	scroll.Size = U.px(width - 25, viewHeight)
	scroll.CanvasSize = U.px(0, b.y)
	scroll.CanvasPosition = Vector2.new(0, math.clamp(offset, 0, math.max(0, b.y - viewHeight)))
end
local dutyPages = { Host = true, KDS = true, Station = true, Table = true, Order = true, Tip = true }
function app.go(route)
	if app.state.me.practice and dutyPages[route] then
		route = "Careers"
	end
	if not pages[route] then
		return
	end
	if app.stopCamera then
		app.stopCamera()
	end
	local opening = not app.route
	app.route = route
	app.redraw(true)
	if opening and route ~= "Camera" then
		panel.Position = U.px((W - width) / 2, (H - height) / 2 + 18)
		U.ease(panel, { Position = U.px((W - width) / 2, (H - height) / 2) }, 0.21)
	end
end
function app.close()
	if app.stopCamera then
		app.stopCamera()
	end
	table.clear(app.timers)
	app.route = nil
	app.redraw()
end
U.button(header, 0, 11, 42, 42, "×", app.close, U.blue, U.paper, 21).Position = UDim2.new(1, -54, 0, 11)
for _, name in { "Dining", "Kitchen", "Desk", "Leisure" } do
	require(script.Parent:WaitForChild(name))(app)
end
require(ReplicatedStorage.Shared:WaitForChild("Careers"))(app, U)
require(ReplicatedStorage.Shared:WaitForChild("Social"))(app, U)
dimensions()
canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	dimensions()
	app.redraw()
end)

local subscriptions = {
	Host = { "tables", "queue" },
	Social = { "players", "tables", "tickets" },
	Careers = { "players", "training", "rankSync" },
	Shift = { "players", "training" },
	Menu = { "tables", "stock" },
	Table = { "tables", "tickets" },
	Order = { "tables" },
	Tip = { "tables", "tickets" },
	KDS = { "tickets", "tables", "queue" },
	Station = { "tickets", "tables", "queue" },
	Home = { "tables", "tickets" },
	Admin = { "audit", "players" },
}
local function equal(a, b)
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for k, v in a do
		if not equal(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end
local music = game:GetService("SoundService"):WaitForChild("BackgroundMusic")
local pending = false
local function update(state)
	if not state or not state.me then
		return
	end
	local old = app.state
	app.state = state
	if app.diningUpdate(old and old.me, state.me) then
		pending = true
	end
	-- Playing pauses and resumes locally without seeking back to the start.
	if not old or old.me.preferences.music ~= state.me.preferences.music then
		music.Playing = state.me.preferences.music == true
	end
	U.sound = state.me.preferences.sound ~= false
	U.motion = state.me.preferences.motion ~= false
	if not old or not equal(state.me, old.me) or not equal(state.settings, old.settings) then
		pending = true
	elseif not app.route and state.me.tableId then
		local id = state.me.tableId
		pending = pending or not equal(state.tables[id], old.tables[id])
	elseif app.route and subscriptions[app.route] then
		for _, key in subscriptions[app.route] do
			if not equal(state[key], old[key]) then
				pending = true
				break
			end
		end
	end
end
function app.send(action, data, success)
	if busy[action] then
		return
	end
	busy[action] = true
	local ok, reply = pcall(request.InvokeServer, request, action, data or {})
	busy[action] = nil
	if not ok or type(reply) ~= "table" then
		app.toast("The desk didn’t answer. Try again in a moment.", "Error")
		return
	end
	if reply.state then
		update(reply.state)
	end
	if reply.ok then
		if success then
			success(reply)
		end
		app.toast(reply.message)
	else
		app.toast(reply.message, "Error")
	end
	return reply.ok
end
local held = false
Input.InputBegan:Connect(function(key, consumed)
	if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
		held = true
	end
	if consumed or not app.state or Input:GetFocusedTextBox() then
		return
	end
	if key.KeyCode == Enum.KeyCode.F2 and app.state.me.admin then
		if app.route == "Admin" then
			app.close()
		else
			app.go("Admin")
		end
	elseif key.KeyCode == Enum.KeyCode.ButtonB and app.route then
		app.close()
	elseif key.KeyCode == Enum.KeyCode.M then
		app.tableId = app.state.me.tableId
		app.go("Menu")
	end
end)
Input.InputEnded:Connect(function(key)
	if key.UserInputType == Enum.UserInputType.MouseButton1 or key.UserInputType == Enum.UserInputType.Touch then
		held = false
	end
end)
Input.WindowFocusReleased:Connect(function()
	held = false
end)
Run.Heartbeat:Connect(function()
	if pending and not Input:GetFocusedTextBox() and not held then
		pending = false
		app.redraw()
	end
	if #app.timers > 0 then
		local now = workspace:GetServerTimeNow()
		for _, tick in app.timers do
			tick(now)
		end
	end
end)
event.OnClientEvent:Connect(function(kind, payload)
	if kind == "State" then
		update(payload)
	elseif kind == "Prompt" and app.state then
		if payload.action == "Training" then
			app.trainingStation = payload.id
			app.go("Careers")
			return
		end
		if payload.action == "Table" then
			app.tableId = payload.id
		elseif payload.action == "Station" then
			app.station = payload.id
		elseif payload.action == "Security" then
			if app.state.me.security then
				app.go("Camera")
			end
			return
		elseif payload.action == "Tip" or payload.action == "Menu" then
			app.tip = 0
			app.tableId = app.state.me.tableId
		elseif payload.action == "Admin" and not app.state.me.admin then
			app.toast("Only management can use this desk.")
			return
		end
		app.go(payload.action)
	elseif kind == "Notice" or kind == "Announcement" then
		app.toast(payload, kind)
	end
end)
Chat.OnIncomingMessage = function(message)
	local sender = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
	if sender and (sender:GetAttribute("VIP") or sender:GetAttribute("AtlanticVIP")) then
		local props = Instance.new("TextChatMessageProperties")
		props.PrefixText = '<font color="#EAC37D">[VIP]</font> ' .. message.PrefixText
		return props
	end
	return nil
end
-- Animate both supporting arms after the walk cycle on each observing client.
local carrying = {}
local function joints(character)
	local actions = {}
	for _, side in { "Left", "Right" } do
		local dir = if side == "Right" then 1 else -1
		local shoulder = character:FindFirstChild(side .. "Shoulder", true)
			or character:FindFirstChild(side .. " Shoulder", true)
		local elbow = character:FindFirstChild(side .. "Elbow", true)
		if shoulder and shoulder:IsA("Motor6D") then
			actions[shoulder] = if shoulder.Name == side .. " Shoulder"
				then CFrame.Angles(0, 0, dir * math.rad(81))
				else CFrame.Angles(math.rad(43), 0, -dir * math.rad(7))
		end
		if elbow and elbow:IsA("Motor6D") then
			actions[elbow] = CFrame.Angles(math.rad(49), 0, 0)
		end
	end
	return actions
end
local poseScan = 0
Run.PreSimulation:Connect(function(dt)
	poseScan -= dt
	if poseScan <= 0 then
		poseScan = 0.12
		for _, player in Players:GetPlayers() do
			local char = player.Character
			if char and char:GetAttribute("AtlanticTray") and not carrying[char] then
				local motors = joints(char)
				if next(motors) then
					carrying[char] = motors
				end
			end
		end
	end
	for char, motors in carrying do
		local active = char.Parent and char:GetAttribute("AtlanticTray")
		for motor, pose in motors do
			if motor.Parent then
				motor.Transform = if active then pose else CFrame.identity
			end
		end
		if not active then
			carrying[char] = nil
		end
	end
end)
localPlayer.CharacterRemoving:Connect(function()
	if app.stopCamera then
		app.close()
	end
end)
local delay = 1
repeat
	app.send("Sync")
	if not app.state then
		task.wait(delay)
		delay = math.min(delay * 2, 12)
	end
until app.state
