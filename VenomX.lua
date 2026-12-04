--[[
    VenomX UI  v2.0.0
    API-compatible with v1.0.6:
      VenomX:CreateWindow / VenomX:Notify
      Window:CreateTab -> tab:CreateSection / Button / Toggle / Slider /
                              Dropdown / Keybind / Input / Paragraph /
                              ColorPicker / StatusCard
    New: top scrollable tab bar, vx.png logo, real config save/load,
         safe GUI parenting, reload cleanup, modal dropdowns, mobile fixes.
]]

local ENV = (type(getgenv) == "function" and getgenv()) or _G

-- reload cleanup: kill the previous instance if it exposed Destroy
if ENV.__VenomXInstance and type(ENV.__VenomXInstance.Destroy) == "function" then
    pcall(function() ENV.__VenomXInstance:Destroy() end)
end

local VenomX = {}
VenomX.__index = VenomX
VenomX.Version = "2.0.0"
VenomX._Windows = {}
ENV.__VenomXInstance = VenomX

local cloneref = cloneref or function(o) return o end

local function getService(name)
    local ok, s = pcall(function() return cloneref(game:GetService(name)) end)
    if ok and s then return s end
    return game:GetService(name)
end

local Players          = getService("Players")
local TweenService     = getService("TweenService")
local UserInputService = getService("UserInputService")
local RunService       = getService("RunService")
local HttpService      = getService("HttpService")

local LocalPlayer = Players.LocalPlayer
do
    local t0 = os.clock()
    while not LocalPlayer and os.clock() - t0 < 30 do
        task.wait(0.1)
        LocalPlayer = Players.LocalPlayer
    end
end

-- ═════════════════════════════════════════════
-- LOGO ASSET
-- ═════════════════════════════════════════════
-- [url 1 | source: Chief | raw github link]
-- [url 2 | derived: standard raw.githubusercontent mapping of url 1 | not verified live]
local LOGO_URLS = {
    "https://github.com/Benjmin02/VUI/raw/refs/heads/main/D04FBAFD-101D-49BD-8A7E-DF7B02566AC4.png",
    "https://raw.githubusercontent.com/Benjmin02/VUI/main/D04FBAFD-101D-49BD-8A7E-DF7B02566AC4.png",
}
local ROOT_DIR  = "VenomX"
local ASSET_DIR = "VenomX/Assets"
local LOGO_PATH = "VenomX/Assets/vx.png"

-- ═════════════════════════════════════════════
-- THEME + HELPERS
-- ═════════════════════════════════════════════
local Theme = {
    Red = Color3.fromRGB(255,25,35), RedBright = Color3.fromRGB(255,70,75),
    RedGlow = Color3.fromRGB(255,100,105), DarkRed = Color3.fromRGB(80,0,8),
    DeepRed = Color3.fromRGB(45,0,4), Background = Color3.fromRGB(18,3,5),
    Panel = Color3.fromRGB(35,3,7), PanelHi = Color3.fromRGB(52,6,11),
    PanelElev = Color3.fromRGB(68,8,14), Input = Color3.fromRGB(28,3,6),
    White = Color3.fromRGB(255,220,220), Muted = Color3.fromRGB(255,145,150),
    Faint = Color3.fromRGB(160,90,95), Border = Color3.fromRGB(90,20,25),
    BorderHi = Color3.fromRGB(140,30,40), Success = Color3.fromRGB(56,196,96),
    Warn = Color3.fromRGB(232,158,44), Danger = Color3.fromRGB(210,44,52),
    Discord = Color3.fromRGB(88,101,242),
}
local F = {
    Title = Enum.Font.Antique, Black = Enum.Font.GothamBlack, Bold = Enum.Font.GothamBold,
    Med = Enum.Font.GothamMedium, Reg = Enum.Font.Gotham, Mono = Enum.Font.Code,
}

local HEADER_H = 56
local LOGO_W   = 64

local Conns = {}
local Guis  = {}

local function track(conn)
    Conns[#Conns + 1] = conn
    return conn
end

local function bind(signal, fn)
    return track(signal:Connect(fn))
end

local function Tween(obj, time, props, style, dir)
    local ok, tw = pcall(function()
        local t = TweenService:Create(obj,
            TweenInfo.new(time or 0.18, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
            props)
        t:Play()
        return t
    end)
    if ok then return tw end
    return nil
end

local function Corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = obj
    return c
end

local function Stroke(obj, color, tr, th)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Red
    s.Transparency = tr or 0.35
    s.Thickness = th or 1.4
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

local function Gradient(obj, c1, c2, rot)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(1, c2)})
    g.Rotation = rot or 90
    g.Parent = obj
    return g
end

local function Pad(obj, t, b, l, r)
    local p = Instance.new("UIPadding")
    p.PaddingTop = UDim.new(0, t or 0)
    p.PaddingBottom = UDim.new(0, b or 0)
    p.PaddingLeft = UDim.new(0, l or 0)
    p.PaddingRight = UDim.new(0, r or 0)
    p.Parent = obj
    return p
end

local function Label(parent, text, size, color, font, xAlign)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text or ""
    l.TextColor3 = color or Theme.White
    l.TextSize = size or 12
    l.Font = font or F.Med
    l.TextXAlignment = xAlign or Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function Frame(parent, size, pos, bg, r)
    local f = Instance.new("Frame")
    f.Size = size
    if pos then f.Position = pos end
    f.BackgroundColor3 = bg or Theme.Panel
    f.BorderSizePixel = 0
    f.Parent = parent
    if r then Corner(f, r) end
    return f
end

local function viewport()
    local cam = workspace.CurrentCamera
    if cam and cam.ViewportSize.X > 0 and cam.ViewportSize.Y > 0 then
        return cam.ViewportSize
    end
    return Vector2.new(1280, 720)
end

local function trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- ═════════════════════════════════════════════
-- FILESYSTEM + HTTP (all guarded)
-- ═════════════════════════════════════════════
local HAS_FS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function ensureFolder(path)
    if type(makefolder) ~= "function" then return end
    pcall(function()
        if type(isfolder) == "function" then
            if not isfolder(path) then makefolder(path) end
        else
            makefolder(path)
        end
    end)
end

local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 0 then return body end
    local req = (syn and syn.request) or (http and http.request) or http_request or request
        or (fluxus and fluxus.request)
    if req then
        local ok2, res = pcall(req, {Url = url, Method = "GET"})
        if ok2 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0
            and (res.StatusCode == 200 or res.Success) then
            return res.Body
        end
    end
    return nil
end

local function isPng(s)
    return type(s) == "string" and #s > 8 and s:sub(1, 8) == "\137PNG\r\n\26\n"
end

local Logo = { asset = nil, done = false, listeners = {} }

local function resolveLogoAsset()
    local fn = (type(getcustomasset) == "function" and getcustomasset)
        or (type(getsynasset) == "function" and getsynasset)
    if not fn then return nil end
    for _ = 1, 4 do
        local ok, id = pcall(fn, LOGO_PATH)
        if ok and type(id) == "string" and id ~= "" then return id end
        task.wait(0.25)
    end
    return nil
end

local function prepareLogo()
    pcall(function()
        if not HAS_FS then return end
        ensureFolder(ROOT_DIR)
        ensureFolder(ASSET_DIR)
        local have = false
        local okR, existing = pcall(function()
            if isfile(LOGO_PATH) then return readfile(LOGO_PATH) end
            return nil
        end)
        if okR and isPng(existing) then have = true end
        if not have then
            for _, url in ipairs(LOGO_URLS) do
                local body = httpGet(url)
                if isPng(body) then
                    local okW = pcall(writefile, LOGO_PATH, body)
                    if okW then
                        have = true
                        break
                    end
                end
            end
        end
        if have then Logo.asset = resolveLogoAsset() end
    end)
    Logo.done = true
    for _, fn in ipairs(Logo.listeners) do pcall(fn) end
end

task.spawn(prepareLogo)

