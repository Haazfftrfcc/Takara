-- Library.lua
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local Library = {
    Flags = {},
    Options = {},
    Theme = {
        Background = Color3.fromRGB(16, 16, 18),      -- Obsidian 다크 배경
        MainColor = Color3.fromRGB(24, 24, 27),       -- 그룹박스/컨테이너 배경
        AccentColor = Color3.fromRGB(124, 92, 255),    -- Obsidian 퍼플 포인트
        OutlineColor = Color3.fromRGB(48, 48, 54),    -- 리노리아풍 회색 내부선
        BlackBorder = Color3.fromRGB(0, 0, 0),        -- 리노리아풍 검정 외부선
        FontColor = Color3.fromRGB(240, 240, 245),
        SubFontColor = Color3.fromRGB(160, 160, 170),
    },
    ThemeObjects = {},
    Font = Enum.Font.GothamMedium,
    BoldFont = Enum.Font.GothamBold,
    Toggled = true,
    Tabs = {},
    SettingTab = nil,
}

-- 보호된 GUI 부모 찾기
local function GetGuiParent()
    local success, result = pcall(function()
        return gethui and gethui() or CoreGui
    end)
    return success and result or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

-- 리노리아 스타일 이중 테두리(검정 외부선 + 회색 내부선) 적용 유틸리티
local function ApplyLinoriaBorder(frame, bgThemeKey, outlineThemeKey)
    frame.BorderSizePixel = 0
    local innerStroke = Instance.new("UIStroke")
    innerStroke.Name = "InnerGrayStroke"
    innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    innerStroke.Color = Library.Theme[outlineThemeKey or "OutlineColor"]
    innerStroke.Thickness = 1
    innerStroke.Parent = frame

    local outerFrame = Instance.new("Frame")
    outerFrame.Name = "OuterBlackBorder"
    outerFrame.BackgroundTransparency = 1
    outerFrame.Size = UDim2.new(1, 2, 1, 2)
    outerFrame.Position = UDim2.new(0, -1, 0, -1)
    outerFrame.ZIndex = frame.ZIndex + 1
    outerFrame.Parent = frame

    local outerStroke = Instance.new("UIStroke")
    outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    outerStroke.Color = Library.Theme.BlackBorder
    outerStroke.Thickness = 1
    outerStroke.Parent = outerFrame

    table.insert(Library.ThemeObjects, { Object = frame, Property = "BackgroundColor3", Key = bgThemeKey or "MainColor" })
    table.insert(Library.ThemeObjects, { Object = innerStroke, Property = "Color", Key = outlineThemeKey or "OutlineColor" })
    return innerStroke
end

-- 드래그 기능 부여
local function MakeDraggable(dragHandle, targetFrame)
    local dragging, dragInput, dragStart, startPos
    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- 실시간 테마 업데이트 함수
function Library:UpdateColors()
    for _, item in ipairs(self.ThemeObjects) do
        if item.Object and item.Object.Parent then
            local targetColor = self.Theme[item.Key]
            if targetColor then
                item.Object[item.Property] = targetColor
            end
        end
    end
end

