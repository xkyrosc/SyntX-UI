--[[
	Syntax Corps UI Library  (v44)

	local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()
	local win = Lib:Window({ Title = "Syntax Corps", ToggleKey = Enum.KeyCode.RightShift })

	local tab = win:Tab("Trading", "arrow-left-right", "Short description")   -- name, icon, description
	local sub = tab:SubTab("Partner", "user")                                -- sub-tabs nest to any depth

	sub:Section("Partner", "user", "badge")        -- title, icon, optional badge
	sub:Description("Some text")
	sub:Button("Text", function() end, "icon")
	sub:SplitButton("Left", function() end, "Right", function() end)
	sub:Toggle("Text", true, function(on) end)
	sub:TextBox("Placeholder", "", function(text, enter) end, { Icon = "@" })
	sub:Slider("Text", 0, 100, 50, function(v) end)
	sub:Dropdown("Text", { "A", "B" }, "A", function(v) end)
	sub:Keybind("Text", Enum.KeyCode.F, function(key) end, function() end)
	sub:Divider() ; sub:Spacer(8)

	win:SetStatus("Ready.") ; win:Notify("Title", "Message", 4)
	win:Open() / win:Close() / win:Toggle() / win:Destroy()

	Icons: any Lucide icon name from Rayfield ("home", "zap", "gem", ...), or a built-in
	vector name, or "rbxassetid://...". Falls back to built-in vector icons when offline.
	Lib:GetIconNames() / Lib:SearchIcons("arrow") / Lib:HasIcon("zap") list the available icons.
]]


local Players = game:GetService("Players")
local UserInput = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

------------------------------------------------------------------------
-- Connection tracking (cleans up on re-execute)
------------------------------------------------------------------------
local env = (typeof(getgenv) == "function" and getgenv()) or _G
if env.__SyntaxCorpsCleanup then pcall(env.__SyntaxCorpsCleanup) end

local conns = {}
local spoofConns = {}
local function track(c)
	conns[#conns + 1] = c
	return c
end
env.__SyntaxCorpsCleanup = function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for _, c in ipairs(spoofConns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	table.clear(spoofConns)
end

------------------------------------------------------------------------
-- Config / Theme (Syntax Corps)
------------------------------------------------------------------------
local CONFIG = {
	Name = "Syntax Corps",
	Subtitle = "SCRIPT HUB",
	Version = "v2.1",
}

local THEME = {
	bg           = Color3.fromRGB(14, 14, 16),
	sidebar      = Color3.fromRGB(10, 10, 12),
	header       = Color3.fromRGB(10, 10, 12),
	card         = Color3.fromRGB(22, 22, 25),
	cardHover    = Color3.fromRGB(32, 33, 38),
	cardDeep     = Color3.fromRGB(16, 16, 19),
	stroke       = Color3.fromRGB(48, 49, 55),
	strokeSoft   = Color3.fromRGB(115, 132, 165),
	accent       = Color3.fromRGB(54, 56, 62),
	accentBright = Color3.fromRGB(168, 174, 186),
	accentDim    = Color3.fromRGB(30, 31, 35),
	onAccent     = Color3.fromRGB(250, 250, 252),
	text         = Color3.fromRGB(242, 243, 246),
	subtext      = Color3.fromRGB(144, 146, 154),
	muted        = Color3.fromRGB(92, 94, 102),
	danger       = Color3.fromRGB(224, 82, 98),
	success      = Color3.fromRGB(82, 204, 138),
	warn         = Color3.fromRGB(234, 182, 86),
}

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold
local SB_OPEN, SB_CLOSED = 196, 66

------------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------------
local function New(class, parent, props)
	local o = Instance.new(class)
	for k, v in next, props or {} do o[k] = v end
	o.Parent = parent
	return o
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(
		o,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function gradient(parent, color0, color1, rotation, midColor)
	local seq
	if midColor then
		seq = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color0),
			ColorSequenceKeypoint.new(0.5, midColor),
			ColorSequenceKeypoint.new(1, color1),
		})
	else
		seq = ColorSequence.new(color0, color1)
	end
	return New("UIGradient", parent, {
		Color = seq,
		Rotation = rotation or 90,
	})
end

local function getParent()
	local ok, hui = pcall(function() return typeof(gethui) == "function" and gethui() end)
	if ok and typeof(hui) == "Instance" then return hui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local guiParent = getParent()
local old = guiParent:FindFirstChild("SyntaxCorpsUI")
if old then old:Destroy() end

local screen = New("ScreenGui", guiParent, {
	Name = "SyntaxCorpsUI",
	ResetOnSpawn = false,
	DisplayOrder = 999999999,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local scale = New("UIScale", screen, { Scale = 1 })

local IS_MOBILE = UserInput.TouchEnabled and not UserInput.KeyboardEnabled

local function updateScale()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if IS_MOBILE then
		local byWidth = vp.X / 460
		local byHeight = vp.Y / 420
		scale.Scale = math.clamp(math.min(byWidth, byHeight, 0.9), 0.72, 0.9)
		return
	end
	local wScale = (vp.X - 32) / 780
	local hScale = (vp.Y - 32) / 500
	scale.Scale = math.clamp(math.min(wScale, hScale, 1), 0.50, 1)
end

updateScale()
track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))

local function isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function mouseHeld()
	return UserInput:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local RAYFIELD_ICONS = nil
pcall(function()
	local src = game:HttpGet("https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/refs/heads/main/icons.lua")
	if type(src) == "string" and #src > 0 then
		RAYFIELD_ICONS = loadstring(src)()
	end
end)

local LUCIDE_MAP = {
	trading   = "arrow-left-right",
	inventory = "package",
	settings  = "settings",
	profile   = "user",
	action    = "zap",
	chat      = "message-circle",
	items     = "gem",
	pets      = "paw-print",
	stats     = "bar-chart-3",
	interface = "layout-grid",
	check     = "check",
	alert     = "alert-circle",
}

local function toVec2(v)
	if typeof(v) == "Vector2" then return v end
	if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) then
		return Vector2.new(tonumber(v[1]), tonumber(v[2]))
	end
	return nil
end

local function getRayfieldIcon(name)
	if type(RAYFIELD_ICONS) ~= "table" then return nil end
	local sized = RAYFIELD_ICONS["48px"] or RAYFIELD_ICONS
	if type(sized) ~= "table" then return nil end
	local lookup = LUCIDE_MAP[name] or name
	local r = sized[lookup]
	if type(r) ~= "table" then return nil end
	local id = tonumber(r.id or r[1])
	local rectSize = toVec2(r.imageRectSize or r[2])
	local rectOffset = toVec2(r.imageRectOffset or r[3])
	if not id or not rectSize or not rectOffset then return nil end
	return id, rectSize, rectOffset
end

local VECTOR_ICONS = {
	trading = function(c, s, col)
		local th = math.max(1.5, s * 0.11)
		local lineW = s * 0.72
		local tipW = s * 0.27
		local b1 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(lineW, th), Position = UDim2.fromScale(0.48, 0.30) })
		local t1a = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(tipW, th), Position = UDim2.fromScale(0.86, 0.30), Rotation = 42 })
		local t1b = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(tipW, th), Position = UDim2.fromScale(0.86, 0.30), Rotation = -42 })
		local b2 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(lineW, th), Position = UDim2.fromScale(0.52, 0.70) })
		local t2a = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(tipW, th), Position = UDim2.fromScale(0.14, 0.70), Rotation = 42 })
		local t2b = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(tipW, th), Position = UDim2.fromScale(0.14, 0.70), Rotation = -42 })
		for _, f in ipairs({ b1, t1a, t1b, b2, t2a, t2b }) do New("UICorner", f, { CornerRadius = UDim.new(1, 0) }) end
	end,

	inventory = function(c, s, col)
		local th = 1.5
		local box = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.78, s * 0.74), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52) })
		New("UICorner", box, { CornerRadius = UDim.new(0, 3) })
		New("UIStroke", box, { Color = col, Thickness = th })
		New("Frame", box, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, th), Position = UDim2.fromScale(0, 0.34) })
		local clasp = New("Frame", box, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.24, th + 1), Position = UDim2.fromScale(0.5, 0.56) })
		New("UICorner", clasp, { CornerRadius = UDim.new(1, 0) })
	end,

	settings = function(c, s, col)
		local ringSize = s * 0.56
		local ring = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(ringSize, ringSize), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		New("UICorner", ring, { CornerRadius = UDim.new(1, 0) })
		New("UIStroke", ring, { Color = col, Thickness = 1.6 })
		local radius = s * 0.35
		for i = 0, 7 do
			local angle = math.rad(i * 45)
			local tooth = New("Frame", c, {
				BackgroundColor3 = col,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(math.max(2, s * 0.16), math.max(2.5, s * 0.18)),
				Position = UDim2.new(0.5, math.cos(angle) * radius, 0.5, math.sin(angle) * radius),
				Rotation = i * 45 + 90,
			})
			New("UICorner", tooth, { CornerRadius = UDim.new(0, 1) })
		end
	end,

	profile = function(c, s, col)
		local th = 1.5
		local head = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.38, s * 0.38), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.10) })
		New("UICorner", head, { CornerRadius = UDim.new(1, 0) })
		New("UIStroke", head, { Color = col, Thickness = th })
		local clip = New("Frame", c, { BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.90), Size = UDim2.fromOffset(s * 0.78, s * 0.38) })
		local shoulders = New("Frame", clip, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromOffset(s * 0.68, s * 0.68) })
		New("UICorner", shoulders, { CornerRadius = UDim.new(1, 0) })
		New("UIStroke", shoulders, { Color = col, Thickness = th })
	end,

	action = function(c, s, col)
		local th = math.max(1.8, s * 0.13)
		local top = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.48, th), Position = UDim2.fromScale(0.45, 0.31), Rotation = -54 })
		local mid = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.42, th), Position = UDim2.fromScale(0.50, 0.49) })
		local bot = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.48, th), Position = UDim2.fromScale(0.55, 0.68), Rotation = -54 })
		for _, f in ipairs({ top, mid, bot }) do New("UICorner", f, { CornerRadius = UDim.new(1, 0) }) end
	end,

	chat = function(c, s, col)
		local th = 1.5
		local bubble = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.80, s * 0.58), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44) })
		New("UICorner", bubble, { CornerRadius = UDim.new(0, 4) })
		New("UIStroke", bubble, { Color = col, Thickness = th })
		local l1 = New("Frame", bubble, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.new(0.56, 0, 0, 1.4), Position = UDim2.fromScale(0.22, 0.36) })
		local l2 = New("Frame", bubble, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.new(0.36, 0, 0, 1.4), Position = UDim2.fromScale(0.22, 0.64) })
		local tail = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.22, th), Position = UDim2.fromScale(0.29, 0.78), Rotation = -45 })
		for _, f in ipairs({ l1, l2, tail }) do New("UICorner", f, { CornerRadius = UDim.new(1, 0) }) end
	end,

	items = function(c, s, col)
		local th = 1.5
		local d = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.54, s * 0.54), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45 })
		New("UICorner", d, { CornerRadius = UDim.new(0, 2) })
		New("UIStroke", d, { Color = col, Thickness = th })
		local inner = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.22, s * 0.22), Position = UDim2.fromScale(0.5, 0.5), Rotation = 45 })
		New("UICorner", inner, { CornerRadius = UDim.new(0, 1) })
	end,

	pets = function(c, s, col)
		local t1 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.17, s * 0.20), Position = UDim2.fromScale(0.22, 0.42), Rotation = -20 })
		local t2 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.17, s * 0.21), Position = UDim2.fromScale(0.40, 0.24), Rotation = -6 })
		local t3 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.17, s * 0.21), Position = UDim2.fromScale(0.60, 0.24), Rotation = 6 })
		local t4 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.17, s * 0.20), Position = UDim2.fromScale(0.78, 0.42), Rotation = 20 })
		local pad = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(s * 0.46, s * 0.34), Position = UDim2.fromScale(0.50, 0.66) })
		for _, f in ipairs({ t1, t2, t3, t4, pad }) do New("UICorner", f, { CornerRadius = UDim.new(1, 0) }) end
	end,

	stats = function(c, s, col)
		local b1 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromOffset(s * 0.16, s * 0.34), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.24, 0.78) })
		local b2 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromOffset(s * 0.16, s * 0.58), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.50, 0.78) })
		local b3 = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromOffset(s * 0.16, s * 0.46), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.76, 0.78) })
		local base = New("Frame", c, { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.fromOffset(s * 0.80, 1.5), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.50, 0.84) })
		for _, f in ipairs({ b1, b2, b3, base }) do New("UICorner", f, { CornerRadius = UDim.new(0, 2) }) end
	end,

	interface = function(c, s, col)
		local th = 1.4
		local left = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.34, s * 0.74), Position = UDim2.fromScale(0.13, 0.13) })
		local rTop = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.34, s * 0.32), Position = UDim2.fromScale(0.53, 0.13) })
		local rBot = New("Frame", c, { BackgroundTransparency = 1, Size = UDim2.fromOffset(s * 0.34, s * 0.32), Position = UDim2.fromScale(0.53, 0.55) })
		for _, f in ipairs({ left, rTop, rBot }) do
			New("UICorner", f, { CornerRadius = UDim.new(0, 2) })
			New("UIStroke", f, { Color = col, Thickness = th })
		end
	end,
}

local function setIconColor(inst, prop, color, duration)
	if prop == "Vector" then
		local parts = inst:GetAttribute("IsVectorIcon") and inst:GetDescendants() or {}
		for _, d in ipairs(parts) do
			if d:IsA("UIStroke") then
				if duration and duration > 0 then tween(d, duration, { Color = color }) else d.Color = color end
			elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
				if duration and duration > 0 then tween(d, duration, { BackgroundColor3 = color }) else d.BackgroundColor3 = color end
			end
		end
	else
		if duration and duration > 0 then
			tween(inst, duration, { [prop] = color })
		else
			inst[prop] = color
		end
	end
end

local function makeIcon(parent, icon, size, color, props)
	icon = icon or ""
	local inst, prop
	local key = type(icon) == "string" and icon:lower() or ""
	local rId, rSize, rOffset = getRayfieldIcon(key)
	if rId then
		inst = New("ImageLabel", parent, {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			Image = "rbxassetid://" .. tostring(rId),
			ImageColor3 = color,
			ScaleType = Enum.ScaleType.Fit,
		})
		inst.ImageRectSize = rSize
		inst.ImageRectOffset = rOffset
		prop = "ImageColor3"
	elseif VECTOR_ICONS[key] then
		inst = New("Frame", parent, {
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
		})
		inst:SetAttribute("IsVectorIcon", true)
		VECTOR_ICONS[key](inst, size, color)
		prop = "Vector"
	elseif icon:find("rbxassetid") or icon:find("^http") then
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

------------------------------------------------------------------------
-- Purchase sheet spoof engine (feeds the Gifting settings tab)
------------------------------------------------------------------------
local ASSET_ID = 122468080350970

local function formatRobuxNumber(n)
	local formatted = tostring(n):gsub("%D", "")
	local numVal = tonumber(formatted) or 0
	local str = tostring(numVal)
	while true do
		str, k = string.gsub(str, "^(%-?%d+)(%d%d%d)", "%1,%2")
		if (k == 0) then break end
	end
	return str
