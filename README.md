# Nova UI

A small, clean, easy-to-use Roblox UI library. One file, no dependencies.

- **Simple API:** every element is one line
- **Self-contained:** no `loadstring` inside the library, no HTTP requests, no external assets
- **Mobile friendly:** auto scaling, touch dragging, on-screen toggle button
- **Live accent color**, notifications, minimize, drag, clean re-run

> **Credit:** Nova UI was created by **[Claude](https://claude.ai)**, an AI assistant made by [Anthropic](https://www.anthropic.com). Please keep this credit if you fork or redistribute it.

---

## Quick start

```lua
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/Serozzz/claudemadeanuilibrarycallednovaui/refs/heads/main/NovaUI.lua"))()

local win = Nova.new("My Hub")
local tab = win:Tab("Main")

tab:Toggle("Example", false, function(on) print("toggle:", on) end)
tab:Slider("Speed", 16, 100, 16, function(v) print("speed:", v) end)
tab:Button("Hello", function() win:Notify("Hi", "It works!") end)
```

Replace `USER/REPO` with your GitHub username and repository name. See [`Example.lua`](Example.lua) for a script that uses every feature.

---

## API

### Window

| Call | What it does |
|---|---|
| `Nova.new(title, toggleKey?)` | Creates the window. `toggleKey` defaults to `RightShift` |
| `win:Tab(name)` | Adds a tab and returns it |
| `win:Notify(title, text, seconds?)` | Shows a notification (default 3s) |
| `win:Toggle()` | Show / hide the window |
| `win:Destroy()` | Removes the UI and disconnects everything |
| `Nova:SetAccent(Color3)` | Changes the accent color live |
| `Nova.Theme` | Table of theme colors (`Bg`, `Side`, `Field`, `Hover`, `Stroke`, `Text`, `Sub`, `Accent`) |

### Elements (called on a tab)

| Call | Returns |
|---|---|
| `tab:Section(text)` | nothing |
| `tab:Label(text)` | object with `:Set(text)` |
| `tab:Button(text, callback)` | object with `:Set(text)` |
| `tab:Toggle(text, default, callback)` | object with `:Set(bool)`, `:Get()` |
| `tab:Slider(text, min, max, default, callback, step?)` | object with `:Set(n)`, `:Get()` |
| `tab:Dropdown(text, values, default, callback)` | object with `:Set(v)`, `:Get()`, `:Refresh(newValues)` |
| `tab:Input(text, placeholder, callback)` | object with `:Set(text)`, `:Get()` |
| `tab:Keybind(text, defaultKeyCode, callback)` | object with `:Set(KeyCode)`, `:Get()` |

Callbacks receive the new value. `Input` callbacks receive `(text, enterPressed)`. `Keybind` callbacks fire when the key is pressed. Callbacks run inside `pcall`, so an error in one never breaks the UI.

---

## Controls

| Action | Desktop | Mobile |
|---|---|---|
| Show / hide | `RightShift` (or your key) | Tap the **N** button |
| Move | Drag the top bar | Drag the top bar |
| Minimize | Click **–** | Tap **–** |
| Close | Click **×** | Tap **×** |

---

## Files

| File | Purpose |
|---|---|
| `NovaUI.lua` | The library |
| `Example.lua` | Demo using every element and feature |
| `README.md` | This file |

---

## Notes

- Built for executor-style LocalScripts. It parents to `gethui()` or `CoreGui` when available and falls back to `PlayerGui`.
- Running a script again automatically removes the previous Nova window.
- Only `loadstring(game:HttpGet(...))` in *your own* loader line fetches code. Pin it to a commit URL if you want to guarantee the file never changes under you.

## License

MIT. Use it, change it, ship it, but keep the credit to Claude (Anthropic) in the README and the header of `NovaUI.lua`.
