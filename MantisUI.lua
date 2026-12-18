--!optimize 2

local cloneref = cloneref or function(o) return o end
local function Svc(n) return cloneref(game:GetService(n)) end
local Mantis = { Version = "1.27.1", Flags = {}, Options = {}, _Hooks = {} }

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
Mantis._ToSurface = ToSurface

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
Mantis.Theme, Mantis.Palette = Theme, Palette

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
    if Theme.Mode == "Dark" and not Mantis._Pinned3D then return Palette.DarkFlat end
    return Palette[Theme.Mode]
end
local function Mid() return Theme.A1:Lerp(Theme.A2, 0.5) end
local function Dark() return Theme.Mode == "Dark" end
local HookAdds = 0
local function PruneHooks()
    local hooks, n = Mantis._Hooks, 0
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
    local hooks = Mantis._Hooks
    for i = 1, #hooks do pcall(hooks[i].F, arg) end
end
local function OnTheme(fn, owner)
    table.insert(Mantis._Hooks, { F = fn, O = owner, Seen = owner ~= nil and owner.Parent ~= nil })
    HookAdds = HookAdds + 1
    if HookAdds % 64 == 0 then PruneHooks() end
    fn(true)
end
Mantis._RunHooks, Mantis._PruneHooks = RunHooks, PruneHooks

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
    task.spawn(function() local ok, e = pcall(fn, table.unpack(a, 1, a.n)); if not ok then warn("[Mantis] " .. tostring(e)) end end)
end

local Decorate = {}
Mantis.Decorate = Decorate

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
        if not ok then warn("[Mantis] " .. (tag or "error") .. ": " .. tostring(e)) end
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

local Assets = {
    BaseURL = "https://n1xvare.github.io/Mantis-docs/lib-assets/",
    URLs = {
        ["checker.png"] = "https://ze3eir37t6lvzwkg.public.blob.vercel-storage.com/images/checker-Ky9zz72jSDx1VTQC85m4JyXTm5KMj1.png",
        ["glow.png"] = "https://ze3eir37t6lvzwkg.public.blob.vercel-storage.com/images/glow-4INMRIbPErwKC8WourGwxXttO2FxTT.png",
        ["icons.png"] = "https://ze3eir37t6lvzwkg.public.blob.vercel-storage.com/images/icons-0Ce5PJRUa0seo4lIfFEQqSK82cuTRA.png",
        ["shadow.png"] = "https://ze3eir37t6lvzwkg.public.blob.vercel-storage.com/images/shadow-pTVX5f3ci20UxJLGdUHu3Wfh21WSRx.png",
        ["Mantis.png"] = "https://ze3eir37t6lvzwkg.public.blob.vercel-storage.com/images/Mantis-transparent-UMoRkqJLWKT3HfGulUD7KdeHfQuxK7.png",
    },
    Folder = "Mantis",
    Version = "4",
    Cache = {}
}
Mantis.Assets = Assets
local function Asset(name)
    if Assets.Cache[name] then return Assets.Cache[name] end
    local gca = getcustomasset or getsynasset
    if not (writefile and isfile and isfolder and makefolder and gca) then Assets.Cache[name] = ""; return "" end
    local dir = Assets.Folder .. "/v" .. Assets.Version
    local path = dir .. "/" .. name
    local ok = pcall(function()
        if not isfolder(Assets.Folder) then makefolder(Assets.Folder) end
        if not isfolder(dir) then makefolder(dir) end
        -- Always refresh the Mantis logo so a stale or failed cached PNG cannot hide the update.
        if name == "Mantis.png" or not isfile(path) then
            local data = game:HttpGet(Assets.URLs[name] or (Assets.BaseURL .. name))
            if type(data) ~= "string" or #data < 64 then error("download failed") end
            writefile(path, data)
        end
    end)
    local id = ""
    if ok then local ok2, r = pcall(gca, path); if ok2 then id = r end end
    Assets.Cache[name] = id
    return id
end
local PRELOAD = { "icons.png", "glow.png", "shadow.png", "checker.png", "Mantis.png" }
local ICELL = 64
local IconMap = { cube = { 0, 0 }, aimbot = { 1, 0 }, players = { 2, 0 }, world = { 3, 0 }, settings = { 4, 0 }, lobby = { 5, 0 }, config = { 6, 0 }, keyboard = { 7, 0 },
    moon = { 0, 1 }, pin = { 1, 1 }, pinned = { 2, 1 }, trash = { 3, 1 }, chevron = { 4, 1 }, check = { 5, 1 }, sun = { 6, 1 }, gear = { 7, 1 },
    save = { 0, 2 }, load = { 1, 2 }, x = { 2, 2 }, record = { 3, 2 }, cube_fill = { 4, 2 } }
Mantis.Icons = IconMap
local function SetIcon(i, name)
    local c = IconMap[name]
    if c then i.Image = Asset("icons.png"); i.ImageRectSize = Vector2.new(ICELL, ICELL); i.ImageRectOffset = Vector2.new(c[1] * ICELL, c[2] * ICELL)
    else i.Image = name and Asset(name) or ""; i.ImageRectSize = Vector2.new(0, 0) end
end
local function Icon(parent, name, size, props)
    local i = New("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), ImageColor3 = P().Sub, ScaleType = Enum.ScaleType.Fit, Parent = parent })
    if name == "logo" then
        local id = Asset("Mantis.png")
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
Mantis.Layout = L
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

function Mantis:CreateWindow(o)
    o = o or {}
    local self = setmetatable({ Pages = {}, Connections = {}, Toggles = {}, Popups = {}, Bindings = {}, Held = {},
        Zones = { Header = o.Header or "Top", Nav = o.Nav or "LeftOut", Tabs = o.Tabs or "Top" }, Pinned = false,
        W = math.clamp(o.Width or L.W, L.MinW, L.MaxW), H = math.clamp(o.Height or L.H, L.MinH, L.MaxH), Tilt = 0, SwayX = 0, SwayY = 0, ParX = 0, ParY = 0 }, Window)
    Mantis._Window = self
    self.Title, self.Subtitle = o.Title or "Mantis", o.Subtitle or "internal"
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
        for _, d in ipairs(workspace:GetChildren()) do if d.Name == "MantisPanel" then d:Destroy() end end
        local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if pg then for _, d in ipairs(pg:GetChildren()) do if d.Name == "Mantis3D" then d:Destroy() end end end
    end)
    local gui = New("ScreenGui", { Name = "Mantis_" .. string.sub(HttpService:GenerateGUID(false), 1, 6), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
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
    blk.Dot1.MouseButton1Click:Connect(function() self:_ColorPopup(blk.Dot1, Theme.A1, function(c) Mantis:SetAccent(c, nil) end, "A1") end)
    blk.Dot2.MouseButton1Click:Connect(function() self:_ColorPopup(blk.Dot2, Theme.A2, function(c) Mantis:SetAccent(nil, c) end, "A2") end)
    blk.Moon.MouseButton1Click:Connect(function() Mantis:SetTheme(Dark() and "Light" or "Dark") end)
    blk.Pin.MouseButton1Click:Connect(function() self:SetPinned(not self.Pinned)
        blk.PinI.Rotation = -25; Tween(blk.PinI, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back) end)
    blk.Key.MouseButton1Click:Connect(function() self:ToggleHotkeys() end)
    local sliding = false
    local function upd(x)
        local a = math.clamp((x - blk.Slider.AbsolutePosition.X) / math.max(1, blk.Slider.AbsoluteSize.X), 0, 1)
        Mantis:SetGlow(a)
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
    if base then st.Rel = base:ToObjectSpace(cf) end
end

local function TiltHeld()
    local ok, r = pcall(function()
        return UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
            or UserInputService:IsKeyDown(Enum.KeyCode.R)
    end)
    return ok and r
end

function Window:_GrabPinned(screen)
    local cam = workspace.CurrentCamera
    local cf = self.P3 and self.P3.Part.CFrame
    if not cam or not cf then return end
    if self.PinState then self.PinState.Fly = nil end
    local ray = cam:ViewportPointToRay(screen.X, screen.Y)
    local dist = (cf.Position - ray.Origin).Magnitude
    local hit = ray.Origin + ray.Direction * dist
    self.PinGrab = { Dist = dist, Offset = cf.Position - hit, Last = screen, Tilting = TiltHeld() }
end

@native function Window:_MovePinned(screen)
    local g, cam, st = self.PinGrab, workspace.CurrentCamera, self.PinState
    if not g or not cam or not st then return end
    local tilting = TiltHeld()
    if tilting ~= g.Tilting then

        self:_GrabPinned(screen)
        g = self.PinGrab
        g.Tilting = tilting
    end
    local d = screen - g.Last
    g.Last = screen
    if tilting then
        local yaw = math.clamp((st.Yaw or 0) + d.X * 0.35, -75, 75)
        local pitch = math.clamp((st.Pitch or 0) + d.Y * 0.35, -60, 60)
        st.Yaw, st.Pitch = yaw, pitch
        local pos = (st.World or self.P3.Part.CFrame).Position
        self:_StorePinned(FaceCamera(pos, CFrame.Angles(math.rad(pitch), math.rad(yaw), 0)))
        return
    end
    local ray = cam:ViewportPointToRay(screen.X, screen.Y)
    if self.Snap and self:_SnapPinned(ray) then return end
    st.Snapped = false
    local pos = ray.Origin + ray.Direction * g.Dist + g.Offset
    self:_StorePinned(FaceCamera(pos, CFrame.Angles(math.rad(st.Pitch or 0), math.rad(st.Yaw or 0), 0)))
end

function Window:_SnapPinned(ray)
    local st = self.PinState
    local params = RaycastParams.new()
    local skip = { self.P3.Part }
    local ch = LocalPlayer and LocalPlayer.Character
    if ch then table.insert(skip, ch) end
    params.FilterDescendantsInstances = skip
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.IgnoreWater = true
    local ok, hit = pcall(function() return workspace:Raycast(ray.Origin, ray.Direction * 80, params) end)
    if not ok or not hit then return false end
    local unit = self.PinUnit or 0.0175
    local e = self:_PanelExtents()
    local n = hit.Normal
    local gap = 0.04
    local cf
    if n.Y > 0.7 then

        local pos = hit.Position + Vector3.new(0, e.Bottom * unit + gap, 0)
        cf = FaceCamera(pos, CFrame.Angles(0, math.rad(st.Yaw or 0), 0))
    elseif n.Y < -0.7 then

        local pos = hit.Position - Vector3.new(0, e.Top * unit + gap, 0)
        cf = FaceCamera(pos, CFrame.Angles(0, math.rad(st.Yaw or 0), 0))
    else

        local flat = Vector3.new(n.X, 0, n.Z)
        flat = flat.Magnitude > 1e-3 and flat.Unit or n
        local pos = hit.Position + flat * (5 * unit + gap)
        cf = CFrame.lookAt(pos, pos + flat, Vector3.new(0, 1, 0))
    end
    st.Snapped = true
    if self.PinFollow ~= false then

        self.PinFollow = false
        st.Follow = false
        if self.PinBar then self:_UnpinButton() end
        SafeCall(self.OnPinFollow, false)
    end
    self:_StorePinned(cf)
    return true
end

function Window:SetSnap(on)
    self.Snap = on == true
    if self.PinBar then self:_UnpinButton() end
    SafeCall(self.OnSnap, self.Snap)
end

@native function Window:_StepPinned3D(dt)
    if self.PinState and self.PinState.Fly then self.PinState.Fly.Dt = dt end
    local cf = self:_PinnedCFrame()
    if cf then
        cf = self:_FloatCFrame(cf, dt)
        Assign(self.P3.Part, "CFrame", cf)
        self:_Body3D(self.PinUnit or 0.02)
    end
    if self.DragLabel and self.DragLabel.Visible then self:_DragLabelFollow() end
end

function Window:_PanelExtents()
    local e = { Left = self.W / 2, Right = self.W / 2, Top = self.H / 2, Bottom = self.H / 2 }
    local wp, ws, sc = self.Win.AbsolutePosition, self.Win.AbsoluteSize, self.Scale.Scale
    if ws.X <= 0 or sc <= 0 then return e end
    local c = wp + ws / 2
    local cap = 140
    for _, blk in pairs(self.Blocks or {}) do
        if blk.Panel.BackgroundTransparency < 0.99 and blk.Frame.Visible then
            local p, z = blk.Panel.AbsolutePosition, blk.Panel.AbsoluteSize
            e.Left = math.max(e.Left, math.min((c.X - p.X) / sc, self.W / 2 + cap))
            e.Right = math.max(e.Right, math.min((p.X + z.X - c.X) / sc, self.W / 2 + cap))
            e.Top = math.max(e.Top, math.min((c.Y - p.Y) / sc, self.H / 2 + cap))
            e.Bottom = math.max(e.Bottom, math.min((p.Y + z.Y - c.Y) / sc, self.H / 2 + cap))
        end
    end
    return e
end

function Window:_PanelLeftExtent(unit)
    return self:_PanelExtents().Left * unit
end

function Window:_AttachSpot(unit)
    local cam = workspace.CurrentCamera
    local ch = LocalPlayer and LocalPlayer.Character
    local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
    if not cam or not hrp then return nil end
    local side = self:_PanelLeftExtent(unit or self.PinUnit or 0.0175) + 2.2
    local right = cam.CFrame.RightVector
    right = Vector3.new(right.X, 0, right.Z)
    right = right.Magnitude > 1e-3 and right.Unit or Vector3.new(1, 0, 0)
    return hrp.Position + right * side + Vector3.new(0, 1.4, 0)
end

function Window:SetPinFollow(on)
    local was = self.PinFollow ~= false
    self.PinFollow = on ~= false
    local st = self.PinState
    if st then
        st.Follow = self.PinFollow
        if self.PinFollow then st.Snapped = false end
        local spot = self.PinFollow and not was and self:_AttachSpot()
        if spot and st.World then
            local from = st.World
            st.Yaw, st.Pitch = 0, 0
            self:_StorePinned(FaceCamera(spot))
            local dist = (spot - from.Position).Magnitude
            st.Fly = { From = from, T = 0, Dt = 0, Dur = math.clamp(0.35 + dist * 0.03, 0.4, 1.1), Arc = math.min(dist * 0.12, 2.5) }
        elseif st.World then
            self:_StorePinned(st.World)
        end
    end
    if self.PinBar then self:_UnpinButton() end
    SafeCall(self.OnPinFollow, self.PinFollow)
end

function Window:SetScale(v, instant)
    v = math.clamp(tonumber(v) or 1, 0.5, self.PinState and 50 or 1.6)
    self.UserScale = v
    self.ViewScale = self.AutoScale * v
    self:ClosePopups()
    if self.HotkeysOpen then self:ToggleHotkeys() end
    if self.PinState and self.P3 then

        self.PinUnit = (self.PinUnit or 0.02) * v / (self.PinUser or v)
        self.PinUser = v
        local cu = self.CanvasUnits
        self.P3.Part.Size = Vector3.new(cu.X * self.PinUnit, cu.Y * self.PinUnit, self.P3.Part.Size.Z)
        self.P3.Gui.PixelsPerStud = self.RES / self.PinUnit
        self.P3.BodySig = nil
    else
        self.BaseScale = self.ViewScale
        if instant or self.Animating then self.Scale.Scale = self.BaseScale
        else Tween(self.Scale, 0.25, { Scale = self.BaseScale }) end

        local cam = workspace.CurrentCamera
        if cam and not instant then
            local vp = cam.ViewportSize
            local half = Vector2.new(self.W, self.H) * self.BaseScale / 2
            local p = self.Holder.Position
            local cx = math.clamp(p.X.Scale * vp.X + p.X.Offset, math.min(half.X, vp.X / 2), math.max(vp.X - half.X, vp.X / 2))
            local cy = math.clamp(p.Y.Scale * vp.Y + p.Y.Offset, math.min(half.Y, vp.Y / 2), math.max(vp.Y - half.Y, vp.Y / 2))
            self.Holder.Position = UDim2.new(0, cx, 0, cy)
        end
    end
    SafeCall(self.OnScale, v)
end

function Window:GetScale() return self.UserScale end

function Window:_ScreenPerUnit()
    if self.PinState and self.P3 then
        local cam = workspace.CurrentCamera
        local d = math.max((self.P3.Part.CFrame.Position - cam.CFrame.Position):Dot(cam.CFrame.LookVector), 0.5)
        local spp = 2 * d * math.tan(math.rad(cam.FieldOfView) / 2) / cam.ViewportSize.Y
        return math.max((self.PinUnit or 0.0175) / spp, 0.2)
    end
    return math.max(self.BaseScale, 0.2)
end

function Window:SetSize(w, h, keepTopLeft)
    local maxW, maxH = L.MaxW, L.MaxH
    local cam = workspace.CurrentCamera
    if self.PinState then
        maxW, maxH = 20000, 20000
    elseif cam then

        local vp = cam.ViewportSize
        maxW = math.max(L.MinW, math.min(maxW, (vp.X - 160) / self.BaseScale))
        maxH = math.max(L.MinH, math.min(maxH, (vp.Y - 60) / self.BaseScale))
    end
    w = math.clamp(math.floor((tonumber(w) or self.W) + 0.5), L.MinW, maxW)
    h = math.clamp(math.floor((tonumber(h) or self.H) + 0.5), L.MinH, maxH)
    local dw, dh = w - self.W, h - self.H
    if dw == 0 and dh == 0 then return end
    self.W, self.H = w, h
    self:ClosePopups()
    self.Holder.Size = UDim2.fromOffset(w, h)
    self.Root.Size = UDim2.fromOffset(w + L.Pad * 2, h + L.Pad * 2)
    self.Win.Size = UDim2.fromOffset(w, h)
    self.ShadowImg.Size = UDim2.fromOffset(w + 44, h + 44)
    self:_Apply(self.Zones, 0)
    if self.CurrentTab then self.CurrentTab:_Stack() end
    if self.PinState and self.P3 then

        local unit = self.PinUnit or 0.0175
        self.CanvasUnits = Vector2.new(w + L.Pad * 2 + 80, h + L.Pad * 2 + 80)
        local cu = self.CanvasUnits
        self.P3.Part.Size = Vector3.new(cu.X * unit, cu.Y * unit, self.P3.Part.Size.Z)
        self:_PanelRes()
        if keepTopLeft and self.PinState.World then

            self:_StorePinned(self.PinState.World * CFrame.new(-dw * unit / 2, -dh * unit / 2, 0))
            self.PinState.Shown = nil
        end
    elseif keepTopLeft then
        local p, s = self.Holder.Position, self.BaseScale
        self.Holder.Position = UDim2.new(p.X.Scale, p.X.Offset + dw * s / 2, p.Y.Scale, p.Y.Offset + dh * s / 2)
    end
    SafeCall(self.OnSize, w, h)
end

function Window:GetSize() return self.W, self.H end

function Window:_PanelRes()
    if not self.P3 then return end
    local cu = self.CanvasUnits
    local res = math.clamp(3000 / math.max(cu.X, cu.Y), 0.6, 3)
    self.RES = res
    self.BaseScale = res
    self.Scale.Scale = res
    self.P3.Gui.PixelsPerStud = res / (self.PinUnit or 0.0175)
    self.P3.BodySig = nil
end

function Window:_ScaleGrip()

    local g = Btn(self.Win, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 30 })
    local dots = {}
    for row = 0, 2 do
        for col = 0, 2 - row do
            local d = New("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4 - col * 4, 1, -4 - row * 4), Size = UDim2.fromOffset(2, 2),
                BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.72, ZIndex = 31, Parent = g })
            Corner(d)
            table.insert(dots, d)
        end
    end
    local hot = false
    local function paint(t)
        for _, d in ipairs(dots) do
            local c = hot and Mid() or (Dark() and rgb(255, 255, 255) or rgb(0, 0, 0))
            if t then Tween(d, t, { BackgroundColor3 = c, BackgroundTransparency = hot and 0 or 0.72 })
            else d.BackgroundColor3, d.BackgroundTransparency = c, hot and 0 or 0.72 end
        end
    end
    OnTheme(function() paint() end, g)
    g.MouseEnter:Connect(function() hot = true; paint(0.15) end)
    g.MouseLeave:Connect(function() hot = false; paint(0.2) end)

    local down, start, s0
    g.InputBegan:Connect(function(i)
        if IsClick(i) then
            down, start = true, RawV2(i)
            self.Resizing = true
            s0 = { W = self.W, H = self.H, User = self.UserScale, PPU = self:_ScreenPerUnit() }
            if self.PinState and self.PinState.World then
                local u = self.PinUnit or 0.0175
                s0.TL = self.PinState.World * CFrame.new(self.W * u / 2, self.H * u / 2, 0)
                s0.Unit = u
            else
                local p, sc = self.Holder.Position, self.BaseScale
                local cam = workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
                local cx, cy = p.X.Scale * vp.X + p.X.Offset, p.Y.Scale * vp.Y + p.Y.Offset
                s0.TL = Vector2.new(cx - self.W * sc / 2, cy - self.H * sc / 2)
            end
            self:ClosePopups()
        end
    end)
    local function resize(d)

        local vw, vh = s0.W * s0.PPU + d.X, s0.H * s0.PPU + d.Y
        local rx, ry = math.max(vw / (s0.W * s0.PPU), 0.05), math.max(vh / (s0.H * s0.PPU), 0.05)
        local k = math.min(rx, ry)
        self:SetScale(s0.User * k, true)
        local kz = self.UserScale / s0.User
        self:SetSize(s0.W * rx / kz, s0.H * ry / kz)

        if self.PinState and s0.Unit then
            local u = self.PinUnit or s0.Unit
            self:_StorePinned(s0.TL * CFrame.new(-self.W * u / 2, -self.H * u / 2, 0))
            self.PinState.Shown = nil
        elseif not self.PinState then
            local sc = self.BaseScale
            self.Holder.Position = UDim2.new(0, s0.TL.X + self.W * sc / 2, 0, s0.TL.Y + self.H * sc / 2)
        end
    end
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i)
        if down and IsMove(i) then
            self._ResizePF = self._ResizePF or Decorate.PerFrame(function(dd) resize(dd) end)
            self._ResizePF(RawV2(i) - start)
        end
    end))
    table.insert(self.Connections, UserInputService.InputEnded:Connect(function(i) if down and IsClick(i) then down = false; self.Resizing = false end end))
    self.Grip = g
