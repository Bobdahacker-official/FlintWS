-- Miniatures use the plate centre as their origin. A carried order is a single
-- massless assembly attached to the torso, never a droppable backpack tool.
local cf, rot, size = CFrame.new, CFrame.Angles, Vector3.new
local cylinder, ball = Enum.PartType.Cylinder, Enum.PartType.Ball
local cream, gold, basil, lemon = "fff4d8", "ebae48", "599049", "ffe477"
local function piece(model, name, pose, dimensions, color, shape, anchor, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, dimensions, pose
	p.Color = Color3.fromHex(color)
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.Massless = anchor == nil, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	if anchor then
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = anchor, p, p
	end
	p.Parent = model
	return p
end

local function dish(model, base, item, anchor, scale)
	local function part(name, x, y, z, w, h, d, c, shape, angle)
		return piece(
			model,
			name,
			base * cf(x * scale, y * scale, z * scale) * (angle or CFrame.identity),
			size(w, h, d) * scale,
			c,
			shape,
			anchor
		)
	end
	local function disc(name, x, y, z, d, h, color)
		return part(name, x, y, z, h, d, d, color, cylinder, rot(0, 0, math.pi / 2))
	end
	local function dollop(color, y)
		part("Garnish", 0, y, 0, 0.36, 0.18, 0.33, color, ball)
	end
	if item == "lime" or item == "tea" or item == "latte" then
		local color = if item == "lime" then "b4d775" elseif item == "tea" then "d88436" else "865337"
		local cup = disc("Glass", 0, 0.39, 0, 0.52, 0.78, cream)
		cup.Transparency = if item == "latte" then 0 else 0.58
		disc("Drink", 0, 0.4, 0, 0.46, 0.76, color)
		if item == "latte" then
			disc("Milk foam", 0, 0.79, 0, 0.34, 0.04, "f6d9b4")
			part("Handle", 0.32, 0.45, 0, 0.26, 0.34, 0.13, cream, ball)
		else
			part("Straw", 0.08, 0.92, 0, 0.055, 0.48, 0.055, cream, nil, rot(0, 0, -0.26))
			part("Fruit wheel", -0.22, 0.79, 0, 0.07, 0.33, 0.33, item == "lime" and basil or "ffaf7a", cylinder)
		end
	elseif item == "chowder" then
		disc("Porcelain bowl", 0, 0.14, 0, 1.06, 0.28, cream)
		disc("Chowder", 0, 0.286, 0, 0.93, 0.032, "ecc887")
		for i = 1, 6 do
			part(
				"Chives",
				math.cos(i) * 0.29,
				0.31,
				math.sin(i) * 0.28,
				0.12,
				0.05,
				0.08,
				i % 2 == 0 and basil or "bb673b",
				nil,
				rot(0, i, 0)
			)
		end
	elseif item == "pie" or item == "cake" then
		disc("Crust", 0, 0.055, 0, 0.9, 0.11, item == "pie" and "b87947" or "593329")
		disc("Filling", 0, 0.24, 0, 0.86, 0.27, item == "pie" and "dbea90" or "6a3627")
		disc("Glaze", 0, 0.4, 0, 0.88, 0.05, item == "pie" and "e8f7c1" or "47231c")
		dollop(cream, 0.48)
		part("Berry", 0.16, 0.55, 0, 0.15, 0.16, 0.15, "b53239", ball)
	elseif item == "corn" then
		for i = -3, 3 do
			part("Grilled corn", i * 0.145, 0.215, 0, 0.15, 0.42, 0.42, i % 2 == 0 and lemon or gold, cylinder)
		end
		part("Butter", 0, 0.438, 0, 0.23, 0.08, 0.18, cream)
	elseif item == "fries" or item == "cod" then
		local offset = if item == "cod" then 0.27 else 0
		for i = 1, 9 do
			part(
				"Sea salt fry",
				offset + (i % 3 - 1) * 0.12,
				0.06 + math.floor((i - 1) / 3) * 0.10,
				0,
				0.10,
				0.11,
				0.86,
				if i % 2 == 0 then lemon else gold,
				nil,
				rot(0, math.sin(i * 5) * 0.6, 0)
			)
		end
		if item == "cod" then
			part("Beer battered cod", -0.29, 0.16, 0, 0.54, 0.33, 1.02, "ca8337", ball)
		end
	elseif item == "potato" then
		part("Baked potato", 0, 0.22, 0, 1, 0.46, 0.65, "a86332", ball)
		dollop(cream, 0.44)
		part("Chives", 0.08, 0.53, 0, 0.25, 0.04, 0.09, basil)
	elseif item == "tomato" then
		part("Sourdough", 0, 0.08, 0, 1.09, 0.16, 0.6, "d49851")
		for i = -1, 1 do
			disc("Tomato", i * 0.32, 0.21, 0, 0.34, 0.1, "de5139")
		end
		part("Basil", 0.09, 0.29, 0, 0.26, 0.09, 0.16, basil, ball)
	elseif item == "calamari" then
		for i = 1, 5 do
			local x, z = math.cos(i * 1.257) * 0.36, math.sin(i * 1.257) * 0.36
			disc("Calamari", x, 0.09, z, 0.41, 0.18, gold)
			disc("Centre", x, 0.18, z, 0.19, 0.03, cream)
		end
		dollop(cream, 0.11)
	elseif item == "lobster" then
		for i = 1, 5 do
			local width = 0.8 - i * 0.075
			part("Tail", 0, 0.13, (i - 3) * 0.19, width, 0.35, 0.31, "ed5937", ball)
			part("Garlic butter", 0, 0.25, (i - 3) * 0.19, width * 0.64, 0.16, 0.23, cream, ball)
		end
	else
		local fish, filet = item == "salmon", item == "filet"
		if filet then
			disc("Filet", 0, 0.19, 0, 0.79, 0.38, "84432f")
		else
			part(
				"Grill",
				0,
				0.16,
				0,
				1.1,
				0.32,
				0.63,
				fish and "f38856" or "934729",
				fish and Enum.PartType.Block or ball
			)
		end
		for i = -1, 1 do
			part("Sear", 0, filet and 0.384 or 0.32, i * 0.135, 0.65, 0.025, 0.04, "623123", nil, rot(0, 0.16, 0))
		end
		disc("Lemon", 0.08, 0.065, 0.435, 0.26, 0.11, lemon)
		part("Watercress", -0.24, 0.08, 0.4, 0.39, 0.16, 0.19, basil, ball)
	end
end

local function clear(parent, name)
	local child = parent:FindFirstChild(name)
	if child then
		child:Destroy()
	end
end

local Serviceware = {}
function Serviceware.plate(top, items)
	clear(top, "Supper")
	if not items then
		return
	end
	local food = Instance.new("Model")
	food.Name = "Supper"
	local rows = math.ceil(#items / 4)
	local scale = if rows == 1 then 1 else 0.57
	for i, id in items do
		local x, z = if i % 2 == 0 then 1.86 else -1.86, if (i - 1) % 4 < 2 then 1.10 else -1.10
		if rows > 1 then
			x += (math.floor((i - 1) / 4) - (rows - 1) / 2) * 0.69
		end
		dish(food, top.CFrame * cf(x, 0.21, z), id, nil, scale)
	end
	food.Parent = top
end

local function makeTray(pose, items, root)
	local tray = Instance.new("Model")
	tray.Name = "Waiter's tray"

	piece(tray, "Gold lip", pose, size(3.1, 0.12, 1.88), "d4a35c", nil, root, Enum.Material.Metal)
	piece(tray, "Liner", pose * cf(0, 0.07, 0), size(3, 0.04, 1.8), "163649", nil, root)
	local cols = math.ceil(math.sqrt(#items * 1.5))
	cols = math.min(cols, #items)
	local rows = math.ceil(#items / cols)
	local step = math.min(2.88 / cols, 1.78 / rows)
	for i, id in items do
		local x = ((i - 1) % cols - (cols - 1) / 2) * step
		local z = (math.floor((i - 1) / cols) - (rows - 1) / 2) * step
		local p = pose * cf(x, 0.12, z)
		piece(tray, "China", p * rot(0, 0, math.pi / 2), size(0.065, step * 0.94, step * 0.94), cream, cylinder, root)
		dish(tray, p * cf(0, 0.036, 0), id, root, step * 0.69)
	end
	return tray
end

-- Show the oldest three tickets under the heat lamps. Reuse each assembly
-- until the queue advances, including when a server returns a tray.
function Serviceware.display(counter, tickets)
	local ready = {}
	for _, t in tickets do
		if t.stage == "Ready" then
			table.insert(ready, t)
		end
	end
	table.sort(ready, function(a, b)
		return a.id < b.id
	end)
	for i = 1, 3 do
		local name = "Lamp " .. i
		local old = counter:FindFirstChild(name)
		local t = ready[i]
		if old and (not t or t.id ~= old:GetAttribute("Ticket")) then
			old:Destroy()
			old = nil
		end
		if t and not old then
			local pose = counter.CFrame * cf((i - 2) * 6, counter.Size.Y / 2 + 0.06, 0.8)
			local tray = makeTray(pose, t.items, nil)
			tray.Name = name
			tray:SetAttribute("Ticket", t.id)
			local slip = piece(tray, "Check", pose * cf(0, 0.35, 1.04), size(1.64, 0.82, 0.06), cream)
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Back
			gui.CanvasSize = Vector2.new(240, 120)
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.FontFace = Font.fromEnum(Enum.Font.GothamBold)
			label.TextColor3 = Color3.fromHex("163649")
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.Text = "Table " .. t.tableId
			label.Parent = gui
			gui.Parent = slip
			tray.Parent = counter
		end
	end
end

function Serviceware.carry(player, items)
	local char = player.Character
	if not char then
		return
	end
	clear(char, "Waiter's tray")
	char:SetAttribute("AtlanticTray", nil)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not items or #items == 0 then
		return
	end
	local tray = makeTray(root.CFrame * cf(0, 0.05, -1.73), items, root)
	tray.Parent = char
	char:SetAttribute("AtlanticTray", true)
end
Serviceware.piece = piece
-- Floor-relative poses for the four regulars and the relief server.
local wardrobe = {
	Maya = { "be7c54", "4b2c29", "31837b" },
	Hugo = { "efb888", "844326", "a04837" },
	Nia = { "8e513d", "271d22", "dc9d48" },
	Finn = { "dfa173", "613923", "40688c" },
	Remy = { "a66949", "291f1a", "fff4d8" },
	Jules = { "c58a60", "2c2220", "f9eed8" },
}
function Serviceware.person(top, name, station)
	local staff = name == "Jules" or station ~= nil
	local label = if staff then "Table service" else "Regular"
	clear(top, label)
	if not name then
		return
	end
	local palette = wardrobe[name]
	local skin, hair, shirt = palette[1], palette[2], palette[3]
	local body = Instance.new("Model")
	body.Name = label
	local base = top.CFrame * (if staff then cf(5.75, -2.88, 0) * rot(0, math.pi / 2, 0) else cf(-1.86, -2.88, 3.77))
	if station then
		local reverse = station == "Plate"
		base = top.CFrame
			* cf(0, -3.81, (reverse and -1 or 1) * (top.Size.Z / 2 + 1.97))
			* rot(0, reverse and math.pi or 0, 0)
	end
	local y = if staff then 3 else 2.95
	local function part(title, x, h, z, w, t, d, color, shape, pitch, roll)
		return piece(body, title, base * cf(x, y + h, z) * rot(pitch or 0, 0, roll or 0), size(w, t, d), color, shape)
	end
	local navy = "183549"
	part("Shirt", 0, 0, 0, 1.82, 1.86, 0.94, shirt)
	part("Collar", 0, 0.91, 0, 1.04, 0.16, 0.85, cream)
	part("Neck", 0, 1, 0, 0.65, 0.3, 0.6, skin)
	part("Head", 0, 1.68, 0, 1.46, 1.47, 1.36, skin, ball)
	part("Hair", 0, 2.12, 0.09, 1.59, 0.83, 1.46, hair, ball)
	part("Fringe", -0.31, 2.09, -0.48, 0.94, 0.34, 0.43, hair, ball, nil, 0.24)
	part("Nape", 0, 1.78, 0.37, 1.54, 1.15, 0.88, hair, ball)
	if name == "Maya" or name == "Nia" then
		part("Bun", 0, 2.36, 0.5, 0.85, 0.78, 0.85, hair, ball)
	end
	for _, sign in { -1, 1 } do
		part("Eye", sign * 0.239, 1.69, -0.644, 0.092, 0.158, 0.061, "231c20", ball)
		part("Smile", sign * 0.087, 1.47, -0.647, 0.19, 0.047, 0.042, "66352d", nil, nil, sign * 0.26)
		part("Ear", sign * 0.7, 1.64, 0, 0.19, 0.33, 0.24, skin, ball)
		part("Sleeve", sign * 1.18, 0.33, -0.07, 0.57, 1.16, 0.73, shirt, nil, 0.13)
		part("Cuff", sign * 1.18, -0.13, -0.15, 0.59, 0.18, 0.77, cream, nil, 0.13)
		part("Forearm", sign * 1.18, -0.11, -0.86, 0.52, 0.53, 1.05, skin, nil, 0.21)
		part("Hand", sign * 1.18, 0.03, -1.47, 0.56, 0.55, 0.55, skin, ball)
		local x = sign * 0.46
		if staff then
			part("Trousers", x, -1.8, 0, 0.82, 1.86, 0.85, navy)
		else
			part("Lap", x, -1.1, -0.47, 0.82, 0.68, 1.76, navy)
			part("Knee", x, -1.86, -1.07, 0.82, 1.6, 0.66, navy)
		end
		part("Shoe", x, -y + 0.2, staff and -0.12 or -1.18, 0.85, 0.4, 1.09, "322730")
	end
	if staff then
		part("Apron", 0, -0.36, -0.49, 1.68, 1.96, 0.09, navy)
		part("Sash", 0, -0.38, -0.55, 1.75, 0.12, 0.05, gold)
		part("Pin", 0.54, 0.41, -0.555, 0.43, 0.18, 0.04, gold)
		if station then
			part("Toque band", 0, 2.24, 0, 1.62, 0.35, 1.49, cream)
			part("Toque", 0, 2.58, 0, 1.97, 0.87, 1.77, cream, ball)
			for _, hand in { -1, 1 } do
				part("Utensil", hand * 1.18, 0.64, -1.46, 0.09, 1.54, 0.09, "b1bfc4", nil, -0.22)
				part("Spoon", hand * 1.18, 1.5, -1.65, 0.32, 0.56, 0.13, "dbe5e4", ball, -0.22)
			end
		else
			part("Tray", 0, 0.34, -1.58, 3.1, 0.1, 1.48, gold)
			part("Liner", 0, 0.4, -1.58, 3, 0.04, 1.4, navy)
		end
	end
	body.Parent = top
	return body
end

return Serviceware
