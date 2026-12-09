--[[
	Nova UI Library v3.0
	Created by Claude (Anthropic): https://claude.ai

	Icons are Lucide (ISC license) served through latte-soft/lucide-roblox (MIT).
	That icon pack is the ONLY thing Nova ever fetches over HTTP, it is loaded once,
	lazily, inside a pcall, and it is optional: if it fails (or you pass Icons = false)
	every icon falls back to a plain text glyph and everything still works.

	local Nova = loadstring(game:HttpGet("RAW_URL_TO_THIS_FILE"))()
	local win  = Nova.new({ Title = "My Hub", Icon = "sparkles" })
	local tab  = win:Tab("Main", "home")
	tab:Toggle("Fly", false, function(on) print(on) end)
]]

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local lp = Players.LocalPlayer

local Nova = {}
Nova.Version = "3.0"
Nova.IconSource = "https://github.com/latte-soft/lucide-roblox/releases/download/0.1.3/lucide-roblox.luau"
Nova.IconResolver = nil -- optional: function(name) -> { Image = "rbxassetid://..", Offset = Vector2, Size = Vector2 } or nil
Nova.Theme = {
	Bg = Color3.fromRGB(14, 14, 18), Side = Color3.fromRGB(19, 19, 24), Field = Color3.fromRGB(27, 27, 34),
	Hover = Color3.fromRGB(38, 38, 48), Stroke = Color3.fromRGB(44, 44, 56), Text = Color3.fromRGB(236, 236, 243),
	Sub = Color3.fromRGB(140, 140, 156), Accent = Color3.fromRGB(110, 142, 255),
	Success = Color3.fromRGB(80, 200, 130), Warning = Color3.fromRGB(245, 170, 70), Danger = Color3.fromRGB(235, 90, 100),
}
Nova._wins = {}

local Window, Tab = {}, {}
Window.__index, Tab.__index = Window, Tab

local FONT_M, FONT_B = Enum.Font.GothamMedium, Enum.Font.GothamBold
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local AY, AX = Enum.AutomaticSize.Y, Enum.AutomaticSize.X

------------------------------------------------------------ helpers
local function new(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props or {}) do i[k] = v end
	i.Parent = parent
	return i
end

local function tween(i, props, t)
	TS:Create(i, TweenInfo.new(t or 0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end

local function press(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function moving(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

local function safe(cb, ...)
	if type(cb) ~= "function" then return end
	local ok, err = pcall(cb, ...)
	if not ok then warn("[Nova] " .. tostring(err)) end
end

local function round(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, p) end

local function pad(p, top, right, bottom, left)
	return new("UIPadding", { PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom), PaddingLeft = UDim.new(0, left) }, p)
end

local function list(p, gap, extra)
	local props = { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }
	for k, v in pairs(extra or {}) do props[k] = v end
	return new("UIListLayout", props, p)
end

-- theme binding: every themed property is registered per window, so SetTheme recolors everything live
local function bind(win, inst, prop, key)
	inst[prop] = win.theme[key]
	table.insert(win.bound, { inst, prop, key })
	return inst
end

-- runs fn now, and again after every theme change
local function watch(win, fn)
	table.insert(win.watchers, fn)
	fn()
end

local function stroke(win, p, key, transparency)
	local s = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1, Transparency = transparency or 0 }, p)
	return bind(win, s, "Color", key or "Stroke")
end

local function label(win, props, parent, key)
	local p = { BackgroundTransparency = 1, Font = FONT_M, TextSize = 13, BorderSizePixel = 0 }
	for k, v in pairs(props) do p[k] = v end
	return bind(win, new("TextLabel", p, parent), "TextColor3", key or "Text")
end

------------------------------------------------------------ icons (Lucide, optional)
local Lucide -- nil = not tried yet, false = unavailable
local function loadLucide()
	if Lucide ~= nil then return Lucide end
	Lucide = false
	local ok, mod = pcall(function() return loadstring(game:HttpGet(Nova.IconSource))() end)
	if ok and type(mod) == "table" and type(mod.GetAsset) == "function" then Lucide = mod end
	return Lucide
end

-- name can be a Lucide name, a list of alternative names, "rbxassetid://..", a number, or { Image=, Offset=, Size= }
local function resolveIcon(win, name)
	if not name or not win.useIcons then return nil end
	if type(name) == "number" then return { Image = "rbxassetid://" .. name } end
	if type(name) == "table" then
		if name.Image then return name end
		for _, n in ipairs(name) do
			local r = resolveIcon(win, n)
			if r then return r end
		end
		return nil
	end
	if type(name) ~= "string" then return nil end
	if name:find("rbxassetid://", 1, true) then return { Image = name } end
	if Nova.IconResolver then
		local ok, r = pcall(Nova.IconResolver, name)
		if ok and r then return r end
	end
	local mod = loadLucide()
	if not mod then return nil end
	local ok, a = pcall(mod.GetAsset, name, 48)
	if ok and a and a.Url then return { Image = a.Url, Offset = a.ImageRectOffset, Size = a.ImageRectSize } end
	return nil
end

-- an icon if we have one, otherwise a text glyph (or nothing when fallback is nil)
local function glyph(win, parent, name, fallback, size, key, props)
	local ic = resolveIcon(win, name)
	local o
	if ic then
		o = new("ImageLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Image = ic.Image,
			ImageRectOffset = ic.Offset or Vector2.new(), ImageRectSize = ic.Size or Vector2.new(),
			Size = UDim2.fromOffset(size, size) }, parent)
		bind(win, o, "ImageColor3", key or "Sub")
	elseif fallback then
		o = label(win, { Text = fallback, Font = FONT_B, TextSize = size, Size = UDim2.fromOffset(size, size) }, parent, key or "Sub")
	else
		return nil
	end
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end

