# SyntX-UI Tutorial

This guide shows how to build a script UI with SyntX-UI. Every example uses the same loader line, so you can copy any snippet into a script and run it.

## Contents

1. Load the library
2. Create a window
3. Tabs and sub-tabs
4. Elements
5. Reading and setting values (flags)
6. Icons
7. Status messages
8. Saving settings (configs and loadouts)
9. Theme
10. Controlling the window
11. Errors inside callbacks
12. Built-in Settings tab
13. Full example

---

## 1. Load the library

```lua
local Lib = loadstring(game:HttpGet("https://raw.githubusercontent.com/xkyrosc/SyntX-UI/refs/heads/main/SyntXUI.lua"))()
```

`Lib` is the library table. Everything else starts from it.

## 2. Create a window

```lua
local win = Lib:Window({
	Title = "My Script",
	ToggleKey = Enum.KeyCode.RightShift,
	Width = 780,
	Height = 500,
})
```

| Option | Meaning |
| --- | --- |
| `Title` | Text shown at the top of the sidebar. |
| `ToggleKey` | Key that opens and closes the window. Optional. |
| `Width`, `Height` | Starting size of the window in pixels. Optional. |

A short form also works: `Lib:Window("My Script")`.

The window opens with a floating button. The button hides while the window is open.

## 3. Tabs and sub-tabs

Tabs appear down the left sidebar. Each tab has a name, an icon, and an optional description shown under the title.

```lua
local main = win:Tab("Main", "interface", "Everyday controls")
```

If a tab needs several groups, add sub-tabs. Sub-tabs can nest as deep as you need.

```lua
local farm = main:SubTab("Farm", "action")
local shop = main:SubTab("Shop", "items")
local deep = farm:SubTab("Advanced", "settings")
```

**Rule:** a page holds either elements or sub-tabs, not both. Once a page has a sub-tab, elements added directly to it are hidden. Add elements to a sub-tab instead.

**Built-in tabs:** the Settings tab is created automatically, always stays last, and cannot be removed.

## 4. Elements

Every element is added to a tab or sub-tab. Most take an optional `opts` table. The `Flag` option (see section 5) makes an element savable.

### Section

A heading row, optionally with an icon and a badge.

```lua
local s = farm:Section("Automation", "action", "New")
s:SetBadge("Beta")
s:SetTitle("Auto")
```

### Description

A line of text.

```lua
local d = farm:Description("Turn things on below.")
d:SetText("Updated text")
```

### Spacer and Divider

```lua
farm:Spacer(8)   -- empty space, height in pixels
farm:Divider()   -- thin line
```

### Button

```lua
farm:Button("Collect all", function()
	print("pressed")
end, "check")
```

The last argument is an optional icon. The returned object has `SetText`.

### SplitButton

Two buttons side by side. The left one is the primary button.

```lua
farm:SplitButton("Start", function() end, "Stop", function() end, "action", "x")
```

### Toggle

```lua
local t = farm:Toggle("Auto collect", true, function(on)
	print("on:", on)
end, { Flag = "auto_collect" })

t:Set(false)          -- change the value and run the callback
t:Set(true, true)     -- change silently (no callback)
print(t:Get())        -- current value
```

### Slider

```lua
local sl = farm:Slider("Speed", 1, 10, 5, function(v)
	print("speed:", v)
end, 1, { Flag = "speed" })   -- min, max, default, callback, step

sl:Set(8)
print(sl:Get())
```

### Dropdown

Options are strings, or tables with a `Text` and an `Icon`.

```lua
local dd = farm:Dropdown("Target", {
	"Nearest",
	{ Text = "Strongest", Icon = "stats" },
	{ Text = "Weakest", Icon = "alert" },
}, "Nearest", function(value)
	print(value)
end, {
	Flag = "target",
	Searchable = true,   -- adds a search box
	MaxVisible = 6,      -- rows shown before the list scrolls
	Icon = "interface",  -- icon shown in the header when nothing else is picked
})

dd:Get()                  -- selected value
dd:Set("Weakest")         -- change the selection
dd:SetOptions({ "A", "B" }) -- replace the option list
```

For multiple selection, set `Multi = true`. Then `Get` and the callback receive a list of values.

```lua
farm:Dropdown("Items", { "Potion", "Scroll", "Gem" }, nil, function(list)
	print(table.concat(list, ", "))
end, { Multi = true, Flag = "items" })
```

You can also set per-option icons with `opts.Icons`, a table mapping option text to icon name.

### TextBox

```lua
local box = farm:TextBox("Type a name...", "", function(text, enterPressed)
	if enterPressed then print("entered:", text) end
end, {
	Icon = "profile",          -- icon inside the box
	Flag = "player_name",
	SideIcon = "action",       -- optional button on the right
	SideCallback = function(box) print(box.Text) end,
})

print(box.Text)
```

The callback runs when the box loses focus, with the text and whether Enter was pressed. `TextBox` returns the Roblox `TextBox` itself, so you can read `box.Text` directly.

### NumberInput

A number box with `-` and `+` buttons.

```lua
local n = farm:NumberInput("Amount", 10, 0, 100, 5, function(v)
	print(v)
end, { Flag = "amount" })   -- default, min, max, step

n:Set(50)
print(n:Get())
```

### RangeSlider

Two handles on one track, for a low and a high value.

