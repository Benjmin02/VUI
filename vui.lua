-- ═══════════════════════════════════════════════════════════════════════════
-- ██╗   ██╗███████╗███╗   ██╗ ██████╗ ███╗   ███╗██╗  ██╗
-- ██║   ██║██╔════╝████╗  ██║██╔═══██╗████╗ ████║╚██╗██╔╝
-- ██║   ██║█████╗  ██╔██╗ ██║██║   ██║██╔████╔██║ ╚███╔╝
-- ╚██╗ ██╔╝██╔══╝  ██║╚██╗██║██║   ██║██║╚██╔╝██║ ██╔██╗
--  ╚████╔╝ ███████╗██║ ╚████║╚██████╔╝██║ ╚═╝ ██║██╔╝ ██╗
--   ╚═══╝  ╚══════╝╚═╝  ╚═══╝ ╚═════╝ ╚═╝     ╚═╝╚═╝  ╚═╝
-- ═══════════════════════════════════════════════════════════════

-- ═══════════════════════════════════════════════════════════════
--                    VENOMX UI  •  v1.0.6
-- ═══════════════════════════════════════════════════════════════
local VenomX = {}
VenomX.__index = VenomX

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local HttpService      = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

local Theme = {
    Red=Color3.fromRGB(255,25,35), RedBright=Color3.fromRGB(255,70,75),
    RedGlow=Color3.fromRGB(255,100,105), DarkRed=Color3.fromRGB(80,0,8),
    DeepRed=Color3.fromRGB(45,0,4), Background=Color3.fromRGB(18,3,5),
    Panel=Color3.fromRGB(35,3,7), PanelHi=Color3.fromRGB(52,6,11),
    PanelElev=Color3.fromRGB(68,8,14), Input=Color3.fromRGB(28,3,6),
    White=Color3.fromRGB(255,220,220), Muted=Color3.fromRGB(255,145,150),
    Faint=Color3.fromRGB(160,90,95), Border=Color3.fromRGB(90,20,25),
    BorderHi=Color3.fromRGB(140,30,40), Success=Color3.fromRGB(56,196,96),
    Warn=Color3.fromRGB(232,158,44), Danger=Color3.fromRGB(210,44,52),
    Discord=Color3.fromRGB(88,101,242),
}
local F = {
    Title=Enum.Font.Antique, Black=Enum.Font.GothamBlack, Bold=Enum.Font.GothamBold,
    Med=Enum.Font.GothamMedium, Reg=Enum.Font.Gotham, Mono=Enum.Font.Code,
}

local function Tween(obj,time,props,style,dir)
    local tw=TweenService:Create(obj,TweenInfo.new(time or 0.18,style or Enum.EasingStyle.Quint,dir or Enum.EasingDirection.Out),props)
    tw:Play(); return tw
end
local function Corner(obj,r) local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,r or 8); c.Parent=obj; return c end
local function Stroke(obj,color,tr,th)
    local s=Instance.new("UIStroke"); s.Color=color or Theme.Red; s.Transparency=tr or 0.35
    s.Thickness=th or 1.4; s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; s.Parent=obj; return s
end
local function Gradient(obj,c1,c2,rot)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,c1),ColorSequenceKeypoint.new(1,c2)})
    g.Rotation=rot or 90; g.Parent=obj; return g
end
local function Pad(obj,t,b,l,r)
    local p=Instance.new("UIPadding")
    p.PaddingTop=UDim.new(0,t or 0); p.PaddingBottom=UDim.new(0,b or 0)
    p.PaddingLeft=UDim.new(0,l or 0); p.PaddingRight=UDim.new(0,r or 0); p.Parent=obj; return p
end
local function Label(parent,text,size,color,font,xAlign)
    local l=Instance.new("TextLabel"); l.BackgroundTransparency=1; l.Text=text or ""
    l.TextColor3=color or Theme.White; l.TextSize=size or 12; l.Font=font or F.Med
    l.TextXAlignment=xAlign or Enum.TextXAlignment.Left; l.Parent=parent; return l
end
local function Frame(parent,size,pos,bg,r)
    local f=Instance.new("Frame"); f.Size=size; if pos then f.Position=pos end
    f.BackgroundColor3=bg or Theme.Panel; f.BorderSizePixel=0; f.Parent=parent
    if r then Corner(f,r) end; return f
end
local function parentToGui(gui)
    pcall(function() gui.Parent=game:GetService("CoreGui") end)
    if not gui.Parent then gui.Parent=PlayerGui end
end

-- ═════════════════════════════════════════════
-- DROPDOWN OVERLAY HOLDER (topmost layer)
-- ═════════════════════════════════════════════
local DropdownGui
local ActiveDropdownClose = nil  -- function that closes the currently-open dropdown

local function ensureDropdownGui()
    if DropdownGui and DropdownGui.Parent then return DropdownGui end
    DropdownGui = Instance.new("ScreenGui")
    DropdownGui.Name = "VenomXDropdowns"
    DropdownGui.ResetOnSpawn = false
    DropdownGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    DropdownGui.DisplayOrder = 10001       -- above notifications (10000)
    DropdownGui.IgnoreGuiInset = true
    parentToGui(DropdownGui)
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
    if NotifyGui and NotifyGui.Parent then return end
    NotifyGui=Instance.new("ScreenGui"); NotifyGui.Name="VenomXNotifications"
    NotifyGui.ResetOnSpawn=false; NotifyGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    NotifyGui.DisplayOrder=10000; parentToGui(NotifyGui)
    NotifyList=Instance.new("Frame"); NotifyList.BackgroundTransparency=1
    NotifyList.AnchorPoint=Vector2.new(1,0); NotifyList.Position=UDim2.new(1,-18,0,18)
    NotifyList.Size=UDim2.new(0,320,1,-36); NotifyList.Parent=NotifyGui
    local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,8)
    layout.SortOrder=Enum.SortOrder.LayoutOrder
    layout.HorizontalAlignment=Enum.HorizontalAlignment.Right; layout.Parent=NotifyList
end
function VenomX:Notify(opts)
    opts=opts or {}; ensureNotifyHolder()
    local title=opts.Title or "Notification"; local content=opts.Content or ""
    local dur=tonumber(opts.Duration) or 5; local accent=opts.Accent or Theme.Red
    local card=Instance.new("Frame"); card.Size=UDim2.new(1,0,0,66)
    card.BackgroundColor3=Theme.DeepRed; card.BackgroundTransparency=0.05
    card.BorderSizePixel=0; card.ClipsDescendants=true; card.Parent=NotifyList
    Corner(card,10); Stroke(card,accent,0.35,1.4)
    Frame(card,UDim2.new(0,3,1,-16),UDim2.new(0,8,0,8),accent,2)
    local t=Label(card,title,13,Theme.White,F.Black)
    t.Position=UDim2.new(0,20,0,8); t.Size=UDim2.new(1,-28,0,16)
    local c=Instance.new("TextLabel"); c.BackgroundTransparency=1; c.Text=content
    c.TextColor3=Theme.Muted; c.TextSize=11; c.Font=F.Reg
    c.TextXAlignment=Enum.TextXAlignment.Left; c.TextYAlignment=Enum.TextYAlignment.Top
    c.TextWrapped=true; c.Position=UDim2.new(0,20,0,26)
    c.Size=UDim2.new(1,-30,0,34); c.Parent=card
    local prog=Frame(card,UDim2.new(1,0,0,2),UDim2.new(0,0,1,-2),accent,1)
    prog.BackgroundTransparency=0.4
    card.Position=UDim2.new(1,40,0,0)
    Tween(card,0.32,{Position=UDim2.new(0,0,0,0)})
    Tween(prog,dur,{Size=UDim2.new(0,0,0,2),BackgroundTransparency=1},Enum.EasingStyle.Linear)
    task.delay(dur,function()
        Tween(card,0.25,{Position=UDim2.new(1,40,0,0)}); task.wait(0.28); card:Destroy()
    end)
end

-- ═════════════════════════════════════════════
-- LOADING SCREEN
-- ═════════════════════════════════════════════
local function ShowLoadingScreen(title,subtitle)
    local gui=Instance.new("ScreenGui"); gui.Name="VenomXLoading"
    gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.DisplayOrder=9999
    parentToGui(gui)
    local bg=Frame(gui,UDim2.new(1,0,1,0),nil,Theme.Background,0)
    Gradient(bg,Color3.fromRGB(45,0,4),Color3.fromRGB(6,0,1),90)
    local cwrap=Instance.new("Frame"); cwrap.AnchorPoint=Vector2.new(0.5,0.5)
    cwrap.Position=UDim2.new(0.5,0,0.5,0); cwrap.Size=UDim2.new(0,480,0,260)
    cwrap.BackgroundTransparency=1; cwrap.Parent=bg
    local logo=Instance.new("Frame"); logo.AnchorPoint=Vector2.new(0.5,0.5)
    logo.Position=UDim2.new(0.5,0,0,60); logo.Size=UDim2.new(0,60,0,60)
    logo.BackgroundColor3=Theme.Red; logo.BorderSizePixel=0; logo.Rotation=45; logo.Parent=cwrap
    Corner(logo,14); Stroke(logo,Theme.RedGlow,0.2,2)
    Frame(logo,UDim2.new(0,16,0,16),UDim2.new(0.5,-8,0.5,-8),Theme.Background,3)
    local th=Instance.new("Frame"); th.BackgroundTransparency=1
    th.Position=UDim2.new(0,0,0,110); th.Size=UDim2.new(1,0,0,44); th.Parent=cwrap
    local lay=Instance.new("UIListLayout"); lay.FillDirection=Enum.FillDirection.Horizontal
    lay.HorizontalAlignment=Enum.HorizontalAlignment.Center
    lay.VerticalAlignment=Enum.VerticalAlignment.Center
    lay.Padding=UDim.new(0,2); lay.Parent=th
    local word=title or "VENOMX"
    for i=1,#word do
        local l=Instance.new("TextLabel"); l.BackgroundTransparency=1
        l.Size=UDim2.new(0,34,1,0); l.Text=string.sub(word,i,i)
        l.TextColor3=Theme.Red; l.TextStrokeColor3=Color3.fromRGB(100,0,0)
        l.TextStrokeTransparency=0.2; l.TextSize=40; l.Font=F.Title
        l.TextTransparency=1; l.LayoutOrder=i; l.Parent=th
        task.delay(0.05*i,function() Tween(l,0.35,{TextTransparency=0}) end)
    end
    local sub=Label(cwrap,subtitle or "INTERFACE SUITE",12,Theme.Muted,F.Bold,Enum.TextXAlignment.Center)
    sub.Position=UDim2.new(0,0,0,162); sub.Size=UDim2.new(1,0,0,16); sub.TextTransparency=1
    task.delay(0.55,function() Tween(sub,0.3,{TextTransparency=0}) end)
    local barBg=Frame(cwrap,UDim2.new(0,320,0,4),UDim2.new(0.5,-160,0,200),Theme.DarkRed,2)
    barBg.BackgroundTransparency=0.4
    local barFill=Frame(barBg,UDim2.new(0,0,1,0),nil,Theme.Red,2)
    local barG=Gradient(barFill,Theme.Red,Theme.RedGlow,0); barG.Offset=Vector2.new(-0.6,0)
    local status=Label(cwrap,"Initializing...",10,Theme.Faint,F.Mono,Enum.TextXAlignment.Center)
    status.Position=UDim2.new(0,0,0,218); status.Size=UDim2.new(1,0,0,12)
    local rot,shim,dot=0,-0.6,0
    local conn; conn=RunService.Heartbeat:Connect(function(dt)
        if not gui.Parent then conn:Disconnect(); return end
        rot=(rot+dt*60)%360; logo.Rotation=45+rot
        shim=shim+dt*1.4; if shim>1.4 then shim=-0.6 end; barG.Offset=Vector2.new(shim,0)
        dot=(dot+dt*3)%4; status.Text="Initializing"..string.rep(".",math.floor(dot))
    end)
    task.spawn(function()
        local steps={{0.35,"Loading modules"},{0.75,"Preparing interface"},{1.15,"Warming cache"},{1.55,"Ready"}}
        for _,s in ipairs(steps) do
            Tween(barFill,0.35,{Size=UDim2.new(s[1]/1.8,0,1,0)}); status.Text=s[2]; task.wait(0.38)
        end
        Tween(barFill,0.2,{Size=UDim2.new(1,0,1,0)}); task.wait(0.35)
        Tween(bg,0.45,{BackgroundTransparency=1})
        for _,d in ipairs(cwrap:GetDescendants()) do
            if d:IsA("TextLabel") then Tween(d,0.35,{TextTransparency=1})
            elseif d:IsA("Frame") then Tween(d,0.35,{BackgroundTransparency=1})
            elseif d:IsA("UIStroke") then Tween(d,0.35,{Transparency=1}) end
        end
        task.wait(0.5); conn:Disconnect(); gui:Destroy()
    end)
