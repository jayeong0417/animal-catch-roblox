--!nocheck
-- UI 만들기 도우미
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Kit = {}

Kit.Theme = {
	Bg = Color3.fromRGB(28, 30, 46),
	Panel = Color3.fromRGB(42, 45, 68),
	Row = Color3.fromRGB(56, 60, 88),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(190, 195, 220),
	Blue = Color3.fromRGB(70, 150, 255),
	Green = Color3.fromRGB(60, 200, 100),
	Red = Color3.fromRGB(235, 70, 80),
	Yellow = Color3.fromRGB(255, 200, 50),
	Purple = Color3.fromRGB(160, 90, 255),
	Orange = Color3.fromRGB(255, 140, 40),
	Gray = Color3.fromRGB(110, 115, 135),
}
Kit.Font = Enum.Font.GothamBold

function Kit.new(className: string, props, children)
	local obj = Instance.new(className)
	for k, v in props or {} do
		if k ~= "Parent" then
			obj[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = obj
	end
	if props and props.Parent then
		obj.Parent = props.Parent
	end
	return obj
end

function Kit.corner(obj, radius)
	Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 10), Parent = obj })
	return obj
end

function Kit.stroke(obj, color, thickness)
	Kit.new("UIStroke", { Color = color or Color3.new(0, 0, 0), Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = obj })
	return obj
end

function Kit.label(parent, text, props)
	local l = Kit.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextScaled = true,
		Size = UDim2.new(1, 0, 0, 24),
		Parent = parent,
	})
	Kit.new("UITextSizeConstraint", { MaxTextSize = 28, Parent = l })
	for k, v in props or {} do
		l[k] = v
	end
	return l
end

function Kit.button(parent, text, color, onClick, props)
	local b = Kit.new("TextButton", {
		AutoButtonColor = true,
		BackgroundColor3 = color or Kit.Theme.Blue,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextScaled = true,
		Size = UDim2.fromOffset(120, 40),
		Parent = parent,
	})
	Kit.corner(b, 10)
	Kit.stroke(b, Color3.new(0, 0, 0), 2)
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = b })
	Kit.new("UITextSizeConstraint", { MaxTextSize = 24, Parent = b })
	for k, v in props or {} do
		b[k] = v
	end
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

function Kit.list(parent, padding, horizontal)
	return Kit.new("UIListLayout", {
		Padding = UDim.new(0, padding or 6),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = parent,
	})
end

function Kit.clear(frame)
	for _, c in frame:GetChildren() do
		if not c:IsA("UIListLayout") and not c:IsA("UIPadding") and not c:IsA("UIGridLayout") then
			c:Destroy()
		end
	end
end

-- 화면 크기에 맞게 UI 크기 조절 (모바일 대응)
local scales = {}
function Kit.autoScale(obj)
	local s = Kit.new("UIScale", { Parent = obj })
	table.insert(scales, s)
	local camera = workspace.CurrentCamera
	if camera then
		s.Scale = math.clamp(camera.ViewportSize.Y / 820, 0.55, 1.2)
	end
	return s
end

function Kit.watchViewport()
	local camera = workspace.CurrentCamera
	local function update()
		local scale = math.clamp(camera.ViewportSize.Y / 820, 0.55, 1.2)
		for _, s in scales do
			s.Scale = scale
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	update()
end

-- 가운데 창(패널)
function Kit.panel(gui, title, width, height)
	local frame = Kit.new("Frame", {
		Name = title,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(width or 560, height or 520),
		BackgroundColor3 = Kit.Theme.Panel,
		Visible = false,
		ZIndex = 5,
		Parent = gui,
	})
	Kit.corner(frame, 16)
	Kit.stroke(frame, Color3.new(0, 0, 0), 3)
	Kit.autoScale(frame)
	Kit.label(frame, title, { Size = UDim2.new(1, -70, 0, 40), Position = UDim2.fromOffset(16, 8), TextXAlignment = Enum.TextXAlignment.Left, Name = "Title" })
	local close = Kit.button(frame, "X", Kit.Theme.Red, function()
		frame.Visible = false
	end, { Size = UDim2.fromOffset(44, 40), Position = UDim2.new(1, -54, 0, 8) })
	close.Name = "Close"
	local tabs = Kit.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -24, 0, 0), Parent = frame })
	Kit.list(tabs, 6, true)
	local content = Kit.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 1, -68),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		Parent = frame,
	})
	Kit.list(content, 6)
	Kit.new("UIPadding", { PaddingRight = UDim.new(0, 10), Parent = content })
	return frame, content, tabs
