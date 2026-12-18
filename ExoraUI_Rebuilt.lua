-- ExoraUI neutral interface demo
-- Uses the public API exposed by ExoraUI.lua.
-- This sample contains general interface preferences only.

local URL = "https://raw.githubusercontent.com/PgngsDc/tuffshis/refs/heads/main/ExoraUI.lua"

-- Download the library.
local downloadOK, source = pcall(function()
    return game:HttpGet(URL)
end)

if not downloadOK then
    warn("[Exora] Download failed:", source)
    return
end

if type(source) ~= "string" or source == "" then
    warn("[Exora] The library download was empty.")
    return
end

-- Compile and initialize the library.
if type(loadstring) ~= "function" then
    warn("[Exora] loadstring is unavailable in this environment.")
    return
end

local libraryChunk, compileError = loadstring(source)

if not libraryChunk then
    warn("[Exora] Library compilation failed:", compileError)
    return
end

local initOK, Exora = pcall(libraryChunk)

if not initOK then
    warn("[Exora] Library initialization failed:", Exora)
    return
end

if type(Exora) ~= "table" or type(Exora.CreateWindow) ~= "function" then
    warn("[Exora] The downloaded library does not expose CreateWindow.")
    return
end

-- Create the window using the library's actual API.
local createOK, Window = pcall(function()
    return Exora:CreateWindow({
        Title = "Exora",
        SubTitle = "Interface Demo",
        Size = UDim2.new(0, 560, 0, 390),
        ToggleKey = Enum.KeyCode.RightShift,
    })
end)

if not createOK or not Window then
    warn("[Exora] Window creation failed:", Window)
    return
end

-- OVERVIEW TAB
local Overview = Window:CreateTab({
    Name = "Overview",
    Icon = "◆",
})

local Welcome = Overview:CreateSection("Welcome")
Welcome:AddLabel("ExoraUI is running.")
Welcome:AddLabel("RightShift toggles the window.")
Welcome:AddButton({
    Text = "Test notification",
    Callback = function()
        Exora:Notify({
            Title = "Exora",
            Text = "The interface is working.",
            Duration = 4,
        })
    end,
})

local Session = Overview:CreateSection("Session")
Session:AddToggle({
    Text = "Example option",
    Default = true,
    Flag = "demo_option",
    Callback = function(value)
        print("[Exora] Example option:", value)
    end,
})
Session:AddDropdown({
    Text = "Interface profile",
    Options = { "Default", "Compact", "Comfortable" },
    Default = "Default",
    Flag = "interface_profile",
    Callback = function(value)
        print("[Exora] Interface profile:", value)
    end,
})

-- PREFERENCES TAB
local Preferences = Window:CreateTab({
    Name = "Preferences",
    Icon = "⚙",
})

local General = Preferences:CreateSection("General preferences")
General:AddSlider({
    Text = "UI scale",
    Min = 80,
    Max = 120,
    Default = 100,
    Suffix = "%",
    Flag = "ui_scale",
    Callback = function(value)
        print("[Exora] UI scale preference:", value)
    end,
})

General:AddToggle({
    Text = "Show status messages",
    Default = true,
    Flag = "status_messages",
})

General:AddTextbox({
    Text = "Display name",
    Placeholder = "Enter a display name",
    Default = "User",
    Flag = "display_name",
    Callback = function(value)
        print("[Exora] Display name:", value)
    end,
})

local Input = Preferences:CreateSection("Input preferences")
Input:AddKeybind({
    Text = "Secondary demo key",
    Default = Enum.KeyCode.P,
    Flag = "demo_key",
    Callback = function()
        print("[Exora] Demo key pressed.")
    end,
})

-- APPEARANCE TAB
local Appearance = Window:CreateTab({
    Name = "Appearance",
    Icon = "✦",
})

local Colors = Appearance:CreateSection("Accent")
Colors:AddColorPicker({
    Text = "Accent color",
    Default = Color3.fromRGB(120, 95, 255),
    Flag = "accent_color",
    Callback = function(color)
        print("[Exora] Selected accent:", color)
    end,
})

Colors:AddDropdown({
    Text = "Appearance preset",
    Options = { "Dark", "Midnight", "Slate" },
    Default = "Dark",
    Flag = "appearance_preset",
    Callback = function(value)
        print("[Exora] Appearance preset:", value)
    end,
})

-- CONFIG TAB
local Config = Window:CreateTab({
    Name = "Config",
    Icon = "▣",
})

local Profiles = Config:CreateSection("Local configuration")
local configName = "exora_demo"

Profiles:AddTextbox({
    Text = "Config filename",
    Placeholder = "exora_demo",
    Default = configName,
    Callback = function(value)
        if value and value ~= "" then
            configName = value
        end
    end,
})

Profiles:AddButton({
    Text = "Save configuration",
    Callback = function()
        local ok, result = pcall(function()
            return Exora:SaveConfig(configName)
        end)

        if ok and result then
            Exora:Notify({
                Title = "Configuration saved",
                Text = configName .. ".json",
                Duration = 4,
            })
        else
            Exora:Notify({
                Title = "Save unavailable",
                Text = "This environment may not provide the required file API.",
                Duration = 5,
            })
        end
    end,
})

Profiles:AddButton({
    Text = "Load configuration",
    Callback = function()
        local ok, result = pcall(function()
            return Exora:LoadConfig(configName)
        end)

        if ok and result then
            Exora:Notify({
                Title = "Configuration loaded",
                Text = configName .. ".json",
                Duration = 4,
            })
        else
            Exora:Notify({
                Title = "Load unavailable",
                Text = "The file may not exist or file access may be unavailable.",
                Duration = 5,
            })
        end
    end,
})

local About = Config:CreateSection("Library")
About:AddLabel("Library: ExoraUI")
About:AddLabel("API: CreateWindow / CreateTab / CreateSection")
About:AddLabel("Controls: AddToggle, AddSlider, AddDropdown, AddTextbox")
About:AddButton({
    Text = "Close interface",
    Callback = function()
        Window:Destroy()
    end,
})

Exora:Notify({
    Title = "Exora loaded",
    Text = "Interface demo ready. Press RightShift to toggle.",
    Duration = 5,
})