------------------------------------------------------------ dragging (used by window, sliders, color picker)
local function dragger(win, handle, onStart, onMove, onEnd)
	local active = false
	handle.InputBegan:Connect(function(i)
		if press(i) then
			active = true
			onStart(i.Position)
		end
	end)
	win:_conn(UIS.InputChanged, function(i)
		if active and moving(i) then onMove(i.Position) end
	end)
	win:_conn(UIS.InputEnded, function(i)
		if active and press(i) then
			active = false
			if onEnd then onEnd() end
		end
	end)
end

------------------------------------------------------------ window methods
function Window:_conn(signal, fn)
	table.insert(self.conns, signal:Connect(fn))
end

function Window:SetTheme(t)
	for k, v in pairs(t) do self.theme[k] = v end
	local alive = {}
	for _, b in ipairs(self.bound) do
		if b[1].Parent then
			b[1][b[2]] = self.theme[b[3]]
			table.insert(alive, b)
		end
	end
	self.bound = alive
	for _, fn in ipairs(self.watchers) do pcall(fn) end
end

function Window:SetAccent(color) self:SetTheme({ Accent = color }) end

function Window:Select(tab)
	self.current = tab
	for _, t in ipairs(self.tabs) do
		t.page.Visible = (t == tab)
		t:_paint()
	end
end

-- config save/load (needs executor file functions). Elements are keyed by their text, so keep texts unique.
function Window:Save(name)
	if type(writefile) ~= "function" then return false end
	local data = {}
	for k, it in pairs(self.items) do
		local ok, v = pcall(it.get)
		if ok then data[k] = v end
	end
	local ok = pcall(function() writefile("Nova_" .. (name or "config") .. ".json", HttpService:JSONEncode(data)) end)
	return ok
end

function Window:Load(name)
	if type(readfile) ~= "function" or type(isfile) ~= "function" then return false end
	local file = "Nova_" .. (name or "config") .. ".json"
	if not isfile(file) then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
	if not ok or type(data) ~= "table" then return false end
	for k, v in pairs(data) do
		local it = self.items[k]
		if it then pcall(it.set, v) end
	end
	return true
end

