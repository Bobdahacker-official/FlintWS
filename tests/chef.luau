-- Project the working rigs into the actual station cameras in the baked place.
local fs = require("@lune/fs")
local r = require("@lune/roblox")
local luau = require("@lune/luau")

local function rig(body)
	local connected = { [body.PrimaryPart] = true }
	local motion = 0
	local parts = {}
	for _, obj in body:GetDescendants() do
		if obj:IsA("Motor6D") then
			local a = obj.Part0.CFrame * obj.C0
			local b = obj.Part1.CFrame * obj.C1
			assert((a.Position - b.Position).Magnitude < 0.001 and a.LookVector:Dot(b.LookVector) > 0.999)
			connected[obj.Part1] = true
			if obj:GetAttribute("Travel") then
				motion += 1
				assert(obj:GetAttribute("Period") > 0 and obj:GetAttribute("Travel") ~= obj.C0)
			end
		elseif obj:IsA("WeldConstraint") then
			assert(obj.Part0 and obj.Part1)
			connected[obj.Part1] = true
		elseif obj:IsA("BasePart") then
			table.insert(parts, obj)
		end
	end
	for _, part in parts do
		assert(part.Anchored or connected[part], part.Name)
		assert(not part.CanCollide and not part.CanTouch and not part.CanQuery)
	end
	return motion
end
local function clearView(part, camera, target)
	local origin = part.CFrame:PointToObjectSpace(camera)
	local ray = part.CFrame:VectorToObjectSpace(target - camera)
	local half = part.Size / 2
	local lo, hi = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local d, p, r = ray[axis], origin[axis], half[axis]
		if math.abs(d) < 0.000001 then
			if math.abs(p) > r then
				return true
			end
		else
			local first, second = (-r - p) / d, (r - p) / d
			lo = math.max(lo, math.min(first, second))
			hi = math.min(hi, math.max(first, second))
			if lo > hi then
				return true
			end
		end
	end
	return false
end
return function()
	local place = r.deserializePlace(fs.readFile("AtlanticRestaurant.rbxl"))
	local source = fs.readFile("src/Server/Extras/Serviceware.luau")
	local ware = luau.load(source, { environment = table.clone(r), injectGlobals = true })()
	local dishes =
		{ Prep = "salmon", Grill = "salmon", Fryer = "cod", Drink = "tea", Oven = "lobster", Plate = "filet" }
	local found = {}
	for _, p in place.Workspace.Atlantic:GetDescendants() do
		if not p:IsA("ProximityPrompt") or p:GetAttribute("Action") ~= "Station" then
			continue
		end
		local station = p:GetAttribute("Id")
		if not dishes[station] then
			continue
		end
		local top = p:FindFirstAncestorWhichIsA("BasePart")
		local model = ware.crew(top, station, dishes[station])
		assert(
			not model.Parent
				and model.Humanoid.DisplayName == "Chef Remy"
				and model:GetAttribute("ChefStation") == station
		)
		assert(rig(model) == 5)
		local camera = model:GetAttribute("ChefCamera")
		for _, part in { model.Head, model.Toque, model["Right Hand"], model["Left Hand"] } do
			local vector = camera:PointToObjectSpace(part.CFrame.Position)
			assert(
				vector.Z < 0 and math.abs(vector.Y / vector.Z) < 0.46 and math.abs(vector.X / vector.Z) < 0.46,
				station .. " " .. part.Name
			)
		end
		for _, obj in top.Parent:GetDescendants() do
			if obj:IsA("BasePart") and obj.Transparency < 0.5 then
				for _, part in { model.Head, model["Right Hand"], model["Left Hand"] } do
					assert(
						clearView(obj, camera.Position, part.CFrame.Position),
						station .. " view of " .. part.Name .. " blocked by " .. obj.Name
					)
				end
			end
		end
		found[station] = true
		model:Destroy()
	end
	for name in dishes do
		assert(found[name], name)
	end
	local runner = ware.crew(r.Instance.new("Part"))
	assert(rig(runner) == 1 and runner.Tray and runner.Humanoid.DisplayName == "Jules")
	print("Chef passed — six station camera views, joint alignment, cooking motion and tray service")
end
