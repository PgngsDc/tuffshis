--!optimize 2

local cloneref = cloneref or function(o) return o end
local function Svc(n) return cloneref(game:GetService(n)) end
local Exora = { Version = "1.27.1", Flags = {}, Options = {}, _Hooks = {} }

local Players, TweenService, UserInputService = Svc("Players"), Svc("TweenService"), Svc("UserInputService")
local RunService, TextService, HttpService, CoreGui = Svc("RunService"), Svc("TextService"), Svc("HttpService"), Svc("CoreGui")
local LocalPlayer = Players.LocalPlayer
local GuiService = (pcall(function() return game:GetService("GuiService") end)) and Svc("GuiService") or nil
local function Inset()
    local inset = Vector2.new(0, 0)
    if GuiService then pcall(function() inset = GuiService:GetGuiInset() end) end
    return inset
end

local Space3D
@native local function ToSurface(vp)
    local sp = Space3D
    if sp and sp.Part and sp.Part.Parent then
        local ok, r = pcall(function()
            local cam = workspace.CurrentCamera
            local ray = cam:ViewportPointToRay(vp.X, vp.Y)
            local cf, size = sp.Part.CFrame, sp.Part.Size
            local n = cf.LookVector
            local den = ray.Direction:Dot(n)
            if math.abs(den) < 1e-6 then return nil end
            local t = (cf.Position - ray.Origin):Dot(n) / den
            if t < 0 then return nil end
            local lp = cf:PointToObjectSpace(ray.Origin + ray.Direction * t)
            local cs = sp.Gui.AbsoluteSize

            return Vector2.new((0.5 - lp.X / size.X) * cs.X, (0.5 - lp.Y / size.Y) * cs.Y)
        end)
        if ok and r then return r end
        return Vector2.new(-1e5, -1e5)
    end
    return vp - Inset()
end
Exora._ToSurface = ToSurface

local rgb = Color3.fromRGB
local Palette = {
    Dark = {
        Win = rgb(18, 17, 20), WinT = 0.05, Panel = rgb(18, 17, 20), PanelT = 0.04, Edge = rgb(255, 255, 255), EdgeT = 0.93,
        Section = rgb(255, 255, 255), SectionT = 0.966, SectionEdgeT = 0.96,
        Text = rgb(238, 236, 236), Sub = rgb(140, 135, 135), Dim = rgb(104, 100, 102),
        Box = rgb(26, 25, 28), BoxT = 0.35, Field = rgb(8, 8, 10), FieldT = 0.35, Track = rgb(255, 255, 255), TrackT = 0.93,
        Popup = rgb(19, 18, 22), PopupT = 0.02, GlowT = 0.8, Hover = rgb(255, 255, 255),
    },
    Light = {
        Win = rgb(236, 236, 240), WinT = 0.1, Panel = rgb(236, 236, 240), PanelT = 0.06, Edge = rgb(255, 255, 255), EdgeT = 0.4,
        Section = rgb(255, 255, 255), SectionT = 0.45, SectionEdgeT = 0.5,
        Text = rgb(36, 36, 40), Sub = rgb(104, 104, 112), Dim = rgb(150, 150, 158),
        Box = rgb(220, 220, 226), BoxT = 0.1, Field = rgb(255, 255, 255), FieldT = 0.25, Track = rgb(0, 0, 0), TrackT = 0.9,
        Popup = rgb(242, 242, 246), PopupT = 0.02, GlowT = 0.86, Hover = rgb(0, 0, 0),
    },
}
local Theme = { Mode = "Dark", A1 = rgb(255, 72, 44), A2 = rgb(255, 130, 0), Alpha = 1, Glow = 1, Opacity = 1 }
Exora.Theme, Exora.Palette = Theme, Palette

local function Deep(c, k) return Color3.new((c.R ^ 1.45) * k, (c.G ^ 1.45) * k, (c.B ^ 1.45) * k) end
do
    local d, f = Palette.Dark, {}
    for key, v in pairs(d) do f[key] = v end
    for _, key in ipairs({ "Win", "Panel", "Box", "Field", "Popup" }) do f[key] = Deep(d[key], 1) end
    f.Text = rgb(226, 224, 224)
    f.GlowT = 0.86
    Palette.DarkFlat = f
end
local function P()
    if Theme.Mode == "Dark" and not Exora._Pinned3D then return Palette.DarkFlat end
    return Palette[Theme.Mode]
end
local function Mid() return Theme.A1:Lerp(Theme.A2, 0.5) end
local function Dark() return Theme.Mode == "Dark" end
local HookAdds = 0
local function PruneHooks()
    local hooks, n = Exora._Hooks, 0
    for i = 1, #hooks do
        local h = hooks[i]
        local o = h.O
        local keep = true
        if o then
            if o.Parent ~= nil then h.Seen = true elseif h.Seen then keep = false end
        end
        if keep then n = n + 1; hooks[n] = h end
    end
    for i = #hooks, n + 1, -1 do hooks[i] = nil end
end
local function RunHooks(arg)
    PruneHooks()
    local hooks = Exora._Hooks
    for i = 1, #hooks do pcall(hooks[i].F, arg) end
end
local function OnTheme(fn, owner)
    table.insert(Exora._Hooks, { F = fn, O = owner, Seen = owner ~= nil and owner.Parent ~= nil })
    HookAdds = HookAdds + 1
    if HookAdds % 64 == 0 then PruneHooks() end
    fn(true)
end
Exora._RunHooks, Exora._PruneHooks = RunHooks, PruneHooks

local FONT = "rbxasset://fonts/families/BuilderSans.json"
local FW = Enum.FontWeight

local function New(c, p)
    local o = Instance.new(c)
    local parent
    if p then for k, v in pairs(p) do if k == "Parent" then parent = v else o[k] = v end end end
    if parent then o.Parent = parent end
    return o
end
local function Tween(o, t, props, style, dir, delay)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
    tw:Play()
    return tw
end

local FADE_PROPS = {
    Frame = { "BackgroundTransparency" },
    TextLabel = { "BackgroundTransparency", "TextTransparency" },
    TextButton = { "BackgroundTransparency", "TextTransparency" },
    TextBox = { "BackgroundTransparency", "TextTransparency" },
    ImageLabel = { "BackgroundTransparency", "ImageTransparency" },
    ImageButton = { "BackgroundTransparency", "ImageTransparency" },
    ScrollingFrame = { "BackgroundTransparency" },
    UIStroke = { "Transparency" },
}
local function Snap(root)
    local list = {}
    local function add(o)
        local props = FADE_PROPS[o.ClassName]
        if props then
            for _, p in ipairs(props) do
                local v = o[p]
                if type(v) == "number" then table.insert(list, { o, p, v }) end
            end
        end
    end

    local function walk(o)
        add(o)
        for _, c in ipairs(o:GetChildren()) do
            if not (c:IsA("GuiObject") and not c.Visible) then walk(c) end
        end
    end
    walk(root)
    return list