end

function Window:_Setup3D()
    self.RES = 2
    self.Depth, self.PinDepth = 0.6, 9
    local cu = Vector2.new(self.W + L.Pad * 2 + 80, self.H + L.Pad * 2 + 80)
    self.CanvasUnits = cu
    local part = Instance.new("Part")
    part.Name = "MantisPanel"

    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, true, false, false
    part.Transparency, part.Size = 1, Vector3.new(1, 1, 0.002)
    part.Parent = workspace
    local sg = Instance.new("SurfaceGui")
    sg.Name = "Mantis3D"
    sg.Face = Enum.NormalId.Front
    sg.Adornee = part
    sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    sg.PixelsPerStud = 50
    sg.LightInfluence = 0

    sg.AlwaysOnTop = false
    sg.MaxDistance = 100000
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.ResetOnSpawn = false

    local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pcall(function() sg.Parent = pg or part end) or not sg.Parent then sg.Parent = part end
    self.P3 = { Part = part, Gui = sg }

    local c = self.Win.AbsolutePosition + self.Win.AbsoluteSize / 2 + Inset()
    self.ScreenPos = c
    self.Holder.Parent = sg
    self.Holder.Position = UDim2.fromScale(0.5, 0.5)
    self.Overlay.Parent = sg
    self.FX.Parent = sg
    self.Yaw, self.Pitch = 0, 0
    Space3D = self.P3
end

function Window:_Place3D(depth)
    local cam = workspace.CurrentCamera
    local p3 = self.P3
    if not cam or not p3 then return end
    local vp, cf = cam.ViewportSize, cam.CFrame
    if vp.Y <= 0 then return end
    local sp = self.ScreenPos
    local ray = cam:ViewportPointToRay(sp.X, sp.Y)
    local along = ray.Direction:Dot(cf.LookVector)
    if along <= 0.01 then return end
    local pos = ray.Origin + ray.Direction * (depth / along)
    local spp = 2 * depth * math.tan(math.rad(cam.FieldOfView) / 2) / vp.Y
    local unit = self.ViewScale * spp
    local cu = self.CanvasUnits
    local size = Vector3.new(cu.X * unit, cu.Y * unit, 0.002)
    if (p3.Part.Size - size).Magnitude > 1e-5 then p3.Part.Size = size end
    local pps = self.RES / unit
    if math.abs(p3.Gui.PixelsPerStud - pps) > 1e-4 then p3.Gui.PixelsPerStud = pps end
    p3.Part.CFrame = CFrame.lookAt(pos, pos - cf.LookVector, cf.UpVector) * CFrame.Angles(math.rad(self.Pitch or 0), math.rad(self.Yaw or 0), 0)
    self:_Body3D(unit)
end

@native function Window:_Body3D(unit)
    local p3 = self.P3
    local cs = p3.Gui.AbsoluteSize
    if cs.X <= 0 then return end

    local wa, wb = tostring(self.Win.AbsolutePosition) .. tostring(self.Win.AbsoluteSize), self.Win.BackgroundTransparency
    local sig = tostring(p3.Part.CFrame) .. "|" .. tostring(p3.Part.Size) .. "|" .. tostring(wa) .. "|" .. wb .. "|" .. Theme.Opacity .. "|" .. tostring(self.Holder.Visible)
    for _, blk in pairs(self.Blocks or {}) do sig = sig .. "|" .. tostring(blk.Panel.AbsolutePosition) .. tostring(blk.Panel.AbsoluteSize) .. blk.Panel.BackgroundTransparency end
    if sig == p3.BodySig then return end
    p3.BodySig = sig
    local rects = {}
    local function add(f, key)
        if f and f.Visible and f.AbsoluteSize.X > 0 then
            table.insert(rects, { key, f.AbsolutePosition, f.AbsoluteSize })
        end
    end
    add(self.Win, "Win")
    for name, blk in pairs(self.Blocks or {}) do
        if blk.Panel.BackgroundTransparency < 0.99 and blk.Frame.Visible then add(blk.Panel, name) end
    end
    p3.Slabs = p3.Slabs or {}

    local fade = 1
    if self.Holder.Visible then
        local base = 1 - (1 - P().WinT) * Theme.Opacity
        fade = math.clamp((self.Win.BackgroundTransparency - base) / math.max(1 - base, 0.01), 0, 1)
    end

    local body = Theme.Opacity >= 0.97 and fade or 1
    local size = p3.Part.Size
    local sx, sy = size.X / cs.X, size.Y / cs.Y
    local thick = 5 * unit
    local inset = 1 * self.RES
    local rad = math.max((L.Radius - 1) * self.RES, 1)
    local used = {}
    local moveParts, moveCFs = {}, {}
    local function piece(set, name, shape)
        local q = set[name]
        if not q then
            q = Instance.new("Part")
            q.Name = "MantisBody"
            q.Shape = shape
            q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
            q.Material = Enum.Material.SmoothPlastic
            q.Color = rgb(12, 11, 13)
            q.Parent = p3.Part
            set[name] = q
        end
        Assign(q, "Transparency", body)
        return q
    end
    for _, r in ipairs(rects) do
        local key = r[1]
        local pos, sz = r[2] + Vector2.new(inset, inset), r[3] - Vector2.new(inset * 2, inset * 2)
        local set = p3.Slabs[key]
        if not set then
            set = {}
            p3.Slabs[key] = set
        end
        used[key] = true
        local rr = math.min(rad, sz.X / 2, sz.Y / 2)
        local c = pos + sz / 2

        local base = p3.Part.CFrame * CFrame.new((0.5 - c.X / cs.X) * size.X, (0.5 - c.Y / cs.Y) * size.Y, size.Z / 2 + 0.0005 + thick / 2)
        local w, h, R = sz.X * sx, sz.Y * sy, rr * sx

        local a = piece(set, "A", Enum.PartType.Block)
        Assign(a, "Size", Vector3.new(math.max(w, 0.001), math.max(h - 2 * R, 0.001), thick))
        table.insert(moveParts, a); table.insert(moveCFs, base)
        local b = piece(set, "B", Enum.PartType.Block)
        Assign(b, "Size", Vector3.new(math.max(w - 2 * R, 0.001), math.max(h, 0.001), thick))
        table.insert(moveParts, b); table.insert(moveCFs, base)
        local i = 0
        for _, cx in ipairs({ -1, 1 }) do
            for _, cy in ipairs({ -1, 1 }) do
                i = i + 1
                local cyl = piece(set, "C" .. i, Enum.PartType.Cylinder)
                Assign(cyl, "Size", Vector3.new(thick, math.max(2 * R, 0.001), math.max(2 * R, 0.001)))
                table.insert(moveParts, cyl)
                table.insert(moveCFs, base * CFrame.new(cx * (w / 2 - R), cy * (h / 2 - R), 0) * CFrame.Angles(0, math.rad(90), 0))
            end
        end
        if key == "Win" then

            local plate = p3.BackPlate
            if not plate then
                plate = Instance.new("Part")
                plate.Name = "MantisBackPlate"
                plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.CastShadow = true, false, false, false, false
                plate.Transparency = 1
                plate.Size = Vector3.new(1, 1, 0.001)
                plate.Parent = p3.Part
                p3.BackPlate = plate
                self:_BackCover(plate)
            end
            Assign(plate, "Size", Vector3.new(math.max(w, 0.001), math.max(h, 0.001), 0.001))
            table.insert(moveParts, plate); table.insert(moveCFs, base * CFrame.new(0, 0, thick / 2 + 0.001))
            Assign(p3.Back, "Enabled", fade < 0.99)
            Assign(p3.Back, "PixelsPerStud", self.RES / unit)
        end
    end
    for key, set in pairs(p3.Slabs) do
        if not used[key] then for _, q in pairs(set) do Assign(q, "Transparency", 1) end end
    end

    if #moveParts > 0 then
        local ok = pcall(function() workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged) end)
        if not ok then for k, q in ipairs(moveParts) do q.CFrame = moveCFs[k] end end
    end
end

function Window:_BackCover(slab)
    local g = Instance.new("SurfaceGui")
    g.Name = "MantisBack"
    g.Face = Enum.NormalId.Back
    g.Adornee = slab
    g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    g.LightInfluence = 0
    g.MaxDistance = 100000
    g.ResetOnSpawn = false
    g.Parent = slab
    local bg = New("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(13, 12, 14), ClipsDescendants = true, Parent = g })
    Corner(bg, (L.Radius - 1) * self.RES)
    local glow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(1.1, 1.1), Image = Asset("glow.png"), ImageTransparency = 0.55, Parent = bg })
    local box = New("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.3), Parent = bg })
    New("UIAspectRatioConstraint", { AspectRatio = 3, Parent = box })
    local logo = Icon(box, "logo", 10, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.22, 0.55) })
    New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = logo })
    AGrad(logo, 45)
    Text(box, self.Title, 14, FW.Bold, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 0.32),
        TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(235, 235, 240) })
    local edge = New("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.new(0.3, 0, 0, 3), BorderSizePixel = 0,
        BackgroundColor3 = rgb(255, 255, 255), Parent = bg })
    Corner(edge)
    AGrad(edge, 0)

    OnTheme(function()
        glow.ImageColor3 = Theme.A1
        bg.BackgroundTransparency = 1 - (1 - P().WinT) * Theme.Opacity
        glow.ImageTransparency = 1 - 0.45 * Theme.Opacity
    end, g)
    self.P3.Back = g
end

function Window:SetPinned(on)
    on = on == true
    if on == (self.PinState ~= nil) then return end
    local cam = workspace.CurrentCamera
    if on then
        if not cam then return end
        self:ClosePopups()
        if self.HotkeysOpen then self:ToggleHotkeys() end
        self.SavedPos = self.Holder.Position

        self.FlatSaved = { User = self.UserScale, W = self.W, H = self.H }
        self.SwayX, self.SwayY, self.Tilt = 0, 0, 0
        self.Root.Position = UDim2.fromOffset(-L.Pad, -L.Pad)
        local ok, err = pcall(function() self:_Setup3D() end)
        if not ok then
            warn("[Mantis] pin failed: " .. tostring(err))
            self:_Teardown3D()
            return
        end
        self.Mode3D = true
        self.BaseScale = self.RES
        self.Scale.Scale = self.RES
        Mantis._Pinned3D = true
        RunHooks(true)

        local ch = LocalPlayer and LocalPlayer.Character
        local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
        local pos
        if hrp then

            local d0 = math.max((hrp.Position - cam.CFrame.Position):Dot(cam.CFrame.LookVector), 2)
            local unit0 = self.ViewScale * 2 * d0 * math.tan(math.rad(cam.FieldOfView) / 2) / cam.ViewportSize.Y
            pos = self:_AttachSpot(unit0)
        else
            pos = cam.CFrame.Position + cam.CFrame.LookVector * self.PinDepth
        end
        local depth = (pos - cam.CFrame.Position):Dot(cam.CFrame.LookVector)
        self:_Place3D(math.max(depth, 2))
        self.PinUnit = self.P3.Part.Size.X / self.CanvasUnits.X
        self.PinUser = self.UserScale
        self:_PanelRes()
        self.PinState = { ThreeD = true, Follow = self.PinFollow ~= false, Yaw = 0, Pitch = 0 }
        self:_StorePinned(FaceCamera(pos))
        self.P3.Part.CFrame = self.PinState.World
        self:_Body3D(self.PinUnit)
    else
        self.PinState = nil
        self.PinGrab = nil
        self:_Teardown3D()

        local fs = self.FlatSaved or { User = math.clamp(self.UserScale, 0.5, 1.6), W = self.W, H = self.H }
        self.FlatSaved = nil
        self.UserScale = math.clamp(fs.User, 0.5, 1.6)
        self.ViewScale = self.AutoScale * self.UserScale
        self.BaseScale = self.ViewScale
        self.Scale.Scale = self.ViewScale
        self.PinUser = nil
        local w0, h0 = self.W, self.H
        self:SetSize(fs.W, fs.H)
        if self.W == w0 and self.H == h0 then

            self:_Apply(self.Zones, 0)
            if self.CurrentTab then self.CurrentTab:_Stack() end
        end

        local vp = cam and cam.ViewportSize
        if vp then
            local half = Vector2.new(self.W, self.H) * self.BaseScale / 2
            local p = self.Holder.Position
            local cx = math.clamp(p.X.Scale * vp.X + p.X.Offset, math.min(half.X, vp.X / 2), math.max(vp.X - half.X, vp.X / 2))
            local cy = math.clamp(p.Y.Scale * vp.Y + p.Y.Offset, math.min(half.Y, vp.Y / 2), math.max(vp.Y - half.Y, vp.Y / 2))
            self.Holder.Position = UDim2.new(0, cx, 0, cy)
        end
        SafeCall(self.OnScale, self.UserScale)
        SafeCall(self.OnSize, self.W, self.H)
        Mantis._Pinned3D = false
        RunHooks(true)
        self.Scale.Scale = self.BaseScale * 0.9
        Tween(self.Scale, 0.45, { Scale = self.BaseScale }, Enum.EasingStyle.Back)
        self:_Noise(0.22)
    end
    self.Pinned = self.PinState ~= nil
    self:_HeaderIcons()
    self:_UnpinButton()
end

function Window:_Teardown3D()
    self:ClosePopups()
    self.Holder.Parent = self.Gui
    self.Overlay.Parent = self.Gui
    self.FX.Parent = self.Gui
    self.Holder.Position = self.SavedPos or UDim2.fromScale(0.5, 0.5)
    if Space3D == self.P3 then Space3D = nil end
    if self.P3 then pcall(function() self.P3.Gui:Destroy(); self.P3.Part:Destroy() end) end
    self.P3 = nil
    self.Mode3D = false
    self.BaseScale = self.ViewScale
    self.Scale.Scale = self.ViewScale
end

function Window:_UnpinButton()
    if not self.PinBar then
        local bar = New("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 66), Size = UDim2.fromOffset(700, 38),
            BackgroundColor3 = rgb(16, 16, 18), BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, ZIndex = 50, Parent = self.Gui })
        Corner(bar, 10)
        Stroke(bar, 0.85, 1)
        local dot = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(8, 8), BorderSizePixel = 0,
            BackgroundColor3 = rgb(255, 255, 255), ZIndex = 51, Parent = bar })
        Corner(dot)
        AGrad(dot, 0)
        Text(bar, "Pinned  ·  drag = move  ·  Ctrl + drag = tilt", 12, FW.Medium,
            { Position = UDim2.fromOffset(32, 0), Size = UDim2.new(1, -440, 1, 0), TextColor3 = rgb(225, 225, 232), ZIndex = 51, TextTruncate = Enum.TextTruncate.AtEnd })
        local function button(x, w, txt, size)
            local b = Btn(bar, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(w, 26),
                BackgroundTransparency = 0.2, ZIndex = 51 })
            b.BackgroundColor3 = rgb(34, 33, 37)
            Corner(b, 7)
            local st = Stroke(b, 0.85, 1)
            local t = Text(b, txt, size or 12, FW.Medium, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(235, 235, 240), ZIndex = 52 })
            b.MouseEnter:Connect(function() Tween(b, 0.2, { BackgroundTransparency = 0 }); Tween(st, 0.2, { Transparency = 0.55 }) end)
            b.MouseLeave:Connect(function() Tween(b, 0.25, { BackgroundTransparency = 0.2 }); Tween(st, 0.25, { Transparency = 0.85 }) end)
            return b, t
        end

        local function holdToMove(b, dir)
            local held, conn = false, nil
            local function stop()
                held = false
                if conn then conn:Disconnect(); conn = nil end
            end
            b.InputBegan:Connect(function(i)
                if not IsClick(i) then return end
                held = true
                self:PushPinned(dir * 0.6)
                local t0 = os.clock()
                conn = RunService.RenderStepped:Connect(function(dt)
                    if not held or not self.PinState then stop() return end
                    if os.clock() - t0 > 0.25 then self:PushPinned(dir * dt * 6) end
                end)
            end)
            b.InputEnded:Connect(function(i) if IsClick(i) then stop() end end)
            b.MouseLeave:Connect(stop)
        end
        Text(bar, "Distance", 11, FW.Medium, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -352, 0.5, 0), Size = UDim2.fromOffset(54, 26),
            TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = rgb(160, 158, 165), ZIndex = 51 })
        local closer = button(-318, 28, "−", 16)
        local further = button(-286, 28, "+", 16)
        holdToMove(closer, -1)
        holdToMove(further, 1)
        local snap, snapT = button(-212, 68, "")
        snap.MouseButton1Click:Connect(function() self:SetSnap(not self.Snap) end)
        local follow, followT = button(-96, 112, "")
        local unpin = button(-8, 82, "Unpin")
        unpin.MouseButton1Click:Connect(function() self:SetPinned(false) end)
        follow.MouseButton1Click:Connect(function() self:SetPinFollow(not self.PinFollow) end)
        self.PinBar = { Frame = bar, FollowText = followT, SnapText = snapT }
    end
    self.PinBar.FollowText.Text = self.PinFollow ~= false and "Attached to you" or "Free in world"
    self.PinBar.SnapText.Text = self.Snap and "Snap: on" or "Snap: off"

    self.PinBar.Frame.Visible = self.Pinned and self.Visible and self.ShowPinBar ~= false
end

function Window:SetPinBar(on)
    self.ShowPinBar = on ~= false
    if self.PinBar then self:_UnpinButton() end
    SafeCall(self.OnPinBar, self.ShowPinBar)
end

function Window:PushPinned(studs)
    local st, cam = self.PinState, workspace.CurrentCamera
    if not st or not cam or not st.World then return end
    st.Fly = nil
    local cp = cam.CFrame.Position
    local pos = st.World.Position
    local dir = pos - cp
    local dist = dir.Magnitude
    if dist < 1e-3 then return end
    local nd = math.clamp(dist + studs, 3, 45)
    local np = cp + dir.Unit * nd
    self:_StorePinned(st.World + (np - pos))
end

