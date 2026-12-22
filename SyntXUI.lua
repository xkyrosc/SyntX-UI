--[[
	Syntax Corps UI Library  (v2)

	Tabs live in the left sidebar. Any tab or sub-tab can hold elements OR more
	sub-tabs, nested as deep as you like.

	local Lib = loadstring(readfile("SyntaxCorpsUI.lua"))()
	local win = Lib:Window({ Title = "Syntax Corps", ToggleKey = Enum.KeyCode.RightShift })

	local trading = win:Tab("Trading", "trade")         -- built-in icon name, glyph, or "rbxassetid://..."
	local partner = trading:SubTab("Partner", "☺")      -- sub-tab of a tab
	local advanced = partner:SubTab("Advanced", "⚙")    -- sub-tab of a sub-tab (and so on)

	partner:Section("Partner", "☺")
	partner:Description("Sits at a trade table.")
	partner:TextBox("Roblox username", "", function(text) end, { Icon = "@", SideIcon = "⇄", SideCallback = function(box) end })
	partner:SplitButton("Spawn", function() end, "Despawn", function() end, "plus")
	partner:Toggle("Join notification", true, function(on) end)
	local limit = partner:Section("Trade limit", "◔", "0 / 5")   -- limit:SetBadge("1 / 5")
	partner:Slider("Amount", 1, 10, 5, function(v) end)
	partner:Dropdown("Sea", { "First", "Second", "Third" }, "Second", function(v) end)
	partner:Keybind("Quick spawn", Enum.KeyCode.F, function(key) end, function() print("pressed") end)
	partner:Button("Force reset", function() end, "reset")

	win:SetStatus("Ready.")                    -- 2nd arg: color
	win:Notify("Title", "Message", 4)          -- toast, 4th arg: color
	win:Open()
]]

local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

------------------------------------------------------------------------
-- helpers / theme
------------------------------------------------------------------------
local function New(class, parent, props)
	local o = Instance.new(class)
	for k, v in next, props or {} do o[k] = v end
	o.Parent = parent
	return o
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local THEME = {
	bg          = Color3.fromRGB(7, 11, 21),
	header      = Color3.fromRGB(9, 15, 29),
	card        = Color3.fromRGB(12, 19, 36),
	cardHover   = Color3.fromRGB(19, 30, 56),
	cardDeep    = Color3.fromRGB(5, 8, 16),
	stroke      = Color3.fromRGB(24, 38, 68),
	strokeSoft  = Color3.fromRGB(40, 70, 130),
	accent      = Color3.fromRGB(46, 122, 255),
	accentDim   = Color3.fromRGB(30, 84, 180),
	accentHover = Color3.fromRGB(86, 150, 255),
	accentDown  = Color3.fromRGB(34, 96, 214),
	onAccent    = Color3.fromRGB(255, 255, 255),
	text        = Color3.fromRGB(230, 238, 252),
	subtext     = Color3.fromRGB(130, 150, 186),
	muted       = Color3.fromRGB(84, 100, 134),
	danger      = Color3.fromRGB(224, 76, 96),
	success     = Color3.fromRGB(70, 220, 170),
	warn        = Color3.fromRGB(248, 190, 92),
	openBg      = Color3.fromRGB(10, 17, 33),
	openBgHover = Color3.fromRGB(18, 30, 56),
}

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold
local SB_OPEN, SB_CLOSED = 158, 58

local function getParent()
	local ok, hui = pcall(function() return gethui and gethui() end)
	if ok and typeof(hui) == "Instance" then return hui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local guiParent = getParent()
local old = guiParent:FindFirstChild("SyntaxCorpsUILib")
if old then old:Destroy() end