end

-- 패널 위쪽에 탭 버튼 만들기. 탭을 쓰면 내용이 아래로 내려감
function Kit.setTabs(frame, tabs, names, current, onSelect)
	Kit.clear(tabs)
	tabs.Size = UDim2.new(1, -24, 0, 40)
	frame.Content.Position = UDim2.fromOffset(12, 102)
	frame.Content.Size = UDim2.new(1, -24, 1, -114)
	for i, name in names do
		local b = Kit.button(tabs, name, if name == current then Kit.Theme.Yellow else Kit.Theme.Gray, function()
			onSelect(name)
		end, { Size = UDim2.fromOffset(120, 38), LayoutOrder = i })
		if name == current then
			b.TextColor3 = Color3.new(0.1, 0.1, 0.1)
		end
	end
end

-- 한 줄짜리 목록 아이템
function Kit.row(parent, height, order)
	local r = Kit.new("Frame", { BackgroundColor3 = Kit.Theme.Row, Size = UDim2.new(1, 0, 0, height or 64), LayoutOrder = order or 0, Parent = parent })
	Kit.corner(r, 10)
	return r
end

function Kit.swatch(parent, color, size)
	local s = Kit.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromOffset(size or 44, size or 44), Position = UDim2.fromOffset(10, 10), Parent = parent })
	Kit.corner(s, 8)
	Kit.stroke(s, Color3.new(0, 0, 0), 2)
	return s
end

-- 알림 (위쪽에 잠깐 떴다가 사라짐)
local toastHolder
function Kit.initToasts(gui)
	toastHolder = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 170),
		Size = UDim2.fromOffset(520, 300),
		BackgroundTransparency = 1,
		ZIndex = 20,
		Parent = gui,
	})
	Kit.autoScale(toastHolder)
	local layout = Kit.list(toastHolder, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
end

local KIND_COLORS = {
	info = Kit.Theme.Blue,
	success = Kit.Theme.Green,
	error = Kit.Theme.Red,
	rare = Kit.Theme.Purple,
}

local toastCount = 0
function Kit.toast(text, kind)
	if not toastHolder then
		return
	end
	toastCount += 1
	local t = Kit.new("TextLabel", {
		BackgroundColor3 = KIND_COLORS[kind] or Kit.Theme.Blue,
		Font = Kit.Font,
		Text = text,
		TextColor3 = Kit.Theme.Text,
		TextWrapped = true,
		TextSize = 20,
		Size = UDim2.fromOffset(500, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = toastCount,
		ZIndex = 20,
		Parent = toastHolder,
	})
	Kit.corner(t, 10)
	Kit.stroke(t, Color3.new(0, 0, 0), 2)
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = t })
	local children = toastHolder:GetChildren()
	local labels = {}
	for _, c in children do
		if c:IsA("TextLabel") then
			table.insert(labels, c)
		end
	end
	if #labels > 4 then
		table.sort(labels, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		labels[1]:Destroy()
	end
	task.delay(3.5, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
			task.wait(0.4)
			t:Destroy()
		end
	end)
end

-- 화면 가운데 크게 뜨는 글씨 (잡았다! 등)
function Kit.bigText(gui, text, color)
	local l = Kit.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.38),
		Size = UDim2.fromScale(0.7, 0.12),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBlack,
		Text = text,
		TextScaled = true,
		TextColor3 = color or Kit.Theme.Yellow,
		TextStrokeTransparency = 0,
		ZIndex = 30,
		Parent = gui,
	})
	l.Size = UDim2.fromScale(0.2, 0.04)
	TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromScale(0.7, 0.12) }):Play()
	task.delay(1.8, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(0.4)
		l:Destroy()
	end)
end

Kit.LocalPlayer = Players.LocalPlayer

return Kit