@native function Window:_Step(dt)
    if self.PinState then self:_StepPinned3D(dt) return end

    if self.Root.Rotation ~= 0 then self.Root.Rotation = 0 end
    local want = UDim2.fromOffset(-L.Pad, -L.Pad)
    if self.Root.Position ~= want then self.Root.Position = want end
    if self.DragLabel and self.DragLabel.Visible then self:_DragLabelFollow() end
end

function Window:_Particle()
    for _, p in ipairs(self.Pool) do if not p.Busy then p.Busy = true; return p end end
    if #self.Pool >= 1400 then return nil end
    local f = New("Frame", { BorderSizePixel = 0, Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 2, Parent = self.FX })
    local p = { F = f, Busy = true }
    table.insert(self.Pool, p)
    return p
end
local function Release(p) p.Busy = false; p.F.BackgroundTransparency = 1 end

function Window:_Burst(rects, mode)
    if self.PinState and not self.Mode3D then return end
    local fxo = self.FX.AbsolutePosition
    local s = self.Scale.Scale
    for _, r in ipairs(rects) do
        for _ = 1, r.n do
            local p = self:_Particle()
            if not p then return end
            local f = p.F
            local x, y = r.pos.X + math.random() * r.size.X - fxo.X, r.pos.Y + math.random() * r.size.Y - fxo.Y
            local sz = (math.random() < 0.25 and 1.8 or 1.1) * s
            f.Size = UDim2.fromOffset(sz, sz)
            local c = r.color
            if math.random() < 0.35 then c = c:Lerp(rgb(255, 255, 255), 0.6) end
            f.BackgroundColor3 = c
            local life = 0.28 + math.random() * 0.32
            if mode == "out" then
                f.Position = UDim2.fromOffset(x, y)
                f.BackgroundTransparency = math.random() * 0.25
                Tween(f, life, { Position = UDim2.fromOffset(x + (6 + math.random() * 26) * s, y + (-10 + math.random() * 14) * s), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
            else
                f.Position = UDim2.fromOffset(x - (6 + math.random() * 20) * s, y + (-6 + math.random() * 12) * s)
                f.BackgroundTransparency = 0.6
                Tween(f, life * 0.8, { Position = UDim2.fromOffset(x, y), BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
            end
            task.delay(life + 0.05, function() Release(p) end)
        end
    end
end

function Window:_TabRects(tab)
    local out = {}
    if not tab then return out end
    local vp, vs = self.Scroll.AbsolutePosition, self.Scroll.AbsoluteSize
    local text, sub, acc = P().Text, P().Sub, Mid()
    local function add(o, color, density, cap)
        if not o or not o.Parent then return end
        local p, s = o.AbsolutePosition, o.AbsoluteSize
        if p.Y + s.Y < vp.Y or p.Y > vp.Y + vs.Y or s.X < 1 then return end
        table.insert(out, { pos = p, size = s, color = color, n = math.clamp(math.floor(s.X * s.Y / density), 3, cap or 18) })
    end
    for _, sec in ipairs(tab.Sections) do
        add(sec.TitleLabel, sub, 12, 20)
        for _, r in ipairs(sec.Rows) do
            for _, part in ipairs(r.FX or {}) do add(part[1], part[2] == "accent" and acc or (part[2] == "sub" and sub or text), part[3] or 38, part[4]) end
        end
    end
    return out
end

function Window:_Noise(duration)
    if self.PinState and not self.Mode3D then return end
    local ap, as = self.Win.AbsolutePosition, self.Win.AbsoluteSize
    local fxo = self.FX.AbsolutePosition
    local s = self.Scale.Scale
    local parts = {}
    for _ = 1, 360 do local p = self:_Particle(); if p then table.insert(parts, p) end end
    local acc = Mid()

    for _, p in ipairs(parts) do
        local g = math.random()
        local sz = (g > 0.8 and 2.4 or 1.6) * s
        p.F.BackgroundColor3 = g < 0.2 and acc or Color3.new(g, g, g)
        p.F.Size = UDim2.fromOffset(sz, sz)
        p.Base = 0.05 + math.random() * 0.45
    end
    local ox, oy = ap.X - fxo.X, ap.Y - fxo.Y
    local t0 = os.clock()
    local conn
    @native local function tick()
        local k = (os.clock() - t0) / duration
        for i = 1, #parts do
            local p = parts[i]
            local f = p.F
            f.Position = UDim2.fromOffset(ox + math.random() * as.X, oy + math.random() * as.Y)
            f.BackgroundTransparency = math.clamp(p.Base + k * 0.55, 0, 1)
        end
        if k >= 1 then conn:Disconnect(); for _, p in ipairs(parts) do Release(p) end end
    end
    conn = RunService.RenderStepped:Connect(tick)
end

function Window:Page(o)
    o = o or {}
    local p = setmetatable({ Window = self, Title = o.Title or "Page", IconName = o.Icon or "aimbot", Tabs = {} }, Page)
    table.insert(self.Pages, p)
    local nav = self.Nav.Frame
    local it = Btn(nav, { Name = "Item_" .. p.Title, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(38, 36), ZIndex = 7 })
    p.Item = it
    p.ItemIcon = Icon(it, p.IconName, 11, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -6), ZIndex = 8 })
    p.ItemLabel = Text(it, p.Title, 7, FW.Medium, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8), Size = UDim2.fromOffset(46, 10),
        TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
    OnTheme(function(i)
        local on = self.Current == p
        Set(p.ItemIcon, i, 0.25, { ImageColor3 = on and Mid() or P().Sub })
        Set(p.ItemLabel, i, 0.25, { TextColor3 = on and P().Text or P().Sub })
    end, it)
    it.MouseButton1Click:Connect(function() if not self.JustDragged then self:SelectPage(p) end end)
    self:_BlockDrag("Nav", it)
    it.MouseEnter:Connect(function()
        if self.Current ~= p then Tween(p.ItemIcon, 0.2, { ImageColor3 = P().Text }); Tween(p.ItemLabel, 0.2, { TextColor3 = P().Text }) end
        Tween(p.ItemIcon, 0.25, { Size = UDim2.fromOffset(12.5, 12.5) }, Enum.EasingStyle.Back)
    end)
    it.MouseLeave:Connect(function()
        if self.Current ~= p then Tween(p.ItemIcon, 0.2, { ImageColor3 = P().Sub }); Tween(p.ItemLabel, 0.2, { TextColor3 = P().Sub }) end
        Tween(p.ItemIcon, 0.25, { Size = UDim2.fromOffset(11, 11) })
    end)
    p.TabGroup = New("Frame", { Name = "Tabs_" .. p.Title, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 6, Parent = self.TabsBlk.Frame })
    self:_Reflow(true)
    if not self.Current then self:SelectPage(p, true) end
    return p
end

function Window:SelectPage(p, instant)
    if type(p) == "number" then p = self.Pages[p] end
    if not p or self.Current == p then return end
    self:ClosePopups()
    local old = self.Current
    local oldTab = old and old.CurrentTab
    local rects = (not instant and oldTab) and self:_TabRects(oldTab) or nil
    self.Current = p
    if old then
        old.TabGroup.Visible = false
        Tween(old.ItemIcon, 0.25, { ImageColor3 = P().Sub }); Tween(old.ItemLabel, 0.25, { TextColor3 = P().Sub })
        if oldTab then oldTab.Root.Visible = false end
    end
    Tween(p.ItemIcon, 0.25, { ImageColor3 = Mid() }); Tween(p.ItemLabel, 0.25, { TextColor3 = P().Text })
    p.TabGroup.Visible = true
    for i, tb in ipairs(p.Tabs) do
        if not instant then
            tb.Label.TextTransparency = 1
            Tween(tb.Label, 0.3, { TextTransparency = 0 }, nil, nil, 0.05 * i)
        end
    end

    local nb = self.Nav
    if p.NavPos then
        local ul = UDim2.new(0, p.NavPos.X.Offset, 0, p.NavPos.Y.Offset + 15)
        if instant then nb.HL.Position, nb.HL.Size, nb.UL.Position = p.NavPos, p.NavSize, ul
        else
            Tween(nb.HL, 0.45, { Position = p.NavPos, Size = p.NavSize }, Enum.EasingStyle.Back)
            Tween(nb.UL, 0.45, { Position = ul }, Enum.EasingStyle.Back)
            nb.UL.Size = UDim2.fromOffset(4, 2); Tween(nb.UL, 0.5, { Size = UDim2.fromOffset(14, 2) }, nil, nil, 0.1)
        end
    end
    local ts = self.TabsSize or { L.W, L.TabsH }
    self:_LayoutTabs(ts[1], ts[2], IsVertical("Tabs", self.Zones.Tabs), 0)
    if rects then self:_Burst(rects, "out") end
    if p.CurrentTab then p.CurrentTab:_Show(instant) end
end

function Page:Tab(o)
    if type(o) == "string" then o = { Title = o } end
    o = o or {}
    local w = self.Window
    local t = setmetatable({ Window = w, Page = self, Title = o.Title or "Tab", Short = o.Short or o.Title or "Tab", Sections = {}, Cols = {} }, Tab)
    table.insert(self.Tabs, t)
    t.Index = #self.Tabs
    local b = Btn(self.TabGroup, { Name = "Tab_" .. t.Title, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(L.TabW, L.TabH), ZIndex = 7 })
    t.Button = b
    t.Label = Text(b, t.Title, 8, FW.Medium, { Size = UDim2.new(1, 0, 1, -2), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 8 })
    OnTheme(function(i) Set(t.Label, i, 0.25, { TextColor3 = self.CurrentTab == t and P().Text or P().Sub }) end, b)
    b.MouseButton1Click:Connect(function() if not w.JustDragged then self:SelectTab(t) end end)
    w:_BlockDrag("Tabs", b)
    b.MouseEnter:Connect(function() if self.CurrentTab ~= t then Tween(t.Label, 0.2, { TextColor3 = P().Text }) end end)
    b.MouseLeave:Connect(function() if self.CurrentTab ~= t then Tween(t.Label, 0.2, { TextColor3 = P().Sub }) end end)

    t.Root = New("Frame", { Name = "Tab_" .. self.Title .. "_" .. t.Title, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 10), Visible = false, ZIndex = 3, Parent = w.Scroll })
    t.Cols.Left = New("Frame", { Name = "Left", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(0.5, -4 - L.ColGap / 2, 1, 0), ZIndex = 3, Parent = t.Root })
    t.Cols.Right = New("Frame", { Name = "Right", BackgroundTransparency = 1, Position = UDim2.new(0.5, L.ColGap / 2, 0, 0), Size = UDim2.new(0.5, -4 - L.ColGap / 2, 1, 0), ZIndex = 3, Parent = t.Root })
    w:_Reflow(true)
    if not self.CurrentTab then
        self.CurrentTab = t
        t.Label.TextColor3 = P().Text
        if w.Current == self then t:_Show(true) end
    end
    return t
end

function Page:SelectTab(t)
    if type(t) == "number" then t = self.Tabs[t] end
    local old = self.CurrentTab
    if not t or old == t then return end
    local w = self.Window
    w:ClosePopups()
    local rects = (w.Current == self and old) and w:_TabRects(old) or nil
    self.CurrentTab = t
    if old then Tween(old.Label, 0.25, { TextColor3 = P().Sub }); if w.Current == self then old.Root.Visible = false end end
    Tween(t.Label, 0.25, { TextColor3 = P().Text })
    if w.Current == self then
        local b = w.TabsBlk
        if t.BoxPos then
            local half = t.BoxSize.Y.Offset / 2
            Tween(b.Box, 0.45, { Position = t.BoxPos, Size = t.BoxSize }, Enum.EasingStyle.Back)
            Tween(b.UL, 0.45, { Position = UDim2.fromOffset(t.BoxPos.X.Offset, t.BoxPos.Y.Offset + half - 6) }, Enum.EasingStyle.Back)
        end
        if rects then w:_Burst(rects, "out") end
        t:_Show()
    end
end

function Tab:_Show(instant)
    local w = self.Window
    w.CurrentTab = self
    local r = self.Root
    self:_Stack()
    w.Scroll.CanvasPosition = Vector2.new(0, 0)
    r.Visible = true
    if instant then return end

    for i, sec in ipairs(self.Sections) do
        local f = sec.Frame
        f.Visible = false
        local y = f.Position.Y.Offset
        task.delay(0.04 + 0.035 * i, function()
            if w.CurrentTab ~= self then f.Visible = true return end
            f.Position = UDim2.fromOffset(-8, y)
            f.Visible = true
            Tween(f, 0.35, { Position = UDim2.fromOffset(0, y) })
        end)
    end
    task.delay(0.03, function() if w.CurrentTab == self then w:_Burst(w:_TabRects(self), "in") end end)
end

function Tab:_Stack()
    local maxY = 0
    for _, side in ipairs({ "Left", "Right" }) do
        local y = 0
        for _, s in ipairs(self.Sections) do
            if s.Side == side then
                s.Frame.Position = UDim2.fromOffset(0, y)
                s.Frame.Size = UDim2.new(1, 0, 0, s.H)
                y = y + s.H + L.SecGap
            end
        end
        maxY = math.max(maxY, y)
    end
    self.Root.Size = UDim2.new(1, 0, 0, maxY + 6)
    local w = self.Window
    if w.CurrentTab == self then
        w.CanvasH = maxY
        w.Scroll.CanvasSize = UDim2.fromOffset(0, (maxY + 6) * 1)
        w:_ScrollBar()
    end
end

function Tab:Section(o)
    if type(o) == "string" then o = { Title = o } end
    o = o or {}
    local side = o.Side
    if side ~= "Left" and side ~= "Right" then
        local l, r = 0, 0
        for _, s in ipairs(self.Sections) do if s.Side == "Left" then l = l + s.H else r = r + s.H end end
        side = l <= r and "Left" or "Right"
    end
    local w = self.Window
    local s = setmetatable({ Window = w, Tab = self, Title = o.Title or "Section", Side = side, Rows = {}, Top = 24, Bottom = 10 }, Section)
    s.Y = s.Top
    s.H = s.Top + s.Bottom
    local f = New("Frame", { Name = "Section_" .. s.Title, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, s.H), ZIndex = 3, Parent = self.Cols[side] })
    Corner(f, 6)
    local st = Stroke(f, 0.95, 1)
    s.Frame = f
    s.TitleLabel = Text(f, s.Title, 8, FW.SemiBold, { Position = UDim2.fromOffset(7, 3), Size = UDim2.fromOffset(Measure(s.Title, 8, FW.SemiBold).X + 4, 16), ZIndex = 4 })
    OnTheme(function(i)
        local p = P()
        Set(f, i, 0.3, { BackgroundColor3 = p.Section, BackgroundTransparency = p.SectionT })
        Set(st, i, 0.3, { Color = p.Edge, Transparency = p.SectionEdgeT })
        s.TitleLabel.TextColor3 = p.Text
    end, f)
    table.insert(self.Sections, s)
    self:_Stack()
    return s
end

local RowH = { Toggle = 27, Slider = 36, Dropdown = 44, Button = 30, Label = 20, Color = 27 }
local RowHC = { Toggle = 21, Slider = 30, Dropdown = 38, Button = 26, Label = 18, Color = 21 }

function Section:_Row(kind)
    local h = (self.Compact and RowHC or RowH)[kind]
    local f = New("Frame", { Name = kind, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, self.Y), Size = UDim2.new(1, 0, 0, h), ZIndex = 4, Parent = self.Body or self.Frame })
    local r = { Frame = f, H = h, Kind = kind, Section = self, FX = {} }
    self.Y = self.Y + h
    self.H = self.Y + self.Bottom
    table.insert(self.Rows, r)
    if self.Tab then self.Tab:_Stack() end
    if self.OnGrow then self.OnGrow(self.H) end
    return r
end
local function Register(el, flag, v) if flag then Mantis.Flags[flag] = v; Mantis.Options[flag] = el end end

local Hovered = {}
local function WatchHover(btn, onLeave)
    btn.MouseEnter:Connect(function() Hovered[btn] = onLeave end)
    btn.MouseLeave:Connect(function() Hovered[btn] = nil end)
end
RunService.RenderStepped:Connect(function()
    if next(Hovered) == nil then return end
    local ok, m = pcall(function() return UserInputService:GetMouseLocation() end)
    if not ok then return end
    local pos = ToSurface(m)
    for b, leave in pairs(Hovered) do
        local inside = false
        if b.Parent and b.Visible then
            local ap, as = b.AbsolutePosition, b.AbsoluteSize
            inside = pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y
            local w = Mantis._Window
            if inside and w and not w.Visible then inside = false end
        end
        if not inside then Hovered[b] = nil; pcall(leave) end
    end
end)

local function Check(parent, x, cy, size)
    local glow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x + size / 2, 0, cy), Size = UDim2.fromOffset(size * 2.6, size * 2.6),
        Image = Asset("glow.png"), ImageTransparency = 1, ZIndex = 4, Visible = false, Parent = parent })
    local box = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, x, 0, cy), Size = UDim2.fromOffset(size, size), BackgroundColor3 = rgb(255, 255, 255),
        BorderSizePixel = 0, ZIndex = 5, Parent = parent })
    Corner(box, 2)
    local g = AGrad(box, 45)
    local bs = Stroke(box, 0.9, 1)
    local tick = Icon(box, "check", size - 3, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = rgb(255, 255, 255), ZIndex = 6 })
    local sc = New("UIScale", { Parent = box })
    local c = { Box = box, Glow = glow, Tick = tick, Scale = sc, Grad = g }
    function c.Style(on, instant)
        local p = P()
        g.Enabled = on
        Set(box, instant, 0.2, { BackgroundColor3 = on and rgb(255, 255, 255) or p.Box, BackgroundTransparency = on and 0 or p.BoxT })
        Set(bs, instant, 0.2, { Transparency = on and 1 or (Dark() and 0.97 or 0.88), Color = Dark() and rgb(255, 255, 255) or rgb(0, 0, 0) })
        Set(tick, instant, 0.2, { ImageTransparency = on and 0 or 1 })
        glow.ImageColor3 = Theme.A1:Lerp(Theme.A2, 0.3)
        Set(glow, instant, 0.25, { ImageTransparency = on and (Dark() and 0.55 or 0.75) or 1 })
    end
    function c.Pop()
        sc.Scale = 0.75
        Tween(sc, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
    end
    return c
end

function Section:Toggle(o)
    o = o or {}
    local r = self:_Row("Toggle")
    local w = self.Window
    r.Title, r.Value = o.Title or "Toggle", o.Default == true
    r.Indicator, r.Icon = o.Indicator, o.Icon
    local cy = r.H / 2
    local size = self.Compact and 10 or 11
    local ck = Check(r.Frame, 7, cy, size)
    r.Label = Text(r.Frame, r.Title, 8, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7 + size + 9, 0, cy),
        Size = UDim2.fromOffset(Measure(r.Title, 8).X + 4, 14), ZIndex = 5 })
    r.FX = { { r.Label, "text", 9, 34 }, { ck.Box, "accent", 4, 12 } }
    local hover = false
    local function style(instant)
        local p = P()
        ck.Style(r.Value, instant)
        Set(r.Label, instant, 0.2, { TextColor3 = hover and Theme.A1:Lerp(Theme.A2, 0.4) or (r.Value and p.Text or p.Dim) })
        r.FX[2][2] = r.Value and "accent" or "sub"
    end
    OnTheme(function(i) style(i) end, r.Frame)
    local hit = Btn(r.Frame, { Size = UDim2.new(1, o.Inline and -22 or 0, 1, 0), ZIndex = 7 })
    hit.MouseEnter:Connect(function() hover = true; style(false) end)
    hit.MouseLeave:Connect(function() hover = false; style(false) end)
    WatchHover(hit, function() if hover then hover = false; style(false) end end)
    function r:Set(v, silent)
        r.Value = v == true
        style(false)
        ck.Pop()
        if o.Flag then Mantis.Flags[o.Flag] = r.Value end
        if not silent then SafeCall(o.Callback, r.Value) end
    end
    function r:Get() return r.Value end
    hit.MouseButton1Click:Connect(function() r:Set(not r.Value) end)

    if o.Inline then
        local gb = Btn(r.Frame, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0, cy), Size = UDim2.fromOffset(13, 13), ZIndex = 7 })
        local gi = Icon(gb, "gear", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7 })
        OnTheme(function() gi.ImageColor3 = P().Sub end, gi)
        gb.MouseEnter:Connect(function() Tween(gi, 0.3, { ImageColor3 = Mid(), Rotation = 45 }) end)
        gb.MouseLeave:Connect(function() Tween(gi, 0.3, { ImageColor3 = P().Sub, Rotation = 0 }) end)
        gb.MouseButton1Click:Connect(function() w:_InlinePopup(r, gb, o.Inline) end)
        r.Gear = gb
    end
    if not self.Compact then table.insert(w.Toggles, r) end
    Register(r, o.Flag, r.Value)
    return r
