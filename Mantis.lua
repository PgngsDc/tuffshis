-- Mantis UI v2.0.0
-- Original, MIT-licensed Roblox client UI library.
-- Studio: place this file in a ModuleScript and require it from a LocalScript.
-- Remote loading is intentionally left to the host application.

local Mantis = {
    Version = "2.0.0",
    Flags = {},
    Options = {},
}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local THEMES = {
    Dark = {
        Background = Color3.fromRGB(8, 8, 10),
        Surface = Color3.fromRGB(13, 13, 16),
        SurfaceAlt = Color3.fromRGB(19, 19, 23),
        SurfaceHover = Color3.fromRGB(27, 27, 32),
        Text = Color3.fromRGB(239, 239, 242),
        Muted = Color3.fromRGB(137, 138, 146),
        Border = Color3.fromRGB(39, 39, 46),
        Track = Color3.fromRGB(34, 34, 40),
        Input = Color3.fromRGB(10, 10, 13),
    },
    Light = {
        Background = Color3.fromRGB(241, 245, 241),
        Surface = Color3.fromRGB(255, 255, 255),
        SurfaceAlt = Color3.fromRGB(232, 239, 232),
        SurfaceHover = Color3.fromRGB(220, 232, 221),
        Text = Color3.fromRGB(30, 40, 32),
        Muted = Color3.fromRGB(100, 115, 102),
        Border = Color3.fromRGB(203, 216, 204),
        Track = Color3.fromRGB(205, 217, 206),
        Input = Color3.fromRGB(247, 250, 247),
    },
}

local DEFAULT_ACCENT = Color3.fromRGB(218, 220, 226)

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
    }, parent)
end

local function outline(parent, color, transparency)
    return create("UIStroke", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = 1,
    }, parent)
end

local function tween(object, duration, properties)
    local animation = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        properties
    )
    animation:Play()
    return animation
end

local function safeCallback(callback, ...)
    if type(callback) ~= "function" then
        return
    end

    local arguments = table.pack(...)
    local ok, message = xpcall(function()
        callback(table.unpack(arguments, 1, arguments.n))
    end, debug.traceback)

    if not ok then
        warn("[Mantis] Callback error:\n" .. tostring(message))
    end
end

local function makeText(parent, value, size, color, properties)
    local settings = {
        BackgroundTransparency = 1,
        Text = tostring(value or ""),
        TextColor3 = color,
        Font = Enum.Font.Gotham,
        TextSize = size or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        BorderSizePixel = 0,
    }

    for key, item in pairs(properties or {}) do
        settings[key] = item
    end

    return create("TextLabel", settings, parent)
end

local function makeButton(parent, value, palette, accent, height)
    local button = create("TextButton", {
        BackgroundColor3 = palette.SurfaceAlt,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = tostring(value or ""),
        TextColor3 = palette.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        Size = UDim2.new(1, 0, 0, height or 34),
    }, parent)

    corner(button, 7)
    outline(button, palette.Border, 0.45)

    button.MouseEnter:Connect(function()
        tween(button, 0.12, {BackgroundColor3 = palette.SurfaceHover})
    end)

    button.MouseLeave:Connect(function()
        tween(button, 0.12, {BackgroundColor3 = palette.SurfaceAlt})
    end)

    return button
end

local function normalizeKey(key)
    if typeof(key) == "EnumItem" then
        return key
    end
    if type(key) == "string" and Enum.KeyCode[key] then
        return Enum.KeyCode[key]
    end
    return Enum.KeyCode.RightShift
end

