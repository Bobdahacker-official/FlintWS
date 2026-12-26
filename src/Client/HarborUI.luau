-- Shared visual vocabulary for the guest book, order slips and staff desk.
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local TextService = game:GetService("TextService")
local U = {
	navy = Color3.fromHex("112C42"),
	blue = Color3.fromHex("21485C"),
	gold = Color3.fromHex("EAC37D"),
	brass = Color3.fromHex("97612C"),
	slate = Color3.fromHex("4D6170"),
	paper = Color3.fromHex("FCF7ED"),
	white = Color3.fromHex("FFFEFA"),
	hair = Color3.fromHex("DCD5C6"),
	sea = Color3.fromHex("246E64"),
	rose = Color3.fromHex("A7463A"),
	mist = Color3.fromHex("E7EFEA"),
	motion = true,
	sound = true,
	regular = Enum.Font.BuilderSans,
	medium = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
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
		r or 9,
		bg == U.white and U.hair or nil
	)
	U.fit(item, 11, 15)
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
-- The monogram stays visible until the replacement has actually decoded.
function U.brand(p, source, x, y, size)
	local disc = U.box(p, x, y, size, size, U.navy, size / 2, U.gold)
	U.label(
		disc,
		0,
		0,
		size,
		size,
		"A",
		math.floor(size * 0.72),
		U.gold,
		Enum.Font.Garamond,
		Enum.TextXAlignment.Center
	)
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
	local out = U.box(self.frame, 2, self.y, self.w, h, col, col and 10, stroke)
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
	return self:copy(text, 16, U.navy, U.bold)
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