end

local function DefaultFormat(v, step, suffix, paren)
    local s = step % 1 == 0 and tostring(math.floor(v + 0.5)) or string.format("%." .. math.max(1, #tostring(step) - 2) .. "f", v)
    s = s .. (suffix or "")
    if paren then return "( " .. s .. " )" end
    return s
end

function Section:Slider(o)
    o = o or {}
    local r = self:_Row("Slider")
    local w = self.Window
    local min, max, step = o.Min or 0, o.Max or 100, o.Increment or 1
    r.Title, r.Value = o.Title or "Slider", math.clamp(o.Default or min, min, max)
    local c = self.Compact
    local ly, ty = c and 8 or 10, c and 20 or 24
    r.Label = Text(r.Frame, r.Title, 8, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0, ly), Size = UDim2.fromOffset(Measure(r.Title, 8).X + 4, 14), ZIndex = 5 })
    r.Val = Text(r.Frame, "", 8, FW.Medium, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0, ly), Size = UDim2.fromOffset(80, 14),
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
    local track = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0, ty), Size = UDim2.new(1, -14, 0, 3), BorderSizePixel = 0, ZIndex = 5, Parent = r.Frame })
    Corner(track)
    local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), ZIndex = 6, Parent = track })
    Corner(fill)
    AGrad(fill)
    local glow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.5, 0), Size = UDim2.new(1, 8, 0, 14),
        Image = Asset("glow.png"), ImageTransparency = 0.8, ZIndex = 5, Visible = false, Parent = fill })
    AGrad(glow)
    local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(5.5, 5.5), Rotation = 45, BackgroundColor3 = rgb(255, 255, 255),
        BorderSizePixel = 0, ZIndex = 7, Parent = track })
    r.FX = { { r.Label, "sub", 11, 22 }, { r.Val, "text", 11, 14 }, { fill, "accent", 2, 40 } }
    local active, hover = false, false
    local function style(i)
        local p = P()
        local hl = active or hover
        track.BackgroundColor3, track.BackgroundTransparency = p.Track, p.TrackT
        Set(r.Label, i, 0.2, { TextColor3 = hl and Theme.A1:Lerp(Theme.A2, 0.4) or p.Sub })
        Set(r.Val, i, 0.2, { TextColor3 = hl and Theme.A1:Lerp(Theme.A2, 0.4) or p.Text })
        knob.BackgroundColor3 = Dark() and rgb(255, 255, 255) or rgb(255, 255, 255)
        glow.ImageTransparency = Dark() and 0.78 or 0.88
    end
    OnTheme(style, r.Frame)
    local fmt = function(v)
        if type(o.Format) == "function" then return o.Format(v) end
        if type(o.Format) == "string" then return string.format(o.Format, v) end
        return DefaultFormat(v, step, o.Suffix, o.Paren ~= false)
    end
    function r:Set(v, silent, instant)
        v = math.clamp(Round(v, step), min, max)
        r.Value = v
        local a = max == min and 0 or (v - min) / (max - min)
        if instant then fill.Size = UDim2.fromScale(a, 1); knob.Position = UDim2.fromScale(a, 0.5)
        else Tween(fill, 0.16, { Size = UDim2.fromScale(a, 1) }); Tween(knob, 0.16, { Position = UDim2.fromScale(a, 0.5) }) end
        r.Val.Text = fmt(v)
        if o.Flag then Mantis.Flags[o.Flag] = v end
        if not silent then SafeCall(o.Callback, v) end
    end
    function r:Get() return r.Value end
    local hit = Btn(r.Frame, { Position = UDim2.new(0, 2, 0, ty - 8), Size = UDim2.new(1, -4, 0, 16), ZIndex = 8 })
    local function upd(x) r:Set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)) end
    hit.MouseEnter:Connect(function() hover = true; style(false); Tween(knob, 0.2, { Size = UDim2.fromOffset(7, 7) }) end)
    hit.MouseLeave:Connect(function() hover = false; style(false); if not active then Tween(knob, 0.2, { Size = UDim2.fromOffset(5.5, 5.5) }) end end)
    hit.InputBegan:Connect(function(i) if IsClick(i) then active = true; style(false); Tween(knob, 0.2, { Size = UDim2.fromOffset(8, 8), Rotation = 135 }); upd(V2(i).X) end end)
    table.insert(w.Connections, UserInputService.InputChanged:Connect(function(i) if active and IsMove(i) then upd(V2(i).X) end end))
    table.insert(w.Connections, UserInputService.InputEnded:Connect(function(i)
        if active and IsClick(i) then active = false; style(false); Tween(knob, 0.3, { Size = UDim2.fromOffset(5.5, 5.5), Rotation = 45 }, Enum.EasingStyle.Back) end
    end))
    r:Set(r.Value, true, true)
    Register(r, o.Flag, r.Value)
    return r
end

local function OptText(x) return type(x) == "table" and (x.Text or x[1]) or tostring(x) end

function Section:Dropdown(o)
    o = o or {}
    local r = self:_Row("Dropdown")
    local w = self.Window
    local opts = o.Options or {}
    r.Title, r.Multi = o.Title or "Dropdown", o.Multi
    if r.Multi then r.Value = {}; for _, v in ipairs(o.Default or {}) do r.Value[v] = true end else r.Value = o.Default or (opts[1] and OptText(opts[1])) or "" end
    local c = self.Compact
    local ly, fy, fh = c and 7 or 9, c and 15 or 18, c and 18 or 20
    r.Label = Text(r.Frame, r.Title, 8, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0, ly), Size = UDim2.fromOffset(Measure(r.Title, 8).X + 4, 14), ZIndex = 5 })
    local f = Btn(r.Frame, { Position = UDim2.new(0, 7, 0, fy), Size = UDim2.new(1, -14, 0, fh), BackgroundTransparency = 0, ZIndex = 5 })
    Corner(f, 4)
    local fs = Stroke(f, 1, 1)
    local t = Text(f, "", 8, FW.Medium, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -26, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 })
    local chev = Icon(f, "chevron", 7, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 6 })
    r.Field = f
    r.FX = { { r.Label, "sub", 11, 22 }, { t, "text", 11, 18 } }
    local open = false
    local function style(i)
        local p = P()
        local acc = Theme.A1:Lerp(Theme.A2, 0.4)
        Set(f, i, 0.2, { BackgroundColor3 = p.Field, BackgroundTransparency = p.FieldT })
        Set(fs, i, 0.2, { Color = open and acc or p.Edge, Transparency = open and 0.3 or 1 })
        Set(r.Label, i, 0.2, { TextColor3 = open and acc or p.Sub })
        Set(t, i, 0.2, { TextColor3 = open and acc or p.Text })
        chev.ImageColor3 = open and acc or p.Sub
    end
    OnTheme(style, r.Frame)
    function r:Get()
        if not r.Multi then return r.Value end
        local out = {}
        for _, x in ipairs(opts) do if r.Value[OptText(x)] then out[#out + 1] = OptText(x) end end
        return out
    end
    local function show() t.Text = r.Multi and (#r:Get() > 0 and table.concat(r:Get(), ", ") or "None") or r.Value end
    function r:Set(v, silent)
        if r.Multi then r.Value = {}; for _, x in ipairs(v or {}) do r.Value[x] = true end else r.Value = v end
        show()
        if r.Refresh then r.Refresh() end
        if o.Flag then Mantis.Flags[o.Flag] = r:Get() end
        if not silent then SafeCall(o.Callback, r:Get()) end
    end
    function r:SetOptions(list) opts = list or {}; show() end
    f.MouseEnter:Connect(function() if not open then Tween(fs, 0.2, { Transparency = 0.8, Color = P().Edge }) end end)
    f.MouseLeave:Connect(function() if not open then Tween(fs, 0.2, { Transparency = 1 }) end end)
    f.MouseButton1Click:Connect(function()
        if open then w:_PopTo(r) return end
        open = true
        style(false)
        Tween(chev, 0.3, { Rotation = 180 })
        w:_ListPopup(f, opts, function(name) return (r.Multi and r.Value[name]) or (not r.Multi and r.Value == name) end, function(name)
            if r.Multi then r.Value[name] = not r.Value[name] or nil; r:Set(r:Get()) return false end
            r:Set(name)
            return true
        end, r, function()
            open = false
            r.Refresh = nil
            style(false)
            Tween(chev, 0.3, { Rotation = 0 })
        end)
    end)
    show()
    Register(r, o.Flag, r:Get())
    return r
end

function Section:Button(o)
    o = o or {}
    local r = self:_Row("Button")
    local h = r.H - 8
    local b = Btn(r.Frame, { Position = UDim2.new(0, 7, 0, 4), Size = UDim2.new(1, -14, 0, h), BackgroundTransparency = 0, ZIndex = 5 })
    Corner(b, 4)
    local bs = Stroke(b, 0.9, 1)
    local t = Text(b, o.Title or "Button", 8, FW.Medium, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })
    local flash = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 1, ZIndex = 5, Parent = b })
    Corner(flash, 4)
    AGrad(flash)
    r.FX = { { t, "text", 26, 12 } }
    OnTheme(function(i)
        local p = P()
        Set(b, i, 0.2, { BackgroundColor3 = p.Field, BackgroundTransparency = p.FieldT })
        bs.Color, t.TextColor3 = p.Edge, p.Text
    end, r.Frame)
    b.MouseEnter:Connect(function() Tween(bs, 0.2, { Color = Mid(), Transparency = 0.4 }) end)
    b.MouseLeave:Connect(function() Tween(bs, 0.2, { Color = P().Edge, Transparency = 0.9 }) end)
    b.MouseButton1Click:Connect(function()
        flash.BackgroundTransparency = 0.5
        Tween(flash, 0.45, { BackgroundTransparency = 1 })
        SafeCall(o.Callback)
    end)
    return r
end

function Section:Label(txt)
    local r = self:_Row("Label")
    r.Label = Text(r.Frame, type(txt) == "table" and txt.Title or txt or "", 7, FW.Medium, { Position = UDim2.fromOffset(7, 0), Size = UDim2.new(1, -14, 1, 0), TextWrapped = true, ZIndex = 5 })
    r.FX = { { r.Label, "sub", 30, 14 } }
    OnTheme(function() r.Label.TextColor3 = P().Sub end, r.Label)
    function r:Set(t) r.Label.Text = t end
    return r
end

function Section:ColorPicker(o)
    o = o or {}
    local r = self:_Row("Color")
    local w = self.Window
    r.Title, r.Value = o.Title or "Color", o.Default or rgb(255, 255, 255)
    local cy = r.H / 2
    r.Label = Text(r.Frame, r.Title, 8, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0, cy), Size = UDim2.fromOffset(Measure(r.Title, 8).X + 4, 14), ZIndex = 5 })
    local sw = Btn(r.Frame, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, cy), Size = UDim2.fromOffset(8, 8), BackgroundTransparency = 0, BackgroundColor3 = r.Value, ZIndex = 6 })
    Corner(sw)
    local ss = Stroke(sw, 0.5, 2, r.Value)
    r.FX = { { r.Label, "text", 22, 16 }, { sw, "accent", 6, 4 } }
    OnTheme(function() r.Label.TextColor3 = P().Text end, r.Label)
    function r:Set(c, silent)
        r.Value = c; sw.BackgroundColor3 = c; ss.Color = c
        if o.Flag then Mantis.Flags[o.Flag] = c end
        if not silent then SafeCall(o.Callback, c) end
    end
    function r:Get() return r.Value end
    sw.MouseButton1Click:Connect(function() w:_ColorPopup(sw, r.Value, function(c) r:Set(c) end, r) end)
    Register(r, o.Flag, r.Value)
    return r
end

function Window:_Rel(obj) return obj.AbsolutePosition - self.Overlay.AbsolutePosition end
function Window:_Push(p)
    table.insert(self.Popups, p)
    self.Catcher.Visible = true
    p.Z = 2 + #self.Popups * 3
    return p
end
function Window:_Pop()
    local p = table.remove(self.Popups)
    if p and p.Close then p.Close() end
    self.Catcher.Visible = #self.Popups > 0
end
function Window:_PopTo(owner)
    for i = #self.Popups, 1, -1 do
        local p = self.Popups[i]
        self:_Pop()
        if p.Owner == owner then break end
    end
end
function Window:ClosePopups() while #self.Popups > 0 do self:_Pop() end end

local function PopupFrame(self, x, y, w, h, z)
    local s = self.Scale.Scale
    local pop = New("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0, BackgroundColor3 = P().Popup,
        BackgroundTransparency = P().PopupT, ClipsDescendants = true, Visible = false, ZIndex = z, Parent = self.Overlay })
    local us = New("UIScale", { Scale = s * 0.96, Parent = pop })
    Corner(pop, 6)
    Stroke(pop, Dark() and 0.9 or 0.6, 1, Dark() and rgb(255, 255, 255) or rgb(0, 0, 0))

    task.defer(function()
        if not pop.Parent then return end
        local snap = Snap(pop)
        FadeList(snap, 1, 0)
        pop.Visible = true
        FadeList(snap, 0, 0.22)
    end)
    Tween(us, 0.35, { Scale = s }, Enum.EasingStyle.Back)
    return pop, us
end
local function CloseFrame(pop, us, s)
    FadeList(Snap(pop), 1, 0.14); Tween(us, 0.14, { Scale = s * 0.96 })
    task.delay(0.16, function() pop:Destroy() end)
end

function Window:_ListPopup(field, opts, isSel, pick, owner, onClose)
    local s = self.Scale.Scale
    local ap, as = self:_Rel(field), field.AbsoluteSize
    local n = math.min(#opts, 8)
    local W, H = as.X / s, n * 17 + 6
    local pz = 2 + (#self.Popups + 1) * 3
    local pop, us = PopupFrame(self, ap.X, ap.Y + as.Y + 3 * s, W, H, pz)
    local list = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 3), Size = UDim2.new(1, 0, 1, -6),
        CanvasSize = UDim2.fromOffset(0, #opts * 17), ScrollBarThickness = 0, ZIndex = pz + 1, Parent = pop })
    local rows = {}
    local acc = Theme.A1:Lerp(Theme.A2, 0.4)
    local function refresh()
        for _, q in ipairs(rows) do
            local sel = isSel(q.name)
            Tween(q.row, 0.15, { BackgroundTransparency = sel and (Dark() and 0.82 or 0.85) or 1 })
            Tween(q.lbl, 0.15, { TextColor3 = sel and acc or P().Sub })
        end
    end
    for i, x in ipairs(opts) do
        local name = OptText(x)
        local row = Btn(list, { Position = UDim2.fromOffset(3, (i - 1) * 17), Size = UDim2.new(1, -6, 0, 16), BackgroundColor3 = Mid(), BackgroundTransparency = 1, ZIndex = pz + 2 })
        Corner(row, 4)
        local lbl = Text(row, name, 8, FW.Medium, { Position = UDim2.fromOffset(7, 0), Size = UDim2.new(1, -12, 1, 0), TextColor3 = P().Sub, ZIndex = pz + 3 })
        rows[i] = { row = row, lbl = lbl, name = name }
        row.MouseEnter:Connect(function() if not isSel(name) then Tween(lbl, 0.12, { TextColor3 = P().Text }) end end)
        row.MouseLeave:Connect(refresh)
        row.MouseButton1Click:Connect(function() if pick(name) then self:_PopTo(owner) else refresh() end end)
    end
    if owner then owner.Refresh = refresh end
    refresh()
    self:_Push({ Owner = owner, Close = function() if onClose then onClose() end; CloseFrame(pop, us, s) end })
end

function Window:_InlinePopup(row, gear, build)
    for _, p in ipairs(self.Popups) do if p.Owner == row then self:_PopTo(row) return end end
    self:ClosePopups()
    local s = self.Scale.Scale
    local W = 132
    local ap, as = self:_Rel(gear), gear.AbsoluteSize
    local x = ap.X + as.X - W * s + 4 * s
    local y = ap.Y + as.Y + 4 * s
    local pz = 2 + (#self.Popups + 1) * 3
    local pop, us = PopupFrame(self, x, y, W, 60, pz)
    Text(pop, "Inline settings", 8, FW.SemiBold, { Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -16, 0, 16), TextColor3 = P().Text, ZIndex = pz + 1 })
    local body = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = pz + 1, Parent = pop })
    local sec = setmetatable({ Window = self, Title = "Inline", Rows = {}, Top = 20, Bottom = 6, Compact = true, Body = body, Frame = pop }, Section)
    sec.Y, sec.H = sec.Top, sec.Top + sec.Bottom
    sec.OnGrow = function(h) pop.Size = UDim2.fromOffset(W, h) end
    row.InlineState = row.InlineState or {}

    local proxy = setmetatable({}, { __index = function(_, k)
        return function(_, o)
            o = o or {}
            local key = (o.Flag or o.Title or k)
            if row.InlineState[key] ~= nil then o.Default = row.InlineState[key] end
            local cb = o.Callback
            o.Callback = function(v) row.InlineState[key] = v; if cb then cb(v) end end
            local el = sec[k](sec, o)
            if row.InlineState[key] == nil then row.InlineState[key] = el.Get and el:Get() end
            return el
        end
    end })
    build(proxy)
    for _, d in ipairs(pop:GetDescendants()) do if d:IsA("GuiObject") then d.ZIndex = math.max(d.ZIndex, pz + 1) end end
    self:_Push({ Owner = row, Close = function() CloseFrame(pop, us, s) end })
end

