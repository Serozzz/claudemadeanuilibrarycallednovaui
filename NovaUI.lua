--[[
	Nova UI Library v2.0
	Created by Claude (Anthropic): https://claude.ai
	Self-contained: no HTTP, no loadstring, no external assets.

	local Nova = loadstring(game:HttpGet("RAW_URL_TO_THIS_FILE"))()
	local win  = Nova.new("My Hub")
	local tab  = win:Tab("Main")
	tab:Toggle("Fly", false, function(on) print(on) end)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local lp = Players.LocalPlayer

local Nova = {}
Nova.Theme = {
	Bg = Color3.fromRGB(18, 18, 22), Side = Color3.fromRGB(23, 23, 28), Field = Color3.fromRGB(32, 32, 39),
	Hover = Color3.fromRGB(44, 44, 53), Stroke = Color3.fromRGB(50, 50, 60), Text = Color3.fromRGB(232, 232, 238),
	Sub = Color3.fromRGB(150, 150, 164), Accent = Color3.fromRGB(99, 140, 255),
}
local T = Nova.Theme
local Window, Tab = {}, {}
Window.__index, Tab.__index = Window, Tab
local FONT, FONT_B = Enum.Font.Gotham, Enum.Font.GothamBold
local refreshers = {}

------------------------------------------------------------ helpers
local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end

local function text(props, parent)
	local p = { BackgroundTransparency = 1, Font = FONT, TextSize = 13, TextColor3 = T.Text, BorderSizePixel = 0 }
	for k, v in pairs(props) do p[k] = v end
	return new("TextLabel", p, parent)
end

local function round(p, r) new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, p) end
local function outline(p) return new("UIStroke", { Color = T.Stroke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p) end
local function tween(i, props, t) TS:Create(i, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quad), props):Play() end
local function press(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function moving(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

local function safe(cb, ...)
	if type(cb) ~= "function" then return end
	local ok, err = pcall(cb, ...)
	if not ok then warn("[Nova] " .. tostring(err)) end
end

-- runs fn now, and again every time the accent color changes
local function onAccent(fn) table.insert(refreshers, fn) fn() end

function Nova:SetAccent(color)
	T.Accent = color
	for _, f in ipairs(refreshers) do pcall(f) end
end

------------------------------------------------------------ window
function Nova.new(title, toggleKey)
	local env = (getgenv and getgenv()) or _G
	if env.NovaCleanup then pcall(env.NovaCleanup) end
	table.clear(refreshers)

	local win = setmetatable({ tabs = {}, conns = {} }, Window)

	local gui = new("ScreenGui", { Name = "NovaUI", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
	local ok = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
	if not ok or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
	win.Gui = gui

	local function conn(signal, fn) table.insert(win.conns, signal:Connect(fn)) end
	win._conn = function(_, s, f) conn(s, f) end

	local vp = workspace.CurrentCamera.ViewportSize
	local scale = UIS.TouchEnabled and math.clamp(math.min(vp.X / 580, vp.Y / 400), 0.55, 1) or 1
	local W, H, TOP, SIDE = 520, 340, 36, 130

	local main = new("Frame", { Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = T.Bg, BorderSizePixel = 0, ClipsDescendants = true }, gui)
	new("UIScale", { Scale = scale }, main)
	round(main, 8) outline(main)
	win.Main = main

	local top = new("Frame", { Size = UDim2.new(1, 0, 0, TOP), BackgroundColor3 = T.Side, BorderSizePixel = 0 }, main)
	text({ Text = title or "Nova", Font = FONT_B, TextSize = 14, Size = UDim2.new(1, -90, 1, 0), Position = UDim2.fromOffset(14, 0),
		TextXAlignment = Enum.TextXAlignment.Left }, top)
	local line = new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BorderSizePixel = 0 }, top)
	onAccent(function() line.BackgroundColor3 = T.Accent end)

	local function topBtn(txt, x)
		local b = new("TextButton", { Text = txt, Font = FONT_B, TextSize = 16, TextColor3 = T.Sub, BackgroundTransparency = 1,
			Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, x, 0.5, -17), AutoButtonColor = false }, top)
		b.MouseEnter:Connect(function() b.TextColor3 = T.Text end)
		b.MouseLeave:Connect(function() b.TextColor3 = T.Sub end)
		return b
	end
	local closeB, minB = topBtn("×", -38), topBtn("–", -72)

	top.InputBegan:Connect(function(i)
		if not press(i) then return end
		local start, origin, held = i.Position, main.Position, true
		local c1, c2
		c1 = UIS.InputChanged:Connect(function(m)
			if held and moving(m) then
				local d = m.Position - start
				main.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
			end
		end)
		c2 = UIS.InputEnded:Connect(function(e)
			if press(e) then held = false c1:Disconnect() c2:Disconnect() end
		end)
	end)

	local body = new("Frame", { Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), BackgroundTransparency = 1 }, main)
	win.Side = new("ScrollingFrame", { Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Side, BorderSizePixel = 0, ScrollBarThickness = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, body)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, win.Side)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, win.Side)
	win.Content = new("Frame", { Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1 }, body)

	local minimized = false
	minB.Activated:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		tween(main, { Size = UDim2.fromOffset(W, minimized and TOP or H) }, 0.2)
	end)

	function win:Toggle() main.Visible = not main.Visible end
	function win:Destroy()
		for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
		gui:Destroy()
		env.NovaCleanup = nil
	end
	closeB.Activated:Connect(function() win:Destroy() end)
	env.NovaCleanup = function() win:Destroy() end

	local key = toggleKey or Enum.KeyCode.RightShift
	conn(UIS.InputBegan, function(i)
		if i.KeyCode == key and not UIS:GetFocusedTextBox() then win:Toggle() end
	end)

	if UIS.TouchEnabled then
		local mb = new("TextButton", { Text = "N", Font = FONT_B, TextSize = 18, TextColor3 = T.Text, BackgroundColor3 = T.Side,
			Size = UDim2.fromOffset(42, 42), Position = UDim2.new(0, 10, 0.5, -21), AutoButtonColor = false }, gui)
		round(mb, 12)
		local s = outline(mb)
		onAccent(function() s.Color = T.Accent end)
		mb.Activated:Connect(function() win:Toggle() end)
	end

	local holder = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.fromOffset(250, 0),
		AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, gui)
	new("UIListLayout", { Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder }, holder)

	function win:Notify(head, msg, duration)
		local n = new("Frame", { Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = T.Side, BorderSizePixel = 0 }, holder)
		round(n) outline(n)
		local bar = new("Frame", { Size = UDim2.new(0, 3, 1, -12), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = T.Accent, BorderSizePixel = 0 }, n)
		round(bar, 2)
		local a = text({ Text = head or "Nova", Font = FONT_B, Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(18, 7),
			TextXAlignment = Enum.TextXAlignment.Left }, n)
		local b = text({ Text = msg or "", TextSize = 12, TextColor3 = T.Sub, Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(18, 26),
			TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, n)
		task.delay(duration or 3, function()
			if not n.Parent then return end
			for _, o in ipairs({ a, b }) do tween(o, { TextTransparency = 1 }, 0.3) end
			tween(n, { BackgroundTransparency = 1 }, 0.3)
			tween(bar, { BackgroundTransparency = 1 }, 0.3)
			task.wait(0.35)
			n:Destroy()
		end)
	end

	return win
end

------------------------------------------------------------ tabs
function Window:Tab(name)
	local tab = setmetatable({ win = self }, Tab)

	tab.btn = new("TextButton", { Text = name, Font = FONT, TextSize = 13, TextColor3 = T.Sub, BackgroundColor3 = T.Field, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 30), AutoButtonColor = false, LayoutOrder = #self.tabs + 1 }, self.Side)
	round(tab.btn)
	tab.mark = new("Frame", { Size = UDim2.fromOffset(3, 14), Position = UDim2.new(0, 0, 0.5, -7), BorderSizePixel = 0, Visible = false }, tab.btn)
	round(tab.mark, 2)
	onAccent(function() tab.mark.BackgroundColor3 = T.Accent end)

	tab.page = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = T.Stroke, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false }, self.Content)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 10) }, tab.page)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tab.page)

	table.insert(self.tabs, tab)
	tab.btn.Activated:Connect(function() self:Select(tab) end)
	if #self.tabs == 1 then self:Select(tab) end
	return tab
