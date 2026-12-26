-- Conservative horizontal clearance test at player height. Treat sliding leaves
-- as fully open, and walk the staircase as a separate series of landings.
local V = require("@lune/roblox").Vector3.new
return function(venue)
	local walls, targets, steps = {}, {}, {}
	local function project(p)
		local cf = p.CFrame
		local a, b, c = cf.RightVector, cf.UpVector, cf.LookVector
		local x, y, z = p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2
		return math.abs(a.X) * x + math.abs(b.X) * y + math.abs(c.X) * z,
			math.abs(a.Y) * x + math.abs(b.Y) * y + math.abs(c.Y) * z,
			math.abs(a.Z) * x + math.abs(b.Z) * y + math.abs(c.Z) * z
	end
	for _, p in venue:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and not p.Parent:GetAttribute("Travel") then
			local x, y, z = project(p)
			local a = p.CFrame.Position
			table.insert(walls, { a.X - x, a.X + x, a.Y - y, a.Y + y, a.Z - z, a.Z + z, p.Name })
			if p.Name == "Riser" then
				table.insert(steps, { a.X, a.Y + y, a.Z })
			end
		elseif p:IsA("ProximityPrompt") then
			table.insert(targets, { p.Parent.CFrame.Position, p.MaxActivationDistance, p:GetFullName() })
		end
	end
	table.sort(steps, function(a, b)
		return a[2] < b[2]
	end)
	local previous = 0
	for _, step in steps do
		assert(step[2] - previous < 0.8, "Stair height")
		previous = step[2]
	end
	assert(#steps > 0 and math.abs(previous - 17) < 0.1, "VIP landing height")
	local function walk(floor, origin)
		local blocked, free, queue = {}, {}, {}
		for _, wall in walls do
			if wall[3] >= floor + 5 or wall[4] <= floor + 1.2 then
				continue
			end
			for x = math.max(-139, math.ceil(wall[1] - 0.94)), math.min(110, math.floor(wall[2] + 0.94)) do
				for z = math.max(-90, math.ceil(wall[5] - 0.94)), math.min(130, math.floor(wall[6] + 0.94)) do
					blocked[x + z * 512] = true
				end
			end
		end
		local function visit(x, z)
			local k = x + z * 512
			if free[k] or blocked[k] or x < -132 or x > 100 or z < -80 or z > 122 then
				return
			end
			if floor > 0 and (x < 31 or x > 82 or z < -28 or z > 38 or (x < 51 and z < 31)) then
				return
			end
			free[k] = true
			table.insert(queue, { x, z })
		end
		visit(origin[1], origin[2])
		local cursor = 1
		while queue[cursor] do
			local x, z = unpack(queue[cursor])
			visit(x + 1, z)
			visit(x - 1, z)
			visit(x, z + 1)
			visit(x, z - 1)
			cursor += 1
		end
		assert(#queue > 100, "No route from the spawn or stair landing")
		for _, target in targets do
			local pos, range, name = unpack(target)
			if (pos.Y > 16) ~= (floor > 0) then
				continue
			end
			local reachable = false
			for x = math.ceil(pos.X - range), math.floor(pos.X + range) do
				for z = math.ceil(pos.Z - range), math.floor(pos.Z + range) do
					if free[x + z * 512] and (V(x, floor + 3, z) - pos).Magnitude < range then
						reachable = true
						break
					end
				end
				if reachable then
					break
				end
			end
			assert(reachable, "Unreachable: " .. name .. " at " .. tostring(pos))
		end
		if floor == 0 then
			assert(free[36 + 4 * 512], "No route to the stairs")
		end
	end
	walk(0, { 0, 97 })
	walk(17, { 36, 34 })
	print("Navigation passed: " .. #targets .. " interaction points across both levels")
end