------------------------------------------------------------ window
-- Nova.new("Title", toggleKey?)  or  Nova.new({ Title, Icon, ToggleKey, Size, Accent, Theme, Icons })
function Nova.new(opts, toggleKey)
	if type(opts) ~= "table" then opts = { Title = opts, ToggleKey = toggleKey } end

	local env = (getgenv and getgenv()) or _G
	if env.NovaCleanup then pcall(env.NovaCleanup) end

	local win = setmetatable({ tabs = {}, conns = {}, bound = {}, watchers = {}, items = {}, theme = {},
		useIcons = opts.Icons ~= false, shown = true, listening = false }, Window)
	for k, v in pairs(Nova.Theme) do win.theme[k] = v end
	for k, v in pairs(opts.Theme or {}) do win.theme[k] = v end
	if opts.Accent then win.theme.Accent = opts.Accent end
	Nova._wins[win] = true

	local gui = new("ScreenGui", { Name = "NovaUI", ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 })
	local ok = pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end)
	if not ok or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end
	win.Gui = gui

	local size = opts.Size or Vector2.new(560, 380)
	local W, H, TOP, SIDE = size.X, size.Y, 44, 150
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local scale = math.clamp(math.min(vp.X / (W + 40), vp.Y / (H + 40)), 0.5, 1)

	local main = new("Frame", { Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BorderSizePixel = 0, ClipsDescendants = true }, gui)
	bind(win, main, "BackgroundColor3", "Bg")
	local uiScale = new("UIScale", { Scale = scale }, main)
	round(main, 12)
	stroke(win, main)
	win.Main = main

	-- top bar
	local top = new("Frame", { Size = UDim2.new(1, 0, 0, TOP), BorderSizePixel = 0 }, main)
	bind(win, top, "BackgroundColor3", "Side")
	local topLine = new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BorderSizePixel = 0 }, top)
	bind(win, topLine, "BackgroundColor3", "Stroke")

	local wicon = glyph(win, top, opts.Icon, nil, 18, "Accent", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0) })
	label(win, { Text = opts.Title or "Nova", Font = FONT_B, TextSize = 14, Size = UDim2.new(1, -110, 1, 0),
		Position = UDim2.fromOffset(wicon and 42 or 16, 0), TextXAlignment = LEFT }, top)

	local function topBtn(iconName, fallback, x)
		local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0) }, top)
		bind(win, b, "BackgroundColor3", "Hover")
		round(b, 7)
		glyph(win, b, iconName, fallback, 16, "Sub", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		b.MouseEnter:Connect(function() tween(b, { BackgroundTransparency = 0 }, 0.1) end)
		b.MouseLeave:Connect(function() tween(b, { BackgroundTransparency = 1 }, 0.1) end)
		return b
	end
	local closeB, minB = topBtn("x", "×", -12), topBtn("minus", "–", -44)

	local dragStart, dragOrigin
	dragger(win, top,
		function(p) dragStart, dragOrigin = p, main.Position end,
		function(p)
			local d = (p - dragStart) / scale
			main.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
		end)

	-- body: sidebar + content
	local body = new("Frame", { Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), BackgroundTransparency = 1 }, main)
	win.Side = new("ScrollingFrame", { Size = UDim2.new(0, SIDE, 1, 0), BorderSizePixel = 0, ScrollBarThickness = 0,
		AutomaticCanvasSize = AY, CanvasSize = UDim2.new() }, body)
	bind(win, win.Side, "BackgroundColor3", "Side")
	pad(win.Side, 10, 8, 10, 8)
	list(win.Side, 4)
	local sideLine = new("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(SIDE, 0), BorderSizePixel = 0 }, body)
	bind(win, sideLine, "BackgroundColor3", "Stroke")
	win.Content = new("Frame", { Position = UDim2.fromOffset(SIDE + 1, 0), Size = UDim2.new(1, -(SIDE + 1), 1, 0), BackgroundTransparency = 1 }, body)

	-- minimize
	local minimized = false
	minB.Activated:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		tween(main, { Size = UDim2.fromOffset(W, minimized and TOP or H) }, 0.2)
	end)

	-- show / hide / destroy
	local token = 0
	function win:Toggle(v)
		if v == nil then v = not self.shown end
		if v == self.shown then return end
		self.shown = v
		token = token + 1
		local mine = token
		if v then
			main.Visible = true
			uiScale.Scale = scale * 0.92
			tween(uiScale, { Scale = scale }, 0.18)
		else
			tween(uiScale, { Scale = scale * 0.92 }, 0.12)
			task.delay(0.13, function()
				if token == mine then main.Visible = false end
			end)
		end
	end

	win.cleanup = function() win:Destroy() end
	function win:Destroy()
		for _, c in ipairs(self.conns) do pcall(function() c:Disconnect() end) end
		self.conns = {}
		Nova._wins[self] = nil
		if env.NovaCleanup == self.cleanup then env.NovaCleanup = nil end
		gui:Destroy()
	end
	closeB.Activated:Connect(function() win:Destroy() end)
	env.NovaCleanup = win.cleanup

	local key = opts.ToggleKey or Enum.KeyCode.RightShift
	win:_conn(UIS.InputBegan, function(i)
		if win.listening then return end -- a Keybind is capturing a key right now
		if i.KeyCode == key and not UIS:GetFocusedTextBox() then win:Toggle() end
	end)

	-- mobile open button
	if UIS.TouchEnabled then
		local mb = new("TextButton", { Text = "", AutoButtonColor = false, BorderSizePixel = 0,
			Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 12, 0.5, -22) }, gui)
		bind(win, mb, "BackgroundColor3", "Side")
		round(mb, 14)
		stroke(win, mb, "Accent")
		glyph(win, mb, opts.Icon or "layout-grid", "N", 20, "Text", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		mb.Activated:Connect(function() win:Toggle() end)
	end

	-- notifications
	local holder = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), Size = UDim2.fromOffset(290, 0),
		AutomaticSize = AY, BackgroundTransparency = 1 }, gui)
	list(holder, 8, { VerticalAlignment = Enum.VerticalAlignment.Bottom })

	local KINDS = {
		info = { "info", "i", "Accent" },
		success = { { "circle-check", "check-circle-2", "check-circle" }, "✓", "Success" },
		warning = { { "triangle-alert", "alert-triangle" }, "!", "Warning" },
		error = { { "circle-x", "x-circle" }, "×", "Danger" },
	}
	KINDS.danger = KINDS.error

	-- win:Notify(title, text, seconds?, kind?)   kind = "info" | "success" | "warning" | "error"
	function win:Notify(head, msg, duration, kind)
		local k = KINDS[kind or "info"] or KINDS.info
		local n = new("CanvasGroup", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AY, BorderSizePixel = 0, GroupTransparency = 1 }, holder)
		bind(win, n, "BackgroundColor3", "Side")
		round(n, 10)
		stroke(win, n)
		pad(n, 12, 14, 12, 14)
		glyph(win, n, k[1], k[2], 18, k[3], { Position = UDim2.fromOffset(0, 0) })
		local col = new("Frame", { Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 0, 0), AutomaticSize = AY, BackgroundTransparency = 1 }, n)
		list(col, 2)
		label(win, { Text = head or "Nova", Font = FONT_B, Size = UDim2.new(1, 0, 0, 18), TextXAlignment = LEFT, LayoutOrder = 1 }, col)
		label(win, { Text = msg or "", TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AY, TextWrapped = true,
			TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 }, col, "Sub")
		tween(n, { GroupTransparency = 0 }, 0.2)
		task.delay(duration or 3.5, function()
			if not n.Parent then return end
			tween(n, { GroupTransparency = 1 }, 0.25)
			task.wait(0.3)
			n:Destroy()
		end)
		return n
	end

	-- win:Dialog(title, text, { { "Cancel" }, { "Delete", callback, true } })   third value = primary button
	function win:Dialog(head, msg, buttons)
		buttons = buttons or { { "OK", nil, true } }
		local shade = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20 }, main)
		tween(shade, { BackgroundTransparency = 0.5 }, 0.15)
		local box = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 300, 0, 0),
			AutomaticSize = AY, BorderSizePixel = 0 }, shade)
		bind(win, box, "BackgroundColor3", "Side")
		round(box, 12)
		stroke(win, box)
		pad(box, 16, 16, 16, 16)
		list(box, 10)
		label(win, { Text = head or "", Font = FONT_B, TextSize = 15, Size = UDim2.new(1, 0, 0, 20), TextXAlignment = LEFT, LayoutOrder = 1 }, box)
		label(win, { Text = msg or "", TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AY, TextWrapped = true,
			TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 }, box, "Sub")
		local row = new("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, LayoutOrder = 3 }, box)
		list(row, 8, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right })
		for n, def in ipairs(buttons) do
			local primary = def[3]
			local b = new("TextButton", { Text = tostring(def[1]), Font = FONT_M, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0,
				Size = UDim2.fromOffset(0, 32), AutomaticSize = AX, LayoutOrder = n }, row)
			bind(win, b, "BackgroundColor3", primary and "Accent" or "Field")
			bind(win, b, "TextColor3", "Text")
			round(b, 8)
			pad(b, 0, 16, 0, 16)
			if not primary then stroke(win, b) end
			b.Activated:Connect(function()
				shade:Destroy()
				safe(def[2])
			end)
		end
		return shade
	end

	return win