end

local function FadeList(list, hidden, t)
    local token = {}
    list.Token = token
    if not t or t <= 0 then
        for _, e in ipairs(list) do if e[1].Parent then e[1][e[2]] = e[3] + (1 - e[3]) * hidden end end
        return
    end
    local starts = {}
    for i, e in ipairs(list) do starts[i] = e[1][e[2]] end
    local el, conn = 0, nil
    @native local function tick(dt)
        if list.Token ~= token then conn:Disconnect() return end
        el = el + dt
        local a = math.min(el / t, 1)
        a = 1 - (1 - a) ^ 4
        for i = 1, #list do
            local e = list[i]
            local o = e[1]
            if o.Parent then o[e[2]] = starts[i] + (e[3] + (1 - e[3]) * hidden - starts[i]) * a end
        end
        if el >= t then conn:Disconnect() end
    end
    conn = RunService.Heartbeat:Connect(tick)
end
local function Set(o, instant, t, props) if instant then for k, v in pairs(props) do o[k] = v end else Tween(o, t, props) end end
local function Corner(p, r) return New("UICorner", { CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0), Parent = p }) end
local function Stroke(p, t, th, c) return New("UIStroke", { Color = c or rgb(255, 255, 255), Transparency = t or 0.9, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = p }) end
local function Text(parent, txt, size, weight, props)
    local l = New("TextLabel", { BackgroundTransparency = 1, FontFace = Font.new(FONT, weight or FW.Medium), Text = txt or "", TextSize = size or 8,
        TextColor3 = P().Text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, Parent = parent })
    if props then for k, v in pairs(props) do l[k] = v end end
    return l
end
local function Btn(parent, props)
    local b = New("TextButton", { BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Parent = parent })
    if props then for k, v in pairs(props) do b[k] = v end end
    return b
