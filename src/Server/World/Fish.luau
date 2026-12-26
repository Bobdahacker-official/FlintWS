-- Original reef fish. Cross-sections run from the caudal peduncle to the lips.
-- The same stations generate the baked faceted hull and the finer editable surface.
local V, CF, rot = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local ink, ivory = Color3.fromHex("0B1D36"), Color3.fromHex("FFEDC4")
local species = {
	{
		name = "Flame angelfish",
		height = 0.59,
		shade = "F55B23",
		belly = "FFB033",
		bar = "39255E",
		fin = "5A27A3",
		edge = "16DCE6",
		style = 1,
	},
	{
		name = "Queen angelfish",
		height = 0.61,
		shade = "1462BD",
		belly = "3DBCB0",
		bar = "14E6E5",
		fin = "15398E",
		edge = "FFCF1E",
		style = 2,
	},
	{
		name = "Copperband butterflyfish",
		height = 0.53,
		shade = "FFE878",
		belly = "FFECC2",
		bar = "DF5221",
		fin = "F59517",
		edge = "602741",
		style = 3,
	},
	{
		name = "Royal gramma",
		height = 0.39,
		shade = "7A23B3",
		belly = "E83DA7",
		bar = "FBA833",
		fin = "EA9424",
		edge = "FBD739",
		style = 4,
	},
}
for _, sp in species do
	for _, key in { "shade", "belly", "bar", "fin", "edge" } do
		sp[key] = Color3.fromHex(sp[key])
	end
end
local function material(parent, name, cf, size, color, class)
	local p = Instance.new(class or "Part")
	p.Name = name
	p.Anchored = true
	p.CanTouch = false
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.CFrame = cf
	p.Parent = parent
	return p
end
local function gem(parent, name, cf, size, color)
	local part = material(parent, name, cf, size, color)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end
local function facet(parent, name, frame, a, b, c, color, thickness)
	local x, y, z = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	if x >= y and x >= z then
		a, c = c, a
	elseif y >= x and y >= z then
		a, b = b, a
	end
	local ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local back = bc.Unit
	local up = back:Cross(right).Unit
	local h = math.abs(ab:Dot(up))
	local function half(point, width, sign)
		if width < 0.003 then
			return
		end
		local localCF = CFrame.fromMatrix((a + point) / 2, right * sign, up, back * sign)
		material(parent, name, frame * localCF, V(thickness, h, width), color, "WedgePart")
	end
	half(b, math.abs(ab:Dot(back)), 1)
	half(c, math.abs(ac:Dot(back)), -1)
end
local sections = {
	{ -1, 0.19, 0.21 },
	{ -0.79, 0.30, 0.35 },
	{ -0.58, 0.66, 0.61 },
	{ -0.36, 0.86, 0.84 },
	{ -0.17, 0.96, 0.94 },
	{ 0, 1, 1 },
	{ 0.18, 0.97, 0.95 },
	{ 0.33, 0.89, 0.88 },
	{ 0.48, 0.78, 0.78 },
	{ 0.59, 0.68, 0.68 },
	{ 0.70, 0.55, 0.54 },
	{ 0.82, 0.33, 0.36 },
	{ 0.93, 0.16, 0.21 },
	{ 1, 0.075, 0.09 },
}
local function pigment(sp, x, y)
	local lower = sp.shade:Lerp(sp.belly, math.clamp(0.33 - y * 0.84, 0, 1))
	if sp.style == 4 and x < -0.18 - 0.11 * y then
		return sp.bar
	end
	if sp.style == 2 and x < -0.76 then
		return sp.edge
	end
	local stripe = math.abs(x + 0.465) < 0.121 or math.abs(x - 0.07) < 0.12 or math.abs(x - 0.545) < 0.097
	if sp.style == 1 and stripe and y > -0.36 then
		return sp.bar
	end
	if sp.style == 3 and stripe then
		return sp.bar
	end
	if sp.style == 2 and math.abs(y + 0.35 * x) < 0.095 then
		return sp.bar
	end
	if y > 0.81 then
		return lower:Lerp(sp.fin, 0.45)
	end
	return lower
end

