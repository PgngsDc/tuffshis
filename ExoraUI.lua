--[[
	ExoraUI Library
	A lightweight Luau UI library for Roblox.

	Usage (exploit / loadstring):
		local ExoraUI = loadstring(game:HttpGet("YOUR_RAW_URL/ExoraUI.lua"))()

	Or paste the whole file and finish with:
		return ExoraUI

	Quick start:
		local Window = ExoraUI:CreateWindow({ Title = "Exora", SubTitle = "v1.0" })
		local Tab = Window:CreateTab({ Name = "Main", Icon = "" })
		local Section = Tab:CreateSection("Combat")
		Section:AddButton({ Text = "Click me", Callback = function() print("hi") end })

	Components: Window, Tab, Section, Button, Toggle, Slider, Dropdown,
	            Textbox, Label, Keybind, ColorPicker, Notifications, Config.
--]]

local ExoraUI = {}
ExoraUI.__index = ExoraUI

----------------------------------------------------------------------
-- Services
----------------------------------------------------------------------
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer and LocalPlayer:GetMouse()

----------------------------------------------------------------------
-- Theme
----------------------------------------------------------------------
local Theme = {
	Background   = Color3.fromRGB(20, 20, 24),
	Topbar       = Color3.fromRGB(26, 26, 31),
	Sidebar      = Color3.fromRGB(24, 24, 29),
	Element      = Color3.fromRGB(32, 32, 38),
	ElementHover = Color3.fromRGB(40, 40, 47),
	Stroke       = Color3.fromRGB(45, 45, 52),
	Accent       = Color3.fromRGB(120, 95, 255),
	AccentDim    = Color3.fromRGB(80, 65, 170),
	Text         = Color3.fromRGB(235, 235, 240),
	TextDim      = Color3.fromRGB(150, 150, 160),
	Toggle       = Color3.fromRGB(55, 55, 62),
}

ExoraUI.Theme = Theme
ExoraUI.Flags = {}          -- stores values of named elements
ExoraUI._windows = {}

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function new(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	return inst
end

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius or 6), Parent = parent })
end

local function stroke(parent, color, thickness)
	return new("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function pad(parent, all)
	return new("UIPadding", {
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all),
		PaddingRight = UDim.new(0, all),
		Parent = parent,
	})
end

local function tween(inst, time, props, style, dir)
	local info = TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function getParentGui()
	-- Prefer gethui() in exploit environments, fall back to CoreGui / PlayerGui.
	local ok, hui = pcall(function()
		return gethui and gethui()
	end)
	if ok and hui then return hui end
	local ok2 = pcall(function() return CoreGui.Name end)
	if ok2 then return CoreGui end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function makeDraggable(frame, handle)
	handle = handle or frame
	local dragging, dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

----------------------------------------------------------------------
-- Config (save / load) -- requires exploit file API (writefile/readfile)
----------------------------------------------------------------------
local hasFileAPI = (typeof(writefile) == "function")
	and (typeof(readfile) == "function")
	and (typeof(isfile) == "function")

local HttpService = game:GetService("HttpService")

function ExoraUI:SaveConfig(name)
	if not hasFileAPI then
		warn("[ExoraUI] File API unavailable; cannot save config.")
		return false
	end
	local data = {}
	for flag, v in pairs(self.Flags) do
		local val = v.Value
		if typeof(val) == "Color3" then
			data[flag] = { __type = "Color3", r = val.R, g = val.G, b = val.B }
		elseif typeof(val) == "EnumItem" then
			data[flag] = { __type = "KeyCode", name = val.Name }
		else
			data[flag] = val
		end
	end
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, data)
	if not ok then return false end
	writefile((name or "ExoraUI") .. ".json", encoded)
	return true
end

function ExoraUI:LoadConfig(name)
	if not hasFileAPI then return false end
	local file = (name or "ExoraUI") .. ".json"
	if not isfile(file) then return false end
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(readfile(file))
	end)
	if not ok then return false end
	for flag, raw in pairs(decoded) do
		local entry = self.Flags[flag]
		if entry and entry.Set then
			local val = raw
			if typeof(raw) == "table" and raw.__type == "Color3" then
				val = Color3.new(raw.r, raw.g, raw.b)
			elseif typeof(raw) == "table" and raw.__type == "KeyCode" then
				val = Enum.KeyCode[raw.name]
			end
			pcall(entry.Set, val)
		end
	end
	return true