end
local Measure
Measure = function(txt, size, weight)
    local ok, v = pcall(function()
        local p = Instance.new("GetTextBoundsParams")
        p.Text, p.Size, p.Width, p.Font = txt, size, 1e4, Font.new(FONT, weight or FW.Medium)
        return TextService:GetTextBoundsAsync(p)
    end)
    if ok and typeof(v) == "Vector2" then return v end
    ok, v = pcall(function() return TextService:GetTextSize(txt, size, Enum.Font.Arial, Vector2.new(1e4, 1e4)) end)
    return ok and v or Vector2.new(#txt * size * 0.52, size)
end
local function SafeCall(fn, ...)
    if not fn then return end
    local a = table.pack(...)
    task.spawn(function() local ok, e = pcall(fn, table.unpack(a, 1, a.n)); if not ok then warn("[Exora] " .. tostring(e)) end end)
end

local Decorate = {}
Exora.Decorate = Decorate

function Decorate.Memoize(fn)
    local cache = {}
    return function(...)
        local a = table.pack(...)
        local parts = {}
        for i = 1, a.n do parts[i] = tostring(a[i]) end
        local key = table.concat(parts, "\0")
        local hit = cache[key]
        if hit == nil then hit = fn(...); cache[key] = hit end
        return hit
    end
end

function Decorate.PerFrame(fn)
    local pending, args = false, nil
    return function(...)
        args = table.pack(...)
        if pending then return end
        pending = true
        task.defer(function()
            RunService.RenderStepped:Wait()
            pending = false
            local a = args
            fn(table.unpack(a, 1, a.n))
        end)
    end
end

function Decorate.Guard(fn, tag)
    return function(...)
        local ok, e = pcall(fn, ...)
        if not ok then warn("[Exora] " .. (tag or "error") .. ": " .. tostring(e)) end
        return e
    end
end

Measure = Decorate.Memoize(Measure)

local function Assign(obj, prop, value)
    if obj[prop] ~= value then obj[prop] = value end
end
local function IsClick(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function IsMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end
local function Round(n, s) s = s or 1; return math.floor(n / s + 0.5) * s end
local function Inside(o, pt)
    local p, s = o.AbsolutePosition, o.AbsoluteSize
    return pt.X >= p.X and pt.X <= p.X + s.X and pt.Y >= p.Y and pt.Y <= p.Y + s.Y
end

local function V2(i)
    if Space3D then
        if i.UserInputType == Enum.UserInputType.Touch then return ToSurface(Vector2.new(i.Position.X, i.Position.Y) + Inset()) end
        local ok, m = pcall(function() return UserInputService:GetMouseLocation() end)
        if ok and m then return ToSurface(m) end
    end
    return Vector2.new(i.Position.X, i.Position.Y)
end

local function RawV2(i)
    if i.UserInputType ~= Enum.UserInputType.Touch then
        local ok, m = pcall(function() return UserInputService:GetMouseLocation() end)
        if ok and m then return m end
    end
    return Vector2.new(i.Position.X, i.Position.Y)
end
local function Split(str, sep)
    local out = {}
    for part in string.gmatch(str, "([^" .. sep .. "]+)") do out[#out + 1] = part end
    return out
end

local Assets = { BaseURL = "https://n1xvare.github.io/exora-docs/lib-assets/", Folder = "Exora", Version = "1", Cache = {} }
Exora.Assets = Assets
local function Asset(name)
    if Assets.Cache[name] then return Assets.Cache[name] end
    local gca = getcustomasset or getsynasset
    if not (writefile and isfile and isfolder and makefolder and gca) then Assets.Cache[name] = ""; return "" end
    local dir = Assets.Folder .. "/v" .. Assets.Version
    local path = dir .. "/" .. name
    local ok = pcall(function()
        if not isfolder(Assets.Folder) then makefolder(Assets.Folder) end
        if not isfolder(dir) then makefolder(dir) end
        if not isfile(path) then
            local data = game:HttpGet(Assets.BaseURL .. name)
            if not data or #data < 64 then error("download failed") end
            writefile(path, data)
        end
    end)
    local id = ""
    if ok then local ok2, r = pcall(gca, path); if ok2 then id = r end end
    Assets.Cache[name] = id
    return id
end
local PRELOAD = { "icons.png", "glow.png", "shadow.png", "checker.png", "exora.png" }
local ICELL = 64
local IconMap = { cube = { 0, 0 }, aimbot = { 1, 0 }, players = { 2, 0 }, world = { 3, 0 }, settings = { 4, 0 }, lobby = { 5, 0 }, config = { 6, 0 }, keyboard = { 7, 0 },
    moon = { 0, 1 }, pin = { 1, 1 }, pinned = { 2, 1 }, trash = { 3, 1 }, chevron = { 4, 1 }, check = { 5, 1 }, sun = { 6, 1 }, gear = { 7, 1 },
    save = { 0, 2 }, load = { 1, 2 }, x = { 2, 2 }, record = { 3, 2 }, cube_fill = { 4, 2 } }
Exora.Icons = IconMap
local function SetIcon(i, name)
    local c = IconMap[name]
    if c then i.Image = Asset("icons.png"); i.ImageRectSize = Vector2.new(ICELL, ICELL); i.ImageRectOffset = Vector2.new(c[1] * ICELL, c[2] * ICELL)
    else i.Image = name and Asset(name) or ""; i.ImageRectSize = Vector2.new(0, 0) end
end
local function Icon(parent, name, size, props)
    local i = New("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), ImageColor3 = P().Sub, ScaleType = Enum.ScaleType.Fit, Parent = parent })
    if name == "logo" then
        local id = Asset("exora.png")
        if id ~= "" then i.Image = id else SetIcon(i, "cube") end
    else
        SetIcon(i, name)
    end
    if props then for k, v in pairs(props) do i[k] = v end end
    return i
end

local AGrads = {}
local function AGrad(parent, rot)
    local g = New("UIGradient", { Rotation = rot or 0, Color = ColorSequence.new(Theme.A1, Theme.A2), Parent = parent })
    table.insert(AGrads, g)
    return g
end

local Shines = {}
local function ShineSeq(c)
    local a1, a2 = Theme.A1, Theme.A2
    local pts = { ColorSequenceKeypoint.new(0, a1) }
    for _, t in ipairs({ c - 0.11, c, c + 0.11 }) do
        if t > 0.002 and t < 0.998 then
            local col = a1:Lerp(a2, t)
            if t == c then col = col:Lerp(rgb(255, 255, 255), 0.85) end
            table.insert(pts, ColorSequenceKeypoint.new(t, col))
        end
    end
    table.insert(pts, ColorSequenceKeypoint.new(1, a2))
    return ColorSequence.new(pts)
end
local function LogoFX(img, rot, period)
    local g = New("UIGradient", { Rotation = rot or 30, Color = ColorSequence.new(Theme.A1, Theme.A2), Parent = img })
    local s = { G = g, Img = img, T = math.random() * 3, P = period or 4.5 }
    table.insert(Shines, s)
    OnTheme(function() img.ImageColor3 = rgb(255, 255, 255); if not s.Busy then g.Color = ColorSequence.new(Theme.A1, Theme.A2) end end, img)
    return g
end
RunService.Heartbeat:Connect(function(dt)
    for i = #Shines, 1, -1 do
        local s = Shines[i]
        if not s.G.Parent then table.remove(Shines, i)
        elseif s.Img.Visible ~= false then
            s.T = s.T + dt
            local c = s.T % s.P
            if c < 0.8 then s.Busy = true; s.G.Color = ShineSeq(-0.15 + c / 0.8 * 1.3)
            elseif s.Busy then s.Busy = false; s.G.Color = ColorSequence.new(Theme.A1, Theme.A2) end
        end
    end
end)

local L = {
    W = 448, H = 359, Pad = 160, Radius = 8, MinW = 400, MaxW = 1000, MinH = 300, MaxH = 760,
    HeaderH = 38, HeaderOutW = 292, HeaderOutH = 27, HeaderVW = 62, HeaderVH = 250, HeaderInW = 64,
    NavW = 52, NavStep = 40.5, NavHStep = 40, NavHH = 44,
    TabsH = 46, TabsBH = 42, TabsOutH = 44, TabStep = 66, TabW = 58, TabH = 34, TabsVW = 58, TabVW = 46, TabVH = 30, TabVStep = 36,
    ContentRight = 30, ColGap = 12, SecGap = 10,
}
Exora.Layout = L
local ZONES = {
    Header = { "Top", "TopOut", "Left", "Right", "RightOut" },
    Nav = { "LeftOut", "Left", "RightOut", "Bottom", "TopOut" },
    Tabs = { "Top", "TopOut", "Bottom", "Left", "RightOut" },
}
local function IsVertical(block, zone)
    if block == "Header" then return zone == "Left" or zone == "Right" or zone == "RightOut" end
    if block == "Nav" then return zone == "LeftOut" or zone == "Left" or zone == "RightOut" end
    return zone == "Left" or zone == "RightOut"
end
local function IsInside(zone) return string.find(zone, "Out") == nil end

local Window = {}; Window.__index = Window
local Page = {}; Page.__index = Page
local Tab = {}; Tab.__index = Tab
local Section = {}; Section.__index = Section

local function GuiParent(g)
    pcall(function() if protectgui then protectgui(g) elseif syn and syn.protect_gui then syn.protect_gui(g) end end)
    local ok = pcall(function() g.Parent = (gethui and gethui()) or CoreGui end)
    if not ok or not g.Parent then g.Parent = LocalPlayer:WaitForChild("PlayerGui") end
end

function Exora:CreateWindow(o)
    o = o or {}
    local self = setmetatable({ Pages = {}, Connections = {}, Toggles = {}, Popups = {}, Bindings = {}, Held = {},
        Zones = { Header = o.Header or "Top", Nav = o.Nav or "LeftOut", Tabs = o.Tabs or "Top" }, Pinned = false,
        W = math.clamp(o.Width or L.W, L.MinW, L.MaxW), H = math.clamp(o.Height or L.H, L.MinH, L.MaxH), Tilt = 0, SwayX = 0, SwayY = 0, ParX = 0, ParY = 0 }, Window)
    Exora._Window = self
    self.Title, self.Subtitle = o.Title or "Exora", o.Subtitle or "internal"
    self.ToggleKey = o.ToggleKey or Enum.KeyCode.RightShift
    if o.Theme then Theme.Mode = o.Theme end
    if o.Accent then Theme.A1, Theme.A2 = o.Accent[1] or Theme.A1, o.Accent[2] or Theme.A2 end
    if o.AssetsURL then Assets.BaseURL = o.AssetsURL end
    for _, n in ipairs(PRELOAD) do task.spawn(Asset, n) end
    local t0 = os.clock()
    while os.clock() - t0 < 6 do
        local done = true
        for _, n in ipairs(PRELOAD) do if Assets.Cache[n] == nil then done = false end end
        if done then break end
        task.wait()
    end

    pcall(function()
        for _, d in ipairs(workspace:GetChildren()) do if d.Name == "ExoraPanel" then d:Destroy() end end
        local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then for _, d in ipairs(pg:GetChildren()) do if d.Name == "Exora3D" then d:Destroy() end end end
    end)
    local gui = New("ScreenGui", { Name = "Exora_" .. string.sub(HttpService:GenerateGUID(false), 1, 6), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999 })
    GuiParent(gui)
    self.Gui = gui
    local holder = New("Frame", { Name = "Holder", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(self.W, self.H),
        BackgroundTransparency = 1, Parent = gui })
    self.Holder = holder
    self.Scale = New("UIScale", { Parent = holder })

    local root = New("Frame", { Name = "Root", Position = UDim2.fromOffset(-L.Pad, -L.Pad), Size = UDim2.fromOffset(self.W + L.Pad * 2, self.H + L.Pad * 2),
        BackgroundTransparency = 1, Parent = holder })
    self.Root = root
    self.ShadowImg = New("ImageLabel", { Name = "Shadow", BackgroundTransparency = 1, Position = UDim2.fromOffset(L.Pad - 22, L.Pad - 16), Size = UDim2.fromOffset(self.W + 44, self.H + 44),
        Image = Asset("shadow.png"), ImageColor3 = rgb(0, 0, 0), ImageTransparency = 0.4, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(48, 48, 80, 80), Parent = root })

    local win = New("Frame", { Name = "Win", Position = UDim2.fromOffset(L.Pad, L.Pad), Size = UDim2.fromOffset(self.W, self.H), BorderSizePixel = 0, ClipsDescendants = true,
        ZIndex = 2, Active = true, Parent = root })
    Corner(win, L.Radius)
    local wedge = Stroke(win, 0.93, 1)
    self.Win = win

    self.Glow1 = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.42, 0.42), Size = UDim2.fromScale(1.25, 1.0),
        Image = Asset("glow.png"), ZIndex = 2, Parent = win })
    self.Glow2 = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.62, 0.72), Size = UDim2.fromScale(1.0, 0.8),
        Image = Asset("glow.png"), ZIndex = 2, Parent = win })
    OnTheme(function(i)
        local p = P()
        Set(win, i, 0.4, { BackgroundColor3 = p.Win, BackgroundTransparency = 1 - (1 - p.WinT) * Theme.Opacity })
        Set(wedge, i, 0.4, { Color = p.Edge, Transparency = p.EdgeT })
        local gt = 1 - (1 - p.GlowT) * Theme.Glow
        Set(self.Glow1, i, 0.4, { ImageColor3 = Theme.A1, ImageTransparency = gt })
        Set(self.Glow2, i, 0.4, { ImageColor3 = Theme.A2, ImageTransparency = math.min(1, gt + 0.06) })
    end, win)

    local sc = New("ScrollingFrame", { Name = "Content", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollBarImageTransparency = 1,
        TopImage = "", MidImage = "", BottomImage = "", CanvasSize = UDim2.fromOffset(0, 0),
        ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3, Parent = win })
    self.Scroll = sc
    self.Bar = New("Frame", { Name = "Scrollbar", BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.fromOffset(2, 40), ZIndex = 4, Parent = win })
    Corner(self.Bar)
    AGrad(self.Bar, 90)
    local scrollBarPF = Decorate.PerFrame(function() self:_ScrollBar() end)
    sc:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollBarPF(); if #self.Popups > 0 then self:ClosePopups() end end)

    self.Overlay = New("Frame", { Name = "Overlay", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20, Parent = gui })
    self.Catcher = Btn(self.Overlay, { Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 1 })
    self.Catcher.MouseButton1Down:Connect(function() self:ClosePopups() end)
    self.FX = New("Frame", { Name = "FX", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = gui })
    self.Pool = {}

    self:_BuildHeader()
    self:_BuildNav()
    self:_BuildTabs()
    self.Ghost = New("Frame", { Name = "DropZone", BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.94, Visible = false, ZIndex = 8, Parent = root })
    Corner(self.Ghost, 7)
    self.GhostStroke = New("UIStroke", { Color = rgb(255, 255, 255), Thickness = 1.2, Transparency = 0.2, Parent = self.Ghost })
    OnTheme(function() self.GhostStroke.Color = Mid(); self.Ghost.BackgroundColor3 = Mid() end, self.Ghost)

    self:_WindowDrag(win)
    self:_WindowDrag(sc)
    table.insert(self.Connections, UserInputService.InputBegan:Connect(function(i, gp) self:_KeyDown(i, gp) end))
    table.insert(self.Connections, UserInputService.InputEnded:Connect(function(i) self:_KeyUp(i) end))
    table.insert(self.Connections, RunService.RenderStepped:Connect(function(dt) self:_Step(dt) end))

    local cam = workspace.CurrentCamera

    self.AutoScale = o.Scale or 1.5
    if not o.Scale and cam then self.AutoScale = math.clamp(cam.ViewportSize.Y / 720 * 1.0, 0.85, 2.2) end
    self.UserScale = math.clamp(o.Size or 1, 0.5, 1.6)
    self.ViewScale = self.AutoScale * self.UserScale
    self:_ScaleGrip()
    if cam and not o.Scale then
        table.insert(self.Connections, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            self.AutoScale = math.clamp(cam.ViewportSize.Y / 720 * 1.0, 0.85, 2.2)
            self:SetScale(self.UserScale, true)
        end))
    end

    self.Mode3D = false
    self.PinFollow = o.PinFollow ~= false
    self.Levitate = o.Levitate ~= false
    self.Snap = o.Snap == true
    self.ShowPinBar = o.PinBar ~= false
    self.BaseScale = self.ViewScale
    self:_Reflow(true)
    self.Visible = true

    local snap = Snap(root)
    self.FadeSnap = snap
    FadeList(snap, 1, 0)
    self.Scale.Scale = self.BaseScale * 0.92
    task.defer(function()
        self:_Noise(0.28)
        task.delay(0.12, function() if self.FadeSnap == snap then FadeList(snap, 0, 0.35) end end)
        task.delay(0.5, function() if self.FadeSnap == snap then self.FadeSnap = nil end end)
        Tween(self.Scale, 0.6, { Scale = self.BaseScale }, Enum.EasingStyle.Back, nil, 0.1)
    end)
    return self