local screen = New("ScreenGui", guiParent, {
	Name = "SyntaxCorpsUILib",
	ResetOnSpawn = false,
	DisplayOrder = 999999999,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

------------------------------------------------------------------------
-- vector icons: drawn in code (lines, circles, rounded rects, arcs on a 24x24
-- grid), so no image uploads are needed. Use the names as icons:
-- Use any name from Library:ListIcons() as an icon, e.g. win:Tab("Trading", "trade"),
-- partner:Toggle("Notify", true, fn, { Icon = "bell" }). Add your own: Library:AddIcon("name", shapes)
-- shapes: {"l", x1,y1, x2,y2, ...}  {"c", cx,cy,r}  {"r", x,y,w,h,radius}  {"a", cx,cy,rx,ry,deg0,deg1}
------------------------------------------------------------------------
local VECTOR_ICONS = {
	gift = {
		{ "r", 3, 9, 18, 4, 1 },
		{ "l", 5, 13, 5, 20, 19, 20, 19, 13 },
		{ "l", 12, 9, 12, 20 },
		{ "l", 12, 9, 8.8, 9, 7.5, 7.5, 7.5, 5.8, 8.8, 4.6, 10.2, 4.6, 11.4, 6, 12, 9 },
		{ "l", 12, 9, 15.2, 9, 16.5, 7.5, 16.5, 5.8, 15.2, 4.6, 13.8, 4.6, 12.6, 6, 12, 9 },
	},
	trade = {
		{ "l", 4, 8, 19, 8 }, { "l", 15, 4, 19, 8, 15, 12 },
		{ "l", 20, 16, 5, 16 }, { "l", 9, 12, 5, 16, 9, 20 },
	},
	inventory = {
		{ "l", 4, 8, 12, 4, 20, 8, 20, 16, 12, 20, 4, 16, 4, 8 },
		{ "l", 4, 8, 12, 12, 20, 8 }, { "l", 12, 12, 12, 20 },
	},
	fruit = {
		{ "c", 12, 14, 6.5 }, { "l", 12, 7.5, 12, 5 },
		{ "l", 12, 5.5, 13.5, 3.6, 16.5, 3.4, 16.2, 6.2, 13.8, 6.8, 12, 5.5 },
	},
	misc = {
		{ "r", 4, 4, 6.5, 6.5, 1.5 }, { "r", 13.5, 4, 6.5, 6.5, 1.5 },
		{ "r", 4, 13.5, 6.5, 6.5, 1.5 }, { "c", 16.75, 16.75, 3.25 },
	},
	settings = {
		{ "l", 4, 7, 13, 7 }, { "l", 17, 7, 20, 7 }, { "c", 15, 7, 2 },
		{ "l", 4, 17, 7, 17 }, { "l", 11, 17, 20, 17 }, { "c", 9, 17, 2 },
	},
	user = { { "c", 12, 8, 4 }, { "a", 12, 21, 8, 8, 180, 360 } },
	chat = {
		{ "l", 4, 5, 20, 5, 20, 16, 10, 16, 6, 20, 6, 16, 4, 16, 4, 5 },
		{ "l", 8, 9.5, 16, 9.5 }, { "l", 8, 12.5, 13, 12.5 },
	},
	reset = { { "a", 12, 12, 8, 8, 0, 300 }, { "l", 11, 5.7, 16, 5.07, 14, 0.7 } },
	plus = { { "l", 12, 5, 12, 19 }, { "l", 5, 12, 19, 12 } },
	check = { { "l", 5, 12.5, 9.5, 17, 19, 7.5 } },
	shuffle = {
		{ "l", 4, 7, 8, 7, 16, 17, 20, 17 }, { "l", 17, 14, 20, 17, 17, 20 },
		{ "l", 4, 17, 8, 17, 10.2, 14.6 }, { "l", 13.8, 9.4, 16, 7, 20, 7 },
		{ "l", 17, 4, 20, 7, 17, 10 },
	},
}

-- Lucide-style icon set (same names as Lucide / Rayfield where possible), drawn with the shapes above.
local MORE_ICONS = {
	home = { { "l", 3, 11, 12, 3, 21, 11 }, { "l", 5, 9.5, 5, 20, 19, 20, 19, 9.5 }, { "l", 10, 20, 10, 14, 14, 14, 14, 20 } },
	search = { { "c", 11, 11, 7 }, { "l", 16, 16, 21, 21 } },
	bell = { { "l", 6, 16, 6, 11, 8.5, 6, 12, 4, 15.5, 6, 18, 11, 18, 16, 20, 18, 4, 18, 6, 16 }, { "a", 12, 19, 2, 1.5, 0, 180 } },
	info = { { "c", 12, 12, 9 }, { "l", 12, 11, 12, 17 }, { "c", 12, 7.5, 0.6 } },
	alert = { { "l", 12, 3, 22, 20, 2, 20, 12, 3 }, { "l", 12, 9.5, 12, 14 }, { "c", 12, 17.2, 0.6 } },
	key = { { "c", 7.5, 15.5, 4.5 }, { "l", 10.5, 12.5, 21, 2 }, { "l", 17, 6, 20, 9 }, { "l", 14.5, 8.5, 16.5, 10.5 } },
	lock = { { "r", 5, 11, 14, 10, 2 }, { "l", 8, 11, 8, 7 }, { "a", 12, 7, 4, 4, 180, 360 }, { "l", 16, 7, 16, 11 } },
	unlock = { { "r", 5, 11, 14, 10, 2 }, { "l", 8, 11, 8, 5 }, { "a", 12, 5, 4, 4, 180, 360 }, { "l", 16, 5, 16, 11 } },
	eye = { { "a", 12, 12, 10, 7, 180, 360 }, { "a", 12, 12, 10, 7, 0, 180 }, { "c", 12, 12, 3 } },
	["eye-off"] = { { "a", 12, 12, 10, 7, 180, 360 }, { "a", 12, 12, 10, 7, 0, 180 }, { "c", 12, 12, 3 }, { "l", 3, 3, 21, 21 } },
	map = { { "l", 9, 4, 3, 6, 3, 20, 9, 18, 15, 20, 21, 18, 21, 4, 15, 6, 9, 4 }, { "l", 9, 4, 9, 18 }, { "l", 15, 6, 15, 20 } },
	globe = { { "c", 12, 12, 9 }, { "a", 12, 12, 4, 9, 0, 360 }, { "l", 3, 12, 21, 12 } },
	zap = { { "l", 13, 2, 4, 14, 12, 14, 11, 22, 20, 10, 12, 10, 13, 2 } },
	flame = { { "l", 12, 22, 7, 17, 5, 12, 8, 8, 9, 12, 12, 3, 15, 10, 17, 8, 19, 13, 17, 19, 12, 22 } },
	gem = { { "l", 6, 3, 18, 3, 22, 9, 12, 21, 2, 9, 6, 3 }, { "l", 2, 9, 22, 9 }, { "l", 9, 3, 7, 9, 12, 21, 17, 9, 15, 3 } },
	crown = { { "l", 3, 18, 3, 8, 8, 12, 12, 5, 16, 12, 21, 8, 21, 18, 3, 18 }, { "l", 3, 21, 21, 21 } },
	trophy = {
		{ "l", 7, 4, 17, 4, 17, 10, 15, 14, 9, 14, 7, 10, 7, 4 }, { "l", 7, 6, 4, 6, 4, 8, 7, 11 },
		{ "l", 17, 6, 20, 6, 20, 8, 17, 11 }, { "l", 12, 14, 12, 18 }, { "l", 9, 18, 15, 18 }, { "l", 8, 21, 16, 21 },
	},
	target = { { "c", 12, 12, 9 }, { "c", 12, 12, 5 }, { "c", 12, 12, 1 } },
	crosshair = { { "c", 12, 12, 8 }, { "l", 12, 2, 12, 6 }, { "l", 12, 18, 12, 22 }, { "l", 2, 12, 6, 12 }, { "l", 18, 12, 22, 12 } },
	rocket = { { "l", 12, 2, 17, 8, 14, 14, 10, 14, 7, 8, 12, 2 }, { "c", 12, 8, 1.5 }, { "l", 10, 14, 8, 17, 10, 20 }, { "l", 14, 14, 16, 17, 14, 20 } },
	play = { { "l", 7, 4, 19, 12, 7, 20, 7, 4 } },
	pause = { { "l", 8, 5, 8, 19 }, { "l", 16, 5, 16, 19 } },
	square = { { "r", 4, 4, 16, 16, 2 } },
	refresh = { { "a", 12, 12, 8, 8, -80, 260 }, { "l", 20, 3, 20, 8, 15, 8 } },
	download = { { "l", 12, 3, 12, 15 }, { "l", 7, 10, 12, 15, 17, 10 }, { "l", 4, 17, 4, 21, 20, 21, 20, 17 } },
	upload = { { "l", 12, 15, 12, 3 }, { "l", 7, 8, 12, 3, 17, 8 }, { "l", 4, 17, 4, 21, 20, 21, 20, 17 } },
	copy = { { "r", 9, 9, 12, 12, 2 }, { "l", 15, 9, 15, 6, 6, 6, 6, 15, 9, 15 } },
	trash = { { "l", 4, 7, 20, 7 }, { "l", 9, 7, 9, 4, 15, 4, 15, 7 }, { "l", 6, 7, 7, 21, 17, 21, 18, 7 }, { "l", 10, 11, 10, 17 }, { "l", 14, 11, 14, 17 } },
	edit = { { "l", 15, 5, 19, 9, 8, 20, 4, 20, 4, 16, 15, 5 }, { "l", 13, 7, 17, 11 } },
	save = { { "l", 4, 3, 16, 3, 20, 7, 20, 21, 4, 21, 4, 3 }, { "l", 8, 21, 8, 14, 16, 14, 16, 21 }, { "l", 8, 3, 8, 8, 15, 8 } },
	folder = { { "l", 3, 6, 9, 6, 11, 8, 21, 8, 21, 19, 3, 19, 3, 6 } },
	file = { { "l", 6, 3, 14, 3, 19, 8, 19, 21, 6, 21, 6, 3 }, { "l", 14, 3, 14, 8, 19, 8 } },
	terminal = { { "r", 3, 4, 18, 16, 2 }, { "l", 7, 9, 10, 12, 7, 15 }, { "l", 13, 15, 17, 15 } },
	code = { { "l", 8, 7, 3, 12, 8, 17 }, { "l", 16, 7, 21, 12, 16, 17 }, { "l", 14, 4, 10, 20 } },
	bug = { { "c", 12, 14, 5 }, { "c", 12, 6, 2.5 }, { "l", 7, 11, 3, 9 }, { "l", 17, 11, 21, 9 }, { "l", 7, 16, 3, 18 }, { "l", 17, 16, 21, 18 } },
	wrench = { { "l", 2, 21, 11, 12 }, { "c", 15, 9, 5 }, { "c", 16, 8, 1.5 } },
	list = { { "l", 9, 6, 21, 6 }, { "l", 9, 12, 21, 12 }, { "l", 9, 18, 21, 18 }, { "c", 4.5, 6, 1 }, { "c", 4.5, 12, 1 }, { "c", 4.5, 18, 1 } },
	menu = { { "l", 3, 6, 21, 6 }, { "l", 3, 12, 15, 12 }, { "l", 3, 18, 18, 18 } },
	calendar = { { "r", 3, 5, 18, 16, 2 }, { "l", 3, 10, 21, 10 }, { "l", 8, 3, 8, 7 }, { "l", 16, 3, 16, 7 } },
	clock = { { "c", 12, 12, 9 }, { "l", 12, 7, 12, 12, 16, 14 } },
	hourglass = { { "l", 6, 3, 18, 3 }, { "l", 6, 21, 18, 21 }, { "l", 7, 3, 7, 7, 12, 12, 7, 17, 7, 21 }, { "l", 17, 3, 17, 7, 12, 12, 17, 17, 17, 21 } },
	power = { { "a", 12, 12, 9, 9, -60, 240 }, { "l", 12, 2, 12, 12 } },
	wifi = { { "a", 12, 19, 10, 10, 225, 315 }, { "a", 12, 19, 6, 6, 225, 315 }, { "c", 12, 19, 0.8 } },
	cloud = { { "l", 7, 18, 17, 18, 21, 14, 18, 10, 15, 8, 11, 6, 8, 8, 6, 10, 3, 13, 3, 16, 7, 18 } },
	sun = {
		{ "c", 12, 12, 4 }, { "l", 12, 2, 12, 4 }, { "l", 12, 20, 12, 22 }, { "l", 2, 12, 4, 12 }, { "l", 20, 12, 22, 12 },
		{ "l", 4.9, 4.9, 6.3, 6.3 }, { "l", 17.7, 17.7, 19.1, 19.1 }, { "l", 4.9, 19.1, 6.3, 17.7 }, { "l", 17.7, 6.3, 19.1, 4.9 },
	},
	moon = { { "a", 12, 12, 9, 9, 50, 310 }, { "a", 16, 11, 6, 8, 120, 240 } },
	["chevron-down"] = { { "l", 6, 9, 12, 15, 18, 9 } },
	["chevron-up"] = { { "l", 6, 15, 12, 9, 18, 15 } },
	["chevron-left"] = { { "l", 15, 6, 9, 12, 15, 18 } },
	["chevron-right"] = { { "l", 9, 6, 15, 12, 9, 18 } },
	["arrow-right"] = { { "l", 4, 12, 20, 12 }, { "l", 14, 6, 20, 12, 14, 18 } },
	["arrow-left"] = { { "l", 20, 12, 4, 12 }, { "l", 10, 6, 4, 12, 10, 18 } },
	["arrow-up"] = { { "l", 12, 20, 12, 4 }, { "l", 6, 10, 12, 4, 18, 10 } },
	["arrow-down"] = { { "l", 12, 4, 12, 20 }, { "l", 6, 14, 12, 20, 18, 14 } },
	["external-link"] = { { "l", 14, 4, 20, 4, 20, 10 }, { "l", 20, 4, 10, 14 }, { "l", 18, 14, 18, 20, 4, 20, 4, 6, 10, 6 } },
	mail = { { "r", 3, 5, 18, 14, 2 }, { "l", 3, 7, 12, 13, 21, 7 } },
	camera = { { "r", 3, 7, 18, 13, 2 }, { "l", 8, 7, 9.5, 4, 14.5, 4, 16, 7 }, { "c", 12, 13.5, 3.5 } },
	image = { { "r", 3, 3, 18, 18, 2 }, { "c", 8.5, 8.5, 1.8 }, { "l", 21, 15, 15, 9, 6, 21 } },
	music = { { "c", 7, 18, 2.5 }, { "c", 17, 16, 2.5 }, { "l", 9.5, 18, 9.5, 6, 19.5, 4, 19.5, 14 } },
	volume = { { "l", 3, 10, 7, 10, 12, 5, 12, 19, 7, 14, 3, 14, 3, 10 }, { "a", 15, 12, 3, 4, -50, 50 } },
	mouse = { { "r", 6, 3, 12, 18, 6 }, { "l", 12, 3, 12, 9 } },
	keyboard = { { "r", 2, 6, 20, 12, 2 }, { "c", 6, 10, 0.6 }, { "c", 10, 10, 0.6 }, { "c", 14, 10, 0.6 }, { "c", 18, 10, 0.6 }, { "l", 7, 15, 17, 15 } },
	gamepad = { { "r", 2, 7, 20, 11, 5 }, { "l", 6, 11, 6, 13 }, { "l", 5, 12, 7, 12 }, { "c", 15, 11, 0.7 }, { "c", 17, 13, 0.7 } },
	dice = { { "r", 3, 3, 18, 18, 3 }, { "c", 8, 8, 1.2 }, { "c", 12, 12, 1.2 }, { "c", 16, 16, 1.2 } },
	flag = { { "l", 5, 21, 5, 3 }, { "l", 5, 4, 18, 6, 5, 11 } },
	bookmark = { { "l", 6, 3, 18, 3, 18, 21, 12, 16, 6, 21, 6, 3 } },
	tag = { { "l", 3, 3, 12, 3, 21, 12, 12, 21, 3, 12, 3, 3 }, { "c", 7.5, 7.5, 1 } },
	percent = { { "c", 7, 7, 2 }, { "c", 17, 17, 2 }, { "l", 19, 5, 5, 19 } },
	hash = { { "l", 9, 3, 7, 21 }, { "l", 17, 3, 15, 21 }, { "l", 4, 9, 20, 9 }, { "l", 3, 15, 19, 15 } },
	circle = { { "c", 12, 12, 9 } },
	dot = { { "c", 12, 12, 1.5 } },
	triangle = { { "l", 12, 4, 21, 19, 3, 19, 12, 4 } },
	swords = { { "l", 3, 3, 21, 21 }, { "l", 21, 3, 3, 21 } },
	skull = { { "a", 12, 11, 8, 8, 180, 360 }, { "l", 4, 11, 4, 15, 7, 18, 17, 18, 20, 15, 20, 11 }, { "c", 9, 12, 1.3 }, { "c", 15, 12, 1.3 } },
	ghost = { { "a", 12, 11, 7, 8, 180, 360 }, { "l", 5, 11, 5, 19, 8, 16, 10, 19, 12, 16, 14, 19, 16, 16, 19, 19, 19, 11 }, { "c", 9.5, 11, 1 }, { "c", 14.5, 11, 1 } },
	sparkles = { { "l", 12, 3, 14, 10, 21, 12, 14, 14, 12, 21, 10, 14, 3, 12, 10, 10, 12, 3 } },
	star = { { "l", 12, 3, 14.2, 8.9, 20.6, 9.2, 15.6, 13.2, 17.3, 19.3, 12, 15.8, 6.7, 19.3, 8.4, 13.2, 3.4, 9.2, 9.8, 8.9, 12, 3 } },
	heart = { { "l", 12, 20, 4, 12.5, 4, 8, 7, 5, 10, 5, 12, 7.5, 14, 5, 17, 5, 20, 8, 20, 12.5, 12, 20 } },
	shield = { { "l", 12, 3, 20, 6, 20, 12, 12, 21, 4, 12, 4, 6, 12, 3 } },
	bot = { { "r", 5, 8, 14, 11, 3 }, { "l", 12, 8, 12, 4 }, { "c", 12, 3, 1 }, { "c", 9.5, 13, 1.2 }, { "c", 14.5, 13, 1.2 }, { "l", 9, 17, 15, 17 } },
	cpu = {
		{ "r", 6, 6, 12, 12, 2 }, { "l", 9, 2, 9, 6 }, { "l", 15, 2, 15, 6 }, { "l", 9, 18, 9, 22 }, { "l", 15, 18, 15, 22 },
		{ "l", 2, 9, 6, 9 }, { "l", 2, 15, 6, 15 }, { "l", 18, 9, 22, 9 }, { "l", 18, 15, 22, 15 },
	},
	database = { { "a", 12, 5, 8, 3, 0, 360 }, { "l", 4, 5, 4, 19 }, { "l", 20, 5, 20, 19 }, { "a", 12, 19, 8, 3, 0, 180 }, { "a", 12, 12, 8, 3, 0, 180 } },
	server = { { "r", 3, 3, 18, 8, 2 }, { "r", 3, 13, 18, 8, 2 }, { "c", 7, 7, 0.7 }, { "c", 7, 17, 0.7 } },
	activity = { { "l", 2, 12, 6, 12, 9, 4, 14, 20, 17, 9, 19, 12, 22, 12 } },
	["bar-chart"] = { { "l", 4, 20, 20, 20 }, { "l", 7, 20, 7, 12 }, { "l", 12, 20, 12, 4 }, { "l", 17, 20, 17, 9 } },
	pie = { { "c", 12, 12, 9 }, { "l", 12, 12, 12, 3 }, { "l", 12, 12, 20, 12 } },
	["trending-up"] = { { "l", 3, 17, 9, 11, 13, 15, 21, 7 }, { "l", 15, 7, 21, 7, 21, 13 } },
	award = { { "c", 12, 9, 6 }, { "l", 8.5, 14, 7, 21, 12, 19, 17, 21, 15.5, 14 } },
	smile = { { "c", 12, 12, 9 }, { "c", 9, 10, 0.8 }, { "c", 15, 10, 0.8 }, { "a", 12, 12, 5, 5, 20, 160 } },
	help = { { "c", 12, 12, 9 }, { "a", 12, 9.5, 3, 3, 180, 360 }, { "l", 15, 9.5, 12, 13, 12, 14 }, { "c", 12, 17.5, 0.6 } },
	["check-circle"] = { { "c", 12, 12, 9 }, { "l", 8, 12.5, 11, 15.5, 16, 9 } },
	x = { { "l", 6, 6, 18, 18 }, { "l", 18, 6, 6, 18 } },
	["x-circle"] = { { "c", 12, 12, 9 }, { "l", 9, 9, 15, 15 }, { "l", 15, 9, 9, 15 } },
	minus = { { "l", 5, 12, 19, 12 } },
	lightbulb = { { "a", 12, 9, 6, 6, 150, 390 }, { "l", 6.8, 12, 9, 15, 15, 15, 17.2, 12 }, { "l", 9, 18, 15, 18 } },
	layers = { { "l", 12, 3, 21, 8, 12, 13, 3, 8, 12, 3 }, { "l", 3, 13, 12, 18, 21, 13 } },
	filter = { { "l", 3, 4, 21, 4, 14, 13, 14, 20, 10, 18, 10, 13, 3, 4 } },
	send = { { "l", 21, 3, 10, 14 }, { "l", 21, 3, 14, 21, 10, 14, 21, 3 } },
	loader = { { "a", 12, 12, 9, 9, 0, 270 } },
	clipboard = { { "r", 5, 4, 14, 18, 2 }, { "r", 9, 2, 6, 4, 1 } },
	users = { { "c", 9, 8, 3.5 }, { "a", 9, 20, 6, 7, 180, 360 }, { "c", 17, 9, 3 }, { "a", 17, 20, 5, 6, 220, 360 } },
}
for name, shapes in next, MORE_ICONS do VECTOR_ICONS[name] = shapes end
-- aliases so common names from other icon sets also work
for alias, target in next, {
	exchange = "trade", package = "inventory", box = "inventory", grid = "misc",
	sliders = "settings", cog = "settings", messages = "chat", ["message-square"] = "chat",
	diamond = "gem", ["user-round"] = "user", ["rotate-cw"] = "refresh", ["rotate-ccw"] = "reset",
	["alert-triangle"] = "alert", ["help-circle"] = "help", ["circle-check"] = "check-circle",
	["pie-chart"] = "pie", ["bar-chart-2"] = "bar-chart",
} do
	VECTOR_ICONS[alias] = VECTOR_ICONS[target]
end

-- returns a Frame; its BackgroundColor3 is the icon color (tweening it recolors the icon)
local function drawVector(parent, shapes, size, color)
	local u = size / 24
	local w = math.max(1.5, 2 * u)
	local root = New("Frame", parent, {
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
	local fills, strokes = {}, {}

	local function seg(x1, y1, x2, y2)
		local dx, dy = (x2 - x1) * u, (y2 - y1) * u
		local len = math.sqrt(dx * dx + dy * dy)
		local f = New("Frame", root, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((x1 + x2) / 2 * u, (y1 + y2) / 2 * u),
			Size = UDim2.fromOffset(len + w, w),
			Rotation = math.deg(math.atan2(dy, dx)),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
		})
		New("UICorner", f, { CornerRadius = UDim.new(1, 0) })
		fills[#fills + 1] = f
	end
	local function outline(f)
		strokes[#strokes + 1] = New("UIStroke", f, {
			Color = color, Thickness = w, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
	end

	for _, sh in ipairs(shapes) do
		local tag = sh[1]
		if tag == "l" then
			for i = 2, #sh - 3, 2 do seg(sh[i], sh[i + 1], sh[i + 2], sh[i + 3]) end
		elseif tag == "c" then
			local d = math.max(2 * sh[4] * u - w, 1)
			local f = New("Frame", root, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(sh[2] * u, sh[3] * u),
				Size = UDim2.fromOffset(d, d),
				BackgroundTransparency = 1, BorderSizePixel = 0,
			})
			New("UICorner", f, { CornerRadius = UDim.new(1, 0) })
			outline(f)
		elseif tag == "r" then
			local f = New("Frame", root, {
				Position = UDim2.fromOffset(sh[2] * u + w / 2, sh[3] * u + w / 2),
				Size = UDim2.fromOffset(math.max(sh[4] * u - w, 1), math.max(sh[5] * u - w, 1)),
				BackgroundTransparency = 1, BorderSizePixel = 0,
			})
			New("UICorner", f, { CornerRadius = UDim.new(0, math.max(sh[6] * u, 0)) })
			outline(f)
		elseif tag == "a" then
			local cx, cy, rx, ry, a0, a1 = sh[2], sh[3], sh[4], sh[5], sh[6], sh[7]
			local n = math.max(8, math.floor(math.abs(a1 - a0) / 18))
			local px, py
			for i = 0, n do
				local a = math.rad(a0 + (a1 - a0) * i / n)
				local x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
				if px then seg(px, py, x, y) end
				px, py = x, y
			end
		end
	end

	root:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		local c = root.BackgroundColor3
		for _, f in ipairs(fills) do f.BackgroundColor3 = c end
		for _, st in ipairs(strokes) do st.Color = c end
	end)
	return root
end

-- Name -> asset id. Fill it with Library:SetIcons({ gift = "rbxassetid://123", ... })
-- then use the names as icons: win:Tab("Gifting", "gift")
local ICONS = {}

-- icon: icon name, glyph string, or "rbxassetid://..." for an image. returns (instance, colorPropertyName)
local function makeIcon(parent, icon, size, color, props)
	icon = icon or ""
	icon = ICONS[icon] or icon
	if VECTOR_ICONS[icon] then
		local v = drawVector(parent, VECTOR_ICONS[icon], size, color)
		for k, val in next, props or {} do v[k] = val end
		return v, "BackgroundColor3"
	end
	local inst, prop
	if icon:find("rbxassetid") or icon:find("^http") then
		inst = New("ImageLabel", parent, {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			Image = icon,
			ImageColor3 = color,
			ScaleType = Enum.ScaleType.Fit,
		})
		prop = "ImageColor3"
	else
		inst = New("TextLabel", parent, {
			Size = UDim2.fromOffset(size + 4, size + 4),
			BackgroundTransparency = 1,
			Text = icon,
			Font = FONT_BOLD,
			TextSize = size,
			TextColor3 = color,
		})
		prop = "TextColor3"
	end
	for k, v in next, props or {} do inst[k] = v end
	return inst, prop
end

local function makeDraggable(handle, target, onEnd)
	local dragging, dragInput, dragStart, startPos = false
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragInput, dragStart, startPos = true, input, input.Position, target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if onEnd then onEnd() end
				end
			end)
		end
	end)
	UserInput.InputChanged:Connect(function(input)
		if not dragging then return end
		if dragInput.UserInputType == Enum.UserInputType.Touch then
			if input ~= dragInput then return end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local d = input.Position - dragStart
		target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end)
end

local orderOf = setmetatable({}, { __mode = "k" })
local function nextOrder(scroll)
	orderOf[scroll] = (orderOf[scroll] or 0) + 1
	return orderOf[scroll]
end

local function card(scroll, height)
	local f = New("Frame", scroll, {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = THEME.card,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(scroll),
	})
	New("UICorner", f, { CornerRadius = UDim.new(0, 7) })
	local s = New("UIStroke", f, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = THEME.stroke, Thickness = 1,
	})
	return f, s
