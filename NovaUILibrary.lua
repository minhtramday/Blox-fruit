--!strict
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local NovaUI = {}
NovaUI.__index = NovaUI

export type WindowConfig = {
	Title: string?,
	Subtitle: string?,
	ToggleKey: Enum.KeyCode?,
	BlurEnabled: boolean?,
	Size: UDim2?,
	Transparency: number?,
	MenuIcon: string?,
}

export type ButtonOptions = {
	Name: string,
	Description: string?,
	Callback: (() -> ())?,
}

export type ToggleOptions = {
	Name: string,
	Description: string?,
	Default: boolean?,
	Callback: ((boolean) -> ())?,
}

export type SliderOptions = {
	Name: string,
	Description: string?,
	Min: number,
	Max: number,
	Default: number?,
	Callback: ((number) -> ())?,
}

export type LabelOptions = {
	Text: string,
	Color: Color3?,
}

local GLASS_THEME = {
	Background = Color3.fromRGB(16, 19, 28),
	Sidebar = Color3.fromRGB(12, 15, 22),
	Surface = Color3.fromRGB(28, 33, 48),
	SurfaceHover = Color3.fromRGB(40, 47, 68),
	Accent = Color3.fromRGB(115, 106, 255),
	TextPrimary = Color3.fromRGB(245, 247, 255),
	TextSecondary = Color3.fromRGB(178, 186, 210),
	Stroke = Color3.fromRGB(210, 220, 255),
	Danger = Color3.fromRGB(240, 92, 92),
	Success = Color3.fromRGB(78, 212, 140),

	WindowTrans = 0.34,
	SidebarTrans = 0.44,
	HeaderTrans = 0.42,
	CardTrans = 0.46,
	ControlTrans = 0.38,
	StrokeTrans = 0.72,
}

local function create(className: string, props: { [string]: any }, children: { Instance }?): Instance
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		(inst :: any)[k] = v
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	return inst
end

local function addCorner(parent: Instance, radius: number)
	create("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = parent,
	})
end

local function addStroke(parent: Instance, color: Color3, thickness: number?, transparency: number?)
	create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or GLASS_THEME.StrokeTrans,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function addGlassSheen(parent: Instance, topAlpha: number?, bottomAlpha: number?)
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, topAlpha or 0.0),
			NumberSequenceKeypoint.new(1, bottomAlpha or 0.14),
		}),
		Parent = parent,
	})
end

local function tween(inst: Instance, info: TweenInfo, goal: { [string]: any })
	local t = TweenService:Create(inst, info, goal)
	t:Play()
	return t
end

local function makeDraggable(dragHandle: GuiObject, targetFrame: GuiObject, onDragStateChanged: ((boolean) -> ())?)
	local dragging = false
	local movedEnough = false
	local dragStart = Vector2.zero
	local startPos = UDim2.new()
	local dragThreshold = 6

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			movedEnough = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = targetFrame.Position
			if onDragStateChanged then
				onDragStateChanged(false)
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local currentPos = Vector2.new(input.Position.X, input.Position.Y)
			local delta = currentPos - dragStart
			if delta.Magnitude > dragThreshold then
				movedEnough = true
				if onDragStateChanged then
					onDragStateChanged(true)
				end
			end
			if movedEnough then
				targetFrame.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			local wasMoved = movedEnough
			movedEnough = false
			if wasMoved and onDragStateChanged then
				task.defer(function()
					onDragStateChanged(false)
				end)
			end
		end
	end)
end

