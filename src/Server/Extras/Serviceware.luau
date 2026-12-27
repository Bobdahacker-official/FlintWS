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
-- Articulated house rigs. A single anchored root carries the uniform.
-- Motor poses rotate about the shoulders, elbows and neck in local space.
local navy, linen, teal, brass, iron, steel = "143047", "fff8e5", "12786f", "ffc567", "273442", "d8e4e4"
local heights = { Prep = 4.12, Grill = 4.68, Fryer = 4.68, Drink = 4.04, Oven = 4.18, Plate = 4.11 }

local function crew(top, station, item)
	local chef = station ~= nil
	local base = top.CFrame * cf(5.75, -2.88, 0) * rot(0, math.pi / 2, 0)
	local body = Instance.new("Model")
	body.Name = "Table service"
	local level = heights[station]
	if chef then
		local facing = if station == "Plate" then -1 else 1
		local offset = if station == "Drink" then 2.6 elseif station == "Fryer" then 1.22 else 0
		base = top.CFrame
			* cf(offset, -3.81, facing * (top.Size.Z / 2 + (if station == "Oven" then 3.15 else 1.43)))
			* rot(0, if facing < 0 then math.pi else 0, 0)
		local eye = if station == "Drink" or station == "Oven"
			then size(5.65, 6.55, -2.23)
			elseif station == "Grill" or station == "Fryer" then size(2.12, 6.93, -6.19)
			else size(3.48, 6.97, -5.49)
		local focus = size(0, (level + 5.38) * 0.5, -1.16)
		body:SetAttribute("ChefCamera", CFrame.lookAt(base * eye, base * focus))
		body:SetAttribute("ChefStation", station)
		if item then
			body:SetAttribute("Dish", item)
		end
	end
	local function part(title, pose, w, h, d, c, shape, anchor, mat)
		return piece(body, title, base * pose, size(w, h, d), c, shape, anchor, mat)
	end
	local function disk(title, x, y, z, d, h, c, anchor)
		return part(title, cf(x, y, z) * rot(0, 0, math.pi / 2), h, d, d, c, cylinder, anchor)
	end
	local function rod(title, start, finish, thickness, c, anchor)
		return part(
			title,
			CFrame.lookAt((start + finish) / 2, finish),
			thickness,
			thickness,
			(finish - start).Magnitude,
			c,
			nil,
			anchor
		)
	end
	local function joint(title, parent, child, pivot, turn, seconds)
		local motor = Instance.new("Motor6D")
		motor.Name = title
		motor.Part0, motor.Part1 = parent, child
		local connection = base * cf(pivot)
		motor.C0 = parent.CFrame:ToObjectSpace(connection)
		motor.C1 = child.CFrame:ToObjectSpace(connection)
		if turn then
			motor:SetAttribute("Travel", motor.C0 * turn)
			motor:SetAttribute("Period", seconds)
		end
		child.Anchored = false
		motor.Parent = parent
	end
	local root = part("HumanoidRootPart", cf(0, 3.23, 0), 1.9, 1.9, 0.8, navy)
	root.Transparency = 1
	body.PrimaryPart = root
	if chef then
		local mount = Instance.new("Attachment")
		mount.Name = "Task light"
		mount.CFrame = cf(0.6, 3.15, -2.57)
		mount.Parent = root
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("ffe5ca")
		light.Range = 6
		light.Brightness = 1.58
		light.Parent = mount
	end
	local skin, hair = if chef then "b6714e" else "d1996f", if chef then "341e1b" else "492519"
	local shirt = if chef then linen else teal
	local torso = part("Torso", cf(0, 3.27, 0), 1.98, 2.02, 1.03, shirt)
	joint("RootJoint", root, torso, size(0, 3.23, 0))
	part("High collar", cf(0, 4.29, 0), 1.42, 0.24, 0.96, linen, nil, torso)
	part("Apron", cf(0, 2.33, -0.55), 1.94, 1.42, 0.09, navy, nil, torso)
	part("Waistband", cf(0, 2.97, -0.56), 2.04, 0.23, 0.13, teal, nil, torso)
	part("Apron rim", cf(0, 1.75, -0.61), 1.94, 0.045, 0.04, brass, nil, torso)
	part("Pocket", cf(0.34, 2.4, -0.613), 0.8, 0.56, 0.07, "204761", nil, torso)
	part("Pocket trim", cf(0.34, 2.62, -0.659), 0.77, 0.035, 0.035, brass, nil, torso)
	part("Jacket piping", cf(0.35, 3.68, -0.524), 0.037, 1.15, 0.032, navy, nil, torso)
	for _, side in { -1, 1 } do
		local title = if side < 0 then "Left" else "Right"
		part(title .. " Leg", cf(side * 0.51, 1.35, 0), 0.96, 2.02, 0.99, navy, nil, root)
		part("Clog", cf(side * 0.51, 0.26, -0.13), 1, 0.52, 1.29, "282b32", nil, root)
		part("Sole", cf(side * 0.51, 0.062, -0.13), 1.01, 0.124, 1.3, "191e24", nil, root)
		part(
			"Kerchief",
			cf(side * 0.38, 4.14, -0.565) * rot(0, 0, side * 0.35),
			0.85,
			0.21,
			0.13,
			if chef then teal else linen,
			nil,
			torso
		)
		for j = 1, 3 do
			part("Brass button", cf(side * 0.48, 2.96 + j * 0.29, -0.553), 0.115, 0.115, 0.082, brass, ball, torso)
		end
	end
	part(
		"Neckerchief knot",
		cf(0, 3.98, -0.65) * rot(0, 0, math.pi / 4),
		0.26,
		0.26,
		0.18,
		if chef then teal else linen,
		nil,
		torso
	)
	part("Neckline", cf(0, 4.45, 0), 0.79, 0.37, 0.71, skin, nil, torso)
	local head = part("Head", cf(0, 5.12, -0.05), 1.66, 1.64, 1.58, skin, ball)
	joint(
		"Neck",
		torso,
		head,
		size(0, 4.4, 0),
		if chef then rot(-0.14, 0.19, -0.035) else rot(-0.19, 0.15, 0.025),
		if chef then 1.22 else 0.86
	)
	part("Hair", cf(0, 5.56, 0.09), 1.79, 0.98, 1.68, hair, ball, head)
	part("Nape", cf(0, 5.23, 0.37), 1.71, 1.35, 1.03, hair, ball, head)
	for _, side in { -1, 1 } do
		part("Ear", cf(side * 0.78, 5.01, 0), 0.27, 0.42, 0.29, skin, ball, head)
		part("Eye", cf(side * 0.255, 5.09, -0.8), 0.147, 0.235, 0.1, "211b20", ball, head)
		part("Catchlight", cf(side * 0.255 + 0.019, 5.14, -0.842), 0.051, 0.057, 0.032, linen, ball, head)
		part(
			"Brow",
			cf(side * 0.27, 5.34, -0.764) * rot(0, -side * 0.28, -0.1 * side),
			0.31,
			0.064,
			0.058,
			hair,
			ball,
			head
		)
		part("Smile", cf(side * 0.096, 4.85, -0.794) * rot(0, 0, side * 0.33), 0.222, 0.057, 0.042, hair, nil, head)
		part("Sideburn", cf(side * 0.702, 5.39, -0.28), 0.239, 0.63, 0.46, hair, ball, head)
	end
	for i = -2, 2 do
		part(
			"Curl",
			cf(i * 0.281, 5.58 + 0.08 * math.sin(i), -0.621 + i * i * 0.045),
			0.55,
			0.45,
			0.47,
			hair,
			ball,
			head
		)
	end
	if chef then
		disk("Band", 0, 5.93, 0, 1.84, 0.46, linen, head)
		disk("Ribbon", 0, 5.76, 0, 1.855, 0.09, teal, head)
		part("Badge", cf(0, 5.82, -0.93) * rot(0, 0, math.pi / 4), 0.19, 0.19, 0.05, brass, nil, head)
		part("Toque", cf(0, 6.39, 0), 2.08, 1.12, 1.99, linen, ball, head)
		for i = 1, 8 do
			local angle = i * math.pi / 4
			part(
				"Pleat",
				cf(math.cos(angle) * 0.728, 6.36, math.sin(angle) * 0.728),
				0.99,
				0.97,
				0.99,
				linen,
				ball,
				head
			)
		end
	else
		part("Bun", cf(0, 5.68, 0.72), 0.94, 0.94, 0.94, hair, ball, head)
		disk("Hair tie", 0, 5.68, 0.72, 0.959, 0.08, teal, head)
	end
	local hands = {}
	local target = level and level + (if level > 4.6 then 0.353 else 0.48) or 3.57
	for _, side in { -1, 1 } do
		local right = side == 1
		local title = if right then "Right" else "Left"
		local shoulder = size(side * 1.21, 3.93, 0)
		local elbow = size(side * 1.45, if chef then 3.83 + (level - 4) * 0.53 else 3.13, -0.86)
		local grip = size(side * (if chef then 0.848 else 1.15), target, if chef then -1.78 else -1.68)
		local function segment(a, b)
			return CFrame.lookAt((a + b) / 2, b)
		end
		local arm =
			part(title .. " Arm", segment(shoulder, elbow), 0.72, 0.7, (elbow - shoulder).Magnitude + 0.34, shirt)
		joint(title .. " Shoulder", torso, arm, shoulder, if chef then rot(0.05, -side * 0.045, 0) else nil, 0.8)
		part("Upper seam", cf(shoulder), 0.733, 0.733, 0.727, shirt, ball, arm)
		part("Cuff", segment(shoulder:Lerp(elbow, 0.83), elbow), 0.77, 0.744, 0.227, navy, nil, arm)
		local lower = part(title .. " Forearm", segment(elbow, grip), 0.56, 0.553, (grip - elbow).Magnitude, skin)
		if chef then
			local chopping = station == "Prep" and right
			joint(
				title .. " Elbow",
				arm,
				lower,
				elbow,
				rot(if chopping then 0.31 else 0.096, if chopping then 0 else side * 0.166, 0),
				if chopping then 0.26 elseif right then 0.54 else 0.79
			)
		else
			joint(title .. " Elbow", arm, lower, elbow)
		end
		part("Elbow", cf(elbow), 0.58, 0.58, 0.58, skin, ball, lower)
		part(title .. " Hand", cf(grip), 0.602, 0.58, 0.61, skin, ball, lower)
		part("Thumb", cf(grip + size(-side * 0.188, 0.13, -0.115)), 0.274, 0.312, 0.253, skin, ball, lower)
		hands[side] = lower
	end
	if chef then
		local z = -2.588
		if station == "Prep" then
			part("Chopping board", cf(0, 4.06, z), 1.554, 0.12, 1.973, "bf794c")
			for i = 0, 4 do
				part("Cucumber", cf(-0.53 + 0.237 * i, 4.31, z), 0.2, 0.38, 0.38, basil, cylinder)
				part("Slice", cf(-0.424 + 0.237 * i, 4.31, z), 0.014, 0.288, 0.288, "d3e58b", cylinder)
			end
			local knife = cf(0.526, level + 0.266, z) * rot(0, 0.44, 0)
			part("Knife", knife, 0.069, 0.48, 1.062, steel, nil, hands[1], Enum.Material.Metal)
			part("Grip", knife * cf(0, 0.164, 0.873), 0.14, 0.169, 0.938, iron, nil, hands[1])
		else
			if station == "Grill" then
				disk("Skillet", 0, level - 0.072, z, 2.1, 0.144, iron)
				disk("Steel rim", 0, level + 0.027, z, 2.14, 0.064, steel)
				disk("Pan interior", 0, level + 0.053, z, 2.025, 0.037, iron)
				part("Spoon", cf(-1.61, 4.616, z), 0.36, 0.152, 0.483, steel, ball)
				part("Spoon handle", cf(-1.61, 4.614, z - 0.744), 0.11, 0.079, 1.146, steel)
			elseif station == "Plate" then
				disk("Dinner plate", 0, 4.058, z, 2.09, 0.116, linen)
			elseif station == "Oven" then
				z = -2.1
				part("Pullout shelf", cf(0, 4.016, z), 2.9, 0.088, 2.046, steel)
				part("Baking sheet", cf(0, 4.12, z), 2.53, 0.12, 1.91, iron)
			elseif station == "Fryer" then
				z = -2.89
			else
				z = -2.077
				disk("Coaster", 0, 4.02, z, 0.92, 0.04, teal)
			end
			if item then
				dish(
					body,
					base * cf(0, level + (if station == "Grill" then 0.08 else 0.018), z),
					item,
					nil,
					if station == "Drink" then 1.06 else 1.26
				)
			end
			for _, side in { -1, 1 } do
				local hold = hands[side]
				local start = size(side * 0.955, target + 0.135, -1.52)
				local tip = size(side * 0.416, level + 0.14, z)
				if station == "Drink" then
					tip = size(side * 0.19, level + 0.788, z)
					start = size(side * 1.105, target - 0.08, -1.68)
				end
				rod("Handle", start, start:Lerp(tip, 0.45), 0.133, navy, hold)
				rod("Shaft", start:Lerp(tip, 0.45), tip, 0.084, steel, hold)
				if station == "Drink" then
					part("Stirrer", cf(tip), 0.103, 0.44, 0.1, steel, ball, hold)
				elseif side == 1 then
					part("Spatula", cf(tip) * rot(0, 0.45, 0), 0.59, 0.08, 0.513, steel, nil, hold)
				else
					part("Basting spoon", cf(tip), 0.381, 0.168, 0.512, steel, ball, hold)
				end
			end
		end
	else
		part("Tray", cf(0, 3.91, -1.68), 3.13, 0.117, 1.55, brass)
		part("Liner", cf(0, 3.985, -1.68), 3.01, 0.047, 1.46, navy)
		for i = -1, 1 do
			disk("Glass", i * 0.858, 4.34, -1.64, 0.565, 0.664, "c7e2eb").Transparency = 0.49
			disk("Water", i * 0.858, 4.286, -1.64, 0.507, 0.5, "79cdd1")
			part("Lemon", cf(i * 0.858 + 0.23, 4.69, -1.64), 0.09, 0.336, 0.336, lemon, cylinder)
		end
	end
	local human = Instance.new("Humanoid")
	human.DisplayName = if chef then "Chef Remy" else "Jules"
	human.RequiresNeck = false
	human.EvaluateStateMachine = false
	human.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	human.Parent = body
	return body
end
Serviceware.crew = crew

local wardrobe = {
	Maya = { "be7c54", "4b2c29", "31837b" },
	Hugo = { "efb888", "844326", "a04837" },
	Nia = { "8e513d", "271d22", "dc9d48" },
	Finn = { "dfa173", "613923", "40688c" },
}
function Serviceware.person(top, name, station, item)
	if name == "Jules" or station then
		clear(top, "Table service")
		local person = crew(top, station, item)
		person.Parent = top
		return person
	end
	local label = "Regular"
	clear(top, label)
	if not name then
		return
	end
	local palette = wardrobe[name]
	local skin, hair, shirt = palette[1], palette[2], palette[3]
	local body = Instance.new("Model")
	body.Name = label
	local base = top.CFrame * cf(-1.86, -2.88, 3.77)
	local y = 2.95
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
		part("Lap", x, -1.1, -0.47, 0.82, 0.68, 1.76, navy)
		part("Knee", x, -1.86, -1.07, 0.82, 1.6, 0.66, navy)
		part("Shoe", x, -y + 0.2, -1.18, 0.85, 0.4, 1.09, "322730")
	end
	body.Parent = top
	return body
end

return Serviceware
