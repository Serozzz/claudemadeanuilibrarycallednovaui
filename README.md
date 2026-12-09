# Nova UI

A small, modern Roblox UI library with [Lucide](https://lucide.dev) icons. One file, simple API.

- **Simple API:** every element is one line
- **Modern look:** rounded cards, sidebar with icons, animated toggles, live theming
- **Elements:** button, toggle, slider, dropdown (single and multi), input, keybind, color picker, progress bar, label, paragraph, divider
- **Extras:** notification types, confirm dialogs, config save/load, live accent and theme changes
- **Mobile friendly:** auto scaling, touch dragging, floating open button
- **Clean re-run:** running the script again removes the old window

> **Credit:** Nova UI was created by **[Claude](https://claude.ai)**, an AI assistant made by [Anthropic](https://www.anthropic.com). Please keep this credit if you fork or redistribute it.

---

## Quick start

```lua
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/Serozzz/claudemadeanuilibrarycallednovaui/refs/heads/main/NovaUI.lua"))()

local win = Nova.new({ Title = "My Hub", Icon = "sparkles" })
local tab = win:Tab("Main", "home")

tab:Toggle("Example", false, function(on) print("toggle:", on) end)
tab:Slider("Speed", 16, 100, 16, function(v) print("speed:", v) end)
tab:Button("Hello", function() win:Notify("Hi", "It works!", 3, "success") end, "smile")
```

See [`Example.lua`](Example.lua) for a script that uses every feature.

---

## Icons

Icons are [Lucide](https://lucide.dev), loaded through [latte-soft/lucide-roblox](https://github.com/latte-soft/lucide-roblox). Wherever an API takes an icon you can pass:

- a Lucide name: `"home"`, `"settings"`, `"trash-2"`
- a list of alternative names, tried in order: `{ "circle-check", "check-circle" }`
- an asset: `"rbxassetid://123"` or a number
- a table: `{ Image = "rbxassetid://123", Offset = Vector2.new(0, 0), Size = Vector2.new(48, 48) }`

The icon pack is the **only** thing Nova fetches over HTTP. It is loaded once, on first use, inside a `pcall`. If it cannot be loaded, Nova shows plain text glyphs instead and everything keeps working. You can:

- turn it off: `Nova.new({ Icons = false })`
- use another source: set `Nova.IconSource = "url"` before `Nova.new`
- plug in your own: `Nova.IconResolver = function(name) return { Image = ..., Offset = ..., Size = ... } end`

---

## API

### Window

| Call | What it does |
|---|---|
| `Nova.new(title, toggleKey?)` or `Nova.new(options)` | Creates the window |
| `win:Tab(name, icon?)` | Adds a tab and returns it |
| `win:Notify(title, text, seconds?, kind?)` | Notification. `kind`: `"info"` (default), `"success"`, `"warning"`, `"error"` |
| `win:Dialog(title, text, buttons?)` | Modal dialog. `buttons = { { "Cancel" }, { "OK", callback, true } }`, the `true` marks the primary button |
| `win:Toggle(visible?)` | Show / hide (or force a state) |
| `win:Save(name?)` / `win:Load(name?)` | Save / load every element value to `Nova_<name>.json` (needs an executor with file functions) |
| `win:SetTheme({ ... })` / `win:SetAccent(Color3)` | Change theme colors live |
| `win:Destroy()` | Removes the UI and disconnects everything |
| `Nova:SetTheme({ ... })` / `Nova:SetAccent(Color3)` | Same, on the active window |

Options for `Nova.new`: `Title`, `Icon`, `ToggleKey` (default `RightShift`), `Size` (`Vector2`, default `560x380`), `Accent`, `Theme` (table of colors), `Icons` (`false` to disable icons).

Theme keys: `Bg`, `Side`, `Field`, `Hover`, `Stroke`, `Text`, `Sub`, `Accent`, `Success`, `Warning`, `Danger`. Every one of them is live.

### Elements (called on a tab)

| Call | Returns |
|---|---|
| `tab:Section(text)` | nothing |
| `tab:Divider()` | nothing |
| `tab:Label(text)` | `:Set(text)` |
| `tab:Paragraph(title, body)` | `:Set(title?, body?)` |
| `tab:Button(text, callback, icon?)` | `:Set(text)`, `:Fire()` |
| `tab:Toggle(text, default, callback)` | `:Set(bool)`, `:Get()` |
| `tab:Slider(text, min, max, default, callback, step?)` | `:Set(n)`, `:Get()` |
| `tab:Dropdown(text, values, default, callback, multi?)` | `:Set(v)`, `:Get()`, `:Refresh(newValues)` |
| `tab:Input(text, placeholder, callback)` | `:Set(text)`, `:Get()` |
| `tab:Keybind(text, defaultKeyCode, callback, onChange?)` | `:Set(KeyCode)`, `:Get()` |
| `tab:ColorPicker(text, defaultColor3, callback)` | `:Set(Color3)`, `:Get()` |
| `tab:Progress(text, value0to1)` | `:Set(n)`, `:Get()` |

Callbacks receive the new value. Notes:

- `Input` callbacks receive `(text, enterPressed)`
- `Keybind`: `callback` fires when the key is pressed, `onChange` fires when the user rebinds it (Escape clears it)
- `Dropdown` with `multi = true` takes a list as default and passes a list to the callback
- Callbacks run inside `pcall`, so an error in one never breaks the UI
- `Save` / `Load` key elements by their text, so keep the texts unique

---

## Controls

| Action | Desktop | Mobile |
|---|---|---|
| Show / hide | `RightShift` (or your key) | Tap the floating button |
| Move | Drag the top bar | Drag the top bar |
| Minimize | Click the minus button | Tap the minus button |
| Close | Click the X button | Tap the X button |

---

## Files

| File | Purpose |
|---|---|
| `NovaUI.lua` | The library |
| `Example.lua` | Demo using every element and feature |
| `README.md` | This file |
| `LICENSE` | MIT license |

---

## Notes

- Built for executor-style LocalScripts. It parents to `gethui()` or `CoreGui` when available and falls back to `PlayerGui`.
- Two things are fetched at runtime: the library itself (your own `loadstring(game:HttpGet(...))` line) and, optionally, the Lucide icon pack. Pin both to a commit or release URL if you want to guarantee they never change under you.
- Only one Nova window exists at a time by design: creating a new one removes the previous one.

## License

MIT, see [`LICENSE`](LICENSE). Lucide icons are ISC licensed, lucide-roblox is MIT. Please keep the credit to Claude (Anthropic) in the README and the header of `NovaUI.lua`.