end

----------------------------------------------------------------------
-- Notifications
----------------------------------------------------------------------
local NotifHolder

local function ensureNotifHolder(screen)
	if NotifHolder and NotifHolder.Parent then return NotifHolder end
	NotifHolder = new("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -14),
		Size = UDim2.new(0, 300, 1, -28),
		Parent = screen,
	}, {
		new("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8),
		}),
	})
	return NotifHolder
end

function ExoraUI:Notify(opts)
	opts = opts or {}
	local title = opts.Title or "Notification"
	local text = opts.Text or opts.Content or ""
	local duration = opts.Duration or 4
	local holder = ensureNotifHolder(self._screen or getParentGui())

	local card = new("Frame", {
		BackgroundColor3 = Theme.Element,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = holder,
	}, {})
	corner(card, 8)
	local st = stroke(card, Theme.Stroke)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = card,
	})
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })
	local accentBar = new("Frame", {
		BackgroundColor3 = Theme.Accent, Size = UDim2.new(0, 3, 1, 0),
		Position = UDim2.new(0, 0, 0, 0), BorderSizePixel = 0, Parent = card,
	})
	corner(accentBar, 2)

	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18),
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = title, Parent = card,
	})
	if text ~= "" then
		new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, Font = Enum.Font.Gotham, TextSize = 12,
			TextColor3 = Theme.TextDim, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, Text = text, Parent = card,
		})
	end

	tween(card, 0.2, { BackgroundTransparency = 0 })
	tween(st, 0.2, { Transparency = 0 })

	task.delay(duration, function()
		tween(card, 0.25, { BackgroundTransparency = 1 })
		for _, d in ipairs(card:GetDescendants()) do
			if d:IsA("TextLabel") then tween(d, 0.25, { TextTransparency = 1 }) end
			if d:IsA("UIStroke") then tween(d, 0.25, { Transparency = 1 }) end
			if d:IsA("Frame") then tween(d, 0.25, { BackgroundTransparency = 1 }) end
		end
		task.wait(0.3)
		card:Destroy()
	end)
end

----------------------------------------------------------------------
-- Element methods (attached to a Section)
----------------------------------------------------------------------
local Section = {}
Section.__index = Section

local function registerFlag(self, flag, value, setter)
	if not flag then return end
	ExoraUI.Flags[flag] = { Value = value, Set = setter }
end

local function baseElement(parent, height)
	local holder = new("Frame", {
		BackgroundColor3 = Theme.Element,
		Size = UDim2.new(1, 0, 0, height or 36),
		Parent = parent,
	})
	corner(holder, 6)
	stroke(holder, Theme.Stroke)
	return holder
end

function Section:AddLabel(text)
	local lbl = new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20),
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left, Text = text or "Label",
		Parent = self._container,
	})
	return {
		Set = function(t) lbl.Text = t end,
		Instance = lbl,
	}
end

function Section:AddButton(opts)
	opts = opts or {}
	local holder = baseElement(self._container, 36)
	local btn = new("TextButton", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		Text = opts.Text or "Button", AutoButtonColor = false, Parent = holder,
	})
	btn.MouseEnter:Connect(function() tween(holder, 0.12, { BackgroundColor3 = Theme.ElementHover }) end)
	btn.MouseLeave:Connect(function() tween(holder, 0.12, { BackgroundColor3 = Theme.Element }) end)
	btn.MouseButton1Click:Connect(function()
		tween(holder, 0.08, { BackgroundColor3 = Theme.AccentDim })
		task.wait(0.08)
		tween(holder, 0.12, { BackgroundColor3 = Theme.ElementHover })
		if opts.Callback then task.spawn(opts.Callback) end
	end)
	return { Instance = btn, SetText = function(t) btn.Text = t end }
end