function NovaUI.CreateWindow(config: WindowConfig?)
	local cfg: WindowConfig = config or {}
	local titleText = cfg.Title or "85H GLASS"
	local subtitleText = cfg.Subtitle or "v2.0"
	local toggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
	local blurEnabled = if cfg.BlurEnabled ~= nil then cfg.BlurEnabled else true
	local windowSize = cfg.Size or UDim2.fromOffset(660, 410)
	local baseTrans = math.clamp(cfg.Transparency or GLASS_THEME.WindowTrans, 0.05, 0.85)
	local menuIcon = cfg.MenuIcon or ""
	local hasCustomIcon = menuIcon ~= ""

	local oldGui = PlayerGui:FindFirstChild("NovaRemoteUI")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = create("ScreenGui", {
		Name = "NovaRemoteUI",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		Parent = PlayerGui,
	}) :: ScreenGui

	local blurEffect = Lighting:FindFirstChild("NovaRemoteBlur") :: BlurEffect?
	if not blurEffect then
		blurEffect = create("BlurEffect", {
			Name = "NovaRemoteBlur",
			Size = 0,
			Parent = Lighting,
		}) :: BlurEffect
	end

	local notifyHolder = create("Frame", {
		Name = "NotifyHolder",
		Size = UDim2.fromOffset(290, 260),
		Position = UDim2.new(1, -306, 1, -276),
		BackgroundTransparency = 1,
		Parent = screenGui,
	}) :: Frame

	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = notifyHolder,
	})

	-- Nút nổi mở/đóng menu (hỗ trợ ảnh 85H qua MenuIcon + kéo thả PC/Mobile)
	local floatBtn = create("TextButton", {
		Name = "FloatingToggle",
		Size = UDim2.fromOffset(54, 54),
		Position = UDim2.new(0, 18, 0.65, -27),
		BackgroundColor3 = GLASS_THEME.Surface,
		BackgroundTransparency = hasCustomIcon and 1 or 0.25,
		Text = hasCustomIcon and "" or string.sub(titleText, 1, 1),
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = GLASS_THEME.TextPrimary,
		AutoButtonColor = false,
		Active = true,
		ClipsDescendants = true,
		Parent = screenGui,
	}) :: TextButton
	addCorner(floatBtn, 27)
	addStroke(floatBtn, GLASS_THEME.Stroke, 1.2, hasCustomIcon and 0.35 or 0.55)

	if hasCustomIcon then
		create("ImageLabel", {
			Name = "MenuIconImage",
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
			BackgroundTransparency = 1,
			Image = menuIcon,
			ScaleType = Enum.ScaleType.Crop,
			Parent = floatBtn,
		})
	end

	-- Khung chính dạng kính trong suốt
	local mainFrame = create("Frame", {
		Name = "MainFrame",
		Size = windowSize,
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = GLASS_THEME.Background,
		BackgroundTransparency = baseTrans,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = screenGui,
	}) :: Frame
	addCorner(mainFrame, 14)
	addStroke(mainFrame, GLASS_THEME.Stroke, 1.2, 0.68)
	addGlassSheen(mainFrame, 0.0, 0.14)

	local uiScale = create("UIScale", {
		Scale = 1,
		Parent = mainFrame,
	}) :: UIScale

	-- Header trong suốt
	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 48),
		BackgroundColor3 = GLASS_THEME.Sidebar,
		BackgroundTransparency = math.clamp(baseTrans + 0.08, 0.1, 0.9),
		BorderSizePixel = 0,
		Parent = mainFrame,
	}) :: Frame

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = GLASS_THEME.Stroke,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Parent = header,
	})

	create("TextLabel", {
		Size = UDim2.new(0, 220, 1, 0),
		Position = UDim2.fromOffset(18, 0),
		BackgroundTransparency = 1,
		Text = titleText,
		Font = Enum.Font.GothamBlack,
		TextSize = 16,
		TextColor3 = GLASS_THEME.TextPrimary,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = header,
	})

	local badge = create("TextLabel", {
		Size = UDim2.fromOffset(80, 20),
		Position = UDim2.fromOffset(165, 14),
		BackgroundColor3 = GLASS_THEME.Surface,
		BackgroundTransparency = 0.35,
		Text = subtitleText,
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		TextColor3 = GLASS_THEME.TextPrimary,
		Parent = header,
	}) :: TextLabel
	addCorner(badge, 6)
	addStroke(badge, GLASS_THEME.Stroke, 1, 0.72)

	local closeBtn = create("TextButton", {
		Size = UDim2.fromOffset(30, 30),
		Position = UDim2.new(1, -40, 0.5, -15),
		BackgroundColor3 = GLASS_THEME.Surface,
		BackgroundTransparency = 0.35,
		Text = "×",
		Font = Enum.Font.GothamBold,
		TextSize = 20,
		TextColor3 = GLASS_THEME.TextPrimary,
		AutoButtonColor = false,
		Parent = header,
	}) :: TextButton
	addCorner(closeBtn, 8)
	addStroke(closeBtn, GLASS_THEME.Stroke, 1, 0.75)

	-- Sidebar trong suốt
	local sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 165, 1, -48),
		Position = UDim2.fromOffset(0, 48),
		BackgroundColor3 = GLASS_THEME.Sidebar,
		BackgroundTransparency = math.clamp(baseTrans + 0.1, 0.12, 0.92),
		BorderSizePixel = 0,
		Parent = mainFrame,
	}) :: Frame

	create("Frame", {
		Size = UDim2.new(0, 1, 1, 0),
		Position = UDim2.new(1, -1, 0, 0),
		BackgroundColor3 = GLASS_THEME.Stroke,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Parent = sidebar,
	})

	local tabList = create("ScrollingFrame", {
		Name = "TabList",
		Size = UDim2.new(1, -16, 1, -16),
		Position = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageTransparency = 0.5,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = sidebar,
	}) :: ScrollingFrame

	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabList,
	})

	-- Content area
	local contentArea = create("Frame", {
		Name = "ContentArea",
		Size = UDim2.new(1, -165, 1, -48),
		Position = UDim2.fromOffset(165, 48),
		BackgroundTransparency = 1,
		Parent = mainFrame,
	}) :: Frame

	local isOpen = true
	local activeTab: string? = nil
	local tabButtons: { [string]: TextButton } = {}
	local tabPages: { [string]: ScrollingFrame } = {}
	local tabOrderCounter = 0
	local suppressFloatClick = false

	local function updateBlur()
		if blurEffect then
			local target = (isOpen and blurEnabled) and 12 or 0
			tween(blurEffect, TweenInfo.new(0.22), { Size = target })
		end
	end

	local function setVisible(state: boolean)
		isOpen = state
		updateBlur()
		if isOpen then
			mainFrame.Visible = true
			uiScale.Scale = 0.92
			tween(uiScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		else
			local t = tween(uiScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.92 })
			t.Completed:Connect(function()
				if not isOpen then
					mainFrame.Visible = false
				end
			end)
		end
	end

	local function selectTab(tabName: string)
		if activeTab == tabName then
			return
		end
		activeTab = tabName
		for name, btn in pairs(tabButtons) do
			local selected = (name == tabName)
			tween(btn, TweenInfo.new(0.16), {
				BackgroundColor3 = selected and GLASS_THEME.Accent or GLASS_THEME.Surface,
				BackgroundTransparency = selected and 0.25 or 1,
				TextColor3 = selected and Color3.new(1, 1, 1) or GLASS_THEME.TextSecondary,
			})
		end
		for name, page in pairs(tabPages) do
			page.Visible = (name == tabName)
		end
	end

	closeBtn.MouseButton1Click:Connect(function()
		setVisible(false)
	end)

	makeDraggable(floatBtn, floatBtn, function(isDraggingNow: boolean)
		if isDraggingNow then
			suppressFloatClick = true
		end
	end)

	floatBtn.MouseButton1Click:Connect(function()
		if suppressFloatClick then
			suppressFloatClick = false
			return
		end
		setVisible(not isOpen)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == toggleKey then
			setVisible(not isOpen)
		end
	end)

	makeDraggable(header, mainFrame)

	local windowApi = {}

	function windowApi:SetVisible(state: boolean)
		setVisible(state)
	end

	function windowApi:SetBlur(enabled: boolean)
		blurEnabled = enabled
		updateBlur()
	end

	function windowApi:Destroy()
		if blurEffect then
			blurEffect.Size = 0
		end
		screenGui:Destroy()
	end

	function windowApi:Notify(title: string, message: string, duration: number?)
		local life = duration or 3
		local card = create("Frame", {
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundColor3 = GLASS_THEME.Surface,
			BackgroundTransparency = 0.28,
			BorderSizePixel = 0,
			Parent = notifyHolder,
		}) :: Frame
		addCorner(card, 10)
		addStroke(card, GLASS_THEME.Stroke, 1, 0.65)

		create("TextLabel", {
			Size = UDim2.new(1, -20, 0, 20),
			Position = UDim2.fromOffset(10, 8),
			BackgroundTransparency = 1,
			Text = title,
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = GLASS_THEME.TextPrimary,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})

		create("TextLabel", {
			Size = UDim2.new(1, -20, 0, 24),
			Position = UDim2.fromOffset(10, 28),
			BackgroundTransparency = 1,
			Text = message,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextColor3 = GLASS_THEME.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Parent = card,
		})

		task.delay(life, function()
			if card.Parent then
				card:Destroy()
			end
		end)
	end

	function windowApi:AddTab(tabName: string)
		tabOrderCounter += 1
		local btn = create("TextButton", {
			Name = tabName .. "_Tab",
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundColor3 = GLASS_THEME.Surface,
			BackgroundTransparency = 1,
			Text = "  " .. tabName,
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = GLASS_THEME.TextSecondary,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			LayoutOrder = tabOrderCounter,
			Parent = tabList,
		}) :: TextButton
		addCorner(btn, 8)

		local page = create("ScrollingFrame", {
			Name = tabName .. "_Page",
			Size = UDim2.new(1, -24, 1, -24),
			Position = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			ScrollBarImageTransparency = 0.5,
			CanvasSize = UDim2.fromOffset(0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Visible = false,
			Parent = contentArea,
		}) :: ScrollingFrame

		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = page,
		})

		btn.MouseButton1Click:Connect(function()
			selectTab(tabName)
		end)

		tabButtons[tabName] = btn
		tabPages[tabName] = page

		if activeTab == nil then
			selectTab(tabName)
		end

		local itemOrder = 0
		local function nextOrder(): number
			itemOrder += 1
			return itemOrder
		end

		local tabApi = {}

		function tabApi:AddSection(sectionTitle: string)
			local lbl = create("TextLabel", {
				Size = UDim2.new(1, -4, 0, 22),
				BackgroundTransparency = 1,
				Text = string.upper(sectionTitle),
				Font = Enum.Font.GothamBold,
				TextSize = 11,
				TextColor3 = GLASS_THEME.TextPrimary,
				TextTransparency = 0.2,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = nextOrder(),
				Parent = page,
			}) :: TextLabel
			return lbl
		end

		function tabApi:AddLabel(opts: LabelOptions | string)
			local text = if type(opts) == "string" then opts else opts.Text
			local color = if type(opts) == "table" and opts.Color then opts.Color else GLASS_THEME.TextSecondary

			local card = create("Frame", {
				Size = UDim2.new(1, -4, 0, 36),
				BackgroundColor3 = GLASS_THEME.Surface,
				BackgroundTransparency = GLASS_THEME.CardTrans,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				Parent = page,
			}) :: Frame
			addCorner(card, 10)
			addStroke(card, GLASS_THEME.Stroke, 1)

			local lbl = create("TextLabel", {
				Size = UDim2.new(1, -24, 1, 0),
				Position = UDim2.fromOffset(12, 0),
				BackgroundTransparency = 1,
				Text = text,
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextWrapped = true,
				Parent = card,
			}) :: TextLabel

			return {
				SetText = function(_: any, newText: string, newColor: Color3?)
					lbl.Text = newText
					if newColor then
						lbl.TextColor3 = newColor
					end
				end,
			}
		end

		function tabApi:AddButton(opts: ButtonOptions)
			local hasDesc = opts.Description ~= nil and opts.Description ~= ""
			local card = create("Frame", {
				Size = UDim2.new(1, -4, 0, hasDesc and 54 or 42),
				BackgroundColor3 = GLASS_THEME.Surface,
				BackgroundTransparency = GLASS_THEME.CardTrans,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				Parent = page,
			}) :: Frame
			addCorner(card, 10)
			addStroke(card, GLASS_THEME.Stroke, 1)

			create("TextLabel", {
				Size = UDim2.new(1, -110, 0, 20),
				Position = UDim2.fromOffset(12, hasDesc and 8 or 11),
				BackgroundTransparency = 1,
				Text = opts.Name,
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = GLASS_THEME.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = card,
			})

			if hasDesc then
				create("TextLabel", {
					Size = UDim2.new(1, -110, 0, 16),
					Position = UDim2.fromOffset(12, 28),
					BackgroundTransparency = 1,
					Text = opts.Description :: string,
					Font = Enum.Font.Gotham,
					TextSize = 11,
					TextColor3 = GLASS_THEME.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = card,
				})
			end

			local runBtn = create("TextButton", {
				Size = UDim2.fromOffset(82, 28),
				Position = UDim2.new(1, -94, 0.5, -14),
				BackgroundColor3 = GLASS_THEME.Accent,
				BackgroundTransparency = 0.2,
				Text = "Chạy",
				Font = Enum.Font.GothamBold,
				TextSize = 12,
				TextColor3 = Color3.new(1, 1, 1),
				AutoButtonColor = false,
				Parent = card,
			}) :: TextButton
			addCorner(runBtn, 8)
			addStroke(runBtn, GLASS_THEME.Stroke, 1, 0.72)

			runBtn.MouseButton1Click:Connect(function()
				if opts.Callback then
					opts.Callback()
				end
			end)
		end

		function tabApi:AddToggle(opts: ToggleOptions)
			local state = opts.Default or false
			local hasDesc = opts.Description ~= nil and opts.Description ~= ""

			local card = create("Frame", {
				Size = UDim2.new(1, -4, 0, hasDesc and 54 or 42),
				BackgroundColor3 = GLASS_THEME.Surface,
				BackgroundTransparency = GLASS_THEME.CardTrans,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				Parent = page,
			}) :: Frame
			addCorner(card, 10)
			addStroke(card, GLASS_THEME.Stroke, 1)

			create("TextLabel", {
				Size = UDim2.new(1, -80, 0, 20),
				Position = UDim2.fromOffset(12, hasDesc and 8 or 11),
				BackgroundTransparency = 1,
				Text = opts.Name,
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = GLASS_THEME.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = card,
			})

			if hasDesc then
				create("TextLabel", {
					Size = UDim2.new(1, -80, 0, 16),
					Position = UDim2.fromOffset(12, 28),
					BackgroundTransparency = 1,
					Text = opts.Description :: string,
					Font = Enum.Font.Gotham,
					TextSize = 11,
					TextColor3 = GLASS_THEME.TextSecondary,
					TextXAlignment = Enum.TextXAlignment.Left,
					Parent = card,
				})
			end

			local bg = create("TextButton", {
				Size = UDim2.fromOffset(44, 24),
				Position = UDim2.new(1, -56, 0.5, -12),
				BackgroundColor3 = state and GLASS_THEME.Accent or GLASS_THEME.SurfaceHover,
				BackgroundTransparency = state and 0.2 or 0.35,
				Text = "",
				AutoButtonColor = false,
				Parent = card,
			}) :: TextButton
			addCorner(bg, 12)
			addStroke(bg, GLASS_THEME.Stroke, 1, 0.72)

			local knob = create("Frame", {
				Size = UDim2.fromOffset(18, 18),
				Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Parent = bg,
			}) :: Frame
			addCorner(knob, 9)

			local function applyState(newState: boolean, fireCallback: boolean)
				state = newState
				tween(bg, TweenInfo.new(0.16), {
					BackgroundColor3 = state and GLASS_THEME.Accent or GLASS_THEME.SurfaceHover,
					BackgroundTransparency = state and 0.2 or 0.35,
				})
				tween(knob, TweenInfo.new(0.16, Enum.EasingStyle.Quad), {
					Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
				})
				if fireCallback and opts.Callback then
					opts.Callback(state)
				end
			end

			bg.MouseButton1Click:Connect(function()
				applyState(not state, true)
			end)

			return {
				Set = function(_: any, val: boolean)
					applyState(val, true)
				end,
				Get = function(_: any): boolean
					return state
				end,
			}
		end

		function tabApi:AddSlider(opts: SliderOptions)
			local minVal = opts.Min
			local maxVal = opts.Max
			local current = math.clamp(opts.Default or minVal, minVal, maxVal)
			local draggingSlider = false

			local card = create("Frame", {
				Size = UDim2.new(1, -4, 0, 62),
				BackgroundColor3 = GLASS_THEME.Surface,
				BackgroundTransparency = GLASS_THEME.CardTrans,
				BorderSizePixel = 0,
				LayoutOrder = nextOrder(),
				Parent = page,
			}) :: Frame
			addCorner(card, 10)
			addStroke(card, GLASS_THEME.Stroke, 1)

			create("TextLabel", {
				Size = UDim2.new(0.7, 0, 0, 20),
				Position = UDim2.fromOffset(12, 8),
				BackgroundTransparency = 1,
				Text = opts.Name,
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = GLASS_THEME.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = card,
			})

			local valLabel = create("TextLabel", {
				Size = UDim2.new(0.3, -12, 0, 20),
				Position = UDim2.new(0.7, 0, 0, 8),
				BackgroundTransparency = 1,
				Text = tostring(current),
				Font = Enum.Font.GothamBold,
				TextSize = 13,
				TextColor3 = GLASS_THEME.TextPrimary,
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = card,
			}) :: TextLabel

			local bar = create("Frame", {
				Size = UDim2.new(1, -24, 0, 8),
				Position = UDim2.fromOffset(12, 38),
				BackgroundColor3 = GLASS_THEME.SurfaceHover,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Parent = card,
			}) :: Frame
			addCorner(bar, 4)

			local initPct = (maxVal > minVal) and ((current - minVal) / (maxVal - minVal)) or 0
			local fill = create("Frame", {
				Size = UDim2.new(initPct, 0, 1, 0),
				BackgroundColor3 = GLASS_THEME.Accent,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				Parent = bar,
			}) :: Frame
			addCorner(fill, 4)

			local function setValue(rawVal: number, fireCallback: boolean)
				local clamped = math.clamp(math.floor(rawVal + 0.5), minVal, maxVal)
				local pct = (maxVal > minVal) and ((clamped - minVal) / (maxVal - minVal)) or 0
				current = clamped
				fill.Size = UDim2.new(pct, 0, 1, 0)
				valLabel.Text = tostring(clamped)
				if fireCallback and opts.Callback then
					opts.Callback(clamped)
				end
			end

			local function updateFromX(posX: number)
				local rel = math.clamp((posX - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
				setValue(minVal + (maxVal - minVal) * rel, true)
			end

			bar.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					draggingSlider = true
					updateFromX(input.Position.X)
				end
			end)

			UserInputService.InputChanged:Connect(function(input)
				if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					updateFromX(input.Position.X)
				end
			end)

			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					draggingSlider = false
				end
			end)

			return {
				Set = function(_: any, val: number)
					setValue(val, true)
				end,
				Get = function(_: any): number
					return current
				end,
			}
		end

		return tabApi
	end

	updateBlur()
	return windowApi
end

-- Nếu chạy trực tiếp file này thay vì require từ loadstring thì tự khởi tạo Window mẫu
if script == nil or not script:IsA("ModuleScript") then
	local Window = NovaUI.CreateWindow({
		Title = "85H GLASS",
		Subtitle = "v2.0",
		MenuIcon = "rbxassetid://109918862484063",
		Transparency = 0.34,
	})

	local Tab = Window:AddTab("Chức năng")
	Tab:AddSection("Tổng quan")
	Tab:AddLabel("Giao diện Glassmorphism trong suốt với nút 85H")
	Tab:AddButton({
		Name = "Thông báo thử nghiệm",
		Description = "Kiểm tra thông báo và nút bấm",
		Callback = function()
			Window:Notify("85H Glass", "UI đang hoạt động!", 3)
		end,
	})
end

return NovaUI