local function Hex(c, a) return string.format("%02X%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5), math.floor((a or 1) * 255 + 0.5)) end

function Window:_ColorPopup(anchor, color, onChange, owner)
    for _, p in ipairs(self.Popups) do if p.Owner == owner then self:_PopTo(owner) return end end
    self:ClosePopups()
    local s = self.Scale.Scale
    local W, H = 112, 118
    local ap, as = self:_Rel(anchor), anchor.AbsoluteSize
    local ov = self.Overlay.AbsoluteSize
    local x = math.clamp(ap.X - 20 * s, 4, ov.X - W * s - 4)
    local y = ap.Y + as.Y + 8 * s
    local pz = 2 + (#self.Popups + 1) * 3
    local pop, us = PopupFrame(self, x, y, W, H, pz)
    Text(pop, "Gradient color", 7, FW.Medium, { Position = UDim2.fromOffset(7, 2), Size = UDim2.new(1, -14, 0, 14), TextColor3 = P().Sub, ZIndex = pz + 1 })
    local h, sat, v = color:ToHSV()
    local alpha = owner == "A1" and Theme.Alpha or 1
    local sv = Btn(pop, { Position = UDim2.fromOffset(7, 17), Size = UDim2.fromOffset(W - 14, 64), BackgroundTransparency = 0, ZIndex = pz + 1 })
    local wh = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, ZIndex = pz + 1, Parent = sv })
    New("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = wh })
    local bl = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0, 0, 0), BorderSizePixel = 0, ZIndex = pz + 2, Parent = sv })
    New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0), Parent = bl })
    local cur = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundTransparency = 1, ZIndex = pz + 3, Parent = sv })
    Corner(cur)
    New("UIStroke", { Color = rgb(255, 255, 255), Thickness = 1.2, Parent = cur })
    local hue = Btn(pop, { Position = UDim2.fromOffset(7, 85), Size = UDim2.fromOffset(W - 14, 5), BackgroundTransparency = 0, BackgroundColor3 = rgb(255, 255, 255), ZIndex = pz + 1 })
    Corner(hue, 2)
    local keys = {}
    for i = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((1 - i / 6) % 1, 1, 1)) end
    New("UIGradient", { Color = ColorSequence.new(keys), Parent = hue })
    local hk = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 8), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, ZIndex = pz + 2, Parent = hue })
    Corner(hk, 1)
    local al = Btn(pop, { Position = UDim2.fromOffset(7, 94), Size = UDim2.fromOffset(W - 14, 5), BackgroundTransparency = 1, ZIndex = pz + 1 })
    local chk = New("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Asset("checker.png"), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(6, 6),
        ZIndex = pz + 1, Parent = al })
    Corner(chk, 2)
    local alc = New("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = pz + 2, Parent = al })
    Corner(alc, 2)
    New("UIGradient", { Transparency = NumberSequence.new(1, 0), Parent = alc })
    local ak = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 8), BackgroundColor3 = rgb(255, 255, 255), BorderSizePixel = 0, ZIndex = pz + 3, Parent = al })
    Corner(ak, 1)
    local hexBox = New("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(7, 101), Size = UDim2.new(1, -14, 0, 14), FontFace = Font.new(FONT, FW.Medium), TextSize = 8,
        TextColor3 = P().Text, Text = "", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = pz + 1, Parent = pop })
    local function refresh(fire)
        local col = Color3.fromHSV(h, sat, v)
        sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        cur.Position = UDim2.fromScale(sat, 1 - v)
        hk.Position = UDim2.fromScale(1 - h, 0.5)
        ak.Position = UDim2.fromScale(alpha, 0.5)
        alc.BackgroundColor3 = col
        hexBox.Text = Hex(col, alpha)
        if fire then onChange(col, alpha) end
    end
    refresh(false)
    hexBox.FocusLost:Connect(function()
        local t = string.gsub(hexBox.Text, "#", "")
        if #t == 6 or #t == 8 then
            local r, g, b = tonumber(string.sub(t, 1, 2), 16), tonumber(string.sub(t, 3, 4), 16), tonumber(string.sub(t, 5, 6), 16)
            local a = #t == 8 and tonumber(string.sub(t, 7, 8), 16) or 255
            if r and g and b and a then h, sat, v = rgb(r, g, b):ToHSV(); alpha = a / 255; refresh(true) return end
        end
        refresh(false)
    end)
    local mode
    local function apply(pt)
        if mode == "sv" then
            sat = math.clamp((pt.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
            v = 1 - math.clamp((pt.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
        elseif mode == "hue" then h = 1 - math.clamp((pt.X - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0.001, 1)
        elseif mode == "alpha" then alpha = math.clamp((pt.X - al.AbsolutePosition.X) / al.AbsoluteSize.X, 0, 1); if owner == "A1" then Theme.Alpha = alpha end end
        refresh(true)
    end
    sv.InputBegan:Connect(function(i) if IsClick(i) then mode = "sv"; apply(V2(i)) end end)
    hue.InputBegan:Connect(function(i) if IsClick(i) then mode = "hue"; apply(V2(i)) end end)
    al.InputBegan:Connect(function(i) if IsClick(i) then mode = "alpha"; apply(V2(i)) end end)
    local c1 = UserInputService.InputChanged:Connect(function(i) if mode and IsMove(i) then apply(V2(i)) end end)
    local c2 = UserInputService.InputEnded:Connect(function(i) if IsClick(i) then mode = nil end end)
    self:_Push({ Owner = owner, Close = function() c1:Disconnect(); c2:Disconnect(); CloseFrame(pop, us, s) end })
end

local KeyNames = { MouseButton2 = "MouseRight", MouseButton3 = "MouseMiddle", LeftAlt = "LeftAlt", RightAlt = "ModAlt" }
local function InputName(i)
    if i.UserInputType == Enum.UserInputType.Keyboard then
        local n = i.KeyCode.Name
        return KeyNames[n] or n
    end
    return KeyNames[i.UserInputType.Name]
end

function Window:ToggleHotkeys()
    if self.HotkeysOpen then self:_HotkeysClose() else self:_HotkeysOpen() end
    self:_HeaderIcons()
end

function Window:_HotkeysOpen()
    self.HotkeysOpen = true
    local s = self.Scale.Scale
    local W, H = 168, 116
    local hb = self.Header.Frame
    local hp, hs = self:_Rel(hb), hb.AbsoluteSize
    local ov = self.Overlay.AbsoluteSize
    local x, y
    if IsVertical("Header", self.Zones.Header) then x, y = hp.X - (W + 6) * s, hp.Y + 6 * s
    else x, y = hp.X + 32 * s, hp.Y + hs.Y - 2 * s end
    x = math.clamp(x, 4, ov.X - W * s - 4)
    y = math.clamp(y, 4, ov.Y - H * s - 4)
    local pop, us = PopupFrame(self, x, y, W, H, 40)
    pop.BackgroundTransparency = Dark() and 0.08 or 0.05
    local p = P()
    local hk = { Frame = pop, Scale = us }
    self.HK = hk
    Text(pop, "Hotkey manager", 8, FW.SemiBold, { Position = UDim2.fromOffset(8, 3), Size = UDim2.fromOffset(100, 16), TextColor3 = p.Text, ZIndex = 41 })
    hk.Count = Text(pop, "", 7, FW.Medium, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 3), Size = UDim2.fromOffset(60, 16), TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = p.Dim, ZIndex = 41 })

    hk.Rec = Btn(pop, { Position = UDim2.fromOffset(8, 22), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 0, BackgroundColor3 = p.Field, ZIndex = 41 })
    Corner(hk.Rec, 4)
    hk.RecStroke = Stroke(hk.Rec, 0.9, 1, p.Edge)
    hk.RecI = Icon(hk.Rec, "keyboard", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = p.Sub, ZIndex = 42 })
    hk.Field = Btn(pop, { Position = UDim2.fromOffset(29, 22), Size = UDim2.new(1, -37, 0, 16), BackgroundTransparency = 0, BackgroundColor3 = p.Field, ZIndex = 41 })
    Corner(hk.Field, 4)
    New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 0.6) }), Parent = hk.Field })
    hk.FieldGlow = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Mid(), BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 41, Parent = hk.Field })
    Corner(hk.FieldGlow, 4)
    New("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }), Parent = hk.FieldGlow })
    hk.FieldText = Text(hk.Field, self.Combo or "", 8, FW.SemiBold, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = p.Text, ZIndex = 42 })
    Text(pop, "Assigned bindings", 8, FW.Medium, { Position = UDim2.fromOffset(8, 42), Size = UDim2.fromOffset(120, 14), TextColor3 = p.Sub, ZIndex = 41 })
    hk.List = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 57), Size = UDim2.new(1, -16, 0, 36), ZIndex = 41, Parent = pop })

    hk.Trash = New("Frame", { Position = UDim2.new(0, 8, 1, -24), Size = UDim2.new(1, -16, 0, 18), BackgroundColor3 = Mid(), BackgroundTransparency = 1, ZIndex = 41, Parent = pop })
    Corner(hk.Trash, 4)
    hk.TrashStroke = Stroke(hk.Trash, 1, 1, Mid())
    hk.TrashI = Icon(hk.Trash, "trash", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = p.Sub, ZIndex = 42 })
    hk.Rec.MouseButton1Click:Connect(function() self:_Record(not self.Recording) end)

    hk.Field.InputBegan:Connect(function(i)
        if IsClick(i) and self.Combo and self.Combo ~= "" and not self.Recording then self:_DragStart("combo", self.Combo, V2(i)) end
    end)
    self:_HotkeyList()
    self:_HotkeyStyle()
end

function Window:_HotkeysClose()
    self.HotkeysOpen = false
    self:_Record(false)
    local hk = self.HK
    self.HK = nil
    if hk then CloseFrame(hk.Frame, hk.Scale, self.Scale.Scale) end
end

function Window:_HotkeyStyle()
    local hk = self.HK
    if not hk then return end
    local p = P()
    hk.Count.Text = #self.Bindings .. " active"
    hk.RecI.ImageColor3 = self.Recording and Mid() or p.Sub
    hk.RecStroke.Color = self.Recording and Mid() or p.Edge
    hk.RecStroke.Transparency = self.Recording and 0.2 or 0.9
    hk.FieldGlow.BackgroundColor3 = Mid()
    if self.Recording then hk.FieldText.Text = (self.RecKeys and #self.RecKeys > 0) and table.concat(self.RecKeys, "+") or "Press keys..."; hk.FieldText.TextColor3 = self.RecKeys and #self.RecKeys > 0 and p.Text or p.Sub
    else hk.FieldText.Text = self.Combo or ""; hk.FieldText.TextColor3 = p.Text end
end

function Window:_HotkeyList()
    local hk = self.HK
    if not hk then return end
    for _, c in ipairs(hk.List:GetChildren()) do c:Destroy() end
    local x, y = 0, 0
    local maxW = hk.List.AbsoluteSize.X / self.Scale.Scale
    if maxW < 10 then maxW = 162 end
    for _, b in ipairs(self.Bindings) do
        local tw = Measure(b.Row.Title, 8).X + 10
        if x + tw > maxW and x > 0 then x, y = 0, y + 15 end
        local it = Btn(hk.List, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(tw, 14), BackgroundTransparency = 1, BackgroundColor3 = Mid(), ZIndex = 42 })
        Corner(it, 3)
        local t = Text(it, b.Row.Title, 8, FW.Medium, { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -4, 1, 0), TextColor3 = P().Text, ZIndex = 43 })
        it.MouseEnter:Connect(function() Tween(it, 0.15, { BackgroundTransparency = 0.85 }); if not self.Recording and hk.FieldText then hk.FieldText.Text = b.Combo end end)
        it.MouseLeave:Connect(function() Tween(it, 0.15, { BackgroundTransparency = 1 }); self:_HotkeyStyle() end)
        it.InputBegan:Connect(function(i) if IsClick(i) then self:_DragStart("binding", b, V2(i)) end end)
        b.Item, b.ItemText = it, t
        x = x + tw + 4
    end
end

function Window:_Record(on)
    self.Recording = on
    self.RecKeys = on and {} or nil
    self.RecHeld = 0
    self:_HotkeyStyle()
end

function Window:Bind(row, combo)
    for i = #self.Bindings, 1, -1 do if self.Bindings[i].Row == row then table.remove(self.Bindings, i) end end
    table.insert(self.Bindings, { Row = row, Combo = combo, Keys = Split(combo, "+") })
    self:_HotkeyList(); self:_HotkeyStyle()
end
function Window:Unbind(row)
    for i = #self.Bindings, 1, -1 do if self.Bindings[i].Row == row then table.remove(self.Bindings, i) end end
    self:_HotkeyList(); self:_HotkeyStyle()
end

function Window:_DragStart(kind, payload, pos)
    self.Drag = { Kind = kind, Payload = payload, Start = pos, Active = false }
end

@native function Window:_DragLabelFollow()
    local m = self.MousePos
    if not m then return end
    local o = self.Overlay.AbsolutePosition
    self.DragLabel.Position = UDim2.fromOffset(m.X - o.X + 10, m.Y - o.Y + 6)
end

function Window:_DragMove(pos)
    local d = self.Drag
    if not d then return end
    self.MousePos = pos
    if not d.Active then
        if (pos - d.Start).Magnitude < 5 then return end
        d.Active = true
        local txt = d.Kind == "combo" and d.Payload or d.Payload.Row.Title
        local s = self.Scale.Scale
        local ts = math.floor(8 * s + 0.5)
        local lbl = Text(self.Overlay, txt, ts, FW.Bold, { Size = UDim2.fromOffset(Measure(txt, ts, FW.Bold).X + 8, 14 * s), TextColor3 = rgb(255, 255, 255), ZIndex = 60 })
        New("UIStroke", { Color = Mid(), Transparency = 0.4, Thickness = 1, Parent = lbl })
        self.DragLabel = lbl
        if d.Kind == "binding" and d.Payload.Item then d.Payload.Item.Visible = false end
    end
    self:_DragLabelFollow()
    if d.Kind == "combo" then
        local target
        for _, r in ipairs(self.Toggles) do
            local tab = r.Section.Tab
            if tab and tab.Root.Visible and r.Frame.AbsoluteSize.Y > 0 and Inside(r.Frame, pos) and Inside(self.Scroll, pos) then target = r end
        end
        if target ~= d.Target then
            if d.Target then Tween(d.Target.Label, 0.15, { TextColor3 = d.Target.Value and P().Text or P().Dim }) end
            if target then Tween(target.Label, 0.15, { TextColor3 = Theme.A1:Lerp(Theme.A2, 0.4) }) end
            d.Target = target
        end
    else
        local hk = self.HK
        local over = hk and Inside(hk.Trash, pos)
        if over ~= d.OverTrash then
            d.OverTrash = over
            Tween(hk.Trash, 0.15, { BackgroundTransparency = over and 0.88 or 1 })
            Tween(hk.TrashStroke, 0.15, { Transparency = over and 0.3 or 1 })
            Tween(hk.TrashI, 0.15, { ImageColor3 = over and Mid() or P().Sub })
            self.DragLabel.Text = over and ("Remove " .. d.Payload.Row.Title) or d.Payload.Row.Title
            self.DragLabel.Size = UDim2.fromOffset(Measure(self.DragLabel.Text, self.DragLabel.TextSize, FW.Bold).X + 8, self.DragLabel.Size.Y.Offset)
        end
    end
end

function Window:_DragEnd()
    local d = self.Drag
    self.Drag = nil
    if not d then return end
    if self.DragLabel then
        local lbl = self.DragLabel
        self.DragLabel = nil
        Tween(lbl, 0.15, { TextTransparency = 1 })
        task.delay(0.16, function() lbl:Destroy() end)
    end
    if not d.Active then return end
    if d.Kind == "combo" then
        if d.Target then
            local r = d.Target
            self:Bind(r, d.Payload)
            Tween(r.Label, 0.3, { TextColor3 = r.Value and P().Text or P().Dim })

            self:_Burst({ { pos = r.Label.AbsolutePosition, size = r.Label.AbsoluteSize, color = Mid(), n = 14 } }, "out")
        end
    else
        local hk = self.HK
        if d.OverTrash then
            self:_Burst({ { pos = hk.Trash.AbsolutePosition, size = hk.Trash.AbsoluteSize, color = Mid(), n = 18 } }, "out")
            self:Unbind(d.Payload.Row)
        elseif d.Payload.Item then d.Payload.Item.Visible = true end
        if hk then Tween(hk.Trash, 0.15, { BackgroundTransparency = 1 }); Tween(hk.TrashStroke, 0.15, { Transparency = 1 }); Tween(hk.TrashI, 0.15, { ImageColor3 = P().Sub }) end
    end
end

function Window:_KeyDown(i, gp)
    local name = InputName(i)
    if self.Recording and name and i.UserInputType ~= Enum.UserInputType.MouseButton1 then
        local seen = false
        for _, k in ipairs(self.RecKeys) do if k == name then seen = true end end
        if not seen then table.insert(self.RecKeys, name) end
        self.RecHeld = (self.RecHeld or 0) + 1
        self:_HotkeyStyle()
        return
    end
    if name then self.Held[name] = true end
    if i.KeyCode == self.ToggleKey and not UserInputService:GetFocusedTextBox() then
        self:Toggle()
        return
    end
    if not name then return end
    for _, b in ipairs(self.Bindings) do
        local all, has = true, false
        for _, k in ipairs(b.Keys) do
            if not self.Held[k] then all = false end
            if k == name then has = true end
        end
        if all and has and not b.Fired then
            b.Fired = true
            b.Row:Set(not b.Row.Value)
        end
    end
end

function Window:_KeyUp(i)
    local name = InputName(i)
    if self.Recording and name and i.UserInputType ~= Enum.UserInputType.MouseButton1 then
        self.RecHeld = math.max(0, (self.RecHeld or 1) - 1)
        if self.RecHeld == 0 and #self.RecKeys > 0 then
            self.Combo = table.concat(self.RecKeys, "+")
            self:_Record(false)
        end
        return
    end
    if name then
        self.Held[name] = nil
        for _, b in ipairs(self.Bindings) do for _, k in ipairs(b.Keys) do if k == name then b.Fired = false end end end
    end
    if IsClick(i) then self:_DragEnd() end
end

function Mantis:SetTheme(mode)
    Theme.Mode = mode == "Light" and "Light" or "Dark"
    RunHooks(false)
    local w = self._Window
    if w and w.HotkeysOpen then w:_HotkeysClose(); w:_HotkeysOpen() end
end
function Mantis:SetAccent(a1, a2)
    Theme.A1, Theme.A2 = a1 or Theme.A1, a2 or Theme.A2
    for _, g in ipairs(AGrads) do if g.Parent then g.Color = ColorSequence.new(Theme.A1, Theme.A2) end end
    RunHooks(true)
    local w = self._Window
    if w then w:_HotkeyStyle() end
end
function Mantis:SetGlow(v) Theme.Glow = math.clamp(v, 0, 1); RunHooks(true) end
function Mantis:SetOpacity(v) Theme.Opacity = math.clamp(v, 0.2, 1); RunHooks(true) end

function Window:SetVisible(v)
    if v == self.Visible then return end
    self.Visible = v
    if self.PinBar then self:_UnpinButton() end
    self:ClosePopups()
    if self.HotkeysOpen then self:ToggleHotkeys() end
    self.Animating = true
    if v then
        local snap = self.FadeSnap or Snap(self.Root)
        self.FadeSnap = snap
        if self.P3 then self.P3.Gui.Enabled = true; self.P3.Part.CanQuery = true end
        self.Holder.Visible = true
        FadeList(snap, 1, 0)
        self.Scale.Scale = self.BaseScale * 0.94
        self:_Noise(0.26)
        task.delay(0.1, function() if self.Visible and self.FadeSnap == snap then FadeList(snap, 0, 0.3) end end)
        Tween(self.Scale, 0.45, { Scale = self.BaseScale }, Enum.EasingStyle.Back, nil, 0.08)
        task.delay(0.55, function()
            self.Animating = false
            if self.Visible and self.FadeSnap == snap then self.FadeSnap = nil end
        end)
    else
        local snap = self.FadeSnap or Snap(self.Root)
        self.FadeSnap = snap
        self:_Noise(0.32)
        FadeList(snap, 1, 0.18)
        task.delay(0.33, function()
            if not self.Visible then
                self.Holder.Visible = false
                if self.P3 then self.P3.Gui.Enabled = false; self.P3.Part.CanQuery = false end

                if self.FadeSnap == snap then FadeList(snap, 0, 0); self.FadeSnap = nil end
            end
            self.Animating = false
        end)
    end
end
function Window:Toggle() self:SetVisible(not self.Visible) end
function Window:Destroy()
    for _, c in ipairs(self.Connections) do pcall(function() c:Disconnect() end) end
    if self.P3 then pcall(function() self.P3.Gui:Destroy(); self.P3.Part:Destroy() end) end
    if Space3D == self.P3 then Space3D = nil end
    if self.Hud then pcall(function() self.Hud:Destroy() end) end
    if self.HUD then pcall(function() self.HUD:Destroy() end) end
    self.Gui:Destroy()
end

function Window:_TrackMouse()
    table.insert(self.Connections, UserInputService.InputChanged:Connect(function(i) if IsMove(i) and self.Drag then self:_DragMove(V2(i)) end end))
end

local function Enc(v) if typeof(v) == "Color3" then return { __c = { v.R, v.G, v.B } } end return v end
local function Dec(v) if type(v) == "table" and v.__c then return Color3.new(v.__c[1], v.__c[2], v.__c[3]) end return v end
function Mantis:SaveConfig(name)
    if not writefile then return false end
    local out = {}
    for flag, el in pairs(self.Options) do if el.Get then out[flag] = Enc(el:Get()) end end
    local w = self._Window
    local binds = {}
    for _, b in ipairs(w.Bindings) do table.insert(binds, { b.Row.Section.Title .. "/" .. b.Row.Title, b.Combo }) end
    out.__ui = { Zones = w.Zones, Theme = Theme.Mode, A1 = Enc(Theme.A1), A2 = Enc(Theme.A2), Glow = Theme.Glow, Binds = binds }
    pcall(function() if not isfolder(Assets.Folder) then makefolder(Assets.Folder) end end)
    writefile(Assets.Folder .. "/" .. (name or "default") .. ".json", HttpService:JSONEncode(out))
    return true