function Section:AddToggle(opts)
	opts = opts or {}
	local state = opts.Default or false
	local holder = baseElement(self._container, 36)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Toggle", Parent = holder,
	})
	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 38, 0, 20), BackgroundColor3 = Theme.Toggle, Parent = holder,
	})
	corner(pill, 10)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.new(0, 16, 0, 16), BackgroundColor3 = Theme.Text, Parent = pill,
	})
	corner(knob, 8)

	local api = {}
	local function render(animate)
		local t = animate and 0.15 or 0
		if state then
			tween(pill, t, { BackgroundColor3 = Theme.Accent })
			tween(knob, t, { Position = UDim2.new(1, -18, 0.5, 0) })
		else
			tween(pill, t, { BackgroundColor3 = Theme.Toggle })
			tween(knob, t, { Position = UDim2.new(0, 2, 0.5, 0) })
		end
	end
	function api.Set(v)
		state = v and true or false
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = state end
		render(true)
		if opts.Callback then task.spawn(opts.Callback, state) end
	end
	function api.Get() return state end

	local btn = new("TextButton", { BackgroundTransparency = 1, Text = "", Size = UDim2.new(1, 0, 1, 0), Parent = holder })
	btn.MouseButton1Click:Connect(function() api.Set(not state) end)

	registerFlag(self, opts.Flag, state, api.Set)
	render(false)
	if opts.Callback and state then task.spawn(opts.Callback, state) end
	return api
end

function Section:AddSlider(opts)
	opts = opts or {}
	local min = opts.Min or 0
	local max = opts.Max or 100
	local value = math.clamp(opts.Default or min, min, max)
	local decimals = opts.Decimals or 0
	local suffix = opts.Suffix or ""

	local function round(v)
		local m = 10 ^ decimals
		return math.floor(v * m + 0.5) / m
	end

	local holder = baseElement(self._container, 48)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -70, 0, 20), Position = UDim2.new(0, 12, 0, 4),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Slider", Parent = holder,
	})
	local valLabel = new("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.new(0, 60, 0, 20), Position = UDim2.new(1, -12, 0, 4),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Right, Text = tostring(value) .. suffix, Parent = holder,
	})
	local track = new("Frame", {
		Size = UDim2.new(1, -24, 0, 6), Position = UDim2.new(0, 12, 1, -14),
		BackgroundColor3 = Theme.Toggle, Parent = holder,
	})
	corner(track, 3)
	local fill = new("Frame", {
		Size = UDim2.new((value - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = Theme.Accent, Parent = track,
	})
	corner(fill, 3)

	local api = {}
	local function render()
		local alpha = (value - min) / (max - min)
		tween(fill, 0.08, { Size = UDim2.new(alpha, 0, 1, 0) })
		valLabel.Text = tostring(value) .. suffix
	end
	function api.Set(v)
		value = round(math.clamp(v, min, max))
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = value end
		render()
		if opts.Callback then task.spawn(opts.Callback, value) end
	end
	function api.Get() return value end

	local dragging = false
	local function update(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		api.Set(min + (max - min) * alpha)
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			update(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
			update(input.Position.X)
		end
	end)

	registerFlag(self, opts.Flag, value, api.Set)
	render()
	return api
end

function Section:AddDropdown(opts)
	opts = opts or {}
	local options = opts.Options or {}
	local multi = opts.Multi or false
	local selected = opts.Default or (multi and {} or nil)

	local holder = baseElement(self._container, 36)
	local header = new("TextButton", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), Text = "",
		AutoButtonColor = false, Parent = holder,
	})
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -40, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Dropdown", Parent = header,
	})
	local function displayText()
		if multi then
			local n = 0 for _ in pairs(selected) do n += 1 end
			return n == 0 and "None" or (n .. " selected")
		end
		return selected and tostring(selected) or "..."
	end
	local valLabel = new("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, 120, 1, 0), Position = UDim2.new(1, -30, 0.5, 0),
		Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Right, Text = displayText(), Parent = header,
	})
	local arrow = new("TextLabel", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(1, -8, 0.5, 0),
		Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.TextDim,
		Text = "v", Parent = header,
	})

	local listFrame = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0, 0, 0, 36),
		ClipsDescendants = true, Parent = holder,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }),
	})

	local open = false
	local api = {}
	local optionButtons = {}

	local function isSelected(o)
		if multi then return selected[o] == true end
		return selected == o
	end

	local function refresh()
		valLabel.Text = displayText()
		for o, b in pairs(optionButtons) do
			b.BackgroundColor3 = isSelected(o) and Theme.AccentDim or Theme.Background
			b.TextColor3 = isSelected(o) and Theme.Text or Theme.TextDim
		end
	end

	function api.Set(v)
		selected = v
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = selected end
		refresh()
		if opts.Callback then task.spawn(opts.Callback, selected) end
	end
	function api.Get() return selected end
	function api.Refresh(newOptions)
		options = newOptions or options
		for _, b in pairs(optionButtons) do b:Destroy() end
		optionButtons = {}
		for _, o in ipairs(options) do
			local ob = new("TextButton", {
				BackgroundColor3 = Theme.Background, Size = UDim2.new(1, 0, 0, 26),
				Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.TextDim,
				Text = tostring(o), AutoButtonColor = false, Parent = listFrame,
			})
			corner(ob, 4)
			optionButtons[o] = ob
			ob.MouseButton1Click:Connect(function()
				if multi then
					selected[o] = (not selected[o]) or nil
					api.Set(selected)
				else
					api.Set(o)
				end
			end)
		end
		refresh()
	end

	local function setOpen(v)
		open = v
		listFrame.Visible = true
		if open then
			tween(arrow, 0.15, { Rotation = 180 })
			holder.Size = UDim2.new(1, 0, 0, 36 + listFrame.AbsoluteSize.Y)
		else
			tween(arrow, 0.15, { Rotation = 0 })
			holder.Size = UDim2.new(1, 0, 0, 36)
		end
	end
	header.MouseButton1Click:Connect(function() setOpen(not open) end)

	api.Refresh(options)
	registerFlag(self, opts.Flag, selected, api.Set)
	-- keep height synced when the list changes size
	listFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if open then holder.Size = UDim2.new(1, 0, 0, 36 + listFrame.AbsoluteSize.Y) end
	end)
	return api