end

local function cardHover(btn, f, stroke)
	btn.MouseEnter:Connect(function()
		tween(f, 0.12, { BackgroundColor3 = THEME.cardHover })
		if stroke then tween(stroke, 0.12, { Color = THEME.strokeSoft }) end
	end)
	btn.MouseLeave:Connect(function()
		tween(f, 0.12, { BackgroundColor3 = THEME.card })
		if stroke then tween(stroke, 0.12, { Color = THEME.stroke }) end
	end)
end

local function safe(cb, window, ...)
	if not cb then return end
	local ok, err = pcall(cb, ...)
	if not ok and window then window:SetStatus("Error: " .. tostring(err), THEME.danger) end
end

local function newScroll(parent)
	local scroll = New("ScrollingFrame", parent, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = THEME.strokeSoft,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Active = true,
	})
	New("UIListLayout", scroll, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) })
	New("UIPadding", scroll, {
		PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 1), PaddingRight = UDim.new(0, 10),
	})
	return scroll
end

------------------------------------------------------------------------
-- open button
------------------------------------------------------------------------
local ICON_ID = "rbxassetid://94579858573587" -- Syntax Corps icon

local openButton = New("TextButton", screen, {
	Name = "OpenButton",
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.fromOffset(14, 74),
	BackgroundColor3 = THEME.openBg,
	BackgroundTransparency = 0.1,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 100,
})
New("UICorner", openButton, { CornerRadius = UDim.new(1, 0) })
local openStroke = New("UIStroke", openButton, {
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Color = THEME.accentDim, Thickness = 1.6, Transparency = 0.1,
})
local openIcon = New("ImageLabel", openButton, {
	Size = UDim2.fromScale(0.64, 0.64),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	Image = ICON_ID,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 101,
	Active = false,
})
openButton.MouseEnter:Connect(function()
	tween(openButton, 0.15, { Size = UDim2.fromOffset(48, 48), BackgroundColor3 = THEME.openBgHover })
	tween(openStroke, 0.15, { Color = THEME.accent, Transparency = 0 })
end)
openButton.MouseLeave:Connect(function()
	tween(openButton, 0.15, { Size = UDim2.fromOffset(44, 44), BackgroundColor3 = THEME.openBg })
	tween(openStroke, 0.15, { Color = THEME.accentDim, Transparency = 0.1 })
end)