end

local function Panel(parent)
    local f = New("Frame", { Name = "Panel", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Active = true, ZIndex = 5, Parent = parent })
    Corner(f, L.Radius)
    local s = Stroke(f, 0.93, 1)
    return f, s
end

function Window:_Block(name)
    local b = New("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10), ZIndex = 5, Parent = self.Root })
    local panel, ps = Panel(b)
    local blk = { Name = name, Frame = b, Panel = panel, PanelStroke = ps }
    self.Blocks = self.Blocks or {}
    self.Blocks[name] = blk
    return blk
end

function Window:_BlockStyle(blk, inside, instant)
    local p = P()
    Set(blk.Panel, instant, 0.3, { BackgroundColor3 = p.Panel, BackgroundTransparency = inside and 1 or (1 - (1 - p.PanelT) * Theme.Opacity) })
    Set(blk.PanelStroke, instant, 0.3, { Color = p.Edge, Transparency = inside and 1 or p.EdgeT })
end

function Window:_BuildHeader()
    local blk = self:_Block("Header")
    local f = blk.Frame
    blk.Logo = Icon(f, "logo", 12, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 6 })
    LogoFX(blk.Logo, 35, 9)
    blk.Title = Text(f, self.Title, 9, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(Measure(self.Title, 9).X + 4, 14), ZIndex = 6 })
    blk.Sub = Text(f, self.Subtitle, 7, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(Measure(self.Subtitle, 7).X + 4, 10), ZIndex = 6 })
    blk.TitleW, blk.SubW = Measure(self.Title, 9).X, Measure(self.Subtitle, 7).X

    blk.Grip = Btn(f, { Size = UDim2.fromOffset(60, 20), ZIndex = 7 })

    blk.Dot1 = Btn(f, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 0, ZIndex = 6 })
    blk.Dot2 = Btn(f, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 0, ZIndex = 6 })
    Corner(blk.Dot1); Corner(blk.Dot2)
    local d1s, d2s = Stroke(blk.Dot1, 0.6, 2), Stroke(blk.Dot2, 0.6, 2)

    blk.Slider = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(50, 2), BorderSizePixel = 0, ZIndex = 6, Parent = f })
    Corner(blk.Slider)
    blk.SFill = New("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), ZIndex = 6, Parent = blk.Slider })
    Corner(blk.SFill)
    AGrad(blk.SFill)
    blk.SKnob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(3, 3), BackgroundColor3 = rgb(255, 255, 255),
        BorderSizePixel = 0, ZIndex = 7, Parent = blk.Slider })
    Corner(blk.SKnob)
    local shit = Btn(blk.Slider, { Position = UDim2.fromOffset(-3, -6), Size = UDim2.new(1, 6, 0, 14), ZIndex = 8 })

    blk.Key = Btn(f, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), ZIndex = 6 })
    blk.Moon = Btn(f, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), ZIndex = 6 })
    blk.Pin = Btn(f, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 13), ZIndex = 6 })
    blk.KeyI = Icon(blk.Key, "keyboard", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 6 })
    blk.MoonI = Icon(blk.Moon, "moon", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 6 })
    blk.PinI = Icon(blk.Pin, "pin", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 6 })
    for _, pair in ipairs({ { blk.Key, blk.KeyI }, { blk.Moon, blk.MoonI }, { blk.Pin, blk.PinI } }) do
        local b, ic = pair[1], pair[2]
        b.MouseEnter:Connect(function() Tween(ic, 0.2, { ImageColor3 = P().Text, Size = UDim2.fromOffset(10.5, 10.5) }) end)
        b.MouseLeave:Connect(function() Tween(ic, 0.25, { Size = UDim2.fromOffset(9, 9) }); self:_HeaderIcons() end)
    end
    OnTheme(function(i)
        local p = P()
        self:_BlockStyle(blk, IsInside(self.Zones.Header), i)
        blk.Logo.ImageColor3 = Mid()
        blk.Title.TextColor3, blk.Sub.TextColor3 = p.Text, p.Dim
        blk.Dot1.BackgroundColor3, blk.Dot2.BackgroundColor3 = Theme.A1, Theme.A2
        d1s.Color, d2s.Color = Theme.A1, Theme.A2
        blk.Slider.BackgroundColor3, blk.Slider.BackgroundTransparency = p.Track, p.TrackT
        SetIcon(blk.MoonI, Dark() and "moon" or "sun")
        self:_HeaderIcons()
    end, f)
    blk.Dot1.MouseButton1Click:Connect(function() self:_ColorPopup(blk.Dot1, Theme.A1, function(c) Exora:SetAccent(c, nil) end, "A1") end)
    blk.Dot2.MouseButton1Click:Connect(function() self:_ColorPopup(blk.Dot2, Theme.A2, function(c) Exora:SetAccent(nil, c) end, "A2") end)
    blk.Moon.MouseButton1Click:Connect(function() Exora:SetTheme(Dark() and "Light" or "Dark") end)
    blk.Pin.MouseButton1Click:Connect(function() self:SetPinned(not self.Pinned)
        blk.PinI.Rotation = -25; Tween(blk.PinI, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back) end)
    blk.Key.MouseButton1Click:Connect(function() self:ToggleHotkeys() end)
    local sliding = false
    local function upd(x)
        local a = math.clamp((x - blk.Slider.AbsolutePosition.X) / math.max(1, blk.Slider.AbsoluteSize.X), 0, 1)
        Exora:SetGlow(a)
    end
    shit.InputBegan:Connect(function(i) if IsClick(i) then sliding = true; Tween(blk.SKnob, 0.2, { Size = UDim2.fromOffset(6, 6) }); upd(V2(i).X) end end)
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i) if sliding and IsMove(i) then upd(V2(i).X) end end))
    table.insert(self.Connections, UserInputService.InputEnded:Connect(function(i) if sliding and IsClick(i) then sliding = false; Tween(blk.SKnob, 0.25, { Size = UDim2.fromOffset(3, 3) }) end end))
    self:_BlockDrag("Header", blk.Grip)
    self:_WindowDrag(blk.Panel)
    self.Header = blk
    self:_HeaderIcons()
