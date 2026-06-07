--[[
    Steam UI Library
    A universal Roblox executor UI library
    
    Usage:
        local Steam = loadstring(game:HttpGet("YOUR_RAW_URL"))()
        
        local Window = Steam:CreateWindow({
            Title = "My Script",          -- overrides "Steam" branding
            AccentColor = Color3.fromRGB(99, 70, 214),
            Changelog = {
                { Version = "1.0", Date = "06/07/25", Changes = {
                    { Type = "add",    Text = "Added Killaura" },
                    { Type = "remove", Text = "Removed Fly (Patched)" },
                    { Type = "update", Text = "Optimised everything" },
                }}
            },
            ToggleKey = Enum.KeyCode.RightShift,
        })
        
        local Tab = Window:CreateTab("Combat", "rbxassetid://...")  -- icon optional
        
        Tab:AddToggle({
            Title = "Killaura",
            Default = false,
            Callback = function(state)
                print("Killaura:", state)
            end,
        })
        
        Tab:AddSlider({
            Title = "Walk Speed",
            Min = 16, Max = 200, Default = 16,
            Callback = function(val)
                game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = val
            end,
        })
        
        Tab:AddButton({
            Title = "Rejoin",
            Callback = function()
                game:GetService("TeleportService"):Teleport(game.PlaceId)
            end,
        })
        
        Tab:AddLabel("This is a label.")
        
        Tab:AddTextbox({
            Title = "Set Name",
            Placeholder = "Enter name...",
            Callback = function(text)
                print("Name set:", text)
            end,
        })
]]

-- ============================================================
--  SERVICES
-- ============================================================
local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local HttpService      = game:GetService("HttpService")
local CoreGui          = game:GetService("CoreGui")
local LocalPlayer      = Players.LocalPlayer

-- ============================================================
--  LIBRARY TABLE
-- ============================================================
local Steam = {}
Steam.__index = Steam

-- ============================================================
--  UTILITIES
-- ============================================================
local function Tween(obj, props, t, style, dir)
    style = style or Enum.EasingStyle.Quart
    dir   = dir   or Enum.EasingDirection.Out
    TweenService:Create(obj, TweenInfo.new(t or 0.2, style, dir), props):Play()
end

local function Lerp(a, b, t) return a + (b - a) * t end

local function MakeCorner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function MakePadding(parent, top, bottom, left, right)
    local p = Instance.new("UIPadding")
    p.PaddingTop    = UDim.new(0, top    or 8)
    p.PaddingBottom = UDim.new(0, bottom or 8)
    p.PaddingLeft   = UDim.new(0, left   or 8)
    p.PaddingRight  = UDim.new(0, right  or 8)
    p.Parent = parent
    return p
end

local function MakeStroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color        = color or Color3.fromRGB(255,255,255)
    s.Thickness    = thickness or 1
    s.Transparency = transparency or 0.85
    s.Parent = parent
    return s
end

local function NewFrame(props)
    local f = Instance.new("Frame")
    for k,v in pairs(props or {}) do f[k] = v end
    return f
end

