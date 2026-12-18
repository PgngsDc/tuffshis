# Mantis UI

Mantis is an original Roblox client UI library with a matte-black visual system, restrained monochrome accents, animated navigation, layered window depth, and a consistent Luau API.

## Features

- Resizable, draggable window with a configurable visibility hotkey.
- Sidebar tabs and grouped sections.
- Toggle, slider, dropdown, input, keybind, button, label, paragraph, divider, status, progress, and key-gate controls.
- Dark and light themes, custom accent colors, and window opacity.
- Toast notifications.
- Element flags and a simple in-memory configuration snapshot API.
- Callback errors are isolated and reported with `warn`.
- Mouse and touch interaction support.

## Roblox Studio installation

1. Create a **ModuleScript** named `Mantis` inside `ReplicatedStorage`.
2. Paste the contents of `Mantis.lua` into that ModuleScript.
3. Create a **LocalScript** in `StarterPlayer > StarterPlayerScripts`.
4. Use the example below.
5. Press Play. The default visibility key is **Right Shift**.

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local moduleScript = ReplicatedStorage:WaitForChild("Mantis", 10)

if not moduleScript then
    error("[Mantis] ModuleScript 'Mantis' is missing. Put Mantis.lua in a ModuleScript named Mantis inside ReplicatedStorage.")
end

if not moduleScript:IsA("ModuleScript") then
    error("[Mantis] ReplicatedStorage.Mantis exists, but it is not a ModuleScript.")
end

local Mantis = require(moduleScript)
assert(type(Mantis) == "table" and type(Mantis.CreateWindow) == "function",
    "[Mantis] The module did not return the expected library.")

local Window = Mantis:CreateWindow({
    Title = "Mantis",
    Subtitle = "Your interface",
    Theme = "Dark",
    Accent = Color3.fromRGB(225, 227, 234),
    Opacity = 0.97,
    ToggleKey = Enum.KeyCode.RightShift,
})

local Main = Window:CreateTab({
    Title = "Main",
    Icon = "⌂",
    Description = "Core settings and controls",
    Search = true,
})

local Player = Main:CreateSection({
    Title = "Player settings",
    Description = "Adjust the example controls.",
    Side = 1,
})

Player:AddToggle({
    Title = "Enabled",
    Default = true,
    Flag = "enabled",
    Callback = function(value)
        print("Enabled:", value)
    end,
})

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

Player:AddButton({
    Title = "Say hello",
    Callback = function()
        Window:Notify({
            Title = "Mantis",
            Content = "Hello from your interface.",
        })
    end,
})
```

## GitHub loading

The raw file URL is:

`https://raw.githubusercontent.com/PgngsDc/tuffshis/main/Mantis.lua`

A remote loader only works in a client environment that explicitly provides both `game:HttpGet` and `loadstring`. These are not standard Roblox Studio LocalScript APIs. In Studio, use the ModuleScript installation above. Only load code you trust.

```lua
local URL = "https://raw.githubusercontent.com/PgngsDc/tuffshis/main/Mantis.lua"
local source = game:HttpGet(URL)
local Mantis = assert(loadstring(source))()
```


### Troubleshooting: infinite yield on `WaitForChild("Mantis")`

If Studio reports an infinite-yield warning, the LocalScript cannot see the library ModuleScript at the path being requested.

- In Explorer, confirm the object is named exactly `Mantis` (capital M).
- Confirm its class is **ModuleScript**, not Script or LocalScript.
- Confirm it is parented to `ReplicatedStorage` (or update the require path to match your folder).
- Put the full contents of `Mantis.lua` inside that ModuleScript.
- Run the LocalScript from `StarterPlayer > StarterPlayerScripts`.

The showcase uses a bounded dependency lookup and prints a specific error if either the library module or key-validation RemoteFunction is missing. A timeout cannot fix an incorrectly placed ModuleScript; it only prevents a script from waiting forever.

## API

### Window

```lua
local Window = Mantis:CreateWindow({
    Title = "Mantis",
    Subtitle = "Optional subtitle",
    Theme = "Dark", -- "Dark" or "Light"
    Accent = Color3.fromRGB(151, 224, 112),
    Opacity = 0.97, -- 0.2 to 1
    ToggleKey = Enum.KeyCode.RightShift,
    Size = UDim2.fromOffset(680, 470),
})
```