end

------------------------------------------------------------ tabs
function Window:Tab(name, icon)
	local win = self
	local tab = setmetatable({ win = win, name = name }, Tab)

	local btn = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1,
		BorderSizePixel = 0, LayoutOrder = #self.tabs + 1 }, self.Side)
	bind(win, btn, "BackgroundColor3", "Accent")
	round(btn, 8)
	local ic = glyph(win, btn, icon, nil, 16, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) })
	local lbl = label(win, { Text = name, Size = UDim2.new(1, ic and -38 or -20, 1, 0), Position = UDim2.fromOffset(ic and 34 or 12, 0),
		TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, btn, "Sub")

	function tab:_paint()
		local on = win.current == self
		tween(btn, { BackgroundTransparency = on and 0.85 or 1 }, 0.15)
		lbl.TextColor3 = on and win.theme.Text or win.theme.Sub
		if ic then ic[ic:IsA("ImageLabel") and "ImageColor3" or "TextColor3"] = on and win.theme.Accent or win.theme.Sub end
	end
	watch(win, function() tab:_paint() end)

	btn.MouseEnter:Connect(function() if win.current ~= tab then tween(btn, { BackgroundTransparency = 0.93 }, 0.1) end end)
	btn.MouseLeave:Connect(function() if win.current ~= tab then tween(btn, { BackgroundTransparency = 1 }, 0.1) end end)
	btn.Activated:Connect(function() win:Select(tab) end)

	tab.page = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		AutomaticCanvasSize = AY, CanvasSize = UDim2.new(), Visible = false, ScrollingDirection = Enum.ScrollingDirection.Y }, self.Content)
	bind(win, tab.page, "ScrollBarImageColor3", "Stroke")
	pad(tab.page, 12, 14, 12, 12)
	list(tab.page, 8)

	table.insert(self.tabs, tab)
	if #self.tabs == 1 then self:Select(tab) end
	return tab