-- logo holder: diamond fallback always visible until vx.png resolves
local function buildLogo(parent)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, 0, 1, 0)
    holder.Parent = parent

    local fb = Frame(holder, UDim2.new(0, 22, 0, 22), UDim2.new(0.5, -11, 0.5, -11), Theme.Red, 6)
    fb.Rotation = 45
    Stroke(fb, Theme.RedGlow, 0.35, 1.3)
    Frame(fb, UDim2.new(0, 7, 0, 7), UDim2.new(0.5, -3.5, 0.5, -3.5), Theme.Background, 2)

    local img = Instance.new("ImageLabel")
    img.BackgroundTransparency = 1
    img.AnchorPoint = Vector2.new(0.5, 0.5)
    img.Position = UDim2.new(0.5, 0, 0.5, 0)
    img.Size = UDim2.new(1, -14, 1, -14)
    img.ScaleType = Enum.ScaleType.Fit
    img.Visible = false
    img.ZIndex = 2
    img.Parent = holder

    local function apply()
        if Logo.asset and img.Parent then
            img.Image = Logo.asset
            img.Visible = true
            fb.Visible = false
        end
    end
    apply()
    if not Logo.asset then Logo.listeners[#Logo.listeners + 1] = apply end
    return holder
end

-- ═════════════════════════════════════════════
-- GUI PARENTING (gethui -> CoreGui -> PlayerGui)
-- ═════════════════════════════════════════════
local function getPlayerGui()
    if not LocalPlayer then return nil end
    return LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
end

local function parentCandidates()
    local list = {}
    if type(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and typeof(h) == "Instance" then list[#list + 1] = h end
    end
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then list[#list + 1] = cg end
    local pg = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then list[#list + 1] = pg end
    return list
end

local function parentToGui(gui)
    pcall(function()
        if syn and syn.protect_gui then syn.protect_gui(gui) end
    end)
    for _, p in ipairs(parentCandidates()) do
        local ok = pcall(function() gui.Parent = p end)
        if ok and gui.Parent == p then return true end
    end
    local pg = getPlayerGui()
    if pg then
        pcall(function() gui.Parent = pg end)
        return gui.Parent == pg
    end
    return false
end

local function newGui(name, order)
    local g = Instance.new("ScreenGui")
    g.Name = name
    g.ResetOnSpawn = false
    g.IgnoreGuiInset = true
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.DisplayOrder = order or 100
    parentToGui(g)
    Guis[#Guis + 1] = g
    return g
end

-- sweep leftovers from older loads (any VenomX* ScreenGui)
for _, p in ipairs(parentCandidates()) do
    pcall(function()
        for _, c in ipairs(p:GetChildren()) do
            if c:IsA("ScreenGui") and c.Name:sub(1, 6) == "VenomX" then c:Destroy() end
        end
    end)
end

-- ═════════════════════════════════════════════
-- DROPDOWN OVERLAY (topmost, single-open)
-- ═════════════════════════════════════════════
local DropdownGui
local ActiveDropdownClose = nil

local function ensureDropdownGui()
    if DropdownGui and DropdownGui.Parent then return DropdownGui end
    DropdownGui = newGui("VenomXDropdowns", 10001)
    return DropdownGui
end

local function closeAnyActiveDropdown()
    if ActiveDropdownClose then
        local fn = ActiveDropdownClose
        ActiveDropdownClose = nil
        pcall(fn)
    end
end

-- ═════════════════════════════════════════════
-- NOTIFICATIONS
-- ═════════════════════════════════════════════
local NotifyGui, NotifyList

local function ensureNotifyHolder()
    if NotifyGui and NotifyGui.Parent and NotifyList and NotifyList.Parent then return end
    NotifyGui = newGui("VenomXNotifications", 10000)
    NotifyList = Instance.new("Frame")
    NotifyList.BackgroundTransparency = 1
    NotifyList.AnchorPoint = Vector2.new(1, 0)
    NotifyList.Position = UDim2.new(1, -18, 0, 18)
    NotifyList.Size = UDim2.new(0, 320, 1, -36)
    NotifyList.Parent = NotifyGui
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
    layout.Parent = NotifyList
end

function VenomX:Notify(opts)
    opts = opts or {}
    local ok, err = pcall(function()
        ensureNotifyHolder()
        local title = tostring(opts.Title or "Notification")
        local content = tostring(opts.Content or "")
        local dur = tonumber(opts.Duration) or 5
        local accent = opts.Accent or Theme.Red

        local cards = {}
        for _, c in ipairs(NotifyList:GetChildren()) do
            if c:IsA("Frame") then cards[#cards + 1] = c end
        end
        if #cards >= 6 then cards[1]:Destroy() end

        local card = Instance.new("Frame")
        card.Size = UDim2.new(1, 0, 0, 66)
        card.BackgroundColor3 = Theme.DeepRed
        card.BackgroundTransparency = 0.05
        card.BorderSizePixel = 0
        card.ClipsDescendants = true
        card.Parent = NotifyList
        Corner(card, 10)
        Stroke(card, accent, 0.35, 1.4)
        Frame(card, UDim2.new(0, 3, 1, -16), UDim2.new(0, 8, 0, 8), accent, 2)

        local t = Label(card, title, 13, Theme.White, F.Black)
        t.Position = UDim2.new(0, 20, 0, 8)
        t.Size = UDim2.new(1, -28, 0, 16)
        t.TextTruncate = Enum.TextTruncate.AtEnd

        local c = Label(card, content, 11, Theme.Muted, F.Reg)
        c.TextYAlignment = Enum.TextYAlignment.Top
        c.TextWrapped = true
        c.Position = UDim2.new(0, 20, 0, 26)
        c.Size = UDim2.new(1, -30, 0, 34)

        local prog = Frame(card, UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 1, -2), accent, 1)
        prog.BackgroundTransparency = 0.4

        card.Position = UDim2.new(1, 40, 0, 0)
        Tween(card, 0.32, {Position = UDim2.new(0, 0, 0, 0)})
        Tween(prog, dur, {Size = UDim2.new(0, 0, 0, 2), BackgroundTransparency = 1}, Enum.EasingStyle.Linear)
        task.delay(dur, function()
            if not card.Parent then return end
            Tween(card, 0.25, {Position = UDim2.new(1, 40, 0, 0)})
            task.wait(0.28)
            pcall(function() card:Destroy() end)
        end)
    end)
    if not ok then warn("[VenomX] Notify failed: " .. tostring(err)) end
end

-- ═════════════════════════════════════════════
-- LOADING SCREEN (blocking, always self-destroys)
-- ═════════════════════════════════════════════
local function ShowLoadingScreen(title, subtitle)
    local gui = newGui("VenomXLoading", 9999)
    local bg = Frame(gui, UDim2.new(1, 0, 1, 0), nil, Theme.Background, 0)
    Gradient(bg, Color3.fromRGB(45, 0, 4), Color3.fromRGB(6, 0, 1), 90)

    local cw = math.min(480, viewport().X - 20)
    local cwrap = Instance.new("Frame")
    cwrap.AnchorPoint = Vector2.new(0.5, 0.5)
    cwrap.Position = UDim2.new(0.5, 0, 0.5, 0)
    cwrap.Size = UDim2.new(0, cw, 0, 270)
    cwrap.BackgroundTransparency = 1
    cwrap.Parent = bg

    local lbox = Frame(cwrap, UDim2.new(0, 76, 0, 76), UDim2.new(0.5, -38, 0, 10), Color3.fromRGB(8, 0, 2), 18)
    lbox.ClipsDescendants = true
    Stroke(lbox, Theme.RedGlow, 0.3, 2)
    buildLogo(lbox)

    local word = tostring(title or "VENOMX")
    local lw = math.clamp(math.floor((cw - 20) / math.max(#word, 1)), 12, 34)
    local th = Instance.new("Frame")
    th.BackgroundTransparency = 1
    th.Position = UDim2.new(0, 0, 0, 104)
    th.Size = UDim2.new(1, 0, 0, 44)
    th.Parent = cwrap
    local lay = Instance.new("UIListLayout")
    lay.FillDirection = Enum.FillDirection.Horizontal
    lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
    lay.VerticalAlignment = Enum.VerticalAlignment.Center
    lay.Padding = UDim.new(0, 1)
    lay.Parent = th
    for i = 1, #word do
        local l = Instance.new("TextLabel")
        l.BackgroundTransparency = 1
        l.Size = UDim2.new(0, lw, 1, 0)
        l.Text = string.sub(word, i, i)
        l.TextColor3 = Theme.Red
        l.TextStrokeColor3 = Color3.fromRGB(100, 0, 0)
        l.TextStrokeTransparency = 0.2
        l.TextSize = math.floor(lw * 1.15)
        l.Font = F.Title
        l.TextTransparency = 1
        l.LayoutOrder = i
        l.Parent = th
        task.delay(0.04 * i, function()
            if l.Parent then Tween(l, 0.35, {TextTransparency = 0}) end
        end)
    end

    local sub = Label(cwrap, subtitle or "INTERFACE SUITE", 12, Theme.Muted, F.Bold, Enum.TextXAlignment.Center)
    sub.Position = UDim2.new(0, 0, 0, 156)
    sub.Size = UDim2.new(1, 0, 0, 16)

    local barW = math.min(320, cw - 40)
    local barBg = Frame(cwrap, UDim2.new(0, barW, 0, 4), UDim2.new(0.5, -barW / 2, 0, 196), Theme.DarkRed, 2)
    barBg.BackgroundTransparency = 0.4
    local barFill = Frame(barBg, UDim2.new(0, 0, 1, 0), nil, Theme.Red, 2)
    local barG = Gradient(barFill, Theme.Red, Theme.RedGlow, 0)
    local status = Label(cwrap, "Initializing", 10, Theme.Faint, F.Mono, Enum.TextXAlignment.Center)
    status.Position = UDim2.new(0, 0, 0, 212)
    status.Size = UDim2.new(1, 0, 0, 12)

    local shim = -0.6
    local conn = RunService.Heartbeat:Connect(function(dt)
        shim = shim + dt * 1.4
        if shim > 1.4 then shim = -0.6 end
        barG.Offset = Vector2.new(shim, 0)
    end)

    pcall(function()
        local steps = {
            {0.3, "Loading modules"},
            {0.6, "Fetching assets"},
            {0.85, "Preparing interface"},
            {1, "Ready"},
        }
        for i, s in ipairs(steps) do
            Tween(barFill, 0.3, {Size = UDim2.new(s[1], 0, 1, 0)})
            status.Text = s[2]
            if i == 2 then
                local t0 = os.clock()
                while not Logo.done and os.clock() - t0 < 4 do task.wait(0.05) end
            end
            task.wait(0.35)
        end
        Tween(bg, 0.45, {BackgroundTransparency = 1})
        for _, d in ipairs(cwrap:GetDescendants()) do
            if d:IsA("TextLabel") then
                Tween(d, 0.35, {TextTransparency = 1, TextStrokeTransparency = 1})
            elseif d:IsA("ImageLabel") then
                Tween(d, 0.35, {ImageTransparency = 1})
            elseif d:IsA("Frame") then
                Tween(d, 0.35, {BackgroundTransparency = 1})
            elseif d:IsA("UIStroke") then
                Tween(d, 0.35, {Transparency = 1})
            end
        end
        task.wait(0.5)
    end)

    conn:Disconnect()
    pcall(function() gui:Destroy() end)
end

-- ═════════════════════════════════════════════
-- KEY SYSTEM
-- ═════════════════════════════════════════════
local function ShowKeySystem(cfg, onSuccess)
    local keys = {}
    if type(cfg.Key) == "table" then
        for _, k in ipairs(cfg.Key) do keys[#keys + 1] = tostring(k) end
    elseif cfg.Key ~= nil then
        keys[1] = tostring(cfg.Key)
    end
    local function valid(txt)
        txt = trim(txt)
        for _, k in ipairs(keys) do
            if txt == k then return true end
        end
        return false
    end

    local keyFile = cfg.FileName and (cfg.FileName .. ".key") or nil
    if cfg.SaveKey and keyFile and HAS_FS then
        local ok, saved = pcall(function()
            if isfile(keyFile) then return readfile(keyFile) end
            return nil
        end)
        if ok and saved and valid(saved) then
            task.defer(onSuccess)
            return
        end
    end

    local gui = newGui("VenomXKeySystem", 9998)
    local dim = Frame(gui, UDim2.new(1, 0, 1, 0), nil, Color3.new(0, 0, 0), 0)
    dim.BackgroundTransparency = 0.45
    local box = Frame(dim, UDim2.new(0, 400, 0, 240), UDim2.new(0.5, -200, 0.5, -120), Theme.Background, 18)
    Gradient(box, Color3.fromRGB(60, 0, 6), Theme.Background, 90)
    Stroke(box, Theme.Red, 0.3, 1.6)

    local title = Label(box, cfg.Title or "VenomX Hub", 22, Theme.Red, F.Title, Enum.TextXAlignment.Center)
    title.Position = UDim2.new(0, 0, 0, 16)
    title.Size = UDim2.new(1, 0, 0, 28)
    title.TextStrokeColor3 = Color3.fromRGB(100, 0, 0)
    title.TextStrokeTransparency = 0.2

    local sub = Label(box, cfg.Subtitle or "Key System", 11, Theme.Muted, F.Bold, Enum.TextXAlignment.Center)
    sub.Position = UDim2.new(0, 0, 0, 46)
    sub.Size = UDim2.new(1, 0, 0, 14)

    local note = Label(box, cfg.Note or "", 11, Theme.Faint, F.Reg, Enum.TextXAlignment.Center)
    note.Position = UDim2.new(0, 20, 0, 74)
    note.Size = UDim2.new(1, -40, 0, 44)
    note.TextWrapped = true

    local input = Instance.new("TextBox")
    input.Position = UDim2.new(0, 20, 0, 128)
    input.Size = UDim2.new(1, -40, 0, 36)
    input.BackgroundColor3 = Theme.Input
    input.BorderSizePixel = 0
    input.Text = ""
    input.PlaceholderText = "Enter your key..."
    input.PlaceholderColor3 = Theme.Faint
    input.TextColor3 = Theme.White
    input.TextSize = 13
    input.Font = F.Med
    input.ClearTextOnFocus = false
    input.Parent = box
    Corner(input, 8)
    local iSt = Stroke(input, Theme.Border, 0.3, 1.2)
    bind(input.Focused, function() iSt.Color = Theme.Red; iSt.Transparency = 0 end)
    bind(input.FocusLost, function() iSt.Color = Theme.Border; iSt.Transparency = 0.3 end)

    local status = Label(box, "", 10, Theme.Faint, F.Mono, Enum.TextXAlignment.Center)
    status.Position = UDim2.new(0, 0, 0, 168)
    status.Size = UDim2.new(1, 0, 0, 12)

    local submit = Instance.new("TextButton")
    submit.Position = UDim2.new(0, 20, 0, 186)
    submit.Size = UDim2.new(1, -40, 0, 38)
    submit.BackgroundColor3 = Theme.Red
    submit.BackgroundTransparency = 0.15
    submit.BorderSizePixel = 0
    submit.Text = "SUBMIT"
    submit.TextColor3 = Theme.White
    submit.TextSize = 14
    submit.Font = F.Black
    submit.AutoButtonColor = false
    submit.Parent = box
    Corner(submit, 10)
    Stroke(submit, Theme.Red, 0.1, 1.3)
    bind(submit.MouseEnter, function() Tween(submit, 0.15, {BackgroundTransparency = 0}) end)
    bind(submit.MouseLeave, function() Tween(submit, 0.15, {BackgroundTransparency = 0.15}) end)

    local finished = false
    local function fadeOut()
        if finished then return end
        finished = true
        Tween(dim, 0.3, {BackgroundTransparency = 1})
        for _, d in ipairs(box:GetDescendants()) do
            if d:IsA("TextBox") then
                Tween(d, 0.25, {BackgroundTransparency = 1, TextTransparency = 1})
            elseif d:IsA("TextLabel") or d:IsA("TextButton") then
                Tween(d, 0.25, {TextTransparency = 1, BackgroundTransparency = 1})
            elseif d:IsA("Frame") then
                Tween(d, 0.25, {BackgroundTransparency = 1})
            elseif d:IsA("UIStroke") then
                Tween(d, 0.25, {Transparency = 1})
            end
        end
        task.wait(0.3)
        pcall(function() gui:Destroy() end)
        onSuccess()
    end

    local function submitKey()
        if finished then return end
        if valid(input.Text) then
            status.Text = "Access granted."
            status.TextColor3 = Theme.Success
            if cfg.SaveKey and keyFile and HAS_FS then
                pcall(writefile, keyFile, trim(input.Text))
            end
            task.wait(0.4)
            fadeOut()
        else
            status.Text = "Invalid key."
            status.TextColor3 = Theme.Danger
            Tween(box, 0.06, {Position = UDim2.new(0.5, -195, 0.5, -120)})
            task.wait(0.05)
            Tween(box, 0.06, {Position = UDim2.new(0.5, -205, 0.5, -120)})
            task.wait(0.05)
            Tween(box, 0.08, {Position = UDim2.new(0.5, -200, 0.5, -120)})
        end
    end
    bind(submit.MouseButton1Click, function() task.spawn(submitKey) end)
    bind(input.FocusLost, function(enter)
        if enter then task.spawn(submitKey) end
    end)
end

-- ═════════════════════════════════════════════
-- DRAG / RESIZE / SCREEN CLAMP
-- ═════════════════════════════════════════════
local function clampToScreen(root)
    local vp = viewport()
    local sz = root.AbsoluteSize
    if sz.X > vp.X - 8 or sz.Y > vp.Y - 8 then
        root.Size = UDim2.fromOffset(math.min(sz.X, vp.X - 8), math.min(sz.Y, vp.Y - 8))
        sz = root.AbsoluteSize
    end
    local pos = root.AbsolutePosition
    local x = math.clamp(pos.X, -sz.X + 90, vp.X - 90)
    local y = math.clamp(pos.Y, 0, vp.Y - 48)
    root.Position = UDim2.fromOffset(x, y)
end

local function makeDraggable(handle, target, lockRef)
    local state = { moved = false }
    local dragging, tracked, startPt, startAbs = false, nil, nil, nil

    bind(handle.InputBegan, function(input)
        if lockRef and lockRef.locked then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        dragging = true
        tracked = input
        startPt = input.Position
        startAbs = target.AbsolutePosition
        state.moved = false
    end)

    bind(UserInputService.InputChanged, function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
        if t == Enum.UserInputType.Touch and input ~= tracked then return end
        local dx = input.Position.X - startPt.X
        local dy = input.Position.Y - startPt.Y
        if math.abs(dx) + math.abs(dy) > 4 then state.moved = true end
        local vp = viewport()
        local sz = target.AbsoluteSize
        local x = math.clamp(startAbs.X + dx, -sz.X + 90, vp.X - 90)
        local y = math.clamp(startAbs.Y + dy, 0, vp.Y - 48)
        target.Position = UDim2.fromOffset(x, y)
    end)

    bind(UserInputService.InputEnded, function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 then
            dragging = false
            tracked = nil
        elseif t == Enum.UserInputType.Touch and input == tracked then
            dragging = false
            tracked = nil
        end
    end)
    return state
end

local function makeResizable(handle, target, minW, minH)
    local active, tracked, startPt, startSize = false, nil, nil, nil

    bind(handle.InputBegan, function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        active = true
        tracked = input
        startPt = input.Position
        startSize = target.AbsoluteSize
    end)

    bind(UserInputService.InputChanged, function(input)
        if not active then return end
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseMovement and t ~= Enum.UserInputType.Touch then return end
        if t == Enum.UserInputType.Touch and input ~= tracked then return end
        local vp = viewport()
        local pos = target.AbsolutePosition
        local nw = math.clamp(startSize.X + (input.Position.X - startPt.X), minW, math.max(minW, vp.X - pos.X))
        local nh = math.clamp(startSize.Y + (input.Position.Y - startPt.Y), minH, math.max(minH, vp.Y - pos.Y))
        target.Size = UDim2.fromOffset(nw, nh)
    end)

    bind(UserInputService.InputEnded, function(input)
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseButton1 then
            active = false
            tracked = nil
        elseif t == Enum.UserInputType.Touch and input == tracked then
            active = false
            tracked = nil
        end
    end)
end

-- horizontal drag helper for sliders (disables page scroll while held, for touch)
local function attachDrag(hitbox, scroll, onMove)
    local dragging, tracked = false, nil
    bind(hitbox.InputBegan, function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
        dragging = true
        tracked = input
        if scroll then scroll.ScrollingEnabled = false end
        onMove(input.Position.X)
    end)
    bind(UserInputService.InputChanged, function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.MouseMovement or (t == Enum.UserInputType.Touch and input == tracked) then
            onMove(input.Position.X)
        end
    end)
    bind(UserInputService.InputEnded, function(input)
        local t = input.UserInputType
        if (t == Enum.UserInputType.MouseButton1 and dragging) or (t == Enum.UserInputType.Touch and input == tracked) then
            dragging = false
            tracked = nil
            if scroll then scroll.ScrollingEnabled = true end
        end
    end)
end

-- ═════════════════════════════════════════════
-- WINDOW SHELL
-- ═════════════════════════════════════════════
local function headerButton(parent, text, xRight, textSize, hoverBg, hoverTx, hoverSt)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 28, 0, 28)
    b.Position = UDim2.new(1, -xRight, 0.5, -14)
    b.BackgroundColor3 = Theme.PanelElev
    b.BackgroundTransparency = 0.25
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = Theme.Muted
    b.TextSize = textSize or 14
    b.Font = F.Bold
    b.AutoButtonColor = false
    b.Parent = parent
    Corner(b, 6)
    local st = Stroke(b, Theme.Border, 0.4, 1)
    local hbg = hoverBg or Theme.DarkRed
    local htx = hoverTx or Theme.Red
    local hst = hoverSt or Theme.Red
    bind(b.MouseEnter, function()
        Tween(b, 0.13, {BackgroundColor3 = hbg, TextColor3 = htx})
        Tween(st, 0.13, {Color = hst, Transparency = 0})
    end)
    bind(b.MouseLeave, function()
        Tween(b, 0.13, {BackgroundColor3 = Theme.PanelElev, TextColor3 = Theme.Muted})
        Tween(st, 0.13, {Color = Theme.Border, Transparency = 0.4})
    end)
    return b, st
end

local function makeShell(host, cfg, isDetached, tabName)
    local vp = viewport()
    local w = isDetached and math.clamp(vp.X - 120, 260, 480) or math.clamp(vp.X - 80, 340, 680)
    local h = isDetached and math.clamp(vp.Y - 140, 220, 460) or math.clamp(vp.Y - 90, 300, 520)

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.BackgroundTransparency = 1
    root.BorderSizePixel = 0
    root.Size = UDim2.fromOffset(w, h)
    root.Position = UDim2.fromOffset(math.floor((vp.X - w) / 2), math.floor((vp.Y - h) / 2))
    root.Parent = host

    local glow = Frame(root, UDim2.new(1, 24, 1, 24), UDim2.new(0, -12, 0, -12), Theme.DeepRed, 20)
    glow.BackgroundTransparency = 0.6
    local glow2 = Frame(root, UDim2.new(1, 10, 1, 10), UDim2.new(0, -5, 0, -5), Theme.DarkRed, 16)
    glow2.BackgroundTransparency = 0.75

    local shell = Frame(root, UDim2.new(1, 0, 1, 0), nil, Theme.Background, 18)
    shell.Active = true
    shell.ClipsDescendants = true
    Gradient(shell, Color3.fromRGB(45, 0, 4), Color3.fromRGB(10, 0, 2), 90)
    Stroke(shell, Theme.Red, 0.4, 1.5)

    local header = Frame(shell, UDim2.new(1, 0, 0, HEADER_H), nil, Theme.Panel, 0)
    header.BackgroundTransparency = 0.45
    Gradient(header, Color3.fromRGB(90, 0, 8), Color3.fromRGB(35, 0, 5), 90)

    -- darker logo area, top-left, always present
    local logoBox = Frame(header, UDim2.new(0, LOGO_W, 1, 0), nil, Color3.fromRGB(8, 0, 2), 0)
    logoBox.BackgroundTransparency = 0.1
    logoBox.ClipsDescendants = true
    buildLogo(logoBox)
    local sep = Frame(header, UDim2.new(0, 1, 1, -18), UDim2.new(0, LOGO_W, 0, 9), Theme.BorderHi, 0)
    sep.BackgroundTransparency = 0.4

    local accent = Frame(shell, UDim2.new(1, -40, 0, 2), UDim2.new(0, 20, 0, 0), Theme.Red, 1)
    local accG = Gradient(accent, Theme.DarkRed, Theme.RedGlow, 0)
    accG.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.DarkRed),
        ColorSequenceKeypoint.new(0.5, Theme.RedGlow),
        ColorSequenceKeypoint.new(1, Theme.DarkRed),
    })

    local rightW = isDetached and 112 or 150
    local title = Label(header, cfg.Name or "VenomX Window", 16, Theme.Red, F.Title)
    title.Position = UDim2.new(0, LOGO_W + 12, 0, 9)
    title.Size = UDim2.new(1, -(LOGO_W + 12 + rightW), 0, 20)
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.TextStrokeColor3 = Color3.fromRGB(100, 0, 0)
    title.TextStrokeTransparency = 0.2

    local subBase = isDetached and (tostring(tabName) .. " • DETACHED") or tostring(cfg.LoadingSubtitle or "VENOMX UI")
    local pillDot = Frame(header, UDim2.new(0, 6, 0, 6), UDim2.new(0, LOGO_W + 12, 0, 36), Theme.Success, 3)
    local sub = Label(header, subBase .. " • Idle", 9, Theme.Faint, F.Bold)
    sub.Position = UDim2.new(0, LOGO_W + 24, 0, 31)
    sub.Size = UDim2.new(1, -(LOGO_W + 24 + rightW), 0, 16)
    sub.TextTruncate = Enum.TextTruncate.AtEnd

    local closeBtn = headerButton(header, "X", 38, 13, Theme.Danger, Theme.White, Theme.Danger)
    local colBtn = headerButton(header, "−", 70, 18, Theme.PanelHi, Theme.White, Theme.BorderHi)

    local detachBtn, gearBtn, tabBar
    if not isDetached then
        detachBtn = headerButton(header, "⧉", 102, 13)
        gearBtn = headerButton(header, "⚙", 134, 14)

        tabBar = Instance.new("ScrollingFrame")
        tabBar.Name = "TabBar"
        tabBar.BackgroundColor3 = Theme.Panel
        tabBar.BackgroundTransparency = 0.35
        tabBar.BorderSizePixel = 0
        tabBar.ScrollBarThickness = 3
        tabBar.ScrollBarImageColor3 = Theme.Red
        tabBar.ScrollBarImageTransparency = 0.2
        tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
        tabBar.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
        tabBar.Parent = shell
        Corner(tabBar, 10)
        local tl = Instance.new("UIListLayout")
        tl.Padding = UDim.new(0, 6)
        tl.SortOrder = Enum.SortOrder.LayoutOrder
        tl.Parent = tabBar
        Pad(tabBar, 4, 6, 6, 6)
    end

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.BackgroundTransparency = 1
    content.BorderSizePixel = 0
    content.ClipsDescendants = true
    content.Size = UDim2.new(1, -16, 1, -(HEADER_H + 64))
    content.Position = UDim2.new(0, 8, 0, HEADER_H + 54)
    content.Parent = shell

    local hs = UserInputService.TouchEnabled and 44 or 24
    local resize = Instance.new("TextButton")
    resize.Name = "Resize"
    resize.Size = UDim2.new(0, hs, 0, hs)
    resize.Position = UDim2.new(1, -hs - 2, 1, -hs - 2)
    resize.BackgroundColor3 = Theme.PanelElev
    resize.BackgroundTransparency = 0.3
    resize.BorderSizePixel = 0
    resize.Text = "◢"
    resize.TextColor3 = Theme.Red
    resize.TextSize = 16
    resize.Font = F.Bold
    resize.AutoButtonColor = false
    resize.ZIndex = 100
    resize.Active = true
    resize.Parent = shell
    Corner(resize, 6)
    Stroke(resize, Theme.BorderHi, 0.35, 1)

    return {
        Root = root, Shell = shell, Header = header, TabBar = tabBar, Content = content,
        Resize = resize, CloseBtn = closeBtn, ColBtn = colBtn, DetachBtn = detachBtn,
        GearBtn = gearBtn, PillDot = pillDot, Sub = sub, SubBase = subBase,
        Width = w, Height = h,
    }
end

-- ═════════════════════════════════════════════
-- ELEMENTS
-- ═════════════════════════════════════════════
local function nextOrder(tab)
    tab._n = tab._n + 1
    return tab._n
end

local function createRow(tab, height)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -12, 0, height or 38)
    row.BackgroundColor3 = Theme.Panel
    row.BackgroundTransparency = 0.35
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder(tab)
    row.Parent = tab.Content
    Corner(row, 8)
    local st = Stroke(row, Theme.Border, 0.5, 1)
    return row, st
end

local function CreateSection(self, name)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, -12, 0, 24)
    holder.LayoutOrder = nextOrder(self)
    holder.Parent = self.Content
    Frame(holder, UDim2.new(0, 3, 0, 12), UDim2.new(0, 2, 0.5, -6), Theme.Red, 2)
    local lbl = Label(holder, tostring(name or "Section"), 11, Theme.Red, F.Black)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.Size = UDim2.new(1, -12, 1, 0)
    return { Set = function(_, n) lbl.Text = tostring(n) end, Instance = holder }
end

local function CreateButton(self, opts)
    opts = opts or {}
    local row, st = createRow(self, 38)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = row
    local lbl = Label(row, tostring(opts.Name or "Button"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.Size = UDim2.new(1, -40, 1, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.ZIndex = 2
    local arrow = Label(row, "→", 14, Theme.Red, F.Black, Enum.TextXAlignment.Right)
    arrow.Position = UDim2.new(1, -34, 0, 0)
    arrow.Size = UDim2.new(0, 24, 1, 0)
    arrow.ZIndex = 2
    bind(btn.MouseEnter, function()
        Tween(row, 0.13, {BackgroundColor3 = Theme.PanelHi, BackgroundTransparency = 0.1})
        Tween(st, 0.13, {Color = Theme.Red, Transparency = 0.1})
    end)
    bind(btn.MouseLeave, function()
        Tween(row, 0.13, {BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.35})
        Tween(st, 0.13, {Color = Theme.Border, Transparency = 0.5})
    end)
    bind(btn.MouseButton1Click, function()
        if opts.Callback then task.spawn(opts.Callback) end
    end)
    return { Set = function(_, n) lbl.Text = tostring(n) end, Instance = row }
end

local function CreateToggle(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 42)
    local hasDesc = opts.Description ~= nil and opts.Description ~= ""
    local lbl = Label(row, tostring(opts.Name or "Toggle"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, hasDesc and 6 or 0)
    lbl.Size = UDim2.new(1, -90, 0, hasDesc and 16 or 42)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    if hasDesc then
        local d = Label(row, tostring(opts.Description), 9.5, Theme.Faint, F.Reg)
        d.Position = UDim2.new(0, 14, 0, 23)
        d.Size = UDim2.new(1, -90, 0, 12)
        d.TextTruncate = Enum.TextTruncate.AtEnd
    end
    local track = Frame(row, UDim2.new(0, 40, 0, 22), UDim2.new(1, -54, 0.5, -11), Theme.Input, 11)
    local trackSt = Stroke(track, Theme.Border, 0.3, 1)
    local knob = Frame(track, UDim2.new(0, 16, 0, 16), UDim2.new(0, 3, 0.5, -8), Theme.Faint, 8)
    local click = Instance.new("TextButton")
    click.Size = UDim2.new(1, 0, 1, 0)
    click.BackgroundTransparency = 1
    click.Text = ""
    click.Parent = row

    local default = opts.CurrentValue == true
    local value = default
    local saved = win:_saved(opts.Flag, "boolean")
    if saved ~= nil then value = saved end

    local function render(animate)
        local t = animate and 0.2 or 0
        if value then
            Tween(track, t, {BackgroundColor3 = Theme.DarkRed})
            Tween(knob, t, {Position = UDim2.new(0, 21, 0.5, -8), BackgroundColor3 = Theme.Red})
            Tween(trackSt, t, {Color = Theme.Red, Transparency = 0})
        else
            Tween(track, t, {BackgroundColor3 = Theme.Input})
            Tween(knob, t, {Position = UDim2.new(0, 3, 0.5, -8), BackgroundColor3 = Theme.Faint})
            Tween(trackSt, t, {Color = Theme.Border, Transparency = 0.3})
        end
    end
    local function commit()
        if opts.Callback then task.spawn(opts.Callback, value) end
        win:_storeFlag(opts.Flag, value)
    end
    render(false)

    bind(click.MouseButton1Click, function()
        value = not value
        render(true)
        commit()
    end)

    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if type(v) == "boolean" then
                value = v
                render(true)
                commit()
            end
        end }
    end
    if saved ~= nil and saved ~= default then
        task.defer(function()
            if opts.Callback then task.spawn(opts.Callback, value) end
        end)
    end

    return {
        Set = function(_, v) value = v == true; render(true); win:_storeFlag(opts.Flag, value) end,
        Get = function(_) return value end,
        Instance = row,
    }
end

local function CreateSlider(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 58)
    local range = opts.Range or {0, 100}
    local lo = tonumber(range[1]) or 0
    local hi = tonumber(range[2]) or 100
    if hi <= lo then hi = lo + 1 end
    local inc = tonumber(opts.Increment) or 1
    if inc <= 0 then inc = 1 end
    local suffix = tostring(opts.Suffix or "")

    local function snap(v)
        v = math.floor((v - lo) / inc + 0.5) * inc + lo
        v = math.clamp(v, lo, hi)
        return tonumber(string.format("%.6g", v)) or v
    end

    local default = snap(tonumber(opts.CurrentValue) or lo)
    local value = default
    local saved = win:_saved(opts.Flag, "number")
    if saved ~= nil then value = snap(saved) end

    local lbl = Label(row, tostring(opts.Name or "Slider"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 6)
    lbl.Size = UDim2.new(1, -90, 0, 16)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local val = Label(row, "", 11, Theme.Red, F.Bold, Enum.TextXAlignment.Right)
    val.Position = UDim2.new(1, -84, 0, 6)
    val.Size = UDim2.new(0, 70, 0, 16)
    local barBg = Frame(row, UDim2.new(1, -28, 0, 6), UDim2.new(0, 14, 0, 34), Theme.Input, 3)
    local fill = Frame(barBg, UDim2.new(0, 0, 1, 0), nil, Theme.Red, 3)
    Gradient(fill, Theme.DarkRed, Theme.Red, 0)
    local knob = Frame(barBg, UDim2.new(0, 12, 0, 12), UDim2.new(0, -6, 0.5, -6), Theme.White, 6)
    Stroke(knob, Theme.Red, 0.2, 1.2)

    local function render()
        local a = math.clamp((value - lo) / (hi - lo), 0, 1)
        Tween(fill, 0.08, {Size = UDim2.new(a, 0, 1, 0)})
        Tween(knob, 0.08, {Position = UDim2.new(a, -6, 0.5, -6)})
        val.Text = tostring(value) .. suffix
    end
    local function commit()
        if opts.Callback then task.spawn(opts.Callback, value) end
        win:_storeFlag(opts.Flag, value)
    end
    render()

    local hitbox = Instance.new("TextButton")
    hitbox.Size = UDim2.new(1, 0, 0, 36)
    hitbox.Position = UDim2.new(0, 0, 0.5, -18)
    hitbox.BackgroundTransparency = 1
    hitbox.Text = ""
    hitbox.Parent = barBg

    attachDrag(hitbox, self.Content, function(x)
        local w = barBg.AbsoluteSize.X
        if w <= 0 then return end
        local a = math.clamp((x - barBg.AbsolutePosition.X) / w, 0, 1)
        local nv = snap(lo + (hi - lo) * a)
        if nv ~= value then
            value = nv
            render()
            commit()
        end
    end)

    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if type(v) == "number" then
                value = snap(v)
                render()
                commit()
            end
        end }
    end
    if saved ~= nil and snap(saved) ~= default then
        task.defer(function()
            if opts.Callback then task.spawn(opts.Callback, value) end
        end)
    end

    return {
        Set = function(_, v) value = snap(tonumber(v) or lo); render(); win:_storeFlag(opts.Flag, value) end,
        Get = function(_) return value end,
        Instance = row,
    }
end

local function CreateDropdown(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 40)
    local options = {}
    for _, o in ipairs(opts.Options or {}) do options[#options + 1] = tostring(o) end

    local function contains(v)
        for _, o in ipairs(options) do
            if o == v then return true end
        end
        return false
    end

    local startOpt = opts.CurrentOption
    if type(startOpt) == "table" then startOpt = startOpt[1] end
    local default = startOpt ~= nil and tostring(startOpt) or options[1]
    local selected = default
    local saved = win:_saved(opts.Flag, "string")
    if saved ~= nil and contains(saved) then selected = saved end

    local lbl = Label(row, tostring(opts.Name or "Dropdown"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.Size = UDim2.new(1, -150, 1, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local current = Label(row, tostring(selected or "—"), 11, Theme.Red, F.Bold, Enum.TextXAlignment.Right)
    current.Position = UDim2.new(1, -146, 0, 0)
    current.Size = UDim2.new(0, 106, 1, 0)
    current.TextTruncate = Enum.TextTruncate.AtEnd
    local chev = Label(row, "▼", 10, Theme.Muted, F.Bold, Enum.TextXAlignment.Right)
    chev.Position = UDim2.new(1, -32, 0, 0)
    chev.Size = UDim2.new(0, 22, 1, 0)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = row

    local popup, catcher = nil, nil
    local function closePopup()
        if popup then pcall(function() popup:Destroy() end); popup = nil end
        if catcher then pcall(function() catcher:Destroy() end); catcher = nil end
        if ActiveDropdownClose == closePopup then ActiveDropdownClose = nil end
    end

    local function commit()
        if opts.Callback then task.spawn(opts.Callback, selected) end
        win:_storeFlag(opts.Flag, selected)
    end

    local function openPopup()
        closeAnyActiveDropdown()
        if #options == 0 then return end
        local holder = ensureDropdownGui()
        local btnPos = btn.AbsolutePosition
        local btnSize = btn.AbsoluteSize
        local vp = viewport()

        catcher = Instance.new("TextButton")
        catcher.Size = UDim2.new(1, 0, 1, 0)
        catcher.BackgroundTransparency = 1
        catcher.Text = ""
        catcher.AutoButtonColor = false
        catcher.ZIndex = 1
        catcher.Parent = holder
        catcher.MouseButton1Click:Connect(closePopup)

        local itemH, padH = 28, 8
        local contentH = #options * (itemH + 2) + padH
        local maxH = math.min(contentH, 6 * (itemH + 2) + padH)
        local spaceBelow = vp.Y - (btnPos.Y + btnSize.Y) - 8
        local spaceAbove = btnPos.Y - 8
        local goUp = spaceBelow < maxH and spaceAbove > spaceBelow
        local avail = goUp and spaceAbove or spaceBelow
        local pH = math.max(itemH + padH + 2, math.min(maxH, avail))
        local pW = btnSize.X
        local x = math.clamp(btnPos.X, 4, math.max(4, vp.X - pW - 4))
        local y
        if goUp then y = btnPos.Y - pH - 4 else y = btnPos.Y + btnSize.Y + 4 end

        popup = Instance.new("ScrollingFrame")
        popup.Name = "VenomXDropdownPopup"
        popup.Size = UDim2.new(0, pW, 0, pH)
        popup.Position = UDim2.new(0, x, 0, y)
        popup.BackgroundColor3 = Theme.PanelElev
        popup.BorderSizePixel = 0
        popup.ScrollBarThickness = 4
        popup.ScrollBarImageColor3 = Theme.Red
        popup.ScrollBarImageTransparency = 0.3
        popup.CanvasSize = UDim2.new(0, 0, 0, contentH)
        popup.ScrollingDirection = Enum.ScrollingDirection.Y
        popup.ClipsDescendants = true
        popup.ZIndex = 2
        popup.Parent = holder
        Corner(popup, 8)
        Stroke(popup, Theme.Red, 0.15, 1.4)
        Pad(popup, 4, 4, 4, 4)
        local pl = Instance.new("UIListLayout")
        pl.Padding = UDim.new(0, 2)
        pl.SortOrder = Enum.SortOrder.LayoutOrder
        pl.Parent = popup

        for i, opt in ipairs(options) do
            local r = Instance.new("TextButton")
            r.Size = UDim2.new(1, 0, 0, itemH)
            r.BackgroundColor3 = Theme.Input
            r.BackgroundTransparency = (opt == selected) and 0.4 or 1
            r.BorderSizePixel = 0
            r.Text = ""
            r.AutoButtonColor = false
            r.LayoutOrder = i
            r.ZIndex = 3
            r.Parent = popup
            Corner(r, 6)
            local l = Label(r, opt, 11, (opt == selected) and Theme.Red or Theme.Muted, F.Med)
            l.Position = UDim2.new(0, 10, 0, 0)
            l.Size = UDim2.new(1, -20, 1, 0)
            l.TextTruncate = Enum.TextTruncate.AtEnd
            l.ZIndex = 4
            r.MouseEnter:Connect(function()
                Tween(r, 0.1, {BackgroundTransparency = 0})
                Tween(l, 0.1, {TextColor3 = Theme.White})
            end)
            r.MouseLeave:Connect(function()
                Tween(r, 0.1, {BackgroundTransparency = (opt == selected) and 0.4 or 1})
                Tween(l, 0.1, {TextColor3 = (opt == selected) and Theme.Red or Theme.Muted})
            end)
            r.MouseButton1Click:Connect(function()
                selected = opt
                current.Text = opt
                closePopup()
                commit()
            end)
        end
        ActiveDropdownClose = closePopup
    end

    bind(btn.MouseButton1Click, function()
        if popup then closePopup() else openPopup() end
    end)
    bind(win._Gui.Destroying, closePopup)

    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if type(v) == "string" and contains(v) then
                selected = v
                current.Text = v
                commit()
            end
        end }
    end
    if saved ~= nil and contains(saved) and saved ~= default then
        task.defer(function()
            if opts.Callback then task.spawn(opts.Callback, selected) end
        end)
    end

    return {
        Set = function(_, v) selected = tostring(v); current.Text = selected; win:_storeFlag(opts.Flag, selected) end,
        Get = function(_) return selected end,
        Refresh = function(_, newOptions)
            options = {}
            for _, o in ipairs(newOptions or {}) do options[#options + 1] = tostring(o) end
            if not contains(selected) then selected = options[1] end
            current.Text = tostring(selected or "—")
        end,
        Instance = row,
    }
end

local function CreateKeybind(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 38)
    local current = tostring(opts.CurrentKeybind or "None")
    local saved = win:_saved(opts.Flag, "string")
    if saved ~= nil then current = saved end
    local listening = false

    local lbl = Label(row, tostring(opts.Name or "Keybind"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.Size = UDim2.new(1, -110, 1, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local keyBox = Instance.new("TextButton")
    keyBox.Size = UDim2.new(0, 78, 0, 24)
    keyBox.Position = UDim2.new(1, -90, 0.5, -12)
    keyBox.BackgroundColor3 = Theme.Input
    keyBox.BorderSizePixel = 0
    keyBox.Text = current
    keyBox.TextColor3 = Theme.Red
    keyBox.TextSize = 11
    keyBox.Font = F.Black
    keyBox.AutoButtonColor = false
    keyBox.Parent = row
    Corner(keyBox, 6)
    Stroke(keyBox, Theme.Border, 0.3, 1)

    bind(keyBox.MouseButton1Click, function()
        listening = true
        keyBox.Text = "..."
        keyBox.TextColor3 = Theme.Muted
    end)

    bind(UserInputService.InputBegan, function(input, gp)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if listening then
            listening = false
            local kc = input.KeyCode
            if kc == Enum.KeyCode.Escape then
                -- cancel, keep current
            elseif kc == Enum.KeyCode.Backspace or kc == Enum.KeyCode.Delete then
                current = "None"
                win:_storeFlag(opts.Flag, current)
                if opts.OnChanged then task.spawn(opts.OnChanged, current) end
            elseif kc ~= Enum.KeyCode.Unknown then
                current = kc.Name
                win:_storeFlag(opts.Flag, current)
                if opts.OnChanged then task.spawn(opts.OnChanged, current) end
            end
            keyBox.Text = current
            keyBox.TextColor3 = Theme.Red
            return
        end
        if gp then return end
        if current ~= "None" and input.KeyCode.Name == current then
            if opts.Callback then task.spawn(opts.Callback, current) end
        end
    end)

    -- config load sets the key only; it never fires the action callback
    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if type(v) == "string" then
                current = v
                keyBox.Text = v
            end
        end }
    end

    return {
        Set = function(_, k) current = tostring(k); keyBox.Text = current; win:_storeFlag(opts.Flag, current) end,
        Get = function(_) return current end,
        Instance = row,
    }
end

local function CreateInput(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 40)
    local default = tostring(opts.CurrentValue or "")
    local saved = win:_saved(opts.Flag, "string")

    local lbl = Label(row, tostring(opts.Name or "Input"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.Size = UDim2.new(0.45, -14, 1, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0.55, -20, 0, 26)
    box.Position = UDim2.new(0.45, 0, 0.5, -13)
    box.BackgroundColor3 = Theme.Input
    box.BorderSizePixel = 0
    box.Text = saved ~= nil and saved or default
    box.PlaceholderText = tostring(opts.Placeholder or "...")
    box.PlaceholderColor3 = Theme.Faint
    box.TextColor3 = Theme.White
    box.TextSize = 11
    box.Font = F.Med
    box.ClearTextOnFocus = false
    box.ClipsDescendants = true
    box.Parent = row
    Corner(box, 6)
    local bst = Stroke(box, Theme.Border, 0.3, 1)
    bind(box.Focused, function() Tween(bst, 0.1, {Color = Theme.Red, Transparency = 0}) end)
    bind(box.FocusLost, function(enter)
        Tween(bst, 0.1, {Color = Theme.Border, Transparency = 0.3})
        if opts.Callback then task.spawn(opts.Callback, box.Text, enter) end
        win:_storeFlag(opts.Flag, box.Text)
    end)

    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if type(v) == "string" then
                box.Text = v
                if opts.Callback then task.spawn(opts.Callback, v, false) end
            end
        end }
    end
    if saved ~= nil and saved ~= default then
        task.defer(function()
            if opts.Callback then task.spawn(opts.Callback, box.Text, false) end
        end)
    end

    return {
        Set = function(_, v) box.Text = tostring(v) end,
        Get = function(_) return box.Text end,
        Instance = row,
    }
end

local function CreateParagraph(self, opts)
    opts = opts or {}
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -12, 0, 0)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = Theme.Panel
    row.BackgroundTransparency = 0.35
    row.BorderSizePixel = 0
    row.LayoutOrder = nextOrder(self)
    row.Parent = self.Content
    Corner(row, 8)
    Stroke(row, Theme.Border, 0.5, 1)
    Pad(row, 8, 10, 14, 14)
    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 4)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.Parent = row

    local t = Label(row, tostring(opts.Title or "Info"), 12, Theme.Red, F.Bold)
    t.Size = UDim2.new(1, 0, 0, 14)
    t.LayoutOrder = 1
    local c = Label(row, tostring(opts.Content or ""), 10.5, Theme.Muted, F.Reg)
    c.TextYAlignment = Enum.TextYAlignment.Top
    c.TextWrapped = true
    c.Size = UDim2.new(1, 0, 0, 0)
    c.AutomaticSize = Enum.AutomaticSize.Y
    c.LayoutOrder = 2
    return {
        SetTitle = function(_, v) t.Text = tostring(v) end,
        SetContent = function(_, v) c.Text = tostring(v) end,
        Set = function(_, v) c.Text = tostring(v) end,
        Instance = row,
    }
end

local function CreateColorPicker(self, opts)
    opts = opts or {}
    local win = self._window
    local row = createRow(self, 38)
    row.ClipsDescendants = true
    local default = typeof(opts.CurrentColor) == "Color3" and opts.CurrentColor or Theme.Red
    local color = default
    local saved = win:_saved(opts.Flag, "Color3")
    if saved ~= nil then color = saved end

    local lbl = Label(row, tostring(opts.Name or "Color"), 12, Theme.White, F.Bold)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.Size = UDim2.new(1, -70, 0, 38)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local swatch = Frame(row, UDim2.new(0, 26, 0, 22), UDim2.new(1, -40, 0, 8), color, 5)
    Stroke(swatch, Theme.Border, 0.4, 1)
    local head = Instance.new("TextButton")
    head.Size = UDim2.new(1, 0, 0, 38)
    head.BackgroundTransparency = 1
    head.Text = ""
    head.Parent = row

    local channels = { R = math.floor(color.R * 255 + 0.5), G = math.floor(color.G * 255 + 0.5), B = math.floor(color.B * 255 + 0.5) }
    local setters = {}
    local function commit()
        color = Color3.fromRGB(channels.R, channels.G, channels.B)
        swatch.BackgroundColor3 = color
        if opts.Callback then task.spawn(opts.Callback, color) end
        win:_storeFlag(opts.Flag, color)
    end

    for i, ch in ipairs({"R", "G", "B"}) do
        local y = 44 + (i - 1) * 26
        local nm = Label(row, ch, 10, Theme.Faint, F.Black)
        nm.Position = UDim2.new(0, 14, 0, y)
        nm.Size = UDim2.new(0, 14, 0, 16)
        local num = Label(row, tostring(channels[ch]), 10, Theme.Red, F.Bold, Enum.TextXAlignment.Right)
        num.Position = UDim2.new(1, -46, 0, y)
        num.Size = UDim2.new(0, 32, 0, 16)
        local bar = Frame(row, UDim2.new(1, -106, 0, 6), UDim2.new(0, 34, 0, y + 5), Theme.Input, 3)
        local fill = Frame(bar, UDim2.new(channels[ch] / 255, 0, 1, 0), nil, Theme.Red, 3)
        local hit = Instance.new("TextButton")
        hit.Size = UDim2.new(1, 0, 0, 22)
        hit.Position = UDim2.new(0, 0, 0.5, -11)
        hit.BackgroundTransparency = 1
        hit.Text = ""
        hit.Parent = bar
        local function show()
            fill.Size = UDim2.new(channels[ch] / 255, 0, 1, 0)
            num.Text = tostring(channels[ch])
        end
        setters[ch] = show
        attachDrag(hit, self.Content, function(x)
            local w = bar.AbsoluteSize.X
            if w <= 0 then return end
            local a = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
            channels[ch] = math.floor(a * 255 + 0.5)
            show()
            commit()
        end)
    end

    local expanded = false
    bind(head.MouseButton1Click, function()
        expanded = not expanded
        Tween(row, 0.18, {Size = UDim2.new(1, -12, 0, expanded and (38 + 3 * 26 + 8) or 38)})
    end)

    if opts.Flag then
        win._Elements[opts.Flag] = { apply = function(v)
            if typeof(v) == "Color3" then
                channels.R = math.floor(v.R * 255 + 0.5)
                channels.G = math.floor(v.G * 255 + 0.5)
                channels.B = math.floor(v.B * 255 + 0.5)
                for _, s in pairs(setters) do s() end
                commit()
            end
        end }
    end
    if saved ~= nil and saved ~= default then
        task.defer(function()
            if opts.Callback then task.spawn(opts.Callback, color) end
        end)
    end

    return {
        Set = function(_, c)
            if typeof(c) ~= "Color3" then return end
            channels.R = math.floor(c.R * 255 + 0.5)
            channels.G = math.floor(c.G * 255 + 0.5)
            channels.B = math.floor(c.B * 255 + 0.5)
            for _, s in pairs(setters) do s() end
            color = c
            swatch.BackgroundColor3 = c
            win:_storeFlag(opts.Flag, c)
        end,
        Get = function(_) return color end,
        Instance = row,
    }
end

local function CreateStatusCard(self, opts)
    opts = opts or {}
    local row = createRow(self, 68)
    local head = Label(row, tostring(opts.Title or "STATUS"), 9, Theme.Faint, F.Black)
    head.Position = UDim2.new(0, 14, 0, 8)
    head.Size = UDim2.new(1, -28, 0, 10)
    local val = Label(row, tostring(opts.Value or "Ready"), 12, Theme.White, F.Med)
    val.Position = UDim2.new(0, 14, 0, 22)
    val.Size = UDim2.new(1, -100, 0, 16)
    val.TextTruncate = Enum.TextTruncate.AtEnd
    local counter = Label(row, tostring(opts.Counter or ""), 11, Theme.Faint, F.Mono, Enum.TextXAlignment.Right)
    counter.Position = UDim2.new(1, -100, 0, 22)
    counter.Size = UDim2.new(0, 86, 0, 16)
    local bg = Frame(row, UDim2.new(1, -28, 0, 3), UDim2.new(0, 14, 1, -12), Theme.Input, 2)
    local fill = Frame(bg, UDim2.new(0, 0, 1, 0), nil, Theme.Red, 2)
    Gradient(fill, Theme.DarkRed, Theme.RedGlow, 0)
    return {
        Set = function(_, v, pct, cnt)
            if v then val.Text = tostring(v) end
            if cnt then counter.Text = tostring(cnt) end
            if pct then Tween(fill, 0.15, {Size = UDim2.new(math.clamp(pct / 100, 0, 1), 0, 1, 0)}) end
        end,
        Instance = row,
    }
end

-- ═════════════════════════════════════════════
-- WINDOW CLASS
-- ═════════════════════════════════════════════
local Window = {}
Window.__index = Window

local function applyLayout(w)
    local s = w._Shell
    local bar, content = s.TabBar, s.Content
    local layout = bar:FindFirstChildOfClass("UIListLayout")
    local top = (w._TabPos == "top")
    if top then
        bar.Position = UDim2.new(0, 8, 0, HEADER_H + 6)
        bar.Size = UDim2.new(1, -16, 0, 42)
        bar.ScrollingDirection = Enum.ScrollingDirection.X
        bar.CanvasSize = UDim2.new(0, 0, 0, 0)
        bar.AutomaticCanvasSize = Enum.AutomaticSize.X
        layout.FillDirection = Enum.FillDirection.Horizontal
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        content.Position = UDim2.new(0, 8, 0, HEADER_H + 54)
        content.Size = UDim2.new(1, -16, 1, -(HEADER_H + 64))
    else
        bar.Position = UDim2.new(0, 8, 0, HEADER_H + 6)
        bar.Size = UDim2.new(0, 124, 1, -(HEADER_H + 16))
        bar.ScrollingDirection = Enum.ScrollingDirection.Y
        bar.CanvasSize = UDim2.new(0, 0, 0, 0)
        bar.AutomaticCanvasSize = Enum.AutomaticSize.Y
        layout.FillDirection = Enum.FillDirection.Vertical
        layout.VerticalAlignment = Enum.VerticalAlignment.Top
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
        content.Position = UDim2.new(0, 140, 0, HEADER_H + 6)
        content.Size = UDim2.new(1, -148, 1, -(HEADER_H + 16))
    end
    for _, t in ipairs(w._Tabs) do
        local b = t._Btn
        if top then
            b.AutomaticSize = Enum.AutomaticSize.X
            b.Size = UDim2.new(0, 0, 0, 32)
            b.TextXAlignment = Enum.TextXAlignment.Center
            t._Pad.PaddingLeft = UDim.new(0, 14)
            t._Pad.PaddingRight = UDim.new(0, 14)
        else
            b.AutomaticSize = Enum.AutomaticSize.None
            b.Size = UDim2.new(1, -6, 0, 34)
            b.TextXAlignment = Enum.TextXAlignment.Left
            t._Pad.PaddingLeft = UDim.new(0, 12)
            t._Pad.PaddingRight = UDim.new(0, 8)
        end
    end
end

local function revealTab(w, tab)
    local bar = w._Shell and w._Shell.TabBar
    if not bar or not tab._Btn.Parent then return end
    pcall(function()
        local b = tab._Btn
        if w._TabPos == "top" then
            local rel = b.AbsolutePosition.X - bar.AbsolutePosition.X + bar.CanvasPosition.X
            local target = rel - (bar.AbsoluteSize.X - b.AbsoluteSize.X) / 2
            local maxX = math.max(0, bar.AbsoluteCanvasSize.X - bar.AbsoluteSize.X)
            Tween(bar, 0.2, {CanvasPosition = Vector2.new(math.clamp(target, 0, maxX), 0)})
        else
            local rel = b.AbsolutePosition.Y - bar.AbsolutePosition.Y + bar.CanvasPosition.Y
            local target = rel - (bar.AbsoluteSize.Y - b.AbsoluteSize.Y) / 2
            local maxY = math.max(0, bar.AbsoluteCanvasSize.Y - bar.AbsoluteSize.Y)
            Tween(bar, 0.2, {CanvasPosition = Vector2.new(0, math.clamp(target, 0, maxY))})
        end
    end)
end

local function activateTab(self, tab)
    for _, t in ipairs(self._Tabs) do
        local active = (t == tab)
        if not self._Detached[t] then t.Page.Visible = active end
        Tween(t._Btn, 0.14, {
            BackgroundTransparency = active and 0 or 1,
            BackgroundColor3 = active and Theme.DarkRed or Theme.PanelElev,
            TextColor3 = active and Theme.Red or Theme.Muted,
        })
        Tween(t._BtnSt, 0.14, {Transparency = active and 0 or 1})
    end
    self._ActiveTab = tab
    if self._Hint then self._Hint.Visible = self._Detached[tab] ~= nil end
    revealTab(self, tab)
end

function Window:CreateTab(name, icon, short)
    name = tostring(name or "Tab")
    local tab = {
        _window = self, _name = name, _icon = icon,
        _short = short or string.upper(string.sub(name, 1, 1)),
        _n = 0,
    }

    local page = Instance.new("Frame")
    page.Name = "Page_" .. name
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.ClipsDescendants = true
    page.Parent = self._Shell.Content

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 6
    scroll.ScrollBarImageColor3 = Theme.Red
    scroll.ScrollBarImageTransparency = 0.4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    scroll.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
    scroll.Parent = page
    Pad(scroll, 6, 6, 6, 12)
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    tab.Content = scroll
    tab.Page = page

    local btn = Instance.new("TextButton")
    btn.BackgroundColor3 = Theme.PanelElev
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.Text = name
    btn.TextColor3 = Theme.Muted
    btn.TextSize = 12
    btn.Font = F.Bold
    btn.AutoButtonColor = false
    btn.LayoutOrder = #self._Tabs + 1
    btn.Parent = self._Shell.TabBar
    Corner(btn, 8)
    tab._Btn = btn
    tab._Pad = Pad(btn, 0, 0, 14, 14)
    tab._BtnSt = Stroke(btn, Theme.Red, 1, 1)

    self._Tabs[#self._Tabs + 1] = tab

    bind(btn.MouseButton1Click, function() activateTab(self, tab) end)
    bind(btn.MouseEnter, function()
        if self._ActiveTab ~= tab then Tween(btn, 0.1, {BackgroundTransparency = 0.6}) end
    end)
    bind(btn.MouseLeave, function()
        if self._ActiveTab ~= tab then Tween(btn, 0.1, {BackgroundTransparency = 1}) end
    end)

    tab.Select = function() activateTab(self, tab) end
    tab.CreateSection = CreateSection
    tab.CreateButton = CreateButton
    tab.CreateToggle = CreateToggle
    tab.CreateSlider = CreateSlider
    tab.CreateDropdown = CreateDropdown
    tab.CreateKeybind = CreateKeybind
    tab.CreateInput = CreateInput
    tab.CreateParagraph = CreateParagraph
    tab.CreateColorPicker = CreateColorPicker
    tab.CreateStatusCard = CreateStatusCard

    applyLayout(self)
    if #self._Tabs == 1 then
        task.defer(function()
            if not self._Destroyed then activateTab(self, tab) end
        end)
    end
    return tab
end

function Window:SelectTab(name)
    for _, t in ipairs(self._Tabs) do
        if t._name == name then activateTab(self, t) return true end
    end
    return false
end

-- ── detach a tab into its own floating window ──
function Window:_detachTab(tab)
    if not tab then return end
    if self._Detached[tab] then
        self._Detached[tab].Gui.Enabled = true
        return
    end
    local gui = newGui("VenomXDetached_" .. (tab._name:gsub("%s+", "_")), 101)
    local parts = makeShell(gui, {Name = tab._name}, true, tab._name)
    local root, shell, header, content = parts.Root, parts.Shell, parts.Header, parts.Content
    content.Position = UDim2.new(0, 8, 0, HEADER_H + 6)
    content.Size = UDim2.new(1, -16, 1, -(HEADER_H + 14))

    local lockState = { locked = false }
    local lockBtn, lkSt = headerButton(header, "🔓", 102, 13)
    bind(lockBtn.MouseButton1Click, function()
        lockState.locked = not lockState.locked
        lockBtn.Text = lockState.locked and "🔒" or "🔓"
        if lockState.locked then
            Tween(lockBtn, 0.12, {BackgroundColor3 = Theme.DarkRed, TextColor3 = Theme.Red})
            Tween(lkSt, 0.12, {Color = Theme.Red, Transparency = 0})
        else
            Tween(lockBtn, 0.12, {BackgroundColor3 = Theme.PanelElev, TextColor3 = Theme.Muted})
            Tween(lkSt, 0.12, {Color = Theme.Border, Transparency = 0.4})
        end
    end)

    local originalParent = tab.Page.Parent
    tab.Page.Parent = content
    tab.Page.Size = UDim2.new(1, 0, 1, 0)
    tab.Page.Position = UDim2.new(0, 0, 0, 0)
    tab.Page.Visible = true

    makeDraggable(header, root, lockState)
    makeResizable(parts.Resize, root, 260, 180)

    self._Detached[tab] = { Gui = gui, Root = root }
    if self._ActiveTab == tab and self._Hint then self._Hint.Visible = true end

    bind(parts.CloseBtn.MouseButton1Click, function()
        if self._Detached[tab] == nil then return end
        tab.Page.Parent = originalParent
        tab.Page.Size = UDim2.new(1, 0, 1, 0)
        tab.Page.Position = UDim2.new(0, 0, 0, 0)
        tab.Page.Visible = (tab == self._ActiveTab)
        self._Detached[tab] = nil
        if self._Hint then self._Hint.Visible = false end
        pcall(function() gui:Destroy() end)
    end)

    local col = false
    local lastSize = root.AbsoluteSize
    bind(parts.ColBtn.MouseButton1Click, function()
        col = not col
        if col then
            lastSize = root.AbsoluteSize
            content.Visible = false
            parts.Resize.Visible = false
            Tween(root, 0.2, {Size = UDim2.fromOffset(lastSize.X, HEADER_H)})
            parts.ColBtn.Text = "+"
        else
            Tween(root, 0.2, {Size = UDim2.fromOffset(lastSize.X, lastSize.Y)})
            task.delay(0.1, function()
                content.Visible = true
                parts.Resize.Visible = true
            end)
            parts.ColBtn.Text = "−"
        end
    end)
end

-- ── settings popup (tab bar position, close behaviour) ──
function Window:_openSettings()
    local s = self._Shell
    if s._Settings and s._Settings.Parent then
        s._SettingsCatcher:Destroy()
        s._Settings:Destroy()
        s._Settings = nil
        return
    end
    local catcher = Instance.new("TextButton")
    catcher.Size = UDim2.new(1, 0, 1, 0)
    catcher.BackgroundTransparency = 1
    catcher.Text = ""
    catcher.AutoButtonColor = false
    catcher.ZIndex = 98
    catcher.Parent = s.Shell

    local popup = Frame(s.Shell, UDim2.new(0, 214, 0, 128), UDim2.new(1, -224, 0, HEADER_H + 6), Theme.PanelElev, 10)
    Stroke(popup, Theme.Red, 0.3, 1.2)
    s._Settings = popup
    s._SettingsCatcher = catcher

    local function closeAll()
        pcall(function() catcher:Destroy() end)
        pcall(function() popup:Destroy() end)
        s._Settings = nil
    end
    catcher.MouseButton1Click:Connect(closeAll)

    local function segRow(y, title, optList, currentVal, onPick)
        local t = Label(popup, title, 9, Theme.Faint, F.Black)
        t.Position = UDim2.new(0, 12, 0, y)
        t.Size = UDim2.new(1, -24, 0, 12)
        local buttons = {}
        local function paint()
            for key, b in pairs(buttons) do
                local on = (key == currentVal)
                b.BackgroundColor3 = on and Theme.DarkRed or Theme.Input
                b.BackgroundTransparency = on and 0.1 or 0.4
                b.TextColor3 = on and Theme.Red or Theme.Muted
            end
        end
        for i, opt in ipairs(optList) do
            local b = Instance.new("TextButton")
            b.Size = UDim2.new(0.5, -15, 0, 26)
            b.Position = UDim2.new((i - 1) * 0.5, i == 1 and 12 or 3, 0, y + 16)
            b.BorderSizePixel = 0
            b.Text = opt.label
            b.TextSize = 11
            b.Font = F.Bold
            b.AutoButtonColor = false
            b.Parent = popup
            Corner(b, 6)
            Stroke(b, Theme.Border, 0.4, 1)
            buttons[opt.key] = b
            b.MouseButton1Click:Connect(function()
                currentVal = opt.key
                paint()
                onPick(opt.key)
            end)
        end
        paint()
    end

    segRow(10, "TAB BAR", {{key = "top", label = "Top"}, {key = "side", label = "Side"}}, self._TabPos, function(k)
        self._TabPos = k
        applyLayout(self)
        self:_storeFlag("__ui_tabpos", k)
        if self._ActiveTab then revealTab(self, self._ActiveTab) end
    end)
    segRow(68, "CLOSE BUTTON", {{key = "blob", label = "Blob"}, {key = "close", label = "Close"}}, self._CloseMode, function(k)
        self._CloseMode = k
        self:_storeFlag("__ui_close", k)
    end)

    for _, d in ipairs(popup:GetDescendants()) do
        if d:IsA("GuiObject") then d.ZIndex = 101 end
    end
    popup.ZIndex = 100
end

-- ── minimize / restore ──
function Window:Minimize()
    local s = self._Shell
    if not self._Visible or self._Destroyed then return end
    self._Visible = false
    closeAnyActiveDropdown()
    s.Root.Visible = false
    if self._Blob then self._Blob.Visible = true end
end

function Window:Restore()
    local s = self._Shell
    if self._Visible or self._Destroyed then return end
    self._Visible = true
    if self._Blob then self._Blob.Visible = false end
    s.Root.Visible = true
    pcall(function() clampToScreen(s.Root) end)
end

function Window:Toggle()
    if self._Visible then self:Minimize() else self:Restore() end
end

function Window:Notify(opts) VenomX:Notify(opts) end

function Window:_setPill(state, color)
    if self._PulseConn then
        self._PulseConn:Disconnect()
        self._PulseConn = nil
    end
    local s = self._Shell
    local c = color or Theme.Success
    s.PillDot.BackgroundColor3 = c
    s.Sub.Text = s.SubBase .. " • " .. tostring(state)
    if state == "Building" or state == "Working" then
        local t = 0
        self._PulseConn = bind(RunService.Heartbeat, function(dt)
            t = t + dt
            s.PillDot.BackgroundColor3 = c:Lerp(Theme.White, 0.5 + math.sin(t * 5) * 0.5)
        end)
    end
end

-- ── flags / config ──
function Window:_saved(flag, typeName)
    if not flag then return nil end
    local v = self._Flags[flag]
    if v ~= nil and typeof(v) == typeName then return v end
    return nil
end

function Window:_storeFlag(flag, value)
    if not flag then return end
    self._Flags[flag] = value
    self:_queueSave()
end

function Window:_queueSave()
    if not self._ConfigPath or self._Loading or self._Destroyed then return end
    self._SaveToken = (self._SaveToken or 0) + 1
    local tk = self._SaveToken
    task.delay(0.8, function()
        if tk == self._SaveToken then self:_saveConfigNow() end
    end)
end

function Window:_loadConfig()
    local path = self._ConfigPath
    if not path or not HAS_FS then return end
    local ok, raw = pcall(function()
        if isfile(path) then return readfile(path) end
        return nil
    end)
    if not ok or type(raw) ~= "string" or raw == "" then return end
    local ok2, dec = pcall(function() return HttpService:JSONDecode(raw) end)
    if not ok2 or type(dec) ~= "table" then return end
    for k, v in pairs(dec) do
        if type(v) == "table" and type(v.__c3) == "table" then
            local r, g, b = tonumber(v.__c3[1]), tonumber(v.__c3[2]), tonumber(v.__c3[3])
            if r and g and b then self._Flags[k] = Color3.new(r, g, b) end
        else
            self._Flags[k] = v
        end
    end
end

function Window:_saveConfigNow()
    if not self._ConfigPath or not HAS_FS then return false end
    local out = {}
    for k, v in pairs(self._Flags) do
        if typeof(v) == "Color3" then
            out[k] = { __c3 = { v.R, v.G, v.B } }
        else
            out[k] = v
        end
    end
    local ok, enc = pcall(function() return HttpService:JSONEncode(out) end)
    if not ok then return false end
    if self._ConfigFolder then ensureFolder(self._ConfigFolder) end
    local ok2 = pcall(writefile, self._ConfigPath, enc)
    return ok2
end

function Window:SaveConfiguration()
    return self:_saveConfigNow()
end

function Window:LoadConfiguration()
    self._Loading = true
    self:_loadConfig()
    for flag, e in pairs(self._Elements) do
        local v = self._Flags[flag]
        if v ~= nil then pcall(e.apply, v) end
    end
    self._Loading = false
end

function Window:Destroy()
    if self._Destroyed then return end
    pcall(function() self:_saveConfigNow() end)
    self._Destroyed = true
    closeAnyActiveDropdown()
    if self._PulseConn then
        self._PulseConn:Disconnect()
        self._PulseConn = nil
    end
    for _, d in pairs(self._Detached) do
        pcall(function() d.Gui:Destroy() end)
    end
    pcall(function() self._Gui:Destroy() end)
end

-- ═════════════════════════════════════════════
-- CREATE WINDOW
-- ═════════════════════════════════════════════
local function resolveKeys(list)
    local out = {}
    for _, k in ipairs(list) do
        if typeof(k) == "EnumItem" then
            out[#out + 1] = k
        elseif type(k) == "string" then
            local ok, kc = pcall(function() return Enum.KeyCode[k] end)
            if ok and kc then out[#out + 1] = kc end
        end
    end
    return out
end

function VenomX:CreateWindow(config)
    config = config or {}
    local name = tostring(config.Name or "VenomX Window")

    ShowLoadingScreen(config.LoadingTitle or name, config.LoadingSubtitle or "by the VenomX Team")

    if config.KeySystem and config.KeySettings then
        local done = false
        ShowKeySystem(config.KeySettings, function() done = true end)
        while not done do task.wait(0.1) end
        task.wait(0.2)
    end

    local gui = newGui("VenomX_" .. (name:gsub("%s+", "_")), 100)

    local w = setmetatable({
        _Gui = gui, _Tabs = {}, _Detached = {}, _Flags = {}, _Elements = {},
        _Config = config, _TabPos = "top", _CloseMode = "blob",
        _Visible = true, _Collapsed = false, _Loading = true,
    }, Window)

    local cs = config.ConfigurationSaving
    if type(cs) == "table" and cs.Enabled then
        w._ConfigFolder = cs.FolderName
        w._ConfigPath = (cs.FolderName and (cs.FolderName .. "/") or "") .. tostring(cs.FileName or "VenomX") .. ".json"
        w:_loadConfig()
    end
    if w._Flags.__ui_tabpos == "top" or w._Flags.__ui_tabpos == "side" then w._TabPos = w._Flags.__ui_tabpos end
    if w._Flags.__ui_close == "blob" or w._Flags.__ui_close == "close" then w._CloseMode = w._Flags.__ui_close end

    local parts = makeShell(gui, config, false)
    w._Shell = parts

    local hint = Label(parts.Content, "This tab is open in a detached window.", 11, Theme.Faint, F.Med, Enum.TextXAlignment.Center)
    hint.Size = UDim2.new(1, 0, 1, 0)
    hint.Visible = false
    w._Hint = hint

    applyLayout(w)
    makeDraggable(parts.Header, parts.Root, nil)
    makeResizable(parts.Resize, parts.Root, 300, 240)

    -- keep the window on screen if the viewport changes
    local cam = workspace.CurrentCamera
    if cam then
        bind(cam:GetPropertyChangedSignal("ViewportSize"), function()
            pcall(function() clampToScreen(parts.Root) end)
        end)
    end

    -- blob (minimized state), created once
    local blob = Instance.new("TextButton")
    blob.Size = UDim2.new(0, 105, 0, 45)
    blob.Position = UDim2.new(0.5, -52, 0, 12)
    blob.BackgroundColor3 = Theme.DarkRed
    blob.BackgroundTransparency = 0.15
    blob.BorderSizePixel = 0
    blob.Text = "VX"
    blob.TextColor3 = Theme.Red
    blob.TextSize = 22
    blob.Font = F.Title
    blob.AutoButtonColor = false
    blob.Visible = false
    blob.Parent = gui
    Corner(blob, 22)
    Stroke(blob, Theme.Red, 0.25, 1.5)
    Gradient(blob, Color3.fromRGB(90, 0, 10), Color3.fromRGB(25, 0, 4), 90)
    w._Blob = blob
    local blobDrag = makeDraggable(blob, blob, nil)
    bind(blob.MouseButton1Click, function()
        if blobDrag.moved then return end
        w:Restore()
    end)

    -- header buttons
    bind(parts.GearBtn.MouseButton1Click, function() w:_openSettings() end)
    bind(parts.DetachBtn.MouseButton1Click, function()
        if w._ActiveTab then w:_detachTab(w._ActiveTab) end
    end)

    local lastSize = parts.Root.AbsoluteSize
    bind(parts.ColBtn.MouseButton1Click, function()
        w._Collapsed = not w._Collapsed
        if w._Collapsed then
            lastSize = parts.Root.AbsoluteSize
            parts.TabBar.Visible = false
            parts.Content.Visible = false
            parts.Resize.Visible = false
            Tween(parts.Root, 0.22, {Size = UDim2.fromOffset(lastSize.X, HEADER_H)})
            parts.ColBtn.Text = "+"
        else
            Tween(parts.Root, 0.22, {Size = UDim2.fromOffset(lastSize.X, lastSize.Y)})
            task.delay(0.12, function()
                if w._Destroyed then return end
                parts.TabBar.Visible = true
                parts.Content.Visible = true
                parts.Resize.Visible = true
            end)
            parts.ColBtn.Text = "−"
        end
    end)

    bind(parts.CloseBtn.MouseButton1Click, function()
        if w._CloseMode == "close" then
            Tween(parts.Root, 0.24, {Size = UDim2.fromOffset(10, 10)})
            task.delay(0.26, function() w:Destroy() end)
        else
            w:Minimize()
        end
    end)

    -- show/hide chord (default V + X, override with config.ToggleKeys = {"V","X"})
    local chord = resolveKeys(config.ToggleKeys or {"V", "X"})
    local held = {}
    bind(UserInputService.InputBegan, function(input, gp)
        if gp or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        held[input.KeyCode] = true
        if #chord == 0 then return end
        for _, k in ipairs(chord) do
            if not held[k] then return end
        end
        for _, k in ipairs(chord) do held[k] = nil end
        if not w._Destroyed then w:Toggle() end
    end)
    bind(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.Keyboard then held[input.KeyCode] = nil end
    end)

    w:_setPill("Idle", Theme.Success)
    w._Loading = false

    VenomX._Windows[#VenomX._Windows + 1] = w
    return w
end

function VenomX:LoadConfiguration()
    for _, w in ipairs(self._Windows) do pcall(function() w:LoadConfiguration() end) end
end

function VenomX:SaveConfiguration()
    for _, w in ipairs(self._Windows) do pcall(function() w:SaveConfiguration() end) end
end

function VenomX:Destroy()
    for _, w in ipairs(self._Windows) do pcall(function() w:Destroy() end) end
    self._Windows = {}
    closeAnyActiveDropdown()
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    Conns = {}
    for _, g in ipairs(Guis) do pcall(function() g:Destroy() end) end
    Guis = {}
    if ENV.__VenomXInstance == self then ENV.__VenomXInstance = nil end
    if _G.VenomX == self then _G.VenomX = nil end
end

-- ═════════════════════════════════════════════
-- EXPOSE
-- ═════════════════════════════════════════════
_G.VenomX = VenomX
ENV.VenomX = VenomX

return VenomX