end

function Window:_HeaderIcons()
    local blk, p = self.Header, P()
    if not blk then return end
    blk.KeyI.ImageColor3 = self.HotkeysOpen and Mid() or p.Sub
    blk.MoonI.ImageColor3 = p.Sub
    SetIcon(blk.PinI, self.Pinned and "pinned" or "pin")
    blk.PinI.ImageColor3 = self.Pinned and Mid() or p.Sub
    blk.SFill.Size = UDim2.fromScale(Theme.Glow, 1)
    blk.SKnob.Position = UDim2.fromScale(Theme.Glow, 0.5)
end

function Window:_LayoutHeader(w, h, vertical, t)
    local b = self.Header
    local function put(o, x, y) local pos = UDim2.fromOffset(x, y); if t == 0 then o.Position = pos else Tween(o, t, { Position = pos }) end end
    if not vertical then
        local cy = h / 2
        put(b.Logo, 17, cy); put(b.Title, 30, cy); put(b.Sub, 30 + b.TitleW + 8, cy + 0.5)
        b.Title.TextXAlignment = Enum.TextXAlignment.Left; b.Sub.TextXAlignment = Enum.TextXAlignment.Left
        b.Title.AnchorPoint, b.Sub.AnchorPoint = Vector2.new(0, 0.5), Vector2.new(0, 0.5)
        b.Grip.Position, b.Grip.Size = UDim2.fromOffset(6, cy - 10), UDim2.fromOffset(30 + b.TitleW, 20)
        put(b.Dot1, w - 140, cy); put(b.Dot2, w - 125, cy)
        put(b.Slider, w - 113, cy); b.Slider.Size = UDim2.fromOffset(50, 2)
        put(b.Key, w - 49, cy); put(b.Moon, w - 34, cy); put(b.Pin, w - 18, cy)
    else
        local cx = w / 2
        put(b.Logo, cx, 18)
        b.Title.AnchorPoint, b.Sub.AnchorPoint = Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.5)
        put(b.Title, cx, 34); put(b.Sub, cx, 44)
        b.Grip.Position, b.Grip.Size = UDim2.fromOffset(4, 6), UDim2.fromOffset(w - 8, 44)
        put(b.Dot1, cx - 8, h - 58); put(b.Dot2, cx + 8, h - 58)
        put(b.Slider, 9, h - 42); b.Slider.Size = UDim2.fromOffset(w - 18, 2)
        put(b.Key, cx - 15, h - 20); put(b.Moon, cx, h - 20); put(b.Pin, cx + 15, h - 20)
    end