end

-- ═════════════════════════════════════════════
-- KEY SYSTEM
-- ═════════════════════════════════════════════
local function ShowKeySystem(cfg,onSuccess)
    local gui=Instance.new("ScreenGui"); gui.Name="VenomXKeySystem"
    gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.DisplayOrder=9998
    parentToGui(gui)
    local dim=Frame(gui,UDim2.new(1,0,1,0),nil,Color3.new(0,0,0),0)
    dim.BackgroundTransparency=0.45
    local box=Frame(dim,UDim2.new(0,400,0,240),UDim2.new(0.5,-200,0.5,-120),Theme.Background,18)
    Gradient(box,Color3.fromRGB(60,0,6),Theme.Background,90); Stroke(box,Theme.Red,0.3,1.6)
    local title=Label(box,cfg.Title or "VenomX Hub",22,Theme.Red,F.Title,Enum.TextXAlignment.Center)
    title.Position=UDim2.new(0,0,0,16); title.Size=UDim2.new(1,0,0,28)
    title.TextStrokeColor3=Color3.fromRGB(100,0,0); title.TextStrokeTransparency=0.2
    local sub=Label(box,cfg.Subtitle or "Key System",11,Theme.Muted,F.Bold,Enum.TextXAlignment.Center)
    sub.Position=UDim2.new(0,0,0,46); sub.Size=UDim2.new(1,0,0,14)
    local note=Instance.new("TextLabel"); note.BackgroundTransparency=1
    note.Position=UDim2.new(0,20,0,74); note.Size=UDim2.new(1,-40,0,44)
    note.Text=cfg.Note or ""; note.TextColor3=Theme.Faint; note.TextSize=11; note.Font=F.Reg
    note.TextWrapped=true; note.Parent=box
    local input=Instance.new("TextBox"); input.Position=UDim2.new(0,20,0,128)
    input.Size=UDim2.new(1,-40,0,36); input.BackgroundColor3=Theme.Input
    input.BorderSizePixel=0; input.Text=""; input.PlaceholderText="Enter your key..."
    input.PlaceholderColor3=Theme.Faint; input.TextColor3=Theme.White
    input.TextSize=13; input.Font=F.Med; input.ClearTextOnFocus=false; input.Parent=box
    Corner(input,8)
    local iSt=Stroke(input,Theme.Border,0.3,1.2)
    input.Focused:Connect(function() iSt.Color=Theme.Red; iSt.Transparency=0 end)
    input.FocusLost:Connect(function() iSt.Color=Theme.Border; iSt.Transparency=0.3 end)
    local status=Label(box,"",10,Theme.Faint,F.Mono,Enum.TextXAlignment.Center)
    status.Position=UDim2.new(0,0,0,168); status.Size=UDim2.new(1,0,0,12)
    local submit=Instance.new("TextButton"); submit.Position=UDim2.new(0,20,0,186)
    submit.Size=UDim2.new(1,-40,0,38); submit.BackgroundColor3=Theme.Red
    submit.BackgroundTransparency=0.15; submit.BorderSizePixel=0; submit.Text="SUBMIT"
    submit.TextColor3=Theme.White; submit.TextSize=14; submit.Font=F.Black
    submit.AutoButtonColor=false; submit.Parent=box; Corner(submit,10); Stroke(submit,Theme.Red,0.1,1.3)
    submit.MouseEnter:Connect(function() Tween(submit,0.15,{BackgroundTransparency=0}) end)
    submit.MouseLeave:Connect(function() Tween(submit,0.15,{BackgroundTransparency=0.15}) end)
    local function fadeOut()
        Tween(dim,0.3,{BackgroundTransparency=1})
        for _,d in ipairs(box:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") then Tween(d,0.25,{TextTransparency=1,BackgroundTransparency=1})
            elseif d:IsA("Frame") then Tween(d,0.25,{BackgroundTransparency=1})
            elseif d:IsA("UIStroke") then Tween(d,0.25,{Transparency=1})
            elseif d:IsA("TextBox") then Tween(d,0.25,{BackgroundTransparency=1,TextTransparency=1}) end
        end
        task.wait(0.3); gui:Destroy(); onSuccess()
    end
    if cfg.SaveKey and cfg.FileName and isfile and isfile(cfg.FileName..".key") then
        local ok,saved=pcall(readfile,cfg.FileName..".key")
        if ok and saved==cfg.Key then task.delay(0.2,fadeOut); return end
    end
    local function submitKey()
        if input.Text==cfg.Key then
            status.Text="Access granted."; status.TextColor3=Theme.Success
            if cfg.SaveKey and cfg.FileName and writefile then
                pcall(function() writefile(cfg.FileName..".key",input.Text) end)
            end
            task.wait(0.4); fadeOut()
        else
            status.Text="Invalid key."; status.TextColor3=Theme.Danger
            Tween(box,0.06,{Position=UDim2.new(0.5,-195,0.5,-120)}); task.wait(0.05)
            Tween(box,0.06,{Position=UDim2.new(0.5,-205,0.5,-120)}); task.wait(0.05)
            Tween(box,0.08,{Position=UDim2.new(0.5,-200,0.5,-120)})
        end
    end
    submit.MouseButton1Click:Connect(submitKey)
    input.FocusLost:Connect(function(enter) if enter then submitKey() end end)
end

-- ═════════════════════════════════════════════
-- WINDOW SHELL
-- ═════════════════════════════════════════════
local CLOSE_MODE = "blob"
local SIDEBAR_STRETCHED = false
local SIDEBAR_ORIENTATION = "vertical"

local function makeWindowShell(host,cfg,isDetached,tabName)
    local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
    local w=isDetached and math.clamp(vp.X-120,300,480) or math.clamp(vp.X-80,520,680)
    local h=isDetached and math.clamp(vp.Y-140,260,460) or math.clamp(vp.Y-90,380,520)

    local glow=Frame(host,UDim2.new(0,w+24,0,h+24),
        UDim2.new(0.5,-(w+24)/2,0.5,-(h+24)/2),Theme.DeepRed,20)
    glow.BackgroundTransparency=0.6
    local glow2=Frame(host,UDim2.new(0,w+10,0,h+10),
        UDim2.new(0.5,-(w+10)/2,0.5,-(h+10)/2),Theme.DarkRed,16)
    glow2.BackgroundTransparency=0.75

    local shell=Frame(host,UDim2.new(0,w,0,h),UDim2.new(0.5,-w/2,0.5,-h/2),Theme.Background,18)
    shell.Active=true; shell.ClipsDescendants=true
    Gradient(shell,Color3.fromRGB(45,0,4),Color3.fromRGB(10,0,2),90)
    Stroke(shell,Theme.Red,0.4,1.5)

    local accent=Frame(shell,UDim2.new(1,-40,0,2),UDim2.new(0,20,0,0),Theme.Red,1)
    local accG=Gradient(accent,Theme.DarkRed,Theme.RedGlow,0)
    accG.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,Theme.DarkRed),
        ColorSequenceKeypoint.new(0.5,Theme.RedGlow),
        ColorSequenceKeypoint.new(1,Theme.DarkRed),
    })

    local header=Frame(shell,UDim2.new(1,0,0,56),nil,Theme.Panel,0)
    header.BackgroundTransparency=0.45
    Gradient(header,Color3.fromRGB(90,0,8),Color3.fromRGB(35,0,5),90)

    local logo=Frame(header,UDim2.new(0,26,0,26),UDim2.new(0,18,0.5,-13),Theme.Red,7)
    logo.Rotation=45; Stroke(logo,Theme.RedGlow,0.35,1.3)
    Frame(logo,UDim2.new(0,8,0,8),UDim2.new(0.5,-4,0.5,-4),Theme.Background,2).ZIndex=3

    local title=Label(header,cfg.Name or "VenomX Window",16,Theme.Red,F.Title)
    title.Position=UDim2.new(0,56,0,10); title.Size=UDim2.new(1,-240,0,18)
    title.TextStrokeColor3=Color3.fromRGB(100,0,0); title.TextStrokeTransparency=0.2

    local sub=Label(header,isDetached and (tabName.." • DETACHED") or (cfg.LoadingSubtitle or "VENOMX UI"),9,Theme.Faint,F.Bold)
    sub.Position=UDim2.new(0,56,0,30); sub.Size=UDim2.new(1,-240,0,12)

    local pill=Frame(header,UDim2.new(0,92,0,20),UDim2.new(1,-212,0.5,-10),Theme.DarkRed,10)
    pill.BackgroundTransparency=0.55; Stroke(pill,Theme.Border,0.4,1)
    local pillDot=Frame(pill,UDim2.new(0,6,0,6),UDim2.new(0,8,0.5,-3),Theme.Success,3)
    local pillTxt=Label(pill,"Idle",10,Theme.Success,F.Black)
    pillTxt.Position=UDim2.new(0,20,0,0); pillTxt.Size=UDim2.new(1,-24,1,0)

    local gearBtn=Instance.new("TextButton")
    gearBtn.Size=UDim2.new(0,28,0,28); gearBtn.Position=UDim2.new(1,-130,0.5,-14)
    gearBtn.BackgroundColor3=Theme.PanelElev; gearBtn.BackgroundTransparency=0.25
    gearBtn.BorderSizePixel=0; gearBtn.Text="⚙"; gearBtn.TextColor3=Theme.Muted
    gearBtn.TextSize=14; gearBtn.Font=F.Bold; gearBtn.AutoButtonColor=false; gearBtn.Parent=header
    Corner(gearBtn,6); local gSt=Stroke(gearBtn,Theme.Border,0.4,1)
    gearBtn.MouseEnter:Connect(function()
        Tween(gearBtn,0.15,{BackgroundColor3=Theme.DarkRed,TextColor3=Theme.Red})
        Tween(gSt,0.15,{Color=Theme.Red,Transparency=0})
    end)
    gearBtn.MouseLeave:Connect(function()
        Tween(gearBtn,0.15,{BackgroundColor3=Theme.PanelElev,TextColor3=Theme.Muted})
        Tween(gSt,0.15,{Color=Theme.Border,Transparency=0.4})
    end)

    local colBtn=Instance.new("TextButton")
    colBtn.Size=UDim2.new(0,28,0,28); colBtn.Position=UDim2.new(1,-100,0.5,-14)
    colBtn.BackgroundColor3=Theme.PanelElev; colBtn.BackgroundTransparency=0.25
    colBtn.BorderSizePixel=0; colBtn.Text="−"; colBtn.TextColor3=Theme.Muted
    colBtn.TextSize=18; colBtn.Font=F.Bold; colBtn.AutoButtonColor=false; colBtn.Parent=header
    Corner(colBtn,6); local coSt=Stroke(colBtn,Theme.Border,0.4,1)

    local closeBtn=Instance.new("TextButton")
    closeBtn.Size=UDim2.new(0,28,0,28); closeBtn.Position=UDim2.new(1,-70,0.5,-14)
    closeBtn.BackgroundColor3=Theme.PanelElev; closeBtn.BackgroundTransparency=0.25
    closeBtn.BorderSizePixel=0; closeBtn.Text="X"; closeBtn.TextColor3=Theme.Muted
    closeBtn.TextSize=13; closeBtn.Font=F.Bold; closeBtn.AutoButtonColor=false; closeBtn.Parent=header
    Corner(closeBtn,6); local clSt=Stroke(closeBtn,Theme.Border,0.4,1)

    local function hookBtn(btn,st,hbg,htx,hsc)
        btn.MouseEnter:Connect(function()
            Tween(btn,0.13,{BackgroundColor3=hbg,TextColor3=htx})
            Tween(st,0.13,{Color=hsc,Transparency=0})
        end)
        btn.MouseLeave:Connect(function()
            Tween(btn,0.13,{BackgroundColor3=Theme.PanelElev,TextColor3=Theme.Muted})
            Tween(st,0.13,{Color=Theme.Border,Transparency=0.4})
        end)
    end
    hookBtn(colBtn,coSt,Theme.PanelHi,Theme.White,Theme.BorderHi)
    hookBtn(closeBtn,clSt,Theme.Danger,Theme.White,Theme.Danger)

    local sidebar=Frame(shell,UDim2.new(0,54,1,-70),UDim2.new(0,8,0,62),Theme.Panel,10)
    sidebar.BackgroundTransparency=0.35
    local sbLayout=Instance.new("UIListLayout"); sbLayout.Padding=UDim.new(0,4)
    sbLayout.SortOrder=Enum.SortOrder.LayoutOrder
    sbLayout.HorizontalAlignment=Enum.HorizontalAlignment.Center
    sbLayout.VerticalAlignment=Enum.VerticalAlignment.Top
    sbLayout.Parent=sidebar; Pad(sidebar,8,8,6,6)

    local content=Frame(shell,UDim2.new(1,-78,1,-70),UDim2.new(0,70,0,62),nil,0)
    content.BackgroundTransparency=1; content.ClipsDescendants=true

    local ctlFrame=Instance.new("Frame")
    ctlFrame.BackgroundTransparency=1
    ctlFrame.Size=UDim2.new(1,0,0,26); ctlFrame.LayoutOrder=1000; ctlFrame.Parent=sidebar
    local ctlLay=Instance.new("UIListLayout"); ctlLay.FillDirection=Enum.FillDirection.Horizontal
    ctlLay.Padding=UDim.new(0,4)
    ctlLay.HorizontalAlignment=Enum.HorizontalAlignment.Center
    ctlLay.SortOrder=Enum.SortOrder.LayoutOrder
    ctlLay.Parent=ctlFrame

    local hs = UserInputService.TouchEnabled and 60 or 26
    local resizeHandle=Instance.new("TextButton")
    resizeHandle.Size=UDim2.new(0,hs,0,hs)
    resizeHandle.Position=UDim2.new(1,-hs-2,1,-hs-2)
    resizeHandle.BackgroundColor3=Theme.PanelElev; resizeHandle.BackgroundTransparency=0.3
    resizeHandle.BorderSizePixel=0; resizeHandle.Text="◢"; resizeHandle.TextColor3=Theme.Red
    resizeHandle.TextSize=16; resizeHandle.Font=F.Bold; resizeHandle.AutoButtonColor=false
    resizeHandle.ZIndex=100; resizeHandle.Active = true; resizeHandle.Parent=shell
    Corner(resizeHandle,6); Stroke(resizeHandle,Theme.BorderHi,0.35,1)

    return {
        Shell=shell, Header=header, Sidebar=sidebar, Content=content,
        Resize=resizeHandle, Glow=glow, Glow2=glow2,
        PillDot=pillDot, PillTxt=pillTxt,
        GearBtn=gearBtn, ColBtn=colBtn, CloseBtn=closeBtn,
        CtlFrame=ctlFrame,
        Width=w, Height=h,
    }
