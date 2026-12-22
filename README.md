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