-- The angular winding runs from the dorsal ridge toward positive Z.
local function hull(sp, fine, emit)
	local rings = if fine then 20 else 4
	local previous
	local nose, root = V(1, 0, 0), V(-1, 0, 0)
	for i, s in sections do
		if not fine and (i == 2 or i == 5 or i == 8 or i == 11 or i == 13) then
			continue
		end
		local row = {}
		for j = 1, rings do
			local angle = (j - 1) * 2 * pi / rings
			row[j] = V(s[1], sp.height * s[2] * math.cos(angle), 0.29 * s[3] * math.sin(angle))
		end
		for j = 1, rings do
			local nextJ = j % rings + 1
			if previous then
				local a, b, c, d = previous[j], previous[nextJ], row[nextJ], row[j]
				local mid = (a + b + c + d) / 4
				local color = pigment(sp, mid.X, mid.Y / sp.height)
				emit(a, b, c, color)
				emit(a, c, d, color)
			else
				emit(root, row[nextJ], row[j], sp.fin)
			end
			if i == #sections then
				emit(nose, row[j], row[nextJ], sp.shade)
			end
		end
		previous = row
	end
end

local function fin(model, name, frame, size, color, a, b, c)
	facet(model, name, frame, a * size, b * size, c * size, color, 0.046 * size)
end
local function anatomy(fish, sp, frame, size)
	local h = sp.height
	local tail = Instance.new("Model")
	tail.Name = "Tail"
	local base = frame * CF(-size, 0, 0)
	local pin = material(tail, "Tail base", base, V(0.2, 0.26, 0.15) * size, sp.fin)
	tail.PrimaryPart = pin
	tail.Parent = fish
	local fork = sp.style == 2 and 0.36 or 0.49
	for _, side in { -1, 1 } do
		local tip = V(-0.70, side * 0.49, 0)
		local pivot = V(0, side * 0.09, 0)
		local notch = V(-fork, 0, 0)
		fin(tail, "Tail fan", base, size, sp.style == 2 and sp.edge or sp.fin, pivot, tip, notch)
		fin(tail, "Tail rim", base, size, sp.style == 2 and sp.bar or sp.edge, tip, V(-0.81, side * 0.56, 0), notch)
		fin(tail, "Tail ray", base, size, sp.belly, pivot, tip, V(-0.56, side * 0.45, 0))
	end
	fin(tail, "Tail fan", base, size, sp.fin, V(0, 0.09, 0), V(-fork, 0, 0), V(0, -0.09, 0))
	local sail = V(sp.style == 2 and -1.02 or -0.61, h * 1.32, 0)
	local crown = V(0.38, h * 0.81, 0)
	fin(fish, "Dorsal sail", frame, size, sp.fin, sail, crown, V(-0.79, h * 0.21, 0))
	fin(fish, "Dorsal rim", frame, size, sp.edge, sail, crown, V(sail.X + 0.18, sail.Y + 0.055, 0))
	fin(fish, "Anal fin", frame, size, sp.fin, V(-0.85, -h * 1.07, 0), V(-0.65, -h * 0.25, 0), V(0.35, -h * 0.84, 0))
	gem(fish, "Lip", frame * CF(0.99 * size, -0.02 * size, 0), V(0.14, 0.12, 0.14) * size, sp.belly)
	gem(fish, "Mouth", frame * CF(1.026 * size, -0.028 * size, 0), V(0.098, 0.04, 0.134) * size, ink)
	for _, side in { -1, 1 } do
		local eye = frame * CF(0.678 * size, h * 0.188 * size, side * 0.153 * size)
		gem(fish, "Iris", eye, V(0.239, 0.239, 0.108) * size, ivory)
		gem(fish, "Pupil", eye * CF(0.019 * size, 0, side * 0.042 * size), V(0.163, 0.165, 0.082) * size, ink)
		gem(
			fish,
			"Catchlight",
			eye * CF(0.054 * size, 0.044 * size, side * 0.083 * size),
			V(0.044, 0.048, 0.03) * size,
			ivory
		)
		local pectoral = frame * CF(0.23 * size, -0.08 * size, side * 0.257 * size)
		fin(
			fish,
			"Pectoral",
			pectoral,
			size,
			sp.edge,
			V(0.16, 0.08, 0),
			V(0.03, -0.11, 0),
			V(-0.37, -0.16, side * 0.23)
		)
		fin(
			fish,
			"Pectoral ray",
			pectoral,
			size,
			sp.fin,
			V(0.16, 0.08, 0),
			V(-0.25, 0.026, side * 0.16),
			V(-0.37, -0.16, side * 0.23)
		)
		if sp.style == 3 then
			gem(
				fish,
				"Eyespot",
				frame * CF(-0.48 * size, h * 0.49 * size, side * 0.15 * size),
				V(0.22, 0.19, 0.073) * size,
				ink
			)
		end
	end
