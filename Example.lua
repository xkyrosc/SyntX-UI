local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()

local win = Lib:Window({
	Title = "Syntax Corps",
	ToggleKey = Enum.KeyCode.RightShift,
	Width = 780,
	Height = 500,
})

-- Tab 1: Trading (sub-tabs)
local trading = win:Tab("Trading", "arrow-left-right", "Actions, chat, and offers")
local action  = trading:SubTab("Action", "zap")
local chat    = trading:SubTab("Chat", "message-circle")
local partner = trading:SubTab("Partner", "user")

action:Section("Actions", "zap")
action:Description("Run or reset the current action.")
action:SplitButton("Start Action", function()
	win:SetStatus("Action triggered.")
end, "Reset", function()
	win:SetStatus("Reset complete.", Lib.Theme.warn)
end)

chat:Section("Chat Controls", "message-circle")
chat:TextBox("Type a message...", "", function(text, enter)
end, { Icon = "pencil" })

partner:Section("Partner", "user")
partner:TextBox("Enter partner username...", "", function(text)
	if text ~= "" then win:SetStatus("Partner set: " .. text) end
end, { Icon = "@" })

-- Tab 2: Inventory (nested sub-tabs)
local inventory = win:Tab("Inventory", "package", "Items and pets")
local items = inventory:SubTab("Items", "gem")
local pets  = inventory:SubTab("Pets", "paw-print")
local petsAll  = pets:SubTab("All", "layout-grid")      -- tab inside a tab
local petsFav  = pets:SubTab("Favorites", "star")

items:Section("Items", "gem", "0")
items:Description("Manage your items.")
items:Dropdown("Sort by", { "Name", "Rarity", "Amount" }, "Name", function(v) print(v) end)
petsAll:Section("All pets", "paw-print")
petsFav:Section("Favorites", "star")
petsFav:Slider("Max shown", 1, 20, 10, function(v) print(v) end)

win:SetStatus("Syntax Corps loaded.")
win:Open()