end

function Section:AddTextbox(opts)
	opts = opts or {}
	local value = opts.Default or ""
	local holder = baseElement(self._container, 36)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(0.45, -12, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Input", Parent = holder,
	})
	local boxBg = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0.5, -10, 0, 24), BackgroundColor3 = Theme.Background, Parent = holder,
	})
	corner(boxBg, 4)
	local box = new("TextBox", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -12, 1, 0), Position = UDim2.new(0, 8, 0, 0),
		Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Text,
		PlaceholderText = opts.Placeholder or "...", PlaceholderColor3 = Theme.TextDim,
		Text = value, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
		Parent = boxBg,
	})
	local api = {}
	function api.Set(v) box.Text = tostring(v) end
	function api.Get() return box.Text end
	box.FocusLost:Connect(function(enter)
		value = box.Text
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = value end
		if opts.Callback then task.spawn(opts.Callback, value, enter) end
	end)
	registerFlag(self, opts.Flag, value, api.Set)
	return api
end

function Section:AddKeybind(opts)
	opts = opts or {}
	local key = opts.Default or Enum.KeyCode.RightShift
	local holder = baseElement(self._container, 36)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Keybind", Parent = holder,
	})
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 90, 0, 24), BackgroundColor3 = Theme.Background,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Theme.Text,
		Text = key.Name, AutoButtonColor = false, Parent = holder,
	})
	corner(btn, 4)

	local listening = false
	local api = {}
	function api.Set(k)
		key = k
		btn.Text = key.Name
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = key end
	end
	function api.Get() return key end

	btn.MouseButton1Click:Connect(function()
		listening = true
		btn.Text = "..."
	end)
	UserInputService.InputBegan:Connect(function(input, gp)
		if listening and input.UserInputType == Enum.UserInputType.Keyboard then
			listening = false
			if input.KeyCode == Enum.KeyCode.Escape then
				btn.Text = key.Name
				return
			end
			api.Set(input.KeyCode)
			return
		end
		if not gp and input.KeyCode == key and not listening then
			if opts.Callback then task.spawn(opts.Callback) end
		end
	end)
	registerFlag(self, opts.Flag, key, api.Set)
	return api
end

