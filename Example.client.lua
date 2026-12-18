-- Mantis example
-- Studio: ReplicatedStorage > ModuleScript named "Mantis"
-- Run this from StarterPlayer > StarterPlayerScripts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Mantis = require(ReplicatedStorage:WaitForChild("Mantis"))

local Window = Mantis:CreateWindow({
    Title = "Mantis",
    Subtitle = "A clean Roblox interface",
    Theme = "Dark",
    Accent = Color3.fromRGB(151, 224, 112),
    Opacity = 0.97,
    ToggleKey = Enum.KeyCode.RightShift,
})

local Main = Window:CreateTab({Title = "Main"})
local Player = Main:CreateSection({Title = "Player settings"})

local EnabledToggle = Player:AddToggle({
    Title = "Enabled",
    Default = true,
    Flag = "enabled",
    Callback = function(value)
        print("Enabled:", value)
    end,
})
Window:Bind(EnabledToggle, Enum.KeyCode.F)

Player:AddSlider({
    Title = "Speed",
    Min = 0,
    Max = 100,
    Step = 1,
    Default = 50,
    Flag = "speed",
    Callback = function(value)
        print("Speed:", value)
    end,
})

Player:AddDropdown({
    Title = "Mode",
    Options = {"Default", "Smooth", "Instant"},
    Default = "Default",
    Flag = "mode",
    Callback = function(value)
        print("Mode:", value)
    end,
})

Player:AddInput({
    Title = "Display name",
    Placeholder = "Type something...",
    Default = "Player",
    Callback = function(value)
        print("Input:", value)
    end,
})

Player:AddKeybind({
    Title = "Action key",
    Default = Enum.KeyCode.E,
    Callback = function(key)
        print("Key pressed:", key.Name)
    end,
})

Player:AddColorPicker({
    Title = "Accent preset",
    Default = Color3.fromRGB(151, 224, 112),
    Callback = function(color)
        Window:SetAccent(color)
    end,
})

local Info = Main:CreateSection({Title = "Information"})
Info:AddParagraph({
    Title = "Welcome",
    Content = "Mantis is a lightweight interface library. Press Right Shift to hide or show the window.",
})
Info:AddButton({
    Title = "Show notification",
    Callback = function()
        Window:Notify({
            Title = "Mantis",
            Content = "Everything is connected and ready.",
            Duration = 3.5,
        })
    end,
})

local Settings = Window:CreateTab({Title = "Settings"})
local Appearance = Settings:CreateSection({Title = "Appearance"})

Appearance:AddDropdown({
    Title = "Theme",
    Options = {"Dark", "Light"},
    Default = "Dark",
    Callback = function(theme)
        Window:SetTheme(theme)
    end,
})

Appearance:AddSlider({
    Title = "Window opacity",
    Min = 20,
    Max = 100,
    Step = 5,
    Default = 97,
    Callback = function(value)
        Window:SetOpacity(value / 100)
    end,
})

-- Example config snapshot. This is in-memory only.
local savedConfig = Window:GetConfig()
-- Window:LoadConfig(savedConfig)
