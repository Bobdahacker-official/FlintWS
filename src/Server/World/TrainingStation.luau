-- Service school on the public promenade, north of the terrace.
return function(root)
	local site = Instance.new("Model")
	site.Name = "Service school"
	local V, C, R = Vector3.new, CFrame.new, CFrame.Angles
	local base = C(-108, 0, -54.5)
	local M = Enum.Material
	local navy, teal, wood, cream, gold, light, ink, copper =
		Color3.fromHex("112F41"),
		Color3.fromHex("246862"),
		Color3.fromHex("925534"),
		Color3.fromHex("FFF1CE"),
		Color3.fromHex("CB9348"),
		Color3.fromHex("FFE5AE"),
		Color3.fromHex("152630"),
		Color3.fromHex("BE5D43")
	local function piece(label, x, y, z, w, h, d, color, material, solid, rotation)
		local p = Instance.new("Part")
		p.Name = label
		p.Size = V(w, h, d)
		p.Anchored = true
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CFrame = base * C(x, y, z) * (rotation or CFrame.identity)
		p.Color = color
		p.Material = material or M.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = site
		return p
	end
	local function disk(label, x, y, z, d, h, color, material)
		local p = piece(label, x, y, z, h, d, d, color, material, false, R(0, 0, math.pi / 2))
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function sign(x, y, z, w, h, label, background, fg)
		local p = piece(label, x, y, z, w, h, 0.14, background, M.Wood)
		local surface = Instance.new("SurfaceGui")
		surface.CanvasSize = Vector2.new(w * 75, h * 75)
		surface.Face = Enum.NormalId.Back
		surface.LightInfluence = 0.15
		surface.Parent = p
		local t = Instance.new("TextLabel")
		t.FontFace = Font.fromEnum(Enum.Font.GothamBold)
		t.Size = UDim2.fromScale(0.9, 0.72)
		t.Position = UDim2.fromScale(0.05, 0.14)
		t.TextScaled = true
		t.TextColor3 = fg
		t.BackgroundTransparency = 1
		t.Text = label
		t.Parent = surface
		return p
	end
	local function prompt(part, id, title)
		local node = Instance.new("ProximityPrompt")
		node.Name = "Training"
		node.ActionText = "Practice"
		node.ObjectText = title
		node.HoldDuration = 0.15
		node.MaxActivationDistance = 8
		node.RequiresLineOfSight = false
		node:SetAttribute("Action", "Training")
		node:SetAttribute("Id", id)
		node.Parent = part
	end
	for _, x in { -17, 17 } do
		for _, z in { -14, 14 } do
			piece("Pier post", x, 6.9, z, 0.72, 13.8, 0.72, wood, M.Wood, true)
			piece("Brass shoe", x, 0.51, z, 0.84, 1.02, 0.84, gold, M.Metal)
			piece("Cornice", x, 13.32, z, 1.14, 0.45, 1.14, gold, M.Metal)
		end
		piece("Eaves", x, 14.14, 0, 0.85, 0.68, 30.8, navy, M.Wood, true)
	end
	for _, z in { -14, 14 } do
		piece("Crossbeam", 0, 14.14, z, 33.14, 0.67, 0.76, navy, M.Wood, true)
	end
	for k = -8, 8 do
		local color = k % 2 == 0 and teal or cream
		piece("Awning", k * 2.16, 14.66, 0, 2.16, 0.36, 31.6, color, M.Fabric, true)
		piece("Canvas drop", k * 2.16, 14.04, 15.65, 2.16, 0.88, 0.3, color, M.Fabric)
	end
	for _, x in { -11, 0, 11 } do
		for _, z in { -8, 7 } do
			disk("Pendant stem", x, 13.5, z, 0.12, 1.96, gold, M.Metal)
			disk("Enamel shade", x, 12.35, z, 2.55, 0.34, navy, M.Metal)
			local bulb = disk("Frosted lens", x, 12.07, z, 1.78, 0.22, light, M.Neon)
			local lamp = Instance.new("PointLight")
			lamp.Brightness = 1.15
			lamp.Range = 16
			lamp.Color = light
			lamp.Parent = bulb
		end
	end
	for _, x in { -9, 9 } do
		piece("Bracket", x, 13.03, 14, 0.14, 1.54, 0.14, gold, M.Metal)
	end
	piece("Sign frame", 0, 10.95, 14, 24, 2.84, 0.38, gold, M.Metal)
	sign(0, 10.95, 14.27, 23.5, 2.42, "ATLANTIC   /   STAFF TRAINING", navy, light)
	piece("Back rail", 0, 2, -14, 33.2, 4, 0.58, navy, M.WoodPlanks, true)
	piece("Rail cap", 0, 4.12, -14, 33.32, 0.24, 0.72, gold, M.Metal)
	local function counter(x, z, id, label)
		piece("Plinth", x, 0.14, z, 7.6, 0.28, 3.7, gold, M.Metal, true)
		piece("Joinery", x, 1.72, z, 7.3, 2.88, 3.4, wood, M.WoodPlanks, true)
		for i = -6, 6 do
			piece("Wainscot", x + i * 0.55, 1.72, z + 1.76, 0.47, 2.68, 0.12, teal, M.Wood)
		end
		piece("Stone lip", x, 3.34, z, 8, 0.36, 4, cream, M.Marble, true)
		piece("Trim", x, 3.1, z + 1.83, 7.46, 0.11, 0.14, gold, M.Metal)
		local plaque = sign(x, 1.83, z + 1.9, 6.4, 1.22, label, navy, light)
		prompt(plaque, id, label)
	end
	counter(0, -10, "Training", "TRAINER'S DESK")
	counter(-12, 0, "Welcome", "1   WELCOME")
	counter(12, 0, "Order", "2   REGISTER")
	-- Slate attendance book, brass spine and two ruled pages.
	piece("Ledger", 0, 3.6, -10, 4.31, 0.16, 2.85, navy, M.Fabric)
	for _, side in { -1, 1 } do
		piece("Roster", side, 3.76, -10, 1.87, 0.16, 2.52, cream)
		for i = 0, 6 do
			piece("Rule", side, 3.852, -10.9 + i * 0.3, 1.59, 0.023, 0.036, teal)
		end
		piece("Signpost", side * 5, 5.76, -14, 0.28, 3.04, 0.3, gold, M.Metal)
	end
	piece("Binding", 0, 3.79, -10, 0.13, 0.22, 2.83, gold, M.Metal)
	sign(0, 7.32, -13.77, 13.6, 2.44, "CHECK IN HERE", teal, cream)
	disk("Bell base", -12, 3.65, 0, 2.28, 0.26, ink, M.Metal)
	disk("Bell rim", -12, 3.87, 0, 2.01, 0.18, gold, M.Metal)
	piece("Bell dome", -12, 3.98, 0, 1.86, 1.06, 1.86, gold, M.Metal).Shape = Enum.PartType.Ball
	disk("Plunger", -12, 4.57, 0, 0.17, 0.29, ink, M.Metal)
	disk("Knob", -12, 4.79, 0, 0.54, 0.15, gold, M.Metal)
	for i = 0, 2 do
		piece("Menu folio", -9.48, 3.59 + i * 0.14, 0, 1.68, 0.14, 2.14, i % 2 == 0 and copper or navy, M.Fabric)
	end
	piece("Till stand", 12, 3.97, -0.67, 1.1, 0.9, 0.76, ink, M.Metal)
	piece("POS", 12, 5.06, -0.65, 4.62, 2.29, 0.48, ink, M.Metal)
	sign(12, 5.05, -0.33, 4.18, 1.95, "NEW ORDER", teal, light)
	piece("Keypad", 12, 3.67, 0.78, 4.51, 0.3, 1.42, navy)
	for i = -4, 4 do
		for j = 0, 2 do
			piece("Key", 12 + i * 0.46, 3.87, 0.33 + j * 0.43, 0.37, 0.1, 0.32, i == 4 and copper or cream)
		end
	end
	-- This table is reserved for practice and has no link to the dining queue.
	disk("Foot", 0, 0.17, 10, 3.1, 0.34, navy, M.Metal)
	disk("Column", 0, 1.54, 10, 0.76, 2.4, gold, M.Metal)
	local tableTop = piece("Service table", 0, 2.96, 10, 7, 0.44, 4.38, cream, M.Marble, true)
	prompt(tableTop, "Serve", "3   DELIVERY")
	piece("Runner", 0, 3.21, 10, 1.4, 0.06, 4.31, teal, M.Fabric)
	for _, x in { -2, 2 } do
		disk("Charger", x, 3.24, 10, 1.87, 0.12, gold, M.Metal)
		disk("Plate", x, 3.35, 10, 1.68, 0.1, cream)
		piece("Napkin", x, 3.47, 10, 0.63, 0.14, 1.32, copper, M.Fabric)
		for _, offset in { -1.04, 1.04 } do
			piece("Cutlery", x + offset, 3.23, 10, 0.12, 0.1, 1.31, ink, M.Metal)
		end
	end
	piece("Stand", 0, 3.75, 10, 0.21, 1.02, 0.21, gold, M.Metal)
	sign(0, 4.43, 10.19, 2.6, 1.35, "3   SERVE", navy, light)
	site.Parent = root
	return site
end