end

local Fish = {}
function Fish.pose(center, radius, phase, clock, speed)
	local a = phase + clock * speed
	local dx, dz = radius * math.cos(a), -0.57 * math.sin(a)
	local yaw = math.atan2(-dz, dx)
	local bob = 0.091 * math.sin(a * 3 + 0.7)
	local turn = 0.046 * math.sin(phase + clock * 4.8)
	return center
		* CF(radius * math.sin(a), bob, 0.57 * math.cos(a))
		* rot(0, yaw + turn, 0.043 * math.cos(a * 3 + 0.7))
end
local function school(parent, center, size)
	-- Each fish has a non-overlapping corridor. Leave the bottom 2.2 studs to coral.
	for i = 1, 8 do
		local row = math.floor((i - 1) / 4)
		local col = (i - 1) % 4
		local sp = species[(col + row * 3) % 4 + 1]
		local scale = ({ 0.89, 1.04, 0.85, 0.97 })[(col + row) % 4 + 1]
		local radius = size.X / 8 - 1.99
		local lane = center
			* CF((col - 1.5) * size.X / 4, 1.05 + (row - 0.5) * 2.27, (col + row) % 2 == 0 and -0.11 or 0.11)
		local phase = i * 2.125
		local speed = 0.32 + (i * 7 % 5) * 0.034
		local frame = Fish.pose(lane, radius, phase, 0, speed)
		local fish = Instance.new("Model")
		fish.Name = sp.name
		fish:SetAttribute("Swim", radius)
		fish:SetAttribute("Lane", lane)
		fish:SetAttribute("Phase", phase)
		fish:SetAttribute("Speed", speed)
		fish:SetAttribute("Species", sp.style)
		fish:SetAttribute("Length", scale)
		local pivot = material(fish, "Spine", frame, V(0.12, 0.12, 0.12), sp.shade)
		pivot.Transparency = 1
		fish.PrimaryPart = pivot
		local shell = Instance.new("Model")
		shell.Name = "Facets"
		hull(sp, false, function(a, b, c, color)
			facet(shell, "Scale", frame, a * scale, b * scale, c * scale, color, 0.013)
		end)
		shell.Parent = fish
		anatomy(fish, sp, frame, scale)
		fish:SetAttribute("PartCount", #fish:GetDescendants())
		fish.Parent = parent
	end
end
-- One skin per species. Cloned MeshParts all reference the same editable data.
local skins = {}
local function skin(index)
	local service = game:GetService("AssetService")
	local mesh = service:CreateEditableMesh()
	if not mesh then
		return nil
	end
	local pointIds, colorIds = {}, {}
	local function vertex(p)
		if not pointIds[p] then
			pointIds[p] = mesh:AddVertex(p)
		end
		return pointIds[p]
	end
	hull(species[index], true, function(a, b, c, color)
		local triangle = mesh:AddTriangle(vertex(a), vertex(b), vertex(c))
		local id = colorIds[color]
		if not id then
			id = mesh:AddColor(color, 1)
			colorIds[color] = id
		end
		mesh:SetFaceColors(triangle, { id, id, id })
	end)
	mesh:RemoveUnused()
	local part =
		service:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box })
	part.Name = "Scales"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = Color3.new(1, 1, 1)
	return { part = part, data = mesh }
end
function Fish.refine(model)
	local index = model:GetAttribute("Species")
	local shell = model:FindFirstChild("Facets")
	if not shell then
		return
	end
	if skins[index] == nil then
		local ok, result = pcall(skin, index)
		skins[index] = ok and result or false
	end
	if not skins[index] or not model.Parent then
		return
	end
	local copy = skins[index].part:Clone()
	copy.Size = V(2, 2 * species[index].height, 0.58) * model:GetAttribute("Length")
	copy.CFrame = model.PrimaryPart.CFrame
	copy.Parent = model
	shell:Destroy()
end
return setmetatable(Fish, {
	__call = function(_, ...)
		school(...)
	end,
})
