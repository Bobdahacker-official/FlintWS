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
local panel = U.box(shade, 0, 0, 0, 0, U.paper, 19, U.white)
panel.Active = true
local header = U.box(panel, 0, 0, 0, 0, U.navy, 18)
U.shine(header, U.navy, U.blue)
local title = U.label(header, 64, 8, 0, 48, "", 25, U.white, U.bold)
U.fit(title, 16, 25)
U.box(header, 0, 62, 1, 2, U.gold).Size = UDim2.new(1, 0, 0, 2)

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

local rehearsal = U.box(stage, 0, 0, 0, 0)
rehearsal.ZIndex = 6
local news = U.box(stage, 0, 0, 0, 0)
news.ZIndex = 11
local inset = 0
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
	adminPage = "Overview",
	timers = {},
	route = nil,
}
local titles = {
	Home = "More",
	Settings = "Settings",
	Chef = "Your order",
	Social = "Table party",
	Menu = "Dining menu",
	Order = "Order pad",
	Host = "Host stand",
	Table = "Your table",
	KDS = "Kitchen tickets",
	Station = "Kitchen",
	Shift = "Staff",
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
	inset = app.preview and 54 or 0
	top.Position = U.px(0, inset)
	width, height = math.min(W - 20, 610), math.min(H - inset - 20, 658)
	stage.Size = U.px(W, H)
	panel.Size = U.px(width, height)
	panel.Position = U.px((W - width) / 2, (H + inset - height) / 2)
	header.Size = U.px(width, 64)
	title.Size = U.px(width - 132, 48)
	scroll.Position = U.px(15, 76)
	footer.Position = U.px(17, height - 61)
	footer.Size = U.px(width - 34, 49)
end

local function broadcast(message)
	news:ClearAllChildren()
	local width = math.min(540, W - 24)
	local ht = math.max(
		68,
		game:GetService("TextService"):GetTextSize(message, 18, U.bold, Vector2.new(width - 70, 500)).Y + 32
	)
	local card = U.box(news, (W - width) / 2, 8, width, ht, U.navy, 16, U.gold)
	U.box(card, 7, 10, 5, ht - 20, U.gold, 3)
	U.label(card, 22, 6, width - 72, ht - 12, message, 18, U.white, U.bold)
	U.button(card, width - 46, (ht - 40) / 2, 40, 40, "×", function()
		card:Destroy()
	end, U.blue)
	U.ping(1.22)
	task.delay(10, function()
		if card.Parent then
			card:Destroy()
		end
	end)
end

function app.toast(message, kind)
	if type(message) ~= "string" or message == "" then
		return
	end
	local bw = math.min(W - 24, 520)
	if kind == "Announcement" then
		broadcast(message)
		return
	end
	local note = message
	local h = math.clamp(
		game:GetService("TextService"):GetTextSize(note, 16, U.medium, Vector2.new(bw - 45, 300)).Y + 29,
		50,
		180
	)
	alerts:ClearAllChildren()
	local color = if kind == "Error" then U.rose else U.navy
	local card = U.box(alerts, (W - bw) / 2, -h, bw, h, color, 12, U.gold)
	U.label(card, 15, 5, bw - 30, h - 10, note, 16, U.paper, U.medium, Enum.TextXAlignment.Center)
	U.ease(
		card,
		{ Position = U.px((W - bw) / 2, if app.preview or news:FindFirstChild("Frame") then H - h - 12 else 8) },
		0.23
	)
	U.ping(if kind == "Error" then 0.78 else 1.62)
	task.delay(3.4, function()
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
	local available = H - inset
	local w = math.min(W - 28, 410)
	app.greeting(top, (W - w) / 2, w, 9)
	if not top:FindFirstChild("Frame") and me.tableId then
		U.button(top, (W - 164) / 2, 12, 164, 46, "Table " .. me.tableId, app.findTable, U.gold, U.navy, 22)
	elseif not top:FindFirstChild("Frame") and not me.tableId then
		U.button(top, (W - 164) / 2, 12, 164, 46, "Find a table", app.findTable, U.gold, U.navy, 22)
	end
	local compact = available < 460
	local sw, sh = if compact then 76 else 82, if compact then 49 else 64
	local gap = if compact then 9 else 12
	local y = math.max(86, math.min(available * 0.32, available - 3 * (sh + gap) - 108))
	if compact and W > 600 then
		y = math.max(10, (available - 3 * (sh + gap)) / 2 - 18)
	end
	local function shortcut(column, index, name, kind, color, action)
		return U.shortcut(
			top,
			name,
			kind,
			column == 1 and 11 or W - sw - 11,
			y + index * (sh + gap),
			sw,
			sh,
			color,
			action
		)
	end
	local function open(route)
		return function()
			app.go(route)
		end
	end
	shortcut(2, 0, "Settings", "Settings", U.blue, open("Settings"))
	shortcut(2, 1, "Staff", "Staff", U.sea, open("Shift"))
	if me.admin then
		shortcut(2, 2, "Management", "Management", Color3.fromHex("AB451D"), open("Admin"))
	end
	local tray = me.tray and app.ticket(me.tray)
	local duty = me.shift ~= "Guest"
	local main = if tray
		then "Tray"
		elseif duty then (me.basic and "Floor" or "Tickets")
		elseif me.tableId then "Table " .. me.tableId
		else "Menu"
	shortcut(1, 0, main, "Menu", U.rose, function()
		app.tableId = if tray then tray.tableId else me.tableId
		app.go(if tray then "Table" elseif duty then "KDS" elseif me.tableId then "Table" else "Menu")
	end)
	local party = shortcut(1, 1, "Party", "Party", Color3.fromHex("176BB2"), open("Social"))
	local count = me.social and #me.social.invites or 0
	if count > 0 then
		local dot = U.box(party, sw - 16, -9, 23, 23, U.gold, 12, U.navy)
		U.label(dot, 0, 0, 23, 23, tostring(count), 14, U.navy, U.bold, Enum.TextXAlignment.Center)
	end
	shortcut(1, 2, "More", "More", U.navy, open("Home"))
end

local function rehearsalBar()
	rehearsal.Visible = app.preview ~= nil
	if not app.preview then
		return
	end
	rehearsal:ClearAllChildren()
	local mode = app.preview
	local bw = math.min(W - 16, 485)
	local bar = U.box(rehearsal, (W - bw) / 2, 2, bw, 48, U.navy, 14, U.gold)
	local other = mode.other
	U.fit(
		U.label(
			bar,
			12,
			0,
			bw - (other and 209 or 106),
			48,
			if other then mode.name .. "  /  " .. app.state.me.role else "New player preview",
			16,
			U.white,
			U.bold
		),
		11,
		16
	)
	if other then
		U.button(bar, bw - 195, 4, 104, 40, "Use " .. other, function()
			app.send("Preview", { verb = "Switch" })
		end, U.gold)
	end
	U.button(bar, bw - 86, 4, 81, 40, "End test", function()
		app.send("Preview", { verb = "End" })
	end, U.white)
end

app.history = {}
local back = U.button(header, 11, 10, 43, 43, "‹", function()
	local route = table.remove(app.history)
	if route then
		app.go(route, true)
	end
end, U.blue, U.white, 15)
back:FindFirstChild("UITextSizeConstraint").MaxTextSize = 28
function app.redraw(reset)
	if not app.state or width == 0 then
		return
	end
	rehearsalBar()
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
	local monitor = route == "Camera" or route == "Chef"
	shade.BackgroundTransparency = if monitor then 1 else 0.52
	local chef = route == "Chef"
	header.Visible = not chef
	local shownHeight = if chef then 66 elseif monitor then 136 else height
	panel.Size = U.px(width, shownHeight)
	panel.Position = U.px((W - width) / 2, monitor and H - shownHeight - 12 or (H + inset - height) / 2)
	footer.Position = U.px(17, if chef then 11 else shownHeight - 61)
	scroll.Visible = not monitor
	table.clear(app.timers)
	local offset = if reset then 0 else scroll.CanvasPosition.Y
	scroll:ClearAllChildren()
	footer:ClearAllChildren()
	local mark = header:FindFirstChild("Mark")
	if mark then
		mark:Destroy()
	end
	local images = app.state.settings.images
	local art = if route == "Menu" and images.Menu ~= "" then images.Menu else images.Logo
	if art ~= "" and not monitor and #app.history == 0 then
		mark = U.box(header, 12, 11, 42, 42)
		mark.Name = "Mark"
		U.brand(mark, art, 0, 0, 42)
	else
		mark = nil
	end
	local b = U.body(scroll, width - 36)
	local f = U.body(footer, width - 38)
	back.Visible = #app.history > 0 and not monitor
	title.Position = U.px(if back.Visible or mark then 63 else 21, 8)
	title.Size = U.px(width - (if back.Visible or mark then 130 else 88), 48)
	title.Text = titles[route]
	local newTitle = pages[route](b, f)
	if newTitle then
		title.Text = newTitle
	end
	local chrome = if f.y > 0 then 147 else 89
	if not monitor and not (route == "Admin" and app.adminPage == "Players") then
		shownHeight = math.min(height, math.max(chrome + 80, chrome + b.y + 4))
		panel.Size = U.px(width, shownHeight)
		panel.Position = U.px((W - width) / 2, (H + inset - shownHeight) / 2)
		footer.Position = U.px(17, shownHeight - 61)
	end
	local viewHeight = math.max(1, shownHeight - chrome)
	bottomRule.Visible = not chef and f.y > 0
	scroll.Size = U.px(width - 25, viewHeight)
	scroll.CanvasSize = U.px(0, b.y)
	scroll.CanvasPosition = Vector2.new(0, math.clamp(offset, 0, math.max(0, b.y - viewHeight)))
end
local dutyPages = { Host = true, KDS = true, Station = true, Table = true, Order = true, Tip = true }
function app.go(route, returning)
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
	if route == "Admin" and app.route ~= "Admin" and not returning then
		app.adminPage = "Overview"
		app.target = ""
	end
	if app.route and app.route ~= route and not returning and app.route ~= "Chef" and app.route ~= "Camera" then
		if app.history[#app.history] == route then
			table.remove(app.history)
		else
			table.insert(app.history, app.route)
			if #app.history > 8 then
				table.remove(app.history, 1)
			end
		end
	end
	app.route = route
	app.redraw(true)
	if opening and route ~= "Camera" and route ~= "Chef" then
		local goal = panel.Position
		panel.Position = U.px(goal.X.Offset, goal.Y.Offset + 14)
		U.ease(panel, { Position = goal }, 0.18)
	end
end
function app.close()
	if app.stopCamera then
		app.stopCamera()
	end
	table.clear(app.timers)
	app.route = nil
	table.clear(app.history)
	app.redraw()
end
U.button(header, 0, 11, 42, 42, "×", app.close, U.blue, U.paper, 21).Position = UDim2.new(1, -54, 0, 11)
for _, name in { "Dining", "Kitchen", "Desk", "Leisure", "ChefView" } do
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
	Admin = { "audit", "players", "rankSync", "training" },
	Chef = { "tickets" },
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
	local before, after = app.preview, state.preview
	app.preview = after
	if (before and before.index) ~= (after and after.index) or (before and before.mode) ~= (after and after.mode) then
		if app.stopCamera then
			app.stopCamera()
		end
		app.route, app.tableId, app.trainingStation = nil, nil, nil
		app.cart, app.note, app.tip, app.filter, app.reason, app.target = {}, "", 0, "", "", ""
		app.adminPage = "Overview"
		if after and (after.mode == "Training" or after.mode == "Senior") then
			app.route = "Careers"
		end
		if after and after.mode == "Dinner" then
			app.route = "Social"
		end
		table.clear(app.timers)
		table.clear(app.history)
		app.resetArrival()
		dimensions()
		old = nil
	end
	app.state = state
	if before or after then
		app.previewMeal()
	end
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
	local name, payload = action, data or {}
	if app.preview and action ~= "Preview" and action ~= "Sync" then
		name = "Preview"
		payload = { verb = "Act", index = app.preview.index, action = action, payload = payload }
	end
	local ok, reply = pcall(request.InvokeServer, request, name, payload)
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
	if app.state then
		app.arrivalTick()
	end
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