end
function Mantis:LoadConfig(name)
    local path = Assets.Folder .. "/" .. (name or "default") .. ".json"
    if not (isfile and isfile(path)) then return false end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if not ok then return false end
    for flag, v in pairs(data) do local el = self.Options[flag]; if el and el.Set then el:Set(Dec(v)) end end
    local ui, w = data.__ui, self._Window
    if ui and w then
        if ui.Zones then for k, z in pairs(ui.Zones) do w.Zones[k] = z end end
        if ui.Theme then Mantis:SetTheme(ui.Theme) end
        Mantis:SetAccent(Dec(ui.A1), Dec(ui.A2))
        if ui.Glow then Mantis:SetGlow(ui.Glow) end
        for _, b in ipairs(ui.Binds or {}) do
            for _, r in ipairs(w.Toggles) do if r.Section.Title .. "/" .. r.Title == b[1] then w:Bind(r, b[2]) end end
        end
        w:_Reflow(false)
    end
    return true
end

local KP = NumberSequenceKeypoint.new
local function HudScale()
    local cam = workspace.CurrentCamera
    return cam and math.clamp(cam.ViewportSize.Y / 720, 0.85, 2.2) or 1
end
local function HudGui(name, order)
    local g = New("ScreenGui", { Name = name .. "_" .. string.sub(HttpService:GenerateGUID(false), 1, 6), ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order })
    GuiParent(g)
    return g
end

local function HudDrag(holder, handle)
    local start, origin
    handle.InputBegan:Connect(function(i)
        if IsClick(i) then start, origin = i.Position, holder.Position end
    end)
    handle.InputEnded:Connect(function(i) if IsClick(i) then start = nil end end)
    return UserInputService.InputChanged:Connect(function(i)
        if start and IsMove(i) then
            if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and i.UserInputType ~= Enum.UserInputType.Touch then start = nil return end
            local d = i.Position - start
            holder.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
end

local function HudCard(parent, z, fixedW, manual, bare)
    local holder = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(fixedW or 10, 10), Parent = parent })
    local us = New("UIScale", { Scale = HudScale(), Parent = holder })
    local shadow = New("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(-22, -16), Size = UDim2.new(1, 44, 1, 44), Image = Asset("shadow.png"),
        ImageColor3 = rgb(0, 0, 0), ImageTransparency = 0.45, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(48, 48, 80, 80), ZIndex = z, Parent = holder })
    local card = New("Frame", { BorderSizePixel = 0, Active = true, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = z + 1, Parent = holder })
    Corner(card, 7)
    local st = Stroke(card, 0.93, 1)
    local glow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(18, 0), Size = UDim2.fromOffset(150, 70),
        Image = Asset("glow.png"), ZIndex = z + 1, Parent = card })
    local line = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(1, -10, 0, 1), ZIndex = z + 4, Parent = card })
    AGrad(line).Transparency = NumberSequence.new({ KP(0, 1), KP(0.25, 0.1), KP(0.75, 0.1), KP(1, 1) })

    local content = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(fixedW or 0, 0),
        AutomaticSize = fixedW and Enum.AutomaticSize.Y or Enum.AutomaticSize.XY, ZIndex = z + 2, Parent = card })
    if bare then shadow.Visible, glow.Visible, line.Visible = false, false, false end
    OnTheme(function(i)
        local p = P()
        if bare then card.BackgroundTransparency, st.Transparency = 1, 1 return end
        Set(card, i, 0.3, { BackgroundColor3 = p.Win, BackgroundTransparency = 1 - (1 - p.WinT) * Theme.Opacity })
        st.Color, st.Transparency = p.Edge, p.EdgeT
        glow.ImageColor3 = Theme.A1
        glow.ImageTransparency = 1 - (1 - p.GlowT) * Theme.Glow * 0.9
        shadow.ImageTransparency = Dark() and 0.45 or 0.75
    end, card)
    local cobj
    local function fit()
        local s = us.Scale
        if manual or s <= 0 then return end
        holder.Size = UDim2.fromOffset(math.ceil(content.AbsoluteSize.X / s), math.ceil(content.AbsoluteSize.Y / s))
        if cobj.OnFit then cobj.OnFit() end
    end
    content:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    task.defer(fit)
    cobj = { Holder = holder, Card = card, Content = content, Scale = us, Fit = fit, Z = z + 2 }
    return cobj
end
local function HudShow(c, on, instant)
    c.Visible = on
    if c.OnFit then c.OnFit() end
    if instant then c.Holder.Visible = on return end
    local snap = Snap(c.Holder)
    if on then
        FadeList(snap, 1, 0); c.Holder.Visible = true; FadeList(snap, 0, 0.3)
        local s = c.Scale.Scale; c.Scale.Scale = s * 0.94; Tween(c.Scale, 0.4, { Scale = s }, Enum.EasingStyle.Back)
    else
        FadeList(snap, 1, 0.18)
        task.delay(0.2, function() if not c.Visible then c.Holder.Visible = false; FadeList(snap, 0, 0) end end)
    end
end
local function Hex6(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end

function Window:_Hud()
    if self.Hud and self.Hud.Parent then return self.Hud end
    self.Hud = HudGui("MantisHUD", 9998)
    self.HudCards = self.HudCards or {}
    local cam = workspace.CurrentCamera
    if cam then
        table.insert(self.Connections, cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            for _, c in ipairs(self.HudCards) do c.Scale.Scale = HudScale() * (c.Size or 1); c.Fit() end
        end))
    end
    return self.Hud
end

RowH.Keybind, RowHC.Keybind = 27, 21
local MODES = { "Toggle", "Hold", "Always" }
function Section:Keybind(o)
    o = o or {}
    local r = self:_Row("Keybind")
    local w = self.Window
    r.Title = o.Title or "Keybind"
    local d = o.Default
    r.Key = typeof(d) == "EnumItem" and (KeyNames[d.Name] or d.Name) or (d or "None")
    r.Mode = o.Mode or "Toggle"
    r.Active = r.Mode == "Always"
    r.Indicator, r.Icon = o.Indicator, o.Icon
    local cy = r.H / 2
    r.Label = Text(r.Frame, r.Title, 8, FW.Medium, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0, cy), Size = UDim2.new(1, -60, 0, 14), ZIndex = 5 })
    local box = Btn(r.Frame, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0, cy), Size = UDim2.fromOffset(0, 15), AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 0, ZIndex = 6 })
    Corner(box, 4)
    local bs = Stroke(box, 0.9, 1)
    New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), Parent = box })
    New("UISizeConstraint", { MinSize = Vector2.new(26, 15), Parent = box })
    local kt = Text(box, "", 7, FW.SemiBold, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 7 })
    r.FX = { { r.Label, "text", 9, 34 }, { box, "sub", 4, 12 } }
    local hover, flash = false, nil
    local function style(instant)
        local p = P()
        Set(r.Label, instant, 0.2, { TextColor3 = hover and Theme.A1:Lerp(Theme.A2, 0.4) or (r.Active and p.Text or p.Dim) })
        Set(box, instant, 0.2, { BackgroundColor3 = p.Field, BackgroundTransparency = p.FieldT })
        Set(bs, instant, 0.2, { Color = (r.Listening or r.Active) and Mid() or p.Edge, Transparency = r.Listening and 0.2 or (r.Active and 0.55 or 0.9) })
        kt.TextColor3 = r.Listening and p.Sub or p.Text
        kt.Text = flash or (r.Listening and "..." or r.Key)
    end
    OnTheme(function(i) style(i) end, r.Frame)
    local function fire() if o.Flag then Mantis.Flags[o.Flag] = r.Key end; SafeCall(o.Callback, r.Active); if w.KB then w.KB.Dirty = true end end
    function r:SetActive(v) if r.Active ~= v then r.Active = v; style(false); fire() end end
    function r:Set(key, silent)
        if typeof(key) == "EnumItem" then key = KeyNames[key.Name] or key.Name end
        r.Key = key or "None"
        style(false)
        if o.Flag then Mantis.Flags[o.Flag] = r.Key end
        if not silent then SafeCall(o.Changed, r.Key) end
        if w.KB then w.KB.Dirty = true end
    end
    function r:Get() return r.Key end
    function r:SetMode(m)
        r.Mode = m
        if m == "Always" then r:SetActive(true) elseif r.Active and m == "Hold" then r:SetActive(false) end
        flash = string.lower(m); style(false)
        task.delay(0.8, function() flash = nil; style(false) end)
        if w.KB then w.KB.Dirty = true end
    end
    box.MouseEnter:Connect(function() hover = true; style(false) end)
    box.MouseLeave:Connect(function() hover = false; style(false) end)
    WatchHover(box, function() if hover then hover = false; style(false) end end)
    box.MouseButton1Click:Connect(function()
        r.Listening = true; style(false)
    end)
    box.MouseButton2Click:Connect(function()
        local n = table.find(MODES, r.Mode) or 1
        r:SetMode(MODES[n % #MODES + 1])
    end)
    table.insert(w.Connections, UserInputService.InputBegan:Connect(function(i, gp)
        local name = InputName(i)
        if r.Listening then
            if i.UserInputType == Enum.UserInputType.MouseButton1 then return end
            if i.KeyCode == Enum.KeyCode.Escape then r.Listening = false; style(false) return end
            if i.KeyCode == Enum.KeyCode.Backspace or i.KeyCode == Enum.KeyCode.Delete then r.Listening = false; r:Set("None") return end
            if name then task.defer(function() r.Listening = false; r:Set(name) end) end
            return
        end
        if gp or not name or name ~= r.Key or r.Key == "None" or UserInputService:GetFocusedTextBox() then return end
        if r.Mode == "Toggle" then r:SetActive(not r.Active) elseif r.Mode == "Hold" then r:SetActive(true) end
    end))
    table.insert(w.Connections, UserInputService.InputEnded:Connect(function(i)
        if r.Mode == "Hold" and InputName(i) == r.Key then r:SetActive(false) end
    end))
    w.Keybinds = w.Keybinds or {}
    table.insert(w.Keybinds, r)
    Register(r, o.Flag, r.Key)
    return r
end

local HSizeCache = {}
local function HSize(txt, size, bold)
    local key = txt .. "|" .. size .. (bold and "b" or "")
    local c = HSizeCache[key]
    if c then return c end
    local ok, v = pcall(function() return TextService:GetTextSize(txt, size, bold and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium, Vector2.new(1e4, 1e4)) end)
    if not (ok and v and v.X > 0) then v = Vector2.new(#txt * size * 0.5, size) end
    HSizeCache[key] = v
    return v
end
local function Lerp(a, b, k) return a + (b - a) * k end

local HUD = {}; HUD.__index = HUD

local function Surface(parent, radius)
    local p = P()
    local bg = New("Frame", { Name = "Bg", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = parent })
    Corner(bg, radius or 8)
    local st = Stroke(bg, p.EdgeT, 1)
    local g1 = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.25, 0.2), Size = UDim2.fromScale(1.5, 1.9),
        Image = Asset("glow.png"), Parent = bg })
    local g2 = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.85, 0.95), Size = UDim2.fromScale(1.2, 1.6),
        Image = Asset("glow.png"), Parent = bg })

    local sheen = New("Frame", { Name = "Sheen", BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.new(1, 0, 0, 26), Parent = bg })
    New("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ KP(0, 0.93), KP(1, 1) }), Parent = sheen })
    OnTheme(function(i)
        local q = P()
        Set(bg, i, 0.3, { BackgroundColor3 = q.Win, BackgroundTransparency = 1 - (1 - q.WinT) * Theme.Opacity })
        st.Color, st.Transparency = q.Edge, q.EdgeT
        local gt = 1 - (1 - q.GlowT) * Theme.Glow
        g1.ImageColor3, g1.ImageTransparency = Theme.A1, math.min(1, gt + 0.02)
        g2.ImageColor3, g2.ImageTransparency = Theme.A2, math.min(1, gt + 0.06)
    end, bg)
    return bg, g1, g2
end

local function Beam(parent, radius)
    local f = New("Frame", { Name = "Beam", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = parent })
    Corner(f, radius or 8)
    local st = New("UIStroke", { Color = rgb(255, 255, 255), Thickness = 1.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
    local g = New("UIGradient", { Color = ColorSequence.new(Theme.A1, Theme.A2),
        Transparency = NumberSequence.new({ KP(0, 1), KP(0.38, 1), KP(0.47, 0.15), KP(0.5, 0), KP(0.53, 0.15), KP(0.62, 1), KP(1, 1) }), Parent = st })
    OnTheme(function() g.Color = ColorSequence.new(Theme.A1, Theme.A2) end, f)
    return g
end

local function Divider(parent, props)
    local d = New("Frame", { Name = "Divider", BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.new(1, -22, 0, 1), Position = UDim2.fromOffset(11, 29), Parent = parent })
    for k, v in pairs(props or {}) do d[k] = v end
    OnTheme(function() local p = P(); d.BackgroundColor3, d.BackgroundTransparency = p.Edge, Dark() and 0.94 or 0.5 end, d)
    return d
end
local function Flow(parent, props)
    local clip = New("Frame", { Name = "Flow", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.new(1, -22, 0, 1), Position = UDim2.fromOffset(11, 27), Parent = parent })
    for k, v in pairs(props or {}) do clip[k] = v end
    local strip = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.fromScale(2, 1), Parent = clip })
    local g = New("UIGradient", { Parent = strip })
    local function paint()
        local a, b, c = Theme.A1, Theme.A2, Theme.A1:Lerp(rgb(255, 255, 255), 0.6)
        g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.125, c), ColorSequenceKeypoint.new(0.25, b), ColorSequenceKeypoint.new(0.375, c),
            ColorSequenceKeypoint.new(0.5, a), ColorSequenceKeypoint.new(0.625, c), ColorSequenceKeypoint.new(0.75, b), ColorSequenceKeypoint.new(0.875, c), ColorSequenceKeypoint.new(1, a) })
    end
    paint()
    OnTheme(paint, strip)
    return strip
end

local function KeyBox(parent)
    local f = New("Frame", { AnchorPoint = Vector2.new(1, 0.5), BorderSizePixel = 0, Size = UDim2.fromOffset(20, 14), Parent = parent })
    Corner(f, 4)
    local st = Stroke(f, 0.9, 1)
    local t = Text(f, "", 7, FW.SemiBold, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
    OnTheme(function() local p = P(); f.BackgroundColor3, f.BackgroundTransparency = p.Field, p.FieldT; st.Color = p.Edge; t.TextColor3 = p.Text end, f)
    return f, t
end

function HUD:_Box(name, dock, title, icon)
    self.Seeds = (self.Seeds or 0) + 1
    local w = { Seed = self.Seeds * 1.7, Name = name, Dock = dock, Title = title, Visible = false, Rows = {}, N = 0, MinW = 168, Top = title and 32 or 0, CW = 0, CH = 0, TW = 168, TH = 30, K = 1 }
    local h = New("Frame", { Name = name, BackgroundTransparency = 1, Size = UDim2.fromOffset(10, 10), Visible = false, Parent = self.Gui })
    w.Holder, w.UIS = h, New("UIScale", { Parent = h })
    New("ImageLabel", { Name = "Shadow", BackgroundTransparency = 1, Position = UDim2.fromOffset(-18, -12), Size = UDim2.new(1, 36, 1, 36), Image = Asset("shadow.png"),
        ImageColor3 = rgb(0, 0, 0), ImageTransparency = 0.55, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(48, 48, 80, 80), Parent = h })
    w.Bg, w.G1, w.G2 = Surface(h)
    if title then
        Divider(w.Bg)
        local tile = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 9, 0, 15), Size = UDim2.fromOffset(18, 18), BorderSizePixel = 0, Parent = w.Bg })
        Corner(tile, 5)
        local tst = Stroke(tile, 0.7, 1)
        local tg = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40),
            Image = Asset("glow.png"), ImageTransparency = 0.7, Parent = tile })
        local ic = Icon(tile, icon or "cube", 10, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = rgb(255, 255, 255) })
        AGrad(ic, 45)
        OnTheme(function() local m = Mid(); tile.BackgroundColor3, tile.BackgroundTransparency = m, 0.84; tst.Color = m; tg.ImageColor3 = m end, tile)
        w.HeadIcon, w.HeadGlow = ic, tg
        w.TitleL = Text(w.Bg, title, 8, FW.SemiBold, { Position = UDim2.fromOffset(33, 5), Size = UDim2.new(1, -60, 0, 20) })
        w.Count = Text(w.Bg, "", 7, FW.Medium, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -11, 0, 5), Size = UDim2.fromOffset(40, 20),
            TextXAlignment = Enum.TextXAlignment.Right })
        OnTheme(function() local p = P(); w.TitleL.TextColor3 = p.Text; w.Count.TextColor3 = p.Dim end, w.TitleL)
    end
    self:_EditHandle(w)
    self.Widgets[name] = w
    table.insert(self.List, w)
    if dock then table.insert(self.Cols[dock], w) end
    return w
end

function HUD:_Set(w, id, d)
    local r = w.Rows[id]
    if r and r.Dying then r.F:Destroy(); w.Rows[id] = nil; r = nil end
    local p = P()
    if not r then
        w.N = w.N + 1
        local rh = d.Progress and 32 or 22
        local f = New("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.new(1, -22, 0, rh), Parent = w.Bg })
        r = { Id = id, F = f, Order = w.N, A = 0, X = -10, H = rh }
        if d.Icon then
            r.Ico = Icon(f, d.Icon, 9, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0, 11) })
        else
            r.Ck = Check(f, 0, 11, 9)
            r.Ck.Style(d.Active ~= false, true)
            r.Ck.Pop()
        end
        r.Flash = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 1, Position = UDim2.fromOffset(-6, 0), Size = UDim2.new(1, 12, 0, 22), Parent = f })
        Corner(r.Flash, 5)
        local fg = AGrad(r.Flash)
        fg.Transparency = NumberSequence.new({ KP(0, 0.2), KP(1, 1) })
        r.Name = Text(f, "", 8, FW.Medium, { Position = UDim2.fromOffset(16, 1), Size = UDim2.new(1, -70, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd })
        r.Val = Text(f, "", 7, FW.Medium, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 1), Size = UDim2.fromOffset(70, 20), TextXAlignment = Enum.TextXAlignment.Right })
        r.KeyF, r.KeyT = KeyBox(f)
        r.KeyF.Position = UDim2.new(1, 0, 0, 11)
        if d.Progress then
            r.Track = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = p.Track, BackgroundTransparency = p.TrackT, Position = UDim2.fromOffset(16, 24), Size = UDim2.new(1, -16, 0, 2), Parent = f })
            Corner(r.Track)
            r.Fill = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.fromScale(0, 1), Parent = r.Track })
            Corner(r.Fill)
            AGrad(r.Fill)
            local fg = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(18, 18),
                Image = Asset("glow.png"), ImageColor3 = Mid(), ImageTransparency = 0.45, Parent = r.Fill })
            OnTheme(function() fg.ImageColor3 = Mid() end, fg)
            r.Knob = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(6, 6), Rotation = 45, Parent = r.Track })
        end
        w.Rows[id] = r
        r.Snap = Snap(f)
        FadeList(r.Snap, 1, 0)
    end
    local was = r.D and r.D.Active
    r.D = d
    r.Order = d.Order or r.Order
    local on = d.Active ~= false
    r.Name.Text = d.Name or id
    r.Name.TextColor3 = on and p.Text or p.Sub
    if r.Ck and was ~= nil and was ~= on then r.Ck.Style(on, false); if on then r.Ck.Pop() end end
    if was ~= nil and was ~= on and on then
        r.Flash.BackgroundTransparency = 0.8
        r.Flash.Size = UDim2.new(0, 0, 0, 22)
        Tween(r.Flash, 0.35, { Size = UDim2.new(1, 12, 0, 22) })
        Tween(r.Flash, 0.9, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, nil, 0.2)
    end
    if r.Ico then r.Ico.ImageColor3 = on and Mid() or p.Sub end
    r.Val.Text = d.Value or ""
    r.Val.TextColor3 = d.Hot and Mid() or p.Dim
    local kw = 0
    if d.Key and d.Key ~= "" then
        r.KeyF.Visible = true
        if r.KeyT.Text ~= d.Key then r.KeyT.Text = d.Key end
        kw = HSize(d.Key, 7, true).X + 12
        r.KeyF.Size = UDim2.fromOffset(math.max(kw, 18), 14)
        r.Val.Position = UDim2.new(1, -(math.max(kw, 18) + 6), 0, 1)
    else
        r.KeyF.Visible = false
        r.Val.Position = UDim2.new(1, 0, 0, 1)
    end
    if r.Fill then
        local v = math.clamp(d.Progress or 0, 0, 1)
        r.Fill.Size = UDim2.fromScale(v, 1)
        r.Knob.Position = UDim2.fromScale(v, 0.5)
    end
    r.W = 16 + HSize(r.Name.Text, 8).X + (r.Val.Text ~= "" and HSize(r.Val.Text, 7).X + 14 or 0) + (kw > 0 and math.max(kw, 18) + 8 or 0) + 30
