local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()

local win = Lib:Window({
	Title = "Example Hub",
	ToggleKey = Enum.KeyCode.RightShift,
	Width = 780,
	Height = 500,
})

local cfg = Lib:CreateConfig("ExampleHub")

local overview = win:Tab("Overview", "interface", "Status and quick actions")
overview:Section("Welcome", "interface", "New")
overview:Description("Everything in this example is a public library feature. Open the other tabs to try each one.")
overview:Spacer(6)
overview:Button("Show a status message", function()
	win:SetStatus("Button pressed.", Lib.Theme.success)
end, "check")
overview:SplitButton("Confirm", function()
	win:SetStatus("Confirmed.", Lib.Theme.success)
end, "Cancel", function()
	win:SetStatus("Cancelled.", Lib.Theme.warn)
end, "check", "x")
overview:Divider()
overview:Toggle("Enable feature", false, function(on)
	win:SetStatus(on and "Feature on." or "Feature off.")
end, { Flag = "feature_on" })

local automation = win:Tab("Automation", "action", "Rules and schedules")
local rules = automation:SubTab("Rules", "action")
rules:Section("Rules", "action")
rules:Toggle("Auto collect", true, function(on) end, { Flag = "auto_collect" })
rules:Slider("Speed", 1, 10, 5, function(v) end, 1, { Flag = "speed" })
rules:Dropdown("Target", { "Nearest", "Strongest", "Weakest" }, "Nearest", function(v)
	win:SetStatus("Target: " .. tostring(v))
end, { Flag = "target" })
rules:Dropdown("Items", { "Potion", "Scroll", "Gem", "Ore", "Relic" }, nil, function(list)
	win:SetStatus(#list .. " items selected")
end, { Multi = true, Searchable = true, Flag = "items_list" })
rules:Keybind("Quick action", Enum.KeyCode.F, function(key) end, function()
	win:SetStatus("Quick action used.")
end, { Flag = "quick_key" })

local schedule = automation:SubTab("Schedule", "stats")
schedule:Section("Schedule", "stats", "Beta")
schedule:Description("Schedules are just elements in this example. Wire them to your own logic.")
schedule:Toggle("Repeat", false, function(on) end, { Flag = "repeat" })

local records = win:Tab("Records", "inventory", "Data tables and searchable lists")
local entries = records:SubTab("Entries", "inventory")
entries:Section("Entries", "inventory", "3")
local rows = {
	{ "Alpha", "Level 3", "Active" },
	{ "Beta", "Level 7", "Archived" },
	{ "Gamma", "Level 12", "Active" },
}
local table_
table_ = entries:DataTable({ "Name", "Level", "Status" }, rows, {
	{ Text = "View", Callback = function(row, i)
		win:SetStatus("Viewing " .. tostring(row[1]))
	end },
	{ Text = "Remove", Danger = true, Callback = function(row, i)
		local data = table_:GetRows()
		table.remove(data, i)
		table_:SetRows(data)
		win:SetStatus("Removed " .. tostring(row[1]), Lib.Theme.warn)
	end },
})

local filters = records:SubTab("Filters", "stats")
filters:Section("Filters", "stats")
filters:Dropdown("Status", {
	{ Text = "Active", Icon = "check" },
	{ Text = "Archived", Icon = "inventory" },
}, "Active", function(v) end, { Searchable = true, Flag = "status_filter" })

local inputs = win:Tab("Inputs", "items", "Text, numbers and ranges")
inputs:Section("Inputs", "items")
inputs:TextBox("Type a name...", "", function(text, enter)
	if enter then win:SetStatus("Name set: " .. text) end
end, { Icon = "profile", Flag = "player_name" })
inputs:NumberInput("Amount", 10, 0, 100, 5, function(v) end, { Flag = "amount" })
inputs:RangeSlider("Level range", 1, 50, 5, 20, function(lo, hi) end, 1, { Flag = "level_range" })
inputs:Segmented("Mode", { "Easy", "Normal", "Hard" }, "Normal", function(name) end, { Flag = "mode" })

local profiles = win:Tab("Profiles", "profile", "Save and load settings")
profiles:Section("Loadouts", "profile")
profiles:Description("Save the flagged settings above as a named loadout, then load it later.")
profiles:LoadoutManager(cfg, { Title = "Loadout" })

local windowTab = win:Tab("Window", "settings", "Window controls")
windowTab:Section("Window", "settings")
windowTab:Button("Close window", function() win:Close() end, "x")
windowTab:Button("Open window", function() win:Open() end, "check")
windowTab:Button("Toggle window", function() win:Toggle() end, "action")
windowTab:Button("Search icons for \"arrow\"", function()
	local found = Lib:SearchIcons("arrow")
	win:SetStatus(#found .. " icons found. Example: " .. tostring(found[1]))
end, "stats")