end

function Window:Select(tab)
	for _, t in ipairs(self.tabs) do
		local on = t == tab
		t.page.Visible, t.mark.Visible = on, on
		t.btn.BackgroundTransparency = on and 0 or 1
		t.btn.TextColor3 = on and T.Text or T.Sub
	end
end

------------------------------------------------------------ elements
local function row(tab, h)
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = T.Field, BorderSizePixel = 0 }, tab.page)
	round(f)
	return f
end

local function left(txt, parent, w)
	return text({ Text = txt, Size = w or UDim2.new(1, -60, 1, 0), Position = UDim2.fromOffset(12, 0), TextXAlignment = Enum.TextXAlignment.Left }, parent)
end

function Tab:Section(txt)
	text({ Text = string.upper(txt), Font = FONT_B, TextSize = 11, TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left }, self.page)
end

function Tab:Label(txt)
	local l = text({ Text = txt, TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true }, self.page)
	return { Set = function(_, t) l.Text = t end }
end

function Tab:Button(txt, callback)
	local r = row(self, 34)
	local b = new("TextButton", { Text = txt, Font = FONT, TextSize = 13, TextColor3 = T.Text, BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1), AutoButtonColor = false }, r)
	b.MouseEnter:Connect(function() tween(r, { BackgroundColor3 = T.Hover }, 0.1) end)
	b.MouseLeave:Connect(function() tween(r, { BackgroundColor3 = T.Field }, 0.12) end)
	b.Activated:Connect(function() safe(callback) end)
	return { Set = function(_, t) b.Text = t end }