function Mantis:CreateWindow(options)
    options = options or {}

    local player = Players.LocalPlayer
    assert(player, "Mantis must be created from a client LocalScript")

    local palette = table.clone(THEMES[options.Theme or "Dark"] or THEMES.Dark)
    local accent = options.Accent or DEFAULT_ACCENT
    local opacity = math.clamp(tonumber(options.Opacity) or 0.97, 0.2, 1)
    local connections = {}
    local colorBindings = {}
    local accentBindings = {}
    local pages = {}
    local flags = {}
    local hotkeyBindings = {}
    local destroyed = false
    local popup = nil

    local function track(connection)
        table.insert(connections, connection)
        return connection
    end

    local function bindColor(object, property, token)
        table.insert(colorBindings, {Object = object, Property = property, Token = token})
        object[property] = palette[token]
    end

    local function bindAccent(object, property)
        table.insert(accentBindings, {Object = object, Property = property})
        object[property] = accent
    end

    local gui = create("ScreenGui", {
        Name = "MantisUI",
        ResetOnSpawn = false,
        IgnoreGuiInset = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 50,
    }, player:WaitForChild("PlayerGui"))

    local windowShadow = create("Frame", {
        Name = "WindowDepth",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 9),
        Size = options.Size or UDim2.fromOffset(680, 470),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
        ZIndex = 0,
    }, gui)
    corner(windowShadow, 16)

    local windowFrame = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = options.Size or UDim2.fromOffset(680, 470),
        BackgroundColor3 = palette.Background,
        BackgroundTransparency = 1 - opacity,
        BorderSizePixel = 0,
        ClipsDescendants = true,
    }, gui)
    corner(windowFrame, 12)
    create("UIGradient", {
        Rotation = 90,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 15, 19)),
            ColorSequenceKeypoint.new(1, palette.Background),
        }),
    }, windowFrame)
    bindColor(windowFrame, "BackgroundColor3", "Background")
    local scaleObject = create("UIScale", {Scale = 1}, windowFrame)
    local windowStroke = outline(windowFrame, palette.Border, 0.2)
    local function syncWindowDepth()
        windowShadow.Position = windowFrame.Position + UDim2.fromOffset(0, 9)
        windowShadow.Size = windowFrame.Size + UDim2.fromOffset(4, 4)
    end
    syncWindowDepth()
    track(windowFrame:GetPropertyChangedSignal("Position"):Connect(syncWindowDepth))
    track(windowFrame:GetPropertyChangedSignal("Size"):Connect(syncWindowDepth))

    local topbar = create("Frame", {
        Name = "Topbar",
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundTransparency = 1,
        Active = true,
    }, windowFrame)

    local brandMark = create("Frame", {
        Position = UDim2.fromOffset(18, 17),
        Size = UDim2.fromOffset(25, 25),
        BackgroundColor3 = accent,
        BorderSizePixel = 0,
    }, topbar)
    corner(brandMark, 8)
    bindAccent(brandMark, "BackgroundColor3")

    makeText(brandMark, "M", 14, Color3.fromRGB(20, 30, 20), {
        Size = UDim2.fromScale(1, 1),
        TextXAlignment = Enum.TextXAlignment.Center,
        Font = Enum.Font.GothamBold,
    })

    local title = makeText(topbar, options.Title or "Mantis", 15, palette.Text, {
        Position = UDim2.fromOffset(54, 9),
        Size = UDim2.new(1, -150, 0, 22),
        Font = Enum.Font.GothamBold,
    })

    local subtitle = makeText(topbar, options.Subtitle or "LIGHTWEIGHT INTERFACE", 9, palette.Muted, {
        Position = UDim2.fromOffset(55, 31),
        Size = UDim2.new(1, -160, 0, 14),
        Font = Enum.Font.GothamMedium,
        TextTransparency = 0.1,
    })

    local hideButton = makeButton(topbar, "—", palette, accent, 29)
    hideButton.Position = UDim2.new(1, -82, 0, 14)
    hideButton.Size = UDim2.fromOffset(29, 29)
    hideButton.TextSize = 16

    local destroyButton = makeButton(topbar, "×", palette, accent, 29)
    destroyButton.Position = UDim2.new(1, -43, 0, 14)
    destroyButton.Size = UDim2.fromOffset(29, 29)
    destroyButton.TextSize = 17

    local sidebar = create("Frame", {
        Name = "Sidebar",
        Position = UDim2.fromOffset(0, 58),
        Size = UDim2.new(0, 158, 1, -58),
        BorderSizePixel = 0,
        BackgroundColor3 = palette.Surface,
    }, windowFrame)
    bindColor(sidebar, "BackgroundColor3", "Surface")

    create("UIPadding", {
        PaddingTop = UDim.new(0, 14),
        PaddingLeft = UDim.new(0, 12),
        PaddingRight = UDim.new(0, 12),
        PaddingBottom = UDim.new(0, 12),
    }, sidebar)

    local navLayout = create("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, sidebar)

    local content = create("Frame", {
        Name = "Content",
        Position = UDim2.fromOffset(158, 58),
        Size = UDim2.new(1, -158, 1, -58),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
    }, windowFrame)

    local resizeGrip = create("TextButton", {
        Name = "ResizeGrip",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -3, 1, -3),
        Size = UDim2.fromOffset(22, 22),
        BackgroundTransparency = 1,
        Text = "◢",
        TextColor3 = palette.Muted,
        TextSize = 13,
        AutoButtonColor = false,
    }, windowFrame)

    local window = {
        Gui = gui,
        Frame = windowFrame,
        Flags = flags,
        Options = {},
    }

    local function closePopup()
        if popup and popup.Parent then
            popup.Visible = false
        end
        popup = nil
    end

    function window:ClosePopups()
        closePopup()
    end

    function window:SetAccent(value)
        assert(typeof(value) == "Color3", "Accent must be a Color3")
        accent = value
        for _, binding in ipairs(accentBindings) do
            if binding.Object and binding.Object.Parent then
                binding.Object[binding.Property] = accent
            end
        end
    end

    function window:SetTheme(themeName)
        assert(THEMES[themeName], "Theme must be 'Dark' or 'Light'")
        local previous = table.clone(palette)
        for key, value in pairs(THEMES[themeName]) do
            palette[key] = value
        end

        -- Recolor every existing object that used a theme token. This also
        -- catches buttons and labels created by controls after the window.
        for _, object in ipairs(gui:GetDescendants()) do
            if object:IsA("GuiObject") then
                if object.BackgroundColor3 == previous.Background then object.BackgroundColor3 = palette.Background
                elseif object.BackgroundColor3 == previous.Surface then object.BackgroundColor3 = palette.Surface
                elseif object.BackgroundColor3 == previous.SurfaceAlt then object.BackgroundColor3 = palette.SurfaceAlt
                elseif object.BackgroundColor3 == previous.SurfaceHover then object.BackgroundColor3 = palette.SurfaceHover
                elseif object.BackgroundColor3 == previous.Track then object.BackgroundColor3 = palette.Track
                elseif object.BackgroundColor3 == previous.Input then object.BackgroundColor3 = palette.Input end
            end
            if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
                if object.TextColor3 == previous.Text then object.TextColor3 = palette.Text
                elseif object.TextColor3 == previous.Muted then object.TextColor3 = palette.Muted end
            end
            if object:IsA("TextBox") and object.PlaceholderColor3 == previous.Muted then
                object.PlaceholderColor3 = palette.Muted
            end
            if object:IsA("UIStroke") and object.Color == previous.Border then
                object.Color = palette.Border
            end
            if object:IsA("ScrollingFrame") and object.ScrollBarImageColor3 == previous.Track then
                object.ScrollBarImageColor3 = palette.Track
            end
        end

        for _, binding in ipairs(colorBindings) do
            if binding.Object and binding.Object.Parent then
                binding.Object[binding.Property] = palette[binding.Token]
            end
        end
        for _, binding in ipairs(accentBindings) do
            if binding.Object and binding.Object.Parent then
                binding.Object[binding.Property] = accent
            end
        end
    end

    function window:SetOpacity(value)
        opacity = math.clamp(tonumber(value) or opacity, 0.2, 1)
        windowFrame.BackgroundTransparency = 1 - opacity
    end

    function window:SetSize(width, height)
        width = math.clamp(tonumber(width) or windowFrame.AbsoluteSize.X, 460, 1800)
        height = math.clamp(tonumber(height) or windowFrame.AbsoluteSize.Y, 330, 1200)
        windowFrame.Size = UDim2.fromOffset(width, height)
    end

    function window:GetSize()
        local size = windowFrame.AbsoluteSize
        return size.X, size.Y
    end

    function window:SetScale(value)
        scaleObject.Scale = math.clamp(tonumber(value) or 1, 0.5, 1.6)
    end

    function window:GetScale()
        return scaleObject.Scale
    end

    function window:Bind(control, key)
        assert(type(control) == "table" and type(control.Get) == "function" and type(control.Set) == "function",
            "Bind expects a Mantis value control")
        local resolved = typeof(key) == "EnumItem" and key or Enum.KeyCode[tostring(key)]
        assert(resolved and resolved.EnumType == Enum.KeyCode, "Bind expects a valid Enum.KeyCode or key name")
        hotkeyBindings[control] = resolved
        return true
    end

    function window:Unbind(control)
        hotkeyBindings[control] = nil
    end

    function window:SetTitle(value)
        title.Text = tostring(value)
    end

    function window:SetSubtitle(value)
        subtitle.Text = tostring(value)
    end

    function window:SetVisible(value)
        windowFrame.Visible = value == true
        windowShadow.Visible = windowFrame.Visible
        if not windowFrame.Visible then
            closePopup()
        end
    end

    function window:IsVisible()
        return windowFrame.Visible
    end

    function window:Toggle()
        self:SetVisible(not windowFrame.Visible)
    end

    function window:Notify(config)
        config = config or {}
        local stack = gui:FindFirstChild("Notifications")
        if not stack then
            stack = create("Frame", {
                Name = "Notifications",
                AnchorPoint = Vector2.new(1, 0),
                Position = UDim2.new(1, -18, 0, 18),
                Size = UDim2.fromOffset(300, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 100,
            }, gui)
            create("UIListLayout", {
                Padding = UDim.new(0, 8),
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, stack)
        end

        local card = create("Frame", {
            BackgroundColor3 = palette.Surface,
            BackgroundTransparency = 0.03,
            Size = UDim2.fromOffset(290, 74),
            BorderSizePixel = 0,
            ZIndex = 101,
        }, stack)
        corner(card, 9)
        outline(card, palette.Border, 0.15)

        local stripe = create("Frame", {
            BackgroundColor3 = accent,
            Size = UDim2.new(0, 3, 1, -18),
            Position = UDim2.fromOffset(0, 9),
            BorderSizePixel = 0,
            ZIndex = 102,
        }, card)
        corner(stripe, 2)
        bindAccent(stripe, "BackgroundColor3")

        makeText(card, config.Title or "Mantis", 12, palette.Text, {
            Position = UDim2.fromOffset(14, 10),
            Size = UDim2.new(1, -25, 0, 20),
            Font = Enum.Font.GothamBold,
            ZIndex = 102,
        })
        makeText(card, config.Content or "", 11, palette.Muted, {
            Position = UDim2.fromOffset(14, 32),
            Size = UDim2.new(1, -25, 0, 30),
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            ZIndex = 102,
        })

        card.Position = UDim2.fromOffset(24, 0)
        tween(card, 0.2, {Position = UDim2.fromOffset(0, 0)})

        task.delay(math.max(1, tonumber(config.Duration) or 3.5), function()
            if card.Parent then
                tween(card, 0.16, {BackgroundTransparency = 1, Position = UDim2.fromOffset(24, 0)})
                task.wait(0.18)
                if card.Parent then card:Destroy() end
            end
        end)

        return card
    end

    function window:Destroy()
        if destroyed then return end
        destroyed = true
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
        table.clear(connections)
        table.clear(flags)
        table.clear(hotkeyBindings)
        for flag in pairs(Mantis.Options) do
            if Mantis.Options[flag] and Mantis.Options[flag].Window == window then
                Mantis.Options[flag] = nil
                Mantis.Flags[flag] = nil
            end
        end
        if Mantis.DefaultWindow == window then
            Mantis.DefaultWindow = nil
        end
        gui:Destroy()
    end

    track(hideButton.Activated:Connect(function()
        window:SetVisible(false)
    end))

    track(destroyButton.Activated:Connect(function()
        window:Destroy()
    end))

    -- Dragging and resizing use the same input stream for mouse and touch.
    local dragInput
    local dragStart
    local dragPosition
    local resizeInput
    local resizeStart
    local resizeSize

    track(topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
            dragStart = input.Position
            dragPosition = windowFrame.Position
        end
    end))

    track(resizeGrip.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            resizeInput = input
            resizeStart = input.Position
            resizeSize = windowFrame.AbsoluteSize
        end
    end))

    track(UserInputService.InputChanged:Connect(function(input)
        if dragInput and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            windowFrame.Position = UDim2.new(
                dragPosition.X.Scale, dragPosition.X.Offset + delta.X,
                dragPosition.Y.Scale, dragPosition.Y.Offset + delta.Y
            )
        elseif resizeInput and (input == resizeInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - resizeStart
            local camera = workspace.CurrentCamera
            local viewport = camera and camera.ViewportSize or Vector2.new(1200, 800)
            local width = math.clamp(resizeSize.X + delta.X, 460, math.max(460, viewport.X - 24))
            local height = math.clamp(resizeSize.Y + delta.Y, 330, math.max(330, viewport.Y - 24))
            windowFrame.Size = UDim2.fromOffset(width, height)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input == dragInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragInput = nil
        end
        if input == resizeInput or input.UserInputType == Enum.UserInputType.MouseButton1 then
            resizeInput = nil
        end
    end))

    local toggleKey = normalizeKey(options.ToggleKey or Enum.KeyCode.RightShift)
    track(UserInputService.InputBegan:Connect(function(input, processed)
        if destroyed or processed or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == toggleKey then
            window:Toggle()
            return
        end
        for control, boundKey in pairs(hotkeyBindings) do
            if input.KeyCode == boundKey then
                control:Set(not control:Get())
            end
        end
    end))

    function window:CreateTab(tabOptions)
        tabOptions = tabOptions or {}
        local tabTitle = tostring(tabOptions.Title or "Tab")

        local tabButton = create("TextButton", {
            Name = "Tab_" .. tabTitle,
            Size = UDim2.new(1, 0, 0, 39),
            BackgroundColor3 = palette.Surface,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
        }, sidebar)
        corner(tabButton, 8)

        local iconPlate = create("Frame", {
            Name = "IconPlate",
            Position = UDim2.fromOffset(7, 6),
            Size = UDim2.fromOffset(27, 27),
            BackgroundColor3 = palette.SurfaceAlt,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
        }, tabButton)
        corner(iconPlate, 7)
        outline(iconPlate, palette.Border, 0.72)

        local tabIcon = makeText(iconPlate, tabOptions.Icon or "•", 14, palette.Muted, {
            Size = UDim2.fromScale(1, 1),
            TextXAlignment = Enum.TextXAlignment.Center,
            Font = Enum.Font.GothamMedium,
        })

        local tabText = makeText(tabButton, tabTitle, 11, palette.Muted, {
            Position = UDim2.fromOffset(43, 0),
            Size = UDim2.new(1, -49, 1, 0),
            Font = Enum.Font.GothamMedium,
        })

        local activeBar = create("Frame", {
            BackgroundColor3 = accent,
            Position = UDim2.fromOffset(0, 8),
            Size = UDim2.fromOffset(3, 20),
            BorderSizePixel = 0,
            Visible = false,
        }, tabButton)
        corner(activeBar, 2)
        bindAccent(activeBar, "BackgroundColor3")

        local page = create("ScrollingFrame", {
            Name = "Page_" .. tabTitle,
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = accent,
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = #pages == 0,
        }, content)
        bindAccent(page, "ScrollBarImageColor3")

        create("UIPadding", {
            PaddingTop = UDim.new(0, 18),
            PaddingLeft = UDim.new(0, 20),
            PaddingRight = UDim.new(0, 20),
            PaddingBottom = UDim.new(0, 20),
        }, page)

        local pageHeader = create("Frame", {
            Name = "PageHeader",
            Size = UDim2.new(1, 0, 0, tabOptions.Search and 82 or 58),
            BackgroundTransparency = 1,
        }, page)

        local pageTitle = makeText(pageHeader, tabTitle, 19, palette.Text, {
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, -8, 0, 27),
            Font = Enum.Font.GothamBold,
        })

        local pageDescription = makeText(pageHeader, tabOptions.Description or "Configure your settings", 10, palette.Muted, {
            Position = UDim2.fromOffset(1, 29),
            Size = UDim2.new(1, -8, 0, 17),
            Font = Enum.Font.Gotham,
        })

        local searchBox
        if tabOptions.Search then
            searchBox = create("TextBox", {
                Name = "Search",
                Position = UDim2.fromOffset(0, 53),
                Size = UDim2.new(1, 0, 0, 29),
                BackgroundColor3 = palette.Input,
                BorderSizePixel = 0,
                Text = "",
                PlaceholderText = "Search this page...",
                PlaceholderColor3 = palette.Muted,
                TextColor3 = palette.Text,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                ClearTextOnFocus = false,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, pageHeader)
            bindColor(searchBox, "BackgroundColor3", "Input")
            corner(searchBox, 7)
            outline(searchBox, palette.Border, 0.5)
            create("UIPadding", {
                PaddingLeft = UDim.new(0, 10),
                PaddingRight = UDim.new(0, 10),
            }, searchBox)
        end

        local columns = create("Frame", {
            Name = "Columns",
            Position = UDim2.fromOffset(0, pageHeader.Size.Y.Offset + 12),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, page)

        local leftColumn = create("Frame", {
            Name = "LeftColumn",
            Size = UDim2.new(0.5, -7, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, columns)

        local rightColumn = create("Frame", {
            Name = "RightColumn",
            Position = UDim2.new(0.5, 7, 0, 0),
            Size = UDim2.new(0.5, -7, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
        }, columns)

        local leftLayout = create("UIListLayout", {
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, leftColumn)

        local rightLayout = create("UIListLayout", {
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, rightColumn)

        local columnsLayout = create("UIListLayout", {
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, page)
        columnsLayout:Destroy()

        local tab = {
            Button = tabButton,
            Page = page,
            Header = pageHeader,
            Columns = columns,
            LeftColumn = leftColumn,
            RightColumn = rightColumn,
            Sections = {},
        }

        local function applySearch(query)
            query = string.lower(tostring(query or ""))
            for _, entry in ipairs(tab.Sections) do
                local haystack = string.lower(entry.Title .. " " .. entry.Description)
                entry.Frame.Visible = query == "" or string.find(haystack, query, 1, true) ~= nil
            end
        end

        if searchBox then
            track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
                applySearch(searchBox.Text)
            end))
        end

        local function selectTab()
            closePopup()
            for _, entry in ipairs(pages) do
                local selected = entry == tab
                entry.Page.Visible = selected
                entry.ActiveBar.Visible = selected
                entry.Text.TextColor3 = selected and palette.Text or palette.Muted
                entry.Icon.TextColor3 = selected and accent or palette.Muted
                entry.Button.BackgroundTransparency = selected and 0 or 1
                entry.Button.BackgroundColor3 = selected and palette.SurfaceAlt or palette.Surface
                tween(entry.ActiveBar, 0.2, {
                    Size = UDim2.fromOffset(selected and 3 or 0, 20),
                })
            end
            page.CanvasPosition = Vector2.new(0, 10)
            tween(page, 0.22, {CanvasPosition = Vector2.new(0, 0)})
        end

        table.insert(pages, {
            Page = page,
            Button = tabButton,
            Text = tabText,
            Icon = tabIcon,
            ActiveBar = activeBar,
        })

        track(tabButton.MouseEnter:Connect(function()
            if not page.Visible then
                tween(tabButton, 0.14, {
                    BackgroundTransparency = 0.35,
                    BackgroundColor3 = palette.SurfaceHover,
                })
                tween(tabIcon, 0.14, {TextColor3 = palette.Text})
            end
        end))
        track(tabButton.MouseLeave:Connect(function()
            if not page.Visible then
                tween(tabButton, 0.14, {BackgroundTransparency = 1})
                tween(tabIcon, 0.14, {TextColor3 = palette.Muted})
            end
        end))
        track(tabButton.Activated:Connect(selectTab))
        if #pages == 1 then selectTab() end

        function tab:CreateSection(sectionOptions)
            sectionOptions = sectionOptions or {}

            local sectionTitle = tostring(sectionOptions.Title or "Section")
            local sectionDescription = tostring(sectionOptions.Description or "")
            local side = tonumber(sectionOptions.Side) == 2 and 2 or 1
            local sectionParent = side == 2 and rightColumn or leftColumn
            local sectionFrame = create("Frame", {
                Name = "Section_" .. sectionTitle,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = palette.Surface,
                BorderSizePixel = 0,
                LayoutOrder = #tab.Sections + 1,
            }, sectionParent)
            bindColor(sectionFrame, "BackgroundColor3", "Surface")
            corner(sectionFrame, 9)
            outline(sectionFrame, palette.Border, 0.42)
            local sectionHighlight = create("Frame", {
                Name = "TopEdge",
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, -20, 0, 1),
                BackgroundColor3 = Color3.fromRGB(112, 112, 124),
                BackgroundTransparency = 0.78,
                BorderSizePixel = 0,
            }, sectionFrame)
            corner(sectionHighlight, 1)
            track(sectionFrame.MouseEnter:Connect(function()
                tween(sectionFrame, 0.16, {
                    BackgroundColor3 = palette.SurfaceAlt,
                })
            end))
            track(sectionFrame.MouseLeave:Connect(function()
                tween(sectionFrame, 0.16, {
                    BackgroundColor3 = palette.Surface,
                })
            end))

            create("UIPadding", {
                PaddingTop = UDim.new(0, 13),
                PaddingBottom = UDim.new(0, 13),
                PaddingLeft = UDim.new(0, 13),
                PaddingRight = UDim.new(0, 13),
            }, sectionFrame)

            create("UIListLayout", {
                Padding = UDim.new(0, 9),
                SortOrder = Enum.SortOrder.LayoutOrder,
            }, sectionFrame)

            local heading = makeText(sectionFrame, sectionTitle, 12, palette.Text, {
                Size = UDim2.new(1, 0, 0, 20),
                Font = Enum.Font.GothamBold,
            })

            if sectionDescription ~= "" then
                makeText(sectionFrame, sectionDescription, 10, palette.Muted, {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextWrapped = true,
                    TextYAlignment = Enum.TextYAlignment.Top,
                })
            end

            local section = {
                Frame = sectionFrame,
                Heading = heading,
            }

            table.insert(tab.Sections, {
                Frame = sectionFrame,
                Title = sectionTitle,
                Description = sectionDescription,
            })

            function section:Set(value)
                heading.Text = tostring(value)
            end

            function section:AddLabel(value)
                local label = makeText(sectionFrame, value, 11, palette.Muted, {
                    Size = UDim2.new(1, 0, 0, 22),
                    TextWrapped = true,
                })
                local control = {}
                function control:Set(nextValue) label.Text = tostring(nextValue) end
                function control:Get() return label.Text end
                return control
            end

            function section:AddParagraph(config)
                config = config or {}
                local paragraph = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = palette.SurfaceAlt,
                    BorderSizePixel = 0,
                }, sectionFrame)
                bindColor(paragraph, "BackgroundColor3", "SurfaceAlt")
                corner(paragraph, 7)

                create("UIPadding", {
                    PaddingTop = UDim.new(0, 9),
                    PaddingBottom = UDim.new(0, 9),
                    PaddingLeft = UDim.new(0, 10),
                    PaddingRight = UDim.new(0, 10),
                }, paragraph)

                local layout = create("UIListLayout", {
                    Padding = UDim.new(0, 4),
                }, paragraph)

                local paragraphTitle = makeText(paragraph, config.Title or "Information", 11, palette.Text, {
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.GothamBold,
                })
                local paragraphBody = makeText(paragraph, config.Content or "", 11, palette.Muted, {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    TextWrapped = true,
                    TextYAlignment = Enum.TextYAlignment.Top,
                })

                local control = {}
                function control:Set(nextConfig)
                    nextConfig = nextConfig or {}
                    paragraphTitle.Text = tostring(nextConfig.Title or paragraphTitle.Text)
                    paragraphBody.Text = tostring(nextConfig.Content or "")
                end
                return control
            end

            function section:AddDivider()
                local divider = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = palette.Border,
                    BorderSizePixel = 0,
                }, sectionFrame)
                bindColor(divider, "BackgroundColor3", "Border")
                return divider
            end

            function section:AddButton(config)
                config = config or {}
                local button = makeButton(sectionFrame, config.Title or "Button", palette, accent, 34)
                local control = {}

                function control:Set(value)
                    button.Text = tostring(value)
                end

                function control:Get()
                    return button.Text
                end

                track(button.Activated:Connect(function()
                    safeCallback(config.Callback)
                end))

                control.Instance = button
                return control
            end

            local function registerControl(config, control, initialValue, setter)
                config = config or {}
                control.Value = initialValue
                control.Flag = config.Flag
                control.Window = window

                function control:Get()
                    return control.Value
                end

                function control:Set(value, silent)
                    setter(value, silent == true)
                end

                if config.Flag then
                    local flag = tostring(config.Flag)
                    assert(not flags[flag], "Duplicate Mantis flag: " .. flag)
                    flags[flag] = control
                    window.Flags[flag] = initialValue
                    Mantis.Flags[flag] = initialValue
                    Mantis.Options[flag] = control
                end

                return control
            end

            function section:AddToggle(config)
                config = config or {}
                local value = config.Default == true
                local row = makeButton(sectionFrame, "", palette, accent, 36)
                row.Text = ""

                local label = makeText(row, config.Title or "Toggle", 12, palette.Text, {
                    Position = UDim2.fromOffset(11, 0),
                    Size = UDim2.new(1, -62, 1, 0),
                })

                local switch = create("Frame", {
                    Position = UDim2.new(1, -43, 0.5, -9),
                    Size = UDim2.fromOffset(32, 18),
                    BackgroundColor3 = palette.Track,
                    BorderSizePixel = 0,
                }, row)
                corner(switch, 10)

                local knob = create("Frame", {
                    Position = UDim2.fromOffset(3, 3),
                    Size = UDim2.fromOffset(12, 12),
                    BackgroundColor3 = Color3.fromRGB(248, 250, 248),
                    BorderSizePixel = 0,
                }, switch)
                corner(knob, 8)

                local control = {}
                local function setValue(nextValue, silent)
                    value = nextValue == true
                    control.Value = value
                    tween(switch, 0.14, {
                        BackgroundColor3 = value and accent or palette.Track,
                    })
                    tween(knob, 0.14, {
                        Position = UDim2.fromOffset(value and 17 or 3, 3),
                    })
                    if config.Flag then
                        window.Flags[config.Flag] = value
                        Mantis.Flags[config.Flag] = value
                    end
                    if not silent then safeCallback(config.Callback, value) end
                end

                track(row.Activated:Connect(function()
                    setValue(not value, false)
                end))

                registerControl(config, control, value, setValue)
                setValue(value, config.FireOnInit == false)
                return control
            end

            function section:AddSlider(config)
                config = config or {}
                local minimum = tonumber(config.Min) or 0
                local maximum = tonumber(config.Max) or 100
                local step = tonumber(config.Step or config.Increment) or 1
                assert(maximum > minimum, "Slider Max must be greater than Min")
                assert(step > 0, "Slider Step must be greater than zero")

                local row = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 48),
                    BackgroundTransparency = 1,
                }, sectionFrame)

                local label = makeText(row, config.Title or "Slider", 11, palette.Text, {
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -70, 0, 19),
                })

                local valueLabel = makeText(row, "", 11, accent, {
                    Position = UDim2.new(1, -66, 0, 0),
                    Size = UDim2.fromOffset(66, 19),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    Font = Enum.Font.GothamSemibold,
                })
                bindAccent(valueLabel, "TextColor3")

                local trackBar = create("TextButton", {
                    Position = UDim2.fromOffset(0, 30),
                    Size = UDim2.new(1, 0, 0, 5),
                    BackgroundColor3 = palette.Track,
                    BorderSizePixel = 0,
                    Text = "",
                    AutoButtonColor = false,
                }, row)
                corner(trackBar, 5)
                bindColor(trackBar, "BackgroundColor3", "Track")

                local fill = create("Frame", {
                    Size = UDim2.fromScale(0, 1),
                    BackgroundColor3 = accent,
                    BorderSizePixel = 0,
                }, trackBar)
                corner(fill, 5)
                bindAccent(fill, "BackgroundColor3")

                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(13, 13),
                    BackgroundColor3 = accent,
                    BorderSizePixel = 0,
                }, trackBar)
                corner(knob, 8)
                bindAccent(knob, "BackgroundColor3")

                local control = {}
                local dragging = false
                local function setValue(nextValue, silent)
                    nextValue = tonumber(nextValue) or minimum
                    value = math.clamp(minimum + math.floor((nextValue - minimum) / step + 0.5) * step, minimum, maximum)
                    control.Value = value
                    local alpha = (value - minimum) / (maximum - minimum)
                    fill.Size = UDim2.fromScale(alpha, 1)
                    knob.Position = UDim2.fromScale(alpha, 0.5)
                    valueLabel.Text = tostring(value)
                    if config.Flag then
                        window.Flags[config.Flag] = value
                        Mantis.Flags[config.Flag] = value
                    end
                    if not silent then safeCallback(config.Callback, value) end
                end

                local function updateFromX(x)
                    local width = math.max(1, trackBar.AbsoluteSize.X)
                    local alpha = math.clamp((x - trackBar.AbsolutePosition.X) / width, 0, 1)
                    setValue(minimum + alpha * (maximum - minimum), false)
                end

                track(trackBar.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        updateFromX(input.Position.X)
                    end
                end))

                track(UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
                        or input.UserInputType == Enum.UserInputType.Touch) then
                        updateFromX(input.Position.X)
                    end
                end))

                track(UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1
                        or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end))

                registerControl(config, control, tonumber(config.Default) or minimum, setValue)
                setValue(control.Value, config.FireOnInit == false)
                return control
            end

            function section:AddDropdown(config)
                config = config or {}
                local choices = config.Options or {}
                assert(#choices > 0, "Dropdown requires at least one option")

                local selected = config.Default
                if config.Multi then
                    selected = type(selected) == "table" and selected or {}
                else
                    selected = selected or choices[1]
                    assert(table.find(choices, selected), "Dropdown Default must exist in Options")
                end

                local trigger = makeButton(sectionFrame, "", palette, accent, 36)
                local list = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = palette.SurfaceAlt,
                    BorderSizePixel = 0,
                    Visible = false,
                    ZIndex = 20,
                }, sectionFrame)
                bindColor(list, "BackgroundColor3", "SurfaceAlt")
                corner(list, 7)
                outline(list, palette.Border, 0.35)

                create("UIPadding", {
                    PaddingTop = UDim.new(0, 5),
                    PaddingBottom = UDim.new(0, 5),
                    PaddingLeft = UDim.new(0, 5),
                    PaddingRight = UDim.new(0, 5),
                }, list)
                create("UIListLayout", {
                    Padding = UDim.new(0, 3),
                }, list)

                local control = {}
                local optionButtons = {}

                local function selectedText()
                    if config.Multi then
                        return table.concat(selected, ", ")
                    end
                    return tostring(selected)
                end

                local function redraw()
                    trigger.Text = tostring(config.Title or "Dropdown") .. "   ·   " .. selectedText() .. "   ▾"
                    for option, button in pairs(optionButtons) do
                        local isSelected
                        if config.Multi then
                            isSelected = table.find(selected, option) ~= nil
                        else
                            isSelected = selected == option
                        end
                        button.TextColor3 = isSelected and accent or palette.Text
                    end
                end

                local function setValue(nextValue, silent)
                    if config.Multi then
                        assert(type(nextValue) == "table", "Multi dropdown expects a table")
                        local cleaned = {}
                        for _, option in ipairs(nextValue) do
                            if table.find(choices, option) and not table.find(cleaned, option) then
                                table.insert(cleaned, option)
                            end
                        end
                        selected = cleaned
                    else
                        assert(table.find(choices, nextValue), "Unknown dropdown option")
                        selected = nextValue
                    end

                    control.Value = selected
                    if config.Flag then
                        window.Flags[config.Flag] = selected
                        Mantis.Flags[config.Flag] = selected
                    end
                    redraw()
                    if not silent then safeCallback(config.Callback, selected) end
                end

                local function rebuild()
                    for _, child in ipairs(list:GetChildren()) do
                        if child:IsA("TextButton") then child:Destroy() end
                    end
                    table.clear(optionButtons)

                    for _, option in ipairs(choices) do
                        local item = makeButton(list, tostring(option), palette, accent, 29)
                        item.ZIndex = 21
                        optionButtons[option] = item
                        track(item.Activated:Connect(function()
                            if config.Multi then
                                local index = table.find(selected, option)
                                if index then
                                    table.remove(selected, index)
                                else
                                    table.insert(selected, option)
                                end
                                setValue(selected, false)
                            else
                                setValue(option, false)
                                closePopup()
                            end
                        end))
                    end
                    redraw()
                end

                function control:SetOptions(nextOptions, defaultValue)
                    assert(type(nextOptions) == "table" and #nextOptions > 0, "Options must be a non-empty table")
                    choices = nextOptions
                    if defaultValue ~= nil then
                        setValue(defaultValue, true)
                    elseif config.Multi then
                        local keep = {}
                        for _, option in ipairs(selected) do
                            if table.find(choices, option) then table.insert(keep, option) end
                        end
                        setValue(keep, true)
                    elseif not table.find(choices, selected) then
                        setValue(choices[1], true)
                    end
                    rebuild()
                end

                track(trigger.Activated:Connect(function()
                    local opening = not list.Visible
                    closePopup()
                    if opening then
                        list.Visible = true
                        popup = list
                    end
                end))

                registerControl(config, control, selected, setValue)
                rebuild()
                setValue(selected, config.FireOnInit == false)
                return control
            end

            function section:AddInput(config)
                config = config or {}
                local box = create("TextBox", {
                    Size = UDim2.new(1, 0, 0, 35),
                    BackgroundColor3 = palette.Input,
                    BorderSizePixel = 0,
                    TextColor3 = palette.Text,
                    PlaceholderColor3 = palette.Muted,
                    PlaceholderText = config.Placeholder or config.Title or "Enter text",
                    Text = tostring(config.Default or ""),
                    ClearTextOnFocus = false,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, sectionFrame)
                bindColor(box, "BackgroundColor3", "Input")
                corner(box, 7)
                outline(box, palette.Border, 0.55)
                create("UIPadding", {
                    PaddingLeft = UDim.new(0, 10),
                    PaddingRight = UDim.new(0, 10),
                }, box)

                local control = {}
                local function setValue(value, silent)
                    value = tostring(value or "")
                    box.Text = value
                    control.Value = value
                    if config.Flag then
                        window.Flags[config.Flag] = value
                        Mantis.Flags[config.Flag] = value
                    end
                    if not silent then safeCallback(config.Callback, value) end
                end

                track(box.FocusLost:Connect(function()
                    setValue(box.Text, false)
                end))

                registerControl(config, control, tostring(config.Default or ""), setValue)
                return control
            end

            function section:AddStatus(config)
                config = config or {}
                local row = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 32),
                    BackgroundColor3 = palette.SurfaceAlt,
                    BorderSizePixel = 0,
                }, sectionFrame)
                bindColor(row, "BackgroundColor3", "SurfaceAlt")
                corner(row, 7)

                local dot = create("Frame", {
                    Position = UDim2.fromOffset(10, 12),
                    Size = UDim2.fromOffset(8, 8),
                    BackgroundColor3 = config.Color or Color3.fromRGB(145, 145, 155),
                    BorderSizePixel = 0,
                }, row)
                corner(dot, 4)

                local name = makeText(row, config.Title or "Status", 11, palette.Text, {
                    Position = UDim2.fromOffset(26, 0),
                    Size = UDim2.new(0.52, -26, 1, 0),
                    Font = Enum.Font.GothamMedium,
                })
                local value = makeText(row, config.Text or "Idle", 10, palette.Muted, {
                    Position = UDim2.new(0.52, 0, 0, 0),
                    Size = UDim2.new(0.48, -10, 1, 0),
                    TextXAlignment = Enum.TextXAlignment.Right,
                })

                local control = {Value = value.Text}
                function control:Set(nextText, nextColor)
                    control.Value = tostring(nextText or "")
                    value.Text = control.Value
                    if nextColor then
                        tween(dot, 0.16, {BackgroundColor3 = nextColor})
                    end
                end
                function control:Get()
                    return control.Value
                end
                return control
            end

            function section:AddProgress(config)
                config = config or {}
                local wrapper = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 43),
                    BackgroundTransparency = 1,
                }, sectionFrame)
                local heading = makeText(wrapper, config.Title or "Progress", 10, palette.Muted, {
                    Size = UDim2.new(1, -48, 0, 16),
                })
                local percent = makeText(wrapper, "0%", 10, palette.Text, {
                    Position = UDim2.new(1, -44, 0, 0),
                    Size = UDim2.fromOffset(44, 16),
                    TextXAlignment = Enum.TextXAlignment.Right,
                })
                local trackFrame = create("Frame", {
                    Position = UDim2.fromOffset(0, 23),
                    Size = UDim2.new(1, 0, 0, 7),
                    BackgroundColor3 = palette.Track,
                    BorderSizePixel = 0,
                }, wrapper)
                bindColor(trackFrame, "BackgroundColor3", "Track")
                corner(trackFrame, 4)
                local fill = create("Frame", {
                    Size = UDim2.new(0, 0, 1, 0),
                    BackgroundColor3 = accent,
                    BorderSizePixel = 0,
                }, trackFrame)
                corner(fill, 4)
                bindAccent(fill, "BackgroundColor3")

                local control = {Value = 0}
                function control:Set(nextValue, silent)
                    local amount = math.clamp(tonumber(nextValue) or 0, 0, 100)
                    control.Value = amount
                    percent.Text = string.format("%d%%", math.floor(amount + 0.5))
                    tween(fill, 0.22, {Size = UDim2.new(amount / 100, 0, 1, 0)})
                    if not silent then safeCallback(config.Callback, amount) end
                end
                function control:Get()
                    return control.Value
                end
                control:Set(config.Default or 0, true)
                return control
            end

            function section:AddKeyGate(config)
                config = config or {}
                assert(type(config.Verify) == "function",
                    "AddKeyGate requires a Verify(key) callback")

                local title = makeText(sectionFrame, config.Title or "Access key", 11, palette.Text, {
                    Size = UDim2.new(1, 0, 0, 18),
                    Font = Enum.Font.GothamSemibold,
                })
                local description = config.Description or "Enter your key to verify access."
                if description ~= "" then
                    makeText(sectionFrame, description, 10, palette.Muted, {
                        Size = UDim2.new(1, 0, 0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        TextWrapped = true,
                        TextYAlignment = Enum.TextYAlignment.Top,
                    })
                end

                local keyInput = create("TextBox", {
                    Size = UDim2.new(1, 0, 0, 36),
                    BackgroundColor3 = palette.Input,
                    BorderSizePixel = 0,
                    TextColor3 = palette.Text,
                    PlaceholderColor3 = palette.Muted,
                    PlaceholderText = config.Placeholder or "Enter license key",
                    Text = "",
                    ClearTextOnFocus = false,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                }, sectionFrame)
                bindColor(keyInput, "BackgroundColor3", "Input")
                corner(keyInput, 7)
                outline(keyInput, palette.Border, 0.5)
                create("UIPadding", {
                    PaddingLeft = UDim.new(0, 10),
                    PaddingRight = UDim.new(0, 10),
                }, keyInput)

                local verifyButton = makeButton(sectionFrame, config.ButtonText or "Verify key", palette, accent, 35)
                local status = makeText(sectionFrame, config.IdleText or "Waiting for verification", 10, palette.Muted, {
                    Size = UDim2.new(1, 0, 0, 18),
                    TextXAlignment = Enum.TextXAlignment.Center,
                })
                local busy = false
                local accepted = false
                local control = {}

                local function setStatus(message, color)
                    status.Text = tostring(message or "")
                    if color then
                        tween(status, 0.14, {TextColor3 = color})
                    end
                end

                function control:GetKey()
                    return keyInput.Text
                end
                function control:IsVerified()
                    return accepted
                end
                function control:SetStatus(message, color)
                    setStatus(message, color or palette.Muted)
                end
                function control:Reset()
                    accepted = false
                    busy = false
                    verifyButton.Text = config.ButtonText or "Verify key"
                    verifyButton.Active = true
                    verifyButton.AutoButtonColor = false
                    setStatus(config.IdleText or "Waiting for verification", palette.Muted)
                end

                track(verifyButton.Activated:Connect(function()
                    if busy then return end
                    local key = tostring(keyInput.Text or "")
                    if key:gsub("%s", "") == "" then
                        setStatus("Enter a key first.", Color3.fromRGB(235, 170, 92))
                        return
                    end

                    busy = true
                    accepted = false
                    verifyButton.Text = "Checking..."
                    verifyButton.Active = false
                    setStatus("Contacting verification service...", palette.Muted)

                    task.spawn(function()
                        local ok, valid, message = pcall(config.Verify, key)
                        busy = false
                        verifyButton.Active = true
                        verifyButton.Text = config.ButtonText or "Verify key"

                        if not ok then
                            setStatus("Verification service unavailable.", Color3.fromRGB(235, 105, 105))
                            warn("[Mantis] Key verification callback failed:", valid)
                            return
                        end

                        accepted = valid == true
                        if accepted then
                            setStatus(message or "Key accepted.", Color3.fromRGB(112, 205, 143))
                            safeCallback(config.OnSuccess, key)
                        else
                            setStatus(message or "Key was not accepted.", Color3.fromRGB(235, 105, 105))
                            safeCallback(config.OnFailure, message)
                        end
                    end)
                end))

                return control
            end

            function section:AddKeybind(config)
                config = config or {}
                local key = normalizeKey(config.Default or Enum.KeyCode.E)
                local listening = false
                local trigger = makeButton(sectionFrame, "", palette, accent, 35)
                local control = {}

                local function updateText()
                    trigger.Text = tostring(config.Title or "Keybind") .. "   ·   " .. key.Name
                end

                local function setValue(value, silent)
                    key = normalizeKey(value)
                    control.Value = key
                    updateText()
                    if config.Flag then
                        window.Flags[config.Flag] = key.Name
                        Mantis.Flags[config.Flag] = key.Name
                    end
                    if not silent then safeCallback(config.Callback, key) end
                end

                track(trigger.Activated:Connect(function()
                    listening = true
                    trigger.Text = "Press a key..."
                end))

                track(UserInputService.InputBegan:Connect(function(input, processed)
                    if destroyed or processed or UserInputService:GetFocusedTextBox() then return end
                    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

                    if listening then
                        if input.KeyCode ~= Enum.KeyCode.Unknown then
                            listening = false
                            setValue(input.KeyCode, false)
                        end
                    elseif input.KeyCode == key then
                        safeCallback(config.Callback, key)
                    end
                end))

                registerControl(config, control, key, setValue)
                updateText()
                return control
            end

            function section:AddColorPicker(config)
                config = config or {}
                local value = config.Default or accent
                assert(typeof(value) == "Color3", "ColorPicker Default must be a Color3")

                local row = makeButton(sectionFrame, "", palette, accent, 35)
                local label = makeText(row, config.Title or "Accent color", 12, palette.Text, {
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -55, 1, 0),
                })
                local swatch = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(22, 22),
                    BackgroundColor3 = value,
                    BorderSizePixel = 0,
                }, row)
                corner(swatch, 6)

                local control = {}
                local function setValue(nextValue, silent)
                    assert(typeof(nextValue) == "Color3", "ColorPicker expects Color3")
                    value = nextValue
                    control.Value = value
                    swatch.BackgroundColor3 = value
                    if config.Flag then
                        window.Flags[config.Flag] = value
                        Mantis.Flags[config.Flag] = value
                    end
                    if not silent then safeCallback(config.Callback, value) end
                end

                track(row.Activated:Connect(function()
                    -- A compact preset cycle keeps the picker usable without
                    -- relying on non-standard color-picker APIs.
                    local presets = {
                        Color3.fromRGB(151, 224, 112),
                        Color3.fromRGB(105, 190, 255),
                        Color3.fromRGB(203, 143, 255),
                        Color3.fromRGB(255, 174, 110),
                        Color3.fromRGB(255, 115, 137),
                    }
                    local nearest = 0
                    for index, color in ipairs(presets) do
                        if color == value then nearest = index break end
                    end
                    setValue(presets[(nearest % #presets) + 1], false)
                end))

                registerControl(config, control, value, setValue)
                return control
            end

            return section
        end

        return tab
    end

    function window:CreatePage(tabOptions)
        return self:CreateTab(tabOptions)
    end

    track(windowFrame:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
        if not destroyed then
            windowStroke.Transparency = math.clamp(0.65 - opacity * 0.4, 0.15, 0.55)
        end
    end))

    Mantis.DefaultWindow = window

    -- Expose a simple, safe in-memory configuration API. Persistence is left
    -- to the host game so this module works in standard Studio as well.
    function window:GetConfig()
        local config = {}
        for flag, control in pairs(flags) do
            config[flag] = control:Get()
        end
        return config
    end

    function window:LoadConfig(config)
        assert(type(config) == "table", "Config must be a table")
        for flag, value in pairs(config) do
            local control = flags[flag]
            if control then
                control:Set(value, true)
            end
        end
    end

    return window
end

function Mantis:Notify(config)
    if self.DefaultWindow and self.DefaultWindow.Gui and self.DefaultWindow.Gui.Parent then
        return self.DefaultWindow:Notify(config)
    end
    warn("[Mantis] Create a window before calling Mantis:Notify().")
end

return Mantis
