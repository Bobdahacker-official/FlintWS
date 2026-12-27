-- Check the guide from the front drive to each ground-floor dining table.
local r = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
return function(venue)
	local guide = luau.load(
		fs.readFile("src/Client/Arrival.luau"),
		{ debugName = "Arrival", environment = table.clone(r), injectGlobals = true }
	)()
	local obstacles = {}
	for _, part in venue:GetDescendants() do
		if part:IsA("BasePart") and part.CanCollide then
			table.insert(obstacles, part)
		end
	end
	local grid = guide.floor(obstacles)
	local start = venue.Promenade.Arrival.CFrame.Position
	local clearance = {}
	for _, part in obstacles do
		if part.Parent:GetAttribute("Travel") then
			continue
		end
		local cf = part.CFrame
		local u, v, w = cf.RightVector, cf.UpVector, cf.LookVector
		local size = part.Size / 2
		local center = cf.Position
		local h = math.abs(u.Y) * size.X + math.abs(v.Y) * size.Y + math.abs(w.Y) * size.Z
		if center.Y - h > 5 or center.Y + h < 1 then
			continue
		end
		local dx = math.abs(u.X) * size.X + math.abs(v.X) * size.Y + math.abs(w.X) * size.Z
		local dz = math.abs(u.Z) * size.X + math.abs(v.Z) * size.Y + math.abs(w.Z) * size.Z
		table.insert(
			clearance,
			{ center.X - dx - 0.93, center.X + dx + 0.93, center.Z - dz - 0.93, center.Z + dz + 0.93, part.Name }
		)
	end
	for i = 1, 24 do
		local section = if i <= 18 then venue.Dining else venue.Promenade
		local target = section["Table " .. i].Linen.CFrame.Position
		local field = guide.field(grid, target)
		local route = guide.route(grid, field, start)
		assert(#route > 1 and (target - route[#route]).Magnitude < 10, "No route to table " .. i)
		local entered = false
		for j = 2, #route do
			local a, b = route[j - 1], route[j]
			local n = math.ceil((a - b).Magnitude * 4)
			for k = 0, n do
				local at = a:Lerp(b, k / n)
				local x, z = at.X, at.Z
				if math.abs(z - 71.48) < 0.2 and math.abs(x) < 6 then
					entered = true
				end
				for _, wall in clearance do
					if x > wall[1] and x < wall[2] and z > wall[3] and z < wall[4] then
						error("Guide crosses " .. wall[5] .. " on way to table " .. i .. " at " .. tostring(at))
					end
				end
			end
		end
		if i <= 18 then
			assert(entered, "Main entrance was bypassed")
		end
	end
	print("Arrival passed — 24 walkable table routes around the reception desk, pillars and chairs")
end