end

function Tab:Toggle(txt, default, callback)
	local r = row(self, 34)
	local obj = { Value = default and true or false }
	left(txt, r)
	local track = new("Frame", { Size = UDim2.fromOffset(36, 18), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		BackgroundColor3 = T.Stroke, BorderSizePixel = 0 }, r)
	round(track, 9)
	local knob = new("Frame", { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, track)
	round(knob, 6)

	local function render()
		tween(track, { BackgroundColor3 = obj.Value and T.Accent or T.Stroke })
		tween(knob, { Position = UDim2.new(0, obj.Value and 21 or 3, 0.5, 0) })
	end
	onAccent(render)

	function obj:Set(v) v = v and true or false if v ~= self.Value then self.Value = v render() safe(callback, v) end end
	function obj:Get() return self.Value end
	new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, r).Activated:Connect(function() obj:Set(not obj.Value) end)
	return obj
end

function Tab:Slider(txt, min, max, default, callback, step)
	step = step or 1
	local r = row(self, 48)
	local obj = { Value = math.clamp(default or min, min, max) }
	left(txt, r, UDim2.new(1, -90, 0, 26))
	local val = text({ Size = UDim2.fromOffset(80, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Sub }, r)
	local bar = new("Frame", { Size = UDim2.new(1, -24, 0, 6), Position = UDim2.fromOffset(12, 34), BackgroundColor3 = T.Stroke, BorderSizePixel = 0 }, r)
	round(bar, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
	round(fill, 3)
	onAccent(function() fill.BackgroundColor3 = T.Accent end)

	local function render()
		fill.Size = UDim2.fromScale((obj.Value - min) / math.max(max - min, 1e-9), 1)
		val.Text = tostring(obj.Value)
	end

	function obj:Set(v)
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		v = tonumber(string.format("%.4f", v))
		if v ~= self.Value then self.Value = v render() safe(callback, v) end
	end
	function obj:Get() return self.Value end

	local dragging = false
	local function fromX(x) obj:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)) end
	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 24) }, r)
	hit.InputBegan:Connect(function(i)
		if press(i) then dragging = true self.page.ScrollingEnabled = false fromX(i.Position.X) end
	end)
	self.win:_conn(UIS.InputChanged, function(i) if dragging and moving(i) then fromX(i.Position.X) end end)
	self.win:_conn(UIS.InputEnded, function(i) if dragging and press(i) then dragging = false self.page.ScrollingEnabled = true end end)

	render()
	return obj