end

-- ── Drag ──
local function makeDraggable(handle,target,extraTargets,lockRef)
    local dragging=false
    local startPos=nil
    local starts={}
    local trackedInput=nil

    handle.InputBegan:Connect(function(input)
        if lockRef and lockRef.locked then return end
        if input.UserInputType~=Enum.UserInputType.MouseButton1
            and input.UserInputType~=Enum.UserInputType.Touch then return end
        dragging=true
        trackedInput=input
        startPos=input.Position
        starts={target.Position}
        for i,t in ipairs(extraTargets or {}) do starts[i+1]=t.Position end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType~=Enum.UserInputType.MouseMovement
            and input.UserInputType~=Enum.UserInputType.Touch then return end
        if trackedInput and input ~= trackedInput and
            input.UserInputType==Enum.UserInputType.Touch then return end
        local cur=input.Position
        local d=Vector2.new(cur.X-startPos.X, cur.Y-startPos.Y)
        local t=target
        local s=starts[1]
        t.Position=UDim2.new(s.X.Scale,s.X.Offset+d.X,s.Y.Scale,s.Y.Offset+d.Y)
        for i,e in ipairs(extraTargets or {}) do
            local ss=starts[i+1]
            if ss then e.Position=UDim2.new(ss.X.Scale,ss.X.Offset+d.X,ss.Y.Scale,ss.Y.Offset+d.Y) end
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            dragging=false; trackedInput=nil
        end
    end)
end

-- ── Resize ──
local function makeResizable(shell,minW,minH,trackers)
    trackers = trackers or {}
    local handle = nil
    for _,c in ipairs(shell:GetChildren()) do
        if c:IsA("TextButton") and c.Text=="◢" then handle=c; break end
    end
    if not handle then return end

    local active = false
    local trackedInput = nil
    local startSize, startTrackers = nil, nil
    local accX, accY = 0, 0
    local lastDeltaX, lastDeltaY = 0, 0

    handle.InputBegan:Connect(function(input)
        if input.UserInputType~=Enum.UserInputType.MouseButton1
            and input.UserInputType~=Enum.UserInputType.Touch then return end
        active = true
        trackedInput = input
        startSize = shell.Size
        accX, accY = 0, 0
        lastDeltaX, lastDeltaY = input.Position.X, input.Position.Y
        startTrackers = {}
        for i,t in ipairs(trackers) do
            startTrackers[i] = { Obj = t.Obj, Offset = t.Offset }
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not active then return end
        if input.UserInputType~=Enum.UserInputType.MouseMovement
            and input.UserInputType~=Enum.UserInputType.Touch then return end
        if trackedInput and input ~= trackedInput then return end

        local dx, dy
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            local cur = UserInputService:GetMouseLocation()
            dx = cur.X - lastDeltaX
            dy = cur.Y - lastDeltaY
            lastDeltaX, lastDeltaY = cur.X, cur.Y
        else
            dx = input.Delta.X
            dy = input.Delta.Y
            if dx == 0 and dy == 0 and input.Position then
                dx = input.Position.X - lastDeltaX
                dy = input.Position.Y - lastDeltaY
                lastDeltaX, lastDeltaY = input.Position.X, input.Position.Y
            end
        end

        accX = accX + dx
        accY = accY + dy

        local nw = math.max(minW, startSize.X.Offset + accX)
        local nh = math.max(minH, startSize.Y.Offset + accY)
        shell.Size = UDim2.new(0, nw, 0, nh)
        for _,s in ipairs(startTrackers) do
            s.Obj.Size = UDim2.new(0, nw + s.Offset, 0, nh + s.Offset)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            active = false; trackedInput = nil
        end
    end)
end

-- ═════════════════════════════════════════════
-- ELEMENTS
-- ═════════════════════════════════════════════
local CreateSection,CreateButton,CreateToggle,CreateSlider,
      CreateDropdown,CreateKeybind,CreateInput,CreateParagraph,
      CreateColorPicker,CreateStatusCard