function Section:AddColorPicker(opts)
	opts = opts or {}
	local color = opts.Default or Color3.fromRGB(255, 255, 255)
	local h, s, v = Color3.toHSV(color)

	local holder = baseElement(self._container, 36)
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -60, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left, Text = opts.Text or "Color", Parent = holder,
	})
	local preview = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 36, 0, 22), BackgroundColor3 = color, Text = "",
		AutoButtonColor = false, Parent = holder,
	})
	corner(preview, 4)
	stroke(preview, Theme.Stroke)

	-- expandable picker
	local panel = new("Frame", {
		BackgroundColor3 = Theme.Background, Size = UDim2.new(1, -20, 0, 0),
		Position = UDim2.new(0, 10, 0, 40), ClipsDescendants = true,
		Visible = false, Parent = holder,
	})
	corner(panel, 6)
	local satVal = new("ImageLabel", {
		Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(1, -20, 0, 90),
		Image = "rbxassetid://4155801252", BackgroundColor3 = Color3.fromHSV(h, 1, 1), Parent = panel,
	})
	corner(satVal, 4)
	local svCursor = new("Frame", {
		Size = UDim2.new(0, 6, 0, 6), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1), Parent = satVal,
	})
	corner(svCursor, 3)
	local hueBar = new("Frame", {
		Position = UDim2.new(0, 10, 0, 108), Size = UDim2.new(1, -20, 0, 14),
		BackgroundColor3 = Color3.new(1, 1, 1), Parent = panel,
	})
	corner(hueBar, 4)
	new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
		}),
		Parent = hueBar,
	})
	local hueCursor = new("Frame", {
		Size = UDim2.new(0, 3, 1, 2), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(h, 0, 0.5, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = hueBar,
	})

	local api = {}
	local function render()
		color = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = color
		satVal.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svCursor.Position = UDim2.new(s, 0, 1 - v, 0)
		hueCursor.Position = UDim2.new(h, 0, 0.5, 0)
		if opts.Flag then ExoraUI.Flags[opts.Flag].Value = color end
		if opts.Callback then task.spawn(opts.Callback, color) end
	end
	function api.Set(c)
		h, s, v = Color3.toHSV(c)
		render()
	end
	function api.Get() return color end

	local draggingSV, draggingHue = false, false
	satVal.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then draggingSV = true end
	end)
	hueBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then draggingHue = true end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then draggingSV, draggingHue = false, false end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		if draggingSV then
			s = math.clamp((i.Position.X - satVal.AbsolutePosition.X) / satVal.AbsoluteSize.X, 0, 1)
			v = 1 - math.clamp((i.Position.Y - satVal.AbsolutePosition.Y) / satVal.AbsoluteSize.Y, 0, 1)
			render()
		elseif draggingHue then
			h = math.clamp((i.Position.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
			render()
		end
	end)

	local open = false
	preview.MouseButton1Click:Connect(function()
		open = not open
		panel.Visible = true
		if open then
			holder.Size = UDim2.new(1, 0, 0, 170)
			panel.Size = UDim2.new(1, -20, 0, 130)
		else
			holder.Size = UDim2.new(1, 0, 0, 36)
			panel.Size = UDim2.new(1, -20, 0, 0)
		end
	end)

	registerFlag(self, opts.Flag, color, api.Set)
	render()
	return api
end

----------------------------------------------------------------------
-- Tab
----------------------------------------------------------------------
local Tab = {}
Tab.__index = Tab

function Tab:CreateSection(title)
	local sectionHolder = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = self._page,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = sectionHolder })
	if title then
		new("TextLabel", {
			BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22),
			Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left, Text = title, Parent = sectionHolder,
		})
	end
	local container = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y, Parent = sectionHolder,
	})
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = container })

	return setmetatable({ _container = container, _window = self._window }, Section)
end

-- Convenience: let elements be added straight to a tab (auto-wrapped section)
function Tab:_default()
	if not self._defaultSection then
		self._defaultSection = self:CreateSection(nil)
	end
	return self._defaultSection
end
for _, m in ipairs({ "AddButton", "AddToggle", "AddSlider", "AddDropdown",
	"AddTextbox", "AddLabel", "AddKeybind", "AddColorPicker" }) do
	Tab[m] = function(self, ...) return self:_default()[m](self:_default(), ...) end
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
local Window = {}
Window.__index = Window

