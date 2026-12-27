-- Baked botanical geometry. No texture or mesh permissions are needed in Studio.
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local function turn(a)
	return A(0, a, 0)
end
local color = Color3.fromHex
local deep, bay, moss, grass, sage, yellowGreen =
	color("173F35"), color("205C45"), color("3F7847"), color("6B984A"), color("7DAD91"), color("ACBF60")
local bark, stem, straw, bronze, gilt =
	color("664334"), color("7C7541"), color("D9B56C"), color("996636"), color("D7A35E")
local pearl, ivory, salmon, hibiscus, rose =
	color("F4E4C9"), color("FFF6D9"), color("F78D68"), color("DE4E40"), color("B43D58")
local teal, navy, umber = color("276D6B"), color("173541"), color("48342B")
local foliage = { deep, bay, moss, grass, sage, yellowGreen }
local M = Enum.Material
local Botany = {}
local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function part(g, name, cf, w, h, d, c, material, solid, wedge)
	local p = Instance.new(wedge and "WedgePart" or "Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = solid == true
	p.CastShadow = solid == true or (w * h * d > 0.1 and not wedge)
	p.Size = V(w, h, d)
	p.CFrame = cf
	p.Color = c
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = g
	return p
end
local function cylinder(g, name, cf, d, h, c, m, collide)
	local p = part(g, name, cf * A(0, 0, pi / 2), h, d, d, c, m, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function branch(g, name, a, b, d, c)
	local axis = (b - a).Unit
	local up = math.abs(axis.Y) > 0.98 and V(1, 0, 0) or V(0, 1, 0)
	local sep = axis:Cross(up).Unit
	local p = part(g, name, CFrame.fromMatrix((a + b) / 2, axis, sep), (a - b).Magnitude, d, d, c, M.Wood)
	p.Shape = Enum.PartType.Cylinder
	return p
end
-- Opposite halves turn along the rib. A separate base triangle gives the broad leaves
-- a taper in both directions, while reed blades narrow all the way from the stem.
local function blade(g, name, a, b, side, width, c, crease, short)
	local rib = (b - a).Unit
	local d = (b - a).Magnitude
	local tilt = side:Cross(rib).Unit
	local half = width / 2
	for _, s in { -1, 1 } do
		local y = (rib:Cross(tilt) * s + tilt * crease).Unit
		local x = y:Cross(rib)
		local ld = short and 0 or d * 0.36
		local tint = s == 1 and c or c:Lerp(deep, 0.24)
		local function span(u, v)
			local midpoint = a + rib * ((u + v) / 2) + y * (half / 2)
			local k = v > u and 1 or -1
			local cf = CFrame.fromMatrix(midpoint, x * k, y, rib * k)
			part(g, name, cf, math.max(0.05, 0.053 * width), half, math.abs(v - u), tint, M.SmoothPlastic, false, true)
		end
		if ld > 0 then
			span(0, ld)
		end
		span(d, ld)
	end
end
local function petal(g, name, cf, w, h, d, c)
	local p = part(g, name, cf, w, h, d, c)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
end
local function flower(g, cf, r, c, n)
	for j = 1, n do
		local p = cf * turn(j * 2 * pi / n)
		local hue = c:Lerp(ivory, 0.09 * (j % 3))
		petal(
			g,
			"Petal",
			p * C(0.48 * r, 0.14 * r, 0) * A(0.16, 0, 0.31),
			1.12 * r,
			math.max(0.05, r * 0.26),
			r * 0.88,
			hue
		)
	end
	petal(g, "Pollen", cf * C(0, 0.23 * r, 0), 0.64 * r, 0.49 * r, 0.64 * r, gilt)
end

local function broadleaf(g, f, s, n)
	for i = 1, n do
		local p = f * turn(i * 2.4)
		local h = 1 + 1.55 * i / n
		local x = 1.18 - i / n * 0.96
		local a = p * V(0.16 * s, 0, 0)
		local b = p * (V(x * 0.67, h * 0.78, 0) * s)
		local c = p * (V(x * 1.44 + 0.67, h * 1.49 + 0.31 * sin(i), 0) * s)
		branch(g, "Petiole", a, b, 0.052 * s, stem)
		local col = foliage[2 + i % 4]
		blade(g, "Bird of paradise", b, c, p.ZVector, 0.92 * s, col, 0.32, false)
		if n >= 7 then
			branch(g, "Midrib", b, b:Lerp(c, 0.86), 0.051, col:Lerp(yellowGreen, 0.6))
		end
	end
end

local function reed(g, f, s)
	for i = 1, 14 do
		local p = f * turn(2.4 * i)
		local k = i / 14
		local a = p * V(0.47 * s, 0, 0)
		local b = p * V(s * (1.94 - 1.57 * k), s * (0.77 + k * 1.97), 0)
		blade(g, "Dune grass", a, b, p.ZVector, s * (0.36 + 0.09 * sin(i)), foliage[2 + i % 5], 0.59, true)
	end
	for i = 1, 3 do
		local p = f * turn(2 * pi * i / 3)
		local head = p * V(0.88 * s, (2.63 + 0.3 * sin(i * 2)) * s, 0)
		branch(g, "Sea oat", p.Position, head, 0.056, straw)
		for j = 1, 4 do
			local cf = C(head)
				* p.Rotation
				* C(0.073 * s * j, 0.124 * s * j, (-1) ^ j * 0.049 * s)
				* A((-1) ^ j * 0.43, 0, -0.48)
			petal(g, "Seed husk", cf, 0.127 * s, 0.32 * s, 0.099 * s, j % 2 == 0 and gilt or straw)
		end
	end
end
local function palm(g, f, s)
	local trunk = f * V(0.18 * s, 1.37 * s, 0)
	local crown = f * V(0.09 * s, 2.67 * s, 0.15 * s)
	branch(g, "Cane", f.Position, trunk, 0.21 * s, bark)
	branch(g, "Cane", trunk, crown, 0.17 * s, stem)
	for j = 1, 6 do
		local p = j <= 3 and f.Position:Lerp(trunk, j / 3) or trunk:Lerp(crown, (j - 3) / 3)
		cylinder(g, "Leaf scar", C(p), s * (j <= 3 and 0.239 or 0.193), s * 0.06, straw, M.Wood)
	end
	for i = 1, 7 do
		local p = C(crown) * f.Rotation * turn(i * 2.4)
		local reach = 2.17 - 0.49 * i / 7
		local height = 0.6 + 1.52 * i / 7
		local middle = p * V(0.54 * reach * s, height * s, 0)
		local tip = p * V(reach * s, (height - 1.01 + sin(3 * i) * 0.45) * s, 0)
		branch(g, "Arching stem", crown, middle, s * 0.063, stem)
		branch(g, "Frond", middle, tip, 0.062, moss)
		for j = 1, 4 do
			local q = j <= 2 and crown:Lerp(middle, j * 0.5) or middle:Lerp(tip, (j - 2) * 0.5)
			for _, side in { -1, 1 } do
				local d = V(0.58, 0.08 - 0.16 * j, side * (0.88 - 0.11 * j + 0.08 * sin(i)))
				local b = q + p:VectorToWorldSpace(d * s)
				blade(g, "Pinna", q, b, p.RightVector * side, 0.35 * s, foliage[2 + (i + j) % 4], 0.26, true)
			end
		end
	end
end

local function rosebush(g, f, s, tint, n)
	for i = 1, n do
		local p = f * turn(i * 2.4)
		local b = p * (V(0.49, 0.76 + 0.27 * sin(i), 0) * s)
		local a = p * (V(0.12, 0, 0) * s)
		branch(g, "Rose cane", a, b, 0.105 * s, bark)
		local c = p * (V(1.1 + 0.23 * sin(i * 4), 1.21 + 0.33 * cos(i * 1.8), 0.23 * sin(i)) * s)
		branch(g, "New growth", b, c, 0.065 * s, moss)
		for j = 1, 4 do
			local start = if j == 1 then a:Lerp(b, 0.64) else b:Lerp(c, (j - 2) / 3)
			local direction = turn((-1) ^ j * (0.68 + 0.19 * j))
			local tip = start + (p * direction):VectorToWorldSpace(V(0.86 + 0.12 * sin(i), j * 0.12 - 0.19, 0) * s)
			blade(
				g,
				"Rose leaflet",
				start,
				tip,
				(p * direction).ZVector,
				s * (0.56 + 0.12 * sin(i + j)),
				foliage[1 + (i + j) % 4],
				0.31,
				false
			)
		end
		if i % 2 == 1 then
			flower(g, C(c) * p.Rotation * A(0, 0, -0.78), s * (0.35 + 0.05 * cos(i)), i % 3 == 1 and salmon or tint, 5)
		else
			blade(
				g,
				"Terminal leaflet",
				c,
				c + p:VectorToWorldSpace(V(0.73, 0.17, 0) * s),
				p.ZVector,
				s * 0.46,
				moss,
				0.23,
				false
			)
		end
	end
end

function Botany.planter(parent, cf, s, species)
	local g = model(parent, species)
	g:SetAttribute("Planting", species)
	local body = if species == "Sea oats"
		then navy
		elseif species == "Kentia palm" then teal
		elseif species == "Beach rose" then pearl
		else color("DBB488")
	local finish = if body == pearl then M.Marble else M.SmoothPlastic
	local function band(name, y, d, h, c, m, solid)
		return cylinder(g, name, cf * C(0, y * s, 0), s * d, s * h, c, m, solid)
	end
	band("Foot", 0.105, 1.94, 0.21, bronze, M.Metal)
	band("Cachepot", 1.04, 2.22, 1.66, body, finish, true)
	band("Lower band", 0.31, 2.28, 0.077, gilt, M.Metal)
	band("Rim", 1.91, 2.44, 0.22, body, finish)
	band("Lip", 2.025, 2.47, 0.07, gilt, M.Metal)
	band("Compost", 2.073, 2.19, 0.077, umber, M.Ground)
	local seed = (cf.X * 0.33 + cf.Z * 0.61)
	for j = 1, 5 do
		local p = cf * turn(j * 2.4 + seed) * C(0.77 * s, 2.12 * s, 0)
		petal(g, "River stone", p, 0.29 * s, 0.17 * s, (0.35 + 0.17 * sin(j)) * s, j % 2 == 0 and straw or pearl)
	end
	local base = cf * C(0, 2.08 * s, 0) * turn(seed)
	if species == "Kentia palm" then
		palm(g, base, s)
	elseif species == "Beach rose" then
		rosebush(g, base, s * 0.86, if cf.X > 0 then ivory else rose, 5)
	elseif species == "Sea oats" then
		reed(g, base, s)
	else
		broadleaf(g, base, s, s < 1 and 5 or 8)
	end
end
-- Boardwalk troughs mix woody beach roses with wind-combed oats and trailing foliage.
function Botany.trough(parent, cf)
	local g = model(parent, "Rose garden")
	g:SetAttribute("Planting", "Mixed border")
	part(g, "Planter box", cf * C(0, 1.41, 0), 12.7, 2.82, 3.84, navy, M.Wood, true)
	for _, side in { -1, 1 } do
		for j = -2, 2 do
			local p = cf * C(2.45 * j, 1.44, 1.96 * side)
			part(g, "Panel", p, 2.36, 2.17, 0.15, teal, M.Wood)
			part(g, "Moulding", p * C(0, 0, 0.094 * side), 2.09, 1.86, 0.063, navy, M.Wood)
		end
		part(g, "Lower rail", cf * C(0, 0.28, 1.97 * side), 12.81, 0.18, 0.21, bronze, M.Metal)
		part(g, "Cap", cf * C(0, 2.92, 1.91 * side), 13.04, 0.28, 0.35, gilt, M.Metal)
		part(g, "End", cf * C(6.34 * side, 2.92, 0), 0.36, 0.28, 3.46, gilt, M.Metal)
	end
	part(g, "Soil", cf * C(0, 2.86, 0), 12.31, 0.12, 3.41, umber, M.Ground)
	local phase = cf.X * 0.41
	for j = -1, 1 do
		local p = cf * C(j * 3.68, 2.89, 0.26 * cos(phase + j)) * turn(j * 1.13 + phase)
		local hue = if j == 0 then ivory elseif j == -1 then hibiscus else rose
		rosebush(g, p, 1.29 + 0.23 * sin(phase + j), hue, 4)
	end
	for _, x in { -5.31, -1.86, 1.86, 5.31 } do
		local f = cf * C(x, 2.91, -0.59) * turn(x)
		for j = 1, 7 do
			local p = f * turn(2.4 * j)
			local base = p * V(0.25, 0, 0)
			local tip = p * V(1.13 - 0.11 * j, 1.14 + j * 0.29 + sin(x) * 0.54, 0)
			blade(g, "Beach grass", base, tip, p.ZVector, 0.32, foliage[2 + j % 5], 0.37, true)
		end
		local start = cf * V(x, 2.93, 1.38)
		local elbow = cf * V(x + 0.18, 3.44, 2.11)
		local endPoint = cf * V(x + 0.26, 2.12 + 0.38 * sin(x), 2.21)
		branch(g, "Trailing stem", start, elbow, 0.066, grass)
		branch(g, "Trailing stem", elbow, endPoint, 0.066, moss)
		for j = 0, 4 do
			local a = elbow:Lerp(endPoint, j / 4)
			local sign = j % 2 == 0 and 1 or -1
			petal(
				g,
				"Silver falls",
				C(a) * A(0.36, 0, sign * 0.88) * C(0, -0.238, 0),
				0.48,
				0.72,
				0.092,
				j % 2 == 0 and sage or grass
			)
		end
	end
end

function Botany.bouquet(parent, f, s)
	local g = model(parent, "Garden posy")
	g:SetAttribute("Planting", "Cut flowers")
	petal(g, "Celadon vase", f * C(0, 0.43 * s, 0), 0.73 * s, 0.91 * s, 0.73 * s, teal)
	cylinder(g, "Gilt neck", f * C(0, 0.89 * s, 0), 0.36 * s, 0.34 * s, gilt, M.Metal)
	for i = 1, 3 do
		local p = f * turn(i * pi * 2 / 3 + f.X)
		local tip = p * V(0.39 * s, (1.94 + 0.23 * sin(i * 2)) * s, 0)
		local base = p * V(0, 0.88 * s, 0)
		branch(g, "Stem", base, tip, math.max(0.05, 0.044 * s), moss)
		local edge = p * V(0.73 * s, 1.49 * s, 0)
		blade(g, "Sprig", base:Lerp(tip, 0.31), edge, p.ZVector, 0.32 * s, foliage[i + 2], 0.34, true)
		flower(g, C(tip) * p.Rotation * A(0, 0, -0.83), s * 0.37, ({ ivory, hibiscus, salmon })[i], 5)
	end
end
return Botany