local function createRow(parent,height,order)
    local row=Instance.new("Frame")
    row.Size=UDim2.new(1,-12,0,height or 38)
    row.BackgroundColor3=Theme.Panel; row.BackgroundTransparency=0.35
    row.BorderSizePixel=0; row.LayoutOrder=order; row.Parent=parent
    Corner(row,8); local st=Stroke(row,Theme.Border,0.5,1)
    return row,st
end

CreateSection=function(self,name)
    local holder=Instance.new("Frame"); holder.BackgroundTransparency=1
    holder.Size=UDim2.new(1,-12,0,24)
    holder.LayoutOrder=#self._order+1; holder.Parent=self.Content
    table.insert(self._order,holder)
    Frame(holder,UDim2.new(0,3,0,12),UDim2.new(0,2,0.5,-6),Theme.Red,2)
    local lbl=Label(holder,name or "Section",11,Theme.Red,F.Black)
    lbl.Position=UDim2.new(0,12,0,4); lbl.Size=UDim2.new(1,-12,0,16)
    return { Set=function(_,n) lbl.Text=n end, Instance=holder }
end

CreateButton=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,38,#self._order+1)
    table.insert(self._order,row)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundTransparency=1; btn.Text=""; btn.AutoButtonColor=false; btn.Parent=row
    local lbl=Label(row,opts.Name or "Button",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,0); lbl.Size=UDim2.new(1,-40,1,0); lbl.ZIndex=2
    local arrow=Label(row,"→",14,Theme.Red,F.Black,Enum.TextXAlignment.Right)
    arrow.Position=UDim2.new(1,-34,0,0); arrow.Size=UDim2.new(0,24,1,0); arrow.ZIndex=2
    btn.MouseEnter:Connect(function()
        Tween(row,0.13,{BackgroundColor3=Theme.PanelHi,BackgroundTransparency=0.1})
        Tween(st,0.13,{Color=Theme.Red,Transparency=0.1})
    end)
    btn.MouseLeave:Connect(function()
        Tween(row,0.13,{BackgroundColor3=Theme.Panel,BackgroundTransparency=0.35})
        Tween(st,0.13,{Color=Theme.Border,Transparency=0.5})
    end)
    btn.MouseButton1Click:Connect(function()
        if opts.Callback then task.spawn(opts.Callback) end
    end)
    return { Set=function(_,n) lbl.Text=n end, Instance=row }
end

CreateToggle=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,42,#self._order+1)
    table.insert(self._order,row)
    local lbl=Label(row,opts.Name or "Toggle",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,6); lbl.Size=UDim2.new(1,-90,0,16)
    if opts.Description then
        local d=Label(row,opts.Description,9.5,Theme.Faint,F.Reg)
        d.Position=UDim2.new(0,14,0,23); d.Size=UDim2.new(1,-90,0,12)
    end
    local track=Frame(row,UDim2.new(0,40,0,22),UDim2.new(1,-54,0.5,-11),Theme.Input,11)
    local trackSt=Stroke(track,Theme.Border,0.3,1)
    local knob=Frame(track,UDim2.new(0,16,0,16),UDim2.new(0,3,0.5,-8),Theme.Faint,8)
    local click=Instance.new("TextButton"); click.Size=UDim2.new(1,0,1,0)
    click.BackgroundTransparency=1; click.Text=""; click.Parent=track
    local value=opts.CurrentValue==true
    local function render(animate)
        local t=animate and 0.2 or 0
        if value then
            Tween(track,t,{BackgroundColor3=Theme.DarkRed})
            Tween(knob,t,{Position=UDim2.new(0,21,0.5,-8),BackgroundColor3=Theme.Red})
            Tween(trackSt,t,{Color=Theme.Red,Transparency=0})
        else
            Tween(track,t,{BackgroundColor3=Theme.Input})
            Tween(knob,t,{Position=UDim2.new(0,3,0.5,-8),BackgroundColor3=Theme.Faint})
            Tween(trackSt,t,{Color=Theme.Border,Transparency=0.3})
        end
    end
    render(false)
    click.MouseButton1Click:Connect(function()
        value=not value; render(true)
        if opts.Callback then task.spawn(opts.Callback,value) end
        if self._onValueChange and opts.Flag then self._onValueChange(opts.Flag,value) end
    end)
    return {
        Set=function(_,v) value=v==true; render(true) end,
        Get=function(_) return value end,
        Instance=row,
    }
end