end

------------------------------------------------------------ elements
local function card(tab, h)
	local win = tab.win
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BorderSizePixel = 0 }, tab.page)
	bind(win, f, "BackgroundColor3", "Field")
	round(f, 8)
	stroke(win, f, "Stroke", 0.4)
	return f
end

local function left(win, txt, parent, w)
	return label(win, { Text = txt, Size = w or UDim2.new(1, -70, 1, 0), Position = UDim2.fromOffset(14, 0),
		TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end

local function hoverable(win, f, hit)
	hit.MouseEnter:Connect(function() tween(f, { BackgroundColor3 = win.theme.Hover }, 0.1) end)
	hit.MouseLeave:Connect(function() tween(f, { BackgroundColor3 = win.theme.Field }, 0.12) end)
end

function Tab:Section(txt)
	label(self.win, { Text = string.upper(txt), Font = FONT_B, TextSize = 11, Size = UDim2.new(1, 0, 0, 22),
		TextXAlignment = LEFT }, self.page, "Sub")
end

function Tab:Divider()
	local d = new("Frame", { Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0 }, self.page)
	bind(self.win, d, "BackgroundColor3", "Stroke")
end

function Tab:Label(txt)
	local l = label(self.win, { Text = txt, TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AY, TextWrapped = true,
		TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top }, self.page, "Sub")
	return { Set = function(_, t) l.Text = t end }
end

function Tab:Paragraph(head, body)
	local win = self.win
	local r = card(self, 0)
	r.AutomaticSize = AY
	pad(r, 12, 14, 12, 14)
	list(r, 4)
	local h = label(win, { Text = head, Font = FONT_B, Size = UDim2.new(1, 0, 0, 18), TextXAlignment = LEFT, LayoutOrder = 1 }, r)
	local b = label(win, { Text = body or "", TextSize = 12, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = AY, TextWrapped = true,
		TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2 }, r, "Sub")
	return { Set = function(_, newHead, newBody)
		if newHead then h.Text = newHead end
		if newBody then b.Text = newBody end
	end }
end

function Tab:Button(txt, callback, icon)
	local win = self.win
	local r = card(self, 40)
	local ic = glyph(win, r, icon, nil, 16, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
	local l = label(win, { Text = txt, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(ic and 40 or 14, 0),
		TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, r)
	local b = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false }, r)
	hoverable(win, r, b)
	b.Activated:Connect(function() safe(callback) end)
	return { Set = function(_, t) l.Text = t end, Fire = function() safe(callback) end }
end

function Tab:Toggle(txt, default, callback)
	local win = self.win
	local r = card(self, 40)
	local obj = { Value = default and true or false }
	left(win, txt, r)
	local track = new("Frame", { Size = UDim2.fromOffset(40, 22), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), BorderSizePixel = 0 }, r)
	round(track, 11)
	local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, track)
	round(knob, 8)

	local function paint(animate)
		local c = obj.Value and win.theme.Accent or win.theme.Stroke
		local p = UDim2.new(0, obj.Value and 21 or 3, 0.5, 0)
		if animate then
			tween(track, { BackgroundColor3 = c })
			tween(knob, { Position = p })
		else
			track.BackgroundColor3 = c
			knob.Position = p
		end
	end
	watch(win, function() paint(false) end)

	function obj:Set(v)
		v = v and true or false
		if v ~= self.Value then
			self.Value = v
			paint(true)
			safe(callback, v)
		end
	end
	function obj:Get() return self.Value end

	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false }, r)
	hit.Activated:Connect(function() obj:Set(not obj.Value) end)
	win.items[txt] = { get = function() return obj.Value end, set = function(v) obj:Set(v) end }
	return obj