local function NewLabel(props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Font = Enum.Font.GothamBold
    l.TextColor3 = Color3.fromRGB(255,255,255)
    for k,v in pairs(props or {}) do l[k] = v end
    return l
end

local function NewButton(props)
    local b = Instance.new("TextButton")
    b.Font = Enum.Font.GothamBold
    b.TextColor3 = Color3.fromRGB(255,255,255)
    b.AutoButtonColor = false
    for k,v in pairs(props or {}) do b[k] = v end
    return b
end

local function RippleEffect(button, accent)
    local circle = Instance.new("Frame")
    circle.BackgroundColor3 = accent
    circle.BackgroundTransparency = 0.7
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Size = UDim2.new(0, 0, 0, 0)
    MakeCorner(circle, 999)
    circle.ZIndex = button.ZIndex + 1
    circle.Parent = button

    local mp = UserInputService:GetMouseLocation()
    local rp = button.AbsolutePosition
    circle.Position = UDim2.new(0, mp.X - rp.X, 0, mp.Y - rp.Y)

    local size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.5
    Tween(circle, {Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1}, 0.45, Enum.EasingStyle.Quad)
    game:GetService("Debris"):AddItem(circle, 0.5)
end

-- ============================================================
--  THEME DEFAULTS
-- ============================================================
local DefaultTheme = {
    Background    = Color3.fromRGB(18, 18, 22),
    Sidebar       = Color3.fromRGB(13, 13, 17),
    Card          = Color3.fromRGB(26, 26, 32),
    CardHover     = Color3.fromRGB(32, 32, 40),
    Accent        = Color3.fromRGB(99, 70, 214),
    AccentDark    = Color3.fromRGB(70, 48, 160),
    Text          = Color3.fromRGB(240, 240, 245),
    SubText       = Color3.fromRGB(140, 140, 160),
    Success       = Color3.fromRGB(52, 199, 89),
    Danger        = Color3.fromRGB(255, 69, 58),
    Warning       = Color3.fromRGB(255, 159, 10),
    ToggleOff     = Color3.fromRGB(55, 55, 65),
    SliderTrack   = Color3.fromRGB(40, 40, 50),
}

-- ============================================================
--  ROBLOX API HELPERS
-- ============================================================
local function FetchJSON(url)
    local ok, res = pcall(function()
        return HttpService:JSONDecode(
            game:HttpGet(url, true)
        )
    end)
    return ok and res or nil
end

local function GetUserInfo()
    local uid = tostring(LocalPlayer.UserId)
    local data = FetchJSON("https://users.roblox.com/v1/users/" .. uid)
    local avatar = FetchJSON("https://thumbnails.roblox.com/v1/users/avatar-headshot?userIds=" .. uid .. "&size=48x48&format=Png&isCircular=true")
    local thumbUrl = avatar and avatar.data and avatar.data[1] and avatar.data[1].imageUrl or ""
    return {
        Name        = (data and data.name) or LocalPlayer.Name,
        DisplayName = (data and data.displayName) or LocalPlayer.DisplayName,
        AvatarUrl   = thumbUrl,
    }
end

local function GetGameInfo()
    local placeId = tostring(game.PlaceId)
    -- game universe
    local uni = FetchJSON("https://apis.roblox.com/universes/v1/places/" .. placeId .. "/universe")
    local universeId = uni and tostring(uni.universeId) or nil
    local gameName = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name or "Unknown Game"
    local thumbUrl = ""
    if universeId then
        local t = FetchJSON("https://thumbnails.roblox.com/v1/games/icons?universeIds=" .. universeId .. "&size=512x512&format=Png&isCircular=false")
        thumbUrl = t and t.data and t.data[1] and t.data[1].imageUrl or ""
    end
    return { Name = gameName, ThumbnailUrl = thumbUrl }
end

local function GetGreeting()
    local h = tonumber(os.date("%H"))
    if h < 12 then return "Good morning"
    elseif h < 18 then return "Good afternoon"
    else return "Good evening" end
end

-- ============================================================
--  BUILD GUI
-- ============================================================
function Steam:CreateWindow(cfg)
    cfg = cfg or {}
    local theme = DefaultTheme
    if cfg.AccentColor then
        theme = table.clone(DefaultTheme)
        theme.Accent     = cfg.AccentColor
        theme.AccentDark = Color3.fromRGB(
            math.clamp(cfg.AccentColor.R * 255 * 0.7, 0, 255),
            math.clamp(cfg.AccentColor.G * 255 * 0.7, 0, 255),
            math.clamp(cfg.AccentColor.B * 255 * 0.7, 0, 255)
        )
    end

    local Title      = cfg.Title or "Steam"
    local ToggleKey  = cfg.ToggleKey or Enum.KeyCode.RightShift
    local Changelog  = cfg.Changelog or {}

    -- ── Root ScreenGui ──────────────────────────────────────
    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name             = "SteamUI"
    ScreenGui.ResetOnSpawn     = false
    ScreenGui.ZIndexBehavior   = Enum.ZIndexBehavior.Sibling
    ScreenGui.DisplayOrder     = 999
    ScreenGui.IgnoreGuiInset   = true
    pcall(function() ScreenGui.Parent = CoreGui end)
    if not ScreenGui.Parent then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    -- ── Main Window ─────────────────────────────────────────
    local MainFrame = NewFrame({
        Name              = "MainFrame",
        AnchorPoint       = Vector2.new(0.5, 0.5),
        Position          = UDim2.new(0.5, 0, 0.5, 0),
        Size              = UDim2.new(0, 860, 0, 520),
        BackgroundColor3  = theme.Background,
        ClipsDescendants  = true,
        Parent            = ScreenGui,
    })
    MakeCorner(MainFrame, 12)
    MakeStroke(MainFrame, Color3.fromRGB(255,255,255), 1, 0.9)

    -- subtle drop shadow (fixed absolute size, NOT scale-relative to ScreenGui)
    local Shadow = NewFrame({
        Name             = "Shadow",
        AnchorPoint      = Vector2.new(0.5, 0.5),
        Position         = UDim2.new(0.5, 0, 0.5, 10),
        Size             = UDim2.new(0, 880, 0, 540),
        BackgroundColor3 = Color3.fromRGB(0,0,0),
        BackgroundTransparency = 0.65,
        ZIndex           = 0,
        Parent           = ScreenGui,
    })
    MakeCorner(Shadow, 18)

    -- ── Sidebar ─────────────────────────────────────────────
    local Sidebar = NewFrame({
        Name             = "Sidebar",
        Size             = UDim2.new(0, 180, 1, 0),
        BackgroundColor3 = theme.Sidebar,
    })
    Sidebar.Parent = MainFrame
    MakeCorner(Sidebar, 12)
    -- cover right-side corners
    local SidebarPatch = NewFrame({
        Size             = UDim2.new(0, 12, 1, 0),
        Position         = UDim2.new(1, -12, 0, 0),
        BackgroundColor3 = theme.Sidebar,
        BorderSizePixel  = 0,
    })
    SidebarPatch.Parent = Sidebar

    -- Logo / Title area
    local LogoArea = NewFrame({
        Size             = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = theme.Accent,
    })
    LogoArea.Parent = Sidebar
    MakeCorner(LogoArea, 12)
    -- patch bottom corners
    NewFrame({
        Size             = UDim2.new(1, 0, 0, 12),
        Position         = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = theme.Accent,
        BorderSizePixel  = 0,
        Parent           = LogoArea,
    })
    local LogoLabel = NewLabel({
        Size      = UDim2.new(1, -16, 1, 0),
        Position  = UDim2.new(0, 16, 0, 0),
        Text      = Title,
        TextSize  = 16,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font      = Enum.Font.GothamBold,
        Parent    = LogoArea,
    })

    -- Nav list
    local NavList = Instance.new("ScrollingFrame")
    NavList.Name                    = "NavList"
    NavList.Size                    = UDim2.new(1, 0, 1, -60)
    NavList.Position                = UDim2.new(0, 0, 0, 60)
    NavList.BackgroundTransparency  = 1
    NavList.ScrollBarThickness      = 0
    NavList.CanvasSize              = UDim2.new(0, 0, 0, 0)
    NavList.AutomaticCanvasSize     = Enum.AutomaticSize.Y
    NavList.Parent = Sidebar

    local NavLayout = Instance.new("UIListLayout")
    NavLayout.SortOrder     = Enum.SortOrder.LayoutOrder
    NavLayout.Padding       = UDim.new(0, 2)
    NavLayout.Parent = NavList
    MakePadding(NavList, 8, 8, 8, 8)

    -- ── Content area ────────────────────────────────────────
    local ContentArea = NewFrame({
        Name             = "ContentArea",
        Position         = UDim2.new(0, 180, 0, 0),
        Size             = UDim2.new(1, -180, 1, 0),
        BackgroundTransparency = 1,
    })
    ContentArea.Parent = MainFrame

    -- ── Page container ──────────────────────────────────────
    local PageContainer = NewFrame({
        Name             = "PageContainer",
        Size             = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
    })
    PageContainer.Parent = ContentArea

    -- ── Drag logic ──────────────────────────────────────────
    do
        local dragging, dragStart, startPos
        MainFrame.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging  = true
                dragStart = inp.Position
                startPos  = MainFrame.Position
            end
        end)
        MainFrame.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        UserInputService.InputChanged:Connect(function(inp)
            if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = inp.Position - dragStart
                MainFrame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
                Shadow.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y + 10
                )
            end
        end)
    end

    -- ── Toggle key ──────────────────────────────────────────
    local visible = true
    UserInputService.InputBegan:Connect(function(inp, gpe)
        if not gpe and inp.KeyCode == ToggleKey then
            visible = not visible
            if visible then
                MainFrame.Visible = true
                Shadow.Visible    = true
                Tween(MainFrame, {BackgroundTransparency = 0}, 0.25)
            else
                Tween(MainFrame, {BackgroundTransparency = 1}, 0.2)
                task.delay(0.22, function()
                    MainFrame.Visible = false
                    Shadow.Visible    = false
                end)
            end
        end
    end)

    -- ============================================================
    --  WINDOW OBJECT
    -- ============================================================
    local Window = {}
    Window._theme        = theme
    Window._navList      = NavList
    Window._pageContainer= PageContainer
    Window._activeTab    = nil
    Window._tabs         = {}
    Window._navButtons   = {}

    -- ── Section label helper ─────────────────────────────────
    local function NavSection(text)
        local lbl = NewLabel({
            Size     = UDim2.new(1, 0, 0, 20),
            Text     = text,
            TextSize = 10,
            TextColor3 = theme.SubText,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font     = Enum.Font.GothamBold,
            LayoutOrder = #NavList:GetChildren(),
        })
        MakePadding(lbl, 0, 0, 4, 0)
        lbl.Parent = NavList
        return lbl
    end

    -- ── Nav button factory ───────────────────────────────────
    local function MakeNavButton(label, icon, order)
        local btn = NewButton({
            Size             = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = Color3.fromRGB(0,0,0),
            BackgroundTransparency = 1,
            Text             = "",
            LayoutOrder      = order,
        })
        MakeCorner(btn, 7)
        btn.Parent = NavList

        -- accent indicator bar
        local Bar = NewFrame({
            Size             = UDim2.new(0, 3, 0.6, 0),
            AnchorPoint      = Vector2.new(0, 0.5),
            Position         = UDim2.new(0, 0, 0.5, 0),
            BackgroundColor3 = theme.Accent,
            BackgroundTransparency = 1,
        })
        MakeCorner(Bar, 3)
        Bar.Parent = btn

        -- icon
        local IconLbl = NewLabel({
            Size      = UDim2.new(0, 20, 1, 0),
            Position  = UDim2.new(0, 10, 0, 0),
            Text      = icon or "",
            TextSize  = 14,
            Font      = Enum.Font.Gotham,
        })
        IconLbl.Parent = btn

        local TextLbl = NewLabel({
            Size           = UDim2.new(1, -36, 1, 0),
            Position       = UDim2.new(0, 34, 0, 0),
            Text           = label,
            TextSize       = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font           = Enum.Font.Gotham,
            TextColor3     = theme.SubText,
        })
        TextLbl.Parent = btn

        btn.MouseEnter:Connect(function()
            if Window._activeTab ~= btn then
                Tween(btn, {BackgroundTransparency = 0.85}, 0.15)
                btn.BackgroundColor3 = theme.Card
            end
        end)
        btn.MouseLeave:Connect(function()
            if Window._activeTab ~= btn then
                Tween(btn, {BackgroundTransparency = 1}, 0.15)
            end
        end)

        function btn:SetActive(state)
            if state then
                Tween(btn, {BackgroundColor3 = theme.Accent, BackgroundTransparency = 0.85}, 0.2)
                Tween(Bar, {BackgroundTransparency = 0}, 0.2)
                Tween(TextLbl, {TextColor3 = theme.Text}, 0.2)
                TextLbl.Font = Enum.Font.GothamBold
            else
                Tween(btn, {BackgroundTransparency = 1}, 0.2)
                Tween(Bar, {BackgroundTransparency = 1}, 0.2)
                Tween(TextLbl, {TextColor3 = theme.SubText}, 0.2)
                TextLbl.Font = Enum.Font.Gotham
            end
        end

        return btn
    end

    -- ============================================================
    --  DASHBOARD PAGE  (built-in, always first)
    -- ============================================================
    do
        local DashPage = NewFrame({
            Name = "DashPage",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
        })
        DashPage.Parent = PageContainer

        -- Top stat bar
        local StatBar = NewFrame({
            Size             = UDim2.new(1, 0, 0, 64),
            BackgroundColor3 = theme.Card,
        })
        MakeCorner(StatBar, 0)
        StatBar.Parent = DashPage
        MakePadding(StatBar, 0, 0, 16, 16)

        local StatLayout = Instance.new("UIListLayout")
        StatLayout.FillDirection = Enum.FillDirection.Horizontal
        StatLayout.VerticalAlignment = Enum.VerticalAlignment.Center
        StatLayout.Padding = UDim.new(0, 24)
        StatLayout.Parent = StatBar

        local function StatItem(icon, title, value)
            local container = NewFrame({
                Size = UDim2.new(0, 150, 1, 0),
                BackgroundTransparency = 1,
            })
            container.Parent = StatBar
            local il = Instance.new("UIListLayout")
            il.FillDirection = Enum.FillDirection.Horizontal
            il.VerticalAlignment = Enum.VerticalAlignment.Center
            il.Padding = UDim.new(0, 8)
            il.Parent = container

            -- avatar holder / icon
            local iconBox = NewFrame({
                Size             = UDim2.new(0, 36, 0, 36),
                BackgroundColor3 = theme.Sidebar,
            })
            MakeCorner(iconBox, 999)
            iconBox.Parent = container

            local iconLbl = NewLabel({
                Size      = UDim2.new(1, 0, 1, 0),
                Text      = icon,
                TextSize  = 18,
            })
            iconLbl.Parent = iconBox

            local textStack = NewFrame({
                Size = UDim2.new(1, -44, 1, 0),
                BackgroundTransparency = 1,
            })
            textStack.Parent = container
            local sl = Instance.new("UIListLayout")
            sl.SortOrder = Enum.SortOrder.LayoutOrder
            sl.Parent = textStack

            local titleLbl = NewLabel({
                Size      = UDim2.new(1, 0, 0, 16),
                Text      = title,
                TextSize  = 11,
                TextColor3 = theme.SubText,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 1,
            })
            titleLbl.Parent = textStack

            local valueLbl = NewLabel({
                Size      = UDim2.new(1, 0, 0, 20),
                Text      = value,
                TextSize  = 14,
                TextXAlignment = Enum.TextXAlignment.Left,
                LayoutOrder = 2,
            })
            valueLbl.Parent = textStack

            return iconBox, valueLbl
        end

        -- Avatar stat (special — shows image)
        local avatarBox, userValueLbl = StatItem("?", "Username", "Loading...")
        -- load avatar image
        task.spawn(function()
            local info = pcall(GetUserInfo) and GetUserInfo() or { Name = LocalPlayer.Name, AvatarUrl = "" }
            -- try to set avatar
            if info.AvatarUrl ~= "" then
                local img = Instance.new("ImageLabel")
                img.Size = UDim2.new(1, 0, 1, 0)
                img.Image = info.AvatarUrl
                img.BackgroundTransparency = 1
                MakeCorner(img, 999)
                img.Parent = avatarBox
                -- remove old text
                for _, c in pairs(avatarBox:GetChildren()) do
                    if c:IsA("TextLabel") then c:Destroy() end
                end
            end
            userValueLbl.Text = info.Name
        end)

        StatItem("👥", "Total Users", "Steam")
        StatItem("🚀", "Library", "Universal")

        -- Banner / game card
        local BannerFrame = NewFrame({
            Name             = "BannerFrame",
            Position         = UDim2.new(0, 12, 0, 72),
            Size             = UDim2.new(1, -24, 0, 180),
            BackgroundColor3 = Color3.fromRGB(28, 20, 50), -- purple-tinted fallback
        })
        MakeCorner(BannerFrame, 10)
        BannerFrame.Parent = DashPage

        local BannerImg = Instance.new("ImageLabel")
        BannerImg.Size = UDim2.new(1, 0, 1, 0)
        BannerImg.BackgroundTransparency = 1
        BannerImg.Image = ""
        BannerImg.ScaleType = Enum.ScaleType.Crop
        MakeCorner(BannerImg, 10)
        BannerImg.Parent = BannerFrame

        -- gradient overlay at bottom
        local Gradient = Instance.new("UIGradient")
        Gradient.Rotation = 90
        Gradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(0,0,0)),
            ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0,0,0)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(0,0,0)),
        })
        Gradient.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.45, 0.2),
            NumberSequenceKeypoint.new(1, 0),
        })
        local GradFrame = NewFrame({
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.fromRGB(0,0,0),
        })
        MakeCorner(GradFrame, 10)
        Gradient.Parent = GradFrame
        GradFrame.Parent = BannerFrame

        local GreetLbl = NewLabel({
            Position       = UDim2.new(0, 14, 1, -50),
            Size           = UDim2.new(1, -14, 0, 20),
            Text           = GetGreeting() .. ", ...",
            TextSize       = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3     = theme.SubText,
            Font           = Enum.Font.Gotham,
            ZIndex         = 5,
        })
        GreetLbl.Parent = BannerFrame

        local GameLbl = NewLabel({
            Position       = UDim2.new(0, 14, 1, -32),
            Size           = UDim2.new(1, -14, 0, 24),
            Text           = "You are currently playing...",
            TextSize       = 16,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex         = 5,
        })
        GameLbl.Parent = BannerFrame

        task.spawn(function()
            local uInfo = pcall(GetUserInfo) and GetUserInfo() or { Name = LocalPlayer.Name }
            GreetLbl.Text = GetGreeting() .. ", " .. uInfo.Name
            local gInfo = pcall(GetGameInfo) and GetGameInfo() or { Name = game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name, ThumbnailUrl = "" }
            GameLbl.Text = "You are currently playing " .. gInfo.Name
            if gInfo.ThumbnailUrl ~= "" then
                BannerImg.Image = gInfo.ThumbnailUrl
            end
        end)

        -- Changelog
        local ChangelogScroll = Instance.new("ScrollingFrame")
        ChangelogScroll.Name = "ChangelogScroll"
        ChangelogScroll.Position = UDim2.new(0, 12, 0, 264)
        ChangelogScroll.Size = UDim2.new(1, -24, 1, -272)
        ChangelogScroll.BackgroundTransparency = 1
        ChangelogScroll.ScrollBarThickness = 2
        ChangelogScroll.ScrollBarImageColor3 = theme.Accent
        ChangelogScroll.CanvasSize = UDim2.new(0,0,0,0)
        ChangelogScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        ChangelogScroll.Parent = DashPage

        local CL = Instance.new("UIListLayout")
        CL.SortOrder = Enum.SortOrder.LayoutOrder
        CL.Padding = UDim.new(0, 4)
        CL.Parent = ChangelogScroll

        local typeColor = {
            add    = theme.Success,
            remove = theme.Danger,
            update = theme.Accent,
        }
        local typeIcon = { add = "+", remove = "−", update = "✎" }

        for i, entry in ipairs(Changelog) do
            -- version header
            local vHeader = NewLabel({
                Size      = UDim2.new(1, 0, 0, 22),
                Text      = entry.Version .. "  " .. entry.Date,
                TextSize  = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = theme.SubText,
                Font      = Enum.Font.GothamBold,
                LayoutOrder = i * 100,
            })
            vHeader.Parent = ChangelogScroll

            for j, change in ipairs(entry.Changes or {}) do
                local changeType = (change.Type or "update"):lower()
                local row = NewFrame({
                    Size             = UDim2.new(1, 0, 0, 34),
                    BackgroundColor3 = theme.Card,
                    LayoutOrder      = i * 100 + j,
                })
                MakeCorner(row, 6)
                row.Parent = ChangelogScroll

                -- colored left bar
                local cBar = NewFrame({
                    Size             = UDim2.new(0, 3, 0.7, 0),
                    AnchorPoint      = Vector2.new(0, 0.5),
                    Position         = UDim2.new(0, 0, 0.5, 0),
                    BackgroundColor3 = typeColor[changeType] or theme.Accent,
                })
                MakeCorner(cBar, 3)
                cBar.Parent = row

                local iconL = NewLabel({
                    Size      = UDim2.new(0, 28, 1, 0),
                    Position  = UDim2.new(0, 10, 0, 0),
                    Text      = typeIcon[changeType] or "•",
                    TextSize  = 14,
                    TextColor3 = typeColor[changeType] or theme.Accent,
                })
                iconL.Parent = row

                local textL = NewLabel({
                    Size      = UDim2.new(1, -44, 1, 0),
                    Position  = UDim2.new(0, 38, 0, 0),
                    Text      = change.Text or "",
                    TextSize  = 13,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font      = Enum.Font.Gotham,
                })
                textL.Parent = row
            end
        end

        -- store dashboard reference
        local DashNavBtn = MakeNavButton("Dashboard", "⊞", 0)
        DashNavBtn:SetActive(true)
        Window._activeNavBtn = DashNavBtn
        Window._dashPage     = DashPage

        DashNavBtn.MouseButton1Click:Connect(function()
            RippleEffect(DashNavBtn, theme.Accent)
            if Window._activePage then
                Tween(Window._activePage, {BackgroundTransparency = 1}, 0.18)
                Window._activePage.Visible = false
            end
            DashPage.Visible = true
            DashPage.BackgroundTransparency = 1
            Tween(DashPage, {BackgroundTransparency = 0}, 0.0)
            Window._activePage = DashPage
            if Window._activeNavBtn then Window._activeNavBtn:SetActive(false) end
            DashNavBtn:SetActive(true)
            Window._activeNavBtn = DashNavBtn
        end)
        Window._activePage   = DashPage
    end

    -- ============================================================
    --  CreateTab
    -- ============================================================
    function Window:CreateTab(name, icon)
        local order = 100 + #self._tabs * 10

        -- Page frame
        local Page = NewFrame({
            Name    = name .. "Page",
            Size    = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false,
        })
        Page.Parent = PageContainer

        local Scroll = Instance.new("ScrollingFrame")
        Scroll.Size = UDim2.new(1, -24, 1, -16)
        Scroll.Position = UDim2.new(0, 12, 0, 8)
        Scroll.BackgroundTransparency = 1
        Scroll.ScrollBarThickness = 2
        Scroll.ScrollBarImageColor3 = theme.Accent
        Scroll.CanvasSize = UDim2.new(0,0,0,0)
        Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        Scroll.Parent = Page

        local Layout = Instance.new("UIListLayout")
        Layout.SortOrder = Enum.SortOrder.LayoutOrder
        Layout.Padding = UDim.new(0, 6)
        Layout.Parent = Scroll

        -- Nav button
        local NavBtn = MakeNavButton(name, icon or "◈", order)

        NavBtn.MouseButton1Click:Connect(function()
            RippleEffect(NavBtn, theme.Accent)
            if self._activePage then
                self._activePage.Visible = false
            end
            Page.Visible = true
            if self._activeNavBtn then self._activeNavBtn:SetActive(false) end
            NavBtn:SetActive(true)
            self._activeNavBtn = NavBtn
            self._activePage   = Page
        end)

        table.insert(self._tabs, { Page = Page, Scroll = Scroll })

        -- ── TAB OBJECT ───────────────────────────────────────
        local Tab = {}
        local elemOrder = 0

        local function NextOrder()
            elemOrder = elemOrder + 1
            return elemOrder
        end

        -- ── Element card base ─────────────────────────────────
        local function Card(height)
            local f = NewFrame({
                Size             = UDim2.new(1, 0, 0, height or 44),
                BackgroundColor3 = theme.Card,
                LayoutOrder      = NextOrder(),
            })
            MakeCorner(f, 8)
            MakeStroke(f, Color3.fromRGB(255,255,255), 1, 0.95)
            f.Parent = Scroll
            return f
        end

        -- ── TOGGLE ────────────────────────────────────────────
        function Tab:AddToggle(opts)
            opts = opts or {}
            local state = opts.Default or false
            local card = Card(44)

            local titleLbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 0),
                Size      = UDim2.new(1, -80, 1, 0),
                Text      = opts.Title or "Toggle",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.Gotham,
            })
            titleLbl.Parent = card

            -- Track
            local track = NewFrame({
                AnchorPoint      = Vector2.new(1, 0.5),
                Position         = UDim2.new(1, -14, 0.5, 0),
                Size             = UDim2.new(0, 44, 0, 24),
                BackgroundColor3 = state and theme.Accent or theme.ToggleOff,
            })
            MakeCorner(track, 999)
            track.Parent = card

            local knob = NewFrame({
                AnchorPoint      = Vector2.new(0, 0.5),
                Position         = UDim2.new(0, state and 22 or 2, 0.5, 0),
                Size             = UDim2.new(0, 20, 0, 20),
                BackgroundColor3 = Color3.fromRGB(255,255,255),
            })
            MakeCorner(knob, 999)
            knob.Parent = track

            local toggle = NewButton({
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                Text = "",
                Parent = card,
            })

            local function SetState(s)
                state = s
                Tween(track, {BackgroundColor3 = s and theme.Accent or theme.ToggleOff}, 0.2)
                Tween(knob, {Position = UDim2.new(0, s and 22 or 2, 0.5, 0)}, 0.2, Enum.EasingStyle.Back)
                if opts.Callback then task.spawn(opts.Callback, s) end
            end

            toggle.MouseButton1Click:Connect(function()
                SetState(not state)
            end)

            card.MouseEnter:Connect(function() Tween(card, {BackgroundColor3 = theme.CardHover}, 0.15) end)
            card.MouseLeave:Connect(function() Tween(card, {BackgroundColor3 = theme.Card}, 0.15) end)

            -- return controller
            local ctrl = {}
            function ctrl:Set(s) SetState(s) end
            function ctrl:Get() return state end
            return ctrl
        end

        -- ── BUTTON ────────────────────────────────────────────
        function Tab:AddButton(opts)
            opts = opts or {}
            local card = Card(44)

            local titleLbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 0),
                Size      = UDim2.new(1, -80, 1, 0),
                Text      = opts.Title or "Button",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.Gotham,
            })
            titleLbl.Parent = card

            local btn = NewButton({
                AnchorPoint      = Vector2.new(1, 0.5),
                Position         = UDim2.new(1, -14, 0.5, 0),
                Size             = UDim2.new(0, 80, 0, 28),
                BackgroundColor3 = theme.Accent,
                Text             = opts.ButtonText or "Execute",
                TextSize         = 12,
            })
            MakeCorner(btn, 6)
            btn.Parent = card

            btn.MouseButton1Click:Connect(function()
                RippleEffect(btn, Color3.fromRGB(255,255,255))
                Tween(btn, {BackgroundColor3 = theme.AccentDark}, 0.1)
                task.delay(0.15, function() Tween(btn, {BackgroundColor3 = theme.Accent}, 0.15) end)
                if opts.Callback then task.spawn(opts.Callback) end
            end)

            card.MouseEnter:Connect(function() Tween(card, {BackgroundColor3 = theme.CardHover}, 0.15) end)
            card.MouseLeave:Connect(function() Tween(card, {BackgroundColor3 = theme.Card}, 0.15) end)
        end

        -- ── SLIDER ────────────────────────────────────────────
        function Tab:AddSlider(opts)
            opts = opts or {}
            local min     = opts.Min     or 0
            local max     = opts.Max     or 100
            local value   = opts.Default or min
            local card    = Card(56)

            local titleLbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 6),
                Size      = UDim2.new(1, -80, 0, 18),
                Text      = opts.Title or "Slider",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.Gotham,
            })
            titleLbl.Parent = card

            local valLbl = NewLabel({
                AnchorPoint    = Vector2.new(1, 0),
                Position       = UDim2.new(1, -14, 0, 6),
                Size           = UDim2.new(0, 60, 0, 18),
                Text           = tostring(value),
                TextSize       = 12,
                TextXAlignment = Enum.TextXAlignment.Right,
                TextColor3     = theme.SubText,
                Font           = Enum.Font.Gotham,
            })
            valLbl.Parent = card

            local trackBg = NewFrame({
                Position         = UDim2.new(0, 14, 1, -16),
                Size             = UDim2.new(1, -28, 0, 6),
                BackgroundColor3 = theme.SliderTrack,
            })
            MakeCorner(trackBg, 999)
            trackBg.Parent = card

            local trackFill = NewFrame({
                Size             = UDim2.new((value - min) / (max - min), 0, 1, 0),
                BackgroundColor3 = theme.Accent,
            })
            MakeCorner(trackFill, 999)
            trackFill.Parent = trackBg

            local knob = NewFrame({
                AnchorPoint      = Vector2.new(0.5, 0.5),
                Position         = UDim2.new((value - min) / (max - min), 0, 0.5, 0),
                Size             = UDim2.new(0, 14, 0, 14),
                BackgroundColor3 = Color3.fromRGB(255,255,255),
                ZIndex           = 3,
            })
            MakeCorner(knob, 999)
            knob.Parent = trackBg

            local dragging = false
            local function UpdateSlider(inputX)
                local rel = math.clamp((inputX - trackBg.AbsolutePosition.X) / trackBg.AbsoluteSize.X, 0, 1)
                local newVal
                if opts.Integer then
                    newVal = math.round(Lerp(min, max, rel))
                else
                    newVal = math.floor(Lerp(min, max, rel) * 100 + 0.5) / 100
                end
                value = newVal
                valLbl.Text = tostring(newVal)
                Tween(trackFill, {Size = UDim2.new(rel, 0, 1, 0)}, 0.05)
                Tween(knob, {Position = UDim2.new(rel, 0, 0.5, 0)}, 0.05)
                if opts.Callback then task.spawn(opts.Callback, newVal) end
            end

            trackBg.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    dragging = true
                    UpdateSlider(inp.Position.X)
                end
            end)
            UserInputService.InputChanged:Connect(function(inp)
                if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
                    UpdateSlider(inp.Position.X)
                end
            end)
            UserInputService.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
            end)

            card.MouseEnter:Connect(function() Tween(card, {BackgroundColor3 = theme.CardHover}, 0.15) end)
            card.MouseLeave:Connect(function() Tween(card, {BackgroundColor3 = theme.Card}, 0.15) end)

            local ctrl = {}
            function ctrl:Set(v)
                value = math.clamp(v, min, max)
                local rel = (value - min) / (max - min)
                valLbl.Text = tostring(value)
                Tween(trackFill, {Size = UDim2.new(rel, 0, 1, 0)}, 0.1)
                Tween(knob, {Position = UDim2.new(rel, 0, 0.5, 0)}, 0.1)
            end
            function ctrl:Get() return value end
            return ctrl
        end

        -- ── LABEL ─────────────────────────────────────────────
        function Tab:AddLabel(text)
            local card = Card(36)
            local lbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 0),
                Size      = UDim2.new(1, -28, 1, 0),
                Text      = text or "",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = theme.SubText,
                Font      = Enum.Font.Gotham,
            })
            lbl.Parent = card
            local ctrl = {}
            function ctrl:Set(t) lbl.Text = t end
            return ctrl
        end

        -- ── SECTION HEADER ────────────────────────────────────
        function Tab:AddSection(text)
            local f = NewFrame({
                Size             = UDim2.new(1, 0, 0, 26),
                BackgroundTransparency = 1,
                LayoutOrder      = NextOrder(),
            })
            f.Parent = Scroll
            local lbl = NewLabel({
                Position  = UDim2.new(0, 0, 0, 0),
                Size      = UDim2.new(1, 0, 1, 0),
                Text      = text or "",
                TextSize  = 11,
                TextColor3 = theme.SubText,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.GothamBold,
            })
            lbl.Parent = f
            -- divider
            local div = NewFrame({
                AnchorPoint      = Vector2.new(0, 1),
                Position         = UDim2.new(0, 0, 1, 0),
                Size             = UDim2.new(1, 0, 0, 1),
                BackgroundColor3 = theme.SubText,
                BackgroundTransparency = 0.8,
            })
            div.Parent = f
        end

        -- ── TEXTBOX ───────────────────────────────────────────
        function Tab:AddTextbox(opts)
            opts = opts or {}
            local card = Card(44)

            local titleLbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 0),
                Size      = UDim2.new(0.4, 0, 1, 0),
                Text      = opts.Title or "Input",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.Gotham,
            })
            titleLbl.Parent = card

            local inputBg = NewFrame({
                AnchorPoint      = Vector2.new(1, 0.5),
                Position         = UDim2.new(1, -14, 0.5, 0),
                Size             = UDim2.new(0.5, 0, 0, 28),
                BackgroundColor3 = theme.Sidebar,
            })
            MakeCorner(inputBg, 6)
            MakeStroke(inputBg, theme.Accent, 1, 0.7)
            inputBg.Parent = card

            local box = Instance.new("TextBox")
            box.Size = UDim2.new(1, -16, 1, 0)
            box.Position = UDim2.new(0, 8, 0, 0)
            box.BackgroundTransparency = 1
            box.TextColor3 = theme.Text
            box.PlaceholderColor3 = theme.SubText
            box.PlaceholderText = opts.Placeholder or "..."
            box.Text = opts.Default or ""
            box.TextSize = 12
            box.Font = Enum.Font.Gotham
            box.ClearTextOnFocus = opts.ClearOnFocus ~= false
            box.Parent = inputBg

            box.FocusLost:Connect(function(enter)
                if enter or opts.OnChange then
                    if opts.Callback then task.spawn(opts.Callback, box.Text) end
                end
                Tween(inputBg, {BackgroundColor3 = theme.Sidebar}, 0.15)
            end)
            box.Focused:Connect(function()
                Tween(inputBg, {BackgroundColor3 = theme.Card}, 0.15)
            end)

            card.MouseEnter:Connect(function() Tween(card, {BackgroundColor3 = theme.CardHover}, 0.15) end)
            card.MouseLeave:Connect(function() Tween(card, {BackgroundColor3 = theme.Card}, 0.15) end)

            local ctrl = {}
            function ctrl:Set(t) box.Text = t end
            function ctrl:Get() return box.Text end
            return ctrl
        end

        -- ── DROPDOWN ──────────────────────────────────────────
        function Tab:AddDropdown(opts)
            opts = opts or {}
            local options = opts.Options or {}
            local selected = opts.Default or (options[1] or "Select...")
            local open = false
            local baseCard = Card(44)
            baseCard.ClipsDescendants = false
            baseCard.ZIndex = 5

            local titleLbl = NewLabel({
                Position  = UDim2.new(0, 14, 0, 0),
                Size      = UDim2.new(0.5, 0, 1, 0),
                Text      = opts.Title or "Dropdown",
                TextSize  = 13,
                TextXAlignment = Enum.TextXAlignment.Left,
                Font      = Enum.Font.Gotham,
                ZIndex    = 5,
            })
            titleLbl.Parent = baseCard

            local selectBtn = NewButton({
                AnchorPoint      = Vector2.new(1, 0.5),
                Position         = UDim2.new(1, -14, 0.5, 0),
                Size             = UDim2.new(0.45, 0, 0, 28),
                BackgroundColor3 = theme.Sidebar,
                Text             = selected,
                TextSize         = 12,
                ZIndex           = 5,
            })
            MakeCorner(selectBtn, 6)
            MakeStroke(selectBtn, theme.Accent, 1, 0.7)
            selectBtn.Parent = baseCard

            -- dropdown list
            local dropList = NewFrame({
                Position         = UDim2.new(UDim.new(0.55, -14), UDim.new(1, 4)),
                Size             = UDim2.new(0.45, 0, 0, 0),
                BackgroundColor3 = theme.Sidebar,
                Visible          = false,
                ZIndex           = 10,
                ClipsDescendants = true,
            })
            MakeCorner(dropList, 6)
            MakeStroke(dropList, theme.Accent, 1, 0.7)
            dropList.Parent = baseCard

            local dLayout = Instance.new("UIListLayout")
            dLayout.SortOrder = Enum.SortOrder.LayoutOrder
            dLayout.Parent = dropList

            local function Rebuild()
                for _, c in pairs(dropList:GetChildren()) do
                    if c:IsA("TextButton") then c:Destroy() end
                end
                for i, opt in ipairs(options) do
                    local item = NewButton({
                        Size             = UDim2.new(1, 0, 0, 30),
                        BackgroundColor3 = opt == selected and theme.Accent or theme.Sidebar,
                        BackgroundTransparency = opt == selected and 0.7 or 1,
                        Text             = opt,
                        TextSize         = 12,
                        ZIndex           = 11,
                        LayoutOrder      = i,
                    })
                    item.MouseButton1Click:Connect(function()
                        selected = opt
                        selectBtn.Text = opt
                        if opts.Callback then task.spawn(opts.Callback, opt) end
                        open = false
                        Tween(dropList, {Size = UDim2.new(0.45, 0, 0, 0)}, 0.18)
                        task.delay(0.2, function() dropList.Visible = false end)
                        Rebuild()
                    end)
                    item.MouseEnter:Connect(function() Tween(item, {BackgroundColor3 = theme.Card, BackgroundTransparency = 0}, 0.1) end)
                    item.MouseLeave:Connect(function()
                        Tween(item, {BackgroundColor3 = opt == selected and theme.Accent or theme.Sidebar, BackgroundTransparency = opt == selected and 0.7 or 1}, 0.1)
                    end)
                    item.Parent = dropList
                end
            end
            Rebuild()

            selectBtn.MouseButton1Click:Connect(function()
                open = not open
                if open then
                    dropList.Visible = true
                    local targetH = math.min(#options * 30, 120)
                    Tween(dropList, {Size = UDim2.new(0.45, 0, 0, targetH)}, 0.2, Enum.EasingStyle.Back)
                else
                    Tween(dropList, {Size = UDim2.new(0.45, 0, 0, 0)}, 0.18)
                    task.delay(0.2, function() dropList.Visible = false end)
                end
            end)

            baseCard.MouseEnter:Connect(function() Tween(baseCard, {BackgroundColor3 = theme.CardHover}, 0.15) end)
            baseCard.MouseLeave:Connect(function() Tween(baseCard, {BackgroundColor3 = theme.Card}, 0.15) end)

            local ctrl = {}
            function ctrl:Set(v) selected = v; selectBtn.Text = v; Rebuild() end
            function ctrl:Get() return selected end
            function ctrl:SetOptions(o) options = o; Rebuild() end
            return ctrl
        end

        return Tab
    end

    -- ============================================================
    --  SetTheme  (runtime customization)
    -- ============================================================
    function Window:SetAccent(color)
        theme.Accent = color
        LogoArea.BackgroundColor3 = color
        -- nav active bar updates automatically on next click
    end

    function Window:SetTitle(text)
        LogoLabel.Text = text
    end

    return Window
end

return Steam
