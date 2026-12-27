-- Shared visual vocabulary for the guest book, order slips and staff desk.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local U = {
	navy = Color3.fromHex("0A2D4F"),
	blue = Color3.fromHex("1161A8"),
	gold = Color3.fromHex("FFD052"),
	brass = Color3.fromHex("904812"),
	slate = Color3.fromHex("385773"),
	paper = Color3.fromHex("F2F9FF"),
	white = Color3.fromHex("FFFFFF"),
	hair = Color3.fromHex("BCD4E5"),
	sea = Color3.fromHex("007B71"),
	rose = Color3.fromHex("C23651"),
	mist = Color3.fromHex("D0F5F1"),
	motion = true,
	sound = true,
	regular = Enum.Font.BuilderSans,
	medium = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
	serif = Enum.Font.BuilderSansBold,
	px = UDim2.fromOffset,
}
function U.make(class, parent, props)
	local item = Instance.new(class)
	for k, v in props do
		item[k] = v
	end
	item.Parent = parent
	return item
end
function U.round(item, radius, line)
	U.make("UICorner", item, { CornerRadius = UDim.new(0, radius) })
	if line then
		U.make("UIStroke", item, { Color = line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end
	return item
end
function U.box(parent, x, y, w, h, col, r, stroke)
	local item = U.make("Frame", parent, {
		Position = U.px(x, y),
		Size = U.px(w, h),
		BackgroundColor3 = col or U.white,
		BorderSizePixel = 0,
		BackgroundTransparency = col and 0 or 1,
	})
	if r then
		U.round(item, r, stroke)
	end
	return item
end
function U.shine(item, a, b)
	item.BackgroundColor3 = Color3.new(1, 1, 1)
	U.make("UIGradient", item, { Color = ColorSequence.new(a, b), Rotation = 19 })
end
function U.ease(item, props, duration)
	if U.motion then
		TweenService
			:Create(item, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
			:Play()
	else
		for k, v in props do
			item[k] = v
		end
	end
end
local chime = U.make(
	"Sound",
	SoundService,
	{ Name = "Desk bell", SoundId = "rbxasset://sounds/volume_slider.ogg", Volume = 0.32 }
)
function U.ping(speed)
	if U.sound then
		chime.PlaybackSpeed = speed or 1.35
		SoundService:PlayLocalSound(chime)
	end
end
function U.label(p, x, y, w, h, text, size, color, font, align)
	return U.make("TextLabel", p, {
		BackgroundTransparency = 1,
		Position = U.px(x, y),
		Size = U.px(w, h),
		Text = text,
		TextSize = size or 16,
		TextColor3 = color or U.navy,
		Font = font or U.regular,
		TextWrapped = true,
		TextXAlignment = align or Enum.TextXAlignment.Left,
	})
end
function U.fit(item, min, max)
	item.TextScaled = true
	U.make("UITextSizeConstraint", item, { MinTextSize = min or 11, MaxTextSize = max or 15 })
	return item
end
function U.button(p, x, y, w, h, text, press, bg, fg, r)
	bg = bg or U.navy
	local light = bg == U.white or bg == U.gold or bg == U.paper or bg == U.mist
	local item = U.round(
		U.make("TextButton", p, {
			Position = U.px(x, y),
			Size = U.px(w, h),
			Text = text,
			TextColor3 = fg or (light and U.navy or U.white),
			TextWrapped = true,
			Font = U.medium,
			BackgroundColor3 = bg,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Selectable = true,
		}),
		r or 12,
		bg == U.white and U.hair or nil
	)
	U.fit(item, 12, 16)
	U.make("UIPadding", item, {
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
		PaddingTop = UDim.new(0, 3),
		PaddingBottom = UDim.new(0, 3),
	})
	local over = bg:Lerp(if light then U.brass else U.white, 0.12)
	local function hover()
		U.ease(item, { BackgroundColor3 = over })
	end
	local function leave()
		U.ease(item, { BackgroundColor3 = bg })
	end
	item.MouseEnter:Connect(hover)
	item.MouseLeave:Connect(leave)
	item.SelectionGained:Connect(hover)
	item.SelectionLost:Connect(leave)
	item.MouseButton1Down:Connect(function()
		U.ease(item, { BackgroundColor3 = bg:Lerp(U.navy, 0.27) }, 0.07)
	end)
	item.MouseButton1Up:Connect(leave)
	item.Activated:Connect(function()
		if item.Parent then
			U.ping()
			press()
		end
	end)
	return item
end
function U.field(p, x, y, w, h, value, hint, changed)
	local input = U.round(
		U.make("TextBox", p, {
			Position = U.px(x, y),
			Size = U.px(w, h),
			ClearTextOnFocus = false,
			BackgroundColor3 = U.white,
			Text = tostring(value or ""),
			PlaceholderText = hint,
			Font = U.regular,
			TextSize = 17,
			TextColor3 = U.navy,
			PlaceholderColor3 = U.slate,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClipsDescendants = true,
		}),
		8,
		U.hair
	)
	U.make("UIPadding", input, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
	input:GetPropertyChangedSignal("Text"):Connect(function()
		changed(input.Text)
	end)
	return input
end
-- Draw the house engravings directly on the page. Each path uses a 110 x 64
-- drawing grid. The second ink picks out the details of each course.
local cuts = {
	Starters = {
		{
			{ 8, 32, 101, 32, 75, 54, 35, 54, 8, 32 },
			{ 35, 57, 75, 57 },
			{ 18, 36, 91, 36 },
			{ 25, 26, 41, 23, 65, 24, 82, 27 },
		},
		{
			{ 39, 19, 43, 13, 39, 8 },
			{ 55, 17, 59, 11, 55, 4 },
			{ 71, 20, 75, 14, 71, 9 },
			{
				53,
				26,
				65,
				18,
				79,
				17,
				69,
				24,
				53,
				26,
			},
		},
	},
	Seafood = {
		{
			{ 5, 32, 20, 18, 43, 13, 66, 18, 86, 30, 102, 17, 98, 31, 102, 48, 86, 35, 61, 49, 39, 51, 19, 45, 5, 32 },
			{ 31, 17, 37, 25, 37, 39, 30, 47 },
			{ 39, 14, 53, 5, 68, 17 },
			{ 11, 37, 22, 37 },
		},
		{
			{ 20, 28, 23, 26, 26, 28, 23, 31, 20, 28 },
			{ 45, 28, 63, 34, 53, 39, 45, 28 },
			{ 49, 20, 56, 23 },
			{ 58, 23, 66, 26 },
			{ 68, 27, 74, 30 },
			{ 38, 44, 47, 46 },
		},
	},
	Steaks = {
		{
			{
				14,
				21,
				29,
				9,
				50,
				7,
				70,
				14,
				91,
				16,
				101,
				25,
				99,
				36,
				87,
				44,
				59,
				48,
				37,
				56,
				19,
				53,
				8,
				43,
				8,
				30,
				14,
				21,
			},
			{ 19, 24, 32, 14, 50, 13, 67, 20, 88, 22, 94, 28, 89, 36, 57, 42, 35, 50, 20, 46, 15, 39, 15, 30, 19, 24 },
		},
		{
			{ 27, 25, 43, 41 },
			{ 39, 21, 55, 36 },
			{ 53, 22, 66, 34 },
			{ 67, 25, 75, 33 },
			{ 24, 38, 39, 24 },
			{
				40,
				40,
				55,
				26,
			},
		},
	},
	Sides = {
		{
			{ 15, 54, 37, 36, 51, 29, 64, 14, 86, 9 },
			{ 35, 38, 20, 33, 12, 17, 34, 25, 35, 38 },
			{ 58, 21, 51, 10, 32, 5, 42, 18, 58, 21 },
			{ 53, 29, 70, 25, 93, 31, 76, 39, 63, 37, 53, 29 },
			{ 86, 10, 95, 10, 102, 16, 94, 20, 80, 17, 86, 10 },
		},
		{ { 39, 39, 55, 39, 74, 54, 56, 55, 39, 39 }, { 30, 32, 22, 26 }, { 64, 30, 80, 32 }, { 54, 47, 62, 50 } },
	},
	Drinks = {
		{
			{ 27, 14, 80, 14, 73, 55, 34, 55, 27, 14 },
			{ 30, 25, 78, 25 },
			{ 40, 50, 67, 50 },
			{ 65, 40, 75, 5, 91, 5 },
		},
		{
			{ 42, 17, 37, 8, 27, 5, 16, 9, 13, 18, 17, 27, 25, 30 },
			{ 20, 11, 26, 17, 17, 18 },
			{ 50, 27, 60, 29, 57, 39, 47, 37, 50, 27 },
			{ 39, 39, 46, 41, 44, 47, 37, 45, 39, 39 },
		},
	},
	Desserts = {
		{
			{ 12, 27, 64, 10, 80, 12, 94, 21, 94, 48, 12, 48, 12, 27 },
			{ 12, 27, 94, 27 },
			{ 7, 53, 100, 53 },
			{
				15,
				35,
				93,
				35,
			},
			{
				15,
				42,
				93,
				42,
			},
		},
		{
			{ 52, 23, 48, 18, 53, 13, 60, 14, 62, 20, 58, 23, 52, 23 },
			{ 55, 13, 56, 8, 64, 3 },
			{
				68,
				20,
				76,
				16,
				82,
				21,
				68,
				20,
			},
		},
	},
}
local function segment(p, x1, y1, x2, y2, weight, ink)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy) + weight * 0.53
	local stroke = U.box(p, (x1 + x2 - length) * 0.5, (y1 + y2 - weight) * 0.5, length, weight, ink)
	stroke.Rotation = math.deg(math.atan2(dy, dx))
end
-- A 32-unit grid keeps the silhouettes crisp at every touch target size.
function U.icon(parent, kind, x, y, size, ink, ground)
	local s = size / 32
	local function box(a, b, w, h, r, col)
		return U.box(parent, x + a * s, y + b * s, w * s, h * s, col or ink, r and r * s)
	end
	local function stroke(a, b, c, d)
		segment(parent, x + s * a, y + s * b, x + s * c, y + s * d, 2.7 * s, ink)
	end
	if kind == "Settings" then
		for i = 0, 7 do
			local rad = math.pi * i / 4
			box(13.5 + 12 * math.cos(rad), 13.5 + 12 * math.sin(rad), 5, 5, 1).Rotation = i * 45
		end
		box(4, 4, 24, 24, 12)
		box(10.5, 10.5, 11, 11, 6, ground)
	elseif kind == "Staff" then
		box(2, 7, 28, 23, 5)
		box(10, 2, 12, 9, 3)
		box(13, 4, 6, 5, 1, ground)
		box(6.5, 11, 8, 8, 4, ground)
		box(4.5, 20, 12, 6, 3, ground)
		box(17, 14, 10, 3, 1, ground)
		box(17, 20, 8, 3, 1, ground)
	elseif kind == "Management" then
		box(5, 5, 22, 17, 6)
		box(7.5, 10, 17, 17, 4).Rotation = 45
		box(12, 13, 4, 8, 2, ground).Rotation = -45
		box(17, 9, 4, 13, 2, ground).Rotation = 42
	elseif kind == "Party" then
		box(15, 5, 11, 11, 6)
		box(13, 17, 18, 10, 5)
		box(3, 2, 15, 16, 8, ground)
		box(0, 14, 22, 16, 7, ground)
		box(5, 4, 11, 11, 6)
		box(1, 17, 19, 11, 5)
	elseif kind == "Menu" then
		for i = 0, 2 do
			box(3 + i * 4.7, 2, 2.9, 10, 1.4)
		end
		box(3, 9, 12.3, 6, 3)
		box(7, 12, 4.3, 18, 2)
		box(20, 2, 8, 17, 4)
		box(23, 5, 5, 25, 2)
	elseif kind == "Training" then
		stroke(2, 12, 16, 5)
		stroke(16, 5, 30, 12)
		stroke(2, 12, 16, 19)
		stroke(16, 19, 30, 12)
		stroke(6, 16, 6, 23)
		stroke(6, 23, 16, 27)
		stroke(16, 27, 25, 23)
		stroke(25, 23, 25, 16)
		stroke(29, 13, 29, 23)
	else
		for i = 0, 3 do
			box(3 + (i % 2) * 15, 3 + math.floor(i / 2) * 15, 11, 11, 3)
		end
	end
end
function U.shortcut(parent, name, kind, x, y, w, h, bg, press)
	local plate = U.box(parent, x, y + 3, w, h, U.navy, 16)
	local button = U.button(plate, 0, -3, w, h, name, press, bg, U.white, 16)
	button.Name = kind
	button.TextYAlignment = Enum.TextYAlignment.Bottom
	button.Font = U.bold
	local padding = button:FindFirstChild("UIPadding")
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 2), UDim.new(0, 2)
	padding.PaddingBottom = UDim.new(0, 5)
	local size = math.min(32, h - 25)
	local bounds = button:FindFirstChild("UITextSizeConstraint")
	bounds.MaxTextSize = if #name > 8 then 12 else 14
	bounds.MinTextSize = 10
	U.make("UIStroke", button, { Color = U.white, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	U.icon(button, kind, (w - size) * 0.5 - 2, 1, size, U.white, bg)
	return plate
end

function U.cut(p, course, x, y, scale)
	for layer, paths in cuts[course] do
		for _, line in paths do
			for j = 1, #line - 2, 2 do
				segment(
					p,
					x + line[j] * scale,
					y + line[j + 1] * scale,
					x + line[j + 2] * scale,
					y + line[j + 3] * scale,
					math.max(1.3, 2.1 * scale),
					layer == 1 and U.navy or U.brass
				)
			end
		end
	end
end
function U.brand(p, source, x, y, size)
	local disc = U.box(p, x, y, size, size, U.navy, size / 2, U.gold)
	local d = size / 48
	local function line(x1, y1, x2, y2)
		segment(disc, d * x1, d * y1, d * x2, d * y2, 1.6 * d, U.gold)
	end
	line(14, 15, 24, 9)
	line(24, 9, 34, 15)
	line(18, 15, 30, 15)
	line(19, 16, 19, 21)
	line(29, 16, 29, 21)
	line(16, 21, 32, 21)
	line(20, 21, 17, 34)
	line(28, 21, 31, 34)
	line(11, 36, 19, 34)
	line(19, 34, 28, 36)
	line(28, 36, 37, 34)
	line(23, 17, 25, 19)
	line(21, 27, 27, 25)
	line(20, 30, 28, 28)
	line(9, 21, 14, 19)
	line(34, 19, 39, 21)
	if source and source ~= "" then
		local img = U.round(
			U.make("ImageLabel", disc, {
				Image = source,
				BackgroundColor3 = U.navy,
				Size = UDim2.fromScale(1, 1),
				ScaleType = Enum.ScaleType.Fit,
				Visible = false,
			}),
			size / 2
		)
		local function show()
			img.Visible = img.IsLoaded
		end
		img:GetPropertyChangedSignal("IsLoaded"):Connect(show)
		show()
	end
end

local Body = {}
Body.__index = Body
function U.body(frame, w)
	return setmetatable({ frame = frame, w = w, y = 0 }, Body)
end
function Body:row(h, col, stroke)
	local out = U.box(self.frame, 2, self.y, self.w, h, col, col and 12, stroke)
	self.y += h + 10
	return out
end
function Body:copy(text, size, col, font)
	size = size or 17
	font = font or U.regular
	local height = math.ceil(TextService:GetTextSize(text, size, font, Vector2.new(self.w - 5, 10000)).Y) + 7
	return U.label(self:row(height), 0, 0, self.w, height, text, size, col or U.slate, font)
end
function Body:heading(text)
	if self.y > 0 then
		self.y += 6
	end
	return self:copy(text, 20, U.navy, U.serif)
end
function Body:field(value, hint, changed)
	return U.field(self:row(44), 0, 0, self.w, 44, value, hint, changed)
end
function Body:actions(actions, columns, height)
	if #actions == 0 then
		return
	end
	height = height or 43
	columns = math.min(columns or (self.w < 460 and 2 or 4), #actions)
	local line, width
	for i, entry in actions do
		local index = (i - 1) % columns
		if index == 0 then
			line = self:row(height)
			width = (self.w + 8) / math.min(columns, #actions + 1 - i) - 8
		end
		U.button(line, index * (width + 8), 0, width, height, entry[1], entry[2], entry[3], entry[4])
	end
end
function Body:primary(text, press, color)
	self:actions({ { text, press, color or U.gold } })
end
function Body:card(title, sub, buttonText, press, color)
	local bw = buttonText and (self.w < 460 and 86 or 130) or 0
	local width = self.w - 30 - (bw > 0 and bw + 12 or 0)
	local titleHeight = TextService:GetTextSize(title, 17, U.bold, Vector2.new(width - 4, 1000)).Y + 4
	local subHeight = TextService:GetTextSize(sub, 16, U.regular, Vector2.new(width - 4, 2000)).Y + 5
	local h = math.max(68, titleHeight + subHeight + 22)
	local card = self:row(h, U.white, U.hair)
	U.label(card, 14, 10, width, titleHeight, title, 17, U.navy, U.bold)
	U.label(card, 14, 12 + titleHeight, width, subHeight, sub, 16, U.slate)
	if press then
		U.button(card, self.w - bw - 11, (h - 42) / 2, bw, 42, buttonText, press, color)
	elseif buttonText then
		U.fit(
			U.label(
				card,
				self.w - bw - 11,
				4,
				bw,
				h - 8,
				buttonText,
				15,
				color or U.slate,
				U.medium,
				Enum.TextXAlignment.Center
			)
		)
	end
	return card
end
function Body:bar(fraction)
	local track = self:row(9, U.hair)
	U.box(track, 0, 0, math.clamp(fraction, 0, 1) * self.w, 9, U.sea, 5)
end
return U