end

function Tab:Dropdown(txt, values, default, callback)
	local obj = { Value = default or values[1] }
	local open = false

	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Field, BorderSizePixel = 0, ClipsDescendants = true }, self.page)
	round(box)
	left(txt, box, UDim2.new(0.5, 0, 0, 34))
	local cur = text({ Size = UDim2.new(0.5, -24, 0, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = T.Sub, TextTruncate = Enum.TextTruncate.AtEnd }, box)
	local list = new("ScrollingFrame", { Position = UDim2.fromOffset(6, 38), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, box)
	new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local buttons = {}
	local function listH() return math.min(#values * 28, 140) end
	local function arrow() cur.Text = tostring(obj.Value) .. (open and "  ▴" or "  ▾") end
	local function setOpen(v)
		open = v
		list.Size = UDim2.new(1, -12, 0, listH())
		tween(box, { Size = UDim2.new(1, 0, 0, v and (34 + listH() + 10) or 34) })
		arrow()
	end
	local function paint() for v, b in pairs(buttons) do b.TextColor3 = (v == obj.Value) and T.Accent or T.Sub end end
	local function build()
		for _, b in pairs(buttons) do b:Destroy() end
		buttons = {}
		for n, v in ipairs(values) do
			local b = new("TextButton", { Text = tostring(v), Font = FONT, TextSize = 12, BackgroundColor3 = T.Hover, BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 26), LayoutOrder = n, AutoButtonColor = false }, list)
			round(b, 4)
			b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.5 end)
			b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
			b.Activated:Connect(function() obj:Set(v) setOpen(false) end)
			buttons[v] = b
		end
		paint()
	end
	onAccent(paint)

	function obj:Set(v) self.Value = v arrow() paint() safe(callback, v) end
	function obj:Get() return self.Value end
	function obj:Refresh(newValues) values = newValues self.Value = values[1] build() setOpen(false) end

	new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34) }, box).Activated:Connect(function() setOpen(not open) end)
	build()
	arrow()
	return obj
end

function Tab:Input(txt, placeholder, callback)
	local r = row(self, 34)
	local obj = { Value = "" }
	left(txt, r, UDim2.new(0.4, 0, 1, 0))
	local box = new("TextBox", { Text = "", PlaceholderText = placeholder or "", PlaceholderColor3 = T.Sub, Font = FONT, TextSize = 12,
		TextColor3 = T.Text, BackgroundColor3 = T.Bg, BorderSizePixel = 0, ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0.6, -22, 0, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) }, r)
	round(box, 5)
	local s = outline(box)
	box.Focused:Connect(function() s.Color = T.Accent end)
	box.FocusLost:Connect(function(enter) s.Color = T.Stroke obj.Value = box.Text safe(callback, box.Text, enter) end)
	function obj:Set(v) self.Value = tostring(v) box.Text = self.Value safe(callback, self.Value, false) end
	function obj:Get() return self.Value end
	return obj
end

function Tab:Keybind(txt, default, callback)
	local r = row(self, 34)
	local obj = { Value = default }
	local listening = false
	left(txt, r, UDim2.new(1, -90, 1, 0))
	local b = new("TextButton", { Font = FONT, TextSize = 12, TextColor3 = T.Text, BackgroundColor3 = T.Bg, BorderSizePixel = 0, AutoButtonColor = false,
		Size = UDim2.fromOffset(70, 24), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) }, r)
	round(b, 5) outline(b)
	local function render() b.Text = listening and "..." or (obj.Value and obj.Value.Name or "None") end
	render()

	function obj:Set(key) self.Value = key render() end
	function obj:Get() return self.Value end

	b.Activated:Connect(function() listening = true render() end)
	self.win:_conn(UIS.InputBegan, function(i)
		if UIS:GetFocusedTextBox() then return end
		if listening then
			if i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				obj:Set(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
			end
		elseif obj.Value and i.KeyCode == obj.Value then
			safe(callback, obj.Value)
		end
	end)
	return obj
end

return Nova
