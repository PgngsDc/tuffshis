-- Mantis showcase + server-validated key gate
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
-- Put Mantis.lua in ReplicatedStorage as a ModuleScript named "Mantis".
-- Create a RemoteFunction named "ValidateMantisKey" in ReplicatedStorage.
-- The server must validate keys privately. Never put a secret or signing key here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

-- Resolve dependencies without an unbounded WaitForChild yield. The module may
-- live directly in ReplicatedStorage or inside a folder such as Modules.
local function resolveReplicatedObject(name, expectedClass, timeout)
    local deadline = os.clock() + (timeout or 10)

    repeat
        local direct = ReplicatedStorage:FindFirstChild(name)
        if direct and direct:IsA(expectedClass) then
            return direct
        end

        local nested = ReplicatedStorage:FindFirstChild(name, true)
        if nested and nested:IsA(expectedClass) then
            return nested
        end

        task.wait(0.1)
    until os.clock() >= deadline

    local existing = ReplicatedStorage:FindFirstChild(name, true)
    if existing then
        error(("[Mantis] Found %s at %s, but expected a %s."):format(
            name,
            existing:GetFullName(),
            expectedClass
        ), 2)
    end

    error(("[Mantis] Could not find %s (%s) under ReplicatedStorage after %d seconds. " ..
        "Add it to ReplicatedStorage or a folder inside it, then check spelling and capitalization.")
        :format(name, expectedClass, timeout or 10), 2)
end

local moduleScript = resolveReplicatedObject("Mantis", "ModuleScript", 10)
local requireOk, Mantis = pcall(require, moduleScript)
if not requireOk then
    error("[Mantis] The ModuleScript was found, but require() failed:\\n" .. tostring(Mantis), 2)
end
assert(type(Mantis) == "table" and type(Mantis.CreateWindow) == "function",
    "[Mantis] The ModuleScript must return the Mantis library table.")

local validateKey = resolveReplicatedObject("ValidateMantisKey", "RemoteFunction", 10)

local Window = Mantis:CreateWindow({
    Title = "MANTIS",
    Subtitle = "INTERFACE / SHOWCASE",
    Theme = "Dark",
    Accent = Color3.fromRGB(225, 227, 234),
    Opacity = 0.985,
    ToggleKey = Enum.KeyCode.RightShift,
    Size = UDim2.fromOffset(760, 510),
})

local Overview = Window:CreateTab({
    Title = "Overview",
    Icon = "◈",
    Description = "A compact overview of the Mantis component system.",
    Search = true,
})

local Identity = Overview:CreateSection({
    Title = "Session",
    Description = "Basic client-side session information.",
    Side = 1,
})

Identity:AddLabel("Player: " .. player.DisplayName)
Identity:AddLabel("Username: @" .. player.Name)

local onlineStatus = Identity:AddStatus({
    Title = "Interface",
    Text = "Ready",
    Color = Color3.fromRGB(112, 205, 143),
})

Identity:AddButton({
    Title = "Show notification",
    Callback = function()
        Window:Notify({
            Title = "Mantis",
            Content = "The interface is running.",
            Duration = 3,
        })
    end,
})

local Progress = Overview:CreateSection({
    Title = "Progress component",
    Description = "Progress bars can be updated while your task runs.",
    Side = 2,
})

local progress = Progress:AddProgress({
    Title = "Example task",
    Default = 36,
})

Progress:AddButton({
    Title = "Advance progress",
    Callback = function()
        progress:Set(math.min(progress:Get() + 10, 100))
    end,
})

Progress:AddButton({
    Title = "Reset progress",
    Callback = function()
        progress:Set(0)
    end,
})

local Settings = Window:CreateTab({
    Title = "Settings",
    Icon = "⚙",
    Description = "Live control examples.",
    Search = true,
})

local General = Settings:CreateSection({
    Title = "General",
    Description = "These controls demonstrate the public Mantis API.",
    Side = 1,
})

General:AddToggle({
    Title = "Example notifications",
    Default = true,
    Flag = "notifications",
    Callback = function(enabled)
        onlineStatus:Set(enabled and "Notifications on" or "Notifications off")
    end,
})