end
function HUD:_Remove(w, id) local r = w.Rows[id]; if r then r.Dying = true end end
function HUD:_Sync(w, list)
    local seen = {}
    for n, d in ipairs(list) do seen[d.Id] = true; d.Order = n; self:_Set(w, d.Id, d) end
    for id, r in pairs(w.Rows) do if not seen[id] and not r.Dying then r.Dying = true end end
end

function HUD:_Step(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local S = HudScale() * self.Scale
    self.S = S
    self.Clock = (self.Clock or 0) + dt
    local k = 1 - math.exp(-dt * 14)
    local prev, colW = self.ColW or {}, {}
    self.ColW = colW
    for _, w in ipairs(self.List) do
        if w.Visible then
            if w.Step then w:Step(dt) end

            if w.Type and w.TitleL then
                w.Type = w.Type + dt * 32
                local n = math.floor(w.Type)
                if n >= #w.Title then w.TitleL.MaxVisibleGraphemes = -1; w.Type = nil else w.TitleL.MaxVisibleGraphemes = n end
            end
            if not w.Custom then
                local live, y, tw = {}, w.Top + 1, math.max(w.MinW, w.Title and (HSize(w.Title, 8, true).X + 60) or 0)
                for _, r in pairs(w.Rows) do table.insert(live, r) end
                table.sort(live, function(a, b) if a.Order ~= b.Order then return a.Order < b.Order end return a.Id < b.Id end)
                local on = 0
                for _, r in ipairs(live) do
                    local target = r.Dying and 0 or 1
                    if r.A ~= target then
                        r.A = math.abs(target - r.A) < 0.02 and target or Lerp(r.A, target, k)
                        FadeList(r.Snap, 1 - r.A, 0)
                    end
                    if r.Dying and r.A == 0 then r.F:Destroy(); w.Rows[r.Id] = nil
                    else
                        r.X = Lerp(r.X, r.Dying and 10 or 0, k)
                        r.Y = r.Y and Lerp(r.Y, y, k) or y
                        r.F.Position = UDim2.fromOffset(11 + r.X, r.Y)
                        if not r.Dying then y = y + r.H; tw = math.max(tw, r.W); on = on + 1 end
                    end
                end
                if w.Count then w.Count.Text = on > 0 and tostring(on) or "" end
                if w.Dock then
                    colW[w.Dock] = math.max(colW[w.Dock] or 0, tw)
                    tw = math.max(tw, prev[w.Dock] or 0)
                end
                w.TW, w.TH = math.ceil(tw), y + (on > 0 and 7 or 0)
            end
            w.CW = (w.CW == 0) and w.TW or Lerp(w.CW, w.TW, k)
            w.CH = (w.CH == 0) and w.TH or Lerp(w.CH, w.TH, k)
            w.Holder.Size = UDim2.fromOffset(math.floor(w.CW + 0.5), math.floor(w.CH + 0.5))
            w.K = Lerp(w.K, 1, k)
            w.UIS.Scale = S * w.K
        end
    end
    local top, gap, margin = Inset().Y + 12, 8 * S, 14
    for side, col in pairs(self.Cols) do
        local y = top
        for _, w in ipairs(col) do
            if w.Visible and w.Dock == side then
                w.Target = Vector2.new(side == "Left" and margin or (vp.X - margin - w.CW * S), y)
                y = y + w.CH * S + gap
            end
        end
    end
    for _, w in ipairs(self.List) do
        if w.Visible and w.Target and not w.Dragging then
            if w.Enter then

                w.Enter = false
                local dx = (w.Dock == "Left" and -70) or (w.Dock == "Right" and 70) or 0
                w.Pos = Vector2.new(w.Target.X + dx * (self.S or 1), w.Target.Y)
            end
            w.Pos = w.Pos and Vector2.new(Lerp(w.Pos.X, w.Target.X, k * 0.8), Lerp(w.Pos.Y, w.Target.Y, k)) or w.Target
            w.Holder.Position = UDim2.fromOffset(math.floor(w.Pos.X + 0.5), math.floor(w.Pos.Y + 0.5))
        end
    end
    self:_StepToasts(dt, vp, S, k)
end

function HUD:_EditHandle(w)
    local b = New("TextButton", { Name = "Edit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 50, Visible = false, Parent = w.Holder })
    local st = New("UIStroke", { Color = rgb(255, 255, 255), Transparency = 0.3, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
    Corner(b, 8)
    OnTheme(function() st.Color = Mid() end, b)
    w.EditBtn = b
    b.InputBegan:Connect(function(i)
        if not IsClick(i) then return end
        w.Dragging, w.Grab = true, Vector2.new(i.Position.X, i.Position.Y) - (w.Pos or Vector2.zero)
    end)
end
function HUD:SetEditMode(v)
    self.EditMode = v == true
    for _, w in ipairs(self.List) do if w.EditBtn then w.EditBtn.Visible = self.EditMode end end
end
function HUD:_Drop(w)
    local vp = workspace.CurrentCamera.ViewportSize
    local old = w.Dock
    if old then table.remove(self.Cols[old], table.find(self.Cols[old], w)) end
    w.Dock = nil
    if w.Pos.X < 80 then w.Dock = "Left" elseif w.Pos.X + w.CW * self.S > vp.X - 80 then w.Dock = "Right" end
    if w.Dock then
        local col, idx = self.Cols[w.Dock], nil
        for n, o in ipairs(col) do if o.Visible and o.Pos and o.Pos.Y > w.Pos.Y then idx = n break end end
        table.insert(col, idx or #col + 1, w)
    else
        w.Target = w.Pos
    end
end

local function BoxSnap(w)
    local out = {}
    for _, e in ipairs(Snap(w.Holder)) do
        local o, inRow = e[1], false
        while o and o ~= w.Holder do if o.Name == "Row" then inRow = true break end o = o.Parent end
        if not inRow then table.insert(out, e) end
    end
    return out
end
function HUD:Show(name, v)
    local w = self.Widgets[name]
    if not w or (v ~= false) == w.Visible then return end
    w.Visible = v ~= false

    if w.Visible then
        w.Holder.Visible = true
        w.K = 0.92
        w.Type = 0
        if w.Pos == nil or not w.Seen then w.Enter = true end
        w.Seen = true
        w.FadeSnap = w.FadeSnap or BoxSnap(w)
        FadeList(w.FadeSnap, 1, 0)
        FadeList(w.FadeSnap, 0, 0.35)

        for _, r in pairs(w.Rows) do if not r.Dying then r.A = 0; r.X = -10; FadeList(r.Snap, 1, 0) end end
        if w.OnShow then w:OnShow() end
    else
        w.FadeSnap = w.FadeSnap or BoxSnap(w)
        local snap = w.FadeSnap
        FadeList(snap, 1, 0.18)
        for _, r in pairs(w.Rows) do FadeList(r.Snap, 1, 0.18) end
        task.delay(0.2, function() if not w.Visible then w.Holder.Visible = false end end)
    end
end
function HUD:Set(key, v) if key == "Scale" then self.Scale = v end end
function HUD:Widget(name) return self.Widgets[name] end

function HUD:_Watermark()
    local w = self:_Box("Watermark", "Right")
    w.Custom = true
    w.Bg.ClipsDescendants = true
    local bg = w.Bg
    local lglow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 17, 0.5, 0), Size = UDim2.fromOffset(42, 42),
        Image = Asset("glow.png"), ImageTransparency = 0.7, Parent = bg })
    local logo = Icon(bg, "logo", 12, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 17, 0.5, 0), ImageColor3 = rgb(255, 255, 255) })
    LogoFX(logo, 35, 7)
    local lsc = New("UIScale", { Parent = logo })
    local name = Text(bg, self.Title, 9, FW.Medium, { Position = UDim2.fromOffset(29, 0), Size = UDim2.new(0, 80, 1, 0) })
    local sub = Text(bg, self.Sub, 7, FW.Medium, { Size = UDim2.new(0, 60, 1, 0) })
    local udot = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 3), Parent = bg })
    Corner(udot)
    AGrad(udot, 45)
    local av = New("ImageLabel", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(15, 15), Parent = bg })
    Corner(av)
    local avs = Stroke(av, 0.5, 1)
    local uname = Text(bg, LocalPlayer and LocalPlayer.DisplayName or "Player", 8, FW.Medium, { Size = UDim2.new(0, 80, 1, 0) })
    OnTheme(function() local p = P(); av.BackgroundColor3 = p.Field; avs.Color = Mid(); uname.TextColor3 = p.Text end, av)
    task.spawn(function()
        pcall(function()
            av.Image = Svc("Players"):GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
        end)
    end)

    local graph = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(28, 12), AnchorPoint = Vector2.new(0, 0.5), Parent = bg })
    local bars, hist = {}, {}
    for n = 1, 14 do
        local b = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, (n - 1) * 2, 1, 0),
            Size = UDim2.new(0, 1.4, 0, 2), Parent = graph })
        AGrad(b, 90)
        bars[n], hist[n] = b, 0
    end
    local segs = {}
    for n = 1, 3 do
        local dot = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(3, 3), Parent = bg })
        Corner(dot)
        AGrad(dot, 45)
        local v = Text(bg, "", 8, FW.SemiBold, { Size = UDim2.new(0, 40, 1, 0) })
        local u = Text(bg, "", 7, FW.Medium, { Size = UDim2.new(0, 30, 1, 0) })
        segs[n] = { Dot = dot, V = v, U = u }
    end
    OnTheme(function() local p = P(); name.TextColor3 = p.Text; sub.TextColor3 = p.Dim; for _, s in ipairs(segs) do s.V.TextColor3 = p.Text; s.U.TextColor3 = p.Dim end end, name)
    local frames, acc, fps = 0, 0, 60
    local H = self
    local clock, typed = 0, nil
    function w:OnShow()

        logo.Rotation, lsc.Scale = -200, 0
        Tween(logo, 0.9, { Rotation = 0 }, Enum.EasingStyle.Quint)
        Tween(lsc, 0.7, { Scale = 1 }, Enum.EasingStyle.Back)
        lglow.ImageTransparency = 0.2
        Tween(lglow, 1.2, { ImageTransparency = 0.7 })
        typed = -6
        name.MaxVisibleGraphemes, sub.MaxVisibleGraphemes = 0, 0
    end
    function w:Step(dt)
        clock = clock + dt
        lglow.ImageColor3 = Mid()
        if not typed then lglow.ImageTransparency = 0.78 end
        if typed then
            typed = typed + dt * 30
            local n = math.max(0, math.floor(typed))
            name.MaxVisibleGraphemes = n >= #name.Text and -1 or n
            sub.MaxVisibleGraphemes = math.max(0, n - #name.Text)
            if n >= #name.Text + #sub.Text then sub.MaxVisibleGraphemes, typed = -1, nil end
        end
        frames, acc = frames + 1, acc + dt
        if acc >= 0.25 then
            fps = math.floor(frames / acc + 0.5); frames, acc = 0, 0
            table.remove(hist, 1); table.insert(hist, fps)
            local top = 30
            for _, v in ipairs(hist) do top = math.max(top, v) end
            for n, b in ipairs(bars) do
                local hgt = 2 + 10 * math.clamp(hist[n] / top, 0, 1)
                Tween(b, 0.22, { Size = UDim2.new(0, 1.4, 0, hgt), BackgroundTransparency = 0.55 - 0.55 * (n / #bars) })
            end
        end
        if (w.Next or 0) > os.clock() then return end
        w.Next = os.clock() + 0.5
        local ping = 0
        pcall(function() ping = math.floor(LocalPlayer:GetNetworkPing() * 1000 + 0.5) end)
        name.Text, sub.Text = H.Title, H.Sub
        local x = 29 + HSize(H.Title, 9).X + 6
        sub.Position = UDim2.fromOffset(x, 1)
        x = x + HSize(H.Sub, 7).X + 6
        x = x + 8
        udot.Position = UDim2.fromOffset(x, 13)
        x = x + 8
        av.Position = UDim2.fromOffset(x, 13)
        x = x + 19
        uname.Position = UDim2.fromOffset(x, 0)
        x = x + HSize(uname.Text, 8).X
        local data = { { tostring(fps), "fps" }, { tostring(ping), "ms" }, { os.date("%H:%M"), "" } }
        for n, s in ipairs(segs) do
            x = x + 8
            s.Dot.Position = UDim2.fromOffset(x, 13)
            x = x + 8
            if s.V.Text ~= data[n][1] and s.V.Text ~= "" then

                s.V.TextTransparency = 0.6
                Tween(s.V, 0.3, { TextTransparency = 0 })
            end
            s.V.Text, s.U.Text = data[n][1], data[n][2]
            s.V.Position = UDim2.fromOffset(x, 0)
            x = x + HSize(data[n][1], 8, true).X + 3
            s.U.Position = UDim2.fromOffset(x, 1)
            x = x + (data[n][2] ~= "" and HSize(data[n][2], 7).X or 0)
            if n == 1 then graph.Position = UDim2.fromOffset(x + 7, 13); x = x + 7 + 28 end
            if n == 2 then

                s.Dot.BackgroundColor3 = ping < 120 and rgb(255, 255, 255) or (ping < 250 and rgb(255, 190, 70) or rgb(255, 80, 80))
                local g = s.Dot:FindFirstChildOfClass("UIGradient")
                if g then g.Enabled = ping < 120 end
            end
        end
        w.TW, w.TH = math.ceil(x + 12), 26
    end
    return w
end

function HUD:Notify(title, text, duration)
    local p = P()
    local hgt = text and 40 or 30
    local f = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(10, hgt), Parent = self.Gui })
    local us = New("UIScale", { Scale = self.S or 1, Parent = f })
    local bg = Surface(f)
    local ic = Icon(bg, "check", 9, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(15, 13), ImageColor3 = rgb(255, 255, 255) })
    AGrad(ic, 45)
    local isc = New("UIScale", { Scale = 0, Parent = ic })
    task.delay(0.12, function() Tween(isc, 0.5, { Scale = 1 }, Enum.EasingStyle.Back) end)
    Text(bg, title, 8, FW.SemiBold, { Position = UDim2.fromOffset(26, 4), Size = UDim2.new(1, -36, 0, 18), TextColor3 = p.Text })
    local width = HSize(title, 8, true).X
    if text then
        Text(bg, text, 7, FW.Medium, { Position = UDim2.fromOffset(26, 18), Size = UDim2.new(1, -36, 0, 12), TextColor3 = p.Sub })
        width = math.max(width, HSize(text, 7).X)
    end
    local track = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = p.Track, BackgroundTransparency = p.TrackT, Position = UDim2.new(0, 11, 1, -6), Size = UDim2.new(1, -22, 0, 2), Parent = bg })
    Corner(track)
    local fill = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Size = UDim2.fromScale(1, 1), Parent = track })
    Corner(fill)
    AGrad(fill)
    width = math.max(150, math.ceil(width + 44))
    f.Size = UDim2.fromOffset(width, hgt)
    local t = { F = f, UIS = us, Fill = fill, Snap = Snap(f), W = width, H = hgt, Born = os.clock(), Dur = duration or 4, A = 0, X = 40 }
    FadeList(t.Snap, 1, 0)
    table.insert(self.Toasts, t)
    local alive = 0
    for _, x in ipairs(self.Toasts) do if not x.Dying then alive = alive + 1 end end
    if alive > 5 then for _, x in ipairs(self.Toasts) do if not x.Dying then x.Dying = true break end end end
    return t
end
function HUD:_StepToasts(dt, vp, S, k)
    local y = vp.Y - 18
    for i = #self.Toasts, 1, -1 do
        local t = self.Toasts[i]
        local e = os.clock() - t.Born
        if e >= t.Dur then t.Dying = true end
        t.Fill.Size = UDim2.fromScale(math.max(0, 1 - e / t.Dur), 1)
        local target = t.Dying and 0 or 1
        if t.A ~= target then
            t.A = math.abs(target - t.A) < 0.02 and target or Lerp(t.A, target, k)
            FadeList(t.Snap, 1 - t.A, 0)
        end
        t.X = Lerp(t.X, t.Dying and 30 or 0, k)
        t.UIS.Scale = S
        y = y - t.H * S
        t.Y = t.Y and Lerp(t.Y, y, k) or y
        t.F.Position = UDim2.fromOffset(math.floor(vp.X - 16 - t.W * S + t.X * S + 0.5), math.floor(t.Y + 0.5))
        if not t.Dying then y = y - 8 * S end
        if t.Dying and t.A == 0 then t.F:Destroy(); table.remove(self.Toasts, i) end
    end
end

function HUD:AddModule(name, _, key) self.Extra[name] = key or false end
function HUD:RemoveModule(name) self.Extra[name] = nil end
function HUD:AddKeybind(name, _, key) self.ExtraBinds[name] = key or false end
function HUD:RemoveKeybind(name) self.ExtraBinds[name] = nil end
function HUD:AddSpectator(name, since) self.Specs[name] = since or os.clock() end
function HUD:RemoveSpectator(name) self.Specs[name] = nil end
function HUD:AddCooldown(name, _, _, seconds) self.CDs[name] = self.CDs[name] or { Len = seconds or 5, Ends = 0, N = #self.CDOrder + 1 }; if not table.find(self.CDOrder, name) then table.insert(self.CDOrder, name) end end
function HUD:TriggerCooldown(name, seconds)
    local c = self.CDs[name]
    if not c then self:AddCooldown(name, nil, nil, seconds or 5); c = self.CDs[name] end
    c.Len = seconds or c.Len
    c.Ends = os.clock() + c.Len
end
function HUD:RemoveCooldown(name) self.CDs[name] = nil; local i = table.find(self.CDOrder, name); if i then table.remove(self.CDOrder, i) end end
function HUD:SaveLayout(file)
    if not writefile then return end
    local data = {}
    for _, w in ipairs(self.List) do
        local col = w.Dock and table.find(self.Cols[w.Dock], w)
        data[w.Name] = { d = w.Dock, i = col, v = w.Visible, x = w.Pos and w.Pos.X, y = w.Pos and w.Pos.Y }
    end
    pcall(function() if not isfolder(Assets.Folder) then makefolder(Assets.Folder) end end)
    writefile(file or (Assets.Folder .. "/hud.json"), HttpService:JSONEncode(data))
end
function HUD:LoadLayout(file)
    file = file or (Assets.Folder .. "/hud.json")
    if not (isfile and isfile(file)) then return end
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(file)) end)
    if not ok then return end
    self.Cols = { Left = {}, Right = {} }
    local order = {}
    for name, e in pairs(data) do
        local w = self.Widgets[name]
        if w then
            w.Dock = e.d
            if e.d then table.insert(order, { w, e.i or 99 }) elseif e.x then w.Target = Vector2.new(e.x, e.y); w.Pos = w.Target end
            self:Show(name, e.v ~= false)
        end
    end
    table.sort(order, function(a, b) return a[2] < b[2] end)
    for _, p in ipairs(order) do table.insert(self.Cols[p[1].Dock], p[1]) end
end
function HUD:Destroy()
    self.Alive = false
    for _, c in ipairs(self.Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() self.Gui:Destroy() end)
end