```lua
local r = farm:RangeSlider("Level range", 1, 50, 5, 20, function(lo, hi)
	print(lo, hi)
end, 1, { Flag = "level_range" })   -- min, max, low, high, callback, step

local lo, hi = r:Get()
r:Set(10, 30)
```

### Segmented

A row of buttons where exactly one is selected, like a mode picker.

```lua
local mode = farm:Segmented("Mode", { "Easy", "Normal", "Hard" }, "Normal", function(name)
	print(name)
end, { Flag = "mode" })

mode:Set("Hard")
print(mode:Get())
```

### Keybind

Click the key box to rebind. The `onPress` function runs when that key is pressed.

```lua
local kb = farm:Keybind("Quick action", Enum.KeyCode.F, function(key)
	print("bound to", key.Name)
end, function()
	print("F pressed")
end, { Flag = "quick_key" })

kb:Get()
kb:Set(Enum.KeyCode.G)
```

Press Escape while rebinding to cancel.

### DataTable

Rows of data, each as a card with its own action buttons.

```lua
local table_
table_ = farm:DataTable({ "Name", "Level", "Status" }, {
	{ "Alpha", "Level 3", "Active" },
	{ "Beta", "Level 7", "Archived" },
}, {
	{ Text = "View", Callback = function(row, index)
		print(row[1])
	end },
	{ Text = "Remove", Danger = true, Callback = function(row, index)
		local data = table_:GetRows()
		table.remove(data, index)
		table_:SetRows(data)
	end },
})
```

- The first item of each row is the title. The other items are shown as details, labelled by the matching column name.
- `SetRows(list)` replaces the rows, and `GetRows()` returns them.
- Declare the variable before the call (as above) if an action callback needs to use it.

### LoadoutManager

A ready-made panel for saving, loading and deleting named configs. See section 8.

```lua
farm:LoadoutManager(cfg, { Title = "Loadout" })
```

## 5. Reading and setting values (flags)

Add `Flag = "name"` to any element to make its value part of your config. Flags have to be unique within your script.

```lua
farm:Toggle("Auto collect", true, function(on) end, { Flag = "auto_collect" })

-- Read or change it from anywhere:
Lib.Flags.auto_collect.get()
Lib.Flags.auto_collect.set(false)
```

Use the element's own `Get` and `Set` when you already have the element.

## 6. Icons

Icons are set by name anywhere an `icon` argument is accepted. Three kinds work:

- **Built-in names:** `trading`, `inventory`, `settings`, `profile`, `action`, `chat`, `items`, `pets`, `stats`, `interface`, `check`, `alert`. These work even offline.
- **Lucide names** from Rayfield's icon set, such as `home`, `zap`, `gem`, `arrow-left-right`.
- **Asset or image links:** `"rbxassetid://..."` or a `http` URL.

Helpers to find names:

```lua
print(Lib:HasIcon("zap"))             -- true or false
print(#Lib:GetIconNames())            -- every available name
for _, name in ipairs(Lib:SearchIcons("arrow")) do print(name) end
```

Dropdowns set their header icon from the selected option's icon automatically.

## 7. Status messages

The status bar at the bottom of the window shows a message.

```lua
win:SetStatus("Saved.")                          -- green
win:SetStatus("Something went wrong.", Lib.Theme.danger)
win:SetStatus("Check your input.", Lib.Theme.warn)
```

## 8. Saving settings (configs and loadouts)

Create a config store once. The name is the folder used when the executor can write files.

```lua
local cfg = Lib:CreateConfig("MyScript")

cfg:Save("default")                 -- returns ok, savedName
cfg:Load("default")                 -- returns ok
cfg:Delete("default")
print(cfg:List())                   -- list of saved names

local snapshot = cfg:Snapshot()     -- table of every flagged value
cfg:Apply(snapshot)                 -- puts the values back; returns how many applied
```

Only elements with a `Flag` are saved. If the executor has no file functions, configs stay in memory for the session.

To put the loader on a tab, pass the config to `LoadoutManager`.

```lua
local profiles = win:Tab("Profiles", "profile", "Save and load")
profiles:LoadoutManager(cfg, { Title = "Loadout" })
```

## 9. Theme

Change colors before you create the window.

```lua
Lib.Theme.accent = Color3.fromRGB(120, 180, 255)
Lib.Theme.success = Color3.fromRGB(90, 220, 140)
local win = Lib:Window("My Script")
```

Common keys: `bg`, `card`, `cardHover`, `stroke`, `accent`, `accentBright`, `text`, `subtext`, `muted`, `danger`, `success`, `warn`.

## 10. Controlling the window

```lua
win:Open()
win:Close()
win:Toggle()
win:SetToggleKey(Enum.KeyCode.Insert)
win:Destroy()        -- remove the window
Lib:Destroy()        -- remove the window and stop everything the library started
```

`win.Gui` is the main window frame if you need to change its appearance directly.

## 11. Errors inside callbacks

Every callback runs safely. If it errors, the error appears in the status bar in red, and the rest of the UI keeps working.

## 12. Built-in Settings tab

The Settings tab is created for you and is always last. Its General sub-tab has:

- Toggle UI key (click to rebind)
- Floating button (show or hide the floating open button)
- Unload script (removes the UI)

You do not need to add anything to it.

## 13. Full example

`Example.lua` in this package uses every element above across six tabs. Start there and copy the parts you need.