General:AddSlider({
    Title = "Interface scale",
    Min = 0.75,
    Max = 1.25,
    Step = 0.05,
    Default = 1,
    Flag = "interface_scale",
    Callback = function(value)
        Window:SetScale(value)
    end,
})

General:AddDropdown({
    Title = "Display mode",
    Options = {"Compact", "Comfortable", "Spacious"},
    Default = "Comfortable",
    Flag = "display_mode",
    Callback = function(value)
        print("Display mode:", value)
    end,
})

General:AddKeybind({
    Title = "Quick notification",
    Default = Enum.KeyCode.K,
    Callback = function()
        Window:Notify({
            Title = "Shortcut",
            Content = "Your custom keybind was pressed.",
        })
    end,
})

local Appearance = Settings:CreateSection({
    Title = "Appearance",
    Description = "Adjust the window without rebuilding it.",
    Side = 2,
})

Appearance:AddSlider({
    Title = "Window opacity",
    Min = 0.75,
    Max = 1,
    Step = 0.01,
    Default = 0.985,
    Callback = function(value)
        Window:SetOpacity(value)
    end,
})

Appearance:AddButton({
    Title = "Restore default size",
    Callback = function()
        Window:SetSize(760, 510)
        Window:SetScale(1)
    end,
})

local Access = Window:CreateTab({
    Title = "Access",
    Icon = "◇",
    Description = "Example key verification interface.",
})

local Gate = Access:CreateSection({
    Title = "License verification",
    Description = "The client sends the entered key to a server RemoteFunction. The server owns the actual validation logic.",
    Side = 1,
})

local gateStatus = Gate:AddStatus({
    Title = "Key status",
    Text = "Not verified",
    Color = Color3.fromRGB(145, 145, 155),
})

Gate:AddKeyGate({
    Title = "Enter your access key",
    Description = "Your server should validate the key and return a boolean plus a short status message.",
    Placeholder = "XXXX-XXXX-XXXX",
    ButtonText = "Verify access",
    Verify = function(key)
        local ok, accepted, message = pcall(function()
            return validateKey:InvokeServer(key)
        end)

        if not ok then
            return false, "Could not contact the verification service."
        end

        return accepted == true, tostring(message or (accepted and "Access granted." or "Key not valid."))
    end,
    OnSuccess = function()
        gateStatus:Set("Verified", Color3.fromRGB(112, 205, 143))
        Window:Notify({
            Title = "Verification complete",
            Content = "The server accepted this key.",
        })
    end,
    OnFailure = function(message)
        gateStatus:Set("Rejected", Color3.fromRGB(235, 105, 105))
        warn("Key verification rejected:", message)
    end,
})

Gate:AddParagraph({
    Title = "Security note",
    Content = "This is only the interface layer. Do not trust a client-side boolean to protect server features. Validate the key on the server for every protected action, apply rate limits, and keep private credentials out of this LocalScript.",
})

local Config = Window:CreateTab({
    Title = "Config",
    Icon = "▤",
    Description = "Snapshot and restore flagged control values.",
})

local ConfigSection = Config:CreateSection({
    Title = "Configuration snapshot",
    Description = "This example stores a snapshot in memory only.",
})

local snapshot

ConfigSection:AddButton({
    Title = "Save current settings",
    Callback = function()
        snapshot = Window:GetConfig()
        Window:Notify({
            Title = "Configuration saved",
            Content = "The current flagged values are stored in this session.",
        })
    end,
})

ConfigSection:AddButton({
    Title = "Restore saved settings",
    Callback = function()
        if not snapshot then
            Window:Notify({
                Title = "Nothing saved",
                Content = "Save a configuration snapshot first.",
            })
            return
        end

        Window:LoadConfig(snapshot)
        Window:Notify({
            Title = "Configuration restored",
            Content = "Saved values have been applied.",
        })
    end,
})

Window:Notify({
    Title = "Mantis loaded",
    Content = "Press Right Shift to hide or show the interface.",
})