------------------------------------------------------------------------
-- elements (available on every tab / sub-tab at any depth)
------------------------------------------------------------------------
local function addElements(obj, getScroll, window)
	function obj:Section(title, icon, badge)
		local scroll = getScroll()
		local row = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		local x = 2
		if icon then
			makeIcon(row, icon, 13, THEME.subtext, { Position = UDim2.new(0, 0, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
			x = 22
		end
		local t = New("TextLabel", row, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = string.upper(title or "Section"),
			Font = FONT_BOLD, TextSize = 11,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local badgeFrame, badgeLbl
		if badge then
			badgeFrame = New("Frame", row, {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, 22),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -10, 0.5, 0),
				BackgroundColor3 = THEME.cardDeep,
				BorderSizePixel = 0,
			})
			New("UICorner", badgeFrame, { CornerRadius = UDim.new(0, 6) })
			New("UIStroke", badgeFrame, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			New("UIPadding", badgeFrame, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) })
			badgeLbl = New("TextLabel", badgeFrame, {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(badge),
				Font = FONT_BOLD, TextSize = 11,
				TextColor3 = THEME.text,
			})
		end
		local line = New("Frame", row, {
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
			Size = UDim2.new(1, -(x + 60), 0, 1),
			Position = UDim2.new(1, -10, 0.5, 0),
		})
		local function layoutLine()
			local left = x + t.AbsoluteSize.X + 12
			local rightPad = 10 + (badgeFrame and (badgeFrame.AbsoluteSize.X + 12) or 0)
			line.Size = UDim2.new(1, -(left + rightPad), 0, 1)
			line.Position = UDim2.new(1, -rightPad, 0.5, 0)
		end
		t:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLine)
		if badgeFrame then badgeFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLine) end
		task.defer(layoutLine)

		local s = {}
		function s:SetBadge(v) if badgeLbl then badgeLbl.Text = tostring(v) end end
		function s:SetTitle(v) t.Text = string.upper(tostring(v)) end
		return s
	end

	function obj:Description(text, icon)
		local scroll = getScroll()
		local row = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		New("UIListLayout", row, {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, 7),
		})
		if icon then
			local holder = New("Frame", row, {
				Size = UDim2.fromOffset(15, 15),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
			})
			makeIcon(holder, icon, 13, THEME.subtext, { Position = UDim2.fromOffset(1, 1) })
		end
		local lbl = New("TextLabel", row, {
			Size = icon and UDim2.new(1, -22, 0, 0) or UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = text or "",
			Font = FONT, TextSize = 12,
			TextColor3 = THEME.subtext,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = 2,
		})
		return { SetText = function(_, v) lbl.Text = tostring(v) end }
	end
	obj.Label = obj.Description

	function obj:Spacer(h)
		local scroll = getScroll()
		New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, h or 6),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
	end

	function obj:Divider()
		local scroll = getScroll()
		New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
			LayoutOrder = nextOrder(scroll),
		})
	end

	function obj:Button(text, callback, icon)
		local scroll = getScroll()
		local f, stroke = card(scroll, 42)
		local btn = New("TextButton", f, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		local x = 16
		if icon then
			makeIcon(f, icon, 15, THEME.subtext, { Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		local lbl = New("TextLabel", f, {
			Size = UDim2.new(1, -(x + 40), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = text or "Button", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local chev, chevProp = makeIcon(f, "arrow-right", 15, THEME.subtext, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -20, 0.5, 0),
		})
		cardHover(btn, f, stroke)
		btn.MouseEnter:Connect(function() tween(chev, 0.12, { Position = UDim2.new(1, -17, 0.5, 0), [chevProp] = THEME.text }) end)
		btn.MouseLeave:Connect(function() tween(chev, 0.12, { Position = UDim2.new(1, -20, 0.5, 0), [chevProp] = THEME.subtext }) end)
		btn.MouseButton1Down:Connect(function() tween(f, 0.06, { BackgroundColor3 = THEME.stroke }) end)
		btn.MouseButton1Up:Connect(function() tween(f, 0.12, { BackgroundColor3 = THEME.cardHover }) end)
		btn.MouseButton1Click:Connect(function() safe(callback, window) end)
		return { SetText = function(_, v) lbl.Text = tostring(v) end }
	end

	-- left = filled primary, right = outlined secondary
	function obj:SplitButton(leftText, leftCb, rightText, rightCb, leftIcon, rightIcon)
		local scroll = getScroll()
		local row = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		local function half(index, text, cb, icon, primary)
			local f = New("Frame", row, {
				Size = UDim2.new(0.5, -4, 1, 0),
				Position = index == 1 and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 4, 0, 0),
				BackgroundColor3 = primary and THEME.accent or THEME.card,
				BorderSizePixel = 0,
			})
			New("UICorner", f, { CornerRadius = UDim.new(0, 7) })
			local stroke = New("UIStroke", f, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = primary and THEME.accent or THEME.stroke, Thickness = 1,
			})
			if primary then
				New("UIGradient", f, {
					Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 178, 255)),
					Rotation = 20,
				})
			end
			local textColor = primary and THEME.onAccent or THEME.text
			local subColor = primary and THEME.onAccent or THEME.subtext
			local x = 16
			if icon then
				makeIcon(f, icon, 15, subColor, { Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
				x = 42
			end
			New("TextLabel", f, {
				Size = UDim2.new(1, -(x + 34), 1, 0),
				Position = UDim2.fromOffset(x, 0),
				BackgroundTransparency = 1,
				Text = text, Font = FONT, TextSize = 13,
				TextColor3 = textColor,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			makeIcon(f, "arrow-right", 15, subColor, {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
			})
			local btn = New("TextButton", f, {
				Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
				Text = "", AutoButtonColor = false, ZIndex = 3,
			})
			local base = primary and THEME.accent or THEME.card
			local hover = primary and THEME.accentHover or THEME.cardHover
			local down = primary and THEME.accentDown or THEME.stroke
			btn.MouseEnter:Connect(function()
				tween(f, 0.12, { BackgroundColor3 = hover })
				if not primary then tween(stroke, 0.12, { Color = THEME.strokeSoft }) end
			end)
			btn.MouseLeave:Connect(function()
				tween(f, 0.12, { BackgroundColor3 = base })
				if not primary then tween(stroke, 0.12, { Color = THEME.stroke }) end
			end)
			btn.MouseButton1Down:Connect(function() tween(f, 0.06, { BackgroundColor3 = down }) end)
			btn.MouseButton1Up:Connect(function() tween(f, 0.12, { BackgroundColor3 = hover }) end)
			btn.MouseButton1Click:Connect(function() safe(cb, window) end)
		end
		half(1, leftText or "Primary", leftCb, leftIcon, true)
		half(2, rightText or "Secondary", rightCb, rightIcon, false)
	end

	function obj:Toggle(text, default, callback, opts)
		local scroll = getScroll()
		local state = default == true
		local f, stroke = card(scroll, 46)
		local x = 16
		if opts and opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.subtext, { Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		New("TextLabel", f, {
			Size = UDim2.new(1, -(x + 74), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = text or "Toggle", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local track = New("Frame", f, {
			Size = UDim2.fromOffset(42, 22),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", track, { CornerRadius = UDim.new(0, 6) })
		New("UIGradient", track, { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 195, 255)), Rotation = 90 })
		local knob = New("Frame", track, {
			Size = UDim2.fromOffset(16, 16),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = THEME.subtext,
			BorderSizePixel = 0,
		})
		New("UICorner", knob, { CornerRadius = UDim.new(0, 4) })
		local btn = New("TextButton", f, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		local function render(animate)
			local t = animate and 0.16 or 0
			tween(track, t, { BackgroundColor3 = state and THEME.accent or THEME.stroke })
			tween(knob, t, {
				Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
				BackgroundColor3 = state and THEME.onAccent or THEME.subtext,
			})
		end
		render(false)
		cardHover(btn, f, stroke)
		btn.MouseButton1Click:Connect(function()
			state = not state
			render(true)
			safe(callback, window, state)
		end)
		local t = {}
		function t:Set(v, silent)
			state = v == true
			render(true)
			if not silent then safe(callback, window, state) end
		end
		function t:Get() return state end
		return t
	end

	-- opts: Icon (left glyph), SideIcon + SideCallback (square button on the right)
	function obj:TextBox(placeholder, default, callback, opts)
		opts = opts or {}
		local scroll = getScroll()
		local row = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 44),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		local sideW = opts.SideIcon and 48 or 0
		local f = New("Frame", row, {
			Size = UDim2.new(1, -(sideW > 0 and sideW + 8 or 0), 1, 0),
			BackgroundColor3 = THEME.card,
			BorderSizePixel = 0,
		})
		New("UICorner", f, { CornerRadius = UDim.new(0, 7) })
		local stroke = New("UIStroke", f, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.stroke, Thickness = 1,
		})
		local x = 16
		if opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.muted, { Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		local box = New("TextBox", f, {
			Size = UDim2.new(1, -(x + 12), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = tostring(default or ""),
			PlaceholderText = placeholder or "",
			PlaceholderColor3 = THEME.muted,
			Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
		})
		box.Focused:Connect(function() tween(stroke, 0.15, { Color = THEME.accentDim }) end)
		box.FocusLost:Connect(function(enter)
			tween(stroke, 0.15, { Color = THEME.stroke })
			safe(callback, window, box.Text, enter)
		end)
		if opts.SideIcon then
			local side = New("TextButton", row, {
				Size = UDim2.fromOffset(sideW, 44),
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 0, 0, 0),
				BackgroundColor3 = THEME.card,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = "",
			})
			New("UICorner", side, { CornerRadius = UDim.new(0, 7) })
			local sstroke = New("UIStroke", side, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = THEME.stroke, Thickness = 1,
			})
			makeIcon(side, opts.SideIcon, 16, THEME.text, {
				Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
			})
			cardHover(side, side, sstroke)
			side.MouseButton1Click:Connect(function() safe(opts.SideCallback, window, box) end)
		end
		return box
	end

	function obj:Slider(text, min, max, default, callback, step, opts)
		local scroll = getScroll()
		min, max, step = min or 0, max or 100, step or 1
		local value = math.clamp(default or min, min, max)
		local f = card(scroll, 58)
		local x = 16
		if opts and opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.subtext, { Position = UDim2.fromOffset(14, 18), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		New("TextLabel", f, {
			Size = UDim2.new(0.6, 0, 0, 24),
			Position = UDim2.fromOffset(x, 6),
			BackgroundTransparency = 1,
			Text = text or "Slider", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local valLbl = New("TextLabel", f, {
			Size = UDim2.new(0.4, -16, 0, 24),
			Position = UDim2.new(0.6, 0, 0, 6),
			BackgroundTransparency = 1,
			Text = tostring(value), Font = FONT_BOLD, TextSize = 12,
			TextColor3 = THEME.accent,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local track = New("Frame", f, {
			Size = UDim2.new(1, -32, 0, 6),
			Position = UDim2.new(0, 16, 1, -18),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", track, { CornerRadius = UDim.new(1, 0) })
		local fill = New("Frame", track, {
			Size = UDim2.fromScale((value - min) / math.max(max - min, 1e-6), 1),
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
		})
		New("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
		local hit = New("TextButton", f, {
			Size = UDim2.new(1, -16, 0, 24),
			Position = UDim2.new(0, 8, 1, -27),
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		local dragging = false
		local function setFromX(x)
			local a = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local v = math.clamp(math.floor((min + (max - min) * a) / step + 0.5) * step, min, max)
			if v ~= value then
				value = v
				valLbl.Text = tostring(v)
				fill.Size = UDim2.fromScale((v - min) / math.max(max - min, 1e-6), 1)
				safe(callback, window, v)
			end
		end
		hit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				setFromX(input.Position.X)
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end)
		UserInput.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				setFromX(input.Position.X)
			end
		end)
		local s = {}
		function s:Get() return value end
		return s
	end

	function obj:Dropdown(text, options, default, callback, opts)
		local scroll = getScroll()
		options = options or {}
		local selected = default or options[1] or "Select..."
		local HEAD = 46
		local f, stroke = card(scroll, HEAD)
		local x = 16
		if opts and opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.subtext, { Position = UDim2.new(0, 14, 0, HEAD / 2), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		f.ClipsDescendants = true
		New("TextLabel", f, {
			Size = UDim2.new(0.5, -(x - 16), 0, HEAD),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = text or "Dropdown", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local valLbl = New("TextLabel", f, {
			Size = UDim2.new(0.5, -44, 0, HEAD),
			Position = UDim2.new(0.5, 0, 0, 0),
			BackgroundTransparency = 1,
			Text = tostring(selected), Font = FONT, TextSize = 12,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = makeIcon(f, "chevron-down", 14, THEME.subtext, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -22, 0, HEAD / 2),
		})
		local head = New("TextButton", f, {
			Size = UDim2.new(1, 0, 0, HEAD),
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		local list = New("Frame", f, {
			Size = UDim2.new(1, -16, 0, 0),
			Position = UDim2.fromOffset(8, HEAD),
			BackgroundTransparency = 1,
		})
		New("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) })
		local open = false
		local function rebuild()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			for i, opt in ipairs(options) do
				local on = opt == selected
				local row = New("TextButton", list, {
					Size = UDim2.new(1, 0, 0, 28),
					BackgroundColor3 = on and THEME.accent or THEME.cardDeep,
					BorderSizePixel = 0, AutoButtonColor = false,
					Text = tostring(opt), Font = FONT, TextSize = 12,
					TextColor3 = on and THEME.onAccent or THEME.text,
					LayoutOrder = i,
				})
				New("UICorner", row, { CornerRadius = UDim.new(0, 7) })
				row.MouseEnter:Connect(function()
					if opt ~= selected then tween(row, 0.1, { BackgroundColor3 = THEME.cardHover }) end
				end)
				row.MouseLeave:Connect(function()
					if opt ~= selected then tween(row, 0.1, { BackgroundColor3 = THEME.cardDeep }) end
				end)
				row.MouseButton1Click:Connect(function()
					selected = opt
					valLbl.Text = tostring(opt)
					open = false
					tween(f, 0.18, { Size = UDim2.new(1, 0, 0, HEAD) })
					tween(arrow, 0.18, { Rotation = 0 })
					safe(callback, window, opt)
				end)
			end
		end
		head.MouseEnter:Connect(function() tween(stroke, 0.12, { Color = THEME.strokeSoft }) end)
		head.MouseLeave:Connect(function() tween(stroke, 0.12, { Color = THEME.stroke }) end)
		head.MouseButton1Click:Connect(function()
			open = not open
			if open then rebuild() end
			tween(f, 0.2, { Size = UDim2.new(1, 0, 0, open and (HEAD + #options * 32 + 6) or HEAD) }, Enum.EasingStyle.Quint)
			tween(arrow, 0.2, { Rotation = open and 180 or 0 })
		end)
		local d = {}
		function d:Get() return selected end
		function d:Set(v, silent)
			selected = v
			valLbl.Text = tostring(v)
			if not silent then safe(callback, window, v) end
		end
		function d:SetOptions(o) options = o or {}; if open then rebuild() end end
		return d
	end

	-- onChange(KeyCode) when rebound, onPress() when the key is pressed (outside typing)
	function obj:Keybind(text, default, onChange, onPress, opts)
		local scroll = getScroll()
		local key = default
		local listening = false
		local f, stroke = card(scroll, 46)
		local x = 16
		if opts and opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.subtext, { Position = UDim2.new(0, 14, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5) })
			x = 42
		end
		New("TextLabel", f, {
			Size = UDim2.new(1, -(x + 104), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = text or "Keybind", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local pill = New("TextButton", f, {
			Size = UDim2.fromOffset(78, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundColor3 = THEME.cardDeep,
			BorderSizePixel = 0, AutoButtonColor = false,
			Text = key and key.Name or "None",
			Font = FONT_BOLD, TextSize = 11,
			TextColor3 = THEME.text,
		})
		New("UICorner", pill, { CornerRadius = UDim.new(0, 7) })
		local pstroke = New("UIStroke", pill, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		cardHover(pill, f, stroke)
		pill.MouseButton1Click:Connect(function()
			listening = true
			pill.Text = "..."
			tween(pstroke, 0.12, { Color = THEME.accent })
		end)
		UserInput.InputBegan:Connect(function(input, processed)
			if listening and input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				if input.KeyCode == Enum.KeyCode.Escape then
					pill.Text = key and key.Name or "None"
				else
					key = input.KeyCode
					pill.Text = key.Name
					safe(onChange, window, key)
				end
				tween(pstroke, 0.12, { Color = THEME.stroke })
			elseif not processed and key and input.KeyCode == key and onPress then
				safe(onPress, window)
			end
		end)
		local k = {}
		function k:Get() return key end
		function k:Set(v) key = v; pill.Text = v and v.Name or "None" end
		return k
	end
end

------------------------------------------------------------------------
-- pages: a page holds elements OR sub-tabs. SubTab returns another page,
-- so nesting works to any depth.
------------------------------------------------------------------------
local function buildPage(parent, window, depth)
	local page = {}
	local root = New("Frame", parent, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	})
	local defaultScroll, bar, area
	local subs, activeSub = {}, nil

	local function getScroll()
		if bar then error("This page has sub-tabs; add elements to one of its SubTabs instead.", 3) end
		if not defaultScroll then defaultScroll = newScroll(root) end
		return defaultScroll
	end
	addElements(page, getScroll, window)

	page._root = root
	function page:_show(animate)
		root.Visible = true
		if animate then
			root.Position = UDim2.fromOffset(0, 10)
			tween(root, 0.22, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
		end
	end
	function page:_hide() root.Visible = false end

	local function selectSub(s, animate)
		activeSub = s
		for _, o in ipairs(subs) do
			local on = o == s
			if on then o:_show(animate) else o:_hide() end
			tween(o._bg, 0.15, { BackgroundTransparency = on and 0.84 or 1 })
			tween(o._stroke, 0.15, { Transparency = on and 0.4 or 1 })
			tween(o._label, 0.15, { TextColor3 = on and THEME.text or THEME.subtext })
			tween(o._icon, 0.15, { [o._iconProp] = on and THEME.accent or THEME.subtext })
		end
	end
	page._selectSub = selectSub

	function page:SelectSub(sub) selectSub(sub, true) end

	function page:SubTab(name, icon)
		if defaultScroll then
			warn("[SyntaxCorpsUI] '" .. tostring(name) .. "': elements were already added directly to this page; they are hidden once a SubTab exists.")
			defaultScroll.Visible = false
		end
		local barH = depth == 0 and 44 or 38
		if not bar then
			bar = New("Frame", root, {
				Size = UDim2.new(1, -10, 0, barH),
				BackgroundColor3 = depth == 0 and THEME.card or THEME.cardDeep,
				BorderSizePixel = 0,
			})
			New("UICorner", bar, { CornerRadius = UDim.new(0, 8) })
			New("UIStroke", bar, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			New("UIPadding", bar, {
				PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
				PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
			})
			area = New("Frame", root, {
				Position = UDim2.fromOffset(0, barH + 10),
				Size = UDim2.new(1, 0, 1, -(barH + 10)),
				BackgroundTransparency = 1,
			})
		end

		local sub = buildPage(area, window, depth + 1)
		local btn = New("TextButton", bar, {
			BackgroundColor3 = THEME.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0, AutoButtonColor = false, Text = "",
		})
		New("UICorner", btn, { CornerRadius = UDim.new(0, 6) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.accentDim, Thickness = 1, Transparency = 1,
		})
		local inner = New("Frame", btn, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundTransparency = 1,
		})
		New("UIListLayout", inner, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		})
		local ic, prop = makeIcon(inner, icon or "dot", 14, THEME.subtext, { LayoutOrder = 1 })
		local label = New("TextLabel", inner, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			BackgroundTransparency = 1,
			Text = name or "Page", Font = FONT, TextSize = depth == 0 and 13 or 12,
			TextColor3 = THEME.subtext,
			LayoutOrder = 2,
		})
		sub._bg, sub._stroke, sub._label, sub._icon, sub._iconProp = btn, stroke, label, ic, prop
		subs[#subs + 1] = sub

		-- equal width buttons with a 4px gap
		local n = #subs
		for i, o in ipairs(subs) do
			o._bg.Size = UDim2.new(1 / n, -4 * (n - 1) / n, 1, 0)
			o._bg.Position = UDim2.new((i - 1) / n, 4 * (i - 1) / n, 0, 0)
		end

		btn.MouseButton1Click:Connect(function()
			if activeSub ~= sub then selectSub(sub, true) end
		end)
		btn.MouseEnter:Connect(function() if activeSub ~= sub then tween(label, 0.12, { TextColor3 = THEME.text }) end end)
		btn.MouseLeave:Connect(function() if activeSub ~= sub then tween(label, 0.12, { TextColor3 = THEME.subtext }) end end)

		if #subs == 1 then
			-- first sub-tab is selected by default; it only becomes visible when this page is shown
			activeSub = sub
			tween(btn, 0, { BackgroundTransparency = 0.84 })
			tween(stroke, 0, { Transparency = 0 })
			tween(label, 0, { TextColor3 = THEME.text })
			tween(ic, 0, { [prop] = THEME.accent })
			sub._root.Visible = true
		end
		return sub
	end

	return page
end

------------------------------------------------------------------------
-- window
------------------------------------------------------------------------
local Library = {}

function Library:Window(title, subtitle)
	local cfg = type(title) == "table" and title or { Title = title, Subtitle = subtitle }
	local titleText = cfg.Title or "Syntax Corps"
	local window = {}
	local tabs = {}
	local activeTab

	local main = New("CanvasGroup", screen, {
		Name = "Window",
		Size = UDim2.fromOffset(cfg.Width or 760, cfg.Height or 470),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = THEME.bg,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		ZIndex = 10,
		Active = true,
	})
	New("UICorner", main, { CornerRadius = UDim.new(0, 12) })

	-- Scales the whole window down on small screens (phones) so it looks the same
	-- as on PC, just smaller. On big screens the scale stays at 1.
	local scaleObj = New("UIScale", main, { Scale = 1 })
	local function updateScale()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local s = math.min((vp.X - 24) / main.Size.X.Offset, (vp.Y - 24) / main.Size.Y.Offset, 1)
		scaleObj.Scale = math.clamp(s, 0.45, 1)
	end
	updateScale()
	pcall(function()
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
	end)
	New("UIStroke", main, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = THEME.stroke, Thickness = 1.2,
	})

	-- header ----------------------------------------------------------
	local header = New("Frame", main, {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = THEME.header,
		BorderSizePixel = 0,
	})
	New("Frame", header, {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	})
	local brandIcon = cfg.Icon or ICON_ID
	openIcon.Image = brandIcon
	New("ImageLabel", header, {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.fromOffset(16, 10),
		BackgroundTransparency = 1,
		Image = brandIcon,
		ScaleType = Enum.ScaleType.Fit,
	})
	New("TextLabel", header, {
		Size = UDim2.new(1, -180, 1, 0),
		Position = UDim2.fromOffset(56, 0),
		BackgroundTransparency = 1,
		Text = titleText, Font = FONT_BOLD, TextSize = 15,
		TextColor3 = THEME.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if cfg.Subtitle then
		New("TextLabel", header, {
			Size = UDim2.fromOffset(160, 46),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -56, 0, 0),
			BackgroundTransparency = 1,
			Text = cfg.Subtitle, Font = FONT, TextSize = 11,
			TextColor3 = THEME.muted,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
	end
	local minBtn = New("TextButton", header, {
		Size = UDim2.fromOffset(34, 34),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = THEME.subtext,
		AutoButtonColor = false,
	})
	local minIcon, minProp = makeIcon(minBtn, "minus", 16, THEME.subtext, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	minBtn.MouseEnter:Connect(function() tween(minIcon, 0.12, { [minProp] = THEME.text }) end)
	minBtn.MouseLeave:Connect(function() tween(minIcon, 0.12, { [minProp] = THEME.subtext }) end)
	local dragHandle = New("TextButton", header, {
		Size = UDim2.new(1, -60, 1, 0),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	})

	-- open / close ----------------------------------------------------
	local isOpen = false
	local seq = 0
	local restPos = main.Position
	local function setOpen(show)
		seq += 1
		local mine = seq
		isOpen = show
		openButton.Visible = not show
		if show then
			main.Visible = true
			main.Position = UDim2.new(restPos.X.Scale, restPos.X.Offset - 18, restPos.Y.Scale, restPos.Y.Offset)
			tween(main, 0.26, { Position = restPos, GroupTransparency = 0 }, Enum.EasingStyle.Quint)
		else
			if not main.Visible then return end
			restPos = main.Position
			local tw = tween(main, 0.2, {
				Position = UDim2.new(restPos.X.Scale, restPos.X.Offset - 18, restPos.Y.Scale, restPos.Y.Offset),
				GroupTransparency = 1,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tw.Completed:Connect(function()
				if mine == seq and not isOpen then
					main.Visible = false
					main.Position = restPos
				end
			end)
		end
	end
	function window:Open() setOpen(true) end
	function window:Close() setOpen(false) end
	function window:Toggle() setOpen(not isOpen) end
	function window:Destroy() screen:Destroy() end
	window.Gui = main

	minBtn.MouseButton1Click:Connect(function() setOpen(false) end)

	-- toggle key
	local toggleKey = cfg.ToggleKey
	if toggleKey then
		UserInput.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == toggleKey then setOpen(not isOpen) end
		end)
	end
	function window:SetToggleKey(k) toggleKey = k end

	-- open button: click toggles, drag moves
	do
		local pressed, moved, start, startPos, inp = false, false
		openButton.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				pressed, moved, start, startPos, inp = true, false, input.Position, openButton.Position, input
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						pressed = false
						if not moved then setOpen(not isOpen) end
					end
				end)
			end
		end)
		UserInput.InputChanged:Connect(function(input)
			if not pressed then return end
			if inp.UserInputType == Enum.UserInputType.Touch then
				if input ~= inp then return end
			elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			local d = input.Position - start
			if d.Magnitude > 6 then moved = true end
			if moved then
				openButton.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
	end

	makeDraggable(dragHandle, main, function() restPos = main.Position end)

	-- resize grip -----------------------------------------------------
	local grip = New("TextButton", main, {
		Size = UDim2.fromOffset(22, 22),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 30,
	})
	local gripLines = {}
	for i = 0, 2 do
		local ln = New("Frame", grip, {
			Size = UDim2.fromOffset(8, 2),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -4 - i * 4, 1, -4 - i * 4),
			BackgroundColor3 = THEME.muted,
			BorderSizePixel = 0, Rotation = -45, ZIndex = 31,
		})
		New("UICorner", ln, { CornerRadius = UDim.new(1, 0) })
		gripLines[#gripLines + 1] = ln
	end
	grip.MouseEnter:Connect(function() for _, l in ipairs(gripLines) do tween(l, 0.12, { BackgroundColor3 = THEME.accent }) end end)
	grip.MouseLeave:Connect(function() for _, l in ipairs(gripLines) do tween(l, 0.12, { BackgroundColor3 = THEME.muted }) end end)
	do
		local resizing, rInput, rStart, rSize, rPos = false
		grip.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				resizing, rInput, rStart = true, input, input.Position
				rSize = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
				rPos = main.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then resizing = false end
				end)
			end
		end)
		UserInput.InputChanged:Connect(function(input)
			if not resizing then return end
			if rInput.UserInputType == Enum.UserInputType.Touch then
				if input ~= rInput then return end
			elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			local sc = scaleObj.Scale
			local d = (input.Position - rStart) / sc
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			local w = math.clamp(rSize.X + d.X, 540, math.max(540, (vp.X - 20) / sc))
			local h = math.clamp(rSize.Y + d.Y, 360, math.max(360, (vp.Y - 20) / sc))
			main.Size = UDim2.fromOffset(w, h)
			-- window is center-anchored, so shift it to keep the top-left corner in place
			main.Position = UDim2.new(rPos.X.Scale, rPos.X.Offset + (w - rSize.X) * sc / 2,
				rPos.Y.Scale, rPos.Y.Offset + (h - rSize.Y) * sc / 2)
		end)
	end

	-- sidebar ---------------------------------------------------------
	local sidebar = New("Frame", main, {
		Name = "Sidebar",
		Position = UDim2.fromOffset(10, 56),
		Size = UDim2.new(0, SB_OPEN, 1, -66),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	})
	local tabList = New("Frame", sidebar, {
		Size = UDim2.new(1, 0, 1, -48),
		BackgroundTransparency = 1,
	})
	New("UIListLayout", tabList, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) })

	local footer = New("Frame", sidebar, {
		Size = UDim2.new(1, 0, 0, 44),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		BackgroundTransparency = 1,
	})
	New("Frame", footer, {
		Size = UDim2.new(1, -4, 0, 1),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	})
	local collapseBtn = New("TextButton", footer, {
		Size = UDim2.fromOffset(40, 32),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = THEME.subtext, AutoButtonColor = false,
	})
	local collapseIcon, collapseProp = makeIcon(collapseBtn, "chevron-left", 16, THEME.subtext, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	collapseBtn.MouseEnter:Connect(function() tween(collapseIcon, 0.12, { [collapseProp] = THEME.text }) end)
	collapseBtn.MouseLeave:Connect(function() tween(collapseIcon, 0.12, { [collapseProp] = THEME.subtext }) end)

	-- content area ----------------------------------------------------
	local content = New("Frame", main, {
		Name = "Content",
		Position = UDim2.new(0, SB_OPEN + 20, 0, 56),
		Size = UDim2.new(1, -(SB_OPEN + 30), 1, -66),
		BackgroundTransparency = 1,
	})
	local divider = New("Frame", main, {
		Position = UDim2.new(0, SB_OPEN + 14, 0, 56),
		Size = UDim2.new(0, 1, 1, -66),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	})

	local statusPill = New("Frame", content, {
		Size = UDim2.new(1, -10, 0, 28),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = THEME.cardDeep,
		BorderSizePixel = 0,
	})
	New("UICorner", statusPill, { CornerRadius = UDim.new(0, 6) })
	New("UIStroke", statusPill, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local statusDot = New("Frame", statusPill, {
		Size = UDim2.fromOffset(8, 8),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		BackgroundColor3 = THEME.success,
		BorderSizePixel = 0,
	})
	New("UICorner", statusDot, { CornerRadius = UDim.new(1, 0) })
	local statusText = New("TextLabel", statusPill, {
		Size = UDim2.new(1, -36, 1, 0),
		Position = UDim2.fromOffset(28, 0),
		BackgroundTransparency = 1,
		Text = "Ready.", Font = FONT, TextSize = 12,
		TextColor3 = THEME.subtext,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	function window:SetStatus(text, color)
		color = color or THEME.success
		statusText.Text = tostring(text)
		tween(statusDot, 0.15, { BackgroundColor3 = color })
		tween(statusText, 0.15, { TextColor3 = (color == THEME.success) and THEME.subtext or color })
	end

	local pages = New("Frame", content, {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 1, -38),
		BackgroundTransparency = 1,
	})

	-- collapse --------------------------------------------------------
	local collapsed = false
	collapseBtn.MouseButton1Click:Connect(function()
		collapsed = not collapsed
		local w = collapsed and SB_CLOSED or SB_OPEN
		tween(sidebar, 0.22, { Size = UDim2.new(0, w, 1, -66) }, Enum.EasingStyle.Quint)
		tween(content, 0.22, {
			Position = UDim2.new(0, w + 20, 0, 56),
			Size = UDim2.new(1, -(w + 30), 1, -66),
		}, Enum.EasingStyle.Quint)
		tween(divider, 0.22, { Position = UDim2.new(0, w + 14, 0, 56) }, Enum.EasingStyle.Quint)
		tween(collapseIcon, 0.22, { Rotation = collapsed and 180 or 0 })
		for _, t in ipairs(tabs) do
			tween(t._label, 0.15, { TextTransparency = collapsed and 1 or 0 })
			tween(t._icon, 0.22, { Position = UDim2.new(0, collapsed and 27 or 22, 0.5, 0) }, Enum.EasingStyle.Quint)
		end
	end)

	-- toasts ----------------------------------------------------------
	local toasts = New("Frame", screen, {
		Size = UDim2.fromOffset(300, 500),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		BackgroundTransparency = 1,
	})
	New("UIListLayout", toasts, {
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
	})
	local toastId = 0
	function window:Notify(titleStr, text, duration, color, icon)
		toastId += 1
		color = color or THEME.accent
		local t = New("CanvasGroup", toasts, {
			Size = UDim2.new(1, 0, 0, 58),
			BackgroundColor3 = THEME.header,
			BorderSizePixel = 0,
			GroupTransparency = 1,
			LayoutOrder = toastId,
		})
		New("UICorner", t, { CornerRadius = UDim.new(0, 7) })
		New("UIStroke", t, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		local tx = 22
		if icon then
			makeIcon(t, icon, 16, color, { Position = UDim2.fromOffset(22, 21) })
			tx = 46
		end
		New("Frame", t, {
			Size = UDim2.new(0, 3, 1, -16),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = color, BorderSizePixel = 0,
		})
		New("TextLabel", t, {
			Size = UDim2.new(1, -(tx + 12), 0, 20),
			Position = UDim2.fromOffset(tx, 9),
			BackgroundTransparency = 1,
			Text = tostring(titleStr or ""), Font = FONT_BOLD, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		New("TextLabel", t, {
			Size = UDim2.new(1, -(tx + 12), 0, 18),
			Position = UDim2.fromOffset(tx, 29),
			BackgroundTransparency = 1,
			Text = tostring(text or ""), Font = FONT, TextSize = 12,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		tween(t, 0.25, { GroupTransparency = 0 })
		task.delay(duration or 4, function()
			if not t.Parent then return end
			local tw = tween(t, 0.25, { GroupTransparency = 1 })
			tw.Completed:Connect(function() t:Destroy() end)
		end)
	end

	-- tabs ------------------------------------------------------------
	local function selectTab(tab, animate)
		if activeTab == tab then return end
		activeTab = tab
		for _, t in ipairs(tabs) do
			local on = t == tab
			if on then t:_show(animate) else t:_hide() end
			tween(t._btn, 0.15, { BackgroundTransparency = on and 0.86 or 1 })
			tween(t._stroke, 0.15, { Transparency = on and 0.55 or 1 })
			tween(t._bar, 0.15, { BackgroundTransparency = on and 0 or 1 })
			tween(t._label, 0.15, { TextColor3 = on and THEME.text or THEME.subtext })
			tween(t._icon, 0.15, { [t._iconProp] = on and THEME.accent or THEME.subtext })
		end
	end

	function window:Tab(name, icon)
		local tab = buildPage(pages, window, 0)
		local btn = New("TextButton", tabList, {
			Size = UDim2.new(1, -4, 0, 42),
			BackgroundColor3 = THEME.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = #tabs + 1,
		})
		New("UICorner", btn, { CornerRadius = UDim.new(0, 7) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.accentDim, Thickness = 1, Transparency = 1,
		})
		local bar = New("Frame", btn, {
			Size = UDim2.fromOffset(3, 20),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -1, 0.5, 0),
			BackgroundColor3 = THEME.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		})
		New("UICorner", bar, { CornerRadius = UDim.new(1, 0) })
		local ic, prop = makeIcon(btn, icon or "dot", 16, THEME.subtext, {
			Position = UDim2.new(0, 22, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		})
		local label = New("TextLabel", btn, {
			Size = UDim2.new(1, -52, 1, 0),
			Position = UDim2.fromOffset(42, 0),
			BackgroundTransparency = 1,
			Text = name or "Tab", Font = FONT, TextSize = 13,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		tab._btn, tab._stroke, tab._bar, tab._label, tab._icon, tab._iconProp = btn, stroke, bar, label, ic, prop
		tabs[#tabs + 1] = tab

		btn.MouseEnter:Connect(function() if activeTab ~= tab then tween(label, 0.12, { TextColor3 = THEME.text }) end end)
		btn.MouseLeave:Connect(function() if activeTab ~= tab then tween(label, 0.12, { TextColor3 = THEME.subtext }) end end)
		btn.MouseButton1Click:Connect(function() selectTab(tab, true) end)
		if #tabs == 1 then selectTab(tab, false) end
		return tab
	end

	window:SetStatus("Ready.")
	return window
end

-- every icon name you can use (built-in and added with AddIcon)
function Library:ListIcons()
	local names = {}
	for name in next, VECTOR_ICONS do names[#names + 1] = name end
	table.sort(names)
	return names
end

-- add or replace a vector icon, e.g. Library:AddIcon("star2", { { "c", 12, 12, 9 } })
function Library:AddIcon(name, shapes)
	VECTOR_ICONS[name] = shapes
end

function Library:SetIcons(t)
	for k, v in next, t do ICONS[k] = v end
end

-- Optional: Library:SetTheme({ accent = Color3.fromRGB(...), ... }) BEFORE creating the window.
function Library:SetTheme(t)
	for k, v in next, t do THEME[k] = v end
	openButton.BackgroundColor3 = THEME.openBg
	openStroke.Color = THEME.accentDim
end

pcall(function() getgenv().SyntaxCorpsUI = Library end)
return Library