CreateSlider=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,58,#self._order+1)
    table.insert(self._order,row)
    local range=opts.Range or {0,100}; local inc=opts.Increment or 1
    local suffix=opts.Suffix or ""
    local value=tonumber(opts.CurrentValue) or range[1]
    local lbl=Label(row,opts.Name or "Slider",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,6); lbl.Size=UDim2.new(1,-80,0,16)
    local val=Label(row,tostring(value).." "..suffix,11,Theme.Red,F.Bold,Enum.TextXAlignment.Right)
    val.Position=UDim2.new(1,-80,0,6); val.Size=UDim2.new(0,66,0,16)
    local barBg=Frame(row,UDim2.new(1,-28,0,6),UDim2.new(0,14,0,34),Theme.Input,3)
    local fill=Frame(barBg,UDim2.new(0,0,1,0),nil,Theme.Red,3)
    Gradient(fill,Theme.DarkRed,Theme.Red,0)
    local knob=Frame(barBg,UDim2.new(0,12,0,12),UDim2.new(0,-6,0.5,-6),Theme.White,6)
    Stroke(knob,Theme.Red,0.2,1.2)
    local function updateBar()
        local alpha=math.clamp((value-range[1])/(range[2]-range[1]),0,1)
        Tween(fill,0.1,{Size=UDim2.new(alpha,0,1,0)})
        Tween(knob,0.1,{Position=UDim2.new(alpha,-6,0.5,-6)})
        val.Text=tostring(value).." "..suffix
    end
    updateBar()
    local dragging=false
    local function processInput(x)
        local abs=barBg.AbsolutePosition.X; local w=barBg.AbsoluteSize.X
        local a=math.clamp((x-abs)/w,0,1)
        local raw=range[1]+(range[2]-range[1])*a
        value=math.clamp(math.floor(raw/inc+0.5)*inc,range[1],range[2])
        updateBar()
        if opts.Callback then task.spawn(opts.Callback,value) end
        if self._onValueChange and opts.Flag then self._onValueChange(opts.Flag,value) end
    end
    local hitbox=Instance.new("TextButton"); hitbox.Size=UDim2.new(1,0,3,0)
    hitbox.Position=UDim2.new(0,0,-1,0); hitbox.BackgroundTransparency=1
    hitbox.Text=""; hitbox.Parent=barBg
    hitbox.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            dragging=true; processInput(input.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType==Enum.UserInputType.MouseMovement then
            local ml = UserInputService:GetMouseLocation()
            processInput(ml.X)
        elseif input.UserInputType==Enum.UserInputType.Touch then
            processInput(input.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then dragging=false end
    end)
    return {
        Set=function(_,v) value=math.clamp(v,range[1],range[2]); updateBar() end,
        Get=function(_) return value end,
        Instance=row,
    }
end

-- ═════════════════════════════════════════════
-- DROPDOWN — topmost overlay, single-open
-- ═════════════════════════════════════════════
CreateDropdown=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,40,#self._order+1)
    table.insert(self._order,row)
    local options=opts.Options or {}
    local selected=opts.CurrentOption or options[1]

    local lbl=Label(row,opts.Name or "Dropdown",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,0); lbl.Size=UDim2.new(1,-140,1,0)
    local current=Label(row,tostring(selected or "—"),11,Theme.Red,F.Bold,Enum.TextXAlignment.Right)
    current.Position=UDim2.new(1,-140,0,0); current.Size=UDim2.new(0,100,1,0)
    local chev=Label(row,"▼",10,Theme.Muted,F.Bold,Enum.TextXAlignment.Right)
    chev.Position=UDim2.new(1,-32,0,0); chev.Size=UDim2.new(0,22,1,0)

    local btn=Instance.new("TextButton")
    btn.Size=UDim2.new(1,0,1,0); btn.BackgroundTransparency=1
    btn.Text=""; btn.AutoButtonColor=false; btn.Parent=row

    local popup = nil
    local outsideConn = nil

    local function closePopup()
        if popup then pcall(function() popup:Destroy() end); popup = nil end
        if outsideConn then outsideConn:Disconnect(); outsideConn = nil end
        if ActiveDropdownClose == closePopup then ActiveDropdownClose = nil end
    end

    local function openPopup()
        -- Close any dropdown open in any other window
        closeAnyActiveDropdown()

        local holder = ensureDropdownGui()
        local btnPos = btn.AbsolutePosition
        local btnSize = btn.AbsoluteSize

        local itemH = 28
        local padH = 8
        local visibleItems = math.min(#options, 6)
        local pH = visibleItems * (itemH + 2) + padH
        local pW = btnSize.X

        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
        local spaceBelow = vp.Y - (btnPos.Y + btnSize.Y)
        local spaceAbove = btnPos.Y
        local goUp = (spaceBelow < pH + 8) and (spaceAbove > spaceBelow)

        local yPos
        if goUp then yPos = btnPos.Y - pH - 4
        else yPos = btnPos.Y + btnSize.Y + 4 end

        popup = Instance.new("ScrollingFrame")
        popup.Name = "VenomXDropdownPopup"
        popup.Size = UDim2.new(0, pW, 0, pH)
        popup.Position = UDim2.new(0, btnPos.X, 0, yPos)
        popup.BackgroundColor3 = Theme.PanelElev
        popup.BorderSizePixel = 0
        popup.ScrollBarThickness = 4
        popup.ScrollBarImageColor3 = Theme.Red
        popup.ScrollBarImageTransparency = 0.3
        popup.CanvasSize = UDim2.new(0,0,0, #options * (itemH + 2) + padH)
        popup.ScrollingDirection = Enum.ScrollingDirection.Y
        popup.ClipsDescendants = true
        popup.ZIndex = 1
        popup.Parent = holder
        Corner(popup, 8)
        Stroke(popup, Theme.Red, 0.15, 1.4)

        local pad = Instance.new("UIPadding")
        pad.PaddingTop = UDim.new(0, 4)
        pad.PaddingBottom = UDim.new(0, 4)
        pad.PaddingLeft = UDim.new(0, 4)
        pad.PaddingRight = UDim.new(0, 4)
        pad.Parent = popup

        local pl = Instance.new("UIListLayout")
        pl.Padding = UDim.new(0, 2)
        pl.SortOrder = Enum.SortOrder.LayoutOrder
        pl.Parent = popup

        for i,opt in ipairs(options) do
            local r = Instance.new("TextButton")
            r.Size = UDim2.new(1, 0, 0, itemH)
            r.BackgroundColor3 = Theme.Input
            r.BackgroundTransparency = 1
            r.BorderSizePixel = 0
            r.Text = ""
            r.AutoButtonColor = false
            r.LayoutOrder = i
            r.ZIndex = 2
            r.Parent = popup
            Corner(r, 6)
            local l = Label(r, tostring(opt), 11, Theme.Muted, F.Med)
            l.Position = UDim2.new(0, 10, 0, 0)
            l.Size = UDim2.new(1, -20, 1, 0)
            l.ZIndex = 3
            r.MouseEnter:Connect(function()
                Tween(r, 0.1, {BackgroundTransparency = 0})
                Tween(l, 0.1, {TextColor3 = Theme.White})
            end)
            r.MouseLeave:Connect(function()
                Tween(r, 0.1, {BackgroundTransparency = 1})
                Tween(l, 0.1, {TextColor3 = Theme.Muted})
            end)
            r.MouseButton1Click:Connect(function()
                selected = opt
                current.Text = tostring(opt)
                closePopup()
                if opts.Callback then task.spawn(opts.Callback, opt) end
                if self._onValueChange and opts.Flag then self._onValueChange(opts.Flag, opt) end
            end)
        end

        ActiveDropdownClose = closePopup

        -- Outside click closes it
        outsideConn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType ~= Enum.UserInputType.MouseButton1
                and input.UserInputType ~= Enum.UserInputType.Touch then return end
            if not popup then return end
            local pos = input.Position
            local pPos = popup.AbsolutePosition
            local pSize = popup.AbsoluteSize
            local insidePopup = pos.X >= pPos.X and pos.X <= pPos.X + pSize.X
                and pos.Y >= pPos.Y and pos.Y <= pPos.Y + pSize.Y
            local bPos = btn.AbsolutePosition
            local bSize = btn.AbsoluteSize
            local insideBtn = pos.X >= bPos.X and pos.X <= bPos.X + bSize.X
                and pos.Y >= bPos.Y and pos.Y <= bPos.Y + bSize.Y
            if not insidePopup and not insideBtn then
                closePopup()
            end
        end)
    end

    btn.MouseButton1Click:Connect(function()
        if popup then closePopup() else openPopup() end
    end)

    -- Auto-close if the owning window is destroyed
    self._window._Gui.Destroying:Connect(function() closePopup() end)

    return {
        Set=function(_,v) selected=v; current.Text=tostring(v) end,
        Get=function(_) return selected end,
        Instance=row,
    }
end

CreateKeybind=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,38,#self._order+1)
    table.insert(self._order,row)
    local current=opts.CurrentKeybind or "Q"
    local listening=false
    local lbl=Label(row,opts.Name or "Keybind",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,0); lbl.Size=UDim2.new(1,-100,1,0)
    local keyBox=Instance.new("TextButton")
    keyBox.Size=UDim2.new(0,68,0,24); keyBox.Position=UDim2.new(1,-80,0.5,-12)
    keyBox.BackgroundColor3=Theme.Input; keyBox.BorderSizePixel=0
    keyBox.Text=current; keyBox.TextColor3=Theme.Red; keyBox.TextSize=11
    keyBox.Font=F.Black; keyBox.AutoButtonColor=false; keyBox.Parent=row
    Corner(keyBox,6); Stroke(keyBox,Theme.Border,0.3,1)
    keyBox.MouseButton1Click:Connect(function()
        listening=true; keyBox.Text="..."; keyBox.TextColor3=Theme.Muted
    end)
    UserInputService.InputBegan:Connect(function(input,gp)
        if not listening then return end
        if input.UserInputType==Enum.UserInputType.Keyboard then
            current=input.KeyCode.Name; keyBox.Text=current; keyBox.TextColor3=Theme.Red
            listening=false
            if opts.Callback then task.spawn(opts.Callback,current) end
            if self._onValueChange and opts.Flag then self._onValueChange(opts.Flag,current) end
        end
    end)
    UserInputService.InputBegan:Connect(function(input,gp)
        if gp then return end
        if input.UserInputType==Enum.UserInputType.Keyboard
            and input.KeyCode.Name==current and not listening then
            if opts.Callback then task.spawn(opts.Callback,current) end
        end
    end)
    return {
        Set=function(_,k) current=k; keyBox.Text=k end,
        Get=function(_) return current end,
        Instance=row,
    }
end

CreateInput=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,40,#self._order+1)
    table.insert(self._order,row)
    local lbl=Label(row,opts.Name or "Input",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,0); lbl.Size=UDim2.new(0.45,-14,1,0)
    local box=Instance.new("TextBox")
    box.Size=UDim2.new(0.55,-20,0,26); box.Position=UDim2.new(0.45,0,0.5,-13)
    box.BackgroundColor3=Theme.Input; box.BorderSizePixel=0
    box.Text=opts.CurrentValue or ""; box.PlaceholderText=opts.Placeholder or "..."
    box.PlaceholderColor3=Theme.Faint; box.TextColor3=Theme.White
    box.TextSize=11; box.Font=F.Med; box.ClearTextOnFocus=false; box.Parent=row
    Corner(box,6); local bst=Stroke(box,Theme.Border,0.3,1)
    box.Focused:Connect(function() Tween(bst,0.1,{Color=Theme.Red,Transparency=0}) end)
    box.FocusLost:Connect(function(enter)
        Tween(bst,0.1,{Color=Theme.Border,Transparency=0.3})
        if opts.Callback then task.spawn(opts.Callback,box.Text,enter) end
        if self._onValueChange and opts.Flag then self._onValueChange(opts.Flag,box.Text) end
    end)
    return {
        Set=function(_,v) box.Text=v end,
        Get=function(_) return box.Text end,
        Instance=row,
    }
end

CreateParagraph=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,opts.Height or 74,#self._order+1)
    table.insert(self._order,row)
    local t=Label(row,opts.Title or "Info",12,Theme.Red,F.Bold)
    t.Position=UDim2.new(0,14,0,8); t.Size=UDim2.new(1,-28,0,14)
    local c=Instance.new("TextLabel"); c.BackgroundTransparency=1
    c.Text=opts.Content or ""; c.TextColor3=Theme.Muted; c.TextSize=10.5; c.Font=F.Reg
    c.TextXAlignment=Enum.TextXAlignment.Left; c.TextYAlignment=Enum.TextYAlignment.Top
    c.TextWrapped=true; c.Position=UDim2.new(0,14,0,26)
    c.Size=UDim2.new(1,-28,1,-32); c.Parent=row
    return {
        SetTitle=function(_,v) t.Text=v end,
        SetContent=function(_,v) c.Text=v end,
        Set=function(_,v) c.Text=v end,
        Instance=row,
    }
end

CreateColorPicker=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,38,#self._order+1)
    table.insert(self._order,row)
    local lbl=Label(row,opts.Name or "Color",12,Theme.White,F.Bold)
    lbl.Position=UDim2.new(0,14,0,0); lbl.Size=UDim2.new(1,-70,1,0)
    local swatch=Frame(row,UDim2.new(0,26,0,22),UDim2.new(1,-40,0.5,-11),opts.CurrentColor or Theme.Red,5)
    Stroke(swatch,Theme.Border,0.4,1)
    local btn=Instance.new("TextButton"); btn.Size=UDim2.new(1,0,1,0)
    btn.BackgroundTransparency=1; btn.Text=""; btn.Parent=row
    btn.MouseButton1Click:Connect(function()
        if opts.Callback then task.spawn(opts.Callback,swatch.BackgroundColor3) end
    end)
    return {
        Set=function(_,c) swatch.BackgroundColor3=c end,
        Get=function(_) return swatch.BackgroundColor3 end,
        Instance=row,
    }
end

CreateStatusCard=function(self,opts)
    opts=opts or {}
    local row,st=createRow(self.Content,68,#self._order+1)
    table.insert(self._order,row)
    local head=Label(row,opts.Title or "STATUS",9,Theme.Faint,F.Black)
    head.Position=UDim2.new(0,14,0,8); head.Size=UDim2.new(1,-28,0,10)
    local val=Label(row,opts.Value or "Ready",12,Theme.White,F.Med)
    val.Position=UDim2.new(0,14,0,22); val.Size=UDim2.new(1,-100,0,16)
    val.TextTruncate=Enum.TextTruncate.AtEnd
    local counter=Label(row,opts.Counter or "",11,Theme.Faint,F.Mono,Enum.TextXAlignment.Right)
    counter.Position=UDim2.new(1,-100,0,22); counter.Size=UDim2.new(0,86,0,16)
    local bg=Frame(row,UDim2.new(1,-28,0,3),UDim2.new(0,14,1,-12),Theme.Input,2)
    local fill=Frame(bg,UDim2.new(0,0,1,0),nil,Theme.Red,2)
    Gradient(fill,Theme.DarkRed,Theme.RedGlow,0)
    return {
        Set=function(_,v,pct,cnt)
            val.Text=v or val.Text
            if cnt then counter.Text=cnt end
            if pct then Tween(fill,0.15,{Size=UDim2.new(math.clamp(pct/100,0,1),0,1,0)}) end
        end,
        Instance=row,
    }
end

-- ═════════════════════════════════════════════
-- WINDOW CLASS
-- ═════════════════════════════════════════════
local Window={}
Window.__index=Window

local function applySidebarLayout(shell)
    local headerH = 56
    local sb = shell.Sidebar
    local ct = shell.Content
    local ctl = shell.CtlFrame
    local lay = sb:FindFirstChildOfClass("UIListLayout")
    local isVert = SIDEBAR_ORIENTATION == "vertical"
    local stretched = SIDEBAR_STRETCHED
    local sbW = isVert and (stretched and 130 or 54) or 54

    if isVert then
        sb.Size = UDim2.new(0, sbW, 1, -headerH - 22)
        sb.Position = UDim2.new(0, 8, 0, headerH + 6)
        if lay then
            lay.FillDirection = Enum.FillDirection.Vertical
            lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
            lay.VerticalAlignment = Enum.VerticalAlignment.Top
        end
        ct.Size = UDim2.new(1, -sbW - 24, 1, -headerH - 22)
        ct.Position = UDim2.new(0, sbW + 16, 0, headerH + 6)
        if ctl then ctl.Size = UDim2.new(1, 0, 0, 26) end
    else
        sb.Size = UDim2.new(1, -16, 0, 44)
        sb.Position = UDim2.new(0, 8, 0, headerH + 6)
        if lay then
            lay.FillDirection = Enum.FillDirection.Horizontal
            lay.HorizontalAlignment = Enum.HorizontalAlignment.Left
            lay.VerticalAlignment = Enum.VerticalAlignment.Center
        end
        ct.Size = UDim2.new(1, -16, 1, -headerH - 44 - 22)
        ct.Position = UDim2.new(0, 8, 0, headerH + 44 + 14)
        if ctl then ctl.Size = UDim2.new(0, 60, 1, 0) end
    end
end

local function refreshTabButtons(self)
    local stretched = SIDEBAR_STRETCHED
    local isVert = SIDEBAR_ORIENTATION == "vertical"
    for _, t in ipairs(self._Tabs) do
        local btn = t._Btn
        local lbl = t._BtnLbl
        local det = t._Detach
        if isVert then
            if stretched then
                btn.Size = UDim2.new(1, 0, 0, 36)
                lbl.Text = "(" .. t._short .. ")  " .. t._name
                lbl.Size = UDim2.new(1, -30, 1, 0)
                lbl.Position = UDim2.new(0, 10, 0, 0)
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                det.Visible = true
            else
                btn.Size = UDim2.new(0, 40, 0, 40)
                lbl.Text = "(" .. t._short .. ")"
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.Position = UDim2.new(0, 0, 0, 0)
                lbl.TextXAlignment = Enum.TextXAlignment.Center
                det.Visible = false
            end
        else
            if stretched then
                btn.Size = UDim2.new(0, 120, 0, 34)
                lbl.Text = "(" .. t._short .. ") " .. t._name
                lbl.Size = UDim2.new(1, -30, 1, 0)
                lbl.Position = UDim2.new(0, 8, 0, 0)
                lbl.TextXAlignment = Enum.TextXAlignment.Left
                det.Visible = true
            else
                btn.Size = UDim2.new(0, 44, 0, 32)
                lbl.Text = "(" .. t._short .. ")"
                lbl.Size = UDim2.new(1, 0, 1, 0)
                lbl.Position = UDim2.new(0, 0, 0, 0)
                lbl.TextXAlignment = Enum.TextXAlignment.Center
                det.Visible = false
            end
        end
    end
end

function Window:CreateTab(name,icon,short)
    local tab={
        _window=self, _name=name or "Tab", _icon=icon or "•",
        _short=short or string.upper(string.sub(name or "T",1,1)),
        _order={}, _flagStore={},
    }

    local page=Instance.new("Frame")
    page.Name="Page_"..(name or "Tab")
    page.Size=UDim2.new(1,0,1,0); page.BackgroundTransparency=1
    page.Visible=false; page.ClipsDescendants=true; page.Parent=self._Shell.Content

    local scroll=Instance.new("ScrollingFrame")
    scroll.Size=UDim2.new(1,0,1,0); scroll.BackgroundTransparency=1
    scroll.BorderSizePixel=0; scroll.ScrollBarThickness=6
    scroll.ScrollBarImageColor3=Theme.Red; scroll.ScrollBarImageTransparency=0.4
    scroll.CanvasSize=UDim2.new(0,0,0,0)
    scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y
    scroll.ScrollingDirection=Enum.ScrollingDirection.Y
    scroll.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    scroll.Parent=page; Pad(scroll,6,6,6,12)
    local layout=Instance.new("UIListLayout")
    layout.Padding=UDim.new(0,6); layout.SortOrder=Enum.SortOrder.LayoutOrder
    layout.Parent=scroll

    tab.Content=scroll; tab.Page=page

    local tabBtn=Instance.new("TextButton")
    tabBtn.Size=UDim2.new(0,40,0,40); tabBtn.BackgroundColor3=Theme.PanelElev
    tabBtn.BackgroundTransparency=1; tabBtn.BorderSizePixel=0; tabBtn.Text=""
    tabBtn.AutoButtonColor=false; tabBtn.LayoutOrder=#self._Tabs+1
    tabBtn.Parent=self._Shell.Sidebar; Corner(tabBtn,8)
    local tbSt=Stroke(tabBtn,Theme.Red,1,1)

    local tabLbl=Label(tabBtn,"("..tab._short..")",11,Theme.Muted,F.Bold,Enum.TextXAlignment.Center)
    tabLbl.Size=UDim2.new(1,0,1,0)

    local detach=Instance.new("TextButton")
    detach.Size=UDim2.new(0,18,0,18); detach.Position=UDim2.new(1,-22,0,3)
    detach.BackgroundColor3=Theme.PanelHi; detach.BackgroundTransparency=0.4
    detach.BorderSizePixel=0; detach.Text="⧉"; detach.TextColor3=Theme.Faint
    detach.TextSize=11; detach.Font=F.Bold; detach.AutoButtonColor=false
    detach.Visible=false; detach.ZIndex=3; detach.Parent=tabBtn; Corner(detach,5)

    tab._Btn=tabBtn; tab._BtnLbl=tabLbl; tab._BtnSt=tbSt; tab._Detach=detach

    table.insert(self._Tabs,tab)

    local function activate()
        for _,t in ipairs(self._Tabs) do
            t.Page.Visible=(t==tab and not self._Detached[t])
            local active=(t==tab)
            Tween(t._Btn,0.14,{
                BackgroundTransparency=active and 0 or 1,
                BackgroundColor3=active and Theme.DarkRed or Theme.PanelElev,
            })
            Tween(t._BtnLbl,0.14,{TextColor3=active and Theme.Red or Theme.Muted})
            Tween(t._BtnSt,0.14,{Transparency=active and 0 or 1})
        end
        self._ActiveTab=tab
    end

    tabBtn.MouseButton1Click:Connect(activate)
    detach.MouseButton1Click:Connect(function() self:_detachTab(tab) end)
    detach.MouseEnter:Connect(function()
        Tween(detach,0.1,{BackgroundTransparency=0,TextColor3=Theme.Red})
    end)
    detach.MouseLeave:Connect(function()
        Tween(detach,0.1,{BackgroundTransparency=0.4,TextColor3=Theme.Faint})
    end)

    if #self._Tabs==1 then task.defer(activate) end

    tab._onValueChange=function(flag,value) self:_storeFlag(flag,value) end

    tab.CreateSection=CreateSection
    tab.CreateButton=CreateButton
    tab.CreateToggle=CreateToggle
    tab.CreateSlider=CreateSlider
    tab.CreateDropdown=CreateDropdown
    tab.CreateKeybind=CreateKeybind
    tab.CreateInput=CreateInput
    tab.CreateParagraph=CreateParagraph
    tab.CreateColorPicker=CreateColorPicker
    tab.CreateStatusCard=CreateStatusCard

    refreshTabButtons(self)
    return tab
end

function Window:_detachTab(tab)
    if self._Detached[tab] then
        self._Detached[tab].Gui.Enabled = true
        return
    end
    local gui=Instance.new("ScreenGui")
    gui.Name="VenomXDetached_"..tab._name; gui.ResetOnSpawn=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.IgnoreGuiInset=true
    parentToGui(gui)

    local parts=makeWindowShell(gui,{Name=tab._name},true,tab._name)
    local shell,header,content=parts.Shell,parts.Header,parts.Content

    parts.GearBtn.Visible = false
    parts.Sidebar.Visible = false
    parts.CtlFrame.Visible = false
    content.Size = UDim2.new(1, -16, 1, -70)
    content.Position = UDim2.new(0, 8, 0, 62)

    local lockState = { locked = false }
    local lockBtn = Instance.new("TextButton")
    lockBtn.Size = UDim2.new(0, 28, 0, 28)
    lockBtn.Position = UDim2.new(1, -130, 0.5, -14)
    lockBtn.BackgroundColor3 = Theme.PanelElev
    lockBtn.BackgroundTransparency = 0.25
    lockBtn.BorderSizePixel = 0
    lockBtn.Text = "🔓"
    lockBtn.TextColor3 = Theme.Muted
    lockBtn.TextSize = 13
    lockBtn.Font = F.Bold
    lockBtn.AutoButtonColor = false
    lockBtn.Parent = parts.Header
    Corner(lockBtn, 6)
    local lkSt = Stroke(lockBtn, Theme.Border, 0.4, 1)
    lockBtn.MouseEnter:Connect(function()
        Tween(lockBtn, 0.13, {BackgroundColor3 = Theme.DarkRed, TextColor3 = Theme.Red})
        Tween(lkSt, 0.13, {Color = Theme.Red, Transparency = 0})
    end)
    lockBtn.MouseLeave:Connect(function()
        if lockState.locked then return end
        Tween(lockBtn, 0.13, {BackgroundColor3 = Theme.PanelElev, TextColor3 = Theme.Muted})
        Tween(lkSt, 0.13, {Color = Theme.Border, Transparency = 0.4})
    end)
    lockBtn.MouseButton1Click:Connect(function()
        lockState.locked = not lockState.locked
        if lockState.locked then
            lockBtn.Text = "🔒"
            Tween(lockBtn, 0.12, {BackgroundColor3 = Theme.DarkRed, TextColor3 = Theme.Red})
            Tween(lkSt, 0.12, {Color = Theme.Red, Transparency = 0})
        else
            lockBtn.Text = "🔓"
            Tween(lockBtn, 0.12, {BackgroundColor3 = Theme.PanelElev, TextColor3 = Theme.Muted})
            Tween(lkSt, 0.12, {Color = Theme.Border, Transparency = 0.4})
        end
    end)

    local originalParent = tab.Page.Parent
    local originalSize = tab.Page.Size
    local originalPos = tab.Page.Position
    tab.Page.Parent = content
    tab.Page.Size = UDim2.new(1, 0, 1, 0)
    tab.Page.Position = UDim2.new(0, 0, 0, 0)
    tab.Page.Visible = true

    tab._Btn.BackgroundColor3 = Theme.Input
    tab._BtnLbl.TextColor3 = Theme.Faint

    makeDraggable(header, shell, {parts.Glow, parts.Glow2}, lockState)
    makeResizable(shell, 260, 180, {
        {Obj=parts.Glow, Offset=24},{Obj=parts.Glow2, Offset=10},
    })

    local function restore()
        tab.Page.Parent = originalParent
        tab.Page.Size = originalSize
        tab.Page.Position = originalPos
        tab.Page.Visible = (tab == self._ActiveTab)
        tab._Btn.BackgroundColor3 = (tab == self._ActiveTab) and Theme.DarkRed or Theme.PanelElev
        tab._BtnLbl.TextColor3 = (tab == self._ActiveTab) and Theme.Red or Theme.Muted
        gui:Destroy()
        self._Detached[tab] = nil
    end

    parts.CloseBtn.MouseButton1Click:Connect(restore)

    local col=false
    local expandedSize = shell.Size
    parts.ColBtn.MouseButton1Click:Connect(function()
        col=not col
        if col then
            expandedSize = shell.Size
            content.Visible=false
            parts.Resize.Visible = false
            Tween(shell,0.2,{Size=UDim2.new(0,shell.Size.X.Offset,0,56)})
            Tween(parts.Glow,0.2,{Size=UDim2.new(0,shell.Size.X.Offset+24,0,80)})
            Tween(parts.Glow2,0.2,{Size=UDim2.new(0,shell.Size.X.Offset+10,0,66)})
            parts.ColBtn.Text="+"
        else
            Tween(shell,0.2,{Size=expandedSize})
            Tween(parts.Glow,0.2,{Size=UDim2.new(0,expandedSize.X.Offset+24,0,expandedSize.Y.Offset+24)})
            Tween(parts.Glow2,0.2,{Size=UDim2.new(0,expandedSize.X.Offset+10,0,expandedSize.Y.Offset+10)})
            task.delay(0.1,function()
                content.Visible = true
                parts.Resize.Visible = true
            end)
            parts.ColBtn.Text="−"
        end
    end)

    self._Detached[tab]={Gui=gui,Shell=shell}
end

function Window:_toggleCloseMode(shell,glow,glow2,gui)
    local popup=Instance.new("Frame")
    popup.Size=UDim2.new(0,210,0,74); popup.Position=UDim2.new(1,-225,0,60)
    popup.BackgroundColor3=Theme.PanelElev; popup.BorderSizePixel=0
    popup.ZIndex=100; popup.Parent=shell
    Corner(popup,10); Stroke(popup,Theme.Red,0.3,1.2)

    local t=Label(popup,"CLOSE BEHAVIOR",9,Theme.Faint,F.Black)
    t.Position=UDim2.new(0,12,0,6); t.Size=UDim2.new(1,-24,0,12)

    local function mkOption(label,yPos,mode)
        local b=Instance.new("TextButton")
        b.Size=UDim2.new(1,-24,0,22); b.Position=UDim2.new(0,12,0,yPos)
        b.BackgroundColor3=(CLOSE_MODE==mode) and Theme.DarkRed or Theme.Input
        b.BackgroundTransparency=(CLOSE_MODE==mode) and 0.2 or 0.5
        b.BorderSizePixel=0; b.Text=label
        b.TextColor3=(CLOSE_MODE==mode) and Theme.Red or Theme.Muted
        b.TextSize=11; b.Font=F.Bold; b.AutoButtonColor=false; b.Parent=popup
        Corner(b,6); local st=Stroke(b,Theme.Border,0.4,1)
        b.MouseEnter:Connect(function()
            Tween(b,0.1,{BackgroundTransparency=0.15})
            Tween(st,0.1,{Color=Theme.Red,Transparency=0.15})
        end)
        b.MouseLeave:Connect(function()
            Tween(b,0.1,{BackgroundTransparency=(CLOSE_MODE==mode) and 0.2 or 0.5})
            Tween(st,0.1,{Color=Theme.Border,Transparency=0.4})
        end)
        b.MouseButton1Click:Connect(function()
            CLOSE_MODE=mode
            for _,c in ipairs(popup:GetChildren()) do
                if c:IsA("TextButton") then
                    local isActive = c.Text==label
                    Tween(c,0.1,{
                        BackgroundColor3=isActive and Theme.DarkRed or Theme.Input,
                        BackgroundTransparency=isActive and 0.2 or 0.5,
                        TextColor3=isActive and Theme.Red or Theme.Muted,
                    })
                end
            end
            task.wait(0.15); popup:Destroy()
        end)
    end

    mkOption("Blob    (default)",46,"blob")
    mkOption("Close  (close)",22,"close")

    local fade=Instance.new("TextButton")
    fade.Size=UDim2.new(1,0,1,0); fade.BackgroundTransparency=1
    fade.Text=""; fade.ZIndex=99; fade.Parent=shell
    fade.MouseButton1Click:Connect(function() fade:Destroy(); popup:Destroy() end)
end

-- ═════════════════════════════════════════════
-- CREATE WINDOW
-- ═════════════════════════════════════════════
function VenomX:CreateWindow(config)
    config=config or {}
    local name=config.Name or "VenomX Window"
    local loadingTitle=config.LoadingTitle or name
    local loadingSub=config.LoadingSubtitle or "by the VenomX Team"

    ShowLoadingScreen(loadingTitle,loadingSub)
    task.wait(1.9)

    if config.KeySystem and config.KeySettings then
        local done=false
        ShowKeySystem(config.KeySettings,function() done=true end)
        while not done do task.wait(0.1) end
        task.wait(0.3)
    end

    local gui=Instance.new("ScreenGui")
    gui.Name="VenomX_"..name:gsub("%s+","_"); gui.ResetOnSpawn=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.IgnoreGuiInset=true
    parentToGui(gui)

    local w=setmetatable({
        _Gui=gui, _Tabs={}, _Detached={}, _Flags={}, _Config=config,
    },Window)

    local parts=makeWindowShell(gui,config,false)
    w._Shell=parts; w._Header=parts.Header

    makeDraggable(parts.Header,parts.Shell,{parts.Glow,parts.Glow2})
    makeResizable(parts.Shell,300,200,{
        {Obj=parts.Glow,Offset=24},
        {Obj=parts.Glow2,Offset=10},
    })

    local ctlStretch=Instance.new("TextButton")
    ctlStretch.Size=UDim2.new(0,22,0,22); ctlStretch.BackgroundColor3=Theme.PanelElev
    ctlStretch.BorderSizePixel=0; ctlStretch.Text="↔"; ctlStretch.TextColor3=Theme.Muted
    ctlStretch.TextSize=12; ctlStretch.Font=F.Bold; ctlStretch.AutoButtonColor=false
    ctlStretch.LayoutOrder=1; ctlStretch.Parent=parts.CtlFrame
    Corner(ctlStretch,5); Stroke(ctlStretch,Theme.Border,0.5,1)
    ctlStretch.MouseEnter:Connect(function()
        Tween(ctlStretch,0.1,{BackgroundColor3=Theme.DarkRed,TextColor3=Theme.Red})
    end)
    ctlStretch.MouseLeave:Connect(function()
        Tween(ctlStretch,0.1,{BackgroundColor3=Theme.PanelElev,TextColor3=Theme.Muted})
    end)

    local ctlOrient=Instance.new("TextButton")
    ctlOrient.Size=UDim2.new(0,22,0,22); ctlOrient.BackgroundColor3=Theme.PanelElev
    ctlOrient.BorderSizePixel=0; ctlOrient.Text="⟳"; ctlOrient.TextColor3=Theme.Muted
    ctlOrient.TextSize=12; ctlOrient.Font=F.Bold; ctlOrient.AutoButtonColor=false
    ctlOrient.LayoutOrder=2; ctlOrient.Parent=parts.CtlFrame
    Corner(ctlOrient,5); Stroke(ctlOrient,Theme.Border,0.5,1)
    ctlOrient.MouseEnter:Connect(function()
        Tween(ctlOrient,0.1,{BackgroundColor3=Theme.DarkRed,TextColor3=Theme.Red})
    end)
    ctlOrient.MouseLeave:Connect(function()
        Tween(ctlOrient,0.1,{BackgroundColor3=Theme.PanelElev,TextColor3=Theme.Muted})
    end)

    applySidebarLayout(parts)

    ctlStretch.MouseButton1Click:Connect(function()
        SIDEBAR_STRETCHED = not SIDEBAR_STRETCHED
        applySidebarLayout(parts)
        refreshTabButtons(w)
    end)
    ctlOrient.MouseButton1Click:Connect(function()
        SIDEBAR_ORIENTATION = (SIDEBAR_ORIENTATION == "vertical") and "horizontal" or "vertical"
        applySidebarLayout(parts)
        refreshTabButtons(w)
    end)

    local pulseConn
    local function setPill(state,color)
        parts.PillTxt.Text=state; parts.PillDot.BackgroundColor3=color
        parts.PillTxt.TextColor3=color
    end
    function w:_setPill(state,color)
        if pulseConn then pulseConn:Disconnect(); pulseConn=nil end
        setPill(state,color)
        if state=="Building" or state=="Working" then
            local t=0
            pulseConn=RunService.Heartbeat:Connect(function(dt)
                t=t+dt; local a=0.5+math.sin(t*5)*0.5
                parts.PillDot.BackgroundColor3=color:Lerp(Theme.White,a)
            end)
        end
    end
    setPill("Idle",Theme.Success)

    parts.GearBtn.MouseButton1Click:Connect(function()
        w:_toggleCloseMode(parts.Shell,parts.Glow,parts.Glow2,gui)
    end)

    local collapsed=false
    local lastExpandedShellSize = parts.Shell.Size

    parts.ColBtn.MouseButton1Click:Connect(function()
        collapsed = not collapsed
        if collapsed then
            lastExpandedShellSize = parts.Shell.Size
            local wNow = parts.Shell.Size.X.Offset
            parts.Sidebar.Visible = false
            parts.Content.Visible = false
            parts.Resize.Visible = false
            Tween(parts.Shell, 0.24, {Size = UDim2.new(0, wNow, 0, 56)})
            Tween(parts.Glow,  0.24, {Size = UDim2.new(0, wNow + 24, 0, 80)})
            Tween(parts.Glow2, 0.24, {Size = UDim2.new(0, wNow + 10, 0, 66)})
            parts.ColBtn.Text = "+"
        else
            local wNow = lastExpandedShellSize.X.Offset
            local hNow = lastExpandedShellSize.Y.Offset
            Tween(parts.Shell, 0.24, {Size = lastExpandedShellSize})
            Tween(parts.Glow,  0.24, {Size = UDim2.new(0, wNow + 24, 0, hNow + 24)})
            Tween(parts.Glow2, 0.24, {Size = UDim2.new(0, wNow + 10, 0, hNow + 10)})
            task.delay(0.1, function()
                parts.Sidebar.Visible = true
                parts.Content.Visible = true
                parts.Resize.Visible = true
            end)
            parts.ColBtn.Text = "−"
        end
    end)

    parts.CloseBtn.MouseButton1Click:Connect(function()
        if CLOSE_MODE=="close" then
            local done = false
            local function finish()
                if done then return end
                done = true
                pcall(function() gui.Enabled = false end)
                pcall(function() gui:Destroy() end)
            end
            Tween(parts.Shell,0.24,{Size=UDim2.new(0,10,0,10),BackgroundTransparency=1})
            Tween(parts.Glow,0.24,{Size=UDim2.new(0,10,0,10),BackgroundTransparency=1})
            Tween(parts.Glow2,0.24,{Size=UDim2.new(0,10,0,10),BackgroundTransparency=1})
            task.delay(0.26, finish)
            task.delay(1, finish)
        else
            local blob=Instance.new("TextButton")
            blob.Size=UDim2.new(0,20,0,20); blob.AnchorPoint=Vector2.new(0.5,0)
            blob.Position=UDim2.new(0.5,0,0,12); blob.BackgroundColor3=Theme.DarkRed
            blob.BackgroundTransparency=0.15; blob.BorderSizePixel=0
            blob.Text="VX"; blob.TextColor3=Theme.Red; blob.TextSize=22
            blob.Font=F.Title; blob.AutoButtonColor=false; blob.TextTransparency=1
            blob.Parent=gui; Corner(blob,22); Stroke(blob,Theme.Red,0.25,1.5)
            Gradient(blob,Color3.fromRGB(90,0,10),Color3.fromRGB(25,0,4),90)
            parts.Shell.Visible=false; parts.Glow.Visible=false; parts.Glow2.Visible=false
            Tween(blob,0.3,{Size=UDim2.new(0,105,0,45),TextTransparency=0})
            local dragging=false
            local dragStart=nil
            local startPos=nil
            local moved=false
            local trackedInput=nil
            blob.InputBegan:Connect(function(input)
                if input.UserInputType==Enum.UserInputType.MouseButton1
                    or input.UserInputType==Enum.UserInputType.Touch then
                    dragging=true; moved=false
                    trackedInput=input
                    dragStart=input.Position; startPos=blob.Position
                end
            end)
            UserInputService.InputChanged:Connect(function(input)
                if not dragging then return end
                if trackedInput and input~=trackedInput then return end
                if input.UserInputType==Enum.UserInputType.MouseMovement
                    or input.UserInputType==Enum.UserInputType.Touch then
                    local d=Vector2.new(input.Position.X-dragStart.X, input.Position.Y-dragStart.Y)
                    if d.Magnitude>4 then moved=true end
                    blob.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,
                                            startPos.Y.Scale,startPos.Y.Offset+d.Y)
                end
            end)
            UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType==Enum.UserInputType.MouseButton1
                    or input.UserInputType==Enum.UserInputType.Touch then
                    dragging=false; trackedInput=nil
                end
            end)
            blob.MouseButton1Click:Connect(function()
                if moved then return end
                Tween(blob,0.15,{Size=UDim2.new(0,20,0,20),TextTransparency=1})
                task.wait(0.18); blob:Destroy()
                parts.Shell.Visible=true; parts.Glow.Visible=true; parts.Glow2.Visible=true
                local wNow = lastExpandedShellSize.X.Offset
                local hNow = lastExpandedShellSize.Y.Offset
                parts.Shell.Size=UDim2.new(0,10,0,10)
                parts.Glow.Size=UDim2.new(0,10,0,10)
                parts.Glow2.Size=UDim2.new(0,10,0,10)
                Tween(parts.Shell,0.3,{Size=lastExpandedShellSize})
                Tween(parts.Glow,0.3,{Size=UDim2.new(0,wNow+24,0,hNow+24)})
                Tween(parts.Glow2,0.3,{Size=UDim2.new(0,wNow+10,0,hNow+10)})
            end)
        end
    end)

    if config.ConfigurationSaving and config.ConfigurationSaving.Enabled then
        w._ConfigPath=(config.ConfigurationSaving.FolderName and (config.ConfigurationSaving.FolderName.."/") or "")
            ..(config.ConfigurationSaving.FileName or "VenomX")
    end
    -- ═════════════════════════════════════════════
    -- SAFE CHORD KEYBIND ENGINE (V + X)
    -- ═════════════════════════════════════════════
    local activeKeys = {}

    local toggleConn1 = UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end -- Don't trigger while typing in chat

        if input.UserInputType == Enum.UserInputType.Keyboard then
            activeKeys[input.KeyCode] = true

            -- Check if both V and X are currently held down
            if activeKeys[Enum.KeyCode.V] and activeKeys[Enum.KeyCode.X] then
                -- Clear key states immediately to prevent firing multiple times per frame
                activeKeys[Enum.KeyCode.V] = nil
                activeKeys[Enum.KeyCode.X] = nil

                -- Directly call the UI framework's native close function safely
                if parts and parts.Shell and parts.Shell.Visible then
                    task.spawn(function()
                        -- We call the toggle close mode logic or framework state directly
                        -- This matches the exact internal logic of your parts.CloseBtn click connection
                        if CLOSE_MODE == "close" then
                            local done = false
                            local function finish()
                                if done then return end
                                done = true
                                pcall(function() gui.Enabled = false end)
                                pcall(function() gui:Destroy() end)
                            end
                            Tween(parts.Shell, 0.24, {Size = UDim2.new(0, 10, 0, 10), BackgroundTransparency = 1})
                            Tween(parts.Glow,  0.24, {Size = UDim2.new(0, 10, 0, 10), BackgroundTransparency = 1})
                            Tween(parts.Glow2, 0.24, {Size = UDim2.new(0, 10, 0, 10), BackgroundTransparency = 1})
                            task.delay(0.26, finish)
                            task.delay(1, finish)
                        else
                            -- BLOB MODE
                            local blob = Instance.new("TextButton")
                            blob.Size = UDim2.new(0, 20, 0, 20)
                            blob.AnchorPoint = Vector2.new(0.5, 0)
                            blob.Position = UDim2.new(0.5, 0, 0, 12)
                            blob.BackgroundColor3 = Theme.DarkRed
                            blob.BackgroundTransparency = 0.15
                            blob.BorderSizePixel = 0
                            blob.Text = "VX"
                            blob.TextColor3 = Theme.Red
                            blob.TextSize = 22
                            blob.Font = F.Title
                            blob.AutoButtonColor = false
                            blob.TextTransparency = 1
                            blob.Parent = gui
                            Corner(blob, 22)
                            Stroke(blob, Theme.Red, 0.25, 1.5)
                            Gradient(blob, Color3.fromRGB(90, 0, 10), Color3.fromRGB(25, 0, 4), 90)

                            parts.Shell.Visible = false
                            parts.Glow.Visible = false
                            parts.Glow2.Visible = false

                            Tween(blob, 0.3, {Size = UDim2.new(0, 105, 0, 45), TextTransparency = 0})

                            -- Setup drag & click behaviors for the new blob button
                            local dragging = false
                            local dragStart = nil
                            local startPos = nil
                            local moved = false
                            local trackedInput = nil

                            blob.InputBegan:Connect(function(bInput)
                                if bInput.UserInputType == Enum.UserInputType.MouseButton1 or bInput.UserInputType == Enum.UserInputType.Touch then
                                    dragging = true
                                    moved = false
                                    trackedInput = bInput
                                    dragStart = bInput.Position
                                    startPos = blob.Position
                                end
                            end)

                            UserInputService.InputChanged:Connect(function(bInput)
                                if not dragging then return end
                                if trackedInput and bInput ~= trackedInput then return end
                                if bInput.UserInputType == Enum.UserInputType.MouseMovement or bInput.UserInputType == Enum.UserInputType.Touch then
                                    local d = Vector2.new(bInput.Position.X - dragStart.X, bInput.Position.Y - dragStart.Y)
                                    if d.Magnitude > 4 then moved = true end
                                    blob.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
                                end
                            end)

                            UserInputService.InputEnded:Connect(function(bInput)
                                if bInput.UserInputType == Enum.UserInputType.MouseButton1 or bInput.UserInputType == Enum.UserInputType.Touch then
                                    dragging = false
                                    trackedInput = nil
                                end
                            end)

                            blob.MouseButton1Click:Connect(function()
                                if moved then return end
                                Tween(blob, 0.15, {Size = UDim2.new(0, 20, 0, 20), TextTransparency = 1})
                                task.wait(0.18)
                                blob:Destroy()
                                parts.Shell.Visible = true
                                parts.Glow.Visible = true
                                parts.Glow2.Visible = true
                                local wNow = lastExpandedShellSize.X.Offset
                                local hNow = lastExpandedShellSize.Y.Offset
                                parts.Shell.Size = UDim2.new(0, 10, 0, 10)
                                parts.Glow.Size = UDim2.new(0, 10, 0, 10)
                                parts.Glow2.Size = UDim2.new(0, 10, 0, 10)
                                Tween(parts.Shell, 0.3, {Size = lastExpandedShellSize})
                                Tween(parts.Glow,  0.3, {Size = UDim2.new(0, wNow + 24, 0, hNow + 24)})
                                Tween(parts.Glow2, 0.3, {Size = UDim2.new(0, wNow + 10, 0, hNow + 10)})
                            end)
                        end
                    end)
                end
            end
        end
    end)

    local toggleConn2 = UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Keyboard then
            activeKeys[input.KeyCode] = nil
        end
    end)

    gui.Destroying:Connect(function()
        toggleConn1:Disconnect()
        toggleConn2:Disconnect()
    end)
    return w
end

-- ═════════════════════════════════════════════
-- FLAG / CONFIG
-- ═════════════════════════════════════════════
function Window:_storeFlag(flag,value) self._Flags[flag]=value end

function Window:_saveConfig()
    if not self._ConfigPath then return end
    local ok,encoded=pcall(function() return HttpService:JSONEncode(self._Flags) end)
    if ok and writefile then pcall(writefile,self._ConfigPath..".json",encoded) end
end

function Window:_loadConfig()
    if not self._ConfigPath then return end
    local path=self._ConfigPath..".json"
    if not isfile or not isfile(path) then return end
    local ok,decoded=pcall(function() return HttpService:JSONDecode(readfile(path)) end)
    if ok and type(decoded)=="table" then
        for k,v in pairs(decoded) do self._Flags[k]=v end
    end
end

function VenomX:LoadConfiguration() end
function VenomX:SaveConfiguration() end

-- ═════════════════════════════════════════════
-- EXPOSE GLOBALLY
-- ═════════════════════════════════════════════
_G.VenomX = VenomX

return VenomX