function Library:CreateWindow(Config)
    Config = Config or {}
    local TitleText = Config.Title or "Obsidian x Linoria"
    local WindowSize = UDim2.new(0, 350, 0, 350) -- 무조건 350x350 고정

    local ScreenGui = Instance.new("ScreenGui")
    ScreenGui.Name = "ObsidianLinoriaUI_" .. HttpService:GenerateGUID(false):sub(1, 6)
    ScreenGui.ResetOnSpawn = false
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    ScreenGui.Parent = GetGuiParent()
    Library.ScreenGui = ScreenGui

    -- ==========================================
    -- 1. 개 간지나는 모바일 토글 버튼 (테마 연동)
    -- ==========================================
    local ToggleBtn = Instance.new("TextButton")
    ToggleBtn.Name = "FloatingToggle"
    ToggleBtn.Size = UDim2.new(0, 44, 0, 44)
    ToggleBtn.Position = UDim2.new(0, 18, 0.5, -22)
    ToggleBtn.BackgroundColor3 = Library.Theme.Background
    ToggleBtn.Text = ""
    ToggleBtn.AutoButtonColor = false
    ToggleBtn.Parent = ScreenGui

    local ToggleCorner = Instance.new("UICorner")
    ToggleCorner.CornerRadius = UDim.new(0, 10)
    ToggleCorner.Parent = ToggleBtn

    -- 이중 테두리 효과 (외부 검정 + 내부 테마 강조색)
    local OuterBtnStroke = Instance.new("UIStroke")
    OuterBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    OuterBtnStroke.Color = Color3.fromRGB(0, 0, 0)
    OuterBtnStroke.Thickness = 2.5
    OuterBtnStroke.Parent = ToggleBtn

    local InnerBtnStroke = Instance.new("UIStroke")
    InnerBtnStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    InnerBtnStroke.Color = Library.Theme.AccentColor
    InnerBtnStroke.Thickness = 1.5
    InnerBtnStroke.Parent = ToggleBtn

    -- 중앙 다이아몬드/코어 아이콘
    local CoreIcon = Instance.new("Frame")
    CoreIcon.Size = UDim2.new(0, 16, 0, 16)
    CoreIcon.Position = UDim2.new(0.5, -8, 0.5, -8)
    CoreIcon.Rotation = 45
    CoreIcon.BackgroundColor3 = Library.Theme.AccentColor
    CoreIcon.BorderSizePixel = 0
    CoreIcon.Parent = ToggleBtn

    local CoreCorner = Instance.new("UICorner")
    CoreCorner.CornerRadius = UDim.new(0, 3)
    CoreCorner.Parent = CoreIcon

    local CoreInner = Instance.new("Frame")
    CoreInner.Size = UDim2.new(0, 6, 0, 6)
    CoreInner.Position = UDim2.new(0.5, -3, 0.5, -3)
    CoreInner.BackgroundColor3 = Library.Theme.Background
    CoreInner.BorderSizePixel = 0
    CoreInner.Parent = CoreIcon

    -- 테마 변경 시 토글 버튼 색상 자동 동기화 등록
    table.insert(Library.ThemeObjects, { Object = ToggleBtn, Property = "BackgroundColor3", Key = "Background" })
    table.insert(Library.ThemeObjects, { Object = InnerBtnStroke, Property = "Color", Key = "AccentColor" })
    table.insert(Library.ThemeObjects, { Object = CoreIcon, Property = "BackgroundColor3", Key = "AccentColor" })
    table.insert(Library.ThemeObjects, { Object = CoreInner, Property = "BackgroundColor3", Key = "Background" })

    MakeDraggable(ToggleBtn, ToggleBtn)

    -- ==========================================
    -- 2. 메인 윈도우 (350 x 350)
    -- ==========================================
    local MainFrame = Instance.new("Frame")
    MainFrame.Name = "MainFrame"
    MainFrame.Size = WindowSize
    MainFrame.Position = UDim2.new(0.5, -175, 0.5, -175)
    MainFrame.BackgroundColor3 = Library.Theme.Background
    MainFrame.ClipsDescendants = false
    MainFrame.Parent = ScreenGui
    ApplyLinoriaBorder(MainFrame, "Background", "OutlineColor")

    -- 상단 강조 라인 (Accent Bar)
    local TopAccentLine = Instance.new("Frame")
    TopAccentLine.Size = UDim2.new(1, 0, 0, 2)
    TopAccentLine.Position = UDim2.new(0, 0, 0, 0)
    TopAccentLine.BackgroundColor3 = Library.Theme.AccentColor
    TopAccentLine.BorderSizePixel = 0
    TopAccentLine.ZIndex = 3
    TopAccentLine.Parent = MainFrame
    table.insert(Library.ThemeObjects, { Object = TopAccentLine, Property = "BackgroundColor3", Key = "AccentColor" })

    -- 타이틀 바
    local TopBar = Instance.new("Frame")
    TopBar.Name = "TopBar"
    TopBar.Size = UDim2.new(1, 0, 0, 26)
    TopBar.Position = UDim2.new(0, 0, 0, 2)
    TopBar.BackgroundColor3 = Library.Theme.MainColor
    TopBar.BorderSizePixel = 0
    TopBar.Parent = MainFrame
    table.insert(Library.ThemeObjects, { Object = TopBar, Property = "BackgroundColor3", Key = "MainColor" })
    MakeDraggable(TopBar, MainFrame)

    local TitleLabel = Instance.new("TextLabel")
    TitleLabel.Size = UDim2.new(1, -16, 1, 0)
    TitleLabel.Position = UDim2.new(0, 8, 0, 0)
    TitleLabel.BackgroundTransparency = 1
    TitleLabel.Text = TitleText
    TitleLabel.Font = Library.BoldFont
    TitleLabel.TextSize = 13
    TitleLabel.TextColor3 = Library.Theme.FontColor
    TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    TitleLabel.Parent = TopBar
    table.insert(Library.ThemeObjects, { Object = TitleLabel, Property = "TextColor3", Key = "FontColor" })

    -- ==========================================
    -- 3. 리노리아식 상단 가로 탭 영역 (Top Horizontal Tabs)
    -- ==========================================
    local TabBarContainer = Instance.new("Frame")
    TabBarContainer.Name = "TabBarContainer"
    TabBarContainer.Size = UDim2.new(1, -12, 0, 26)
    TabBarContainer.Position = UDim2.new(0, 6, 0, 32)
    TabBarContainer.BackgroundColor3 = Library.Theme.MainColor
    TabBarContainer.Parent = MainFrame
    ApplyLinoriaBorder(TabBarContainer, "MainColor", "OutlineColor")

    local TabScroll = Instance.new("ScrollingFrame")
    TabScroll.Size = UDim2.new(1, 0, 1, 0)
    TabScroll.BackgroundTransparency = 1
    TabScroll.BorderSizePixel = 0
    TabScroll.ScrollBarThickness = 0
    TabScroll.ScrollingDirection = Enum.ScrollingDirection.X
    TabScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
    TabScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    TabScroll.Parent = TabBarContainer

    local TabListLayout = Instance.new("UIListLayout")
    TabListLayout.FillDirection = Enum.FillDirection.Horizontal
    TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabListLayout.Padding = UDim.new(0, 2)
    TabListLayout.Parent = TabScroll

    -- 메인 컨텐츠 컨테이너
    local ContentContainer = Instance.new("Frame")
    ContentContainer.Name = "ContentContainer"
    ContentContainer.Size = UDim2.new(1, -12, 1, -68)
    ContentContainer.Position = UDim2.new(0, 6, 0, 62)
    ContentContainer.BackgroundColor3 = Library.Theme.Background
    ContentContainer.Parent = MainFrame
    ApplyLinoriaBorder(ContentContainer, "Background", "OutlineColor")

    -- 토글 버튼 클릭 애니메이션
    ToggleBtn.MouseButton1Click:Connect(function()
        Library.Toggled = not Library.Toggled
        MainFrame.Visible = Library.Toggled
        TweenService:Create(CoreIcon, TweenInfo.new(0.25, Enum.EasingStyle.Back), {
            Rotation = Library.Toggled and 45 or 0,
            Size = Library.Toggled and UDim2.new(0, 16, 0, 16) or UDim2.new(0, 12, 0, 12),
            Position = Library.Toggled and UDim2.new(0.5, -8, 0.5, -8) or UDim2.new(0.5, -6, 0.5, -6)
        }):Play()
    end)

    local WindowObj = {}
    local FirstTabSelected = false

    local function SelectTab(tabData)
        for _, t in ipairs(Library.Tabs) do
            t.Page.Visible = false
            t.Button.BackgroundColor3 = Library.Theme.MainColor
            t.Label.TextColor3 = Library.Theme.SubFontColor
            t.Indicator.Visible = false
        end
        tabData.Page.Visible = true
        tabData.Button.BackgroundColor3 = Library.Theme.Background
        tabData.Label.TextColor3 = Library.Theme.FontColor
        tabData.Indicator.Visible = true
    end

    function WindowObj:AddTab(TabName, OrderOverride)
        local TabBtn = Instance.new("TextButton")
        TabBtn.Name = TabName .. "_TabBtn"
        TabBtn.Size = UDim2.new(0, 78, 1, 0)
        TabBtn.BackgroundColor3 = Library.Theme.MainColor
        TabBtn.BorderSizePixel = 0
        TabBtn.Text = ""
        TabBtn.AutoButtonColor = false
        TabBtn.LayoutOrder = OrderOverride or (#Library.Tabs + 1)
        TabBtn.Parent = TabScroll

        -- 탭 우측 구분선 (리노리아 감성)
        local RightDivider = Instance.new("Frame")
        RightDivider.Size = UDim2.new(0, 1, 1, 0)
        RightDivider.Position = UDim2.new(1, -1, 0, 0)
        RightDivider.BackgroundColor3 = Library.Theme.OutlineColor
        RightDivider.BorderSizePixel = 0
        RightDivider.Parent = TabBtn
        table.insert(Library.ThemeObjects, { Object = RightDivider, Property = "BackgroundColor3", Key = "OutlineColor" })

        local TabLabel = Instance.new("TextLabel")
        TabLabel.Size = UDim2.new(1, 0, 1, 0)
        TabLabel.BackgroundTransparency = 1
        TabLabel.Text = TabName
        TabLabel.Font = Library.Font
        TabLabel.TextSize = 11
        TabLabel.TextColor3 = Library.Theme.SubFontColor
        TabLabel.Parent = TabBtn

        local ActiveIndicator = Instance.new("Frame")
        ActiveIndicator.Size = UDim2.new(1, 0, 0, 2)
        ActiveIndicator.Position = UDim2.new(0, 0, 1, -2)
        ActiveIndicator.BackgroundColor3 = Library.Theme.AccentColor
        ActiveIndicator.BorderSizePixel = 0
        ActiveIndicator.Visible = false
        ActiveIndicator.Parent = TabBtn
        table.insert(Library.ThemeObjects, { Object = ActiveIndicator, Property = "BackgroundColor3", Key = "AccentColor" })

        -- 탭 페이지 (좌/우 2열 스크롤)
        local TabPage = Instance.new("ScrollingFrame")
        TabPage.Name = TabName .. "_Page"
        TabPage.Size = UDim2.new(1, -8, 1, -8)
        TabPage.Position = UDim2.new(0, 4, 0, 4)
        TabPage.BackgroundTransparency = 1
        TabPage.BorderSizePixel = 0
        TabPage.ScrollBarThickness = 2
        TabPage.ScrollBarImageColor3 = Library.Theme.AccentColor
        TabPage.AutomaticCanvasSize = Enum.AutomaticSize.Y
        TabPage.CanvasSize = UDim2.new(0, 0, 0, 0)
        TabPage.Visible = false
        TabPage.Parent = ContentContainer
        table.insert(Library.ThemeObjects, { Object = TabPage, Property = "ScrollBarImageColor3", Key = "AccentColor" })

        local LeftCol = Instance.new("Frame")
        LeftCol.Name = "LeftColumn"
        LeftCol.Size = UDim2.new(0.5, -3, 0, 0)
        LeftCol.Position = UDim2.new(0, 0, 0, 0)
        LeftCol.BackgroundTransparency = 1
        LeftCol.AutomaticSize = Enum.AutomaticSize.Y
        LeftCol.Parent = TabPage

        local LeftLayout = Instance.new("UIListLayout")
        LeftLayout.SortOrder = Enum.SortOrder.LayoutOrder
        LeftLayout.Padding = UDim.new(0, 6)
        LeftLayout.Parent = LeftCol

        local RightCol = Instance.new("Frame")
        RightCol.Name = "RightColumn"
        RightCol.Size = UDim2.new(0.5, -3, 0, 0)
        RightCol.Position = UDim2.new(0.5, 3, 0, 0)
        RightCol.BackgroundTransparency = 1
        RightCol.AutomaticSize = Enum.AutomaticSize.Y
        RightCol.Parent = TabPage

        local RightLayout = Instance.new("UIListLayout")
        RightLayout.SortOrder = Enum.SortOrder.LayoutOrder
        RightLayout.Padding = UDim.new(0, 6)
        RightLayout.Parent = RightCol

        local tabData = {
            Name = TabName,
            Button = TabBtn,
            Label = TabLabel,
            Indicator = ActiveIndicator,
            Page = TabPage,
            GroupCount = 0
        }
        table.insert(Library.Tabs, tabData)

        TabBtn.MouseButton1Click:Connect(function()
            SelectTab(tabData)
        end)

        if not FirstTabSelected then
            FirstTabSelected = true
            SelectTab(tabData)
        end

        local TabObj = {}

        -- ==========================================
        -- 4. 자동 지그재그 그룹박스 생성 함수
        -- ==========================================
        function TabObj:AddGroupbox(BoxName, ForceSide)
            tabData.GroupCount += 1
            -- ForceSide가 없으면 홀수=Left, 짝수=Right 로 자동 지그재그 배치!
            local targetCol
            if ForceSide == "Left" then
                targetCol = LeftCol
            elseif ForceSide == "Right" then
                targetCol = RightCol
            else
                targetCol = (tabData.GroupCount % 2 == 1) and LeftCol or RightCol
            end

            local GroupFrame = Instance.new("Frame")
            GroupFrame.Name = BoxName .. "_Group"
            GroupFrame.Size = UDim2.new(1, -2, 0, 26)
            GroupFrame.BackgroundColor3 = Library.Theme.MainColor
            GroupFrame.AutomaticSize = Enum.AutomaticSize.Y
            GroupFrame.Parent = targetCol
            ApplyLinoriaBorder(GroupFrame, "MainColor", "OutlineColor")

            local TopLine = Instance.new("Frame")
            TopLine.Size = UDim2.new(1, 0, 0, 2)
            TopLine.BackgroundColor3 = Library.Theme.AccentColor
            TopLine.BorderSizePixel = 0
            TopLine.Parent = GroupFrame
            table.insert(Library.ThemeObjects, { Object = TopLine, Property = "BackgroundColor3", Key = "AccentColor" })

            local Header = Instance.new("TextLabel")
            Header.Size = UDim2.new(1, -10, 0, 18)
            Header.Position = UDim2.new(0, 5, 0, 3)
            Header.BackgroundTransparency = 1
            Header.Text = BoxName
            Header.Font = Library.BoldFont
            Header.TextSize = 11
            Header.TextColor3 = Library.Theme.FontColor
            Header.TextXAlignment = Enum.TextXAlignment.Left
            Header.Parent = GroupFrame
            table.insert(Library.ThemeObjects, { Object = Header, Property = "TextColor3", Key = "FontColor" })

            local Container = Instance.new("Frame")
            Container.Size = UDim2.new(1, -10, 0, 0)
            Container.Position = UDim2.new(0, 5, 0, 22)
            Container.BackgroundTransparency = 1
            Container.AutomaticSize = Enum.AutomaticSize.Y
            Container.Parent = GroupFrame

            local ContainerLayout = Instance.new("UIListLayout")
            ContainerLayout.SortOrder = Enum.SortOrder.LayoutOrder
            ContainerLayout.Padding = UDim.new(0, 5)
            ContainerLayout.Parent = Container

            local BottomPad = Instance.new("Frame")
            BottomPad.Size = UDim2.new(1, 0, 0, 4)
            BottomPad.BackgroundTransparency = 1
            BottomPad.LayoutOrder = 9999
            BottomPad.Parent = Container

            local GroupObj = {}

            -- [컴포넌트 1] Toggle
            function GroupObj:AddToggle(Flag, Opts)
                Opts = Opts or {}
                local state = Opts.Default or false
                Library.Flags[Flag] = state

                local Holder = Instance.new("TextButton")
                Holder.Size = UDim2.new(1, 0, 0, 16)
                Holder.BackgroundTransparency = 1
                Holder.Text = ""
                Holder.Parent = Container

                local Box = Instance.new("Frame")
                Box.Size = UDim2.new(0, 12, 0, 12)
                Box.Position = UDim2.new(0, 0, 0.5, -6)
                Box.BackgroundColor3 = state and Library.Theme.AccentColor or Library.Theme.Background
                Box.Parent = Holder
                ApplyLinoriaBorder(Box, state and "AccentColor" or "Background", "OutlineColor")

                local Label = Instance.new("TextLabel")
                Label.Size = UDim2.new(1, -18, 1, 0)
                Label.Position = UDim2.new(0, 18, 0, 0)
                Label.BackgroundTransparency = 1
                Label.Text = Opts.Text or Flag
                Label.Font = Library.Font
                Label.TextSize = 11
                Label.TextColor3 = Library.Theme.FontColor
                Label.TextXAlignment = Enum.TextXAlignment.Left
                Label.Parent = Holder
                table.insert(Library.ThemeObjects, { Object = Label, Property = "TextColor3", Key = "FontColor" })

                local ToggleAPI = { Type = "Toggle", Value = state }
                function ToggleAPI:SetValue(val)
                    state = val
                    ToggleAPI.Value = val
                    Library.Flags[Flag] = val
                    Box.BackgroundColor3 = val and Library.Theme.AccentColor or Library.Theme.Background
                    if Opts.Callback then Opts.Callback(val) end
                end

                Holder.MouseButton1Click:Connect(function()
                    ToggleAPI:SetValue(not state)
                end)

                Library.Options[Flag] = ToggleAPI
                return ToggleAPI
            end

            -- [컴포넌트 2] Slider
            function GroupObj:AddSlider(Flag, Opts)
                Opts = Opts or {}
                local min, max = Opts.Min or 0, Opts.Max or 100
                local val = math.clamp(Opts.Default or min, min, max)
                Library.Flags[Flag] = val

                local Holder = Instance.new("Frame")
                Holder.Size = UDim2.new(1, 0, 0, 26)
                Holder.BackgroundTransparency = 1
                Holder.Parent = Container

                local Title = Instance.new("TextLabel")
                Title.Size = UDim2.new(1, 0, 0, 12)
                Title.BackgroundTransparency = 1
                Title.Text = string.format("%s: %s", Opts.Text or Flag, tostring(val))
                Title.Font = Library.Font
                Title.TextSize = 10
                Title.TextColor3 = Library.Theme.FontColor
                Title.TextXAlignment = Enum.TextXAlignment.Left
                Title.Parent = Holder
                table.insert(Library.ThemeObjects, { Object = Title, Property = "TextColor3", Key = "FontColor" })

                local BarBg = Instance.new("TextButton")
                BarBg.Size = UDim2.new(1, 0, 0, 8)
                BarBg.Position = UDim2.new(0, 0, 0, 15)
                BarBg.BackgroundColor3 = Library.Theme.Background
                BarBg.Text = ""
                BarBg.AutoButtonColor = false
                BarBg.Parent = Holder
                ApplyLinoriaBorder(BarBg, "Background", "OutlineColor")

                local Fill = Instance.new("Frame")
                Fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
                Fill.BackgroundColor3 = Library.Theme.AccentColor
                Fill.BorderSizePixel = 0
                Fill.Parent = BarBg
                table.insert(Library.ThemeObjects, { Object = Fill, Property = "BackgroundColor3", Key = "AccentColor" })

                local SliderAPI = { Type = "Slider", Value = val }
                function SliderAPI:SetValue(newVal)
                    val = math.floor(math.clamp(newVal, min, max) + 0.5)
                    SliderAPI.Value = val
                    Library.Flags[Flag] = val
                    Fill.Size = UDim2.new((val - min) / (max - min), 0, 1, 0)
                    Title.Text = string.format("%s: %s", Opts.Text or Flag, tostring(val))
                    if Opts.Callback then Opts.Callback(val) end
                end

                local dragging = false
                local function UpdateInput(input)
                    local pct = math.clamp((input.Position.X - BarBg.AbsolutePosition.X) / BarBg.AbsoluteSize.X, 0, 1)
                    SliderAPI:SetValue(min + (max - min) * pct)
                end
                BarBg.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        UpdateInput(input)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        UpdateInput(input)
                    end
                end)

                Library.Options[Flag] = SliderAPI
                return SliderAPI
            end

            -- [컴포넌트 3] Button
            function GroupObj:AddButton(Text, Callback)
                local Btn = Instance.new("TextButton")
                Btn.Size = UDim2.new(1, 0, 0, 18)
                Btn.BackgroundColor3 = Library.Theme.Background
                Btn.Text = Text
                Btn.Font = Library.Font
                Btn.TextSize = 11
                Btn.TextColor3 = Library.Theme.FontColor
                Btn.AutoButtonColor = false
                Btn.Parent = Container
                ApplyLinoriaBorder(Btn, "Background", "OutlineColor")
                table.insert(Library.ThemeObjects, { Object = Btn, Property = "TextColor3", Key = "FontColor" })

                Btn.MouseButton1Click:Connect(function()
                    Btn.BackgroundColor3 = Library.Theme.AccentColor
                    task.delay(0.12, function()
                        Btn.BackgroundColor3 = Library.Theme.Background
                    end)
                    if Callback then Callback() end
                end)
                return Btn
            end

            -- [컴포넌트 4] Input
            function GroupObj:AddInput(Flag, Opts)
                Opts = Opts or {}
                Library.Flags[Flag] = Opts.Default or ""

                local Box = Instance.new("TextBox")
                Box.Size = UDim2.new(1, 0, 0, 18)
                Box.BackgroundColor3 = Library.Theme.Background
                Box.PlaceholderText = Opts.Placeholder or "입력..."
                Box.PlaceholderColor3 = Library.Theme.SubFontColor
                Box.Text = Opts.Default or ""
                Box.Font = Library.Font
                Box.TextSize = 11
                Box.TextColor3 = Library.Theme.FontColor
                Box.ClearTextOnFocus = false
                Box.Parent = Container
                ApplyLinoriaBorder(Box, "Background", "OutlineColor")
                table.insert(Library.ThemeObjects, { Object = Box, Property = "TextColor3", Key = "FontColor" })

                local InputAPI = { Type = "Input", Value = Box.Text }
                function InputAPI:SetValue(txt)
                    Box.Text = txt
                    InputAPI.Value = txt
                    Library.Flags[Flag] = txt
                end

                Box.FocusLost:Connect(function()
                    InputAPI.Value = Box.Text
                    Library.Flags[Flag] = Box.Text
                    if Opts.Callback then Opts.Callback(Box.Text) end
                end)

                Library.Options[Flag] = InputAPI
                return InputAPI
            end

            -- [컴포넌트 5] Dropdown
            function GroupObj:AddDropdown(Flag, Opts)
                Opts = Opts or {}
                local values = Opts.Values or {}
                local current = Opts.Default or values[1] or "None"
                Library.Flags[Flag] = current

                local Holder = Instance.new("Frame")
                Holder.Size = UDim2.new(1, 0, 0, 18)
                Holder.AutomaticSize = Enum.AutomaticSize.Y
                Holder.BackgroundTransparency = 1
                Holder.Parent = Container

                local MainBtn = Instance.new("TextButton")
                MainBtn.Size = UDim2.new(1, 0, 0, 18)
                MainBtn.BackgroundColor3 = Library.Theme.Background
                MainBtn.Text = string.format("%s: %s", Opts.Text or Flag, tostring(current))
                MainBtn.Font = Library.Font
                MainBtn.TextSize = 10
                MainBtn.TextColor3 = Library.Theme.FontColor
                MainBtn.AutoButtonColor = false
                MainBtn.Parent = Holder
                ApplyLinoriaBorder(MainBtn, "Background", "OutlineColor")
                table.insert(Library.ThemeObjects, { Object = MainBtn, Property = "TextColor3", Key = "FontColor" })

                local ListFrame = Instance.new("Frame")
                ListFrame.Size = UDim2.new(1, 0, 0, 0)
                ListFrame.Position = UDim2.new(0, 0, 0, 20)
                ListFrame.BackgroundColor3 = Library.Theme.MainColor
                ListFrame.AutomaticSize = Enum.AutomaticSize.Y
                ListFrame.Visible = false
                ListFrame.Parent = Holder
                ApplyLinoriaBorder(ListFrame, "MainColor", "OutlineColor")

                local ListLayout = Instance.new("UIListLayout")
                ListLayout.SortOrder = Enum.SortOrder.LayoutOrder
                ListLayout.Parent = ListFrame

                local DropAPI = { Type = "Dropdown", Value = current }

                local function RebuildList(newVals)
                    values = newVals
                    for _, child in ipairs(ListFrame:GetChildren()) do
                        if child:IsA("TextButton") then child:Destroy() end
                    end
                    for _, item in ipairs(values) do
                        local ItemBtn = Instance.new("TextButton")
                        ItemBtn.Size = UDim2.new(1, 0, 0, 16)
                        ItemBtn.BackgroundColor3 = Library.Theme.Background
                        ItemBtn.BorderSizePixel = 0
                        ItemBtn.Text = tostring(item)
                        ItemBtn.Font = Library.Font
                        ItemBtn.TextSize = 10
                        ItemBtn.TextColor3 = Library.Theme.FontColor
                        ItemBtn.Parent = ListFrame

                        ItemBtn.MouseButton1Click:Connect(function()
                            DropAPI:SetValue(item)
                            ListFrame.Visible = false
                        end)
                    end
                end

                function DropAPI:SetValue(val)
                    current = val
                    DropAPI.Value = val
                    Library.Flags[Flag] = val
                    MainBtn.Text = string.format("%s: %s", Opts.Text or Flag, tostring(val))
                    if Opts.Callback then Opts.Callback(val) end
                end

                function DropAPI:SetValues(newVals)
                    RebuildList(newVals)
                end

                RebuildList(values)
                MainBtn.MouseButton1Click:Connect(function()
                    ListFrame.Visible = not ListFrame.Visible
                end)

                Library.Options[Flag] = DropAPI
                return DropAPI
            end

            -- [컴포넌트 6] ColorPicker (RGB 슬라이더 내장형 팝업)
            function GroupObj:AddColorPicker(Flag, Opts)
                Opts = Opts or {}
                local currentColor = Opts.Default or Color3.fromRGB(124, 92, 255)
                Library.Flags[Flag] = currentColor

                local Holder = Instance.new("Frame")
                Holder.Size = UDim2.new(1, 0, 0, 18)
                Holder.AutomaticSize = Enum.AutomaticSize.Y
                Holder.BackgroundTransparency = 1
                Holder.Parent = Container

                local TopRow = Instance.new("TextButton")
                TopRow.Size = UDim2.new(1, 0, 0, 18)
                TopRow.BackgroundTransparency = 1
                TopRow.Text = ""
                TopRow.Parent = Holder

                local Label = Instance.new("TextLabel")
                Label.Size = UDim2.new(1, -28, 1, 0)
                Label.BackgroundTransparency = 1
                Label.Text = Opts.Text or Flag
                Label.Font = Library.Font
                Label.TextSize = 11
                Label.TextColor3 = Library.Theme.FontColor
                Label.TextXAlignment = Enum.TextXAlignment.Left
                Label.Parent = TopRow
                table.insert(Library.ThemeObjects, { Object = Label, Property = "TextColor3", Key = "FontColor" })

                local Preview = Instance.new("Frame")
                Preview.Size = UDim2.new(0, 22, 0, 12)
                Preview.Position = UDim2.new(1, -22, 0.5, -6)
                Preview.BackgroundColor3 = currentColor
                Preview.Parent = TopRow
                ApplyLinoriaBorder(Preview, "AccentColor", "OutlineColor")
                Preview.BackgroundColor3 = currentColor

                local PickerBox = Instance.new("Frame")
                PickerBox.Size = UDim2.new(1, 0, 0, 56)
                PickerBox.Position = UDim2.new(0, 0, 0, 20)
                PickerBox.BackgroundColor3 = Library.Theme.Background
                PickerBox.Visible = false
                PickerBox.Parent = Holder
                ApplyLinoriaBorder(PickerBox, "Background", "OutlineColor")

                local rVal, gVal, bVal = math.floor(currentColor.R * 255), math.floor(currentColor.G * 255), math.floor(currentColor.B * 255)
                local ColorAPI = { Type = "ColorPicker", Value = currentColor }

                local function ApplyRGB()
                    local col = Color3.fromRGB(rVal, gVal, bVal)
                    currentColor = col
                    ColorAPI.Value = col
                    Library.Flags[Flag] = col
                    Preview.BackgroundColor3 = col
                    if Opts.Callback then Opts.Callback(col) end
                end

                local channels = {
                    { Name = "R", Color = Color3.fromRGB(235, 70, 70), Get = function() return rVal end, Set = function(v) rVal = v end, Y = 4 },
                    { Name = "G", Color = Color3.fromRGB(70, 220, 110), Get = function() return gVal end, Set = function(v) gVal = v end, Y = 21 },
                    { Name = "B", Color = Color3.fromRGB(70, 140, 245), Get = function() return bVal end, Set = function(v) bVal = v end, Y = 38 },
                }

                local bars = {}
                for _, ch in ipairs(channels) do
                    local Bar = Instance.new("TextButton")
                    Bar.Size = UDim2.new(1, -8, 0, 12)
                    Bar.Position = UDim2.new(0, 4, 0, ch.Y)
                    Bar.BackgroundColor3 = Library.Theme.MainColor
                    Bar.Text = ""
                    Bar.AutoButtonColor = false
                    Bar.Parent = PickerBox

                    local Fill = Instance.new("Frame")
                    Fill.Size = UDim2.new(ch.Get() / 255, 0, 1, 0)
                    Fill.BackgroundColor3 = ch.Color
                    Fill.BorderSizePixel = 0
                    Fill.Parent = Bar
                    bars[ch.Name] = Fill

                    local dragging = false
                    local function UpdateCh(input)
                        local pct = math.clamp((input.Position.X - Bar.AbsolutePosition.X) / Bar.AbsoluteSize.X, 0, 1)
                        local v = math.floor(pct * 255 + 0.5)
                        ch.Set(v)
                        Fill.Size = UDim2.new(pct, 0, 1, 0)
                        ApplyRGB()
                    end
                    Bar.InputBegan:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                            dragging = true
                            UpdateCh(input)
                        end
                    end)
                    UserInputService.InputEnded:Connect(function(input)
                        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                            dragging = false
                        end
                    end)
                    UserInputService.InputChanged:Connect(function(input)
                        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                            UpdateCh(input)
                        end
                    end)
                end

                function ColorAPI:SetValue(col)
                    rVal = math.floor(col.R * 255 + 0.5)
                    gVal = math.floor(col.G * 255 + 0.5)
                    bVal = math.floor(col.B * 255 + 0.5)
                    bars["R"].Size = UDim2.new(rVal / 255, 0, 1, 0)
                    bars["G"].Size = UDim2.new(gVal / 255, 0, 1, 0)
                    bars["B"].Size = UDim2.new(bVal / 255, 0, 1, 0)
                    ApplyRGB()
                end

                TopRow.MouseButton1Click:Connect(function()
                    PickerBox.Visible = not PickerBox.Visible
                end)

                Library.Options[Flag] = ColorAPI
                return ColorAPI
            end

            return GroupObj
        end

        return TabObj
    end

    -- ==========================================
    -- 5. 실행 즉시 기본 Setting 탭 자동 생성 및 오픈
    -- ==========================================
    Library.SettingTab = WindowObj:AddTab("Setting", 999)
    SelectTab(Library.Tabs[1])

    return WindowObj
end

return Library