end

function Window:_BuildNav()
    local blk = self:_Block("Nav")
    blk.HL = New("Frame", { Name = "Active", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(38, 36), BorderSizePixel = 0, ZIndex = 6, Parent = blk.Frame })
    Corner(blk.HL, 5)
    local hs = Stroke(blk.HL, 0.75, 1)
    New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.9), Parent = blk.HL })
    blk.UL = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 2), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, ZIndex = 8, Parent = blk.Frame })
    Corner(blk.UL)
    AGrad(blk.UL)
    OnTheme(function(i)
        self:_BlockStyle(blk, IsInside(self.Zones.Nav), i)
        Set(blk.HL, i, 0.3, { BackgroundColor3 = Mid(), BackgroundTransparency = Dark() and 0.74 or 0.78 })
        hs.Color = Mid()
    end, blk.Frame)
    self:_WindowDrag(blk.Panel)
    self.Nav = blk
end

function Window:_LayoutNav(w, h, vertical, t)
    local b, n = self.Nav, #self.Pages
    for i, p in ipairs(self.Pages) do
        local cx, cy
        if vertical then cx, cy = w / 2, (h - n * L.NavStep) / 2 + L.NavStep / 2 + (i - 1) * L.NavStep
        else cx, cy = (w - n * L.NavHStep) / 2 + L.NavHStep / 2 + (i - 1) * L.NavHStep, h / 2 end
        p.NavPos = UDim2.fromOffset(cx, cy)
        p.NavSize = vertical and UDim2.fromOffset(38, 36) or UDim2.fromOffset(37, 36)
        if t == 0 then p.Item.Position, p.Item.Size = p.NavPos, p.NavSize else Tween(p.Item, t, { Position = p.NavPos, Size = p.NavSize }) end
    end
    local cur = self.Current
    if cur and cur.NavPos then
        local ul = UDim2.new(cur.NavPos.X.Scale, cur.NavPos.X.Offset, cur.NavPos.Y.Scale, cur.NavPos.Y.Offset + 15)
        if t == 0 then b.HL.Position, b.HL.Size, b.UL.Position = cur.NavPos, cur.NavSize, ul
        else Tween(b.HL, t, { Position = cur.NavPos, Size = cur.NavSize }); Tween(b.UL, t, { Position = ul }) end
    end
end

function Window:_BuildTabs()
    local blk = self:_Block("Tabs")
    blk.Box = New("Frame", { Name = "Active", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(L.TabW, L.TabH), BorderSizePixel = 0, ZIndex = 6, Parent = blk.Frame })
    Corner(blk.Box, 5)
    local bs = Stroke(blk.Box, 0.72, 1)
    New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.55), Parent = blk.Box })
    blk.UL = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(13, 2), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, ZIndex = 8, Parent = blk.Frame })
    Corner(blk.UL)
    AGrad(blk.UL)
    OnTheme(function(i)
        self:_BlockStyle(blk, IsInside(self.Zones.Tabs), i)
        Set(blk.Box, i, 0.3, { BackgroundColor3 = Mid(), BackgroundTransparency = Dark() and 0.74 or 0.78 })
        bs.Color = Mid()
    end, blk.Frame)
    self:_WindowDrag(blk.Panel)
    self.TabsBlk = blk
end

function Window:_LayoutTabs(w, h, vertical, t)
    local b = self.TabsBlk
    for _, p in ipairs(self.Pages) do
        local n = #p.Tabs
        for i, tb in ipairs(p.Tabs) do
            local cx, cy
            if vertical then cx, cy = w / 2, h / 2 + (i - (n + 1) / 2) * L.TabVStep
            else cx, cy = w / 2 + (i - (n + 1) / 2) * L.TabStep, h / 2 end
            tb.BoxPos = UDim2.fromOffset(cx, cy)
            tb.BoxSize = vertical and UDim2.fromOffset(L.TabVW, L.TabVH) or UDim2.fromOffset(L.TabW, L.TabH)
            tb.Label.Text = vertical and tb.Short or tb.Title
            if t == 0 or p ~= self.Current then tb.Button.Position, tb.Button.Size = tb.BoxPos, tb.BoxSize
            else Tween(tb.Button, t, { Position = tb.BoxPos, Size = tb.BoxSize }) end
        end
    end
    local cur = self.Current and self.Current.CurrentTab
    b.Box.Visible = cur ~= nil and not cur.Hidden
    b.UL.Visible = b.Box.Visible
    if cur and cur.BoxPos then
        local half = cur.BoxSize.Y.Offset / 2
        local ul = UDim2.new(0, cur.BoxPos.X.Offset, 0, cur.BoxPos.Y.Offset + half - 6)
        if t == 0 then b.Box.Position, b.Box.Size, b.UL.Position = cur.BoxPos, cur.BoxSize, ul
        else Tween(b.Box, t, { Position = cur.BoxPos, Size = cur.BoxSize }); Tween(b.UL, t, { Position = ul }) end
    end
end

