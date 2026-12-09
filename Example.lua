--[[
	Nova UI: full example (every element and feature)
	Library by Claude (Anthropic)
]]

-- Option A: load from your GitHub (replace USER/REPO)
local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/Serozzz/claudemadeanuilibrarycallednovaui/refs/heads/main/NovaUI.lua"))()
-- Option B: paste NovaUI.lua above this line and use: local Nova = (the returned table)

local lp = game:GetService("Players").LocalPlayer

------------------------------------------------ WINDOW
-- Nova.new(title, toggleKey)  ->  toggleKey is optional (default RightShift)
local win = Nova.new("Nova  •  Full Example", Enum.KeyCode.RightShift)

------------------------------------------------ TAB 1: ELEMENTS
local Elements = win:Tab("Elements")

Elements:Section("Text")                 -- small grey heading
local status = Elements:Label("Status: idle")   -- label, update it with :Set("text")

Elements:Section("Buttons")
Elements:Button("Send Notification", function()
	win:Notify("Hello", "This is a notification", 3)
end)

Elements:Section("Toggle")
local godToggle = Elements:Toggle("Example Toggle", false, function(on)
	status:Set("Toggle is " .. (on and "ON" or "OFF"))
end)

Elements:Section("Slider")
-- Slider(text, min, max, default, callback, step)
Elements:Slider("WalkSpeed", 16, 120, 16, function(v)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = v end
end)
Elements:Slider("Decimal Slider", 0, 1, 0.5, function(v) print("decimal:", v) end, 0.05)

Elements:Section("Dropdown")
local modeDrop = Elements:Dropdown("Mode", { "Default", "Fast", "Quality" }, "Default", function(v)
	status:Set("Mode: " .. v)
end)

Elements:Section("Input")
Elements:Input("Name", "type here...", function(text, enterPressed)
	print("typed:", text, "enter:", enterPressed)
end)

Elements:Section("Keybind")
Elements:Keybind("Ping Key", Enum.KeyCode.F, function(key)
	win:Notify("Keybind", key.Name .. " pressed", 2)
end)

------------------------------------------------ TAB 2: METHODS
local Methods = win:Tab("Methods")

Methods:Section("Control elements from code")
Methods:Button("godToggle:Set(true)", function() godToggle:Set(true) end)
Methods:Button("godToggle:Set(false)", function() godToggle:Set(false) end)
Methods:Button("Print toggle with :Get()", function()
	print("Toggle value:", godToggle:Get())
end)
Methods:Button("modeDrop:Set('Fast')", function() modeDrop:Set("Fast") end)
Methods:Button("modeDrop:Refresh(new list)", function()
	modeDrop:Refresh({ "Alpha", "Beta", "Gamma", "Delta" })
end)

------------------------------------------------ TAB 3: SETTINGS
local Settings = win:Tab("Settings")

Settings:Section("Accent color (live)")
Settings:Dropdown("Accent", { "Blue", "Purple", "Green", "Red", "Orange" }, "Blue", function(name)
	Nova:SetAccent(({
		Blue   = Color3.fromRGB(99, 140, 255),
		Purple = Color3.fromRGB(150, 100, 255),
		Green  = Color3.fromRGB(80, 200, 130),
		Red    = Color3.fromRGB(235, 90, 100),
		Orange = Color3.fromRGB(245, 160, 70),
	})[name])
end)

Settings:Section("Window")
Settings:Button("Hide window (press RightShift to show)", function() win:Toggle() end)
Settings:Button("Destroy UI", function() win:Destroy() end)

Settings:Section("Info")
Settings:Label("Drag the top bar to move. Press – to minimize.")
Settings:Label("On mobile, tap the N button to open/close.")

win:Notify("Nova", "Example loaded. RightShift toggles the UI.", 4)