| Method | Purpose |
| --- | --- |
| `Window:CreateTab({Title, Icon, Description, Search})` | Create an icon sidebar page with optional description and search |
| `Window:CreatePage({Title})` | Alias for CreateTab |
| `Window:SetTheme("Dark" or "Light")` | Change the theme |
| `Window:SetAccent(Color3)` | Change the accent |
| `Window:SetOpacity(number)` | Set window opacity |
| `Window:SetSize(width, height)` | Set window dimensions in pixels |
| `Window:GetSize()` | Return width and height |
| `Window:SetScale(number)` | Scale the interface from 0.5 to 1.6 |
| `Window:GetScale()` | Read interface scale |
| `Window:Bind(control, key)` | Bind a toggle control to an Enum.KeyCode |
| `Window:Unbind(control)` | Remove a control hotkey |
| `Window:SetTitle(string)` | Change the title |
| `Window:SetSubtitle(string)` | Change the subtitle |
| `Window:Notify({Title, Content, Duration})` | Show a notification |
| `Window:SetVisible(boolean)` | Set visibility |
| `Window:IsVisible()` | Read visibility |
| `Window:Toggle()` | Toggle visibility |
| `Window:GetConfig()` | Return a snapshot of flagged values |
| `Window:LoadConfig(table)` | Apply a config snapshot silently |
| `Window:ClosePopups()` | Close open dropdowns |
| `Window:Destroy()` | Disconnect listeners and remove the UI |

### Tabs and sections

```lua
local Tab = Window:CreateTab({Title = "Main"})
local Section = Tab:CreateSection({
    Title = "Settings",
    Description = "Optional supporting text.",
    Side = 1, -- 1 = left column, 2 = right column
})
```

### Elements

All controls return a control object. Controls with values support:

- `control:Get()` to read the current value.
- `control:Set(value, silent)` to update it. Pass `true` as the second argument to skip the callback.
- `control.Value` to read the current value.
- `Flag = "unique_name"` to register the value in `Mantis.Flags`, `Mantis.Options`, and `Window.Flags`.

Sections support `Side = 1` or `Side = 2` for a two-column page layout. A searchable page filters sections by their title and description. Icons are short text or Unicode glyphs, not image asset IDs.

| Method | Important options |
| --- | --- |
| `Section:AddToggle(options)` | `Title, Default, Flag, Callback` |
| `Section:AddSlider(options)` | `Title, Min, Max, Step, Default, Flag, Callback` |
| `Section:AddDropdown(options)` | `Title, Options, Default, Multi, Flag, Callback` |
| `Section:AddInput(options)` | `Title, Placeholder, Default, Flag, Callback` |
| `Section:AddKeybind(options)` | `Title, Default, Flag, Callback` |
| `Section:AddButton(options)` | `Title, Callback` |
| `Section:AddColorPicker(options)` | `Title, Default, Flag, Callback` |
| `Section:AddStatus(options)` | `Title, Text, Color`; returns `Set(text, color)` and `Get()` |
| `Section:AddProgress(options)` | `Title, Default, Callback`; returns `Set(number)` and `Get()` |
| `Section:AddKeyGate(options)` | `Title, Description, Placeholder, ButtonText, Verify, OnSuccess, OnFailure`; returns `GetKey()`, `IsVerified()`, `SetStatus()`, and `Reset()` |
| `Section:AddLabel(text)` | Plain text |
| `Section:AddParagraph({Title, Content})` | Heading and wrapped body |
| `Section:AddDivider()` | Horizontal separator |

Dropdowns accept `Multi = true` to store a list of selected values. Use `dropdown:SetOptions(newOptions, optionalDefault)` to replace the available options.

The color control cycles through a small set of built-in accent presets. It is not a free-form color wheel.

### Key gate integration

`Section:AddKeyGate` builds a key-entry and verification status component. The `Verify(key)` callback must return `true, message` or `false, message`. It may yield, so remote verification can run without freezing the interface.

The library does not decide whether a key is valid. For a real license system:

1. Send the key to a server-owned validation handler.
2. Validate it on the server or through your trusted backend.
3. Keep API secrets and signing credentials on the server.
4. Rate-limit attempts and re-check authorization on protected server actions.
5. Never grant access just because a client UI reports success.

A complete client-side example using a `ValidateMantisKey` RemoteFunction contract is in [examples/Showcase.client.lua](examples/Showcase.client.lua). The RemoteFunction must be created and implemented by your own server code; this repository does not assume a particular key backend API.

## Configuration

Mantis deliberately does not write files or use executor-only persistence APIs. Your host script can store a snapshot using its own approved persistence layer:

```lua
local snapshot = Window:GetConfig()
Window:LoadConfig(snapshot)
```

`GetConfig()` returns values for elements with a `Flag`. `LoadConfig()` applies matching values without firing callbacks.

## Version

Current version: **2.1.0**

## License

MIT. See [LICENSE](LICENSE).
