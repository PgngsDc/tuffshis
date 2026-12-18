-- Mantis UI v1.0.0 | Original, MIT-licensed Roblox client UI library.
-- Run from a LocalScript. Standard Studio installation: require a ModuleScript.
local Mantis = {}
local Defaults = {Title = "Mantis", Accent = {181, 239, 138}, Opacity = 0.95}
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local function make(class, props, parent)
    local object = Instance.new(class)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end
local function round(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, parent)
end
local function text(parent, value, size)
    return make("TextLabel", {BackgroundTransparency = 1, Text = value, TextColor3 = Color3.fromRGB(221, 226, 222), Font = Enum.Font.Gotham, TextSize = size or 12, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 24)}, parent)
end
local function button(parent, value)
    local b = make("TextButton", {BackgroundColor3 = Color3.fromRGB(35, 41, 37), Text = value, TextColor3 = Color3.fromRGB(225, 233, 226), Font = Enum.Font.Gotham, TextSize = 12, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 30)}, parent)
    round(b)
    return b
end

function Mantis:CreateWindow(options)
    options = options or {}
    local player = Players.LocalPlayer
    assert(player, "Mantis must run on the client from a LocalScript")
    local accent = options.Accent or Color3.fromRGB(Defaults.Accent[1], Defaults.Accent[2], Defaults.Accent[3])
    local connections, accentObjects = {}, {}
    local function track(connection) table.insert(connections, connection); return connection end
    local function color(object, property) table.insert(accentObjects, {object, property}); object[property] = accent end
    local gui = make("ScreenGui", {Name = "Mantis", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
    local frame = make("Frame", {Name = "Window", BackgroundColor3 = Color3.fromRGB(20, 24, 22), BackgroundTransparency = 1 - (options.Opacity or Defaults.Opacity), Position = UDim2.new(0.5, -310, 0.5, -210), Size = UDim2.fromOffset(620, 420), ClipsDescendants = true}, gui)
    round(frame, 9)
    local stroke = make("UIStroke", {Thickness = 1, Transparency = 0.55}, frame); color(stroke, "Color")
    local header = make("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 52), Active = true}, frame)
    local title = text(header, options.Title or Defaults.Title, 16); title.Position = UDim2.fromOffset(20, 12); title.Size = UDim2.new(1, -80, 0, 28)
    local close = button(header, "−"); close.Size = UDim2.fromOffset(28, 28); close.Position = UDim2.new(1, -42, 0, 12)
    track(close.Activated:Connect(function() frame.Visible = false end))
    local sidebar = make("Frame", {BackgroundColor3 = Color3.fromRGB(16, 20, 18), Position = UDim2.fromOffset(0, 52), Size = UDim2.new(0, 135, 1, -52)}, frame)
    make("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, sidebar)
    make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
    local body = make("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(150, 65), Size = UDim2.new(1, -165, 1, -80)}, frame)
    local pages = {}
    local window = {}
    local dragging, dragStart, startPosition, resizing, resizeStart, startSize
    track(header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPosition = frame.Position
        end
    end))
    local grip = button(frame, "⋰"); grip.Position = UDim2.new(1, -20, 1, -20); grip.Size = UDim2.fromOffset(20, 20)
    track(grip.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true; resizeStart = input.Position; startSize = frame.AbsoluteSize
        end
    end))
    track(UIS.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        elseif resizing then
            local delta = input.Position - resizeStart
            frame.Size = UDim2.fromOffset(math.max(480, startSize.X + delta.X), math.max(320, startSize.Y + delta.Y))
        end
    end))
    track(UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false; resizing = false end
    end))
    track(UIS.InputBegan:Connect(function(input, processed)
        if not processed and input.KeyCode == (options.ToggleKey or Enum.KeyCode.RightShift) then frame.Visible = not frame.Visible end
    end))
    function window:SetAccent(value)
        accent = value
        for _, item in ipairs(accentObjects) do if item[1].Parent then item[1][item[2]] = value end end
    end
    function window:SetOpacity(value) frame.BackgroundTransparency = 1 - math.clamp(value, 0.2, 1) end
    function window:Toggle() frame.Visible = not frame.Visible end
    function window:Destroy()
        for _, connection in ipairs(connections) do connection:Disconnect() end
        gui:Destroy()
    end
    function window:CreateTab(tabOptions)
        tabOptions = tabOptions or {}
        local tabButton = button(sidebar, tabOptions.Title or "Tab")
        local page = make("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, Visible = #pages == 0}, body)
        make("UIListLayout", {Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        make("UIPadding", {PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 6)}, page)
        table.insert(pages, page)
        local function selectTab()
            for _, other in ipairs(pages) do other.Visible = other == page end
        end
        track(tabButton.Activated:Connect(selectTab))
        local tab = {}
        function tab:CreateSection(sectionOptions)
            sectionOptions = sectionOptions or {}
            local container = make("Frame", {BackgroundColor3 = Color3.fromRGB(27, 32, 29), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, page)
            round(container)
            make("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, container)
            make("UIListLayout", {Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder}, container)
            text(container, sectionOptions.Title or "Section", 13)
            local section = {}
            function section:AddLabel(value) return text(container, value) end
            function section:AddButton(config)
                local b = button(container, config.Title or "Button")
                track(b.Activated:Connect(function() if config.Callback then config.Callback() end end))
                return b
            end
            function section:AddToggle(config)
                local value = config.Default == true
                local b = button(container, "")
                local label = text(b, config.Title or "Toggle"); label.Position = UDim2.fromOffset(10, 3); label.Size = UDim2.new(1, -50, 1, -6)
                local indicator = make("Frame", {Size = UDim2.fromOffset(26, 14), Position = UDim2.new(1, -36, 0.5, -7)}, b); round(indicator, 7)
                local knob = make("Frame", {BackgroundColor3 = Color3.fromRGB(230, 240, 233), Size = UDim2.fromOffset(10, 10)}, indicator); round(knob, 5)
                local control = {}
                function control:Set(nextValue)
                    value = nextValue == true
                    indicator.BackgroundColor3 = value and accent or Color3.fromRGB(65, 74, 68)
                    knob.Position = UDim2.fromOffset(value and 14 or 2, 2)
                    if config.Callback then config.Callback(value) end
                end
                track(b.Activated:Connect(function() control:Set(not value) end))
                track(indicator:GetPropertyChangedSignal("Parent"):Connect(function() end))
                control:Set(value)
                function control:Get() return value end
                return control
            end
            function section:AddSlider(config)
                local min, max = config.Min or 0, config.Max or 100
                assert(max > min, "Slider Max must be greater than Min")
                local step = config.Step or 1
                assert(step > 0, "Slider Step must be positive")
                local value = math.clamp(config.Default or min, min, max)
                local row = make("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 43)}, container)
                local label = text(row, "")
                local bar = make("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(58, 67, 61), Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 4)}, row); round(bar)
                local fill = make("Frame", {BorderSizePixel = 0, Size = UDim2.fromScale(0, 1)}, bar); color(fill, "BackgroundColor3"); round(fill)
                local control, active = {}, false
                function control:Set(nextValue)
                    value = math.clamp(min + math.floor((nextValue - min) / step + 0.5) * step, min, max)
                    label.Text = (config.Title or "Slider") .. "   " .. tostring(value)
                    fill.Size = UDim2.fromScale((value - min) / (max - min), 1)
                    if config.Callback then config.Callback(value) end
                end
                local function update(x) control:Set(min + math.clamp((x - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1) * (max - min)) end
                track(bar.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then active = true; update(input.Position.X) end
                end))
                track(UIS.InputChanged:Connect(function(input)
                    if active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then update(input.Position.X) end
                end))
                track(UIS.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then active = false end
                end))
                control:Set(value)
                function control:Get() return value end
                return control
            end
            function section:AddDropdown(config)
                local options = config.Options or {}
                assert(#options > 0, "Dropdown needs at least one option")
                local value = config.Default or options[1]
                local b = button(container, "")
                local list = make("Frame", {BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false}, container)
                make("UIListLayout", {Padding = UDim.new(0, 4)}, list)
                local control = {}
                function control:Set(nextValue)
                    assert(table.find(options, nextValue), "Unknown dropdown option")
                    value = nextValue; b.Text = (config.Title or "Select") .. ": " .. value .. "  ▾"; list.Visible = false
                    if config.Callback then config.Callback(value) end
                end
                for _, option in ipairs(options) do
                    local item = button(list, option)
                    track(item.Activated:Connect(function() control:Set(option) end))
                end
                track(b.Activated:Connect(function() list.Visible = not list.Visible end))
                control:Set(value)
                function control:Get() return value end
                return control
            end
            function section:AddInput(config)
                local box = make("TextBox", {BackgroundColor3 = Color3.fromRGB(35, 41, 37), TextColor3 = Color3.fromRGB(225, 233, 226), PlaceholderText = config.Title or "Text", Text = config.Default or "", Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, Size = UDim2.new(1, 0, 0, 30)}, container); round(box)
                track(box.FocusLost:Connect(function() if config.Callback then config.Callback(box.Text) end end))
                return box
            end
            function section:AddKeybind(config)
                local key = config.Default or Enum.KeyCode.E
                local listening = false
                local b = button(container, (config.Title or "Keybind") .. ": " .. key.Name)
                track(b.Activated:Connect(function() listening = true; b.Text = "Press a key…" end))
                track(UIS.InputBegan:Connect(function(input, processed)
                    if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
                    if listening then key = input.KeyCode; listening = false; b.Text = (config.Title or "Keybind") .. ": " .. key.Name
                    elseif input.KeyCode == key and config.Callback then config.Callback(key) end
                end))
                return b
            end
            return section
        end
        return tab
    end
    return window
end
return Mantis
