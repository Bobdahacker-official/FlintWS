return function(ctx, call, guest, g, server, s, ware, tick)
	local desk = ctx.tables[1]
	local top = ctx.tops[1]
	ctx.extras.regular = function(id, name)
		ware.person(ctx.tops[id], name)
	end
	ctx.extras.runner = function(id)
		local runner = ware.person(ctx.tops[id], "Jules")
		assert(runner.Tray.Anchored and not runner.Tray.CanCollide)
		runner:Destroy()
	end
	local helper = ware.person(top, "Remy", "Grill")
	assert(helper.Toque and helper.Spoon.Anchored)
	helper:Destroy()
	local meals = g.book.meals
	assert(call("Queue", guest, { size = 1 }))
	tick(5)
	assert(g.tableId == 1 and not g.queued)
	guest.near = top
	assert(call("Order", guest, { tableId = 1, items = { "tea" } }))
	tick(4)
	assert(ctx.tickets[desk.ticket].stage == "Drink")
	s.activity = tick(0)
	assert(call("Shift", server, { onDuty = true }))
	tick(5)
	assert(ctx.tickets[desk.ticket].stage == "Drink")
	assert(call("Shift", server, { onDuty = false }))
	tick(4)
	tick(4)
	tick(4)
	assert(desk.status == "Served" and top.Supper)
	assert(call("Bill", guest, { tableId = 1, tip = 0 }) and g.book.meals == meals + 1)
	tick(11)
	assert(desk.status == "Available")
	ctx.tables[8] = { id = 8, capacity = 4, status = "Available" }
	ctx.seats[8] = {}
	ctx.tops[8] = top
	local seat = ctx.tables[8]
	s.roleId = 932468405
	ctx.refresh(server)
	assert(s.basic and call("Shift", server, { onDuty = true }))
	tick(2)
	assert(seat.regular and top.Regular.Head.Anchored)
	server.near = top
	assert(not call("Order", server, { tableId = 8, items = { "tea" } }))
	assert(call("Order", server, { tableId = 8, items = seat.request }))
	local t = ctx.tickets[seat.ticket]
	server.station = "Prep"
	assert(not call("Cook", server, { ticketId = t.id, station = "Prep" }))
	for _ = 1, #t.stations do
		tick(12)
	end
	assert(t.stage == "Ready")
	server.station = "Plate"
	assert(not call("Pickup", server, { ticketId = t.id }))
	tick(4)
	assert(t.stage == "Served" and not call("Bill", server, { tableId = 8, tip = 0 }))
	tick(10)
	assert(seat.status == "Needs Cleaning" and not top:FindFirstChild("Regular"))
	assert(call("Clean", server, { tableId = 8 }) and s.book.activity.clean == 1 and s.book.activity.order == 1)
	assert(call("Shift", server, { onDuty = false }))
	s.roleId = 932316293
	ctx.refresh(server)
	ctx.tables[8], ctx.tops[8], ctx.seats[8] = nil, nil, nil
	print("Quiet service passed — solo dinner, staff takeover, NPC request and basic work limits")
end
