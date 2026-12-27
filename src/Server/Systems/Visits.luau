-- Each meal and each shift gets a new Roblox funnel. Never send order notes or names.
local analytics = game:GetService("AnalyticsService")
local http = game:GetService("HttpService")
local studio = game:GetService("RunService"):IsStudio()
local Visits = {}
local labels = {
	Meal = { "Seated", "Ordered", "Meal delivered", "Check settled" },
	Shift = { "Clocked in", "First task", "First delivery" },
}
function Visits.step(ctx, player, kind, step)
	local p = ctx.profiles[player]
	if not p or studio then
		return
	end
	p.funnels = p.funnels or {}
	if step == 1 then
		local solo = next(ctx.profiles) == player and next(ctx.profiles, player) == nil
		p.funnels[kind] = { id = http:GenerateGUID(false), step = 0, room = solo and "Solo" or "Together" }
	end
	local flow = p.funnels[kind]
	if not flow or step ~= flow.step + 1 then
		return
	end
	flow.step = step
	task.spawn(function()
		local ok, message = pcall(function()
			analytics:LogFunnelStepEvent(player, "Atlantic" .. kind, flow.id, step, labels[kind][step], {
				[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = flow.room,
			})
		end)
		if not ok then
			warn("Atlantic visit event", message)
		end
	end)
end
return Visits