function Window:Indicators(o)
    if self.HUD then return self.HUD end
    o = o or {}
    pcall(function()
        local root = (gethui and gethui()) or CoreGui
        for _, d in ipairs(root:GetChildren()) do if string.sub(d.Name, 1, 8) == "MantisHUD" then d:Destroy() end end
    end)
    local H = setmetatable({ Win = self, Widgets = {}, List = {}, Cols = { Left = {}, Right = {} }, Toasts = {}, Conns = {}, Alive = true,
        Extra = {}, ExtraBinds = {}, Specs = {}, CDs = {}, CDOrder = {}, Scale = o.Scale or 1, S = 1,
        Title = o.Title or self.Title, Sub = o.Subtitle or self.Subtitle }, HUD)
    H.Gui = HudGui("MantisHUD", 9997)
    self.HUD = H
    H:_Watermark()
    local md = H:_Box("Modules", "Left", "Modules", "cube")
    local kb = H:_Box("Keybinds", "Right", "Keybinds", "keyboard")
    local sp = H:_Box("Spectators", "Right", "Spectators", "players")
    local cd = H:_Box("Cooldowns", "Right", "Cooldowns", "record")

    local acc = 0
    kb.Step = function(_, dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        local binds, mods = {}, {}
        for _, r in ipairs(self.Toggles) do
            local key
            for _, b in ipairs(self.Bindings) do if b.Row == r then key = b.Combo end end
            if r.Value and (r.Indicator or key) then mods[r.Title] = key or false end
            if r.Value and key then table.insert(binds, { Id = "t" .. r.Title, Name = r.Title, Key = key, Value = "toggle" }) end
        end
        for _, k in ipairs(self.Keybinds or {}) do
            if k.Active and k.Mode ~= "Always" and k.Indicator ~= false then mods[k.Title] = (k.Key ~= "None" and k.Key) or false end
            if k.Active and k.Key ~= "None" then table.insert(binds, { Id = "k" .. k.Title, Name = k.Title, Key = k.Key, Value = string.lower(k.Mode) }) end
        end
        for name, key in pairs(H.ExtraBinds) do table.insert(binds, { Id = "x" .. name, Name = name, Key = key or nil }) end
        for name, key in pairs(H.Extra) do mods[name] = key end
        H:_Sync(kb, binds)
        local ml = {}
        for name, key in pairs(mods) do table.insert(ml, { Id = name, Name = name, Key = key or nil }) end
        table.sort(ml, function(a, b) return a.Name < b.Name end)
        H:_Sync(md, ml)
    end

    table.insert(H.Conns, RunService.Heartbeat:Connect(function(dt) if not kb.Visible then kb.Step(kb, dt) end end))
    sp.Step = function()
        local list = {}
        for name, since in pairs(H.Specs) do
            local s = math.floor(os.clock() - since)
            table.insert(list, { Id = name, Name = name, Icon = "players", Value = string.format("%d:%02d", math.floor(s / 60), s % 60) })
        end
        table.sort(list, function(a, b) return a.Name < b.Name end)
        H:_Sync(sp, list)
    end
    cd.Step = function()
        local list = {}
        for _, name in ipairs(H.CDOrder) do
            local c = H.CDs[name]
            local left = c.Ends - os.clock()
            table.insert(list, { Id = name, Name = name, Progress = left > 0 and (1 - left / c.Len) or 1, Hot = left <= 0, Active = left <= 0,
                Value = left > 0 and string.format("( %.1fs )", left) or "( ready )" })
        end
        H:_Sync(cd, list)
    end
    local show = o.Widgets or { Watermark = true, Modules = true, Keybinds = true, Cooldowns = true }
    local n = 0
    for _, w in ipairs(H.List) do
        if show[w.Name] then
            n = n + 1
            task.delay(0.15 + n * 0.09, function() H:Show(w.Name, true) end)
        end
    end
    table.insert(H.Conns, RunService.RenderStepped:Connect(function(dt) if H.Alive then local ok, e = pcall(H._Step, H, math.min(dt, 0.1)); if not ok then warn("[Mantis HUD] " .. tostring(e)) end end end))
    local drag
    table.insert(H.Conns, UserInputService.InputChanged:Connect(function(i)
        if not IsMove(i) then return end
        for _, w in ipairs(H.List) do
            if w.Dragging then
                w.Pos = Vector2.new(i.Position.X, i.Position.Y) - w.Grab
                w.Holder.Position = UDim2.fromOffset(w.Pos.X, w.Pos.Y)
            end
        end
    end))
    table.insert(H.Conns, UserInputService.InputEnded:Connect(function(i)
        if not IsClick(i) then return end
        for _, w in ipairs(H.List) do if w.Dragging then w.Dragging = false; H:_Drop(w) end end
    end))
    table.insert(H.Conns, UserInputService.InputBegan:Connect(function(i, gp)
        if not gp and i.KeyCode == (o.EditKey or Enum.KeyCode.Insert) then H:SetEditMode(not H.EditMode) end
    end))
    return H
end

function Window:Notify(o)
    if type(o) == "string" then o = { Title = o } end
    o = o or {}
    local H = self.HUD or self:Indicators({ Widgets = {} })
    H:Notify(o.Title or "Mantis", o.Text, o.Duration)
    SafeCall(o.Callback)
end
function Mantis:Notify(o)
    if self._Window then return self._Window:Notify(o) end
    warn("[Mantis] Notify needs a window")
end

function Mantis:KeySystem(o)
    o = o or {}
    if o.Theme then Theme.Mode = o.Theme end
    if o.Accent then Theme.A1, Theme.A2 = o.Accent[1] or Theme.A1, o.Accent[2] or Theme.A2 end
    if o.AssetsURL then Assets.BaseURL = o.AssetsURL end
    local keys = type(o.Key) == "table" and o.Key or { o.Key }
    local function valid(k)
        k = string.match(tostring(k or ""), "^%s*(.-)%s*$")
        if k == "" then return false end
        if o.Check then local ok, r = pcall(o.Check, k); return ok and r == true end
        for _, v in ipairs(keys) do if k == v then return true end end
        return false
    end
    local path = Assets.Folder .. "/" .. (o.FileName or "key") .. ".txt"
    if o.SaveKey ~= false and isfile and readfile then
        local ok, saved = pcall(function() return isfile(path) and readfile(path) end)
        if ok and saved and valid(saved) then SafeCall(o.Callback, true) return true end
    end
    for _, n in ipairs({ "icons.png", "glow.png", "shadow.png", "Mantis.png" }) do Asset(n) end

    local C = { Card = rgb(14, 13, 16), Text = rgb(236, 234, 236), Sub = rgb(150, 146, 150), Dim = rgb(108, 104, 110), Field = rgb(0, 0, 0), Red = rgb(255, 92, 92) }
    local title = o.Title or "Mantis"
    local gui = HudGui("MantisKey", 10000)
    local result
    local back = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
    Tween(back, 0.5, { BackgroundTransparency = 0.55 })
    local W, H = 262, 268
    local holder = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Parent = gui })
    local us = New("UIScale", { Scale = HudScale(), Parent = holder })
    New("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(-26, -18), Size = UDim2.new(1, 52, 1, 52), Image = Asset("shadow.png"), ImageColor3 = rgb(0, 0, 0),
        ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(48, 48, 80, 80), Parent = holder })
    local card = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.Card, BackgroundTransparency = 0.04, BorderSizePixel = 0, ClipsDescendants = true, Active = true, Parent = holder })
    Corner(card, 9)
    Stroke(card, 0.92, 1)

    local glow = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.fromOffset(340, 170),
        Image = Asset("glow.png"), ImageColor3 = Theme.A1, ImageTransparency = 0.72, Parent = card })
    local glow2 = New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 1.05), Size = UDim2.fromOffset(220, 120),
        Image = Asset("glow.png"), ImageColor3 = Theme.A2, ImageTransparency = 0.82, Parent = card })
    local body = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = card })
    local function T(parent, txt, size, weight, color, props)
        local l = New("TextLabel", { BackgroundTransparency = 1, FontFace = Font.new(FONT, weight or FW.Medium), Text = txt, TextSize = size, TextColor3 = color or C.Text,
            TextXAlignment = Enum.TextXAlignment.Center, Parent = parent })
        for k, v in pairs(props or {}) do l[k] = v end
        return l
    end
    local logo = Icon(body, "logo", 22, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 30), ImageColor3 = rgb(255, 255, 255) })
    LogoFX(logo, 35, 3)
    local lsc = New("UIScale", { Scale = 0, Parent = logo })
    task.delay(0.25, function() logo.Rotation = -200; Tween(logo, 1, { Rotation = 0 }, Enum.EasingStyle.Quint); Tween(lsc, 0.8, { Scale = 1 }, Enum.EasingStyle.Back) end)
    local seq = { logo }
    seq[2] = T(body, title, 13, FW.SemiBold, C.Text, { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 16) })
    seq[3] = T(body, o.Heading or "Please log in to continue", 15, FW.Bold, C.Text, { Position = UDim2.fromOffset(0, 76), Size = UDim2.new(1, 0, 0, 20) })
    seq[4] = T(body, o.Note or "Enter your license key to unlock the script.\nYour key is remembered after the first login.", 10, FW.Medium, C.Dim,
        { Position = UDim2.fromOffset(12, 100), Size = UDim2.new(1, -24, 0, 28), LineHeight = 1.2 })

    local field = New("Frame", { Position = UDim2.fromOffset(18, 148), Size = UDim2.new(1, -36, 0, 30), BackgroundColor3 = C.Field, BackgroundTransparency = 0.55, BorderSizePixel = 0, Parent = body })
    Corner(field, 6)
    local fs = Stroke(field, 0.93, 1)

    local key = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(17, 12), Rotation = 40, Parent = field })
    local ring = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Position = UDim2.fromOffset(0, 1), Size = UDim2.fromOffset(9, 9), Parent = key })
    Corner(ring)
    AGrad(ring, 45)
    local hole = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(10, 10, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(3, 3), Parent = ring })
    Corner(hole)
    for _, p in ipairs({ { 8, 4.5, 9, 2 }, { 12.5, 6, 2, 3 }, { 15, 6, 2, 2.4 } }) do
        local b = New("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(255, 255, 255), Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[4]), Parent = key })
        AGrad(b, 45)
    end
    local box = New("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(36, 0), Size = UDim2.new(1, -46, 1, 0), FontFace = Font.new(FONT, FW.Medium), TextSize = 11,
        Text = "", PlaceholderText = o.Placeholder or "License key", PlaceholderColor3 = C.Sub, TextColor3 = C.Text, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Parent = field })
    box.Focused:Connect(function() Tween(fs, 0.2, { Color = Mid(), Transparency = 0.35 }) end)
    seq[5] = field

    local btn = Btn(body, { Position = UDim2.fromOffset(18, 186), Size = UDim2.new(1, -36, 0, 30), BackgroundTransparency = 0.55, BackgroundColor3 = C.Field })
    Corner(btn, 6)
    local bs = Stroke(btn, 0.93, 1)
    local bt = T(btn, o.ButtonText or "Login", 11, FW.SemiBold, C.Text, { Size = UDim2.fromScale(1, 1) })
    local bsc = New("UIScale", { Parent = btn })
    seq[6] = btn
    btn.MouseEnter:Connect(function() Tween(btn, 0.2, { BackgroundColor3 = rgb(255, 255, 255), BackgroundTransparency = 0.95 }); Tween(bs, 0.2, { Color = Mid(), Transparency = 0.5 }) end)
    btn.MouseLeave:Connect(function() Tween(btn, 0.2, { BackgroundColor3 = C.Field, BackgroundTransparency = 0.55 }); Tween(bs, 0.2, { Color = rgb(255, 255, 255), Transparency = 0.93 }) end)

    local help
    if o.Link then
        help = Btn(body, { Position = UDim2.fromOffset(0, 226), Size = UDim2.new(1, 0, 0, 16) })
        T(help, (o.LinkText or "Don't have a key? Click here to ") .. '<font color="' .. Hex6(Mid()) .. '">' .. (o.LinkWord or "get one") .. "</font>", 11, FW.SemiBold, C.Text,
            { RichText = true, Size = UDim2.fromScale(1, 1) })
        seq[7] = help
    end

    local seqSnap = {}
    local function stagger(show, gap)
        for n, el in ipairs(seq) do
            task.delay((show and n or (#seq - n)) * gap, function()
                if not el.Parent then return end
                local p = el.Position
                local list = seqSnap[el]
                if show then
                    FadeList(list, 1, 0)
                    el.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + 8)
                    Tween(el, 0.5, { Position = p })
                    FadeList(list, 0, 0.4)
                else
                    FadeList(list, 1, 0.22)
                    Tween(el, 0.25, { Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset - 6) })
                end
            end)
        end
    end

    local close = Btn(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.fromOffset(16, 16) })
    local ci = Icon(close, "x", 8, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = C.Dim })
    close.MouseEnter:Connect(function() Tween(ci, 0.2, { ImageColor3 = C.Text }) end)
    close.MouseLeave:Connect(function() Tween(ci, 0.2, { ImageColor3 = C.Dim }) end)

    local toast = New("Frame", { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(120, 20), BackgroundColor3 = rgb(24, 23, 27),
        BackgroundTransparency = 1, BorderSizePixel = 0, Parent = card })
    Corner(toast, 5)
    local tst = Stroke(toast, 1, 1)
    local tdot = New("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(11, 11), BackgroundTransparency = 1, Parent = toast })
    Corner(tdot)
    local tds = New("UIStroke", { Color = C.Sub, Thickness = 1.2, Transparency = 1, Parent = tdot })
    local ti = T(tdot, "i", 8, FW.Bold, C.Sub, { Size = UDim2.fromScale(1, 1), TextTransparency = 1 })
    local tt = T(toast, "", 10, FW.SemiBold, C.Text, { Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -30, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextTransparency = 1 })
    local toastId = 0
    local function say(text, kind)
        toastId = toastId + 1
        local id = toastId
        local col = kind == "ok" and Mid() or (kind == "err" and C.Red or C.Sub)
        tt.Text, ti.Text = text, kind == "ok" and "✓" or (kind == "err" and "!" or "i")
        toast.Size = UDim2.fromOffset(math.ceil(HSize(text, 10, true).X) + 34, 20)
        ti.TextColor3, tds.Color = col, col
        toast.Position = UDim2.fromOffset(10, 2)
        Tween(toast, 0.35, { Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 0.1 })
        Tween(tst, 0.35, { Transparency = 0.9 }); Tween(tt, 0.35, { TextTransparency = 0 }); Tween(ti, 0.35, { TextTransparency = 0 }); Tween(tds, 0.35, { Transparency = 0.2 })
        task.delay(2.6, function()
            if toastId ~= id or not toast.Parent then return end
            Tween(toast, 0.3, { Position = UDim2.fromOffset(10, 4), BackgroundTransparency = 1 })
            Tween(tst, 0.3, { Transparency = 1 }); Tween(tt, 0.3, { TextTransparency = 1 }); Tween(ti, 0.3, { TextTransparency = 1 }); Tween(tds, 0.3, { Transparency = 1 })
        end)
    end

    local drag = HudDrag(holder, card)
    local function shake()
        local p0 = holder.Position
        for n, dx in ipairs({ -8, 7, -5, 3, -1, 0 }) do
            task.delay((n - 1) * 0.045, function() holder.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx * us.Scale, p0.Y.Scale, p0.Y.Offset) end)
        end
    end
    local function finish(ok, instant)
        if result ~= nil then return end
        pcall(function() drag:Disconnect() end)
        FadeList(Snap(holder), 1, 0.3)
        Tween(us, 0.35, { Scale = us.Scale * 0.94 })
        Tween(back, 0.4, { BackgroundTransparency = 1 })
        task.delay(0.42, function() gui:Destroy() end)
        result = ok
        SafeCall(o.Callback, ok)
    end

    local function loading()
        stagger(false, 0.035)
        local spin = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -8), Size = UDim2.fromOffset(44, 44), BackgroundTransparency = 1, Parent = card })
        Corner(spin)
        local track = New("UIStroke", { Color = rgb(255, 255, 255), Thickness = 3, Transparency = 1, Parent = spin })
        local arcF = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = spin })
        Corner(arcF)
        local arc = New("UIStroke", { Color = rgb(255, 255, 255), Thickness = 3, Transparency = 1, Parent = arcF })
        local ag = New("UIGradient", { Color = ColorSequence.new(Theme.A1, Theme.A2), Transparency = NumberSequence.new({ KP(0, 1), KP(0.15, 0.6), KP(0.55, 0), KP(0.56, 1), KP(1, 1) }), Parent = arc })
        local ssc = New("UIScale", { Scale = 0.6, Parent = spin })
        local lt = T(card, "", 10, FW.Medium, C.Sub, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 26), Size = UDim2.fromOffset(220, 14), TextTransparency = 1 })

        local mid = Icon(spin, "logo", 16, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = rgb(255, 255, 255), ImageTransparency = 1 })
        LogoFX(mid, 35, 1.4)
        local msc = New("UIScale", { Parent = mid })
        task.delay(0.35, function() Tween(mid, 0.4, { ImageTransparency = 0 }) end)
        local mclock = 0
        local mconn = RunService.RenderStepped:Connect(function(dt) mclock = mclock + dt; msc.Scale = 1 + 0.08 * math.sin(mclock * 5) end)
        task.delay(4, function() mconn:Disconnect() end)
        local steps = o.LoadingSteps or { "Checking license...", "Connecting to " .. title .. "...", "Loading interface..." }
        task.delay(0.3, function()
            Tween(track, 0.4, { Transparency = 0.93 }); Tween(arc, 0.4, { Transparency = 0 })
            Tween(ssc, 0.6, { Scale = 1 }, Enum.EasingStyle.Back)
        end)
        local conn = RunService.RenderStepped:Connect(function(dt) ag.Rotation = (ag.Rotation + dt * 320) % 360 end)
        local step = o.StepTime or 0.65
        for n, line in ipairs(steps) do
            task.delay(0.35 + (n - 1) * step, function()
                if not lt.Parent then return end
                Tween(lt, 0.12, { TextTransparency = 1 })
                task.delay(0.13, function()
                    lt.Text = line
                    lt.Position = UDim2.new(0.5, 0, 0.5, 30)
                    Tween(lt, 0.3, { TextTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 26) })
                end)
            end)
        end
        task.delay(0.35 + #steps * step + 0.2, function() conn:Disconnect(); finish(true) end)
    end
    local busy = false
    local function submit()
        if busy or result ~= nil then return end
        bsc.Scale = 0.96; Tween(bsc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
        local k = string.match(box.Text, "^%s*(.-)%s*$")
        if k == "" then say(o.EmptyText or "License key cannot be empty!", "err"); shake(); return end
        busy = true
        bt.Text = "Checking..."
        task.spawn(function()
            local ok = valid(k)
            busy = false
            bt.Text = o.ButtonText or "Login"
            if ok then
                if o.SaveKey ~= false and writefile then
                    pcall(function() if not isfolder(Assets.Folder) then makefolder(Assets.Folder) end; writefile(path, k) end)
                end
                say(o.SuccessText or "Login successful", "ok")
                loading()
            else
                say(o.InvalidText or "Invalid license key", "err")
                Tween(fs, 0.2, { Color = C.Red, Transparency = 0.35 })
                shake()
            end
        end)
    end
    btn.MouseButton1Click:Connect(submit)
    box.FocusLost:Connect(function(enter)
        Tween(fs, 0.2, { Color = rgb(255, 255, 255), Transparency = 0.93 })
        if enter then submit() end
    end)
    if help then
        help.MouseButton1Click:Connect(function()
            local copy = setclipboard or toclipboard or (syn and syn.write_clipboard)
            if copy and pcall(copy, o.Link) then say("Link copied to clipboard", "ok") else say(o.Link, "info") end
            SafeCall(o.OnGetKey, o.Link)
        end)
    end
    close.MouseButton1Click:Connect(function() finish(false) end)

    for _, el in ipairs(seq) do seqSnap[el] = Snap(el); FadeList(seqSnap[el], 1, 0) end
    local frame = {}
    for _, e in ipairs(Snap(holder)) do
        local inSeq = false
        for _, el in ipairs(seq) do if e[1] == el or e[1]:IsDescendantOf(el) then inSeq = true break end end
        if not inSeq then table.insert(frame, e) end
    end
    FadeList(frame, 1, 0)
    holder.Position = UDim2.new(0.5, 0, 0.5, 40 * us.Scale)
    Tween(holder, 0.7, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quint)
    FadeList(frame, 0, 0.45)
    task.delay(0.2, function() stagger(true, 0.06) end)
    while result == nil do task.wait() end
    return result
end

local _create = Mantis.CreateWindow
function Mantis:CreateWindow(o)
    local w = _create(self, o)
    w:_TrackMouse()
    return w
end

return Mantis
