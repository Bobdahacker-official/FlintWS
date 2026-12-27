-- All dimensions are studs. The lobby faces south (+Z), service faces north.
-- Runs both during packaging and when starting from source in Studio.
return function(workspace, lighting)
	local old = workspace:FindFirstChild("Atlantic")
	if old then
		return old
	end
	local V, CF, angles = Vector3.new, CFrame.new, CFrame.Angles
	local rgb, pi = Color3.fromRGB, math.pi
	local function turn(a)
		return angles(0, a, 0)
	end
	local function object(class, parent, name, properties)
		local obj = Instance.new(class)
		obj.Name = name
		if properties then
			for key, value in properties do
				obj[key] = value
			end
		end
		obj.Parent = parent
		return obj
	end
	local function model(parent, name)
		return object("Model", parent, name)
	end
	local root = model(workspace, "Atlantic")
	local sea = model(root, "Harbor")
	local pier = model(root, "Promenade")
	local shell = model(root, "Pavilion")
	local hall = model(root, "Dining")
	local lobby = model(root, "Reception")
	local vip = model(root, "Mezzanine")
	local kitchen = model(root, "Galley")
	local office = model(root, "Harbormaster")
	local logic = model(root, "Boundaries")
	local doors = model(root, "Doors")

	local mat = Enum.Material
	local metal, wood, plank, marble, slate = mat.Metal, mat.Wood, mat.WoodPlanks, mat.Marble, mat.Slate
	local neon, fabric, smooth, glass = mat.Neon, mat.Fabric, mat.SmoothPlastic, mat.Glass
	local navy, ink, teal, lagoon = rgb(18, 45, 61), rgb(17, 28, 38), rgb(34, 92, 97), rgb(51, 139, 144)
	local brass, gold, honey, glow = rgb(181, 132, 64), rgb(236, 193, 115), rgb(251, 189, 103), rgb(255, 225, 166)
	local ivory, linen, sand, stone = rgb(253, 245, 225), rgb(232, 217, 189), rgb(203, 178, 137), rgb(142, 143, 133)
	local oak, walnut, cedar, coffee = rgb(168, 110, 68), rgb(102, 63, 42), rgb(136, 81, 51), rgb(62, 41, 34)
	local steel, aluminum, coal = rgb(153, 168, 170), rgb(203, 214, 211), rgb(49, 60, 63)
	local coral, red, leaf, mint = rgb(235, 122, 85), rgb(150, 56, 45), rgb(45, 99, 75), rgb(103, 152, 112)
	local pane = rgb(165, 218, 219)

	local function block(parent, name, cf, w, h, d, color, material, solid, alpha, class)
		local p = Instance.new(class or "Part")
		p.Name = name
		p.Anchored = true
		p.Size = V(w, h, d)
		p.CFrame = cf
		p.Color = color
		p.Material = material or smooth
		p.CanCollide = solid ~= false
		p.CanTouch = class == "Seat" or class == "SpawnLocation"
		if alpha then
			p.Transparency = alpha
		end
		if alpha or h < 0.18 or material == neon then
			p.CastShadow = false
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end
	local function ball(parent, name, cf, w, h, d, color, material, alpha)
		local p = block(parent, name, cf, w, h, d, color, material, false, alpha)
		p.Shape = Enum.PartType.Ball
		return p
	end
	local function drum(parent, name, cf, diameter, h, color, material, solid)
		local p = block(parent, name, cf * angles(0, 0, pi / 2), h, diameter, diameter, color, material, solid == true)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function rod(parent, name, a, b, r, color, material, solid)
		local p = block(
			parent,
			name,
			CFrame.lookAt((a + b) * 0.5, b) * turn(pi / 2),
			(a - b).Magnitude,
			r * 2,
			r * 2,
			color,
			material,
			solid == true
		)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function light(p, color, brightness, range, spot)
		local lamp = object(spot and "SpotLight" or "PointLight", p, "Warmth", {
			Brightness = brightness,
			Range = range,
			Color = color,
			Shadows = false,
		})
		if spot then
			lamp.Face = Enum.NormalId.Bottom
			lamp.Angle = 114
		end
		return lamp
	end
	local function hidden(label, key, value, cf, w, h, d)
		local p = block(logic, label, cf, w, h, d, navy, smooth, false, 1)
		p.CanQuery = false
		p:SetAttribute(key, value)
		return p
	end
	local function prompt(p, action, title, subject, id, range)
		local pp = object("ProximityPrompt", p, action, {
			ActionText = title,
			ObjectText = subject,
			HoldDuration = 0.12,
			MaxActivationDistance = range or 9,
			RequiresLineOfSight = false,
			Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton,
		})
		pp:SetAttribute("Action", action)
		if id then
			pp:SetAttribute("Id", id)
		end
		return pp
	end
	local function face(p, slot)
		local gui = object("SurfaceGui", p, "Lettering", {
			Face = Enum.NormalId.Front,
			CanvasSize = Vector2.new(math.floor(p.Size.X * 72), math.floor(p.Size.Y * 72)),
			LightInfluence = 0.2,
			MaxDistance = 220,
			ClipsDescendants = true,
		})
		if slot then
			local image = object("ImageLabel", gui, "HouseArt", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 9,
				Visible = false,
				ScaleType = Enum.ScaleType.Crop,
			})
			image:SetAttribute("ImageSlot", slot)
		end
		return gui
	end
	local function typeLine(gui, text, color, y, size, font)
		return object("TextLabel", gui, "Inscription", {
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.04, y),
			Size = UDim2.fromScale(0.92, size),
			FontFace = Font.fromEnum(font or Enum.Font.GothamBold),
			Text = text,
			TextColor3 = color,
			TextScaled = true,
			TextStrokeTransparency = 1,
			ZIndex = 3,
		})
	end
	local function sign(parent, cf, w, h, text, color, bg, slot)
		block(parent, "Gilt rim", cf * CF(0, 0, 0.10), w + 0.22, h + 0.22, 0.14, brass, metal, false)
		local p = block(parent, "Enamel", cf, w, h, 0.10, bg or navy, smooth, false)
		typeLine(face(p, slot), text, color or ivory, 0.14, 0.72)
		return p
	end
	local function art(parent, cf, w, h, index)
		block(parent, "Gallery frame", cf, w + 0.6, h + 0.6, 0.26, walnut, wood, false)
		block(parent, "Mat", cf * CF(0, 0, -0.17), w + 0.27, h + 0.27, 0.12, ivory, smooth, false)
		local p = block(parent, "Coast study", cf * CF(0, 0, -0.29), w, h, 0.14, navy, smooth, false)
		local gui = face(p, "Frame")
		local palettes = {
			{ rgb(252, 200, 150), red, navy, teal },
			{ pane, ivory, teal, navy },
			{ rgb(222, 164, 139), gold, coffee, navy },
		}
		local palette = palettes[index % 3 + 1]
		local function shape(name, x, y, width, height, c, z)
			return object("Frame", gui, name, {
				BorderSizePixel = 0,
				Position = UDim2.fromScale(x, y),
				Size = UDim2.fromScale(width, height),
				BackgroundColor3 = c,
				ZIndex = z or 1,
			})
		end
		shape("Sky", 0, 0, 1, 1, palette[1])
		local sun = shape("Sun", index % 2 == 0 and 0.20 or 0.62, 0.14, 0.3 * h / w, 0.3, palette[2], 2)
		object("UICorner", sun, "Orbit", { CornerRadius = UDim.new(1, 0) })
		for i = 0, 39 do
			local y = math.min(0.64, 0.38 + i / 85, 0.9 - i / 80)
			shape("Cape", i / 40, y, 0.026, 0.66 - y, palette[4], 3)
		end
		shape("Sea", 0, 0.62, 1, 0.38, palette[3], 5)
		for i = 1, 7 do
			shape("Foam", (0.15 * i) % 0.96, 0.61 + i * 0.045, 0.11 + i % 3 * 0.07, 0.009, linen, 6)
		end
		shape("Beacon", 0.18, 0.24, 0.046, 0.24, ivory, 4)
		shape("Lantern", 0.174, 0.215, 0.058, 0.045, red, 5)
	end
	local planting = require(script.Parent.Botany)
	local planter = planting.planter
	local function seat(parent, cf, c, tableNumber)
		local chair = model(parent, "Chair")
		local seatPart = block(chair, "Seat", cf * CF(0, 1.36, 0), 2.6, 0.42, 2.36, c, fabric, true, nil, "Seat")
		if tableNumber then
			seatPart:SetAttribute("TableId", tableNumber)
			if tableNumber >= 25 then
				seatPart:SetAttribute("VIP", true)
			end
		end
		for _, x in { -1.06, 1.06 } do
			block(chair, "Trestle", cf * CF(x, 0.57, 0), 0.22, 1.14, 2.02, walnut, wood, false)
			block(chair, "Stile", cf * CF(x, 2.37, 1.12), 0.19, 1.94, 0.2, walnut, wood, false)
		end
		block(chair, "Backrest", cf * CF(0, 2.64, 1.21), 2.62, 1.8, 0.26, c, fabric, false)
		block(chair, "Piping", cf * CF(0, 3.59, 1.21), 2.65, 0.1, 0.29, brass, metal, false)
		return seatPart
	end
	local function door(base, width, height, title, opaque)
		local pair = model(doors, title)
		local anchor = block(pair, "Threshold", base * CF(0, 3.6, 0), 0.1, 0.1, 0.1, navy, smooth, false, 1)
		anchor.CanQuery = false
		prompt(anchor, "Door", "Open", title, nil, 10)
		for _, s in { -1, 1 } do
			local wing = model(pair, s == 1 and "Right" or "Left")
			wing:SetAttribute("Travel", s * width / 2)
			local x = s * (width / 4)
			local function leafPart(name, dx, y, z, w, h, d, c, m, collide, alpha)
				block(wing, name, base * CF(x + dx, y, z), w, h, d, c, m, collide, alpha)
			end
			leafPart(
				"Sliding panel",
				0,
				height / 2,
				0,
				width / 2 - 0.32,
				height - 0.46,
				0.18,
				opaque and steel or pane,
				opaque and metal or glass,
				true,
				opaque and 0 or 0.58
			)
			for _, j in { -1, 1 } do
				leafPart("Stile", j * (width / 4 - 0.09), height / 2, 0, 0.14, height - 0.08, 0.31, navy, metal, true)
				leafPart(
					"Rail",
					0,
					height / 2 + j * (height / 2 - 0.12),
					0,
					width / 2 - 0.34,
					0.19,
					0.32,
					brass,
					metal,
					false
				)
				leafPart("Pull", -s * (width / 4 - 0.48), 4, j * 0.23, 0.15, 2.6, 0.22, gold, metal, false)
			end
			leafPart("Safety stripe", 0, 3.3, 0, width / 2 - 0.33, 0.22, 0.22, brass, metal, false)
			block(
				pair,
				"Door jamb",
				base * CF(s * (width / 2 + 0.19), height / 2, 0),
				0.36,
				height,
				0.78,
				navy,
				metal,
				true
			)
		end
		block(pair, "Track", base * CF(0, height + 0.23, 0), width + 0.74, 0.44, 0.8, brass, metal)
	end
	local function harbor()
		block(sea, "Atlantic", CF(0, -6.2, 0), 1800, 2, 1800, rgb(28, 98, 117), smooth, false)
		local water = block(sea, "Tide", CF(0, -5.13, 0), 1799, 0.10, 1799, rgb(92, 177, 186), glass, false, 0.56)
		water.Reflectance = 0.22
		for i = 1, 240 do
			local theta = i * 2.39996
			local r = 126 + (i * 29) % 225
			local x, z = r * math.cos(theta) * 1.2, r * math.sin(theta)
			local crest = block(
				sea,
				"Ripple",
				CF(x, -5.015, z) * turn(math.sin(i) * 0.14),
				2 + i % 14,
				0.06,
				0.09 + i % 5 * 0.07,
				i % 4 == 0 and ivory or pane,
				smooth,
				false,
				0.58
			)
			if i % 5 == 0 then
				crest:SetAttribute("Drift", i % 7 + 1)
			end
		end
		for i = 1, 27 do
			local a = i * 2 * pi / 27
			local island = CF(math.sin(a) * 520, -28, math.cos(a) * 520) * turn(a)
			ball(sea, "Distant headland", island, 190 + i % 4 * 41, 90 + i % 5 * 18, 104, stone, slate)
			ball(sea, "Dune grass", island * CF(0, 10, 0), 176 + i % 4 * 41, 80 + i % 5 * 18, 98, leaf, mat.Grass)
		end
		local base = CF(-243, 1, -80)
		ball(sea, "Breakwater", base * CF(0, -7, 0), 80, 22, 70, stone, slate)
		for i = 0, 4 do
			drum(
				sea,
				"Lighthouse",
				base * CF(0, 10 + 10 * i, 0),
				18 - i * 1.75,
				10,
				i % 2 == 0 and ivory or red,
				mat.Brick
			)
		end
		drum(sea, "Gallery", base * CF(0, 56, 0), 17, 2, ink, metal)
		light(drum(sea, "Beacon", base * CF(0, 61, 0), 9, 8, glow, neon), honey, 3, 38)
		drum(sea, "Cap", base * CF(0, 66, 0), 14, 2, navy, metal)
		ball(sea, "Crown", base * CF(0, 67, 0), 11, 6, 11, red, metal)
		for i = 1, 7 do
			local a = i * 1.68
			local boat = CF(203 * math.sin(a), -4.7, 190 * math.cos(a)) * turn(i * 1.81)
			ball(sea, "Hull", boat, 8, 5, 24, i % 2 == 0 and coral or navy, wood)
			drum(sea, "Mast", boat * CF(0, 12, 0), 0.4, 24, brass, metal)
			for _, s in { -1, 1 } do
				block(
					sea,
					"Sail",
					boat * CF(0, 4 + 8 * (s == 1 and 1 or 0.7), s * 5) * turn(s == 1 and pi or 0),
					0.22,
					s == 1 and 16 or 11.2,
					9,
					s == 1 and ivory or sand,
					fabric,
					false,
					nil,
					"WedgePart"
				)
			end
		end
	end
	local function pierRail(cf, length, count)
		local step = length / count
		for i = 0, count do
			local base = cf * CF(step * i, 0, 0)
			drum(pier, "Dock pile", base * CF(0, -1.62, 0), 1.14, 11.4, walnut, wood, true)
			drum(pier, "Pile collar", base * CF(0, 3.32, 0), 1.23, 0.55, sand, fabric)
			drum(pier, "Pile cap", base * CF(0, 4.11, 0), 1.26, 0.19, brass, metal)
			if i % 3 == 0 then
				light(ball(pier, "Dock light", base * CF(0, 4.49, 0), 0.78, 0.83, 0.78, glow, neon), honey, 0.68, 10)
			end
			if i < count then
				for j = 1, 4 do
					local function knot(t)
						return (base * CF(t * step, 3.3 - 0.97 * math.sin(pi * t), 0)).Position
					end
					rod(pier, "Hawser", knot((j - 1) / 4), knot(j / 4), 0.108, sand, fabric)
				end
			end
		end
		local guard = block(pier, "Quay edge", cf * CF(length / 2, 6, 0), length, 12, 0.32, navy, smooth, true, 1)
		guard.CanQuery = true
	end
	local function boardwalk()
		block(pier, "Jetty", CF(-16, -1.15, 21), 236, 1.46, 206, coffee, wood)
		for i = 0, 102 do
			local z = -81 + 2 * i
			local tint = i % 4 == 0 and cedar or oak
			if math.abs(z) > 70 then
				block(pier, "Timber", CF(-16, -0.21, z), 236, 0.42, 1.972, tint, plank)
			else
				block(pier, "Timber", CF(-109, -0.21, z), 50, 0.42, 1.972, tint, plank)
				block(pier, "Timber", CF(93, -0.21, z), 18, 0.42, 1.972, tint, plank)
			end
		end
		pierRail(CF(-133, 0, -81), 234, 18)
		pierRail(CF(-133, 0, 123), 234, 18)
		pierRail(CF(-133, 0, -79.5) * turn(-pi / 2), 201, 16)
		pierRail(CF(101, 0, -79.5) * turn(-pi / 2), 201, 16)
		block(pier, "Valet lane", CF(-16, 0.036, 110), 228, 0.072, 18, coal, mat.Asphalt)
		for i = -9, 7 do
			block(pier, "Lane paint", CF(i * 13, 0.094, 110), 6.8, 0.045, 0.25, ivory, smooth, false)
		end
		for i = -4, 4 do
			block(pier, "Crosswalk", CF(0, 0.103, 110 + i * 1.82), 12, 0.08, 0.82, linen, smooth, false)
		end
		for _, z in { 101.5, 118.5 } do
			for _, s in { -1, 1 } do
				block(pier, "Kerb", CF(s == 1 and 53 or -69, 0.202, z), s == 1 and 89 or 121, 0.26, 0.72, stone, marble)
			end
		end
		block(pier, "Arrival runner", CF(0, 0.036, 85), 12, 0.072, 30, red, fabric, false)
		for _, s in { -1, 1 } do
			block(pier, "Runner border", CF(5.66 * s, 0.094, 85), 0.12, 0.044, 30, gold, fabric, false)
			for i = 0, 3 do
				local p = CF(s * (12 + 20 * i), 0, 95)
				planter(pier, p, 1.48, if i == 0 or i == 3 then "Beach rose" else "Sea oats")
				local l = p * CF(0, 0, -4)
				drum(pier, "Lamppost", l * CF(0, 6, 0), 0.42, 12, navy, metal, true)
				drum(pier, "Housing", l * CF(0, 11.67, 0), 1.64, 0.42, brass, metal)
				light(drum(pier, "Opaline", l * CF(0, 12.8, 0), 1.38, 1.92, glow, neon), honey, 1, 23)
				drum(pier, "Dome", l * CF(0, 13.87, 0), 2, 0.26, navy, metal)
			end
		end
		for _, x in { -67, -41, 42, 68 } do
			local car = CF(x, 0.1, 106)
			local paint = x > 0 and navy or red
			block(pier, "Motorcar", car * CF(0, 1.55, 0), 13, 1.99, 5.9, paint, metal)
			block(pier, "Cabin", car * CF(-0.56, 3.57, 0), 7.5, 2.1, 5.4, ink, glass)
			block(pier, "Roof", car * CF(-0.56, 4.74, 0), 7.67, 0.28, 5.61, paint, metal)
			for _, s in { -1, 1 } do
				for _, side in { -1, 1 } do
					local axis = car * CF(4.16 * s, 1.33, 3.05 * side) * angles(pi / 2, 0, 0)
					drum(pier, "Tire", axis, 2.66, 0.62, ink, smooth, true)
					drum(pier, "Hub", axis * CF(0, side * 0.36, 0), 1.38, 0.16, steel, metal)
					block(
						pier,
						"Headlamp",
						car * CF(6.55 * s, 1.88, 2 * side),
						0.16,
						0.46,
						1.4,
						s == 1 and glow or red,
						neon,
						false
					)
				end
				block(pier, "Bumper", car * CF(s * 6.61, 1.02, 0), 0.32, 0.37, 5.93, steel, metal)
				block(pier, "Pillar", car * CF(-1.1, 3.57, s * 2.79), 0.42, 2.14, 0.18, paint, metal)
			end
		end
		local valet = block(pier, "Key stand", CF(-18, 1.9, 97), 5.6, 3.8, 2.3, navy, wood)
		sign(pier, valet.CFrame * CF(0, 0.2, 1.36) * turn(pi), 4.8, 1.5, "VALET", gold)
		local spawn = block(pier, "Arrival", CF(0, 0.11, 97), 8, 0.06, 4, navy, smooth, false, 1, "SpawnLocation")
		spawn.Neutral = true
		spawn.Duration = 0
	end
	local function wall(parent, cf, start, finish, bottom, top, thickness, color, material, alpha)
		return block(
			parent,
			"Partition",
			cf * CF((start + finish) / 2, (bottom + top) / 2, 0),
			finish - start,
			top - bottom,
			thickness,
			color,
			material,
			true,
			alpha
		)
	end
	local function windows(base, a, b, count)
		local spacing = (b - a) / count
		wall(shell, base, a, b, 0, 2.6, 1, navy, mat.Brick)
		wall(shell, base, a, b, 2.6, 3, 1.28, brass, metal)
		wall(shell, base, a, b, 3, 28, 0.24, pane, glass, 0.76)
		wall(shell, base, a, b, 28, 34, 1, navy, wood)
		for j = 0, count do
			local cf = base * CF(a + spacing * j, 0, 0)
			block(shell, "Mullion", cf * CF(0, 15.5, 0), 0.48, 24.97, 0.72, walnut, wood)
			if j < count then
				for _, y in { 14, 16.4, 26.5 } do
					block(shell, "Transom", cf * CF(spacing / 2, y, 0), spacing - 0.48, 0.26, 0.5, brass, metal)
				end
			end
		end
	end
	local function chandelier(parent, base, height, r, n)
		local cf = base * CF(0, height, 0)
		drum(parent, "Suspension", base * CF(0, (height + 34) / 2, 0), 0.17, 34 - height, brass, metal)
		light(ball(parent, "Heart", cf, 1.12, 1.48, 1.12, glow, neon), glow, 1.65, math.min(46, height + 17))
		for i = 1, n do
			local a = cf * turn(i * 2 * pi / n) * CF(r, 0, 0)
			local b = cf * turn((i + 1) * 2 * pi / n) * CF(r, 0, 0)
			rod(parent, "Hoop", a.Position, b.Position, 0.12, brass, metal)
			if i % 2 == 0 then
				rod(parent, "Stay", a.Position, (cf * CF(0, 3.5, 0)).Position, 0.055, brass, metal)
			end
			drum(parent, "Socket", a * CF(0, 0.22, 0), 0.42, 0.47, brass, metal)
			ball(parent, "Pearl", a * CF(0, 0.83, 0), 0.73, 0.88, 0.73, glow, neon)
		end
	end
	local function pavilion()
		block(shell, "Parquet", CF(0, -0.21, 20), 168, 0.42, 100, cedar, plank)
		block(shell, "Tile", CF(0, -0.21, -50), 168, 0.42, 40, linen, marble)
		block(shell, "Ceiling", CF(0, 34.6, 0), 170, 1.2, 142, linen, wood)
		block(shell, "Roof deck", CF(0, 35.75, 0), 174, 1.1, 146, navy, slate)
		block(shell, "Parapet", CF(0, 36.54, 0), 172, 0.48, 144, brass, metal)
		block(shell, "Cornice", CF(0, 37.15, 0), 175, 0.74, 147, ink, metal)
		for i = -3, 3 do
			block(shell, "Ceiling rib", CF(i * 22, 33.35, 20), 1.39, 1.3, 99, walnut, wood)
		end
		for i = -2, 2 do
			block(shell, "Girders", CF(0, 32.08, i * 26), 167, 1.24, 1.56, navy, wood)
		end
		wall(shell, CF(0, 0, -70), -84, 84, 0, 34, 1, navy, mat.Brick)
		local west = CF(-84, 0, 0) * turn(-pi / 2)
		local east = CF(84, 0, 0) * turn(-pi / 2)
		for _, base in { west, east } do
			wall(shell, base, -69.5, -30, 0, 34, 1, navy, mat.Brick)
		end
		windows(east, -30, 69.36, 8)
		windows(west, -30, 8, 3)
		windows(west, 20, 69.36, 4)
		wall(shell, west, 8, 20, 12.5, 34, 1, navy, wood)
		door(west * CF(14, 0, 1.08), 11.5, 12, "Terrace", false)
		sign(shell, west * CF(14, 14, -0.82), 11, 1.9, "THE TERRACE", gold)
		local front = CF(0, 0, 70)
		windows(front, -84, -25, 5)
		windows(front, 25, 84, 5)
		for _, s in { -1, 1 } do
			local cf = front * CF(s * 16.1, 0, 0)
			wall(shell, cf, -8.9, 8.9, 0, 30, 1.6, teal, mat.Brick)
			for i = -4, 4 do
				block(shell, "Fluting", cf * CF(1.82 * i, 15, 0.91), 0.42, 29.9, 0.22, navy, metal, false)
			end
			for _, x in { 8.75, 24.9 } do
				local post = front * CF(s * x, 0, 1.64)
				block(shell, "Pilaster", post * CF(0, 15, 0), 1.36, 30, 1.36, navy, wood)
				for _, y in { 1, 12.25, 28.5 } do
					block(shell, "Capital", post * CF(0, y, 0), 1.66, 0.49, 1.66, brass, metal)
				end
			end
			planter(pier, CF(s * 10, 0, 77), 1.68, "Kentia palm")
			local stoneBase = CF(s * 21, 0, 81)
			drum(pier, "Porch column", stoneBase * CF(0, 6.3, 0), 1.57, 12.6, ivory, marble, true)
			for _, y in { 0.59, 11.8 } do
				drum(pier, "Collar", stoneBase * CF(0, y, 0), 2.12, 1.18, brass, metal)
			end
			sign(shell, cf * CF(0, 7, 1.42) * turn(pi), 5.2, 5.2, "A", gold, navy, "Logo")
		end
		wall(shell, front, -7.2, 7.2, 12.48, 30, 1, navy, wood)
		wall(shell, front, -25, 25, 30, 34, 1, navy, wood)
		door(front * CF(0, 0, 1.48), 14, 12, "Main entrance", false)
		block(shell, "Marquee", CF(0, 13.01, 77.5), 46, 1.04, 13, navy, metal)
		block(shell, "Marquee lip", CF(0, 13.12, 84.15), 46.1, 0.38, 0.34, brass, metal)
		for i = -10, 10 do
			local lamp = ball(shell, "Marquee lamp", CF(i * 2.14, 12.65, 84.03), 0.39, 0.39, 0.39, glow, neon)
			if i % 5 == 0 then
				light(lamp, honey, 1.28, 18)
			end
		end
		sign(shell, CF(0, 21, 73) * turn(pi), 48, 8.76, "ATLANTIC RESTAURANT", glow)
		for _, x in { -16, 0, 16 } do
			local lamp = block(shell, "Fascia light", CF(x, 26.5, 73.52), 3.6, 0.26, 0.68, glow, neon, false)
			light(lamp, honey, 1.63, 14, true)
		end
		for _, z in { -26, 13, 34 } do
			for _, x in { -56, -14, 14, 56 } do
				if not (x > 50 and z > 0) and not (x == -56 and z == 34) then
					local height = x > 50 and 16 or 31.46
					local base = CF(x, 0, z)
					drum(shell, "Column", base * CF(0, height / 2, 0), 1.77, height - 3.28, teal, wood, true)
					for _, y in { 0.82, height - 0.82 } do
						drum(shell, "Column foot", base * CF(0, y, 0), 2.38, 1.64, navy, wood, true)
						drum(shell, "Reveal", base * CF(0, y + (y < 2 and 0.81 or -0.81), 0), 2.45, 0.24, brass, metal)
					end
				end
			end
		end
		for _, x in { -66, -29, 0, 26, 67 } do
			for _, z in { -12, 22, 52 } do
				if x == 67 and z < 30 then
					chandelier(vip, CF(x, 0, z), 27, 3, 8)
				else
					chandelier(hall, CF(x, 0, z), x == 0 and 20 or 16, 4, 10)
				end
			end
		end
		for _, x in { -66, -24, 20, 62 } do
			local p = block(kitchen, "Task light", CF(x, 15.45, -52), 17, 0.25, 2, ivory, neon, false)
			light(p, ivory, 1.98, 34, true)
		end
		block(kitchen, "Acoustic ceiling", CF(0, 16.25, -50), 167, 1.14, 39, ivory, smooth)
	end
	local function diningTable(parent, base, id, booth, patio)
		local t = model(parent, "Table " .. id)
		local isVip = id >= 25
		local cloth = isVip and ivory or (patio and sand or linen)
		local trim = patio and teal or (isVip and red or navy)
		if not patio then
			block(t, "Rug border", base * CF(0, 0.033, 0), 11, 0.066, 12.5, brass, fabric, false)
			block(t, "Woven rug", base * CF(0, 0.094, 0), 10.6, 0.055, 12.1, trim, fabric, false)
		end
		drum(t, "Pedestal", base * CF(0, 1.57, 0), 1.24, 2.7, walnut, wood, true)
		drum(t, "Plinth", base * CF(0, 0.25, 0), 3, 0.25, brass, metal)
		block(t, "Apron", base * CF(0, 2.65, 0), 6.9, 0.5, 4.28, cloth, fabric, false)
		local top = block(t, "Linen", base * CF(0, 3, 0), 7, 0.20, 4.4, cloth, fabric)
		top:SetAttribute("TableTop", id)
		top:SetAttribute("Id", id)
		prompt(top, "Table", "View table", "Table " .. id, id, 8)
		block(t, "Runner", base * CF(0, 3.13, 0), 1.06, 0.06, 4.32, trim, fabric, false)
		for _, z in { -1, 1 } do
			local row = base * turn(z == 1 and 0 or pi)
			if booth then
				block(t, "Banquette", row * CF(0, 0.71, 3.95), 8.1, 1.14, 1.96, walnut, wood)
				block(t, "Upholstery", row * CF(0, 2.4, 5.2), 8.14, 4.45, 0.54, teal, fabric)
				block(t, "Crest", row * CF(0, 4.74, 5.2), 8.2, 0.23, 0.6, brass, metal)
				for i = -4, 4 do
					block(t, "Pleat", row * CF(i * 0.84, 3.01, 4.87), 0.69, 2.51, 0.20, teal, fabric, false)
				end
			end
			for _, x in { -1.86, 1.86 } do
				if booth then
					local s = block(
						t,
						"Booth seat",
						row * CF(x, 1.49, 3.76),
						3.71,
						0.42,
						2.26,
						teal,
						fabric,
						true,
						nil,
						"Seat"
					)
					s:SetAttribute("TableId", id)
				else
					seat(t, row * CF(x, patio and 0 or 0.125, 3.77), patio and ivory or (isVip and red or teal), id)
				end
				local plate = row * CF(x, 3.10, 1.10)
				drum(t, "Charger", plate * CF(0, 0.025, 0), 1.72, 0.05, brass, metal)
				drum(t, "Porcelain", plate * CF(0, 0.075, 0), 1.56, 0.05, ivory, smooth)
				block(t, "Fork", plate * CF(-1.04, 0.046, 0.17), 0.10, 0.071, 0.83, aluminum, metal, false)
				block(t, "Tines", plate * CF(-1.04, 0.06, -0.37), 0.19, 0.066, 0.36, aluminum, metal, false)
				block(t, "Knife blade", plate * CF(1.04, 0.045, -0.26), 0.13, 0.066, 0.61, aluminum, metal, false)
				block(t, "Rosewood handle", plate * CF(1.04, 0.062, 0.32), 0.145, 0.10, 0.54, walnut, wood, false)
				local linenRoll = plate * CF(-1.36, 0.166, 0.04) * angles(pi / 2, 0, 0)
				drum(t, "Rolled napkin", linenRoll, 0.32, 1.25, isVip and red or teal, fabric)
				drum(t, "Napkin ring", linenRoll, 0.36, 0.22, brass, metal)
				local waterGlass = plate * CF(0.83, 0, -0.87)
				drum(t, "Tumbler", waterGlass * CF(0, 0.36, 0), 0.47, 0.72, pane, glass).Transparency = 0.58
				drum(t, "Still water", waterGlass * CF(0, 0.24, 0), 0.411, 0.40, lagoon, smooth).Transparency = 0.44
			end
		end
		if patio then
			drum(t, "Parasol", base * CF(0, 5.76, 0), 0.19, 5.2, walnut, wood)
			for i = 0, 4 do
				drum(
					t,
					"Canvas",
					base * CF(0, 8.5 + i * 0.37, 0),
					12.6 - 2.49 * i,
					0.37,
					i % 2 == 0 and teal or ivory,
					fabric
				)
			end
			ball(t, "Finial", base * CF(0, 10.37, 0), 0.61, 0.61, 0.61, brass, metal)
		else
			drum(t, "Votive", base * CF(0, 3.48, 0), 0.63, 0.64, ivory, smooth)
			ball(t, "Flame", base * CF(0, 3.98, 0), 0.2, 0.38, 0.2, honey, neon)
		end
		sign(t, base * CF(0, 3.49, 1.77) * turn(pi), 0.91, 0.58, tostring(id), gold)
	end
	local function dining()
		for i, z in { -16, 4, 24 } do
			for j, x in { -69, -47, -25, 25, 47, 69 } do
				diningTable(hall, CF(x, 0, z), 6 * (i - 1) + j, j == 1 or j == 6, false)
			end
			for j, x in { -116, -96 } do
				diningTable(pier, CF(x, 0, z), 18 + 2 * (i - 1) + j, false, true)
			end
		end
		for _, x in { -127, -88 } do
			for _, z in { -29, 38 } do
				drum(pier, "String pole", CF(x, 7, z), 0.33, 14, navy, metal, true)
				planter(pier, CF(x + 2, 0, z), 1.2, "Sea oats")
			end
			local previous = V(x, 14, -29)
			for i = 1, 20 do
				local p = V(x, 14 - math.sin(pi * i / 20) * 2.1, -29 + i * 3.35)
				rod(pier, "Festoon", previous, p, 0.047, ink, smooth)
				local bulb = ball(pier, "Bulb", CF(p - V(0, 0.23, 0)), 0.45, 0.55, 0.45, glow, neon)
				if i % 5 == 0 then
					light(bulb, glow, 1.1, 19)
				end
				previous = p
			end
		end
		block(hall, "Aisle", CF(0, 0.041, 19.5), 16, 0.082, 95, teal, fabric, false)
		for _, x in { -7.5, 7.5 } do
			block(hall, "Gold thread", CF(x, 0.11, 19.5), 0.14, 0.056, 95, gold, fabric, false)
		end
		block(vip, "Balcony", CF(67, 16.5, 5), 32, 1, 68, walnut, plank)
		block(vip, "Landing", CF(41, 16.5, 35), 20, 1, 8, walnut, plank)
		for i = 1, 4 do
			diningTable(vip, CF(67, 17, -38 + 16 * i), 24 + i, false, false)
		end
		local function rail(a, b)
			local n = math.ceil((a - b).Magnitude / 5)
			rod(vip, "Handrail", a + V(0, 3.7, 0), b + V(0, 3.7, 0), 0.15, brass, metal, true)
			rod(vip, "Midrail", a + V(0, 1.85, 0), b + V(0, 1.85, 0), 0.10, navy, metal, true)
			for i = 0, n - 1 do
				drum(vip, "Newel", CF(a + (b - a) * (i / n) + V(0, 1.85, 0)), 0.32, 3.7, navy, metal, true)
			end
		end
		rail(V(51, 17, -29), V(51, 17, 31))
		rail(V(51, 17, 31), V(41, 17, 31))
		rail(V(41, 17, 31), V(41, 0, 5))
		rail(V(31, 0, 5), V(31, 17, 31))
		rail(V(31, 17, 31), V(31, 17, 39))
		rail(V(31, 17, 39), V(83, 17, 39))
		rail(V(83, 17, 39), V(83, 17, -29))
		rail(V(83, 17, -29), V(51, 17, -29))
		for i = 1, 26 do
			local h = 17 * i / 26
			local p = CF(36, h, 4.5 + i)
			block(vip, "Riser", p * CF(0, -h / 2, 0), 9.8, h, 1, walnut, wood)
			block(vip, "Nosing", p * CF(0, -0.068, -0.55), 9.86, 0.13, 0.1, brass, metal, false)
		end
		sign(vip, CF(36, 7, 31.3) * turn(pi), 8.6, 2.2, "VIP LOUNGE", gold)
		for _, z in { -24, 2, 30 } do
			planter(vip, CF(79, 17, z), 1.4, if z == 2 then "Kentia palm" else "Bird of paradise")
		end
		planter(hall, CF(31, 0, 2), 1.1, "Bird of paradise")
		planter(hall, CF(41, 0, 2), 1.1, "Bird of paradise")
	end
	local function aquarium()
		local tank = model(lobby, "Reef")
		local base = CF(-58, 0, 36)
		block(tank, "Base", base * CF(0, 1.5, 0), 41, 3, 5.6, navy, wood)
		block(tank, "Water", base * CF(0, 7, 0), 39.9, 7.9, 4.9, lagoon, smooth, false, 0.84)
		for _, j in { -1, 1 } do
			block(tank, "Glass", base * CF(0, 7, j * 2.56), 40, 8, 0.14, pane, glass, true, 0.81)
			block(tank, "Pillar", base * CF(j * 20.25, 7, 0), 0.5, 8, 5.26, navy, metal)
			block(tank, "Frame", base * CF(0, 7 + j * 4, 0), 41.3, 0.23, 5.81, brass, metal)
			light(
				block(tank, "Strip", base * CF(j * 9.9, 10.79, 0), 19.71, 0.29, 1.3, pane, neon, false),
				pane,
				1.6,
				16,
				true
			)
		end
		block(tank, "Coping", base * CF(0, 11.6, 0), 41, 0.94, 5.6, navy, wood)
		block(tank, "Reef bed", base * CF(0, 3.29, 0), 39.98, 0.57, 4.79, sand, slate, false)
		require(script.Parent.Fish)(tank, base * CF(0, 7.18, 0), V(39.6, 7.0, 4.64))
	end
	local function reception()
		local desk = model(lobby, "Host desk")
		block(desk, "Oak counter", CF(0, 1.92, 47), 13, 3.6, 3.9, walnut, wood)
		block(desk, "Stone top", CF(0, 3.91, 47), 13.58, 0.38, 4.37, ivory, marble)
		for i = -10, 10 do
			block(desk, "Reed", CF(i * 0.6, 1.96, 49.04), 0.28, 3.23, 0.19, oak, wood, false)
		end
		sign(desk, CF(0, 2.07, 49.42) * turn(pi), 6.26, 1.72, "RESERVATIONS", gold)
		local host = block(desk, "Terminal", CF(-3.9, 5.26, 47) * angles(0.15, 0, 0), 3.76, 2.16, 0.26, ink, metal)
		prompt(host, "Host", "Manage tables", "Host stand")
		typeLine(face(host), "ATLANTIC", gold, 0.27, 0.46)
		block(desk, "Guest book", CF(1.33, 4.16, 47), 4.4, 0.12, 2.84, red, fabric, false)
		for _, j in { -1, 1 } do
			block(desk, "Page", CF(1.33 + j * 1.03, 4.32, 47), 2.01, 0.21, 2.62, ivory, smooth, false)
			for i = 1, 6 do
				block(
					desk,
					"Ruling",
					CF(1.33 + j * 1.03, 4.45, 45.82 + i * 0.34),
					1.5,
					0.05,
					0.05,
					stone,
					smooth,
					false
				)
			end
		end
		local jar = drum(desk, "Tip jar", CF(5.35, 4.96, 47), 1.4, 1.72, lagoon, glass)
		jar.Transparency = 0.46
		drum(desk, "Coins", CF(5.35, 4.57, 47), 1.15, 0.81, gold, metal)
		drum(desk, "Lid", CF(5.35, 5.86, 47), 1.57, 0.22, brass, metal)
		prompt(jar, "Tip", "Leave a tip", "Gratuities", nil, 7)
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				local cf = CF(s * 6.7, 0, 52 + 5 * i)
				drum(desk, "Stanchion", cf * CF(0, 1.61, 0), 0.21, 3, brass, metal, true)
				drum(desk, "Base", cf * CF(0, 0.23, 0), 1.5, 0.22, brass, metal)
				ball(desk, "Finial", cf * CF(0, 3.29, 0), 0.55, 0.55, 0.55, gold, metal)
				if i < 2 then
					for j = 1, 5 do
						local function point(k)
							return (cf * CF(0, 3 - 0.81 * math.sin(pi * k / 5), k)).Position
						end
						rod(desk, "Velvet", point(j - 1), point(j), 0.14, red, fabric)
					end
				end
			end
		end
		for _, x in { -16, 16 } do
			local base = CF(x, 0, 56) * turn(x > 0 and -pi / 4 or pi / 4)
			drum(lobby, "Stand", base * CF(0, 2.3, 0), 0.33, 4.6, brass, metal, true)
			drum(lobby, "Foot", base * CF(0, 0.14, 0), 3.66, 0.28, navy, metal)
			local menu = x < 0
			local board = sign(
				lobby,
				base * CF(0, 5.12, 0) * turn(pi),
				6.38,
				3.84,
				menu and "DINNER MENU" or "HOUSE PASSES",
				gold,
				navy,
				menu and "Menu" or nil
			)
			prompt(board, menu and "Menu" or "Store", menu and "Read menu" or "Browse passes", "Atlantic")
		end
		for _, x in { -70, -49 } do
			for _, s in { -1, 1 } do
				for _, z in { 51, 56 } do
					local p = CF(x + 6 * s, 0, z) * turn(s * pi / 2)
					seat(lobby, p, teal)
					for _, j in { -1, 1 } do
						block(lobby, "Armrest", p * CF(1.52 * j, 1.14, 0), 0.46, 2.28, 2.75, teal, fabric)
					end
				end
			end
			drum(lobby, "Cocktail table", CF(x, 2, 53.5), 5.4, 0.26, ivory, marble, true)
			drum(lobby, "Foot", CF(x, 0.94, 53.5), 1.18, 1.86, brass, metal, true)
			planter(lobby, CF(x, 2.13, 53.5), 0.50, "Bird of paradise")
		end
		for _, x in { -79, -58, -40, 40, 79 } do
			planter(lobby, CF(x, 0, 66), 1.39, "Bird of paradise")
		end
		for _, s in { -1, 1 } do
			art(lobby, CF(s * 16.1, 7, 69), 9, 7, s + 1)
		end
		aquarium()
	end
	local function piano()
		local stage = model(lobby, "Piano lounge")
		local base = CF(62, 0, 53) * turn(pi / 2)
		drum(stage, "Dais", base * CF(0, 0.46, 0), 23, 0.92, walnut, wood, true)
		drum(stage, "Dais trim", base * CF(0, 0.98, 0), 23.05, 0.12, brass, metal, true)
		drum(stage, "Velvet", base * CF(0, 1.08, 0), 22.7, 0.08, red, fabric, true)
		for _, pos in { { 4.4, 2.1 }, { -4.4, 2.1 }, { 0, -5 } } do
			drum(stage, "Leg", base * CF(pos[1], 2.53, pos[2]), 0.63, 2.82, ink, wood, true)
		end
		block(stage, "Piano case", base * CF(0, 4.61, 0), 10.5, 1.62, 6, ink, wood)
		drum(stage, "Tail", base * CF(0, 4.64, -2.86), 9.44, 1.39, ink, wood, true)
		drum(stage, "Soundboard", base * CF(0, 5.43, -2.86), 9.1, 0.09, brass, metal)
		block(stage, "Lid", base * CF(0, 7, -2) * angles(0, 0, 0.28), 10.6, 0.21, 9.85, ink, wood, false)
		rod(stage, "Prop", (base * CF(4.33, 5.4, -1)).Position, (base * CF(4, 8.15, -1)).Position, 0.09, brass, metal)
		local keys = block(stage, "Keybed", base * CF(0, 3.92, 3.85), 10.53, 0.38, 1.74, ink, wood)
		keys:SetAttribute("Jukebox", true)
		prompt(keys, "Jukebox", "Choose music", "Grand piano")
		for i = 0, 34 do
			local x = (i - 17) * 0.28
			block(stage, "Ivory", base * CF(x, 4.18, 3.85), 0.26, 0.14, 1.5, ivory, smooth, false)
			if i % 7 ~= 2 and i % 7 ~= 6 then
				block(stage, "Ebony", base * CF(x + 0.14, 4.35, 3.6), 0.14, 0.21, 0.93, ink, smooth, false)
			end
		end
		seat(stage, base * CF(0, 1.12, 6.48), ink)
		for _, x in { 43, 81 } do
			planter(lobby, CF(if x > 75 then 78 else x, 0, 53), 1.86, "Kentia palm")
		end
	end
	local south = turn(pi)
	local function counter(base, w, d, station)
		local unit = model(kitchen, station)
		block(unit, "Cupboard", base * CF(0, 1.81, 0), w - 0.26, 3.62, d - 0.21, steel, metal)
		local surface = block(unit, "Worktop", base * CF(0, 3.81, 0), w, 0.38, d, aluminum, metal)
		for i = -1, 1 do
			local x = i * w / 3.1
			block(unit, "Drawer", base * CF(x, 1.86, d / 2 - 0.04), w / 3.22, 3.32, 0.16, aluminum, metal, false)
			block(unit, "Handle", base * CF(x, 2.94, d / 2 + 0.12), w / 5, 0.23, 0.24, coal, metal, false)
		end
		prompt(surface, "Station", "Use station", station, station, 8)
		if station == "Plate" then
			surface:SetAttribute("Counter", true)
		end
		return unit, surface
	end
	local function appliances()
		for i, kind in { "Grill", "Fryer", "Oven", "Drink" } do
			local x = -54 + i * 20
			local base = CF(x, 0, -66)
			local m = counter(base, 16, 6, kind)
			sign(m, CF(x, i <= 2 and 6.5 or 11.36, -69.1) * south, 12, 2.22, string.upper(kind), ivory, teal)
			if kind == "Grill" or kind == "Fryer" then
				block(m, "Hood", base * CF(0, 9.38, 0), 16, 1, 6.46, steel, metal)
				block(m, "Duct", base * CF(0, 12.75, 0), 4.75, 5.74, 3.66, steel, metal)
				for j = -9, 9 do
					block(m, "Baffle", base * CF(0.78 * j, 9.37, 3.31), 0.45, 0.68, 0.19, coal, metal, false)
				end
				light(
					block(m, "Hood lamp", base * CF(0, 8.78, 0), 11, 0.22, 1.65, glow, neon, false),
					glow,
					1.4,
					10,
					true
				)
				if kind == "Grill" then
					block(m, "Coals", base * CF(0, 4.12, 0), 15.4, 0.24, 5.14, red, neon, false)
					for j = -15, 15 do
						block(m, "Grate", base * CF(j * 0.49, 4.38, 0), 0.34, 0.28, 5.28, ink, metal, false)
					end
					for j = -1, 1 do
						local ember =
							block(m, "Ember", base * CF(j * 4.9, 4.42, 0), 0.14, 0.07, 1.49, coral, neon, false)
						object(
							"Smoke",
							ember,
							"Sizzle",
							{ Color = ivory, Opacity = 0.075, Size = 0.8, RiseVelocity = 1.35 }
						)
					end
				else
					for j = -1, 1 do
						local vat = base * CF(j * 5, 4, 0)
						block(m, "Vat", vat * CF(0, 0.22, 0), 4.4, 0.44, 4.52, coal, metal, false)
						block(m, "Oil", vat * CF(0, 0.45, 0), 4.13, 0.09, 4.27, honey, smooth, false)
						for k = -3, 3 do
							block(m, "Basket", vat * CF(k * 0.6, 0.62, 0), 0.08, 0.24, 3.65, steel, metal, false)
						end
						block(m, "Handle", vat * CF(0, 0.81, 2.4), 0.39, 0.38, 1.99, red, smooth, false)
					end
				end
			elseif kind == "Oven" then
				for j = -1, 1 do
					local p = base * CF(j * 5, 4, 0)
					block(m, "Range", p * CF(0, 2.51, 0), 4.86, 5.02, 5.37, steel, metal)
					block(m, "Enamel", p * CF(0, 2.03, 2.76), 4.45, 3.55, 0.17, coal, metal, false)
					block(m, "Window", p * CF(0, 1.94, 2.89), 3.94, 2.54, 0.13, ink, glass, false)
					block(m, "Handle", p * CF(0, 3.56, 3.08), 4.05, 0.24, 0.31, aluminum, metal, false)
					for k = -1, 1 do
						drum(m, "Knob", p * CF(k * 1.35, 4.41, 2.88) * angles(pi / 2, 0, 0), 0.62, 0.38, ink, metal)
					end
				end
			else
				block(m, "Espresso machine", base * CF(0, 6.04, -1.21), 8, 4.08, 2.79, red, metal)
				block(m, "Grouphead", base * CF(0, 7.51, 1), 8.19, 1.44, 1.93, brass, metal)
				for j = -1, 1 do
					drum(m, "Spout", base * CF(j * 2.61, 6.45, 1), 0.31, 0.69, steel, metal)
					drum(m, "Cup", base * CF(j * 2.61, 4.64, 1), 1.27, 1.28, ivory, smooth)
					drum(m, "Crema", base * CF(j * 2.61, 5.29, 1), 1.13, 0.06, oak, smooth)
				end
				for _, s in { -1, 1 } do
					drum(m, "Decanter", base * CF(s * 5.91, 5.93, 0), 2.72, 3.86, s == 1 and coral or mint, glass)
					drum(m, "Lid", base * CF(s * 5.91, 7.97, 0), 2.88, 0.22, steel, metal)
				end
			end
		end
	end
	local function backOfHouse()
		local facade = CF(0, 0, -30)
		for _, r in { { -83.5, -24 }, { -16, -9 }, { 9, 16 }, { 24, 47 }, { 55, 58 } } do
			wall(kitchen, facade, r[1], r[2], 0, 12, 1, navy, wood)
		end
		wall(kitchen, facade, -83.5, 83.5, 12, 34, 1, teal, wood)
		wall(kitchen, facade, -9, 9, 9, 12, 1, navy, wood)
		for _, x in { -20, 20, 51 } do
			wall(kitchen, facade, x - 4, x + 4, 9.45, 12, 1, navy, wood)
			door(CF(x, 0, -30.9), 7.65, 9, x == 51 and "Office" or (x < 0 and "Kitchen west" or "Kitchen east"), false)
			sign(kitchen, CF(x, 10.66, -29.22) * south, 7.88, 1.59, x == 51 and "OFFICE" or "KITCHEN", gold)
		end
		sign(kitchen, CF(0, 10.62, -29.21) * south, 14.6, 1.86, "SERVICE", gold)
		art(hall, CF(-69, 6.8, -29.31) * south, 13, 7, 2)
		art(hall, CF(-47, 6.8, -29.31) * south, 13, 7, 3)
		art(hall, CF(35, 6.8, -29.31) * south, 10, 6, 1)
		local clock = sign(hall, CF(-31.5, 4.32, -29.22) * south, 8.3, 3.32, "STAFF CLOCK", ivory, teal, "Emblem")
		prompt(clock, "Shift", "Manage shift", "Staff clock")
		wall(office, CF(40, 0, -50) * turn(-pi / 2), -19.5, 19.5, 0, 15.67, 1, teal, wood)
		local cooler = CF(-61, 0, -50) * turn(-pi / 2)
		wall(kitchen, cooler, -19.5, -13.75, 0, 15.67, 1, steel, metal)
		wall(kitchen, cooler, -13.75, -6.25, 9.5, 15.67, 1, steel, metal)
		wall(kitchen, cooler, -6.25, 0.5, 0, 15.67, 1, steel, metal)
		wall(kitchen, CF(0, 0, -50), -83.5, -61.5, 0, 15.67, 1, steel, metal)
		door(CF(-60.07, 0, -60) * turn(-pi / 2), 7, 9, "Walk-in cooler", true)
		sign(kitchen, CF(-60.17, 11, -60) * turn(-pi / 2), 9, 1.7, "COLD STORE", navy, ivory)
		light(block(kitchen, "Cool light", CF(-72, 14.4, -60), 9, 0.36, 1.54, ivory, neon, false), pane, 2.18, 18)
		for _, z in { -67, -53 } do
			for _, x in { -81, -65 } do
				block(kitchen, "Shelf frame", CF(x, 5.2, z), 0.38, 10.4, 3.4, steel, metal)
			end
			for j = 1, 4 do
				block(kitchen, "Shelf", CF(-73, j * 2.36 - 1.65, z), 16, 0.28, 3.36, aluminum, metal)
				for i = -2, 2 do
					local c = ({ mint, coral, brass, navy })[(i + j) % 4 + 1]
					block(kitchen, "Crate", CF(-73 + i * 2.93, j * 2.36 - 0.62, z), 2.73, 1.78, 2.89, c, smooth)
				end
			end
		end
		for i = 1, 6 do
			local p = CF(-81.5, 0, -49 + i * 2.78)
			block(kitchen, "Locker", p * CF(0, 4.5, 0), 3.7, 9, 2.7, teal, metal)
			for j = 1, 3 do
				block(kitchen, "Louvre", p * CF(1.9, 6.71 + j * 0.44, 0), 0.13, 0.17, 1.63, navy, metal, false)
			end
			block(kitchen, "Latch", p * CF(2.02, 4.39, 0.92), 0.35, 0.91, 0.24, aluminum, metal, false)
		end
		local locker = sign(kitchen, CF(-70, 6.37, -49.21) * south, 12, 3.5, "STAFF ROOM", gold, navy, "Emblem")
		prompt(locker, "Shift", "Manage shift", "Staff room")
		for _, z in { -42, -39, -36 } do
			seat(kitchen, CF(-68, 0, z) * turn(pi / 2), navy)
		end
		local m = counter(CF(-48, 0, -41), 16, 6, "Wash")
		for _, x in { -52, -44 } do
			block(m, "Basin", CF(x, 4.09, -41), 7.21, 0.18, 4.94, steel, metal, false)
			block(m, "Rinse water", CF(x, 4.21, -41), 6.81, 0.14, 4.51, lagoon, glass, false, 0.24)
			drum(m, "Riser", CF(x, 5.5, -43.82), 0.24, 3, aluminum, metal)
			rod(m, "Spout", V(x, 7, -43.82), V(x, 7, -41.78), 0.15, aluminum, metal)
		end
		for _, x in { -28, 10 } do
			local prep = counter(CF(x, 0, -49), 16, 6, "Prep")
			for _, s in { -1, 1 } do
				local p = CF(x + 3.9 * s, 4.15, -49)
				block(prep, "Butcher block", p, 6.12, 0.3, 4.42, sand, wood, false)
				for j = -1, 1 do
					ball(prep, "Produce", p * CF(j * 1.63, 0.67, 0), 1.42, 1.06, 1.06, s == 1 and mint or coral, smooth)
				end
				block(prep, "Blade", p * CF(0, 0.22, 1.52), 2.72, 0.13, 0.51, aluminum, metal, false)
				block(prep, "Grip", p * CF(2.05, 0.24, 1.52), 1.42, 0.19, 0.48, ink, smooth, false)
			end
		end
		local pass = counter(CF(0, 0, -30.8), 17.8, 5.2, "Plate")
		for _, x in { -6, 0, 6 } do
			drum(pass, "Heat lamp", CF(x, 8.59, -30), 2.68, 0.72, brass, metal)
			light(drum(pass, "Element", CF(x, 8.1, -30), 2.21, 0.26, coral, neon), honey, 1.48, 8)
		end
		local display = sign(kitchen, CF(0, 6, -37), 8, 3.49, "KITCHEN TICKETS", glow)
		for _, x in { -3, 3 } do
			drum(kitchen, "Screen mount", CF(x, 10.94, -37), 0.2, 9.44, steel, metal)
		end
		prompt(display, "KDS", "View tickets", "Kitchen display")
		appliances()
	end
	local function management()
		local facade = CF(0, 0, -30)
		wall(office, facade, 58, 83.36, 0, 3, 1, navy, wood)
		wall(office, facade, 58, 83.5, 3, 12, 0.34, pane, glass, 0.57)
		for i = 0, 4 do
			block(office, "Mullion", CF(58.25 + i * 6.25, 7.5, -30), 0.37, 8.97, 0.62, brass, metal)
		end
		wall(office, CF(63, 0, -59.5) * turn(-pi / 2), -10, 10, 0, 15.68, 1, navy, wood)
		wall(office, CF(0, 0, -49), 62.5, 83.5, 0, 15.68, 1, teal, wood)
		block(office, "Desk", CF(70, 3.24, -39), 13, 0.56, 5.62, walnut, wood)
		for _, x in { 65, 75 } do
			block(office, "Pedestal", CF(x, 1.48, -39), 2.38, 2.96, 5, navy, wood)
		end
		seat(office, CF(70, 0, -44) * south, red)
		local monitor = sign(office, CF(70, 5.46, -39), 5.26, 3.48, "MANAGEMENT", gold)
		drum(office, "Monitor stand", CF(70, 3.64, -39), 0.42, 0.32, ink, metal)
		prompt(monitor, "Admin", "Open panel", "Management")
		planter(office, CF(80, 0, -44), 1.42, "Bird of paradise")
		block(office, "Console", CF(51, 1.84, -66), 18, 3.68, 5, coal, metal)
		local views = { "PIER", "DINING", "KITCHEN", "LOBBY" }
		for i, name in views do
			local p = CF(i % 2 == 1 and 46.5 or 55.5, i <= 2 and 6.5 or 11.5, -68.4) * south
			sign(office, p, 8.42, 4.44, name, pane, ink)
		end
		local panel = block(office, "Camera controls", CF(51, 3.87, -65), 7.31, 0.38, 1.62, navy, metal)
		for i = 1, 8 do
			drum(office, "Button", CF(47.49 + i * 0.78, 4.18, -65), 0.45, 0.24, i % 3 == 1 and coral or mint, neon)
		end
		prompt(panel, "Security", "View cameras", "Security desk")
		light(block(office, "Lounge lamp", CF(73, 14.5, -59), 6, 0.28, 1.53, ivory, neon, false), glow, 1.87, 17)
		for i = 0, 2 do
			seat(office, CF(67, 0, -63 + 3.38 * i) * turn(-pi / 2), teal)
		end
		art(office, CF(73, 6, -69.2) * south, 12, 6.5, 3)
		planter(office, CF(80, 0, -65), 1.32, "Bird of paradise")
		local quiet = sign(office, CF(73, 5, -49.8), 11, 3, "TAKE A BREATH", ivory, teal)
		prompt(quiet, "Lounge", "Take a moment", "Quiet lounge", nil, 12)
	end
	local function boundaries()
		hidden("Back of house", "Zone", "Kitchen", CF(-22, 7.8, -50.6), 124, 16, 38.8)
		hidden("Cooler", "Zone", "Freezer", CF(-72.5, 7.8, -60), 23, 16, 20)
		hidden("Office", "Zone", "Office", CF(62, 7.8, -50.6), 44, 16, 38.8)
		hidden("Quiet room", "Zone", "Jail", CF(73.5, 7.8, -59.5), 21, 16, 21)
		hidden("Upper level", "Zone", "VIP", CF(57, 25, 5), 54, 17, 69)
		for key, cf in
			{
				Jail = CF(73, 0, -59) * south,
				Exit = CF(0, 0, 57),
				StaffExit = CF(0, 0, -17) * south,
				VIPExit = CF(36, 0, -5),
			}
		do
			hidden(key, "Marker", key, cf, 1, 0.1, 1)
		end
		for name, view in
			{
				Lobby = { V(-25, 13, 68), V(0, 3, 46) },
				Kitchen = { V(-56, 13, -32), V(-3, 4, -55) },
				Dining = { V(-78, 14, -26), V(-4, 4, 7) },
				Pier = { V(-80, 19, 71), V(-110, 3, 8) },
			}
		do
			local cf = CFrame.lookAt(view[1], view[2])
			hidden(name, "Camera", name, cf, 0.2, 0.2, 0.2)
			block(shell, "Camera housing", cf * CF(0, 0, 1.11), 1.21, 0.81, 1.6, ink, metal, false)
			drum(shell, "Lens", cf * CF(0, 0, 0.21) * angles(pi / 2, 0, 0), 0.57, 0.21, steel, glass)
			ball(shell, "Recording", cf * CF(0.45, 0.29, 0.27), 0.14, 0.14, 0.14, coral, neon)
			local barHeight = (name == "Kitchen" and 15.68 or 34) - (cf.Position - cf.LookVector * 1.42).Y
			drum(
				shell,
				"Mount",
				CF(cf.Position - cf.LookVector * 1.42 + V(0, barHeight / 2, 0)),
				0.19,
				barHeight,
				ink,
				metal
			)
		end
	end
	local function sky()
		lighting.TimeOfDay = "16:48:00"
		lighting.GeographicLatitude = 34
		lighting.Brightness = 2.3
		lighting.Ambient = rgb(110, 107, 104)
		lighting.OutdoorAmbient = rgb(137, 149, 162)
		lighting.EnvironmentDiffuseScale = 0.47
		lighting.EnvironmentSpecularScale = 0.61
		lighting.GlobalShadows = true
		lighting.ExposureCompensation = 0.08
		object(
			"Atmosphere",
			lighting,
			"Sea air",
			{
				Density = 0.26,
				Offset = 0.05,
				Color = rgb(220, 231, 239),
				Decay = rgb(169, 168, 161),
				Glare = 0.17,
				Haze = 1.19,
			}
		)
		object("BloomEffect", lighting, "Lantern bloom", { Intensity = 0.22, Size = 19, Threshold = 1.1 })
		object("SunRaysEffect", lighting, "Afternoon", { Intensity = 0.035, Spread = 0.81 })
		object(
			"DepthOfFieldEffect",
			lighting,
			"Horizon",
			{ NearIntensity = 0, FarIntensity = 0.1, FocusDistance = 95, InFocusRadius = 106 }
		)
		object(
			"ColorCorrectionEffect",
			lighting,
			"Salt light",
			{ TintColor = rgb(255, 248, 235), Contrast = 0.04, Saturation = 0.08, Brightness = 0.015 }
		)
	end
	sky()
	harbor()
	boardwalk()
	pavilion()
	dining()
	reception()
	piano()
	backOfHouse()
	management()
	boundaries()
	require(script.Parent.Details)(root, {
		model = model,
		block = block,
		ball = ball,
		drum = drum,
		rod = rod,
		light = light,
		sign = sign,
		face = face,
		typeLine = typeLine,
		planting = planting,
		object = object,
	})
	require(script.Parent.TrainingStation)(root)
	return root
end