function Window:_MaxTabs()
    local m = 1
    for _, p in ipairs(self.Pages) do m = math.max(m, #p.Tabs) end
    return m
end

function Window:_Compute(Z)
    local W, H = self.W, self.H
    local R = {}
    local top, bottom, left, right = 0, 0, 0, 0
    local n, nt = math.max(#self.Pages, 1), self:_MaxTabs()
    if Z.Header == "Top" then R.Header = { 0, 0, W, L.HeaderH }; top = L.HeaderH
    elseif Z.Header == "Right" then R.Header = { W - L.HeaderInW, 0, L.HeaderInW, H }; right = L.HeaderInW
    elseif Z.Header == "Left" then R.Header = { 0, 0, L.HeaderInW, H }; left = L.HeaderInW end
    local navVH, navHW = n * L.NavStep + 8, n * L.NavHStep + 14
    if Z.Nav == "Left" then
        if Z.Header == "Left" then

            R.Nav = { 0, 56, L.HeaderInW, H - 56 - 76 }
        else R.Nav = { 0, top, L.NavW, H - top }; left = L.NavW end
    elseif Z.Nav == "Bottom" then R.Nav = { left, H - L.NavHH, W - left - right, L.NavHH }; bottom = L.NavHH end
    if Z.Tabs == "Top" then R.Tabs = { left, top, W - left - right, L.TabsH }; top = top + L.TabsH
    elseif Z.Tabs == "Bottom" then R.Tabs = { left, H - bottom - L.TabsBH, W - left - right, L.TabsBH }; bottom = bottom + L.TabsBH
    elseif Z.Tabs == "Left" then R.Tabs = { left, top, L.TabsVW, H - top - bottom }; left = left + L.TabsVW end
    local tabsOW, tabsVH = nt * L.TabStep + 12, nt * L.TabVStep + 18

    local ty = -6
    for _, b in ipairs({ "Header", "Nav", "Tabs" }) do
        if Z[b] == "TopOut" then
            local w, h
            if b == "Header" then w, h = L.HeaderOutW, L.HeaderOutH elseif b == "Nav" then w, h = navHW, L.NavHH else w, h = tabsOW, L.TabsOutH end
            R[b] = { (W - w) / 2, ty - h, w, h }
            ty = ty - h - 6
        end
    end
    local rx = W + 6
    for _, b in ipairs({ "Header", "Nav", "Tabs" }) do
        if Z[b] == "RightOut" then
            local w, h
            if b == "Header" then w, h = L.HeaderVW, L.HeaderVH elseif b == "Nav" then w, h = L.NavW, navVH else w, h = L.TabsVW, tabsVH end
            R[b] = { rx, (H - h) / 2, w, h }
            rx = rx + w + 6
        end
    end
    if Z.Nav == "LeftOut" then R.Nav = { -6 - L.NavW, (H - navVH) / 2, L.NavW, navVH } end
    local c = {}
    c.x = left + 10
    c.y = top + (top > 0 and 8 or 10)
    c.w = W - right - L.ContentRight - c.x + (right > 0 and 12 or 0)
    c.h = H - bottom - (bottom > 0 and 4 or 2) - c.y
    return R, c
end

function Window:_Apply(Z, t, skip)
    local R, c = self:_Compute(Z)
    self.ContentRect = c
    local function put(o, props) if t == 0 then for k, v in pairs(props) do o[k] = v end else Tween(o, t, props) end end
    put(self.Scroll, { Position = UDim2.fromOffset(c.x - 4, c.y), Size = UDim2.fromOffset(c.w + 8, c.h) })
    self.BarX = c.x + c.w + 14
    for name, blk in pairs(self.Blocks) do
        local r = R[name]
        local vertical, inside = IsVertical(name, Z[name]), IsInside(Z[name])
        if name ~= skip then
            put(blk.Frame, { Position = UDim2.fromOffset(L.Pad + r[1], L.Pad + r[2]), Size = UDim2.fromOffset(r[3], r[4]) })
            blk.Frame.ZIndex = 5
        end
        self:_BlockStyle(blk, inside and name ~= skip, t == 0)
        if name == "Tabs" then self.TabsSize = { r[3], r[4] } end
        if name == "Header" then self:_LayoutHeader(r[3], r[4], vertical, t)
        elseif name == "Nav" then self:_LayoutNav(r[3], r[4], vertical, t)
        else self:_LayoutTabs(r[3], r[4], vertical, t) end
    end
    task.delay(t + 0.02, function() self:_ScrollBar() end)
    return R
end

function Window:_Reflow(instant) self:_Apply(self.Zones, instant and 0 or 0.35) end

function Window:SetZone(block, zone)
    local ok = false
    for _, z in ipairs(ZONES[block] or {}) do if z == zone then ok = true end end
    if not ok then return false end
    self.Zones[block] = zone
    self:_Reflow(false)
    return true
end

@native function Window:_ScrollBar()
    local c = self.ContentRect
    if not c then return end
    local canvas = self.CanvasH or 0
    local show = canvas > c.h + 1
    self.Bar.Visible = show
    if not show then return end
    local h = math.max(24, c.h * c.h / canvas)
    local s = self.Scale.Scale
    local y = c.y + (c.h - h) * math.clamp(self.Scroll.CanvasPosition.Y / s / math.max(1, canvas - c.h), 0, 1)
    self.Bar.Position, self.Bar.Size = UDim2.fromOffset(self.BarX or 0, y), UDim2.fromOffset(2, h)
end

function Window:_Local(pos)
    return (pos - self.Root.AbsolutePosition) / self.Scale.Scale - Vector2.new(L.Pad, L.Pad)
end

function Window:_NearestZone(block, pt)
    local allowed = {}
    for _, z in ipairs(ZONES[block]) do allowed[z] = true end
    local W, H = self.W, self.H
    local x, y = pt.X, pt.Y
    local out = { Left = -x, Right = x - W, Top = -y, Bottom = y - H }
    local side, m = nil, 0
    for k, v in pairs(out) do if v > m then side, m = k, v end end
    local order
    if side then
        order = { side .. "Out", side }
    else
        local d = { Left = x, Right = W - x, Top = y, Bottom = H - y }
        local best
        for k, v in pairs(d) do if not best or v < d[best] then best = k end end
        if d[best] > 95 then return nil end
        order = { best, best .. "Out" }
    end
    for _, z in ipairs(order) do if allowed[z] then return z end end
    return nil
end

function Window:_BlockDrag(name, handle)
    local down, start, dragging, cand
    handle.InputBegan:Connect(function(i)
        if IsClick(i) and (self.Mode3D or not self.Pinned) then down, start, dragging = true, V2(i), false; self.BlockDown = name end
    end)
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i)
        if not down or not IsMove(i) then return end
        local pos = V2(i)
        if not dragging then
            if (pos - start).Magnitude < 6 or self.Moving then return end
            dragging, cand = true, self.Zones[name]
            self:ClosePopups()
            self.DragBlock = name
            self.Ghost.Visible = true
            local r = self:_Compute(self.Zones)[name]
            self.Ghost.Position, self.Ghost.Size = UDim2.fromOffset(L.Pad + r[1], L.Pad + r[2]), UDim2.fromOffset(r[3], r[4])
            self.DragSize = Vector2.new(r[3], r[4])
            self.GrabOffset = self:_Local(start) - Vector2.new(r[1], r[2])
            self.Blocks[name].Frame.ZIndex = 30
            self:_BlockStyle(self.Blocks[name], false, false)
        end
        local pt = self:_Local(pos)
        local z = self:_NearestZone(name, pt) or cand
        if z ~= cand then
            cand = z
            local Z = { Header = self.Zones.Header, Nav = self.Zones.Nav, Tabs = self.Zones.Tabs }
            Z[name] = z
            local Rr = self:_Apply(Z, 0.25, name)
            local r = Rr[name]
            Tween(self.Ghost, 0.2, { Position = UDim2.fromOffset(L.Pad + r[1], L.Pad + r[2]), Size = UDim2.fromOffset(r[3], r[4]) })
            Tween(self.Blocks[name].Frame, 0.2, { Size = UDim2.fromOffset(r[3], r[4]) })

            local old = self.DragSize
            self.GrabOffset = Vector2.new(math.clamp(self.GrabOffset.X / old.X * r[3], 6, r[3] - 6), math.clamp(self.GrabOffset.Y / old.Y * r[4], 6, r[4] - 6))
            self.DragSize = Vector2.new(r[3], r[4])
            self:_BlockStyle(self.Blocks[name], false, false)
        end
        local g = self.GrabOffset
        self.Blocks[name].Frame.Position = UDim2.fromOffset(L.Pad + pt.X - g.X, L.Pad + pt.Y - g.Y)
    end))
    table.insert(self.Connections, UserInputService.InputEnded:Connect(function(i)
        if not down or not IsClick(i) then return end
        down = false
        if self.BlockDown == name then self.BlockDown = nil end
        if dragging then
            dragging = false
            self.Ghost.Visible = false
            self.DragBlock, self.DragSize = nil, nil
            self.Zones[name] = cand or self.Zones[name]
            self.JustDragged = true
            task.delay(0.05, function() self.JustDragged = false end)
            self:_Reflow(false)
            SafeCall(self.OnLayout, name, self.Zones[name])
        end
    end))
