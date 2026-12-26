-- Settings saved at the host desk take precedence over these opening values.
local Config = {}
Config.ServiceGrades = {
	{ title = "Colleague", points = 20, count = 1, jobs = 1 },
	{ title = "Senior", points = 80, count = 3, jobs = 2 },
	{ title = "Shift Lead", points = 160, count = 6, jobs = 2 },
}
Config.Founders = { "abgreplicationerr", "miaplayzzofficial_yt", "thatrblxscripter_yt" }
Config.Defaults = {
	groupId = 0,
	minRank = 1,
	open = true,
	level = 2,
	images = { Logo = "", Menu = "", Frame = "", Emblem = "" },
}
-- minRank gates all staff ranks. Points never grant moderation permissions.
Config.GroupRoles = {
	{ rank = 1, role = "Trainee" },
	{ rank = 10, role = "Server" },
	{ rank = 25, role = "Chef" },
	{ rank = 100, role = "Supervisor" },
	{ rank = 180, role = "Manager" },
	{ rank = 230, role = "Executive" },
}
Config.Passes = {
	VIP = { id = 0, name = "VIP Lounge & Gold Tag", description = "Dine on the mezzanine and wear a gold chat tag." },
	Chef = {
		id = 0,
		name = "Master Chef Instant Prep",
		description = "Finish cutting and seasoning in a single tap at Prep.",
	},
	Double = { id = 0, name = "2x Shift Points", description = "Earn twice the points on every shift." },
	Segway = { id = 0, name = "Executive Segway", description = "Glide between the patio and the dining room." },
	Social = {
		id = 0,
		name = "Custom Tip Jar & Emotes",
		description = "Dress up your tip jar and greet guests with extra gestures.",
	},
	Jukebox = { id = 0, name = "Jukebox Access", description = "Play or pause Harbor at the grand piano." },
	Security = {
		id = 0,
		name = "Head of Security Perks",
		description = "Enter the office and check the restaurant cameras.",
	},
}
local function dish(id, name, category, price, station, duration, description)
	return {
		id = id,
		name = name,
		category = category,
		price = price,
		description = description,
		station = station,
		duration = duration,
	}
end
Config.Menu = {
	dish("chowder", "Clam chowder", "Starters", 9, "Grill", 6, "Cherrystone clams, smoked bacon, cream and potato."),
	dish("calamari", "Crisp calamari", "Starters", 12, "Fryer", 5, "Buttermilk rings with parsley and lemon aioli."),
	dish("tomato", "Roast tomato toast", "Starters", 8, "Oven", 5, "Olive oil, sweet basil and sourdough."),
	dish(
		"salmon",
		"Cedar plank salmon",
		"Seafood",
		28,
		"Grill",
		9,
		"Maple glaze with dill, charred lemon and sea salt."
	),
	dish("lobster", "Baked lobster tail", "Seafood", 36, "Oven", 10, "Garlic butter under a crisp breadcrumb crust."),
	dish("cod", "Fish and chips", "Seafood", 21, "Fryer", 7, "Line-caught cod with hand-cut fries and tartar sauce."),
	dish("ribeye", "Peppered ribeye", "Steaks", 34, "Grill", 11, "Black pepper crust, pan juices and watercress."),
	dish("filet", "Tenderloin filet", "Steaks", 38, "Grill", 10, "Grilled medallion with thyme and shallot butter."),
	dish("fries", "Sea salt fries", "Sides", 6, "Fryer", 4, "Twice fried with rosemary and flaky salt."),
	dish("corn", "Dockside corn", "Sides", 5, "Grill", 5, "Sweet corn brushed with lime and smoked paprika."),
	dish("potato", "Baked potato", "Sides", 7, "Oven", 6, "Sour cream, butter and fresh chives."),
	dish("lime", "Harbor limeade", "Drinks", 5, "Drink", 3, "Pressed lime, mint and crushed ice."),
	dish("tea", "Peach iced tea", "Drinks", 5, "Drink", 3, "Cold-steeped black tea with white peach."),
	dish("latte", "Salted latte", "Drinks", 6, "Drink", 4, "Double espresso with milk and sea salt caramel."),
	dish("pie", "Key lime pie", "Desserts", 9, "Oven", 6, "Tart lime custard, graham crust and whipped cream."),
	dish("cake", "Warm chocolate cake", "Desserts", 10, "Oven", 7, "Dark chocolate center with vanilla cream."),
}
Config.ById = {}
for _, item in Config.Menu do
	Config.ById[item.id] = item
end
return Config
