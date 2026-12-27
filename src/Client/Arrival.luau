-- Local wayfinding. Build a walkable floor from the actual venue once, ignoring
-- moving door leaves. Reverse flood-fill lets the trail follow a guest who turns
-- off the suggested route, without requesting a new path every frame.
local Arrival = {}
local V = Vector3.new
local floorY, stride = 0.34, 256
local minX, maxX, minZ, maxZ = -66, 41, -13, 58
local function key(x, z)
	return x + 80 + (z + 16) * stride
end
local function grid(p)
	return math.round(p.X / 2), math.round(p.Z / 2)
end
local function point(i)
	return V((i % stride - 80) * 2, floorY, (math.floor(i / stride) - 16) * 2)
end

function Arrival.floor(parts)
	local blocked = {}
	for x = minX, maxX do
		blocked[key(x, minZ)], blocked[key(x, maxZ)] = true, true
	end
	for z = minZ, maxZ do
		blocked[key(minX, z)], blocked[key(maxX, z)] = true, true
	end
	for _, p in parts do
		if not p.CanCollide or p.Parent:GetAttribute("Travel") then
			continue
		end
		local frame, ext = p.CFrame, p.Size / 2
		local u, v, w = frame.RightVector, frame.UpVector, frame.LookVector
		local a = frame.Position
		local h = math.abs(u.Y) * ext.X + math.abs(v.Y) * ext.Y + math.abs(w.Y) * ext.Z
		if a.Y - h >= 5 or a.Y + h <= 1 then
			continue
		end
		local dx = math.abs(u.X) * ext.X + math.abs(v.X) * ext.Y + math.abs(w.X) * ext.Z + 1.98
		local dz = math.abs(u.Z) * ext.X + math.abs(v.Z) * ext.Y + math.abs(w.Z) * ext.Z + 1.98
		for x = math.max(minX, math.ceil((a.X - dx) / 2)), math.min(maxX, math.floor((a.X + dx) / 2)) do
			for z = math.max(minZ, math.ceil((a.Z - dz) / 2)), math.min(maxZ, math.floor((a.Z + dz) / 2)) do
				blocked[key(x, z)] = true
			end
		end
	end
	return blocked
end

local steps = { 1, -1, stride, -stride }
function Arrival.field(blocked, target)
	local x, z = grid(target)
	local nextCell, queue = {}, {}
	for i = x - 4, x + 4 do
		for j = z - 4, z + 4 do
			local id = key(i, j)
			if
				i > minX
				and i < maxX
				and j > minZ
				and j < maxZ
				and not blocked[id]
				and (point(id) - target).Magnitude <= 8.5
			then
				nextCell[id] = 0
				table.insert(queue, id)
			end
		end
	end
	local head = 1
	while queue[head] do
		local cell = queue[head]
		for _, step in steps do
			local neighbor = cell + step
			if not blocked[neighbor] and not nextCell[neighbor] then
				nextCell[neighbor] = cell
				table.insert(queue, neighbor)
			end
		end
		head += 1
	end
	return nextCell
end
local function clear(blocked, start, finish)
	local samples = math.ceil((start - finish).Magnitude * 2)
	for i = 1, samples do
		if blocked[key(grid(start:Lerp(finish, i / samples)))] then
			return false
		end
	end
	return true