end

function Tab:Slider(txt, min, max, default, callback, step)
	local win = self.win
	step = step or 1
	local r = card(self, 56)

	local function snap(v)
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		return tonumber(string.format("%.4f", v))
	end
	local obj = { Value = snap(default or min) }

	left(win, txt, r, UDim2.new(1, -100, 0, 32))
	local val = label(win, { Size = UDim2.fromOffset(80, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0),
		TextXAlignment = RIGHT }, r, "Sub")
	local bar = new("Frame", { Size = UDim2.new(1, -28, 0, 6), Position = UDim2.fromOffset(14, 38), BorderSizePixel = 0 }, r)
	bind(win, bar, "BackgroundColor3", "Stroke")
	round(bar, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
	bind(win, fill, "BackgroundColor3", "Accent")
	round(fill, 3)
	local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bar)
	round(knob, 7)

	local function render()
		local a = (obj.Value - min) / math.max(max - min, 1e-9)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		val.Text = tostring(obj.Value)
	end

	function obj:Set(v)
		v = snap(tonumber(v) or self.Value)
		if v ~= self.Value then
			self.Value = v
			render()
			safe(callback, v)
		end
	end
	function obj:Get() return self.Value end

	local page = self.page
	local function fromX(x)
		obj:Set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1))
	end
	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), Position = UDim2.fromOffset(0, 24), AutoButtonColor = false }, r)
	dragger(win, hit,
		function(p) page.ScrollingEnabled = false fromX(p.X) end,
		function(p) fromX(p.X) end,
		function() page.ScrollingEnabled = true end)

	render()
	win.items[txt] = { get = function() return obj.Value end, set = function(v) obj:Set(v) end }
	return obj
end

-- single:  Dropdown(text, values, default, callback)          callback(value)
-- multi:   Dropdown(text, values, { "a", "b" }, callback, true)   callback({ selected values })
function Tab:Dropdown(txt, values, default, callback, multi)
	local win = self.win
	local open = false
	local sel = {}
	local obj = {}

	local function collect()
		local t = {}
		for _, v in ipairs(values) do
			if sel[v] then table.insert(t, v) end
		end
		obj.Value = t
	end
	if multi then
		for _, v in ipairs(type(default) == "table" and default or {}) do sel[v] = true end
		collect()
	else
		obj.Value = default ~= nil and default or values[1]
	end

	local box = card(self, 40)
	box.ClipsDescendants = true
	left(win, txt, box, UDim2.new(0.5, 0, 0, 40))
	local cur = label(win, { Size = UDim2.new(0.5, -40, 0, 40), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, 0),
		TextXAlignment = RIGHT, TextTruncate = Enum.TextTruncate.AtEnd }, box, "Sub")
	local chev = glyph(win, box, "chevron-down", "▾", 16, "Sub", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12) })

	local lst = new("ScrollingFrame", { Position = UDim2.fromOffset(8, 44), Size = UDim2.new(1, -16, 0, 0), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 2, AutomaticCanvasSize = AY, CanvasSize = UDim2.new() }, box)
	bind(win, lst, "ScrollBarImageColor3", "Stroke")
	list(lst, 2)

	local buttons, checks = {}, {}
	local function listH() return math.min(#values * 30, 150) end

	local function paint()
		for i, b in ipairs(buttons) do
			local v = values[i]
			local on
			if multi then on = sel[v] and true or false else on = (v == obj.Value) end
			b.TextColor3 = on and win.theme.Accent or win.theme.Sub
			if checks[i] then checks[i].Visible = on end
		end
		if multi then
			local n = #obj.Value
			cur.Text = n == 0 and "None" or (n == 1 and tostring(obj.Value[1]) or (n .. " selected"))
		else
			cur.Text = tostring(obj.Value)
		end
	end

	local function setOpen(v)
		open = v
		lst.Size = UDim2.new(1, -16, 0, listH())
		tween(box, { Size = UDim2.new(1, 0, 0, v and (40 + 4 + listH() + 8) or 40) })
		tween(chev, { Rotation = v and 180 or 0 })
	end

	function obj:Set(v)
		if multi then
			sel = {}
			for _, x in ipairs(type(v) == "table" and v or {}) do sel[x] = true end
			collect()
		else
			self.Value = v
		end
		paint()
		safe(callback, self.Value)
	end
	function obj:Get() return self.Value end

	local function choose(v)
		if multi then
			sel[v] = not sel[v] or nil
			collect()
			paint()
			safe(callback, obj.Value)
		else
			obj:Set(v)
			setOpen(false)
		end
	end

	local function build()
		for _, b in ipairs(buttons) do b:Destroy() end
		buttons, checks = {}, {}
		for n, v in ipairs(values) do
			local b = new("TextButton", { Text = tostring(v), Font = FONT_M, TextSize = 12, BackgroundTransparency = 1, BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 28), LayoutOrder = n, AutoButtonColor = false, TextXAlignment = LEFT }, lst)
			bind(win, b, "BackgroundColor3", "Hover")
			round(b, 6)
			pad(b, 0, 0, 0, 10)
			checks[n] = glyph(win, b, "check", "✓", 14, "Accent", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Visible = false })
			b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.5 end)
			b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
			b.Activated:Connect(function() choose(v) end)
			buttons[n] = b
		end
		paint()
	end

	-- swap the list of options; keeps the current choice when it still exists
	function obj:Refresh(newValues)
		values = newValues
		local changed = false
		if multi then
			for k in pairs(sel) do
				local found = false
				for _, v in ipairs(values) do
					if v == k then found = true break end
				end
				if not found then sel[k] = nil changed = true end
			end
			collect()
		else
			local found = false
			for _, v in ipairs(values) do
				if v == self.Value then found = true break end
			end
			if not found then self.Value = values[1] changed = true end
		end
		build()
		setOpen(false)
		if changed then safe(callback, self.Value) end
	end

	local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), AutoButtonColor = false }, box)
	hit.Activated:Connect(function() setOpen(not open) end)

	build()
	watch(win, paint)
	win.items[txt] = { get = function() return obj.Value end, set = function(v) obj:Set(v) end }
	return obj