function Window:CreateTab(opts)
	opts = opts or {}
	local name = opts.Name or opts.Title or "Tab"

	-- tab button in sidebar
	local tabBtn = new("TextButton", {
		BackgroundColor3 = Theme.Element, BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34), Text = "",
		AutoButtonColor = false, Parent = self._tabList,
	})
	corner(tabBtn, 6)
	local tabLabel = new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 12, 0, 0),
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Theme.TextDim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = (opts.Icon and (opts.Icon .. "  ") or "") .. name, Parent = tabBtn,
	})

	-- page (scrolling content area)
	local page = new("ScrollingFrame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0),
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent,
		Visible = false, Parent = self._pages,
	})
	new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = page })
	new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 8), Parent = page })

	local tabObj = setmetatable({ _page = page, _window = self }, Tab)

	local function select()
		for _, t in ipairs(self._tabs) do
			t.page.Visible = false
			tween(t.btn, 0.12, { BackgroundTransparency = 1 })
			tween(t.label, 0.12, { TextColor3 = Theme.TextDim })
		end
		page.Visible = true
		tween(tabBtn, 0.12, { BackgroundTransparency = 0, BackgroundColor3 = Theme.Element })
		tween(tabLabel, 0.12, { TextColor3 = Theme.Text })
	end
	tabBtn.MouseButton1Click:Connect(select)
	tabBtn.MouseEnter:Connect(function()
		if not page.Visible then tween(tabLabel, 0.12, { TextColor3 = Theme.Text }) end
	end)
	tabBtn.MouseLeave:Connect(function()
		if not page.Visible then tween(tabLabel, 0.12, { TextColor3 = Theme.TextDim }) end
	end)

	table.insert(self._tabs, { btn = tabBtn, label = tabLabel, page = page, obj = tabObj })
	if #self._tabs == 1 then select() end
	return tabObj
end

function Window:Toggle()
	self._root.Visible = not self._root.Visible
end

function Window:Destroy()
	self._screen:Destroy()
end

----------------------------------------------------------------------
-- CreateWindow
----------------------------------------------------------------------
function ExoraUI:CreateWindow(opts)
	opts = opts or {}
	local title = opts.Title or "ExoraUI"
	local subtitle = opts.SubTitle or opts.Subtitle or ""
	local size = opts.Size or UDim2.new(0, 560, 0, 380)
	local toggleKey = opts.ToggleKey or Enum.KeyCode.RightControl

	-- clean up any previous instance with the same name
	local parentGui = getParentGui()
	local existing = parentGui:FindFirstChild("ExoraUI_" .. title)
	if existing then existing:Destroy() end

	local screen = new("ScreenGui", {
		Name = "ExoraUI_" .. title,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		Parent = parentGui,
	})
	self._screen = screen

	local root = new("Frame", {
		Name = "Root", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Size = size,
		BackgroundColor3 = Theme.Background, Parent = screen,
	})
	corner(root, 10)
	stroke(root, Theme.Stroke)

	-- topbar
	local topbar = new("Frame", {
		BackgroundColor3 = Theme.Topbar, Size = UDim2.new(1, 0, 0, 40), Parent = root,
	})
	corner(topbar, 10)
	new("Frame", { -- cover bottom corners of topbar
		BackgroundColor3 = Theme.Topbar, BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -10), Size = UDim2.new(1, 0, 0, 10), Parent = topbar,
	})
	new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -120, 1, 0), Position = UDim2.new(0, 16, 0, 0),
		Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title .. (subtitle ~= "" and ("  <font color=\"#888\">" .. subtitle .. "</font>") or ""),
		RichText = true, Parent = topbar,
	})
	local closeBtn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0, 24, 0, 24), BackgroundColor3 = Theme.Element,
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Theme.Text,
		Text = "X", AutoButtonColor = false, Parent = topbar,
	})
	corner(closeBtn, 6)
	closeBtn.MouseButton1Click:Connect(function() root.Visible = false end)
	makeDraggable(root, topbar)

	-- sidebar
	local sidebar = new("Frame", {
		BackgroundColor3 = Theme.Sidebar, Position = UDim2.new(0, 0, 0, 40),
		Size = UDim2.new(0, 150, 1, -40), Parent = root,
	})
	local tabList = new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Parent = sidebar,
	})
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabList })
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10), Parent = tabList })

	-- pages container
	local pages = new("Frame", {
		BackgroundTransparency = 1, Position = UDim2.new(0, 150, 0, 40),
		Size = UDim2.new(1, -150, 1, -40), Parent = root,
	})
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 6), Parent = pages })

	-- toggle visibility keybind
	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			root.Visible = not root.Visible
		end
	end)

	local win = setmetatable({
		_screen = screen, _root = root, _tabList = tabList,
		_pages = pages, _tabs = {},
	}, Window)
	table.insert(self._windows, win)
	return win
end

----------------------------------------------------------------------
return ExoraUI
