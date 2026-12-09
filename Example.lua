--[[
	Nova UI v3: full example (every element and feature)
	Library by Claude (Anthropic)
]]

local Nova = loadstring(game:HttpGet("https://raw.githubusercontent.com/Serozzz/claudemadeanuilibrarycallednovaui/refs/heads/main/NovaUI.lua"))()

local lp = game:GetService("Players").LocalPlayer

------------------------------------------------ WINDOW
-- Nova.new({ Title, Icon, ToggleKey, Size, Accent, Theme, Icons })   or   Nova.new("Title", toggleKey)
local win = Nova.new({
	Title = "Nova  •  Full Example",
	Icon = "sparkles",                     -- any Lucide name, or an rbxassetid
	ToggleKey = Enum.KeyCode.RightShift,
})

------------------------------------------------ TAB 1: ELEMENTS
local Elements = win:Tab("Elements", "layout-dashboard")

Elements:Section("Text")
Elements:Paragraph("Welcome", "Paragraphs wrap automatically, so they are good for short descriptions.")
local status = Elements:Label("Status: idle")

Elements:Section("Buttons")
Elements:Button("Send notification", function()
	win:Notify("Hello", "This is a notification that wraps long text onto several lines without getting cut off.", 4, "info")
end, "bell")

Elements:Section("Toggle")
local toggle = Elements:Toggle("Example toggle", false, function(on)
	status:Set("Toggle is " .. (on and "ON" or "OFF"))
end)

Elements:Section("Slider")
Elements:Slider("WalkSpeed", 16, 120, 16, function(v)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = v end
end)
Elements:Slider("Decimal slider", 0, 1, 0.5, function(v) print("decimal:", v) end, 0.05)

Elements:Section("Dropdowns")
local mode = Elements:Dropdown("Mode", { "Default", "Fast", "Quality" }, "Default", function(v)
	status:Set("Mode: " .. v)
end)
Elements:Dropdown("Targets (multi)", { "Players", "NPCs", "Items", "Vehicles" }, { "Players" }, function(list)
	print("targets:", table.concat(list, ", "))
end, true)

Elements:Section("Input and keybind")
Elements:Input("Name", "type here...", function(text, enterPressed)
	print("typed:", text, "enter:", enterPressed)
end)
Elements:Keybind("Ping key", Enum.KeyCode.F, function(key)
	win:Notify("Keybind", key.Name .. " pressed", 2, "success")
end, function(newKey)
	print("rebound to:", newKey and newKey.Name or "nothing")
end)

Elements:Section("Color and progress")
Elements:ColorPicker("Pick a color", Color3.fromRGB(255, 120, 80), function(c) print("color:", c) end)
local bar = Elements:Progress("Loading", 0.35)

------------------------------------------------ TAB 2: METHODS
local Methods = win:Tab("Methods", "sliders-horizontal")

Methods:Section("Control elements from code")
Methods:Button("toggle:Set(true)", function() toggle:Set(true) end)
Methods:Button("toggle:Set(false)", function() toggle:Set(false) end)
Methods:Button("print toggle:Get()", function() print("Toggle value:", toggle:Get()) end)
Methods:Button("mode:Set('Fast')", function() mode:Set("Fast") end)
Methods:Button("mode:Refresh(new list)", function() mode:Refresh({ "Alpha", "Beta", "Gamma", "Delta" }) end)
Methods:Button("bar:Set(random)", function() bar:Set(math.random()) end)

Methods:Section("Notification types")
Methods:Button("Success", function() win:Notify("Saved", "Everything went fine.", 3, "success") end, "circle-check")
Methods:Button("Warning", function() win:Notify("Careful", "Something looks off.", 3, "warning") end, "triangle-alert")
Methods:Button("Error", function() win:Notify("Failed", "That did not work.", 3, "error") end, "circle-x")

Methods:Section("Dialog")
Methods:Button("Open confirm dialog", function()
	win:Dialog("Are you sure?", "This only demonstrates the dialog, nothing is deleted.", {
		{ "Cancel" },
		{ "Confirm", function() win:Notify("Dialog", "Confirmed", 2, "success") end, true },
	})
end, "message-square")

------------------------------------------------ TAB 3: SETTINGS
local Settings = win:Tab("Settings", "settings")

Settings:Section("Theme")
Settings:ColorPicker("Accent color", Color3.fromRGB(110, 142, 255), function(c)
	Nova:SetAccent(c) -- recolors the whole UI live
end)
Settings:Dropdown("Preset", { "Midnight", "Light-ish", "Forest" }, "Midnight", function(name)
	local presets = {
		Midnight = { Bg = Color3.fromRGB(14, 14, 18), Side = Color3.fromRGB(19, 19, 24), Field = Color3.fromRGB(27, 27, 34), Hover = Color3.fromRGB(38, 38, 48), Stroke = Color3.fromRGB(44, 44, 56), Text = Color3.fromRGB(236, 236, 243), Sub = Color3.fromRGB(140, 140, 156) },
		["Light-ish"] = { Bg = Color3.fromRGB(236, 237, 242), Side = Color3.fromRGB(246, 247, 250), Field = Color3.fromRGB(255, 255, 255), Hover = Color3.fromRGB(226, 228, 236), Stroke = Color3.fromRGB(208, 210, 220), Text = Color3.fromRGB(28, 28, 36), Sub = Color3.fromRGB(110, 112, 128) },
		Forest = { Bg = Color3.fromRGB(12, 17, 14), Side = Color3.fromRGB(16, 23, 19), Field = Color3.fromRGB(23, 33, 27), Hover = Color3.fromRGB(33, 47, 39), Stroke = Color3.fromRGB(40, 58, 47), Text = Color3.fromRGB(230, 240, 234), Sub = Color3.fromRGB(135, 156, 144) },
	}
	Nova:SetTheme(presets[name])
end)

Settings:Section("Config")
Settings:Button("Save config", function()
	local ok = win:Save("demo")
	win:Notify("Config", ok and "Saved to Nova_demo.json" or "Your executor can't write files", 3, ok and "success" or "error")
end, "save")
Settings:Button("Load config", function()
	local ok = win:Load("demo")
	win:Notify("Config", ok and "Loaded" or "No saved config found", 3, ok and "success" or "warning")
end, "folder-open")

Settings:Section("Window")
Settings:Button("Hide window (RightShift shows it)", function() win:Toggle() end, "eye-off")
Settings:Button("Destroy UI", function() win:Destroy() end, "trash-2")
Settings:Divider()
Settings:Label("Drag the top bar to move, use the minus button to minimize.")
Settings:Label("On mobile, tap the floating button to open and close.")

win:Notify("Nova", "Example loaded. RightShift toggles the UI.", 4)