end

function Tab:Input(txt, placeholder, callback)
	local win = self.win
	local r = card(self, 40)
	local obj = { Value = "" }
	left(win, txt, r, UDim2.new(0.4, 0, 1, 0))
	local box = new("TextBox", { Text = "", PlaceholderText = placeholder or "", Font = FONT_M, TextSize = 12, ClearTextOnFocus = false,
		BorderSizePixel = 0, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = LEFT, Size = UDim2.new(0.6, -26, 0, 26),
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) }, r)
	bind(win, box, "BackgroundColor3", "Bg")
	bind(win, box, "TextColor3", "Text")
	bind(win, box, "PlaceholderColor3", "Sub")
	round(box, 6)
	pad(box, 0, 8, 0, 8)
	local s = stroke(win, box)
	box.Focused:Connect(function() tween(s, { Color = win.theme.Accent }, 0.1) end)
	box.FocusLost:Connect(function(enter)
		tween(s, { Color = win.theme.Stroke }, 0.1)
		obj.Value = box.Text
		safe(callback, box.Text, enter)
	end)
	function obj:Set(v)
		self.Value = tostring(v)
		box.Text = self.Value
		safe(callback, self.Value, false)
	end
	function obj:Get() return self.Value end
	win.items[txt] = { get = function() return obj.Value end, set = function(v) obj:Set(v) end }
	return obj
end

-- callback(key) fires when the key is pressed, onChange(key) fires when the user rebinds it (Escape clears)
function Tab:Keybind(txt, default, callback, onChange)
	local win = self.win
	local r = card(self, 40)
	local obj = { Value = default }
	local listening = false
	left(win, txt, r, UDim2.new(1, -110, 1, 0))
	local b = new("TextButton", { Text = "", Font = FONT_M, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false,
		Size = UDim2.fromOffset(84, 26), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0) }, r)
	bind(win, b, "BackgroundColor3", "Bg")
	bind(win, b, "TextColor3", "Text")
	round(b, 6)
	stroke(win, b)

	local function render() b.Text = listening and "..." or (obj.Value and obj.Value.Name or "None") end
	render()

	function obj:Set(key, silent)
		self.Value = key
		render()
		if not silent then safe(onChange, key) end
	end
	function obj:Get() return self.Value end

	b.Activated:Connect(function()
		listening = true
		win.listening = true
		render()
	end)
	win:_conn(UIS.InputBegan, function(i)
		if UIS:GetFocusedTextBox() then return end
		if win.listening and not listening then return end -- another keybind is capturing
		if listening then
			if i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				task.defer(function() win.listening = false end)
				obj:Set(i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode or nil)
			end
		elseif obj.Value and i.KeyCode == obj.Value then
			safe(callback, obj.Value)
		end
	end)

	win.items[txt] = {
		get = function() return obj.Value and obj.Value.Name or false end,
		set = function(v) obj:Set(v and Enum.KeyCode[v] or nil, true) end,
	}
	return obj
end

