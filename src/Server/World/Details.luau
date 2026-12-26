-- Grouped by trade for editing in Studio. Decorations never block a player's path or a line-of-sight query.
return function(root, kit)
	local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
	local pi, cos, sin, rgb = math.pi, math.cos, math.sin, Color3.fromRGB
	local function yaw(a)
		return A(0, a, 0)
	end
	local function roll(a)
		return A(0, 0, a)
	end
	local south = yaw(pi)
	local M = Enum.Material
	local wood, brasswork, marble, cloth, paint, neon = M.Wood, M.Metal, M.Marble, M.Fabric, M.SmoothPlastic, M.Neon
	local bronze, brass, gold, lit = rgb(136, 85, 40), rgb(196, 145, 71), rgb(246, 196, 114), rgb(255, 220, 156)
	local ink, navy, bay, surf = rgb(15, 31, 42), rgb(25, 57, 72), rgb(32, 92, 99), rgb(76, 146, 149)
	local cream, ivory, biscuit = rgb(238, 222, 188), rgb(255, 245, 220), rgb(207, 175, 121)
	local velvet, vermillion, coral = rgb(130, 48, 43), rgb(200, 66, 39), rgb(247, 132, 85)
	local mint, kelp, pine = rgb(130, 169, 99), rgb(70, 125, 97), rgb(30, 83, 61)
	local oak, walnut, mahogany = rgb(165, 102, 62), rgb(89, 56, 41), rgb(65, 37, 28)
	local nickel, steel, slate = rgb(208, 220, 221), rgb(134, 152, 155), rgb(65, 82, 88)
	local model, light, sign = kit.model, kit.light, kit.sign
	local function detail(p)
		p.CanQuery = false
		if math.min(p.Size.X, p.Size.Y, p.Size.Z) < 0.30 then
			p.CastShadow = false
		end
		return p
	end
	local function box(parent, name, cf, w, h, d, c, m, alpha, class)
		return detail(kit.block(parent, name, cf, w, h, d, c, m, false, alpha, class))
	end
	local function drum(parent, name, cf, dia, h, c, m)
		return detail(kit.drum(parent, name, cf, dia, h, c, m))
	end
	local function oval(parent, name, cf, w, h, d, c, m)
		return detail(kit.ball(parent, name, cf, w, h, d, c, m))
	end
	local function link(parent, name, base, a, b, r, c, m)
		return detail(kit.rod(parent, name, base * a, base * b, r, c, m))
	end
	local function disc(parent, name, cf, dia, h, c, m)
		return drum(parent, name, cf * A(pi / 2, 0, 0), dia, h, c, m)
	end
	local function wheel(parent, cf, r, clock)
		local group = model(parent, clock and "Tide clock" or "Mariner's rose")
		disc(group, "Cast bezel", cf, r * 2, 0.38, brass, brasswork)
		disc(group, "Inner bevel", cf * C(0, 0, -0.24), r * 1.88, 0.14, bronze, brasswork)
		disc(group, "Dial", cf * C(0, 0, -0.34), r * 1.78, 0.10, clock and cream or navy, paint)
		local count = clock and 12 or 16
		for i = 1, count do
			local major = i % 4 == 0
			local f = cf * roll(i * 2 * pi / count)
			if clock then
				box(group, "Chapter", f * C(0, r * 0.75, -0.447), 0.19, r * 0.19, 0.084, navy, brasswork)
			else
				local length = r * (major and 0.82 or (i % 2 == 0 and 0.52 or 0.30))
				for _, s in { -1, 1 } do
					local p = f * C(s * length * 0.066, length * 0.5, -0.45 - i * 0.011) * A(pi / 2, 0, -s * pi / 2)
					box(
						group,
						"Compass point",
						p,
						0.07,
						length * 0.132,
						length,
						s == 1 and gold or (major and ivory or bronze),
						brasswork,
						nil,
						"WedgePart"
					)
				end
			end
		end
		if clock then
			for i, v in { { -2.51, 0.48 }, { 1.257, 0.68 } } do
				box(
					group,
					"Hand",
					cf * roll(v[1]) * C(0, r * v[2] * 0.5, -0.47 - i * 0.077),
					0.21,
					r * v[2],
					0.094,
					navy,
					brasswork
				)
			end
		end
		disc(group, "Pivot", cf * C(0, 0, -0.69), r * 0.33, 0.53, clock and velvet or brass, brasswork)
	end
	local function sconce(parent, cf)
		box(parent, "Mount", cf, 1.46, 3.42, 0.26, bronze, brasswork)
		local shade = drum(parent, "Alabaster", cf * C(0, 0, -0.56), 0.91, 2.8, lit, neon)
		for _, s in { -1, 1 } do
			drum(parent, "Collar", cf * C(0, s * 1.45, -0.56), 1.12, 0.22, brass, brasswork)
			drum(parent, "Tie", cf * C(0.42 * s, 0, -0.81), 0.081, 2.77, brass, brasswork)
		end
		light(shade, lit, 0.68, 12)
	end
	local function arc(parent, base, r, drop, n, color)
		local function point(i)
			local a = i * pi / n
			return V(r * cos(a), drop * sin(a), 0)
		end
		for i = 1, n do
			local a, b = point(i - 1), point(i)
			local d = b - a
			local p = base * C((a + b) * 0.5) * C(0, 0.004 * (i % 2), 0.032 * (i % 2)) * roll(math.atan2(d.Y, d.X))
			box(parent, "Arch", p, d.Magnitude + 0.18, 1.55, 1.18, color, wood)
			box(parent, "Inlaid brass", p * C(0, -0.12, -0.64), d.Magnitude + 0.014, 0.18, 0.106, brass, brasswork)
		end
		box(parent, "Keystone", base * C(0, drop, 0), 1.75, 2.18, 1.59, brass, brasswork)
	end
	local function interiors()
		local g = model(root.Pavilion, "Arcades and coffered ceiling")
		for _, z in { -26, 13, 34 } do
			arc(g, C(0, 18.5, z) * south, 14, 10.5, 16, walnut)
			box(g, "Tie beam", C(0, 30.55, z), 29.14, 1.72, 2.46, navy, wood)
			box(g, "Cove", C(0, 29.64, z), 28.76, 0.112, 0.82, lit, neon)
			for _, x in { -14, 14 } do
				drum(g, "Capital", C(x, 18.03, z), 2.8, 0.73, brass, brasswork)
				drum(g, "Abacus", C(x, 18.38, z), 3.16, 0.34, walnut, wood)
				drum(g, "Bronze sleeve", C(x, 3.27, z), 1.92, 2.99, bronze, brasswork)
				drum(g, "Collar", C(x, 4.85, z), 2.19, 0.31, brass, brasswork)
				for _, s in { -1, 1 } do
					link(g, "Yoke", C(x, 0, z), V(0, 19.07, s * 0.7), V(0, 29.4, s * 6.95), 0.22, brass, brasswork)
				end
			end
		end
		for _, x in { -14, 14 } do
			box(g, "Longitudinal beam", C(x, 30.68, 11), 1.98, 1.42, 81.6, walnut, wood)
			box(g, "Fillet", C(x, 29.92, 11), 1.24, 0.16, 81.45, brass, brasswork)
		end
		for x = -55, 55, 22 do
			for z = -13, 39, 26 do
				local f = C(x, 33.84, z)
				box(g, "Coffer", f, 19.57, 0.32, 23.4, cream, marble)
				for _, s in { -1, 1 } do
					box(g, "Rebate", f * C(9.63 * s, -0.23, 0), 0.33, 0.17, 23.3, bronze, brasswork)
					box(g, "Rebate", f * C(0, -0.23, 11.53 * s), 18.91, 0.17, 0.3, bronze, brasswork)
				end
			end
		end
		local w = model(root.Dining, "Service wall")
		for _, x in { -65, -39, 39, 65 } do
			local f = C(x, 22.6, -29.21) * south
			box(w, "Raised panel", f, 23, 16.4, 0.39, navy, wood)
			for _, s in { -1, 1 } do
				box(w, "Inlay", f * C(10.8 * s, 0, -0.26), 0.13, 15.3, 0.14, brass, brasswork)
				box(w, "Inlay", f * C(0, 7.63 * s, -0.26), 21.36, 0.13, 0.14, brass, brasswork)
			end
			if x ~= 65 then
				disc(w, "Port", f * C(0, 0, -0.46), 10.65, 0.49, brass, brasswork)
				disc(w, "Port glass", f * C(0, 0, -0.77), 9.92, 0.21, surf, paint)
				for i = 0, 7 do
					oval(w, "Rivet", f * roll(i * pi / 4) * C(5.13, 0, -0.72), 0.21, 0.21, 0.19, gold, brasswork)
				end
				for _, s in { -1, 1 } do
					local h = s == 1 and 6.53 or 4.72
					box(
						w,
						"Sail",
						f * C(s * 1.44, h * 0.5 - 3, -1.02) * A(0, s * pi / 2, 0),
						0.16,
						h,
						2.51,
						s == 1 and ivory or cream,
						cloth,
						nil,
						"WedgePart"
					)
				end
				box(w, "Hull", f * C(0, -3.15, -1.04), 6, 0.41, 0.17, navy, wood)
			else
				sign(w, f * C(0, 0.15, -0.41), 17.6, 5, "THE CAPTAIN'S TABLE", gold, navy)
			end
		end
		wheel(w, C(0, 21.87, -29.23) * south, 7.27, true)
		box(w, "Frieze", C(0, 13, -29.2), 166, 1.32, 0.54, walnut, wood)
		for _, y in { 12.35, 13.65 } do
			box(w, "Picture rail", C(0, y, -28.86), 165.95, 0.23, 0.26, brass, brasswork)
		end
		for _, x in { -79, -58, -39, 27, 43 } do
			sconce(w, C(x, 7.75, -29.21) * south)
		end
		for _, z in { -16, 4, 24 } do
			for _, s in { -1, 1 } do
				local cf = C(s * 69, 0, z)
				for _, j in { -1, 1 } do
					local side = cf * C(0, 0, j * 5.48)
					box(w, "Banquette screen", side * C(0, 5.91, 0), 8.1, 2.25, 0.15, bay, M.Glass, 0.57)
					box(w, "Rail", side * C(0, 7.1, 0), 8.38, 0.23, 0.38, brass, brasswork)
					for i = -2, 2 do
						drum(w, "Divider", side * C(i * 2, 5.93, 0), 0.14, 2.26, brass, brasswork)
					end
					box(w, "Walnut back", side * C(0, 2.53, j * 0.13), 8.02, 4.21, 0.25, walnut, wood)
				end
			end
		end
		local floor = model(root.Dining, "Marquetry")
		for _, s in { -1, 1 } do
			for _, x in { 10, 35, 57, 81 } do
				if not (x == 35 and s == 1) then
					box(floor, "Stringing", C(s * x, 0.033, 18), 0.44, 0.055, 91, mahogany, wood)
					box(floor, "Thread", C(s * x, 0.081, 18), 0.114, 0.045, 90.95, brass, brasswork)
				end
			end
			for _, z in { -26, -6, 14, 33, 63 } do
				box(floor, "Border", C(s * 45.46, 0.029, z), 70.35, 0.05, 0.49, walnut, wood)
				for _, x in { 10, 57, 81 } do
					box(floor, "Diamond", C(s * x, 0.132, z) * yaw(pi / 4), 1.25, 0.05, 1.25, biscuit, marble)
				end
			end
		end
		for i = 0, 12 do
			local z = -24 + i * 6.97
			if z < 45 then
				for _, s in { -1, 1 } do
					local p = C(s * 6, 0.116, z) * yaw(pi / 4)
					box(floor, "Carpet lozenge", p, 1.18, 0.06, 1.18, gold, cloth)
					box(floor, "Inner weave", p * C(0, 0.055, 0), 0.93, 0.05, 0.93, navy, cloth)
				end
			end
		end
		for _, z in { -6, 32 } do
			local rose = C(0, 0.114, z)
			drum(floor, "Medallion", rose, 10.1, 0.06, brass, brasswork)
			drum(floor, "Inset", rose * C(0, 0.06, 0), 9.74, 0.06, navy, cloth)
			for i = 1, 16 do
				local p = rose * yaw(i * pi / 8)
				local length = i % 4 == 0 and 3.75 or (i % 2 == 0 and 2.21 or 1.17)
				oval(
					floor,
					"Wind rose",
					p * C(0, 0.113, -0.81 - length * 0.5),
					i % 2 == 0 and 0.59 or 0.29,
					0.054,
					length,
					i % 4 == 0 and ivory or brass,
					cloth
				)
			end
			drum(floor, "Centre", rose * C(0, 0.13, 0), 1.67, 0.09, brass, brasswork)
		end
	end
	local function balcony()
		local g = model(root.Mezzanine, "Balustrade")
		for _, z in { -22, -6, 10, 26 } do
			local f = C(50.84, 16.38, z) * yaw(pi / 2)
			box(g, "Fascia", f, 15.93, 1.78, 0.42, navy, wood)
			for _, s in { -1, 1 } do
				box(g, "Band", f * C(0, 0.72 * s, -0.24), 15.86, 0.13, 0.14, brass, brasswork)
				local beam = f * C(4 * s, 2.5, 0)
				for _, j in { -1, 1 } do
					box(g, "Diagonal", beam * C(0, 0, j * 0.092) * roll(j * 0.58), 0.13, 3.88, 0.15, brass, brasswork)
				end
			end
			box(g, "Indirect lighting", f * C(0, -1, 0.19), 15.68, 0.19, 0.56, lit, neon)
			light(drum(g, "Recess", C(68, 15.91, z), 3.1, 0.18, lit, neon), lit, 1.02, 17)
			for _, s in { -1, 1 } do
				local p = C(68, 15.91, z) * yaw(pi / 2)
				drum(g, "Ceiling band", p * C(0, s * 0.12, 0), 3.42, 0.09, brass, brasswork)
			end
		end
		for i = 1, 26 do
			local step = C(36, 17 * i / 26, 4.5 + i)
			box(g, "Axminster", step * C(0, 0.029, 0), 6.92, 0.058, 0.98, velvet, cloth)
			box(g, "Waterfall", step * C(0, -0.32, -0.535), 6.88, 0.66, 0.067, velvet, cloth)
			if i % 3 == 0 then
				for _, s in { -1, 1 } do
					box(g, "Step light", step * C(s * 4.1, -0.38, -0.544), 0.74, 0.18, 0.08, lit, neon)
				end
			end
		end
		for _, s in { -1, 1 } do
			local x = 36 + 5 * s
			for _, p in { C(x, 3.94, 5), C(x, 20.94, 31) } do
				drum(g, "Fluted stem", p * C(0, -1.99, 0), 0.57, 3.9, brass, brasswork)
				drum(g, "Collar", p, 0.91, 0.34, bronze, brasswork)
				light(oval(g, "Globe", p * C(0, 0.67, 0), 1.28, 1.3, 1.28, lit, neon), lit, 0.68, 9)
			end
		end
		for _, z in { -26, 13, 35 } do
			local p = C(52.35, 0, z)
			kit.drum(g, "Support", p * C(0, 8, 0), 1.26, 16, navy, wood, true)
			for _, y in { 1.42, 14.47 } do
				drum(g, "Plinth", p * C(0, y, 0), 1.75, 2.51, brass, brasswork)
			end
		end
	end
	local function reef()
		local g = model(root.Reception.Reef, "Reef habitat")
		local b = C(-58, 3.58, 36)
		for i = 1, 39 do
			local y = 0.28 * (1 + sin(i * 0.7))
			local p = b * C(i - 20, 0.09, 1.4 * cos(i * 7))
			oval(g, "Live rock", p * yaw(i), 1.29, 0.51 + y, 1.79, i % 3 == 0 and slate or biscuit, M.Slate)
			if i % 4 == 1 then
				for j = 1, 6 do
					local base = p * yaw(j * 2.4)
					local top = base * C(0.35 + j % 2 * 0.11, 0.81 + cos(i + j) * 0.28, 0) * roll(-0.19 - j % 3 * 0.21)
					oval(g, "Ribbon algae", top, 0.31, 1.79, 0.14, j % 2 == 0 and pine or mint, paint)
				end
			elseif i % 4 == 2 then
				local color = ({ coral, vermillion, gold })[i % 3 + 1]
				for _, s in { -1, 1 } do
					local branch = p * yaw(i * 3.1)
					link(g, "Coral trunk", branch, V(0, 0.12, 0), V(s * 0.45, 1.09, 0), 0.10, color, paint)
					for k = -1, 1 do
						local tip = V(0.45 * s + 0.34 * k, 1.69 + 0.22 * sin(i + k), 0.26 * k)
						link(g, "Antler", branch, V(0.45 * s, 1.09, 0), tip, 0.072, color, paint)
						oval(g, "Polyp", branch * C(tip), 0.17, 0.22, 0.17, cream, paint)
					end
				end
			elseif i % 4 == 3 then
				for j = 1, 4 do
					local pos = p * C(0.37 * cos(4 * j), 0, 0.37 * sin(4 * j))
					local h = 0.73 + 0.58 * (j % 3) * 0.71
					drum(g, "Tube sponge", pos * C(0, h / 2, 0), 0.39, h, i % 2 == 0 and gold or coral, paint)
					drum(g, "Opening", pos * C(0, h + 0.037, 0), 0.26, 0.075, velvet, paint)
				end
			end
		end
		for _, s in { -1, 1 } do
			for _, x in { -16, -8, 0, 8, 16 } do
				local p = b * C(x, -2.05, 2.89 * s) * yaw(s == 1 and pi or 0)
				box(g, "Cabinet", p, 7.53, 2.14, 0.21, walnut, wood)
				box(g, "Inset", p * C(0, 0, -0.124), 7.17, 1.79, 0.12, navy, wood)
				drum(g, "Handle", p * C(2.96, 0, -0.31), 0.13, 1.12, brass, brasswork)
			end
		end
		sign(g, C(-58, 11.65, 39.01) * south, 19.3, 0.87, "THE REEF", gold, navy)
	end
	local function flowers(g, cf, size)
		local function p(x, y, z)
			return cf * C(x * size, y * size, z * size)
		end
		oval(g, "Bud vase", p(0, 0.46, 0), 0.73 * size, 0.91 * size, 0.73 * size, bay, paint)
		drum(g, "Gilt neck", p(0, 0.95, 0), 0.36 * size, 0.34 * size, brass, brasswork)
		for i = 1, 5 do
			local x, z = 0.38 * cos(i * 2.4), 0.35 * sin(i * 2.4)
			local tip = V(x, 1.86 + 0.22 * cos(i), z) * size
			link(g, "Stem", cf, V(0, size, 0), tip, 0.034 * size, pine, paint)
			oval(g, "Peony", cf * C(tip), 0.52 * size, 0.41 * size, 0.49 * size, i % 2 == 0 and coral or ivory, cloth)
			oval(
				g,
				"Leaf",
				p(x * 1.2, 1.34, z * 1.2) * yaw(i * 2.4) * roll(0.38),
				0.71 * size,
				0.21 * size,
				0.32 * size,
				kelp,
				paint
			)
		end
	end
	local function service()
		for _, room in { root.Dining, root.Mezzanine, root.Promenade } do
			for _, t in room:GetChildren() do
				local top = t:FindFirstChild("Linen")
				if not top then
					continue
				end
				local id = top:GetAttribute("TableTop")
				local f = top.CFrame
				for _, s in { -1, 1 } do
					box(t, "Linen drop", f * C(3.48 * s, -0.44, 0), 0.13, 0.91, 4.39, top.Color, cloth)
					box(t, "Hem", f * C(3.56 * s, -0.79, 0), 0.052, 0.079, 4.31, brass, cloth)
				end
				if id % 2 == 0 or id >= 25 then
					flowers(t, f * C(0, 0.16, -1.27), 0.64)
				end
				if id >= 19 and id <= 24 then
					for j = 1, 12 do
						local base = f * yaw(j * pi / 6)
						link(t, "Umbrella rib", base, V(0, 5.91, 0), V(6.19, 5.31, 0), 0.065, oak, wood)
						oval(t, "Scallop", base * C(6.03, 5.22, 0), 0.41, 0.92, 3.15, j % 2 == 1 and cream or bay, cloth)
					end
				end
			end
		end
		local h = model(root.Reception, "Welcome")
		for _, x in { -9, 9 } do
			kit.drum(h, "Marble plinth", C(x, 1.97, 47), 2.78, 3.94, cream, marble, true)
			drum(h, "Cap", C(x, 4, 47), 2.99, 0.24, brass, brasswork)
			flowers(h, C(x, 4.12, 47), 2.23)
		end
		drum(h, "Bell base", C(-1.51, 4.19, 47.49), 1.25, 0.18, mahogany, wood)
		oval(h, "Bell", C(-1.51, 4.35, 47.49), 1.11, 0.64, 1.11, brass, brasswork)
		drum(h, "Button", C(-1.51, 4.68, 47.49), 0.25, 0.19, bronze, brasswork)
		for i = 1, 3 do
			local p = C(65.49, 1.41, 52.16 + 0.42 * i)
			box(h, "Pedal", p, 1.4, 0.19, 0.29, brass, brasswork)
			drum(h, "Rod", p * C(-0.55, 1.21, 0), 0.18, 2.41, brass, brasswork)
		end
	end
	local function exterior()
		local g = model(root.Pavilion, "Ocean liner facade")
		local head = C(0, 0, 72.88) * south
		-- A stepped central parapet raises the silhouette above the flat roofs of the dining wings.
		for i = 0, 3 do
			local w = 42 - 8 * i
			local h = 36.8 + 2.8 * i
			local z = 72.93 + i * 0.59
			box(g, "Stepped crown", C(0, h, z), w, 3.16, 2.59, navy, wood)
			box(g, "Cornice", C(0, h + 1.52, z), w + 0.93, 0.64, 3.11, brass, brasswork)
			box(g, "Concealed strip", C(0, h + 1.11, z + 1.39), w - 0.5, 0.16, 0.21, lit, neon)
		end
		wheel(g, C(0, 35.9, 76.5) * south, 8.42, false)
		for _, s in { -1, 1 } do
			for i = 1, 4 do
				local h = 10 - i * 1.4
				local x = s * (10 + i * 3.06)
				box(g, "Reed", C(x, 30.2, 72.35), 1.61, h, 1.41, bay, brasswork)
				box(g, "Gold edge", C(x, 30.2, 73.16), 0.32, h + 0.21, 0.28, brass, brasswork)
			end
			sconce(g, head * C(21.53 * s, 7, 0.89))
			for j = 1, 3 do
				local x = 25 + (j - 0.5) * 19.67
				local p = C(s * x, 14, 70.87)
				for i = -3, 3 do
					local color = i % 2 == 0 and bay or cream
					local canvas = p * C(i * 2.78, 0, 2.8) * A(0.44, 0, 0)
					box(g, "Canvas awning", canvas, 2.77, 0.25, 6.1, color, cloth)
					oval(g, "Valance", p * C(i * 2.78, -1.43, 5.58), 2.78, 1.75, 0.21, color, cloth)
				end
				for _, jamb in { -1, 1 } do
					link(g, "Arm", p, V(9.57 * jamb, -5, 0), V(9.57 * jamb, -1.42, 5.45), 0.11, brass, brasswork)
				end
				local rib = C(s * x, 27.64, 70.84)
				box(g, "Spandrel", rib, 19.48, 1.12, 0.62, bay, wood)
				box(g, "Pinstripe", rib * C(0, -0.47, 0.35), 19.36, 0.11, 0.15, brass, brasswork)
				disc(g, "Emblem", rib * C(0, 0, 0.52), 2.78, 0.41, brass, brasswork)
				disc(g, "Centre", rib * C(0, 0, 0.78), 2.28, 0.17, navy, paint)
			end
			for _, x in { 31, 75 } do
				local p = C(s * x, 37.52, 54)
				for i = 0, 3 do
					box(
						g,
						"Lantern base",
						p * C(0, 0.63 + i * 1.15, 0),
						13 - i * 1.56,
						1.22,
						12.84 - i * 1.56,
						i % 2 == 1 and bay or navy,
						wood
					)
				end
				box(g, "Lantern", p * C(0, 6.74, 0), 7.2, 4.3, 7.2, lit, neon)
				for _, a in { -1, 1 } do
					for _, b in { -1, 1 } do
						box(g, "Corner post", p * C(3.58 * a, 6.74, 3.58 * b), 0.53, 4.44, 0.53, navy, wood)
					end
				end
				box(g, "Cap", p * C(0, 9.15, 0), 9.28, 0.86, 9.28, brass, brasswork)
				oval(g, "Copper roof", p * C(0, 9.49, 0), 8.61, 6.47, 8.61, bay, brasswork)
				drum(g, "Spire", p * C(0, 13.03, 0), 0.37, 3.12, brass, brasswork)
				oval(g, "Final ball", p * C(0, 14.65, 0), 0.89, 0.89, 0.89, gold, brasswork)
			end
			for _, x in { 43, 65 } do
				local p = C(s * x, 0, 85)
				kit.block(g, "Planter box", p * C(0, 1.41, 0), 12.7, 2.82, 3.84, navy, wood, true)
				box(g, "Lip", p * C(0, 2.82, 0), 13.11, 0.42, 4.12, brass, brasswork)
				for i = -4, 4 do
					local shrub = p * C(i * 1.29, 3.59 + sin(i) * 0.28, sin(2 * i) * 0.58)
					oval(g, "Sea holly", shrub, 2.73, 2.31, 2.59, i % 2 == 0 and pine or kelp, M.Grass)
					oval(g, "Blossom", shrub * C(0, 1.02, 0.42), 0.92, 0.95, 1, i % 3 == 0 and coral or cream, cloth)
				end
			end
		end
		-- Overhead entrance soffit and recessed lighting.
		for i = -6, 6 do
			local cf = C(i * 3.29, 12.37, 77.59)
			box(g, "Soffit", cf, 3.17, 0.21, 11.8, walnut, wood)
			if i % 2 == 0 then
				drum(g, "Downlight", cf * C(0, -0.17, 0), 1.46, 0.17, lit, neon)
			end
		end
	end
	local function pier()
		local g = model(root.Promenade, "Harbor fittings")
		for _, z in { -54, -5, 46, 100 } do
			local p = C(-132.38, 3.2, z) * yaw(-pi / 2)
			box(g, "Life station", p, 0.52, 6.4, 0.53, navy, wood)
			sign(g, p * C(0, 2.56, -0.42), 4.5, 1.11, "LIFE RING", ivory, velvet)
			for i = 1, 16 do
				local f = p * roll(i * pi / 8) * C(0, 1.35, -0.54)
				drum(g, "Cork", f * roll(pi / 2), 0.59, 0.55, (i % 4 == 0 or i % 4 == 1) and ivory or vermillion, paint)
			end
		end
		-- Timber launch tied alongside the terrace. Hull sits in the water.
		local boat = C(-143, -4.47, 11)
		oval(g, "Launch hull", boat, 11.45, 5.91, 37.04, navy, wood)
		oval(g, "Boot stripe", boat * C(0, 0.68, 0), 11.56, 3.87, 37.1, ivory, paint)
		oval(g, "Varnished deck", boat * C(0, 1.19, 0), 11.39, 3.63, 36.72, oak, wood)
		box(g, "Cabin", boat * C(0, 3.07, 1.98), 7.64, 1.89, 12.8, cream, wood)
		box(g, "Windshield", boat * C(0, 5.1, 1.98), 7.49, 2.39, 12.55, bay, M.Glass, 0.24)
		box(g, "Canopy", boat * C(0, 6.44, 1.98), 8.56, 0.38, 13.47, cream, wood)
		for _, s in { -1, 1 } do
			for _, z in { -4.32, -1, 2, 5.19, 8.31 } do
				box(g, "Muntin", boat * C(3.72 * s, 5.02, z), 0.23, 2.41, 0.24, walnut, wood)
			end
			local aft = V(4, 2.47, 11.3 * s)
			local stern = V(10.1, 7.88, 15.5 * s)
			link(g, "Mooring line", boat, aft, stern, 0.136, biscuit, cloth)
			drum(g, "Bollard", boat * C(stern + V(0, -1.65, 0)), 1.21, 4.06, navy, brasswork)
			drum(g, "Top", boat * C(stern + V(0, 0.51, 0)), 1.68, 0.29, brass, brasswork)
		end
		drum(g, "Aerial", boat * C(0, 8.67, 4), 0.17, 4.16, nickel, brasswork)
		oval(g, "Running light", boat * C(0, 10.88, 4), 0.49, 0.67, 0.49, lit, neon)
	end
	local function galley()
		local g = model(root.Galley, "Kitchen fittings")
		for _, x in { -34, -14, 6, 26 } do
			local f = C(x, 0, -69.47)
			box(g, "Grout", f * C(0, 8, 0), 18.51, 9.64, 0.17, steel, marble)
			for row = 0, 5 do
				for j = -2, 2 do
					local shift = row % 2 == 1 and 0.57 or -0.57
					box(
						g,
						"Glazed tile",
						f * C(shift + j * 3.43, 4 + row * 1.56, 0.154),
						3.39,
						1.51,
						0.13,
						(row + j) % 4 == 0 and cream or ivory,
						paint
					)
				end
			end
			for i = -2, 2 do
				local control = C(x + i * 2.62, 2.32, -62.75) * A(pi / 2, 0, 0)
				drum(g, "Dial", control, 0.59, 0.26, ink, paint)
				drum(g, "Cap", control * C(0, 0.15, 0), 0.44, 0.09, nickel, brasswork)
				box(g, "Setting", control * C(0, 0.21, 0.11), 0.055, 0.054, 0.18, velvet, paint)
			end
			box(g, "Rubber mat", C(x, 0.056, -59.7), 15.8, 0.11, 4.8, slate, M.Rubber)
			for i = -6, 6 do
				box(g, "Tread", C(x + 1.14 * i, 0.139, -59.7), 0.43, 0.067, 4.26, ink, M.Rubber)
			end
		end
		for _, x in { -28, 10 } do
			local p = C(x, 10.88, -49)
			for _, s in { -1, 1 } do
				drum(g, "Hanger", p * C(6.5 * s, 2.4, 0), 0.17, 4.8, steel, brasswork)
				box(g, "Copper rack", p * C(0, 0, 1.33 * s), 13.64, 0.32, 0.33, bronze, brasswork)
				box(g, "End", p * C(6.5 * s, 0, 0), 0.29, 0.34, 2.53, bronze, brasswork)
			end
			for i = -3, 3 do
				local pan = p * C(i * 1.84, -2.31, i % 2 == 0 and 1.33 or -1.33) * yaw(i * 0.19)
				box(g, "Pan handle", pan * C(0, 1.47, 0), 0.23, 1.79, 0.24, slate, brasswork)
				disc(g, "Copper pan", pan, 1.73, 0.52, i % 2 == 0 and bronze or brass, brasswork)
				disc(g, "Pan interior", pan * C(0, 0, 0.27), 1.52, 0.07, steel, brasswork)
			end
		end
		for _, s in { -1, 1 } do
			local prep = C(s * 7.3, 4.06, -31.66)
			for i = 0, 6 do
				drum(g, "Plate stack", prep * C(0, i * 0.145, 0), 1.82, 0.145, ivory, paint)
			end
		end
		for j = 1, 4 do
			local f = C(27.1 + j * 2.3, 0, -34)
			for i = 1, 3 do
				local row = f * C(0, 2.74 * i - 1, 0)
				kit.block(g, "Supply shelf", row, 2.29, 0.23, 4, walnut, wood, true)
				for k = 1, 3 do
					local bottle = row * C(0, 0.2, 1.08 * (k - 2))
					local glass = ({ kelp, bay, coral, velvet })[(i + j + k) % 4 + 1]
					drum(g, "Bottle", bottle * C(0, 0.66, 0), 0.77, 1.44, glass, M.Glass)
					drum(g, "Label", bottle * C(0, 0.65, 0), 0.8, 0.58, cream, paint)
					drum(g, "Neck", bottle * C(0, 1.64, 0), 0.31, 0.61, glass, M.Glass)
					drum(g, "Cork", bottle * C(0, 1.99, 0), 0.34, 0.18, oak, wood)
				end
			end
		end
		for _, x in { 28.08, 37.61 } do
			box(g, "Cupping shelf", C(x, 4.94, -34), 0.36, 9.88, 4.04, steel, brasswork)
		end
		local o = model(root.Harbormaster, "Writing desk")
		for i = 1, 5 do
			local p = C(74, 3.51 + i * 0.27, -38.54) * yaw(i * 0.037)
			box(o, "Ledger", p, 2.83, 0.24, 2.44, i % 2 == 0 and bay or velvet, cloth)
			box(o, "Pages", p * C(0.06, 0, 0), 2.79, 0.16, 2.46, cream, paint)
		end
		drum(o, "Lamp", C(65, 3.67, -39), 1.41, 0.26, brass, brasswork)
		drum(o, "Stem", C(65, 4.88, -39), 0.15, 2.35, brass, brasswork)
		light(oval(o, "Banker's shade", C(65, 6.09, -39), 2.41, 1, 1.24, kelp, M.Glass), lit, 0.73, 9)
		box(o, "Keyboard", C(70, 3.61, -40.92), 4.41, 0.18, 1.38, ink, paint)
		for i = -5, 5 do
			box(o, "Keys", C(70 + 0.36 * i, 3.73, -40.92), 0.28, 0.11, 1, slate, paint)
		end
	end
	interiors()
	balcony()
	reef()
	service()
	exterior()
	pier()
	galley()
end