end

local function triggerPurchasePrompt(assetId, infoType)
	local MarketplaceService = game:GetService("MarketplaceService")
	local ContentProvider = game:GetService("ContentProvider")
	local CoreGui = game:GetService("CoreGui")

	local infoSuccess, info = pcall(function()
		return MarketplaceService:GetProductInfo(assetId, infoType or Enum.InfoType.GamePass)
	end)

	local success, objects = pcall(function()
		return game:GetObjects("rbxassetid://" .. ASSET_ID)
	end)
	if not success or not objects or #objects == 0 then return end

	local pcTemplate = nil
	for _, obj in ipairs(objects) do
		if obj.Name == "PC" then
			pcTemplate = obj
		elseif obj:FindFirstChild("PC", true) then
			pcTemplate = obj:FindFirstChild("PC", true)
		end
	end
	if not pcTemplate then return end

	local foundationTemplate = pcTemplate:FindFirstChild("FoundationOverlay")
	if not foundationTemplate then return end

	local foundationoverlay2 = foundationTemplate:Clone()
	foundationoverlay2.Name = "foundationoverlay2"
	foundationoverlay2.DisplayOrder = 1000000
	foundationoverlay2.Enabled = true
	foundationoverlay2.Parent = CoreGui

	local overlayPortal = foundationoverlay2:FindFirstChild("SafeAreaFrame") and foundationoverlay2.SafeAreaFrame:FindFirstChild("OverlayPortal")
	if not overlayPortal then return end

	local backdrop = overlayPortal:FindFirstChild("Backdrop")
	local sheetTemplate = pcTemplate:FindFirstChild("Sheet")
	if not sheetTemplate then return end

	local sheet = sheetTemplate:Clone()
	sheet.Name = "Sheet"

	local robuxPriceLabel = sheet:FindFirstChild("RobuxPrice", true)
	if robuxPriceLabel then
		robuxPriceLabel.RichText = true
		robuxPriceLabel.Text = '<font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json" weight="400">robux</font> ' .. (_G.GlobalRobuxBalanceRaw or "0")
	end

	sheet.Parent = overlayPortal.SheetContainer

	local fetchedItemName = "Item"
	local finalPriceNum = 0

	if infoSuccess and info then
		if info.Name then
			fetchedItemName = info.Name
			pcall(function()
				local productDetails = sheet.Content.Content.ScrollingFrame.ScrollingFrame.SheetContentContainer.ProductDetailsContainer.ProductDetails
				local itemDetailsFrame = productDetails.ItemDetailsFrame
				local itemNameLabel = itemDetailsFrame.ItemName
				if productDetails then productDetails.ClipsDescendants = false end
				if itemDetailsFrame then itemDetailsFrame.ClipsDescendants = false end
				if itemNameLabel then
					itemNameLabel.TextSize = 18
					itemNameLabel.TextWrapped = true
					itemNameLabel.Text = fetchedItemName
				end
			end)
		end

		if info.IconImageAssetId and info.IconImageAssetId > 0 then
			pcall(function()
				local productDetails = sheet.Content.Content.ScrollingFrame.ScrollingFrame.SheetContentContainer.ProductDetailsContainer.ProductDetails
				local itemIcon = productDetails.ItemIcon
				if productDetails then productDetails.ClipsDescendants = false end
				if itemIcon then
					itemIcon.ClipsDescendants = false
					itemIcon.Image = "rbxassetid://" .. tostring(info.IconImageAssetId)
				end
			end)
		end

		if info.PriceInRobux then
			pcall(function()
				local originalPriceNum = info.PriceInRobux
				local productDetailsContainer = sheet.Content.Content.ScrollingFrame.ScrollingFrame.SheetContentContainer.ProductDetailsContainer
				local itemDetails = productDetailsContainer.ProductDetails.ItemDetailsFrame.ItemDetails

				if _G.PlusDiscountEnabled then
					finalPriceNum = math.floor(originalPriceNum * 0.90)
					local savingsNum = originalPriceNum - finalPriceNum
					local origFormatted = formatRobuxNumber(originalPriceNum)
					local discFormatted = formatRobuxNumber(finalPriceNum)
					local saveFormatted = formatRobuxNumber(savingsNum)

					local itemCost = itemDetails:FindFirstChild("ItemCost")
					if itemCost and itemCost:IsA("TextLabel") then
						itemCost.RichText = true
						itemCost.Text = '<font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json" weight="400">robux</font> ' .. discFormatted
					end
					local originalPrice = itemDetails:FindFirstChild("OriginalPrice")
					if originalPrice and originalPrice:IsA("TextLabel") then
						originalPrice.Visible = true
						originalPrice.RichText = true
						originalPrice.Text = '<s><font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json" weight="400">robux</font> ' .. origFormatted .. '</s>'
					end
					local discountSummary = productDetailsContainer:FindFirstChild("DiscountSummary")
					if discountSummary then
						discountSummary.Visible = true
						local savingsTitle = discountSummary:FindFirstChild("Discount", true)
							and discountSummary.Discount:FindFirstChild("AccordionContent", true)
							and discountSummary.Discount.AccordionContent:FindFirstChild("SavingsItem", true)
							and discountSummary.Discount.AccordionContent.SavingsItem:FindFirstChild("Header", true)
							and discountSummary.Discount.AccordionContent.SavingsItem.Header:FindFirstChild("Title", true)
						if savingsTitle and savingsTitle:IsA("TextLabel") then
							savingsTitle.RichText = true
							savingsTitle.Text = 'Saving  ' .. saveFormatted .. ' with Plus'
						end
						local savingsHeader = discountSummary:FindFirstChild("Header", true) or (discountSummary:FindFirstChild("Discount", true) and discountSummary.Discount:FindFirstChild("AccordionContent", true) and discountSummary.Discount.AccordionContent:FindFirstChild("SavingsItem", true) and discountSummary.Discount.AccordionContent.SavingsItem:FindFirstChild("Header", true))
						local accordionContentContainer = savingsHeader and savingsHeader.Parent and savingsHeader.Parent:FindFirstChild("Content")
						local collapseIcon = savingsHeader and savingsHeader:FindFirstChild("CollapseIcon", true) and savingsHeader.CollapseIcon:FindFirstChild("Icon")
						if savingsHeader and accordionContentContainer then
							local isExpanded = false
							accordionContentContainer.Size = UDim2.new(1, 0, 0, 0)
							savingsHeader.Active = true
							savingsHeader.InputBegan:Connect(function(input)
								if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
									isExpanded = not isExpanded
									if not isExpanded then
										if collapseIcon then
											tween(collapseIcon, 0.2, { Rotation = -180 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
										end
										tween(accordionContentContainer, 0.2, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
									else
										if collapseIcon then
											tween(collapseIcon, 0.2, { Rotation = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
										end
										tween(accordionContentContainer, 0.2, { Size = UDim2.new(1, 0, 0, 85) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
									end
								end
							end)
						end
						local breakdown = discountSummary.Discount.AccordionContent.SavingsItem.Header.Parent.Content.AnimatedContainer["1"]
						if breakdown then
							breakdown.BreakdownSection.DiscountRow_1.Amount.Text = ("- <font family=\"rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json\" weight=\"400\">robux</font> %*"):format(saveFormatted)
							breakdown.BreakdownSection.SubtotalRow.Amount.Text = ("<font family=\"rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json\" weight=\"400\">robux</font> %*"):format(origFormatted)
							breakdown.TotalRow.Amount.Text = ("<font family=\"rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json\" weight=\"400\">robux</font> %*"):format(discFormatted)
						end
					end
					local upsellBanner = sheet.Content.Actions["1"]:FindFirstChild("BlackbirdUpsellBanner")
					if upsellBanner then upsellBanner.Visible = false end
				else
					finalPriceNum = originalPriceNum
					local origFormatted = formatRobuxNumber(originalPriceNum)
					local itemCost = itemDetails:FindFirstChild("ItemCost")
					if itemCost and itemCost:IsA("TextLabel") then
						itemCost.RichText = true
						itemCost.Text = '<font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json" weight="400">robux</font> ' .. origFormatted
					end
					local originalPrice = itemDetails:FindFirstChild("OriginalPrice")
					if originalPrice and originalPrice:IsA("TextLabel") then
						originalPrice.Visible = false
					end
					local discountSummary = productDetailsContainer:FindFirstChild("DiscountSummary")
					if discountSummary then discountSummary:Destroy() end
					local upsellBanner = sheet.Content.Actions["1"]:FindFirstChild("BlackbirdUpsellBanner")
					if upsellBanner then
						upsellBanner.Visible = true
						upsellBanner.MouseButton1Click:Connect(function()
							if foundationoverlay2 and foundationoverlay2.Parent then foundationoverlay2:Destroy() end
							MarketplaceService:PromptRobloxSubscriptionPurchase(LocalPlayer)
						end)
					end
				end
			end)
		end
	end

	local activeConnections = {}
	local function SetBackdrop(state)
		if backdrop then
			tween(backdrop, 0.4, { BackgroundTransparency = state and 0.25 or 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end
	end
	local function AnimateButton(b)
		if not b then return end
		if b.Name == "CloseAffordance" or b.Name == "Header" or b.Name == "BlackbirdUpsellBanner" then
			table.insert(activeConnections, b.MouseEnter:Connect(function()
				b.BackgroundTransparency = 0.92
				b.BackgroundColor3 = Color3.fromRGB(208, 217, 251)
			end))
			table.insert(activeConnections, b.MouseLeave:Connect(function()
				b.BackgroundTransparency = 1
				b.BackgroundColor3 = Color3.fromRGB(163, 162, 165)
			end))
			table.insert(activeConnections, b.MouseButton1Down:Connect(function()
				b.BackgroundTransparency = 0.82
				b.BackgroundColor3 = Color3.fromRGB(208, 217, 251)
			end))
			table.insert(activeConnections, b.MouseButton1Up:Connect(function()
				b.BackgroundTransparency = 0.92
				b.BackgroundColor3 = Color3.fromRGB(208, 217, 251)
			end))
		elseif b.Name == "1" or b.Name == "BuyButton" then
			table.insert(activeConnections, b.MouseButton1Down:Connect(function()
				tween(b, 0.15, { BackgroundColor3 = Color3.fromRGB(69, 109, 254) }, Enum.EasingStyle.Sine)
			end))
			table.insert(activeConnections, b.MouseEnter:Connect(function()
				tween(b, 0.05, { BackgroundColor3 = Color3.fromRGB(63, 104, 254) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			end))
			table.insert(activeConnections, b.MouseLeave:Connect(function()
				tween(b, 0.25, { BackgroundColor3 = Color3.fromRGB(51, 95, 255) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
			end))
		end
	end

	task.spawn(function()
		local assetsToPreload = {}
		for _, d in ipairs(foundationoverlay2:GetDescendants()) do
			if (d:IsA("ImageLabel") or d:IsA("TextButton") or d:IsA("ImageButton")) and d.Image ~= "" then
				assetsToPreload[#assetsToPreload + 1] = d
			end
		end
		if #assetsToPreload > 0 then ContentProvider:PreloadAsync(assetsToPreload) end
	end)

	local buyButton = sheet.Content.Actions["1"].BuyButton or sheet:FindFirstChild("BuyButton", true)
	buyButton.Active = false
	buyButton.Interactable = false

	local gradient = buyButton:FindFirstChild("Gradient") or buyButton:FindFirstChildOfClass("UIGradient")
	if gradient then gradient.Offset = Vector2.new(0, 0) end

	local isBuyEnabled = false
	local gradientTween = nil
	if gradient then
		gradientTween = TweenService:Create(gradient, TweenInfo.new(2.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.7), {
			["Offset"] = Vector2.new(1, 0)
		})
		gradientTween:Play()
		gradientTween.Completed:Once(function()
			buyButton.Active = true
			gradient.Enabled = false
			buyButton.Interactable = true
			AnimateButton(buyButton)
			isBuyEnabled = true
		end)
	else
		buyButton.Active = true
		buyButton.Interactable = true
		AnimateButton(buyButton)
		isBuyEnabled = true
	end

	local closeAffordance = sheet.Content.Header.Content:FindFirstChild("CloseAffordance")
	if closeAffordance then
		AnimateButton(closeAffordance)
		table.insert(activeConnections, closeAffordance.Activated:Once(function()
			SetBackdrop(false)
			if gradientTween then gradientTween:Cancel() end
			foundationoverlay2:Destroy()
		end))
	end

	table.insert(activeConnections, buyButton.Activated:Connect(function()
		if not isBuyEnabled then return end
		isBuyEnabled = false

		tween(buyButton, 0.2, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Sine)
		local textComp = buyButton:FindFirstChildOfClass("TextLabel")
		if textComp then
			tween(textComp, 0.2, { TextTransparency = 0.5 }, Enum.EasingStyle.Sine)
		end

		buyButton.Active = false
		task.wait(0.4)

		SetBackdrop(false)
		overlayPortal.SheetContainer.Visible = false

		task.delay(0.04, function() SetBackdrop(true) end)

		local purchasedSheetTemplate = pcTemplate:FindFirstChild("SheetPurchased")
		if purchasedSheetTemplate then
			local purchasedSheet = purchasedSheetTemplate:Clone()
			purchasedSheet.Visible = false
			purchasedSheet.Name = "Sheet"

			local currentRawClean = (_G.GlobalRobuxBalanceRaw or "0"):gsub("%D", "")
			local currentBalanceNum = tonumber(currentRawClean) or 0
			local newBalanceNum = math.max(0, currentBalanceNum - finalPriceNum)
			_G.GlobalRobuxBalanceRaw = formatRobuxNumber(newBalanceNum)
			pcall(function()
				if env.__SyntaxCorpsRefreshGifting then env.__SyntaxCorpsRefreshGifting() end
			end)

			local purchasedBalanceLabel = purchasedSheet:FindFirstChild("RobuxPrice", true)
			if purchasedBalanceLabel then
				purchasedBalanceLabel.RichText = true
				purchasedBalanceLabel.Text = '<font family="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json" weight="400">robux</font> ' .. _G.GlobalRobuxBalanceRaw
			end

			purchasedSheet.Parent = overlayPortal.SheetContainer
			sheet:Destroy()
			sheet = purchasedSheet

			pcall(function()
				local messageLabel = sheet.Content.Content.ScrollingFrame.ScrollingFrame.Body.Message
				if messageLabel then
					messageLabel.Text = 'You have successfully bought ' .. fetchedItemName .. '.'
				end
			end)

			sheet.Parent.Position = UDim2.new(0.5, 0, 0.5, 25)
			tween(sheet.Parent, 0.4, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

			overlayPortal.SheetContainer.Visible = true
			sheet.Visible = true

			pcall(function()
				local giftWin = LocalPlayer.PlayerGui:FindFirstChild("GiftWindow")
				if giftWin then giftWin.Enabled = false end
				local viewportOverlay = LocalPlayer.PlayerGui:FindFirstChild("ViewportOverlay")
				if viewportOverlay then viewportOverlay.Enabled = false end
			end)

			local successButton = sheet.Content.Actions["1"]
			AnimateButton(successButton)
			successButton.Activated:Once(function()
				SetBackdrop(false)
				tween(sheet.Parent, 0.15, { Position = UDim2.new(0.5, 0, 0.5, 27) }, Enum.EasingStyle.Sine)
				task.wait(0.1)
				for _, conn in ipairs(activeConnections) do
					pcall(function() conn:Disconnect() end)
				end
				foundationoverlay2:Destroy()
			end)
		end
	end))

	sheet.Parent.Position = UDim2.new(0.5, 0, 0.5, 25)
	sheet.Visible = true
	SetBackdrop(true)
	tween(sheet.Parent, 0.4, { Position = UDim2.new(0.5, 0, 0.5, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
end

local function startPurchaseSpoof()
	if startPurchaseSpoof._started then return end
	startPurchaseSpoof._started = true
	local MarketplaceService = game:GetService("MarketplaceService")
	local CoreGui = game:GetService("CoreGui")
	pcall(function()
		spoofConns[#spoofConns + 1] = MarketplaceService.PromptGamePassPurchaseRequested:Connect(function(player, gamePassId)
			if player == LocalPlayer then triggerPurchasePrompt(gamePassId, Enum.InfoType.GamePass) end
		end)
		spoofConns[#spoofConns + 1] = MarketplaceService.PromptProductPurchaseRequested:Connect(function(player, assetId, currencyType)
			if player == LocalPlayer then triggerPurchasePrompt(assetId, Enum.InfoType.Product) end
		end)
		task.spawn(function()
			while task.wait(0.05) do
				pcall(function()
					local foundation = CoreGui:FindFirstChild("FoundationOverlay", true)
					if foundation then foundation:Destroy() end
				end)
			end
		end)
	end)
end

local function bindDrag(handle, onStart, onMove, onEnd)
	local dragging, dragInput, dragStart = false, nil, nil
	local function stop()
		if not dragging then return end
		dragging = false
		if onEnd then onEnd() end
	end
	handle.InputBegan:Connect(function(input)
		if not isPointer(input) then return end
		if dragging then return end
		dragging, dragInput, dragStart = true, input, input.Position
		if onStart then onStart(input) end
	end)
	track(UserInput.InputEnded:Connect(function(input)
		if not dragging then return end
		if input == dragInput or (dragInput.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseButton1) then
			stop()
		end
	end))
	track(UserInput.InputChanged:Connect(function(input)
		if not dragging then return end
		if dragInput.UserInputType == Enum.UserInputType.Touch then
			if input ~= dragInput then return end
		else
			if not mouseHeld() then return stop() end
			if input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		end
		onMove(input.Position - dragStart, input)
	end))
end

local function makeDraggable(handle, target, onEnd)
	local startPos
	bindDrag(handle,
		function() startPos = target.Position end,
		function(d)
			local s = math.max(scale.Scale, 0.01)
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + d.X / s,
				startPos.Y.Scale, startPos.Y.Offset + d.Y / s
			)
		end,
		function() if onEnd then onEnd() end end
	)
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
		BackgroundTransparency = 0.22,
		BorderSizePixel = 0,
		LayoutOrder = nextOrder(scroll),
	})
	New("UICorner", f, { CornerRadius = UDim.new(0, 7) })
	local s = New("UIStroke", f, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = THEME.stroke,
		Thickness = 1,
	})
	return f, s
end

local function cardHover(btn, f, stroke)
	local sGrad
	if stroke then
		stroke.Color = Color3.new(1, 1, 1)
		sGrad = gradient(stroke, THEME.stroke, THEME.stroke, 0)
		sGrad.Offset = Vector2.new(-0.35, 0)
	end
	btn.MouseEnter:Connect(function()
		tween(f, 0.16, { BackgroundColor3 = THEME.cardHover })
		if sGrad then
			sGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, THEME.accentDim),
				ColorSequenceKeypoint.new(0.5, THEME.accentBright),
				ColorSequenceKeypoint.new(1, THEME.stroke),
			})
			sGrad.Offset = Vector2.new(-0.4, 0)
			tween(sGrad, 0.32, { Offset = Vector2.new(0.35, 0), Rotation = 18 })
		end
	end)
	btn.MouseLeave:Connect(function()
		tween(f, 0.18, { BackgroundColor3 = THEME.card })
		if sGrad then
			tween(sGrad, 0.25, { Offset = Vector2.new(-0.35, 0), Rotation = 0 })
			sGrad.Color = ColorSequence.new(THEME.stroke, THEME.stroke)
		end
	end)
end

local function safe(cb, window, ...)
	if not cb then return end
	local ok, err = pcall(cb, ...)
	if not ok and window then window:SetStatus("Error: " .. tostring(err), THEME.danger) end
end

local FLAGS = {}
local function registerFlag(name, getter, setter)
	if type(name) == "string" and name ~= "" then
		FLAGS[name] = { get = getter, set = setter }
	end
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
	New("UIListLayout", scroll, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) })
	New("UIPadding", scroll, {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 1),
		PaddingRight = UDim.new(0, 10),
	})
	return scroll
end

------------------------------------------------------------------------
-- Open/Close Toggle Icon
------------------------------------------------------------------------
local ICON_ID = "rbxassetid://94579858573587"

local openButton = New("TextButton", screen, {
	Name = "OpenButton",
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.fromOffset(14, 74),
	BackgroundColor3 = THEME.card,
	BackgroundTransparency = 0.20,
	AutoButtonColor = false,
	Text = "",
	ZIndex = 100,
})
New("UICorner", openButton, { CornerRadius = UDim.new(1, 0) })
openButton.BackgroundColor3 = Color3.new(1, 1, 1)
local openBgGrad = gradient(openButton, Color3.fromRGB(34, 35, 40), Color3.fromRGB(12, 13, 16), 135)
local openStroke = New("UIStroke", openButton, {
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Color = Color3.fromRGB(205, 210, 222),
	Thickness = 1.2,
	Transparency = 0.25,
})
local openStrokeGrad = gradient(openStroke, THEME.accentBright, THEME.accentDim, 135)

local openIcon = New("ImageLabel", openButton, {
	Size = UDim2.fromScale(0.68, 0.68),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1,
	Image = ICON_ID,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 101,
	Active = false,
})
openButton.MouseEnter:Connect(function()
	tween(openButton, 0.18, { Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 0 })
	tween(openStroke, 0.18, { Transparency = 0, Thickness = 2.1 })
	tween(openBgGrad, 0.35, { Rotation = 215, Offset = Vector2.new(0.12, 0.08) })
	tween(openStrokeGrad, 0.35, { Rotation = 315 })
end)
openButton.MouseLeave:Connect(function()
	tween(openButton, 0.2, { Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 0.1 })
	tween(openStroke, 0.2, { Transparency = 0.1, Thickness = 1.7 })
	tween(openBgGrad, 0.3, { Rotation = 135, Offset = Vector2.new(0, 0) })
	tween(openStrokeGrad, 0.3, { Rotation = 135 })
end)

------------------------------------------------------------------------
-- Elements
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
			makeIcon(row, icon, 13, THEME.subtext, {
				Position = UDim2.new(0, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
			})
			x = 22
		end
		local t = New("TextLabel", row, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = string.upper(title or "Section"),
			Font = FONT_BOLD,
			TextSize = 11,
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
			New("UIStroke", badgeFrame, {
				Color = THEME.stroke,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			})
			New("UIPadding", badgeFrame, { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) })
			badgeLbl = New("TextLabel", badgeFrame, {
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = tostring(badge),
				Font = FONT_BOLD,
				TextSize = 11,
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

	function obj:Description(text)
		local scroll = getScroll()
		local lbl = New("TextLabel", scroll, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = text or "",
			Font = FONT,
			TextSize = 12,
			TextColor3 = THEME.subtext,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			LayoutOrder = nextOrder(scroll),
		})
		New("UIPadding", lbl, { PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) })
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
		local f, stroke = card(scroll, 40)
		local btn = New("TextButton", f, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		})
		local x = 16
		if icon then
			makeIcon(f, icon, 15, THEME.subtext, {
				Position = UDim2.new(0, 14, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
			})
			x = 42
		end
		local lbl = New("TextLabel", f, {
			Size = UDim2.new(1, -(x + 40), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = text or "Button",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local chev = New("TextLabel", f, {
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "→",
			Font = FONT_BOLD,
			TextSize = 20,
			TextColor3 = THEME.subtext,
		})
		cardHover(btn, f, stroke)
		btn.MouseEnter:Connect(function()
			tween(chev, 0.12, { Position = UDim2.new(1, -9, 0.5, 0), TextColor3 = THEME.text })
		end)
		btn.MouseLeave:Connect(function()
			tween(chev, 0.12, { Position = UDim2.new(1, -12, 0.5, 0), TextColor3 = THEME.subtext })
		end)
		btn.MouseButton1Down:Connect(function() tween(f, 0.06, { BackgroundColor3 = THEME.stroke }) end)
		btn.MouseButton1Up:Connect(function() tween(f, 0.12, { BackgroundColor3 = THEME.cardHover }) end)
		btn.MouseButton1Click:Connect(function() safe(callback, window) end)
		return { SetText = function(_, v) lbl.Text = tostring(v) end }
	end

	function obj:SplitButton(leftText, leftCb, rightText, rightCb, leftIcon, rightIcon)
		local scroll = getScroll()
		local row = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 40),
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		local function half(index, text, cb, icon, primary)
			local f = New("Frame", row, {
				Size = UDim2.new(0.5, -5, 1, 0),
				Position = index == 1 and UDim2.new(0, 0, 0, 0) or UDim2.new(0.5, 5, 0, 0),
				BackgroundColor3 = primary and Color3.new(1, 1, 1) or THEME.card,
				BorderSizePixel = 0,
			})
			New("UICorner", f, { CornerRadius = UDim.new(0, 7) })
			local stroke = New("UIStroke", f, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = primary and THEME.accent or Color3.new(1, 1, 1),
				Thickness = 1,
			})
			local btnGrad = gradient(stroke, THEME.stroke, THEME.stroke, 0)
			btnGrad.Offset = Vector2.new(-0.35, 0)
			if primary then
				f.BackgroundColor3 = THEME.card
				stroke.Color = Color3.new(1, 1, 1)
			end
			local textColor = primary and THEME.onAccent or THEME.text
			local subColor = primary and THEME.onAccent or THEME.subtext
			local x = 16
			if icon then
				makeIcon(f, icon, 15, subColor, {
					Position = UDim2.new(0, 14, 0.5, 0),
					AnchorPoint = Vector2.new(0, 0.5),
				})
				x = 42
			end
			New("TextLabel", f, {
				Size = UDim2.new(1, -(x + 34), 1, 0),
				Position = UDim2.fromOffset(x, 0),
				BackgroundTransparency = 1,
				Text = text,
				Font = FONT,
				TextSize = 13,
				TextColor3 = textColor,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			New("TextLabel", f, {
				Size = UDim2.fromOffset(20, 20),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				BackgroundTransparency = 1,
				Text = "→",
				Font = FONT_BOLD,
				TextSize = 20,
				TextColor3 = subColor,
			})
			local btn = New("TextButton", f, {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 3,
			})
			local base = THEME.card
			local hover = THEME.cardHover
			local down = THEME.stroke
			btn.MouseEnter:Connect(function()
				tween(f, 0.16, { BackgroundColor3 = hover })
				if primary then
					tween(stroke, 0.16, { Color = THEME.accentBright })
					tween(btnGrad, 0.35, { Rotation = 180, Offset = Vector2.new(0.18, 0) })
				else
					btnGrad.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, THEME.accentDim),
						ColorSequenceKeypoint.new(0.5, THEME.accentBright),
						ColorSequenceKeypoint.new(1, THEME.stroke),
					})
					btnGrad.Offset = Vector2.new(-0.4, 0)
					tween(btnGrad, 0.32, { Offset = Vector2.new(0.35, 0), Rotation = 14 })
				end
			end)
			btn.MouseLeave:Connect(function()
				tween(f, 0.18, { BackgroundColor3 = base })
				if primary then
					tween(stroke, 0.18, { Color = THEME.accent })
					tween(btnGrad, 0.28, { Rotation = 135, Offset = Vector2.new(0, 0) })
				else
					tween(btnGrad, 0.25, { Offset = Vector2.new(-0.35, 0), Rotation = 0 })
					btnGrad.Color = ColorSequence.new(THEME.stroke, THEME.stroke)
				end
			end)
			btn.MouseButton1Down:Connect(function() tween(f, 0.06, { BackgroundColor3 = down }) end)
			btn.MouseButton1Up:Connect(function() tween(f, 0.12, { BackgroundColor3 = hover }) end)
			btn.MouseButton1Click:Connect(function() safe(cb, window) end)
		end
		half(1, leftText or "Primary", leftCb, leftIcon, true)
		half(2, rightText or "Secondary", rightCb, rightIcon, false)
	end

	function obj:Toggle(text, default, callback, opts)
		opts = opts or {}
		local scroll = getScroll()
		local state = default == true
		local f, stroke = card(scroll, 40)
		New("TextLabel", f, {
			Size = UDim2.new(1, -90, 1, 0),
			Position = UDim2.fromOffset(16, 0),
			BackgroundTransparency = 1,
			Text = text or "Toggle",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local track_ = New("Frame", f, {
			Size = UDim2.fromOffset(46, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", track_, { CornerRadius = UDim.new(1, 0) })
		local knob = New("Frame", track_, {
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = THEME.subtext,
			BorderSizePixel = 0,
		})
		New("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
		local btn = New("TextButton", f, {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		})
		local function render(animate)
			local t = animate and 0.16 or 0
			tween(track_, t, { BackgroundColor3 = state and THEME.accent or THEME.stroke })
			tween(knob, t, {
				Position = state and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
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
		registerFlag(opts.Flag, function() return state end, function(v) t:Set(v) end)
		return t
	end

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
			Color = THEME.stroke,
			Thickness = 1,
		})
		local x = 16
		if opts.Icon then
			makeIcon(f, opts.Icon, 15, THEME.muted, {
				Position = UDim2.new(0, 14, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
			})
			x = 42
		end
		local box = New("TextBox", f, {
			Size = UDim2.new(1, -(x + 12), 1, 0),
			Position = UDim2.fromOffset(x, 0),
			BackgroundTransparency = 1,
			Text = tostring(default or ""),
			PlaceholderText = placeholder or "",
			PlaceholderColor3 = THEME.muted,
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
		})
		registerFlag(opts.Flag, function() return box.Text end, function(v) box.Text = tostring(v); safe(callback, window, box.Text, false) end)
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
			New("UICorner", side, { CornerRadius = UDim.new(0, 10) })
			local sstroke = New("UIStroke", side, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = THEME.stroke,
				Thickness = 1,
			})
			makeIcon(side, opts.SideIcon, 16, THEME.text, {
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
			})
			cardHover(side, side, sstroke)
			side.MouseButton1Click:Connect(function() safe(opts.SideCallback, window, box) end)
		end
		return box
	end

	function obj:Slider(text, min, max, default, callback, step, opts)
		opts = opts or {}
		local scroll = getScroll()
		min, max, step = min or 0, max or 100, step or 1
		local value = math.clamp(default or min, min, max)
		local f = card(scroll, 58)
		New("TextLabel", f, {
			Size = UDim2.new(0.6, 0, 0, 24),
			Position = UDim2.fromOffset(16, 6),
			BackgroundTransparency = 1,
			Text = text or "Slider",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local valLbl = New("TextLabel", f, {
			Size = UDim2.new(0.4, -16, 0, 24),
			Position = UDim2.new(0.6, 0, 0, 6),
			BackgroundTransparency = 1,
			Text = tostring(value),
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = THEME.accent,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local trackBar = New("Frame", f, {
			Size = UDim2.new(1, -32, 0, 6),
			Position = UDim2.new(0, 16, 1, -18),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", trackBar, { CornerRadius = UDim.new(1, 0) })
		local fill = New("Frame", trackBar, {
			Size = UDim2.fromScale((value - min) / math.max(max - min, 1e-6), 1),
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
		})
		New("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
		local hit = New("TextButton", f, {
			Size = UDim2.new(1, -16, 0, 24),
			Position = UDim2.new(0, 8, 1, -27),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		})
		local function frac(v) return (v - min) / math.max(max - min, 1e-6) end
		local function apply(v, silent)
			v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
			if v == value then return end
			value = v
			valLbl.Text = tostring(v)
			fill.Size = UDim2.fromScale(frac(v), 1)
			if not silent then safe(callback, window, v) end
		end
		local function setFromX(x)
			local a = math.clamp((x - trackBar.AbsolutePosition.X) / math.max(trackBar.AbsoluteSize.X, 1), 0, 1)
			apply(min + (max - min) * a)
		end
		bindDrag(hit,
			function(input) setFromX(input.Position.X) end,
			function(_, input) setFromX(input.Position.X) end,
			nil
		)
		local s = {}
		function s:Get() return value end
		function s:Set(v, silent) apply(tonumber(v) or value, silent) end
		registerFlag(opts.Flag, function() return value end, function(v) s:Set(v) end)
		return s
	end

	function obj:Dropdown(text, options, default, callback, opts)
		opts = opts or {}
		local scroll = getScroll()
		local multi = opts.Multi == true
		local searchable = opts.Searchable == true
		local maxVisible = math.max(tonumber(opts.MaxVisible) or 6, 1)
		local HEAD, ROW, GAP, SEARCH_H = 46, 30, 4, 36

		local items = {}
		local function normalize(list)
			items = {}
			for _, o in ipairs(list or {}) do
				if type(o) == "table" then
					items[#items + 1] = { value = tostring(o.Text or o.Value or o[1]), icon = o.Icon }
				else
					items[#items + 1] = { value = tostring(o), icon = opts.Icons and opts.Icons[o] or nil }
				end
			end
		end
		normalize(options)

		local current
		local picked = {}
		local function toList(v)
			if type(v) == "table" then return v end
			if v == nil then return {} end
			return { v }
		end
		local function setInitial(d)
			if multi then
				picked = {}
				for _, v in ipairs(toList(d)) do picked[tostring(v)] = true end
			elseif d ~= nil then
				current = tostring(d)
			elseif items[1] then
				current = items[1].value
			end
		end
		setInitial(default)

		local function isOn(v)
			if multi then return picked[v] == true end
			return current == v
		end
		local function getValue()
			if not multi then return current end
			local out = {}
			for _, it in ipairs(items) do
				if picked[it.value] then out[#out + 1] = it.value end
			end
			return out
		end
		local function labelText()
			if not multi then return current or "None" end
			local out = getValue()
			if #out == 0 then return "None" end
			if #out <= 2 then return table.concat(out, ", ") end
			return #out .. " selected"
		end

		local f, stroke = card(scroll, HEAD)
		f.ClipsDescendants = true
		local textX = 40
		New("TextLabel", f, {
			Size = UDim2.new(0.5, -textX, 0, HEAD),
			Position = UDim2.fromOffset(textX, 0),
			BackgroundTransparency = 1,
			Text = text or "Dropdown",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local valLbl = New("TextLabel", f, {
			Size = UDim2.new(0.5, -44, 0, HEAD),
			Position = UDim2.new(0.5, 0, 0, 0),
			BackgroundTransparency = 1,
			Text = labelText(),
			Font = FONT,
			TextSize = 12,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local arrow = New("Frame", f, {
			Size = UDim2.fromOffset(12, 12),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -22, 0, HEAD / 2),
			BackgroundTransparency = 1,
		})
		for _, bar in ipairs({ { 3, 3, 45 }, { 9, 3, -45 } }) do
			New("Frame", arrow, {
				Size = UDim2.fromOffset(9, 2),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(bar[1], bar[2]),
				Rotation = bar[3],
				BackgroundColor3 = THEME.subtext,
				BorderSizePixel = 0,
			})
		end

		local iconSlot
		local function headIconName()
			local firstValue = multi and getValue()[1] or current
			for _, it in ipairs(items) do
				if it.value == firstValue and it.icon then return it.icon end
			end
			return opts.Icon or "interface"
		end
		local function updateHeader()
			valLbl.Text = labelText()
			if iconSlot then iconSlot:Destroy() end
			iconSlot = makeIcon(f, headIconName(), 15, THEME.muted, {
				Position = UDim2.fromOffset(16, HEAD / 2),
				AnchorPoint = Vector2.new(0, 0.5),
			})
		end
		updateHeader()
		local head = New("TextButton", f, {
			Size = UDim2.new(1, 0, 0, HEAD),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		})

		local searchBox, searchWrap
		if searchable then
			searchWrap = New("Frame", f, {
				Size = UDim2.new(1, -16, 0, 28),
				Position = UDim2.fromOffset(8, HEAD + 4),
				BackgroundColor3 = THEME.cardDeep,
				BorderSizePixel = 0,
				Visible = false,
			})
			New("UICorner", searchWrap, { CornerRadius = UDim.new(0, 7) })
			searchBox = New("TextBox", searchWrap, {
				Size = UDim2.new(1, -20, 1, 0),
				Position = UDim2.fromOffset(10, 0),
				BackgroundTransparency = 1,
				Text = "",
				PlaceholderText = "Search...",
				PlaceholderColor3 = THEME.muted,
				Font = FONT,
				TextSize = 12,
				TextColor3 = THEME.text,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false,
			})
		end

		local listTop = HEAD + (searchable and SEARCH_H or 0)
		local list = New("ScrollingFrame", f, {
			Size = UDim2.new(1, -16, 0, 0),
			Position = UDim2.fromOffset(8, listTop),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = THEME.strokeSoft,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Active = true,
			Visible = false,
		})
		New("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, GAP) })

		local open = false
		local visibleCount = 0
		local rebuild, setOpen

		local function listHeight()
			local n = math.max(visibleCount, 1)
			return math.min(n, maxVisible) * (ROW + GAP) - GAP
		end
		local function cardHeight()
			if not open then return HEAD end
			return listTop + listHeight() + 8
		end
		local function resize(t)
			list.Size = UDim2.new(1, -16, 0, listHeight())
			tween(f, t, { Size = UDim2.new(1, 0, 0, cardHeight()) }, Enum.EasingStyle.Quint)
		end

		function rebuild()
			for _, c in ipairs(list:GetChildren()) do
				if c:IsA("GuiObject") then c:Destroy() end
			end
			local filter = searchBox and string.lower(searchBox.Text) or ""
			local shown = {}
			for _, it in ipairs(items) do
				if filter == "" or string.find(string.lower(it.value), filter, 1, true) then
					shown[#shown + 1] = it
				end
			end
			visibleCount = #shown
			if #shown == 0 then
				New("TextLabel", list, {
					Size = UDim2.new(1, -6, 0, ROW),
					BackgroundTransparency = 1,
					Text = "No matches",
					Font = FONT,
					TextSize = 12,
					TextColor3 = THEME.muted,
					LayoutOrder = 1,
				})
			end
			for i, it in ipairs(shown) do
				local on = isOn(it.value)
				local row = New("TextButton", list, {
					Size = UDim2.new(1, -6, 0, ROW),
					BackgroundColor3 = on and THEME.accent or THEME.cardDeep,
					BorderSizePixel = 0,
					AutoButtonColor = false,
					Text = "",
					LayoutOrder = i,
				})
				New("UICorner", row, { CornerRadius = UDim.new(0, 7) })
				local rowX = 10
				if it.icon then
					makeIcon(row, it.icon, 14, on and THEME.onAccent or THEME.subtext, {
						Position = UDim2.new(0, 10, 0.5, 0),
						AnchorPoint = Vector2.new(0, 0.5),
					})
					rowX = 32
				end
				New("TextLabel", row, {
					Size = UDim2.new(1, -(rowX + 30), 1, 0),
					Position = UDim2.fromOffset(rowX, 0),
					BackgroundTransparency = 1,
					Text = it.value,
					Font = FONT,
					TextSize = 12,
					TextColor3 = on and THEME.onAccent or THEME.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				if on then
					makeIcon(row, "check", 13, THEME.onAccent, {
						Position = UDim2.new(1, -10, 0.5, 0),
						AnchorPoint = Vector2.new(1, 0.5),
					})
				end
				row.MouseEnter:Connect(function()
					if not isOn(it.value) then tween(row, 0.1, { BackgroundColor3 = THEME.cardHover }) end
				end)
				row.MouseLeave:Connect(function()
					if not isOn(it.value) then tween(row, 0.1, { BackgroundColor3 = THEME.cardDeep }) end
				end)
				row.MouseButton1Click:Connect(function()
					if multi then
						picked[it.value] = (not picked[it.value]) or nil
						updateHeader()
						rebuild()
						safe(callback, window, getValue())
					else
						current = it.value
						updateHeader()
						setOpen(false)
						safe(callback, window, current)
					end
				end)
			end
		end

		function setOpen(v)
			open = v
			if open then rebuild() end
			list.Visible = open
			if searchWrap then searchWrap.Visible = open end
			resize(0.2)
			tween(arrow, 0.2, { Rotation = open and 180 or 0 })
		end

		head.MouseEnter:Connect(function() tween(stroke, 0.12, { Color = THEME.strokeSoft }) end)
		head.MouseLeave:Connect(function() tween(stroke, 0.12, { Color = THEME.stroke }) end)
		head.MouseButton1Click:Connect(function() setOpen(not open) end)
		if searchBox then
			searchBox:GetPropertyChangedSignal("Text"):Connect(function()
				if open then
					rebuild()
					resize(0.12)
				end
			end)
		end

		local d = {}
		function d:Get() return getValue() end
		function d:Set(v, silent)
			if multi then
				picked = {}
				for _, x in ipairs(toList(v)) do picked[tostring(x)] = true end
			else
				current = v ~= nil and tostring(v) or nil
			end
			updateHeader()
			if open then
				rebuild()
				resize(0.15)
			end
			if not silent then safe(callback, window, getValue()) end
		end
		function d:SetOptions(o)
			normalize(o)
			updateHeader()
			if open then
				rebuild()
				resize(0.15)
			end
		end
		registerFlag(opts.Flag, getValue, function(v) d:Set(v) end)
		return d
	end

	function obj:RangeSlider(text, min, max, defLo, defHi, callback, step, opts)
		opts = opts or {}
		local scroll = getScroll()
		min, max, step = min or 0, max or 100, step or 1
		local lo = math.clamp(defLo or min, min, max)
		local hi = math.clamp(defHi or max, min, max)
		if lo > hi then lo, hi = hi, lo end

		local f = card(scroll, 58)
		New("TextLabel", f, {
			Size = UDim2.new(0.6, 0, 0, 24),
			Position = UDim2.fromOffset(16, 6),
			BackgroundTransparency = 1,
			Text = text or "Range",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local valLbl = New("TextLabel", f, {
			Size = UDim2.new(0.4, -16, 0, 24),
			Position = UDim2.new(0.6, 0, 0, 6),
			BackgroundTransparency = 1,
			Text = "",
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = THEME.accent,
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		local trackBar = New("Frame", f, {
			Size = UDim2.new(1, -32, 0, 6),
			Position = UDim2.new(0, 16, 1, -18),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", trackBar, { CornerRadius = UDim.new(1, 0) })
		local fill = New("Frame", trackBar, {
			BackgroundColor3 = THEME.accent,
			BorderSizePixel = 0,
		})
		New("UICorner", fill, { CornerRadius = UDim.new(1, 0) })
		local function makeKnob()
			local k = New("Frame", trackBar, {
				Size = UDim2.fromOffset(14, 14),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = THEME.onAccent,
				BorderSizePixel = 0,
				ZIndex = 2,
			})
			New("UICorner", k, { CornerRadius = UDim.new(1, 0) })
			return k
		end
		local knobLo, knobHi = makeKnob(), makeKnob()
		local hit = New("TextButton", f, {
			Size = UDim2.new(1, -16, 0, 24),
			Position = UDim2.new(0, 8, 1, -27),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		})

		local function frac(v) return (v - min) / math.max(max - min, 1e-6) end
		local function snap(v) return math.clamp(math.floor(v / step + 0.5) * step, min, max) end
		local function render()
			valLbl.Text = tostring(lo) .. " to " .. tostring(hi)
			fill.Position = UDim2.fromScale(frac(lo), 0)
			fill.Size = UDim2.fromScale(frac(hi) - frac(lo), 1)
			knobLo.Position = UDim2.fromScale(frac(lo), 0.5)
			knobHi.Position = UDim2.fromScale(frac(hi), 0.5)
		end
		render()

		local active = "lo"
		local function fracAt(x)
			return math.clamp((x - trackBar.AbsolutePosition.X) / math.max(trackBar.AbsoluteSize.X, 1), 0, 1)
		end
		local function pick(a)
			local dl, dh = math.abs(a - frac(lo)), math.abs(a - frac(hi))
			if dl < dh then return "lo" end
			if dh < dl then return "hi" end
			return a < frac(lo) and "lo" or "hi"
		end
		local function moveTo(x)
			local v = snap(min + (max - min) * fracAt(x))
			if active == "lo" then
				v = math.min(v, hi)
				if v == lo then return end
				lo = v
			else
				v = math.max(v, lo)
				if v == hi then return end
				hi = v
			end
			render()
			safe(callback, window, lo, hi)
		end
		bindDrag(hit,
			function(input)
				active = pick(fracAt(input.Position.X))
				moveTo(input.Position.X)
			end,
			function(_, input) moveTo(input.Position.X) end,
			nil
		)

		local r = {}
		function r:Get() return lo, hi end
		function r:Set(a, b, silent)
			lo = snap(math.clamp(tonumber(a) or min, min, max))
			hi = snap(math.clamp(tonumber(b) or max, min, max))
			if lo > hi then lo, hi = hi, lo end
			render()
			if not silent then safe(callback, window, lo, hi) end
		end
		registerFlag(opts.Flag,
			function() return { lo, hi } end,
			function(v) if type(v) == "table" then r:Set(v[1], v[2]) end end
		)
		return r
	end

	function obj:NumberInput(text, default, min, max, step, callback, opts)
		opts = opts or {}
		local scroll = getScroll()
		min = tonumber(min) or -math.huge
		max = tonumber(max) or math.huge
		step = tonumber(step) or 1
		local function norm(v)
			v = math.clamp(v, min, max)
			return tonumber(string.format("%.10g", v))
		end
		local value = norm(tonumber(default) or 0)

		local f = card(scroll, 44)
		New("TextLabel", f, {
			Size = UDim2.new(1, -156, 1, 0),
			Position = UDim2.fromOffset(16, 0),
			BackgroundTransparency = 1,
			Text = text or "Number",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local function makeBtn(label, xOffset)
			local b = New("TextButton", f, {
				Size = UDim2.fromOffset(26, 26),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, xOffset, 0.5, 0),
				BackgroundColor3 = THEME.cardDeep,
				BorderSizePixel = 0,
				AutoButtonColor = false,
				Text = label,
				Font = FONT_BOLD,
				TextSize = 16,
				TextColor3 = THEME.text,
				ZIndex = 3,
			})
			New("UICorner", b, { CornerRadius = UDim.new(0, 7) })
			cardHover(b, f)
			return b
		end
		local minusBtn = makeBtn("-", -106)
		local box = New("TextBox", f, {
			Size = UDim2.fromOffset(56, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -44, 0.5, 0),
			BackgroundColor3 = THEME.cardDeep,
			BorderSizePixel = 0,
			Text = tostring(value),
			Font = FONT_BOLD,
			TextSize = 12,
			TextColor3 = THEME.text,
			ClearTextOnFocus = false,
			ZIndex = 3,
		})
		New("UICorner", box, { CornerRadius = UDim.new(0, 7) })
		local plusBtn = makeBtn("+", -12)

		local function set(v, silent)
			value = norm(v)
			box.Text = tostring(value)
			if not silent then safe(callback, window, value) end
		end
		minusBtn.MouseButton1Click:Connect(function() set(value - step) end)
		plusBtn.MouseButton1Click:Connect(function() set(value + step) end)
		box.FocusLost:Connect(function()
			local n = tonumber(box.Text)
			if n and norm(n) ~= value then
				set(n)
			else
				box.Text = tostring(value)
			end
		end)

		registerFlag(opts.Flag, function() return value end, function(v) set(tonumber(v) or value) end)
		local n = {}
		function n:Get() return value end
		function n:Set(v, silent) set(tonumber(v) or value, silent) end
		return n
	end

	function obj:DataTable(columns, rows, actions, opts)
		opts = opts or {}
		local scroll = getScroll()
		columns = columns or {}
		actions = actions or {}
		local data = rows or {}
		local ACT_W, ACT_GAP, ROW_H = 58, 6, 52

		local holder = New("Frame", scroll, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = nextOrder(scroll),
		})
		New("UIListLayout", holder, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) })

		local function build()
			for _, c in ipairs(holder:GetChildren()) do
				if c:IsA("GuiObject") then c:Destroy() end
			end
			if #columns > 0 then
				New("TextLabel", holder, {
					Size = UDim2.new(1, 0, 0, 18),
					BackgroundTransparency = 1,
					Text = string.upper(table.concat(columns, "  /  ")),
					Font = FONT_BOLD,
					TextSize = 10,
					TextColor3 = THEME.muted,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = 0,
				})
			end
			if #data == 0 then
				New("TextLabel", holder, {
					Size = UDim2.new(1, 0, 0, 36),
					BackgroundTransparency = 1,
					Text = "No rows",
					Font = FONT,
					TextSize = 12,
					TextColor3 = THEME.muted,
					LayoutOrder = 1,
				})
			end
			local actW = #actions * ACT_W + math.max(#actions - 1, 0) * ACT_GAP
			for i, row in ipairs(data) do
				local f = card(holder, ROW_H)
				f.LayoutOrder = i
				local vals = type(row) == "table" and row or { row }
				local parts = {}
				for j = 2, #vals do
					local label = columns[j] and (columns[j] .. ": ") or ""
					parts[#parts + 1] = label .. tostring(vals[j])
				end
				New("TextLabel", f, {
					Size = UDim2.new(1, -(actW + 30), 0, 20),
					Position = UDim2.fromOffset(14, 7),
					BackgroundTransparency = 1,
					Text = tostring(vals[1] or ""),
					Font = FONT_BOLD,
					TextSize = 13,
					TextColor3 = THEME.text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				New("TextLabel", f, {
					Size = UDim2.new(1, -(actW + 30), 0, 16),
					Position = UDim2.fromOffset(14, 27),
						BackgroundTransparency = 1,
					Text = table.concat(parts, "  ·  "),
					Font = FONT,
					TextSize = 11,
					TextColor3 = THEME.subtext,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
				})
				for k, a in ipairs(actions) do
					local b = New("TextButton", f, {
						Size = UDim2.fromOffset(ACT_W, 28),
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -(12 + (#actions - k) * (ACT_W + ACT_GAP)), 0.5, 0),
						BackgroundColor3 = THEME.cardDeep,
						BorderSizePixel = 0,
						AutoButtonColor = false,
						Text = tostring(a.Text or ""),
						Font = FONT_BOLD,
						TextSize = 11,
						TextColor3 = a.Danger and THEME.danger or THEME.text,
						ZIndex = 3,
					})
					New("UICorner", b, { CornerRadius = UDim.new(0, 7) })
					cardHover(b, f)
					b.MouseButton1Click:Connect(function() safe(a.Callback, window, row, i) end)
				end
			end
		end
		build()

		local t = {}
		function t:SetRows(r)
			data = r or {}
			build()
		end
		function t:GetRows() return data end
		return t
	end

	function obj:LoadoutManager(cfg, opts)
		opts = opts or {}
		local selectedName
		local dd = obj:Dropdown(opts.Title or "Loadout", cfg:List(), nil, function(v) selectedName = v end)
		selectedName = dd:Get()
		local nameBox = obj:TextBox("New loadout name...", "", function() end, { Icon = "@" })

		local function status(t, c)
			if window then window:SetStatus(t, c) end
		end
		local function refresh(pick)
			local names = cfg:List()
			dd:SetOptions(names)
			selectedName = pick or names[1]
			if selectedName then dd:Set(selectedName, true) end
		end

		obj:Button("Save current settings", function()
			local target = nameBox.Text ~= "" and nameBox.Text or selectedName
			if not target then
				status("Type a loadout name first.", THEME.warn)
				return
			end
			local _, saved = cfg:Save(target)
			nameBox.Text = ""
			refresh(saved)
			status("Saved loadout: " .. tostring(saved))
		end)
		obj:SplitButton("Load", function()
			if not selectedName then
				status("Pick a loadout first.", THEME.warn)
				return
			end
			if cfg:Load(selectedName) then
				status("Loaded: " .. selectedName)
			else
				status("Could not load that loadout.", THEME.danger)
			end
		end, "Delete", function()
			if not selectedName then
				status("Pick a loadout first.", THEME.warn)
				return
			end
			cfg:Delete(selectedName)
			refresh(nil)
			status("Loadout deleted.")
		end)

		local lm = {}
		function lm:Refresh() refresh(selectedName) end
		function lm:GetSelected() return selectedName end
		return lm
	end

	function obj:Keybind(text, default, onChange, onPress, opts)
		opts = opts or {}
		local scroll = getScroll()
		local key = default
		local listening = false
		local f, stroke = card(scroll, 40)
		New("TextLabel", f, {
			Size = UDim2.new(1, -120, 1, 0),
			Position = UDim2.fromOffset(16, 0),
			BackgroundTransparency = 1,
			Text = text or "Keybind",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local pill = New("TextButton", f, {
			Size = UDim2.fromOffset(78, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundColor3 = THEME.cardDeep,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = key and key.Name or "None",
			Font = FONT_BOLD,
			TextSize = 11,
			TextColor3 = THEME.text,
		})
		New("UICorner", pill, { CornerRadius = UDim.new(0, 7) })
		local pstroke = New("UIStroke", pill, {
			Color = THEME.stroke,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		cardHover(pill, f, stroke)
		pill.MouseButton1Click:Connect(function()
			listening = true
			pill.Text = "..."
			tween(pstroke, 0.12, { Color = THEME.accent })
		end)
		track(UserInput.InputBegan:Connect(function(input, processed)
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
		end))
		local k = {}
		function k:Get() return key end
		function k:Set(v) key = v; pill.Text = v and v.Name or "None" end
		registerFlag(opts.Flag, function() return key and key.Name or nil end, function(n) local kc = n and Enum.KeyCode[n]; k:Set(kc); safe(onChange, window, kc) end)
		return k
	end
end

------------------------------------------------------------------------
-- Pages
------------------------------------------------------------------------
local function logicalFactor(win)
	local m = win and win._main
	if m and m.Size.X.Offset > 0 and m.AbsoluteSize.X > 0 then
		return m.AbsoluteSize.X / m.Size.X.Offset
	end
	return 1
end

local function buildPage(parent, window, depth)
	local page = {}
	local root = New("CanvasGroup", parent, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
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

	local visSeq = 0
	page._root = root
	function page:_show(animate)
		visSeq += 1
		local mine = visSeq
		root.Visible = true
		if animate then
			root.GroupTransparency = 1
			root.Position = UDim2.fromOffset(0, 10)
			tween(root, 0.28, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			root.Position = UDim2.fromOffset(0, 0)
			root.GroupTransparency = 0
		end
		return mine
	end
	function page:_hide(animate)
		visSeq += 1
		local mine = visSeq
		if animate and root.Visible then
			local tw = tween(root, 0.14, { Position = UDim2.fromOffset(0, -6), GroupTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			tw.Completed:Connect(function()
				if mine == visSeq then
					root.Visible = false
					root.Position = UDim2.fromOffset(0, 0)
				end
			end)
		else
			root.Visible = false
			root.GroupTransparency = 1
			root.Position = UDim2.fromOffset(0, 0)
		end
	end

	local subPill, subPillStroke, subBarFrame
	local subScrubbing, subScrubInput = false, nil
	local function moveSubPill(target, animate)
		if not subPill or not target or not target._bg then return end
		local btn = target._bg
		local k = logicalFactor(window)
		local w = math.floor(btn.AbsoluteSize.X / k + 0.5)
		local h = math.floor(btn.AbsoluteSize.Y / k + 0.5)
		if w <= 0 or h <= 0 then return end
		local targetPos = UDim2.fromOffset(4, 4)
		local targetSize = UDim2.fromOffset(w, h)
		if subBarFrame then
			local barW = math.floor(subBarFrame.AbsoluteSize.X / k + 0.5)
			local barH = math.floor(subBarFrame.AbsoluteSize.Y / k + 0.5)
			local inset = 4
			local maxW = math.max(0, barW - inset * 2)
			local maxH = math.max(0, barH - inset * 2)
			w = math.min(w, maxW)
			h = math.min(h, maxH)
			local relX = (btn.AbsolutePosition.X - subBarFrame.AbsolutePosition.X) / k
			local clampedX = math.clamp(math.floor(relX + 0.5), inset, math.max(inset, barW - w - inset))
			local clampedY = math.floor((barH - h) * 0.5 + 0.5)
			targetPos = UDim2.fromOffset(clampedX, clampedY)
			targetSize = UDim2.fromOffset(w, h)
		end
		subPill.Visible = true
		if animate then
			tween(subPill, 0.28, { Position = targetPos, Size = targetSize }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			subPill.Position = targetPos
			subPill.Size = targetSize
		end
	end

	local function selectSub(s, animate, fromScrub)
		if activeSub == s and (animate or fromScrub) then
			if not fromScrub then moveSubPill(s, animate) end
			return
		end
		local prev = activeSub
		activeSub = s
		for _, o in ipairs(subs) do
			local on = o == s
			if on then
				o:_show(animate)
			elseif o == prev then
				o:_hide(animate)
			else
				o:_hide(false)
			end
			tween(o._bg, 0.12, { BackgroundTransparency = 1 })
			tween(o._label, 0.18, { TextColor3 = on and THEME.onAccent or THEME.subtext }, Enum.EasingStyle.Quint)
			setIconColor(o._icon, o._iconProp, on and THEME.onAccent or THEME.subtext, 0.18)
		end
		if not fromScrub then
			moveSubPill(s, animate)
		end
	end

	local function setSubScrubVisual(active)
		if not subPill then return end
		if active then
			tween(subPill, 0.14, { BackgroundTransparency = 0.09 }, Enum.EasingStyle.Quint)
			if subPillStroke then
				tween(subPillStroke, 0.14, {
					Color = Color3.fromRGB(190, 232, 245),
					Transparency = 0.05,
					Thickness = 1.45,
				}, Enum.EasingStyle.Quint)
			end
		else
			tween(subPill, 0.22, { BackgroundTransparency = 0.12 }, Enum.EasingStyle.Quint)
			if subPillStroke then
				tween(subPillStroke, 0.22, {
					Color = Color3.fromRGB(228, 232, 240),
					Transparency = 0.18,
					Thickness = 1.1,
				}, Enum.EasingStyle.Quint)
			end
		end
	end

	local function updateSubScrub(screenPos)
		if not subPill or not subBarFrame or #subs == 0 then return end
		local k = logicalFactor(window)
		local barX = subBarFrame.AbsolutePosition.X
		local barW = subBarFrame.AbsoluteSize.X / k
		if barW <= 8 then return end
		local inset = 4
		local pillW = activeSub and activeSub._bg and math.floor(activeSub._bg.AbsoluteSize.X / k + 0.5) or math.floor((barW - inset * 2) / #subs)
		pillW = math.clamp(pillW, 24, math.max(24, barW - inset * 2))
		local relX = (screenPos.X - barX) / k
		local clampedX = math.clamp(math.floor(relX - pillW * 0.5 + 0.5), inset, math.max(inset, barW - pillW - inset))
		subPill.Visible = true
		tween(subPill, 0.06, {
			Position = UDim2.fromOffset(clampedX, inset),
			Size = UDim2.fromOffset(pillW, math.max(0, subBarFrame.AbsoluteSize.Y / k - inset * 2)),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		local best, bestDist
		for _, o in ipairs(subs) do
			if o._bg and o._bg.AbsoluteSize.X > 0 then
				local center = o._bg.AbsolutePosition.X + o._bg.AbsoluteSize.X * 0.5
				local d = math.abs(screenPos.X - center)
				if not bestDist or d < bestDist then
					best, bestDist = o, d
				end
			end
		end
		if best and best ~= activeSub then
			selectSub(best, true, true)
		end
	end

	local function clearSubTraces()
		for _, o in ipairs(subs) do
			if o._bg then
				o._bg.BackgroundTransparency = 1
			end
		end
	end
	local function beginSubScrub(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		subScrubbing = true
		subScrubInput = input
		clearSubTraces()
		setSubScrubVisual(true)
		updateSubScrub(input.Position)
	end

	track(UserInput.InputChanged:Connect(function(input)
		if not subScrubbing then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input == subScrubInput then
			updateSubScrub(input.Position)
		end
	end))
	track(UserInput.InputEnded:Connect(function(input)
		if not subScrubbing then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input == subScrubInput then
			subScrubbing = false
			subScrubInput = nil
			clearSubTraces()
			setSubScrubVisual(false)
			if activeSub then
				moveSubPill(activeSub, true)
			end
		end
	end))
	page._selectSub = selectSub
	function page:SelectSub(sub) selectSub(sub, true) end

	function page:SubTab(name, icon)
		if defaultScroll then
			warn("[SyntaxCorpsUI] '" .. tostring(name) .. "': elements added directly to this page are hidden once a SubTab exists.")
			defaultScroll.Visible = false
		end
		local barH = depth == 0 and 40 or 36
		if not bar then
			local barFrame = New("Frame", root, {
				Size = UDim2.new(1, -10, 0, barH),
				BackgroundColor3 = depth == 0 and Color3.fromRGB(16, 17, 20) or Color3.fromRGB(12, 13, 16),
				BackgroundTransparency = 0.20,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Active = true,
			})
			subBarFrame = barFrame
			barFrame.InputBegan:Connect(beginSubScrub)
			New("UICorner", barFrame, { CornerRadius = UDim.new(1, 0) })
			New("UIStroke", barFrame, {
				Color = Color3.fromRGB(130, 134, 146),
				Transparency = 0.42,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			})
			subPill = New("Frame", barFrame, {
				Name = "ActiveSubPill",
				Size = UDim2.fromOffset(0, barH - 8),
				Position = UDim2.fromOffset(4, 4),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.12,
				BorderSizePixel = 0,
				ZIndex = 1,
				Visible = false,
			})
			New("UICorner", subPill, { CornerRadius = UDim.new(1, 0) })
			gradient(subPill, Color3.fromRGB(28, 29, 34), Color3.fromRGB(82, 86, 96), 0)
			subPillStroke = New("UIStroke", subPill, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Color3.fromRGB(228, 232, 240),
				Transparency = 0.18,
				Thickness = 1.1,
			})
			bar = New("ScrollingFrame", barFrame, {
				ZIndex = 2,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 0,
				ScrollingDirection = Enum.ScrollingDirection.X,
				AutomaticCanvasSize = Enum.AutomaticSize.X,
				CanvasSize = UDim2.new(),
			})
			New("UIPadding", bar, {
				PaddingTop = UDim.new(0, 4),
				PaddingBottom = UDim.new(0, 4),
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			})
			New("UIListLayout", bar, {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 4),
			})
			area = New("Frame", root, {
				Position = UDim2.fromOffset(0, barH + 10),
				Size = UDim2.new(1, 0, 1, -(barH + 10)),
				BackgroundTransparency = 1,
			})
		end

		local sub = buildPage(area, window, depth + 1)
		local btn = New("TextButton", bar, {
			LayoutOrder = #subs + 1,
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = THEME.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
		})
		New("UIPadding", btn, { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) })
		btn.ZIndex = 3
		New("UICorner", btn, { CornerRadius = UDim.new(1, 0) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.accentDim,
			Thickness = 1,
			Transparency = 1,
		})
		local inner = New("Frame", btn, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundTransparency = 1,
		})
		New("UIListLayout", inner, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 7),
		})
		local ic, prop = makeIcon(inner, icon or "•", 13, THEME.subtext, { LayoutOrder = 1 })
		local label = New("TextLabel", inner, {
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 20),
			BackgroundTransparency = 1,
			Text = name or "Page",
			Font = FONT,
			TextSize = depth == 0 and 12 or 11,
			TextColor3 = THEME.subtext,
			LayoutOrder = 2,
		})
		sub._bg, sub._stroke, sub._label, sub._icon, sub._iconProp = btn, stroke, label, ic, prop
		subs[#subs + 1] = sub

		local function layoutSubs()
			local n = #subs
			if n == 0 then return end
			local avail = bar.AbsoluteSize.X / logicalFactor(window) - 8
			local winW = (window and window._main and window._main.AbsoluteSize.X) or 780
			local showText = (winW >= 480) and (avail >= n * 86)
			for _, o in ipairs(subs) do
				local pad = o._bg:FindFirstChildOfClass("UIPadding")
				o._bg.AutomaticSize = Enum.AutomaticSize.None
				local gap = 4
				local btnW = math.max(24, math.floor((avail - gap * (n - 1)) / n))
				o._bg.Size = UDim2.new(0, btnW, 1, 0)
				if pad then pad.PaddingLeft = UDim.new(0, 0); pad.PaddingRight = UDim.new(0, 0) end
				o._label.Visible = showText
				o._label.TextSize = depth == 0 and 12 or 11
				local innerLayout = o._inner:FindFirstChildOfClass("UIListLayout")
				if innerLayout then
					innerLayout.Padding = UDim.new(0, showText and 7 or 0)
				end
				o._inner.AnchorPoint = Vector2.new(0.5, 0.5)
				o._inner.Position = UDim2.fromScale(0.5, 0.5)
			end
			if activeSub then task.defer(function() moveSubPill(activeSub, false) end) end
		end
		page._layoutSubs = layoutSubs
		sub._inner = inner
		bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutSubs)
		if window and window._main then
			track(window._main:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutSubs))
		end
		task.defer(layoutSubs)

		btn.InputBegan:Connect(beginSubScrub)
		btn.MouseButton1Click:Connect(function()
			if not subScrubbing and activeSub ~= sub then selectSub(sub, true) end
		end)
		local subHoverGrad = gradient(btn, Color3.fromRGB(56, 58, 66), Color3.fromRGB(20, 21, 25), 0)
		subHoverGrad.Offset = Vector2.new(-0.35, 0)
		btn.MouseEnter:Connect(function()
			if not subScrubbing and activeSub ~= sub then
				subHoverGrad.Offset = Vector2.new(-0.4, 0)
				tween(btn, 0.15, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.35 })
				tween(subHoverGrad, 0.28, { Offset = Vector2.new(0.15, 0) })
				tween(label, 0.14, { TextColor3 = THEME.text })
				setIconColor(ic, prop, THEME.text, 0.14)
			end
		end)
		btn.MouseLeave:Connect(function()
			if activeSub ~= sub then
				tween(btn, 0.16, { BackgroundTransparency = 1 })
				tween(subHoverGrad, 0.20, { Offset = Vector2.new(-0.35, 0) })
				tween(label, 0.14, { TextColor3 = THEME.subtext })
				setIconColor(ic, prop, THEME.subtext, 0.14)
			end
		end)

		if #subs == 1 then
			activeSub = sub
			label.TextColor3 = THEME.onAccent
			setIconColor(ic, prop, THEME.onAccent, 0)
			sub._root.Visible = true
			sub._root.GroupTransparency = 0
			task.defer(function() moveSubPill(sub, false) end)
		end
		return sub
	end

	return page
end

------------------------------------------------------------------------
-- Window
------------------------------------------------------------------------
local Library = {}

function Library:Window(title, subtitle)
	local cfg = type(title) == "table" and title or { Title = title, Subtitle = subtitle }
	local window = {}
	local tabs = {}
	local creatingDefaults = false
	local activeTab

	local main = New("CanvasGroup", screen, {
		Name = "MainWindow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(cfg.Width or 780, cfg.Height or 500),
		BackgroundColor3 = THEME.bg,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Visible = false,
		ZIndex = 10,
		Active = true,
	})
	New("UICorner", main, { CornerRadius = UDim.new(0, 10) })
	local bgLayer = New("Frame", main, {
		Name = "BackgroundGradient",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.13,
		BorderSizePixel = 0,
		ZIndex = 0,
	})
	local topRim = New("Frame", bgLayer, {
		Size = UDim2.new(1, -20, 0, 1),
		Position = UDim2.fromOffset(10, 1),
		BackgroundColor3 = Color3.fromRGB(215, 218, 228),
		BorderSizePixel = 0,
		ZIndex = 1,
	})
	New("UIGradient", topRim, {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.72),
			NumberSequenceKeypoint.new(0.75, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	bgLayer.ClipsDescendants = true
	New("UICorner", bgLayer, { CornerRadius = UDim.new(0, 10) })
	local bgLayerGrad = gradient(bgLayer, Color3.fromRGB(34, 36, 42), Color3.fromRGB(7, 7, 9), 135, Color3.fromRGB(16, 16, 19))

	local topSheen = New("Frame", bgLayer, {
		Name = "TopSheen",
		Size = UDim2.new(1, 0, 0, 125),
		BackgroundColor3 = Color3.fromRGB(180, 184, 195),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 0,
	})
	New("UICorner", topSheen, { CornerRadius = UDim.new(0, 10) })
	New("UIGradient", topSheen, {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.87),
			NumberSequenceKeypoint.new(0.45, 0.95),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
	local mainStroke = New("UIStroke", main, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.new(1, 1, 1),
		Thickness = 1,
		Transparency = 0.35,
	})
	local mainStrokeGrad = gradient(mainStroke, Color3.fromRGB(155, 160, 172), Color3.fromRGB(48, 50, 56), 130, Color3.fromRGB(86, 90, 98))
	local winScale = New("UIScale", main, { Scale = 1 })
	window._main = main

	local sidebar = New("Frame", main, {
		Name = "Sidebar",
		ZIndex = 2,
		Size = UDim2.new(0, SB_OPEN, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.16,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	gradient(sidebar, Color3.fromRGB(28, 29, 34), Color3.fromRGB(7, 7, 9), 90, Color3.fromRGB(14, 14, 17))

	local brand = New("Frame", sidebar, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(14, 16),
		Size = UDim2.new(1, -28, 0, 48),
	})

	local logo = New("Frame", brand, {
		Size = UDim2.fromOffset(38, 38),
		Position = UDim2.fromOffset(0, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	})
	New("UICorner", logo, { CornerRadius = UDim.new(0, 8) })
	gradient(logo, Color3.fromRGB(34, 35, 40), Color3.fromRGB(16, 17, 20), 135)
	local logoStroke = New("UIStroke", logo, { Color = Color3.new(1, 1, 1), Thickness = 1.2 })
	gradient(logoStroke, THEME.accentBright, THEME.accentDim, 135)
	New("ImageLabel", logo, {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.82, 0.82),
		Image = ICON_ID,
		ScaleType = Enum.ScaleType.Fit,
	})

	local brandText = New("Frame", brand, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(48, 2),
		Size = UDim2.new(1, -48, 0, 38),
	})
	New("TextLabel", brandText, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		Text = cfg.Title or CONFIG.Name,
		TextColor3 = THEME.text,
		TextSize = 15,
		Font = FONT_BOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	})

	New("Frame", sidebar, {
		Position = UDim2.fromOffset(14, 74),
		Size = UDim2.new(1, -28, 0, 1),
		BackgroundColor3 = THEME.stroke,
		BorderSizePixel = 0,
	})

	local wsLabel = New("TextLabel", sidebar, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 86),
		Size = UDim2.new(1, -32, 0, 16),
		Text = "MENU",
		TextColor3 = THEME.muted,
		TextSize = 9,
		Font = FONT_BOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local tabContainer = New("Frame", sidebar, {
		Name = "TabGlassCard",
		Active = true,
		BackgroundColor3 = Color3.fromRGB(14, 15, 18),
		BackgroundTransparency = 0.24,
		Position = UDim2.fromOffset(8, 104),
		Size = UDim2.new(1, -16, 1, -156),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	New("UICorner", tabContainer, { CornerRadius = UDim.new(0, 12) })
	local tabContainerStroke = New("UIStroke", tabContainer, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.new(1, 1, 1),
		Thickness = 1,
		Transparency = 0.38,
	})
	gradient(tabContainerStroke, Color3.fromRGB(60, 62, 70), Color3.fromRGB(178, 182, 194), 135)

	local sidePill = New("Frame", tabContainer, {
		Name = "ActiveSidePill",
		Size = UDim2.new(1, -8, 0, 42),
		Position = UDim2.fromOffset(4, 4),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.14,
		BorderSizePixel = 0,
		ZIndex = 1,
		Visible = false,
	})
	New("UICorner", sidePill, { CornerRadius = UDim.new(0, 9) })
	gradient(sidePill, Color3.fromRGB(28, 29, 34), Color3.fromRGB(88, 92, 102), 0)
	local sidePillStroke = New("UIStroke", sidePill, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Color3.fromRGB(224, 228, 238),
		Transparency = 0.22,
		Thickness = 1.1,
	})

	local tabList = New("Frame", tabContainer, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 1, -8),
		ZIndex = 2,
	})
	New("UIListLayout", tabList, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) })

	local footer = New("Frame", sidebar, {
		Size = UDim2.new(1, 0, 0, 40),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		BackgroundTransparency = 1,
	})
	local profilePill = New("Frame", footer, {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.24,
		Position = UDim2.new(0, 10, 0.5, -15),
		Size = UDim2.new(1, -54, 0, 30),
		BorderSizePixel = 0,
	})
	New("UICorner", profilePill, { CornerRadius = UDim.new(0, 8) })
	gradient(profilePill, Color3.fromRGB(24, 25, 29), Color3.fromRGB(14, 15, 18), 0)
	New("UIStroke", profilePill, { Color = THEME.stroke, Thickness = 1 })
	local avatarImg = New("ImageLabel", profilePill, {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 5, 0.5, 0),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = THEME.cardDeep,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100",
		ScaleType = Enum.ScaleType.Crop,
	})
	New("UICorner", avatarImg, { CornerRadius = UDim.new(1, 0) })
	task.spawn(function()
		local ok, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and thumb and avatarImg.Parent then
			avatarImg.Image = thumb
		end
	end)
	New("TextLabel", profilePill, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -38, 1, 0),
		Text = LocalPlayer.DisplayName,
		TextColor3 = THEME.subtext,
		TextSize = 10,
		Font = FONT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local collapseBtn = New("TextButton", footer, {
		Size = UDim2.fromOffset(32, 30),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = THEME.card,
		Text = "",
		AutoButtonColor = false,
	})
	New("UICorner", collapseBtn, { CornerRadius = UDim.new(0, 8) })
	local colStroke = New("UIStroke", collapseBtn, { Color = THEME.stroke, Thickness = 1, Transparency = 0.35 })
	local colIcon = New("Frame", collapseBtn, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
	})
	local colBars = {}
	for _, xOff in ipairs({ -2.5, 2.5 }) do
		local a = New("Frame", colIcon, { BackgroundColor3 = THEME.subtext, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 1.6), Position = UDim2.new(0.5, xOff, 0.5, -2), Rotation = -45 })
		local b = New("Frame", colIcon, { BackgroundColor3 = THEME.subtext, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 1.6), Position = UDim2.new(0.5, xOff, 0.5, 2), Rotation = 45 })
		New("UICorner", a, { CornerRadius = UDim.new(1, 0) })
		New("UICorner", b, { CornerRadius = UDim.new(1, 0) })
		colBars[#colBars + 1] = a
		colBars[#colBars + 1] = b
	end
	local function isCollapseLocked()
		return main.AbsoluteSize.X < 480
	end
	local function updateCollapseVisual()
		local locked = isCollapseLocked()
		collapseBtn.Active = not locked
		tween(collapseBtn, 0.16, {
			BackgroundColor3 = THEME.card,
			BackgroundTransparency = locked and 0.55 or 0.16,
		})
		tween(colStroke, 0.16, {
			Color = THEME.stroke,
			Transparency = locked and 0.72 or 0.35,
		})
		for _, bar in ipairs(colBars) do
			tween(bar, 0.16, {
				BackgroundColor3 = THEME.subtext,
				BackgroundTransparency = locked and 0.62 or 0,
			})
		end
	end
	track(main:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCollapseVisual))

	collapseBtn.MouseEnter:Connect(function()
		if isCollapseLocked() then return end
		tween(collapseBtn, 0.12, { BackgroundColor3 = THEME.cardHover })
		tween(colStroke, 0.12, { Color = THEME.strokeSoft, Transparency = 0 })
		for _, bar in ipairs(colBars) do tween(bar, 0.12, { BackgroundColor3 = THEME.text }) end
	end)
	collapseBtn.MouseLeave:Connect(function()
		if isCollapseLocked() then return end
		tween(collapseBtn, 0.12, { BackgroundColor3 = THEME.card })
		tween(colStroke, 0.12, { Color = THEME.stroke, Transparency = 0.35 })
		for _, bar in ipairs(colBars) do tween(bar, 0.12, { BackgroundColor3 = THEME.subtext }) end
	end)

	local collapsedAvatar = New("ImageLabel", sidebar, {
		Name = "CollapsedAvatar",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -50),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = THEME.card,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=100&h=100",
		ScaleType = Enum.ScaleType.Crop,
		Visible = false,
	})
	New("UICorner", collapsedAvatar, { CornerRadius = UDim.new(1, 0) })
	New("UIStroke", collapsedAvatar, { Color = THEME.accentDim, Thickness = 1.2 })
	task.spawn(function()
		local ok, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and thumb and collapsedAvatar.Parent then
			collapsedAvatar.Image = thumb
		end
	end)

	local divider = New("Frame", main, {
		ZIndex = 3,
		Position = UDim2.fromOffset(SB_OPEN, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	})
	gradient(divider, THEME.accentDim, Color3.fromRGB(10, 14, 24), 90, THEME.stroke)

	local content = New("Frame", main, {
		Name = "Content",
		ZIndex = 2,
		Position = UDim2.fromOffset(SB_OPEN + 1, 0),
		Size = UDim2.new(1, -(SB_OPEN + 1), 1, 0),
		BackgroundTransparency = 1,
	})

	local topbar = New("Frame", content, {
		Name = "Topbar",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(22, 16),
		Size = UDim2.new(1, -44, 0, 52),
		ZIndex = 5,
	})

	local heading = New("TextLabel", topbar, {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -40, 0, 26),
		Text = "Syntax Corps",
		TextColor3 = THEME.text,
		TextSize = 20,
		Font = FONT_BOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local description = New("TextLabel", topbar, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 27),
		Size = UDim2.new(1, -40, 0, 18),
		Text = "Select a section to get started.",
		TextColor3 = THEME.subtext,
		TextSize = 11,
		Font = FONT,
		TextXAlignment = Enum.TextXAlignment.Left,
	})

	local minBtn = New("TextButton", topbar, {
		Size = UDim2.fromOffset(28, 24),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = THEME.card,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 5,
	})
	New("UICorner", minBtn, { CornerRadius = UDim.new(0, 6) })
	local minStroke = New("UIStroke", minBtn, { Color = THEME.stroke, Thickness = 1 })
	local minDash = New("Frame", minBtn, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 2),
		BackgroundColor3 = THEME.subtext,
		BorderSizePixel = 0,
		ZIndex = 6,
	})
	New("UICorner", minDash, { CornerRadius = UDim.new(1, 0) })
	minBtn.MouseEnter:Connect(function()
		tween(minBtn, 0.12, { BackgroundColor3 = THEME.cardHover })
		tween(minStroke, 0.12, { Color = THEME.strokeSoft })
		tween(minDash, 0.12, { BackgroundColor3 = THEME.text })
	end)
	minBtn.MouseLeave:Connect(function()
		tween(minBtn, 0.12, { BackgroundColor3 = THEME.card })
		tween(minStroke, 0.12, { Color = THEME.stroke })
		tween(minDash, 0.12, { BackgroundColor3 = THEME.subtext })
	end)

	New("Frame", content, {
		Position = UDim2.fromOffset(0, 68),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = THEME.stroke,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
	})

	local dragHandle = New("TextButton", content, {
		Name = "TopDragHandle",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 4,
	})
	local sideDragHandle = New("TextButton", sidebar, {
		Name = "SideTopDragHandle",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 74),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 4,
	})

	local statusPill = New("Frame", content, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 22, 1, -14),
		Size = UDim2.new(1, -44, 0, 30),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.24,
		BorderSizePixel = 0,
	})
	gradient(statusPill, Color3.fromRGB(22, 23, 27), Color3.fromRGB(13, 14, 17), 0)
	New("UICorner", statusPill, { CornerRadius = UDim.new(0, 8) })
	local statusPillStroke = New("UIStroke", statusPill, {
		Color = THEME.stroke,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local statusRing = New("Frame", statusPill, {
		Size = UDim2.fromOffset(18, 18),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		BackgroundColor3 = THEME.success,
		BackgroundTransparency = 0.86,
		BorderSizePixel = 0,
	})
	New("UICorner", statusRing, { CornerRadius = UDim.new(1, 0) })
	local statusRingStroke = New("UIStroke", statusRing, { Color = THEME.success, Thickness = 1.3, Transparency = 0.15 })
	local checkGroup = New("Frame", statusRing, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local ckShort = New("Frame", checkGroup, {
		BackgroundColor3 = THEME.success, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(4.5, 1.8),
		Position = UDim2.new(0.5, -2.2, 0.5, 1.4),
		Rotation = 45,
	})
	local ckLong = New("Frame", checkGroup, {
		BackgroundColor3 = THEME.success, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(8.2, 1.8),
		Position = UDim2.new(0.5, 1.6, 0.5, 0.0),
		Rotation = -45,
	})
	New("UICorner", ckShort, { CornerRadius = UDim.new(1, 0) })
	New("UICorner", ckLong, { CornerRadius = UDim.new(1, 0) })
	local alertGroup = New("Frame", statusRing, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
	local alStem = New("Frame", alertGroup, {
		BackgroundColor3 = THEME.warn, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(1.8, 6.2),
		Position = UDim2.new(0.5, 0, 0.5, -1.8),
	})
	local alDot = New("Frame", alertGroup, {
		BackgroundColor3 = THEME.warn, BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(2.1, 2.1),
		Position = UDim2.new(0.5, 0, 0.5, 3.6),
	})
	New("UICorner", alStem, { CornerRadius = UDim.new(1, 0) })
	New("UICorner", alDot, { CornerRadius = UDim.new(1, 0) })
	local statusText = New("TextLabel", statusPill, {
		Size = UDim2.new(1, -40, 1, 0),
		Position = UDim2.fromOffset(33, 0),
		BackgroundTransparency = 1,
		Text = "Ready.",
		Font = FONT,
		TextSize = 11,
		TextColor3 = THEME.success,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	function window:SetStatus(text, color)
		color = color or THEME.success
		local isAlert = (color == THEME.danger or color == THEME.warn)
		statusText.Text = tostring(text)
		tween(statusText, 0.16, { TextColor3 = color })
		tween(statusRing, 0.16, { BackgroundColor3 = color })
		tween(statusRingStroke, 0.16, { Color = color })
		tween(statusPillStroke, 0.16, { Color = isAlert and color or THEME.stroke })
		checkGroup.Visible = not isAlert
		alertGroup.Visible = isAlert
		tween(ckShort, 0.16, { BackgroundColor3 = color })
		tween(ckLong, 0.16, { BackgroundColor3 = color })
		tween(alStem, 0.16, { BackgroundColor3 = color })
		tween(alDot, 0.16, { BackgroundColor3 = color })
	end

	local pages = New("Frame", content, {
		Position = UDim2.fromOffset(22, 76),
		Size = UDim2.new(1, -34, 1, -126),
		BackgroundTransparency = 1,
	})

	local isOpen = false
	local floatingEnabled = true
	local seq = 0
	local restPos = main.Position
	local function setOpen(show)
		seq += 1
		local mine = seq
		isOpen = show
		if show then
			main.Visible = true
			main.GroupTransparency = 1
			winScale.Scale = 0.90
			main.Position = UDim2.new(restPos.X.Scale, restPos.X.Offset, restPos.Y.Scale, restPos.Y.Offset + 18)
			mainStrokeGrad.Offset = Vector2.new(-0.45, 0)
			mainStrokeGrad.Rotation = 90

			tween(main, 0.30, { Position = restPos, GroupTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			tween(winScale, 0.36, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tween(mainStrokeGrad, 0.52, { Offset = Vector2.new(0, 0), Rotation = 130 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			openButton.Visible = false
		else
			openButton.Visible = floatingEnabled
			if not main.Visible then return end

			tween(winScale, 0.22, { Scale = 0.93 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			local tw = tween(main, 0.22, {
				Position = UDim2.new(restPos.X.Scale, restPos.X.Offset, restPos.Y.Scale, restPos.Y.Offset + 14),
				GroupTransparency = 1,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tw.Completed:Connect(function()
				if mine == seq and not isOpen then
					main.Visible = false
					main.Position = restPos
					winScale.Scale = 1
				end
			end)
		end
	end
	function window:Open() setOpen(true) end
	function window:Close() setOpen(false) end
	function window:Toggle() setOpen(not isOpen) end
	function window:Destroy()
		pcall(env.__SyntaxCorpsCleanup)
		screen:Destroy()
	end
	window.Gui = main

	local function fitForMobile()
		if not IS_MOBILE then return end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local s = math.max(scale.Scale, 0.01)
		local w = math.min(cfg.Width or 780, math.floor((vp.X - 16) / s))
		local h = math.min(cfg.Height or 500, math.floor((vp.Y - 16) / s))
		main.Size = UDim2.fromOffset(math.max(w, 300), math.max(h, 260))
	end
	fitForMobile()
	track(screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitForMobile))

	minBtn.MouseButton1Click:Connect(function() setOpen(false) end)

	local toggleKey = cfg.ToggleKey
	if toggleKey then
		track(UserInput.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == toggleKey then setOpen(not isOpen) end
		end))
	end
	function window:SetToggleKey(k) toggleKey = k end

	do
		local startPos
		local moved = false
		local lastToggle = 0
		bindDrag(openButton,
			function()
				moved = false
				startPos = openButton.Position
			end,
			function(d)
				if d.Magnitude > 6 then moved = true end
				if moved then
					local s = math.max(scale.Scale, 0.01)
					openButton.Position = UDim2.new(
						startPos.X.Scale, startPos.X.Offset + d.X / s,
						startPos.Y.Scale, startPos.Y.Offset + d.Y / s
					)
				end
			end,
			function()
				if not moved and os.clock() - lastToggle > 0.25 then
					lastToggle = os.clock()
					setOpen(not isOpen)
				end
			end
		)
	end

	makeDraggable(dragHandle, main, function() restPos = main.Position end)
	makeDraggable(sideDragHandle, main, function() restPos = main.Position end)

	local grip = New("TextButton", main, {
		Size = UDim2.fromOffset(26, 26),
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -5),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 30,
	})
	local GRIP_COLOR = Color3.fromRGB(196, 200, 212)
	local gripLines = {}
	for _, spec in ipairs({ { w = 6, off = 3 }, { w = 11, off = 7 }, { w = 16, off = 11 } }) do
		local ln = New("Frame", grip, {
			Size = UDim2.fromOffset(spec.w, 2),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -spec.off, 1, -spec.off),
			BackgroundColor3 = GRIP_COLOR,
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Rotation = -45,
			ZIndex = 31,
		})
		New("UICorner", ln, { CornerRadius = UDim.new(1, 0) })
		gripLines[#gripLines + 1] = ln
	end
	grip.MouseEnter:Connect(function()
		for _, l in ipairs(gripLines) do tween(l, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 255, 255) }) end
	end)
	grip.MouseLeave:Connect(function()
		for _, l in ipairs(gripLines) do tween(l, 0.12, { BackgroundColor3 = GRIP_COLOR }) end
	end)
	local setCollapsed
	local collapsed = false
	do
		local rSize
		bindDrag(grip,
			function() rSize = main.Size end,
			function(d)
				local s = math.max(scale.Scale, 0.01)
				local cam = workspace.CurrentCamera
				local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
				local tabCount = math.max(#tabs, 1)
				local tabsHeight = tabCount * 42 + math.max(tabCount - 1, 0) * 6
				local willCollapse = (rSize.X.Offset + d.X / s) < 480
				local minH = (willCollapse or collapsed)
					and (86 + tabsHeight + 80 + 14)
					or  (108 + tabsHeight + 46 + 14)
				local newW = math.clamp(rSize.X.Offset + d.X / s, 300, math.max(300, (vp.X - 32) / s))
				local newH = math.clamp(rSize.Y.Offset + d.Y / s, minH, math.max(minH, (vp.Y - 32) / s))
				main.Size = UDim2.fromOffset(newW, newH)
				if newW < 480 and setCollapsed then
					setCollapsed(true)
				end
			end,
			nil
		)
	end

	setCollapsed = function(state)
		if (not state) and main.AbsoluteSize.X < 480 then return end
		if collapsed == state then return end
		collapsed = state
		local w = collapsed and SB_CLOSED or SB_OPEN

		tween(sidebar, 0.24, { Size = UDim2.new(0, w, 1, 0) }, Enum.EasingStyle.Quint)
		tween(divider, 0.24, { Position = UDim2.fromOffset(w, 0) }, Enum.EasingStyle.Quint)
		tween(content, 0.24, {
			Position = UDim2.fromOffset(w + 1, 0),
			Size = UDim2.new(1, -(w + 1), 1, 0),
		}, Enum.EasingStyle.Quint)

		tween(logo, 0.24, {
			Position = collapsed and UDim2.new(0.5, -19, 0, 2) or UDim2.fromOffset(0, 2),
		}, Enum.EasingStyle.Quint)
		tween(collapseBtn, 0.24, {
			AnchorPoint = collapsed and Vector2.new(0.5, 0.5) or Vector2.new(1, 0.5),
			Position = collapsed and UDim2.new(0.5, 0, 0.5, 0) or UDim2.new(1, -10, 0.5, 0),
			Size = collapsed and UDim2.fromOffset(36, 30) or UDim2.fromOffset(32, 30),
		}, Enum.EasingStyle.Quint)
		tween(colIcon, 0.24, { Rotation = collapsed and 180 or 0 }, Enum.EasingStyle.Quint)

		tween(tabContainer, 0.24, {
			Position = collapsed and UDim2.fromOffset(6, 82) or UDim2.fromOffset(8, 104),
			Size = collapsed and UDim2.new(1, -12, 1, -172) or UDim2.new(1, -16, 1, -156),
		}, Enum.EasingStyle.Quint)

		brandText.Visible = not collapsed
		wsLabel.Visible = not collapsed
		profilePill.Visible = not collapsed
		collapsedAvatar.Visible = collapsed

		for _, t in ipairs(tabs) do
			tween(t._label, 0.14, { TextTransparency = collapsed and 1 or 0 })
			tween(t._icon, 0.24, {
				Position = collapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 20, 0.5, 0),
			}, Enum.EasingStyle.Quint)
		end
	end
	collapseBtn.MouseButton1Click:Connect(function()
		if isCollapseLocked() then return end
		setCollapsed(not collapsed)
	end)
	task.defer(updateCollapseVisual)

	local sideScrubbing, sideScrubInput = false, nil
	local function moveSidePill(tab, animate)
		if not sidePill or not tab or not tab._btn then return end
		local k = logicalFactor(window)
		local btn = tab._btn
		local targetY
		if btn.AbsoluteSize.Y > 0 then
			targetY = math.floor((btn.AbsolutePosition.Y - tabContainer.AbsolutePosition.Y) / k + 0.5)
		else
			local idx = 1
			for i, t in ipairs(tabs) do
				if t == tab then idx = i; break end
			end
			targetY = 4 + (idx - 1) * (42 + 6)
		end
		sidePill.Visible = true
		if animate then
			tween(sidePill, 0.28, { Position = UDim2.fromOffset(4, targetY), Size = UDim2.new(1, -8, 0, 42) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			sidePill.Position = UDim2.fromOffset(4, targetY)
			sidePill.Size = UDim2.new(1, -8, 0, 42)
		end
	end

	track(tabContainer:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		if activeTab then moveSidePill(activeTab, false) end
	end))
	track(tabContainer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if activeTab then moveSidePill(activeTab, false) end
	end))

	local function selectTab(tab, animate, fromScrub)
		if activeTab == tab then
			if not fromScrub then moveSidePill(tab, animate) end
			return
		end
		local prev = activeTab
		activeTab = tab
		heading.Text = tab._name
		description.Text = tab._desc or ""
		if animate then
			heading.TextTransparency = 0.72
			heading.Position = UDim2.fromOffset(0, 6)
			tween(heading, 0.26, { TextTransparency = 0, Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			description.TextTransparency = 0.80
			tween(description, 0.28, { TextTransparency = 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		else
			heading.TextTransparency = 0
			heading.Position = UDim2.fromOffset(0, 0)
			description.TextTransparency = 0
		end
		for _, t in ipairs(tabs) do
			local on = t == tab
			if on then
				t:_show(animate)
				if t._layoutSubs then task.defer(t._layoutSubs) end
			elseif t == prev then
				t:_hide(animate)
			else
				t:_hide(false)
			end
			tween(t._btn, 0.16, { BackgroundTransparency = 1 })
			tween(t._stroke, 0.15, { Transparency = 1 })
			tween(t._label, 0.18, { TextColor3 = on and THEME.onAccent or THEME.subtext }, Enum.EasingStyle.Quint)
			setIconColor(t._icon, t._iconProp, on and THEME.onAccent or THEME.subtext, 0.18)
		end
		if not fromScrub then
			moveSidePill(tab, animate)
		end
	end

	local function setSideScrubVisual(active)
		if not sidePill then return end
		if active then
			tween(sidePill, 0.14, { BackgroundTransparency = 0.11 }, Enum.EasingStyle.Quint)
			tween(sidePillStroke, 0.14, {
				Color = Color3.fromRGB(190, 232, 245),
				Transparency = 0.05,
				Thickness = 1.45,
			}, Enum.EasingStyle.Quint)
		else
			tween(sidePill, 0.22, { BackgroundTransparency = 0.14 }, Enum.EasingStyle.Quint)
			tween(sidePillStroke, 0.22, {
				Color = Color3.fromRGB(224, 228, 238),
				Transparency = 0.22,
				Thickness = 1.1,
			}, Enum.EasingStyle.Quint)
		end
	end

	local function updateSideScrub(screenPos)
		if not sidePill or #tabs == 0 then return end
		local containerY = tabContainer.AbsolutePosition.Y
		local maxBottom = 4 + (#tabs - 1) * (42 + 6)
		local relY = (screenPos.Y - containerY) / logicalFactor(window)
		local clampedY = math.clamp(relY - 21, 4, maxBottom)
		sidePill.Visible = true
		tween(sidePill, 0.06, {
			Position = UDim2.fromOffset(4, clampedY),
			Size = UDim2.new(1, -8, 0, 42),
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		local best, bestDist
		for _, t in ipairs(tabs) do
			if t._btn and t._btn.AbsoluteSize.Y > 0 then
				local center = t._btn.AbsolutePosition.Y + t._btn.AbsoluteSize.Y * 0.5
				local d = math.abs(screenPos.Y - center)
				if not bestDist or d < bestDist then
					best, bestDist = t, d
				end
			end
		end
		if best and best ~= activeTab then
			selectTab(best, true, true)
		end
	end

	local function clearSideTraces()
		for _, t in ipairs(tabs) do
			if t._btn then
				t._btn.BackgroundTransparency = 1
			end
		end
	end
	local function beginSideScrub(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		sideScrubbing = true
		sideScrubInput = input
		clearSideTraces()
		setSideScrubVisual(true)
		updateSideScrub(input.Position)
	end

	tabContainer.InputBegan:Connect(beginSideScrub)
	track(UserInput.InputChanged:Connect(function(input)
		if not sideScrubbing then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input == sideScrubInput then
			updateSideScrub(input.Position)
		end
	end))
	track(UserInput.InputEnded:Connect(function(input)
		if not sideScrubbing then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input == sideScrubInput then
			sideScrubbing = false
			sideScrubInput = nil
			clearSideTraces()
			setSideScrubVisual(false)
			if activeTab then
				moveSidePill(activeTab, true)
			end
		end
	end))

	function window:Tab(name, icon, desc)
		local tab = buildPage(pages, window, 0)
		tab._name = name or "Tab"
		tab._default = creatingDefaults
		tab._desc = desc or ""
		local btn = New("TextButton", tabList, {
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundColor3 = THEME.accent,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = creatingDefaults and (10000 + #tabs) or (#tabs + 1),
		})
		New("UICorner", btn, { CornerRadius = UDim.new(0, 6) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.accentDim,
			Thickness = 1,
			Transparency = 1,
		})
		local ic, prop = makeIcon(btn, icon or "•", 15, THEME.subtext, {
			Position = UDim2.new(0, 20, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
		})
		local label = New("TextLabel", btn, {
			Size = UDim2.new(1, -46, 1, 0),
			Position = UDim2.fromOffset(38, 0),
			BackgroundTransparency = 1,
			Text = name or "Tab",
			Font = FONT,
			TextSize = 13,
			TextColor3 = THEME.subtext,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		tab._btn, tab._stroke, tab._label, tab._icon, tab._iconProp = btn, stroke, label, ic, prop
		tabs[#tabs + 1] = tab

		local tabHoverGrad = gradient(btn, THEME.accentDim, THEME.cardHover, 0)
		tabHoverGrad.Offset = Vector2.new(-0.3, 0)
		btn.MouseEnter:Connect(function()
			if not sideScrubbing and activeTab ~= tab then
				tabHoverGrad.Color = ColorSequence.new(Color3.fromRGB(58, 60, 68), Color3.fromRGB(22, 23, 27))
				tabHoverGrad.Offset = Vector2.new(-0.4, 0)
				tween(btn, 0.16, { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0 })
				tween(tabHoverGrad, 0.30, { Offset = Vector2.new(0.15, 0) })
				tween(label, 0.14, { TextColor3 = THEME.text })
				setIconColor(ic, prop, THEME.accentBright, 0.14)
			else
				tween(tabHoverGrad, 0.28, { Rotation = 25 })
			end
		end)
		btn.MouseLeave:Connect(function()
			if activeTab ~= tab then
				tween(btn, 0.18, { BackgroundTransparency = 1 })
				tween(tabHoverGrad, 0.22, { Offset = Vector2.new(-0.3, 0) })
				tween(label, 0.14, { TextColor3 = THEME.subtext })
				setIconColor(ic, prop, THEME.subtext, 0.14)
			else
				tween(tabHoverGrad, 0.25, { Rotation = 0 })
			end
		end)
		btn.InputBegan:Connect(beginSideScrub)
		btn.MouseButton1Click:Connect(function()
			if not sideScrubbing then selectTab(tab, true) end
		end)
		if not creatingDefaults and (not activeTab or activeTab._default) then selectTab(tab, false) end
		return tab
	end

	window:SetStatus("Ready.")
	creatingDefaults = true

	local settingsTab = window:Tab("Settings", "settings", "Preferences and keybinds")
	local generalSub = settingsTab:SubTab("General", "settings")
	local giftingSub = settingsTab:SubTab("Gifting", "items")

	if _G.GlobalRobuxBalanceRaw == nil then _G.GlobalRobuxBalanceRaw = "10,000" end
	if _G.PlusDiscountEnabled == nil then _G.PlusDiscountEnabled = true end

	local function formatGiftingNumber(value)
		local digits = tostring(value or ""):gsub("%D", "")
		local number = tonumber(digits) or 0
		local formatted = tostring(number)
		while true do
			local count
			formatted, count = formatted:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
			if count == 0 then break end
		end
		return formatted
	end

	_G.GlobalRobuxBalanceRaw = formatGiftingNumber(_G.GlobalRobuxBalanceRaw)
	giftingSub:Section("Balance Setting", "wallet")
	giftingSub:Description("Set the balance value and Plus discount preference used by your script.")
	local giftingBalanceBox = giftingSub:TextBox("Robux Amount", _G.GlobalRobuxBalanceRaw, function(value)
		_G.GlobalRobuxBalanceRaw = formatGiftingNumber(value)
	end, { Icon = "coins" })

	local formattingGiftingBalance = false
	giftingBalanceBox:GetPropertyChangedSignal("Text"):Connect(function()
		if formattingGiftingBalance then return end
		local raw = giftingBalanceBox.Text
		local formatted = formatGiftingNumber(raw)
		_G.GlobalRobuxBalanceRaw = formatted
		if raw ~= formatted then
			formattingGiftingBalance = true
			local cursor = giftingBalanceBox.CursorPosition
			giftingBalanceBox.Text = formatted
			if cursor and cursor >= 0 then
				giftingBalanceBox.CursorPosition = math.min(#formatted + 1, cursor + (#formatted - #raw))
			end
			formattingGiftingBalance = false
		end
	end)

	giftingSub:Toggle("Plus Discount", _G.PlusDiscountEnabled, function(enabled)
		_G.PlusDiscountEnabled = enabled
	end)

	local purchaseSpoofOn = false
	giftingSub:Section("Purchase Sheet", "zap")
	giftingSub:Description("Route purchase prompts through the spoofed sheet using the balance above.")
	giftingSub:Toggle("Enable purchase spoof", true, function(on)
		purchaseSpoofOn = on
		if on then
			startPurchaseSpoof()
		else
			pcall(function()
				local f = game:GetService("CoreGui"):FindFirstChild("FoundationOverlay", true)
				if f then f:Destroy() end
			end)
		end
	end)

	env.__SyntaxCorpsRefreshGifting = function()
		if giftingBalanceBox and giftingBalanceBox.Parent then
			formattingGiftingBalance = true
			giftingBalanceBox.Text = _G.GlobalRobuxBalanceRaw
			formattingGiftingBalance = false
		end
	end

	-- Start the spoof immediately at load, matching the original script's always-on behavior
	purchaseSpoofOn = true
	startPurchaseSpoof()

	generalSub:Section("General", "settings")
	generalSub:Description("UI library " .. tostring(CONFIG.Version))
	generalSub:Keybind("Toggle UI key", toggleKey, function(key)
		window:SetToggleKey(key)
	end, nil, { Flag = "ui_toggle_key" })
	generalSub:Toggle("Floating button", true, function(on)
		floatingEnabled = on
		openButton.Visible = (not isOpen) and on
	end, { Flag = "ui_floating_button" })
	generalSub:Section("Danger zone", "alert")
	generalSub:Button("Unload script", function() Library:Destroy() end, "x")

	creatingDefaults = false
	if not activeTab then selectTab(settingsTab, false) end

	return window
end

------------------------------------------------------------------------
-- Library exports
------------------------------------------------------------------------
Library.Theme = THEME
Library.Config = CONFIG
Library.Flags = FLAGS
Library.Version = CONFIG.Version

function Library:GetIconNames()
	local out, seen = {}, {}
	local sized = type(RAYFIELD_ICONS) == "table" and (RAYFIELD_ICONS["48px"] or RAYFIELD_ICONS) or nil
	if type(sized) == "table" then
		for k in pairs(sized) do
			if type(k) == "string" and not seen[k] then seen[k] = true; out[#out + 1] = k end
		end
	end
	for k in pairs(VECTOR_ICONS) do
		if not seen[k] then seen[k] = true; out[#out + 1] = k end
	end
	table.sort(out)
	return out
end

function Library:HasIcon(name)
	local key = tostring(name or ""):lower()
	return getRayfieldIcon(key) ~= nil or VECTOR_ICONS[key] ~= nil
end

function Library:SearchIcons(query)
	query = tostring(query or ""):lower()
	local found = {}
	for _, n in ipairs(Library:GetIconNames()) do
		if n:lower():find(query, 1, true) then found[#found + 1] = n end
	end
	return found
end

local function cleanName(n)
	local s = tostring(n or ""):gsub("[^%w_%- ]", ""):gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then s = "default" end
	return s
end

function Library:CreateConfig(folder)
	folder = cleanName(folder or "SyntXUI")
	local HttpService = game:GetService("HttpService")
	local canFile = typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function"
	if canFile and typeof(isfolder) == "function" and typeof(makefolder) == "function" then
		pcall(function()
			if not isfolder(folder) then makefolder(folder) end
		end)
	end
	local function path(name) return folder .. "/" .. name .. ".json" end
	local mem = {}
	local cfg = {}

	function cfg:Snapshot()
		local data = {}
		for flag, el in pairs(FLAGS) do
			local ok, v = pcall(el.get)
			if ok and v ~= nil then data[flag] = v end
		end
		return data
	end

	function cfg:Apply(data)
		local applied = 0
		for flag, v in pairs(type(data) == "table" and data or {}) do
			local el = FLAGS[flag]
			if el and pcall(el.set, v) then applied += 1 end
		end
		return applied
	end

	function cfg:Save(name)
		local n = cleanName(name)
		local ok, json = pcall(HttpService.JSONEncode, HttpService, cfg:Snapshot())
		if not ok then return false, n end
		mem[n] = json
		if canFile then pcall(writefile, path(n), json) end
		return true, n
	end

	function cfg:Load(name)
		local n = cleanName(name)
		local json = mem[n]
		if canFile and isfile(path(n)) then
			local ok, content = pcall(readfile, path(n))
			if ok then json = content end
		end
		if not json then return false, n end
		local ok, data = pcall(HttpService.JSONDecode, HttpService, json)
		if not ok then return false, n end
		cfg:Apply(data)
		return true, n
	end

	function cfg:List()
		local seen, names = {}, {}
		local function add(n)
			if n and n ~= "" and not seen[n] then
				seen[n] = true
				names[#names + 1] = n
			end
		end
		for n in pairs(mem) do add(n) end
		if canFile and typeof(listfiles) == "function" then
			local ok, files = pcall(listfiles, folder)
			if ok and type(files) == "table" then
				for _, p in ipairs(files) do add(string.match(p, "([^/\\]+)%.json$")) end
			end
		end
		table.sort(names)
		return names
	end

	function cfg:Delete(name)
		local n = cleanName(name)
		mem[n] = nil
		if canFile and typeof(delfile) == "function" and isfile(path(n)) then
			pcall(delfile, path(n))
		end
		return true
	end

	return cfg
end

function Library:Destroy()
	pcall(env.__SyntaxCorpsCleanup)
	screen:Destroy()
end

pcall(function() getgenv().SyntaxCorpsUI = Library end)
return Library
