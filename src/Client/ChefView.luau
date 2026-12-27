-- Each station provides a camera just across the counter. Track the ticket,
-- including when a human takes over or the server replaces an NPC rig.
local U = require(script.Parent:WaitForChild("HarborUI"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local labels = {
	Prep = "Preparing your order",
	Grill = "On the grill",
	Drink = "Mixing drinks",
	Oven = "In the oven",
	Fryer = "At the fryer",
	Plate = "Plating your meal",
}
return function(a)
	local id, copy
	-- Stage test dishes locally so a rehearsal never occupies a live table.
	local display, tray, tableKey
	function a.previewMeal()
		local preview = a.preview
		local food = preview and preview.dinner
		local wanted = food and (food.id .. "/" .. food.ticket)
		if wanted ~= tableKey then
			if display then
				display:Destroy()
				display = nil
			end
			tableKey = nil
		end
		if not (food or tray or (preview and preview.tray)) then
			return
		end
		local ware = require(ReplicatedStorage:WaitForChild("Serviceware"))
		if preview and preview.tray then
			if not tray or table.concat(preview.tray, ",") ~= tray then
				ware.carry(a.player, preview.tray)
				tray = table.concat(preview.tray, ",")
			end
		elseif tray then
			ware.carry(a.player, nil)
			tray = nil
		end
		if not food or display then
			return
		end
		local venue = workspace:FindFirstChild("Atlantic")
		local room = venue
			and venue:FindFirstChild(
				if food.id < 19 then "Dining" elseif food.id < 25 then "Promenade" else "Mezzanine"
			)
		local desk = room and room:FindFirstChild("Table " .. food.id)
		local top = desk and desk:FindFirstChild("Linen")
		if not top or top:FindFirstChild("Supper") then
			return
		end
		display = Instance.new("Part")
		display.Name = "Test dinner"
		display.Transparency = 1
		display.Anchored = true
		display.CanTouch, display.CanCollide, display.CanQuery = false, false, false
		display.CFrame = top.CFrame
		display.Parent = workspace
		tableKey = wanted
		ware.plate(display, food.items)
		local runner = ware.person(display, "Jules")
		game:GetService("Debris"):AddItem(runner, 5)
	end

	local function clear()
		if copy then
			copy:Destroy()
			copy = nil
		end
	end
	function a.watchChef(ticket)
		if not ticket or not labels[ticket.stage] then
			return
		end
		id = ticket.id
		a.go("Chef")
	end
	function a.pages.Chef(_, footer)
		local t = a.ticket(id)
		if not t or not labels[t.stage] then
			task.defer(function()
				if a.route == "Chef" then
					a.close()
				end
			end)
			return "On the way to your table"
		end
		local camera = workspace.CurrentCamera
		if not a.stopCamera then
			local mode, pose, focus, fov = camera.CameraType, camera.CFrame, camera.Focus, camera.FieldOfView
			a.stopCamera = function()
				clear()
				camera.CameraType, camera.CFrame, camera.Focus, camera.FieldOfView = mode, pose, focus, fov
				a.stopCamera = nil
			end
		end
		local templates = ReplicatedStorage.Atlantic:FindFirstChild("PreviewChefs")
		local rig = templates and templates:FindFirstChild(t.stage)
		if copy and copy.Name ~= t.stage then
			clear()
		end
		local worktop = rig and rig:FindFirstChild("Worktop")
		local live = worktop and worktop.Value and worktop.Value:FindFirstChild("Table service")
		if live then
			clear()
		end
		if rig and a.preview and not live and not copy then
			local item = t.items[1]
			for _, key in t.items do
				if a.config.ById[key].station == t.stage then
					item = key
					break
				end
			end
			local source = ReplicatedStorage:FindFirstChild("Serviceware")
			copy = if source
					and worktop
					and worktop.Value
				then require(source).crew(worktop.Value, t.stage, item)
				else rig:Clone()
			copy.Name = t.stage
			copy.Parent = workspace
			for _, joint in copy:GetDescendants() do
				local goal = joint:GetAttribute("Travel")
				if goal and joint:IsA("Motor6D") then
					TweenService:Create(
						joint,
						TweenInfo.new(
							joint:GetAttribute("Period"),
							Enum.EasingStyle.Sine,
							Enum.EasingDirection.InOut,
							-1,
							true
						),
						{ C0 = goal }
					):Play()
				end
			end
		end
		local function focus()
			local point = rig and rig:GetAttribute("ChefCamera")
			if not point then
				return
			end
			if t.chefId then
				local actor = game:GetService("Players"):GetPlayerByUserId(t.chefId)
				local root = actor and actor.Character and actor.Character:FindFirstChild("HumanoidRootPart")
				if root then
					point = CFrame.lookAt(
						root.Position + root.CFrame.RightVector * 5 + Vector3.new(0, 3, 0),
						root.Position + root.CFrame.LookVector * 1.5
					)
				end
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = camera.ViewportSize.Y > camera.ViewportSize.X and 76 or 52
			camera.CFrame = point
			camera.Focus = point * CFrame.new(0, 0, -7)
		end
		focus()
		if t.chefId then
			table.insert(a.timers, focus)
		end
		local row = footer:row(44)
		local bw = math.min(170, footer.w * 0.48)
		U.fit(U.label(row, 1, 0, footer.w - bw - 10, 44, labels[t.stage], 18, U.navy, U.bold), 12, 18)
		U.button(row, footer.w - bw, 0, bw, 44, "Back to table " .. t.tableId, a.close, U.gold)
		return labels[t.stage]
	end
end
