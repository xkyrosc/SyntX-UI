--[[
	Syntax Corps UI Library  (v2)

	Tabs live in the left sidebar. Any tab or sub-tab can hold elements OR more
	sub-tabs, nested as deep as you like.

	local Lib = loadstring(readfile("SyntaxCorpsUI.lua"))()
	local win = Lib:Window({ Title = "Syntax Corps", ToggleKey = Enum.KeyCode.RightShift })

	local trading = win:Tab("Trading", "⇄")             -- glyph or "rbxassetid://..."
	local partner = trading:SubTab("Partner", "☺")      -- sub-tab of a tab
	local advanced = partner:SubTab("Advanced", "⚙")    -- sub-tab of a sub-tab (and so on)

	partner:Section("Partner", "☺")
	partner:Description("Sits at a trade table.")
	partner:TextBox("Roblox username", "", function(text) end, { Icon = "@", SideIcon = "⇄", SideCallback = function(box) end })
	partner:SplitButton("Spawn", function() end, "Despawn", function() end, "+")
	partner:Toggle("Join notification", true, function(on) end)
	local limit = partner:Section("Trade limit", "◔", "0 / 5")   -- limit:SetBadge("1 / 5")
	partner:Slider("Amount", 1, 10, 5, function(v) end)
	partner:Dropdown("Sea", { "First", "Second", "Third" }, "Second", function(v) end)
	partner:Keybind("Quick spawn", Enum.KeyCode.F, function(key) end, function() print("pressed") end)
	partner:Button("Force reset", function() end, "↻")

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
	bg          = Color3.fromRGB(16, 17, 24),
	header      = Color3.fromRGB(20, 21, 32),
	card        = Color3.fromRGB(25, 26, 39),
	cardHover   = Color3.fromRGB(36, 38, 56),
	cardDeep    = Color3.fromRGB(13, 14, 20),
	stroke      = Color3.fromRGB(40, 42, 58),
	strokeSoft  = Color3.fromRGB(68, 66, 112),
	accent      = Color3.fromRGB(134, 112, 238),
	accentDim   = Color3.fromRGB(92, 78, 180),
	accentHover = Color3.fromRGB(156, 136, 248),
	accentDown  = Color3.fromRGB(108, 90, 206),
	onAccent    = Color3.fromRGB(246, 244, 255),
	text        = Color3.fromRGB(236, 238, 248),
	subtext     = Color3.fromRGB(146, 152, 178),
	muted       = Color3.fromRGB(98, 102, 124),
	danger      = Color3.fromRGB(212, 68, 88),
	success     = Color3.fromRGB(96, 214, 140),
	warn        = Color3.fromRGB(248, 190, 92),
	openBg      = Color3.fromRGB(26, 27, 42),
	openBgHover = Color3.fromRGB(38, 40, 62),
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

-- icon: glyph string, or "rbxassetid://..." for an image. returns (instance, colorPropertyName)
local function makeIcon(parent, icon, size, color, props)
	icon = icon or ""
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
	New("UICorner", f, { CornerRadius = UDim.new(0, 10) })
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

	function obj:Description(text)
		local scroll = getScroll()
		local lbl = New("TextLabel", scroll, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = text or "",
			Font = FONT, TextSize = 12,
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
		local chev = New("TextLabel", f, {
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			BackgroundTransparency = 1,
			Text = "›", Font = FONT_BOLD, TextSize = 20,
			TextColor3 = THEME.subtext,
		})
		cardHover(btn, f, stroke)
		btn.MouseEnter:Connect(function() tween(chev, 0.12, { Position = UDim2.new(1, -9, 0.5, 0), TextColor3 = THEME.text }) end)
		btn.MouseLeave:Connect(function() tween(chev, 0.12, { Position = UDim2.new(1, -12, 0.5, 0), TextColor3 = THEME.subtext }) end)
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
			New("UICorner", f, { CornerRadius = UDim.new(0, 10) })
			local stroke = New("UIStroke", f, {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = primary and THEME.accent or THEME.stroke, Thickness = 1,
			})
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
			New("TextLabel", f, {
				Size = UDim2.fromOffset(20, 20),
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				BackgroundTransparency = 1,
				Text = "›", Font = FONT_BOLD, TextSize = 20,
				TextColor3 = subColor,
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

	function obj:Toggle(text, default, callback)
		local scroll = getScroll()
		local state = default == true
		local f, stroke = card(scroll, 46)
		New("TextLabel", f, {
			Size = UDim2.new(1, -90, 1, 0),
			Position = UDim2.fromOffset(16, 0),
			BackgroundTransparency = 1,
			Text = text or "Toggle", Font = FONT, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local track = New("Frame", f, {
			Size = UDim2.fromOffset(46, 26),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			BackgroundColor3 = THEME.stroke,
			BorderSizePixel = 0,
		})
		New("UICorner", track, { CornerRadius = UDim.new(1, 0) })
		local knob = New("Frame", track, {
			Size = UDim2.fromOffset(20, 20),
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = THEME.subtext,
			BorderSizePixel = 0,
		})
		New("UICorner", knob, { CornerRadius = UDim.new(1, 0) })
		local btn = New("TextButton", f, {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		local function render(animate)
			local t = animate and 0.16 or 0
			tween(track, t, { BackgroundColor3 = state and THEME.accent or THEME.stroke })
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
		New("UICorner", f, { CornerRadius = UDim.new(0, 10) })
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
			New("UICorner", side, { CornerRadius = UDim.new(0, 10) })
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

	function obj:Slider(text, min, max, default, callback, step)
		local scroll = getScroll()
		min, max, step = min or 0, max or 100, step or 1
		local value = math.clamp(default or min, min, max)
		local f = card(scroll, 58)
		New("TextLabel", f, {
			Size = UDim2.new(0.6, 0, 0, 24),
			Position = UDim2.fromOffset(16, 6),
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

	function obj:Dropdown(text, options, default, callback)
		local scroll = getScroll()
		options = options or {}
		local selected = default or options[1] or "Select..."
		local HEAD = 46
		local f, stroke = card(scroll, HEAD)
		f.ClipsDescendants = true
		New("TextLabel", f, {
			Size = UDim2.new(0.5, 0, 0, HEAD),
			Position = UDim2.fromOffset(16, 0),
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
		local arrow = New("TextLabel", f, {
			Size = UDim2.fromOffset(20, HEAD),
			Position = UDim2.new(1, -30, 0, 0),
			BackgroundTransparency = 1,
			Text = "▾", Font = FONT_BOLD, TextSize = 12,
			TextColor3 = THEME.subtext,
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
	function obj:Keybind(text, default, onChange, onPress)
		local scroll = getScroll()
		local key = default
		local listening = false
		local f, stroke = card(scroll, 46)
		New("TextLabel", f, {
			Size = UDim2.new(1, -120, 1, 0),
			Position = UDim2.fromOffset(16, 0),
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
			tween(o._bg, 0.15, { BackgroundTransparency = on and 0 or 1 })
			tween(o._stroke, 0.15, { Transparency = on and 0 or 1 })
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
			New("UICorner", bar, { CornerRadius = UDim.new(0, 11) })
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
			BackgroundColor3 = THEME.cardHover,
			BackgroundTransparency = 1,
			BorderSizePixel = 0, AutoButtonColor = false, Text = "",
		})
		New("UICorner", btn, { CornerRadius = UDim.new(0, 8) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.strokeSoft, Thickness = 1, Transparency = 1,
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
		local ic, prop = makeIcon(inner, icon or "•", 14, THEME.subtext, { LayoutOrder = 1 })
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
			tween(btn, 0, { BackgroundTransparency = 0 })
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
	New("UICorner", main, { CornerRadius = UDim.new(0, 14) })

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
		Text = "—", Font = FONT_BOLD, TextSize = 14,
		TextColor3 = THEME.subtext,
		AutoButtonColor = false,
	})
	minBtn.MouseEnter:Connect(function() tween(minBtn, 0.12, { TextColor3 = THEME.text }) end)
	minBtn.MouseLeave:Connect(function() tween(minBtn, 0.12, { TextColor3 = THEME.subtext }) end)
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
		Text = "«", Font = FONT_BOLD, TextSize = 18,
		TextColor3 = THEME.subtext, AutoButtonColor = false,
	})
	collapseBtn.MouseEnter:Connect(function() tween(collapseBtn, 0.12, { TextColor3 = THEME.text }) end)
	collapseBtn.MouseLeave:Connect(function() tween(collapseBtn, 0.12, { TextColor3 = THEME.subtext }) end)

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
		Size = UDim2.new(1, -10, 0, 30),
		BackgroundColor3 = THEME.card,
		BorderSizePixel = 0,
	})
	New("UICorner", statusPill, { CornerRadius = UDim.new(0, 9) })
	New("UIStroke", statusPill, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local statusRing = New("Frame", statusPill, {
		Size = UDim2.fromOffset(14, 14),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		BackgroundTransparency = 1,
	})
	New("UICorner", statusRing, { CornerRadius = UDim.new(1, 0) })
	local statusRingStroke = New("UIStroke", statusRing, { Color = THEME.success, Thickness = 1.4 })
	local statusCheck = New("TextLabel", statusRing, {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "✓", Font = FONT_BOLD, TextSize = 9,
		TextColor3 = THEME.success,
	})
	local statusText = New("TextLabel", statusPill, {
		Size = UDim2.new(1, -40, 1, 0),
		Position = UDim2.fromOffset(32, 0),
		BackgroundTransparency = 1,
		Text = "Ready.", Font = FONT, TextSize = 12,
		TextColor3 = THEME.success,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	function window:SetStatus(text, color)
		color = color or THEME.success
		statusText.Text = tostring(text)
		tween(statusText, 0.15, { TextColor3 = color })
		tween(statusCheck, 0.15, { TextColor3 = color })
		tween(statusRingStroke, 0.15, { Color = color })
		statusCheck.Text = (color == THEME.danger or color == THEME.warn) and "!" or "✓"
	end

	local pages = New("Frame", content, {
		Position = UDim2.fromOffset(0, 38),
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
		tween(collapseBtn, 0.22, { Rotation = collapsed and 180 or 0 })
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
	function window:Notify(titleStr, text, duration, color)
		toastId += 1
		color = color or THEME.accent
		local t = New("CanvasGroup", toasts, {
			Size = UDim2.new(1, 0, 0, 58),
			BackgroundColor3 = THEME.header,
			BorderSizePixel = 0,
			GroupTransparency = 1,
			LayoutOrder = toastId,
		})
		New("UICorner", t, { CornerRadius = UDim.new(0, 10) })
		New("UIStroke", t, { Color = THEME.stroke, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		New("Frame", t, {
			Size = UDim2.new(0, 3, 1, -16),
			Position = UDim2.fromOffset(8, 8),
			BackgroundColor3 = color, BorderSizePixel = 0,
		})
		New("TextLabel", t, {
			Size = UDim2.new(1, -34, 0, 20),
			Position = UDim2.fromOffset(22, 9),
			BackgroundTransparency = 1,
			Text = tostring(titleStr or ""), Font = FONT_BOLD, TextSize = 13,
			TextColor3 = THEME.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		New("TextLabel", t, {
			Size = UDim2.new(1, -34, 0, 18),
			Position = UDim2.fromOffset(22, 29),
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
			tween(t._btn, 0.15, { BackgroundTransparency = on and 0 or 1 })
			tween(t._stroke, 0.15, { Transparency = on and 0 or 1 })
			tween(t._bar, 0.15, { BackgroundTransparency = on and 0 or 1 })
			tween(t._label, 0.15, { TextColor3 = on and THEME.text or THEME.subtext })
			tween(t._icon, 0.15, { [t._iconProp] = on and THEME.accent or THEME.subtext })
		end
	end

	function window:Tab(name, icon)
		local tab = buildPage(pages, window, 0)
		local btn = New("TextButton", tabList, {
			Size = UDim2.new(1, -4, 0, 42),
			BackgroundColor3 = THEME.card,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Text = "",
			LayoutOrder = #tabs + 1,
		})
		New("UICorner", btn, { CornerRadius = UDim.new(0, 10) })
		local stroke = New("UIStroke", btn, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = THEME.stroke, Thickness = 1, Transparency = 1,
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
		local ic, prop = makeIcon(btn, icon or "•", 16, THEME.subtext, {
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

-- Optional: Library:SetTheme({ accent = Color3.fromRGB(...), ... }) BEFORE creating the window.
function Library:SetTheme(t)
	for k, v in next, t do THEME[k] = v end
	openButton.BackgroundColor3 = THEME.openBg
	openStroke.Color = THEME.accentDim
end

pcall(function() getgenv().SyntaxCorpsUI = Library end)
return Library