function Tab:ColorPicker(txt, default, callback)
	local win = self.win
	local box = card(self, 40)
	box.ClipsDescendants = true
	local h, s, v = Color3.toHSV(default or Color3.fromRGB(110, 142, 255))
	local obj = { Value = Color3.fromHSV(h, s, v) }
	local open = false

	left(win, txt, box, UDim2.new(1, -80, 0, 40))
	local swatch = new("Frame", { Size = UDim2.fromOffset(36, 20), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), BorderSizePixel = 0 }, box)
	round(swatch, 6)
	stroke(win, swatch)

	local rainbow = {}
	for k = 0, 6 do
		table.insert(rainbow, ColorSequenceKeypoint.new(k / 6, Color3.fromHSV((k / 6) % 1, 1, 1)))
	end

	local page = self.page
	local function makeBar(letter, y, apply)
		label(win, { Text = letter, TextSize = 11, Size = UDim2.fromOffset(16, 20), Position = UDim2.fromOffset(14, y - 6), TextXAlignment = LEFT }, box, "Sub")
		local bar = new("Frame", { Size = UDim2.new(1, -60, 0, 8), Position = UDim2.fromOffset(36, y), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, box)
		round(bar, 4)
		local grad = new("UIGradient", {}, bar)
		local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
			BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bar)
		round(knob, 7)
		stroke(win, knob, "Bg")
		local hit = new("TextButton", { Text = "", BackgroundTransparency = 1, AutoButtonColor = false,
			Size = UDim2.new(1, -60, 0, 26), Position = UDim2.fromOffset(36, y - 9) }, box)
		local function fromX(x) apply(math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)) end
		dragger(win, hit,
			function(p) page.ScrollingEnabled = false fromX(p.X) end,
			function(p) fromX(p.X) end,
			function() page.ScrollingEnabled = true end)
		return grad, knob
	end

	local hG, hK, sG, sK, vG, vK
	local function update(fire)
		obj.Value = Color3.fromHSV(h, s, v)
		swatch.BackgroundColor3 = obj.Value
		hG.Color = ColorSequence.new(rainbow)
		sG.Color = ColorSequence.new(Color3.fromHSV(h, 0, v), Color3.fromHSV(h, 1, v))
		vG.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.fromHSV(h, s, 1))
		hK.Position = UDim2.fromScale(h, 0.5)
		sK.Position = UDim2.fromScale(s, 0.5)
		vK.Position = UDim2.fromScale(v, 0.5)
		if fire then safe(callback, obj.Value) end
	end
	hG, hK = makeBar("H", 56, function(a) h = a update(true) end)
	sG, sK = makeBar("S", 86, function(a) s = a update(true) end)
	vG, vK = makeBar("V", 116, function(a) v = a update(true) end)
	update(false)

	function obj:Set(color)
		h, s, v = Color3.toHSV(color)
		update(true)
	end
	function obj:Get() return self.Value end

	local head = new("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 40), AutoButtonColor = false }, box)
	head.Activated:Connect(function()
		open = not open
		tween(box, { Size = UDim2.new(1, 0, 0, open and 140 or 40) })
	end)

	win.items[txt] = {
		get = function()
			local c = obj.Value
			return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
		end,
		set = function(t) obj:Set(Color3.fromRGB(t[1], t[2], t[3])) end,
	}
	return obj
end

function Tab:Progress(txt, value)
	local win = self.win
	local r = card(self, 48)
	local obj = { Value = 0 }
	left(win, txt, r, UDim2.new(1, -100, 0, 32))
	local pct = label(win, { Size = UDim2.fromOffset(80, 32), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0),
		TextXAlignment = RIGHT }, r, "Sub")
	local bar = new("Frame", { Size = UDim2.new(1, -28, 0, 6), Position = UDim2.fromOffset(14, 34), BorderSizePixel = 0 }, r)
	bind(win, bar, "BackgroundColor3", "Stroke")
	round(bar, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
	bind(win, fill, "BackgroundColor3", "Accent")
	round(fill, 3)
	function obj:Set(x)
		x = math.clamp(tonumber(x) or 0, 0, 1)
		self.Value = x
		tween(fill, { Size = UDim2.fromScale(x, 1) }, 0.2)
		pct.Text = math.floor(x * 100 + 0.5) .. "%"
	end
	function obj:Get() return self.Value end
	obj:Set(value or 0)
	return obj
end

------------------------------------------------------------ global theme helpers
function Nova:SetTheme(t)
	for win in pairs(Nova._wins) do win:SetTheme(t) end
end

function Nova:SetAccent(color)
	Nova:SetTheme({ Accent = color })
end

return Nova