end
function Arrival.route(blocked, field, pos)
	local x, z = grid(pos)
	local id = key(x, z)
	if not field[id] then
		local best = math.huge
		for i = x - 2, x + 2 do
			for j = z - 2, z + 2 do
				local cell = key(i, j)
				local distance = (point(cell) - pos).Magnitude
				if field[cell] and distance < best then
					id, best = cell, distance
				end
			end
		end
	end
	if not field[id] then
		return {}
	end
	local path = { point(id) }
	while field[id] ~= 0 do
		id = field[id]
		table.insert(path, point(id))
	end
	local result = { path[1] }
	local anchor = 1
	while anchor < #path do
		local far = anchor + 1
		for i = anchor + 2, math.min(anchor + 17, #path) do
			if not clear(blocked, path[anchor], path[i]) then
				break
			end
			far = i
		end
		table.insert(result, path[far])
		anchor = far
	end
	return result
end

local function tableTop(id)
	local restaurant = workspace:FindFirstChild("Atlantic")
	local section = restaurant
		and restaurant:FindFirstChild(if id >= 25 then "Mezzanine" elseif id >= 19 then "Promenade" else "Dining")
	local model = section and section:FindFirstChild("Table " .. id)
	return model and model:FindFirstChild("Linen")
end
local amber = Color3.fromHex("FFCC43")
local ink = Color3.fromHex("142945")
local function chevron(parent)
	local pair = {}
	for _, sign in { -1, 1 } do
		local frame = CFrame.new(sign * 0.62, 0, 0) * CFrame.Angles(0, sign * math.pi / 4, 0)
		for _, outline in { true, false } do
			local p = Instance.new("Part")
			p.Name = outline and "Edge" or "Arrow"
			p.Anchored = true
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
			p.Material = outline and Enum.Material.SmoothPlastic or Enum.Material.Neon
			p.Color = outline and ink or amber
			p.Size = outline and V(0.73, 0.045, 2.15) or V(0.44, 0.05, 1.89)
			p.Parent = parent
			table.insert(pair, { part = p, offset = frame * CFrame.new(0, outline and 0 or 0.054, 0) })
		end
	end
	return pair
end

function Arrival.bind(a, U)
	local state = {}
	local blocked, field, trail, arrows, lastCell, lastPulse
	local function clearTrail()
		if trail then
			trail:Destroy()
		end
		trail, arrows, lastCell, lastPulse = nil, nil, nil, nil
	end
	local function draw(pos, target)
		if pos.Y > 10 or target.Y > 10 or not workspace.GetPartBoundsInBox then
			clearTrail()
			return
		end
		if not blocked then
			local options = OverlapParams.new()
			options.FilterType = Enum.RaycastFilterType.Include
			options.FilterDescendantsInstances = { workspace.Atlantic }
			options.RespectCanCollide = true
			local parts = workspace:GetPartBoundsInBox(CFrame.new(-25, 3, 45), V(220, 4, 146), options)
			blocked = Arrival.floor(parts)
		end
		field = field or Arrival.field(blocked, target)
		local cell = key(grid(pos))
		if cell ~= lastCell then
			lastCell = cell
			local route = Arrival.route(blocked, field, pos)
			if not trail then
				trail = U.make("Folder", workspace, { Name = "To your table" })
				arrows = {}
			end
			local count, gap = 0, 3.5
			for i = 2, #route do
				local start, finish = route[i - 1], route[i]
				local length = (finish - start).Magnitude
				while gap <= length and count < 10 do
					count += 1
					local pose = CFrame.lookAt(start, finish) * CFrame.new(0, 0, -gap)
					local arrow = arrows[count] or chevron(trail)
					arrows[count] = arrow
					for _, piece in arrow do
						piece.part.CFrame = pose * piece.offset
					end
					gap += 5
				end
				if count == 10 then
					break
				end
				gap -= length
			end
			for i = #arrows, count + 1, -1 do
				for _, piece in arrows[i] do
					piece.part:Destroy()
				end
				arrows[i] = nil
			end
		end
		local pulse = if U.motion then math.floor(os.clock() * 5) % 5 else -1
		if pulse ~= lastPulse then
			lastPulse = pulse
			for i, arrow in arrows do
				local fade = if pulse < 0 or i % 5 == pulse then 0 else 0.19
				for _, piece in arrow do
					piece.part.Transparency = fade
				end
			end
		end
	end
	local function position()
		local character = a.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return root and root.Position
	end
	function state.stop()
		clearTrail()
		if state.marker then
			state.marker:Destroy()
		end
		state.marker, state.id, state.assigned, state.near, state.top, field = nil, nil, nil, nil, nil, nil
	end
	function state.mark(id, assigned)
		state.stop()
		local top = tableTop(id)
		state.id, state.assigned, state.top = id, assigned, top
		if not top then
			return
		end
		local marker = U.make("BillboardGui", top, {
			Name = "Directions",
			Size = U.px(110, 44),
			StudsOffsetWorldSpace = V(0, 4, 0),
			AlwaysOnTop = true,
			LightInfluence = 0,
		})
		state.marker = marker
		U.box(marker, 49, 27, 12, 12, U.navy).Rotation = 45
		local sign = U.box(marker, 1, 1, 108, 34, U.navy, 14, U.gold)
		U.label(sign, 2, 0, 104, 34, "Table " .. id, 16, U.white, U.bold, Enum.TextXAlignment.Center)
		local pos = position()
		state.near = pos ~= nil and (pos - top.Position).Magnitude <= 12
		marker.Enabled = not state.near
	end
	function state.nearest()
		local me = a.state.me
		local pos = position()
		local id, best = nil, math.huge
		local size = if me.social and me.social.leaderId then #me.social.members else 1
		for _, desk in a.state.tables do
			if desk.status == "Available" and not desk.vip and desk.capacity >= size then
				local top = tableTop(desk.id)
				if top then
					local dist = if pos then (top.Position - pos).Magnitude else math.abs(desk.id - 15)
					if desk.id > 18 then
						dist += 300
					end
					if dist < best then
						id, best = desk.id, dist
					end
				end
			end
		end
		return id
	end
	function state.tick()
		local pos, top = position(), state.top
		if not top or not top.Parent or not pos then
			clearTrail()
			return
		end
		local near = (pos - top.Position).Magnitude <= 12
		state.marker.Enabled = not near and not a.route
		if near or a.route then
			clearTrail()
		else
			draw(pos, top.Position)
		end
		if state.near ~= near then
			state.near = near
			if not a.route then
				a.redraw()
			end
		end
	end
	return state
end
return Arrival
