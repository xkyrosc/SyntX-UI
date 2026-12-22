# Syntax Corps UI (SyntX-UI)

A dark, mobile-friendly UI library for Roblox scripts. Sidebar tabs, sub-tabs that nest as deep as you want, toggles, sliders, dropdowns, keybinds, text boxes, notifications, and a status bar.

- Works on PC and mobile (the window scales down to fit small screens)
- Any [Lucide](https://lucide.dev) icon by name (loaded from Rayfield's icon list), with built-in fallback icons
- Draggable, resizable, collapsible sidebar, toggle key, floating open button

---

## Quick start

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()

local win = Lib:Window({
	Title = "My Script",
	ToggleKey = Enum.KeyCode.RightShift,
})

local main = win:Tab("Main", "home", "Main features")
main:Section("Hello", "sparkles")
main:Button("Click me", function()
	win:Notify("Hi", "You clicked the button", 3)
end)

win:Open()
```

A bigger example is in [`Example.lua`](Example.lua).

---

## Window

```lua
local win = Lib:Window({
	Title = "Syntax Corps",          -- window title
	Width = 780,                     -- optional, default 780
	Height = 500,                    -- optional, default 500
	ToggleKey = Enum.KeyCode.RightShift, -- optional, shows/hides the window
})
```

| Method | What it does |
| --- | --- |
| `win:Tab(name, icon, description)` | Adds a tab to the left sidebar. Returns a page. |
| `win:Open()` / `win:Close()` / `win:Toggle()` | Show / hide the window |
| `win:SetStatus(text, color)` | Changes the bottom status bar. `color` is optional, e.g. `Lib.Theme.warn` |
| `win:Notify(title, text, seconds, color)` | Shows a toast notification |
| `win:SetToggleKey(KeyCode)` | Changes the key that shows/hides the window |
| `win:Destroy()` | Removes this window |
| `Lib:Destroy()` | Removes the whole UI and disconnects everything |

---

## Tabs and sub-tabs

A **tab** (sidebar) or **sub-tab** is called a *page*. A page can hold elements directly **or** sub-tabs. Do not mix both on the same page.

```lua
-- Elements directly on a tab
local settings = win:Tab("Settings", "settings")
settings:Toggle("Sounds", true, function(on) end)

-- Tab with sub-tabs
local trading = win:Tab("Trading", "arrow-left-right")
local partner = trading:SubTab("Partner", "user")
local offer   = trading:SubTab("Offer", "package")

-- Sub-tabs inside a sub-tab (any depth)
local basic    = offer:SubTab("Basic", "gift")
local advanced = offer:SubTab("Advanced", "sliders-horizontal")

basic:Section("Basic options")
```

---

## Elements

All of these work on any tab or sub-tab. Callbacks are wrapped in `pcall`; an error shows in the status bar instead of breaking the UI.

### Section
```lua
local sec = page:Section("Title", "icon", "badge")  -- icon and badge are optional
sec:SetBadge("1 / 5")
sec:SetTitle("New title")
```

### Description / Label
```lua
local d = page:Description("Some helper text")
d:SetText("Updated text")
```

### Button
```lua
local b = page:Button("Text", function() print("clicked") end, "icon")
b:SetText("New text")
```

### SplitButton (two buttons side by side)
```lua
page:SplitButton("Spawn", function() end, "Despawn", function() end, "leftIcon", "rightIcon")
```

### Toggle
```lua
local t = page:Toggle("Text", true, function(on) print(on) end)
t:Set(false)        -- calls the callback
t:Set(false, true)  -- silent, does not call the callback
t:Get()
```

### TextBox
```lua
local box = page:TextBox("Placeholder", "default text", function(text, enterPressed) end, {
	Icon = "@",                     -- icon on the left (optional)
	SideIcon = "shuffle",           -- square button on the right (optional)
	SideCallback = function(box) box.Text = "Random" end,
})
```
Returns the actual `TextBox` instance.

### Slider
```lua
local s = page:Slider("Speed", 0, 100, 50, function(v) print(v) end, 1) -- min, max, default, callback, step
s:Get()
```

### Dropdown
```lua
local dd = page:Dropdown("Mode", { "Normal", "Fast", "Safe" }, "Normal", function(v) end)
dd:Get()
dd:Set("Fast")
dd:Set("Fast", true)        -- silent
dd:SetOptions({ "A", "B" })
```

### Keybind
```lua
local k = page:Keybind("Quick key", Enum.KeyCode.F,
	function(key) print("rebound to", key.Name) end,   -- when the user changes it
	function() print("pressed") end)                   -- when the key is pressed
k:Get()
k:Set(Enum.KeyCode.G)
```

### Divider / Spacer
```lua
page:Divider()
page:Spacer(10)
```

---

### Dropdown options

```lua
-- Single select (default)
page:Dropdown("Mode", { "Normal", "Fast" }, "Normal", function(v) end)

-- Options with their own icons, plus a search box and a limited height
page:Dropdown("Rarity", {
	{ Text = "Rare", Icon = "gem" },
	{ Text = "Legendary", Icon = "star" },
}, "Rare", function(v) end, { Searchable = true, MaxVisible = 6 })

-- Multi select: the callback and Get() receive a list of values
local zones = page:Dropdown("Zones", { "Forest", "Desert", "Snow" }, { "Forest" },
	function(list) end, { Multi = true })
zones:Get()                 -- { "Forest" }
```

The dropdown always shows a down arrow in its header and a check mark on the selected option, so you do not need to add icons. Per-option icons are optional. Options: `Icon` (header icon), `Icons` (map of option name to icon), `Multi`, `Searchable`, `MaxVisible` (default 6; longer lists scroll), `Flag`.

### Range slider

```lua
local r = page:RangeSlider("Level range", 1, 100, 10, 40, function(lo, hi) end, 1)
r:Get()                     -- lo, hi
r:Set(5, 50)                -- silent with a third argument: r:Set(5, 50, true)
```

### Number input

```lua
local n = page:NumberInput("Amount", 5, 0, 99, 1, function(v) end)
n:Get() / n:Set(10)
```

The box has `-` and `+` buttons. Typed values are clamped to min and max.

### Data table

```lua
local t = page:DataTable({ "Item", "Rarity", "Amount" }, {
	{ "Sword", "Rare", 3 },
	{ "Potion", "Common", 12 },
}, {
	{ Text = "Use", Callback = function(row, index) end },
	{ Text = "Drop", Danger = true, Callback = function(row, index) end },
})
t:SetRows({ ... })          -- replace the rows
```

The first column is the title. The other columns show as a detail line. Each action is a button on the right of the row.

## Config and loadouts

Give any element a `Flag` name and its value is saved and loaded with the config:

```lua
page:Toggle("Auto farm", false, function(on) end, { Flag = "autofarm" })
page:Slider("Speed", 0, 100, 50, function(v) end, 1, { Flag = "speed" })
```

Every element that takes a value supports `Flag`: Toggle, Slider, Dropdown, RangeSlider, NumberInput, TextBox and Keybind. Give each flag a unique name.

```lua
local cfg = Lib:CreateConfig("MyScript")   -- folder name for the saved files
cfg:Save("farm")                           -- returns true, "farm"
cfg:Load("farm")                           -- applies values and runs their callbacks
cfg:List()                                 -- names of saved configs
cfg:Delete("farm")
```

In executors that have `writefile`, configs are saved as JSON files in the folder. Elsewhere they stay in memory for the session. Loading runs each element's callback, so your script can react to the new values.

To let users manage loadouts in the UI, add a loadout manager. It has a picker, a name box, and Save, Load and Delete buttons:

```lua
page:LoadoutManager(cfg, { Title = "Loadout" })
```

## Icons

Wherever an icon is accepted you can pass:

1. **A Lucide icon name**, like `"home"`, `"zap"`, `"gem"`, `"paw-print"`, `"arrow-left-right"`, `"bar-chart-3"`. These come from Rayfield's icon list, which is loaded when the library starts.
2. **A built-in vector name** (works offline): trading, inventory, settings, profile, action, chat, items, pets, stats, interface, check, alert.
3. **An asset id**: `"rbxassetid://123456789"`
4. **A text glyph**: `"@"`, `"✎"`

If a name is not found, it is shown as plain text.

### Finding the right icon name

The full list is about 1,500 icons, so instead of a stale copy here, the library can list them for you:

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()

print(Lib:HasIcon("zap"))                              -- true / false
print(table.concat(Lib:SearchIcons("arrow"), ", "))    -- every icon with "arrow" in its name
setclipboard(table.concat(Lib:GetIconNames(), "\n"))   -- copy ALL icon names to your clipboard
```

- `Lib:GetIconNames()` returns every available icon name, sorted.
- `Lib:SearchIcons("text")` returns only the names that contain `text`.
- `Lib:HasIcon("name")` tells you if a name works.

To **see** what each icon looks like, browse the picture index: <https://github.com/latte-soft/lucide-roblox/blob/master/md/icon-index.md> (the same Lucide icons Rayfield uses; the name under each picture is what you pass). You can also search at <https://lucide.dev/icons>, but a few newer Lucide icons may not exist in Rayfield's list. Use `Lib:HasIcon` to check.

### A few common names

| Use | Name |
| --- | --- |
| Home / main | `home` |
| Settings | `settings`, `sliders-horizontal` |
| Player / profile | `user`, `users`, `circle-user` |
| Trading / swap | `arrow-left-right`, `repeat` |
| Items / inventory | `package`, `box`, `boxes`, `backpack`, `gem` |
| Actions | `zap`, `play`, `swords`, `target` |
| Chat | `message-circle`, `message-square` |
| Info / warnings | `info`, `alert-circle`, `alert-triangle`, `circle-check` |
| Misc | `star`, `heart`, `bell`, `bug`, `camera`, `calendar`, `clock`, `cloud`, `book`, `bookmark`, `bomb`, `bot` |

---

## Built-in tabs

Every window has a built-in Settings tab. You cannot remove them, and your own tabs always appear above them:

- **Settings** is always the last tab. It has the toggle key, a notifications switch, a floating button switch, Close UI, and Unload script.

The floating button is hidden while the window is open and shows again when it closes. The Settings tab can turn it off completely.

## Theme

Edit `Lib.Theme` **before** creating the window:

```lua
local Lib = loadstring(game:HttpGet("..."))()
Lib.Theme.bg = Color3.fromRGB(10, 14, 28)
Lib.Theme.accent = Color3.fromRGB(46, 122, 255)
local win = Lib:Window({ Title = "Blue UI" })
```

Keys: `bg, sidebar, header, card, cardHover, cardDeep, stroke, strokeSoft, accent, accentBright, accentDim, onAccent, text, subtext, muted, danger, success, warn`.

The floating open button is built when the library loads, so theme changes do not recolor it.

---

## Tips

- Run the script again and the old UI is removed automatically.
- Keep element callbacks short. Long work should go inside `task.spawn`.
- If you get a nil error on `win:Tab(...)`, check you used `:` (colon) and not `.` (dot).
- Hosting on GitHub: use the **raw** link (`raw.githubusercontent.com/...`). After you push an update, executors can cache the old file for a few minutes. Add `?v=2` to the end of the URL to force a refresh.

---

## Credits

- Icons are Lucide icons ([lucide.dev](https://lucide.dev)), loaded from the open-source icon list in [Rayfield](https://github.com/SiriusSoftwareLtd/Rayfield).
- Made by xkyrosc.