end

function Window:_CanMoveFrom(pos)
    if self.PinState and not self.Mode3D then return false end

    if self.Resizing then return false end
    if self.Grip and self.Grip.Parent then
        local gp, gs = self.Grip.AbsolutePosition, self.Grip.AbsoluteSize
        local m = gs.X * 0.5
        if pos.X >= gp.X - m and pos.X <= gp.X + gs.X + m and pos.Y >= gp.Y - m and pos.Y <= gp.Y + gs.Y + m then return false end
    end
    local tab = self.CurrentTab
    if tab and tab.Root.Visible then
        for _, s in ipairs(tab.Sections) do if s.Frame.Visible and Inside(s.Frame, pos) and Inside(self.Scroll, pos) then return false end end
    end
    for _, p in ipairs(self.Pages) do
        if Inside(p.Item, pos) then return false end
        if p == self.Current then for _, tb in ipairs(p.Tabs) do if Inside(tb.Button, pos) then return false end end end
    end
    if Inside(self.Header.Grip, pos) then return false end
    return true
end

function Window:_WindowDrag(zone)
    local down, start, startPos, last
    zone.InputBegan:Connect(function(i)
        if IsClick(i) and (self.Mode3D or not self.Pinned) and not down then
            if not self:_CanMoveFrom(V2(i)) then return end
            local pos = RawV2(i)
            down, start, startPos, last = true, pos, self.Holder.Position, pos
            self:ClosePopups()
            if self.PinState then self:_GrabPinned(pos) end
        end
    end)
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i)
        if down and IsMove(i) then
            if self.BlockDown or self.DragBlock or self.Drag then down = false return end
            local pos = RawV2(i)
            local d = pos - start
            if self.Resizing then down = false; return end
            if not self.Moving and d.Magnitude < 3 then return end
            if self.PinState then
                self._MovePinnedPF = self._MovePinnedPF or Decorate.PerFrame(function(p) self:_MovePinned(p) end)
                self._MovePinnedPF(pos)
            else
                self.Holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
            last = pos
            if not self.Moving then self.Moving = true; Tween(self.Scale, 0.25, { Scale = self.BaseScale * 0.975 }) end
        end
    end))
    table.insert(self.Connections, UserInputService.InputEnded:Connect(function(i)
        if down and IsClick(i) then
            down = false

            if self.PinState then
                if self.PinGrab and last then self:_MovePinned(last) end
                self.PinGrab = nil
            end
            if self.Moving then self.Moving = false; Tween(self.Scale, 0.45, { Scale = self.BaseScale }, Enum.EasingStyle.Back) end
        end
    end))

    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i)
        if down and self.PinGrab and i.UserInputType == Enum.UserInputType.MouseWheel then
            local g = self.PinGrab
            g.Dist = math.clamp(g.Dist * (i.Position.Z > 0 and 0.9 or 1.1), 3, 45)
            if self.PinGrab.Last then self:_MovePinned(self.PinGrab.Last) end
        end
    end))
end

@native local function CharFrame()
    local ch = LocalPlayer and LocalPlayer.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local lv = hrp.CFrame.LookVector
    local flat = Vector3.new(lv.X, 0, lv.Z)
    if flat.Magnitude < 1e-3 then flat = Vector3.new(0, 0, -1) end
    return CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
end

@native function Window:_PinnedCFrame()
    local st = self.PinState
    if not st then return nil end
    local cf = st.World
    if st.Follow then
        local base = CharFrame()
        if base and st.Rel then cf = base * st.Rel end
    end

    if st.Fly and cf then
        local f = st.Fly
        f.T = math.min(f.T + (f.Dt or 0), f.Dur)
        local a = f.T / f.Dur
        a = 1 - (1 - a) ^ 3
        local lift = math.sin(a * math.pi) * f.Arc
        local from = f.From
        local mid = from:Lerp(cf, a)
        cf = mid + Vector3.new(0, lift, 0)
        if f.T >= f.Dur then st.Fly = nil end
    end
    st.World = cf
    return cf
end

@native function Window:_FloatCFrame(target, dt)
    local st = self.PinState
    if self.Levitate == false or st.Snapped then st.Shown = target; return target end
    dt = math.clamp(dt or 1 / 60, 1 / 240, 0.1)
    local held = self.PinGrab ~= nil
    local shown = st.Shown or target
    if held or st.Fly then
        shown = target
    else
        shown = shown:Lerp(target, 1 - math.exp(-dt * 6))
    end
    st.Shown = shown

    local p = target.Position
    local vel = st.LastP and (p - st.LastP) / dt or Vector3.new(0, 0, 0)
    st.LastP = p
    local lv = shown:VectorToObjectSpace(vel)
    local k = math.min(dt * 5, 1)
    st.LeanR = (st.LeanR or 0) + (math.clamp(lv.X * 0.9, -9, 9) - (st.LeanR or 0)) * k
    st.LeanP = (st.LeanP or 0) + (math.clamp(-lv.Z * 0.6, -6, 6) - (st.LeanP or 0)) * k

    st.FloatT = (st.FloatT or 0) + dt
    local t = st.FloatT
    local amp = (self.PinUnit or 0.0175) * (held and 3 or 13)
    local rot = held and 0.3 or 1
    local bob = math.sin(t * 1.8) * amp + math.sin(t * 0.7) * amp * 0.35
    return shown * CFrame.new(0, bob, 0) * CFrame.Angles(
        math.rad(math.sin(t * 1.3) * 1.1 * rot + st.LeanP),
        math.rad(math.sin(t * 0.9) * 1.6 * rot),
        math.rad(math.sin(t * 1.1) * 0.9 * rot + st.LeanR))
end

function Window:SetLevitate(on)
    self.Levitate = on ~= false
    SafeCall(self.OnLevitate, self.Levitate)
end

@native local function FaceCamera(pos, tilt)
    local cam = workspace.CurrentCamera
    local look = cam.CFrame.Position - pos
    local flat = Vector3.new(look.X, 0, look.Z)
    if flat.Magnitude < 1e-3 then flat = -cam.CFrame.LookVector end
    return CFrame.lookAt(pos, pos + flat.Unit) * (tilt or CFrame.new())
end

function Window:_StorePinned(cf)
    local st = self.PinState
    st.World = cf
    local base = CharFrame()
    if base then s... (149 KB left)
