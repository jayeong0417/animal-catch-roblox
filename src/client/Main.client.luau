--!nocheck
-- 클라이언트 시작점: 화면 UI, 파워 게이지 던지기, 추격 표시.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Biomes = require(Shared.Biomes)
local Foods = require(Shared.Foods)
local Rarities = require(Shared.Rarities)
local AnimalModel = require(Shared.AnimalModel)
local Kit = require(script.Parent:WaitForChild("UIKit"))
require(script.Parent:WaitForChild("WorkoutAnimator")).Start()
local T = Kit.Theme

local player = Players.LocalPlayer
local Data = nil

local gui = Kit.new("ScreenGui", {
	Name = "GameUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
Kit.initToasts(gui)

-------------------------------------------------------------------------------
-- 패널
-------------------------------------------------------------------------------
local panels = {}
local ctx = {
	Gui = gui,
	Kit = Kit,
	GetData = function()
		return Data
	end,
}
function ctx.OpenPanel(panel)
	for _, p in panels do
		if p ~= panel then
			p.Frame.Visible = false
		end
	end
	panel.Frame.Visible = true
end

local PanelFolder = script.Parent:WaitForChild("Panels")
panels.Shop = require(PanelFolder:WaitForChild("Shop"))(ctx)
panels.Inventory = require(PanelFolder:WaitForChild("Inventory"))(ctx)
panels.Pets = require(PanelFolder:WaitForChild("Pets"))(ctx)
panels.Battle = require(PanelFolder:WaitForChild("Battle"))(ctx)

local function toggle(panel, ...)
	if panel.Frame.Visible then
		panel.Frame.Visible = false
	else
		panel.Open(...)
	end
end

-------------------------------------------------------------------------------
-- 위쪽 정보 (돈, 힘, 수입)
-------------------------------------------------------------------------------
local top = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(620, 48), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(top)
Kit.list(top, 8, true).HorizontalAlignment = Enum.HorizontalAlignment.Center

local function stat(color, order, width)
	local f = Kit.new("Frame", { BackgroundColor3 = T.Bg, BackgroundTransparency = 0.15, Size = UDim2.fromOffset(width or 190, 44), LayoutOrder = order, Parent = top })
	Kit.corner(f, 12)
	Kit.stroke(f, color, 2)
	return Kit.label(f, "", { Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), TextColor3 = color })
end
local cashLabel = stat(T.Yellow, 1, 200)
local incomeLabel = stat(T.Green, 2, 170)
local strengthLabel = stat(T.Orange, 3, 220)

-- 레벨 + 경험치 바
local levelFrame = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.fromOffset(360, 26), BackgroundColor3 = T.Bg, BackgroundTransparency = 0.15, Parent = gui })
Kit.corner(levelFrame, 10)
Kit.stroke(levelFrame, T.Purple, 2)
Kit.autoScale(levelFrame)
local xpFill = Kit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Purple, Parent = levelFrame })
Kit.corner(xpFill, 10)
local levelLabel = Kit.label(levelFrame, "", { Size = UDim2.fromScale(1, 1), ZIndex = 3 })

local chaseLabel = Kit.new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 62),
	Size = UDim2.fromOffset(560, 44),
	BackgroundColor3 = T.Red,
	Font = Kit.Font,
	TextScaled = true,
	TextColor3 = T.Text,
	Visible = false,
	Parent = gui,
})
Kit.corner(chaseLabel, 12)
Kit.stroke(chaseLabel, Color3.new(0, 0, 0), 2)
Kit.autoScale(chaseLabel)

local slowLabel = Kit.label(gui, "🐢 남의 동물 근처라서 느려졌어요!", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 140),
	Size = UDim2.fromOffset(400, 28),
	TextColor3 = T.Orange,
	TextStrokeTransparency = 0.3,
	Visible = false,
})

-------------------------------------------------------------------------------
-- 왼쪽 버튼 (상점, 가방, 운동, 이동)
-------------------------------------------------------------------------------
local leftCol = Kit.new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(150, 300), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(leftCol)
Kit.list(leftCol, 8)

local function sideButton(parent, text, color, order, onClick)
	return Kit.button(parent, text, color, onClick, { Size = UDim2.fromOffset(150, 56), LayoutOrder = order })
end

sideButton(leftCol, "🛒 상점", T.Green, 1, function()
	toggle(panels.Shop)
end)
sideButton(leftCol, "🎒 가방", T.Blue, 2, function()
	toggle(panels.Inventory)
end)
local trainButton = sideButton(leftCol, "💪 운동하기", T.Orange, 3, function()
	Remotes.Get("ToggleTrain"):FireServer()
end)


-------------------------------------------------------------------------------
-- 오른쪽 버튼 (펫, 대결)
-------------------------------------------------------------------------------
local rightCol = Kit.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(150, 200), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(rightCol)
Kit.list(rightCol, 8)
sideButton(rightCol, "🐾 펫", T.Yellow, 1, function()
	toggle(panels.Pets)
end).TextColor3 = Color3.new(0.1, 0.1, 0.1)
sideButton(rightCol, "⚔️ 대결", T.Red, 2, function()
	toggle(panels.Battle)
end)

-------------------------------------------------------------------------------
-- 아래쪽: 파워 게이지 (던지기 선 앞 구역에 들어가면 자동으로 나타남)
-------------------------------------------------------------------------------
local bottom = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(460, 150), BackgroundTransparency = 1, Parent = gui })
Kit.autoScale(bottom)

local holdingBar = Kit.new("Frame", { Position = UDim2.fromOffset(0, -54), Size = UDim2.new(1, 0, 0, 46), BackgroundColor3 = T.Yellow, Visible = false, Parent = bottom })
Kit.corner(holdingBar, 12)
Kit.stroke(holdingBar, Color3.new(0, 0, 0), 2)
local holdingText = Kit.label(holdingBar, "", { Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -120, 1, 0), TextColor3 = Color3.new(0.1, 0.1, 0.1), TextXAlignment = Enum.TextXAlignment.Left })
Kit.button(holdingBar, "취소", T.Red, function()
	Remotes.Get("CancelHold"):FireServer()
end, { Position = UDim2.new(1, -104, 0, 4), Size = UDim2.fromOffset(96, 38) })

local gaugeFrame = Kit.new("Frame", { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 110), BackgroundTransparency = 1, Visible = false, Parent = bottom })
local gaugeInfo = Kit.label(gaugeFrame, "", { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 24), TextStrokeTransparency = 0.3 })
local gaugeBg = Kit.new("Frame", { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Bg, Parent = gaugeFrame })
Kit.corner(gaugeBg, 10)
Kit.stroke(gaugeBg, Color3.new(0, 0, 0), 3)
local gaugeFill = Kit.new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Green, Parent = gaugeBg })
Kit.corner(gaugeFill, 10)
local gaugeText = Kit.label(gaugeBg, "", { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
local gaugeHint = Kit.label(gaugeFrame, "👆 화면 아무 곳이나 클릭하면 던져요!", { Position = UDim2.fromOffset(0, 68), Size = UDim2.new(1, 0, 0, 30), TextColor3 = T.Yellow, TextStrokeTransparency = 0.2 })

local gaugeActive = false
local gaugeStart = 0
local power = 0
local chase = nil -- { EndTime, Model, Animal, Beam, Highlight, A0, A1 }
local pendingThrow = false

local function inThrowZone()
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local p = hrp.Position
	return p.Z >= -30 and p.Z <= 3 and math.abs(p.X) <= 72
end

-- 게이지를 보여줄 수 있는 상태인지 (구역 안, 추격 중 아님, 운동 중 아님)
local function canGauge()
	return Data ~= nil and not chase and not pendingThrow and not Data.Computed.Training and inThrowZone()
end

local function throwNow()
	if not gaugeActive then
		return
	end
	gaugeActive = false
	gaugeFrame.Visible = false
	pendingThrow = true
	Remotes.Get("Throw"):FireServer(power)
	task.delay(6, function()
		pendingThrow = false
	end)
end

-- 마우스 클릭 / F 키는 바로 던지고, 터치는 짧게 톡 눌렀을 때만 던진다 (화면 돌리기와 구분)
local touches = {}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		throwNow()
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { Time = os.clock(), Position = input.Position }
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local start = touches[input]
	touches[input] = nil
	if start and os.clock() - start.Time < 0.35 and (input.Position - start.Position).Magnitude < 25 then
		throwNow()
	end
end)

local function expectedText(p)
	if not Data then
		return ""
	end
	local distance = Data.Computed.MaxDistance * p
	local biome = Biomes.ForDistance(distance)
	return string.format("%d%%  ·  %dm  ·  %s", math.floor(p * 100), math.floor(distance), biome.Name)
end

-------------------------------------------------------------------------------
-- 추격 (동물이 나왔을 때)
-------------------------------------------------------------------------------
local function clearChase()
	if chase then
		for _, key in { "Beam", "Highlight", "A0", "A1" } do
			if chase[key] then
				chase[key]:Destroy()
			end
		end
	end
	chase = nil
	chaseLabel.Visible = false
end

local function attachChaseVisuals()
	if not chase or not chase.Model or not chase.Model.PrimaryPart then
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local rarity = Rarities.List[chase.Animal.Rarity]
	if not chase.Highlight then
		chase.Highlight = Kit.new("Highlight", { FillColor = rarity.Color, OutlineColor = Color3.new(1, 1, 1), FillTransparency = 0.5, Parent = chase.Model })
	end
	if hrp then
		if chase.A0 then
			chase.A0:Destroy()
		end
		if chase.Beam then
			chase.Beam:Destroy()
		end
		chase.A0 = Kit.new("Attachment", { Parent = hrp })
		chase.A1 = chase.A1 or Kit.new("Attachment", { Parent = chase.Model.PrimaryPart })
		chase.Beam = Kit.new("Beam", {
			Attachment0 = chase.A0,
			Attachment1 = chase.A1,
			Color = ColorSequence.new(rarity.Color),
			Width0 = 0.4,
			Width1 = 0.4,
			FaceCamera = true,
			Transparency = NumberSequence.new(0.3),
			Parent = hrp,
		})
	end
end

Remotes.Get("ChaseStart").OnClientEvent:Connect(function(info)
	pendingThrow = false
	clearChase()
	local animal = Biomes.GetAnimal(info.AnimalId)
	chase = { EndTime = info.EndTime, Animal = animal, Model = info.Model }
	local rarity = Rarities.List[animal.Rarity]
	Kit.bigText(gui, string.format("%s [%s] 등장!", animal.Name, rarity.Name), rarity.Color)
	if not chase.Model then
		local folder = workspace:WaitForChild("WildAnimals", 5)
		chase.Model = folder and folder:WaitForChild("Wild_" .. player.UserId, 5)
	end
	attachChaseVisuals()
end)

Remotes.Get("ChaseEnd").OnClientEvent:Connect(function(info)
	local animal = Biomes.GetAnimal(info.AnimalId)
	clearChase()
	if info.Result == "caught" then
		Kit.bigText(gui, "🎉 잡았다! " .. animal.Name, T.Yellow)
	elseif info.Result == "stolen" then
		Kit.bigText(gui, "😱 " .. (info.By or "누군가") .. "님이 가로챘어요!", T.Red)
	else
		Kit.bigText(gui, "💨 " .. animal.Name .. "이(가) 도망갔어요...", T.Sub)
	end
end)

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if chase then
		attachChaseVisuals()
	end
end)

-------------------------------------------------------------------------------
-- 먹이 날아가는 연출 (모든 플레이어에게 보임)
-------------------------------------------------------------------------------
-- 팔 휘두르기 (R6 / R15 모두). 모든 클라이언트에서 각자 보여준다
local function playThrowMotion(character)
	if not character then
		return
	end
	local shoulder
	local axis
	local r15 = character:FindFirstChild("RightUpperArm")
	if r15 then
		shoulder = r15:FindFirstChild("RightShoulder")
		axis = function(angle)
			return CFrame.Angles(angle, 0, 0)
		end
	else
		local torso = character:FindFirstChild("Torso")
		shoulder = torso and torso:FindFirstChild("Right Shoulder")
		axis = function(angle)
			return CFrame.Angles(0, 0, angle)
		end
	end
	if not shoulder or shoulder:GetAttribute("Throwing") then
		return
	end
	shoulder:SetAttribute("Throwing", true)
	local original = shoulder.C0
	local windup = TweenService:Create(shoulder, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { C0 = original * axis(math.rad(160)) })
	windup:Play()
	windup.Completed:Wait()
	local swing = TweenService:Create(shoulder, TweenInfo.new(0.12, Enum.EasingStyle.Back), { C0 = original * axis(math.rad(-40)) })
	swing:Play()
	swing.Completed:Wait()
	local back = TweenService:Create(shoulder, TweenInfo.new(0.25), { C0 = original })
	back:Play()
	back.Completed:Wait()
	shoulder:SetAttribute("Throwing", nil)
end

-- 먹이 날아가는 연출 (모든 플레이어에게 보임) + 던진 사람은 카메라가 먹이를 따라감
local camera = workspace.CurrentCamera
local followingFood = false

Remotes.Get("ThrowFx").OnClientEvent:Connect(function(info)
	local isMine = info.Thrower == player
	local thrower = info.Thrower
	task.spawn(playThrowMotion, thrower and thrower.Character)
	task.wait(0.22) -- 팔을 휘두른 뒤에 먹이가 손을 떠난다

	local food = AnimalModel.BuildFood(info.FoodId)
	food.CFrame = CFrame.new(info.Start)
	food.Parent = workspace
	local trail
	do
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.4, 0)
		a0.Parent = food
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.4, 0)
		a1.Parent = food
		trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(food.Color)
		trail.Lifetime = 0.5
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = food
	end

	local start, finish = info.Start, info.Finish
	local height = math.max(10, (finish - start).Magnitude * 0.25)
	local duration = math.max(0.3, info.Duration - 0.22)
	local t0 = os.clock()
	if isMine then
		followingFood = true
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local a = math.clamp((os.clock() - t0) / duration, 0, 1)
		local pos = start:Lerp(finish, a) + Vector3.new(0, 4 * height * a * (1 - a), 0)
		food.CFrame = CFrame.new(pos) * CFrame.Angles(a * 12, a * 8, 0)
		if isMine and followingFood then
			-- 먹이 뒤쪽 위에서 따라가는 카메라
			local target = CFrame.lookAt(pos + Vector3.new(0, 9, -22), pos)
			camera.CFrame = camera.CFrame:Lerp(target, math.min(1, dt * 8))
		end
		if a >= 1 then
			conn:Disconnect()
			task.delay(0.4, function()
				food:Destroy()
			end)
			if isMine then
				-- 떨어진 곳에서 동물이 나오는 걸 잠깐 보여주고 다시 내 캐릭터로
				task.delay(1.4, function()
					followingFood = false
					camera.CameraType = Enum.CameraType.Custom
				end)
			end
		end
	end)
	if isMine then
		Kit.toast("휙! 먹이가 " .. math.floor(finish.Z) .. "m 날아갔어요!", "info")
	end
end)

-------------------------------------------------------------------------------
-- 하얀 선 벽: 먹이를 던지기 전에는 들판으로 못 넘어간다 (내 화면에만 있는 벽)
-------------------------------------------------------------------------------
local lineWall = Kit.new("Part", {
	Name = "LocalLineWall",
	Anchored = true,
	CanQuery = false,
	CanTouch = false,
	Size = Vector3.new(360, 60, 1),
	Position = Vector3.new(0, 30, 0.5),
	Transparency = 1,
	Parent = workspace,
})

-------------------------------------------------------------------------------
-- 매 프레임 업데이트
-------------------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local allowed = chase ~= nil or pendingThrow
		-- 들판에 있을 땐 돌아올 수 있게 벽을 끈다
		lineWall.CanCollide = not allowed and hrp ~= nil and hrp.Position.Z < 0
	end
	local active = canGauge()
	if active and not gaugeActive then
		gaugeStart = os.clock()
	end
	gaugeActive = active
	gaugeFrame.Visible = active
	if active then
		-- 0 -> 1 -> 0 왔다갔다하는 게이지
		local t = (os.clock() - gaugeStart) / 0.9
		local phase = t % 2
		power = if phase <= 1 then phase else 2 - phase
		power = math.max(power, 0.02)
		gaugeFill.Size = UDim2.fromScale(power, 1)
		gaugeFill.BackgroundColor3 = T.Green:Lerp(T.Yellow, math.min(1, power * 2)):Lerp(T.Red, math.max(0, power * 2 - 1))
		gaugeText.Text = expectedText(power)
		gaugeHint.TextTransparency = 0.25 + 0.25 * math.sin(os.clock() * 6)
	end

	if chase then
		local left = chase.EndTime - workspace:GetServerTimeNow()
		chaseLabel.Visible = true
		local distanceText = ""
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and chase.Model and chase.Model.PrimaryPart then
			distanceText = string.format(" · %dm", math.floor((chase.Model.PrimaryPart.Position - hrp.Position).Magnitude))
		end
		chaseLabel.Text = string.format("⏱ %s  %s 잡아라!%s", Format.Time(left), chase.Animal.Name, distanceText)
		chaseLabel.BackgroundColor3 = if left < 10 then T.Red else T.Purple
	end
end)

-------------------------------------------------------------------------------
-- 데이터 받기
-------------------------------------------------------------------------------
local lastSignature = ""

local function signature(data)
	return HttpService:JSONEncode({
		data.Foods,
		data.EquippedFood,
		data.GymLevel,
		data.PenUpgrades,
		data.RobuxSlots,
		data.Animals,
		data.Pen,
		data.BattleStage,
		data.Computed.Passes,
		data.Computed.Slots,
		data.Computed.Holding,
	})
end

local function floatText(text, color)
	local l = Kit.label(gui, text, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + (math.random() - 0.5) * 0.1, 0.55),
		Size = UDim2.fromOffset(200, 34),
		TextColor3 = color,
		TextStrokeTransparency = 0,
	})
	TweenService:Create(l, TweenInfo.new(1), { Position = l.Position - UDim2.fromScale(0, 0.12), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		l:Destroy()
	end)
end

Remotes.Get("DataUpdate").OnClientEvent:Connect(function(data)
	local previous = Data
	Data = data
	local c = data.Computed
	cashLabel.Text = "💰 " .. Format.Number(data.Cash)
	incomeLabel.Text = "+" .. Format.Number(c.IncomePerSecond) .. "/초"
	strengthLabel.Text = "💪 힘 " .. Format.Number(data.Strength)
	local xpRatio = math.clamp(data.Xp / math.max(1, c.XpNeeded), 0, 1)
	TweenService:Create(xpFill, TweenInfo.new(0.3), { Size = UDim2.fromScale(xpRatio, 1) }):Play()
	levelLabel.Text = string.format("⭐ Lv.%d   경험치 %s / %s   (레벨 업 시 힘 +%s)", data.Level, Format.Number(data.Xp), Format.Number(c.XpNeeded), Format.Number(c.LevelStrength))

	if c.Training then
		trainButton.Text = "⏸ 운동 멈추기"
		trainButton.BackgroundColor3 = T.Red
		if previous and (data.Xp ~= previous.Xp or data.Level ~= previous.Level) then
			floatText("+" .. Format.Number(c.TrainGain) .. " 경험치", T.Purple)
		end
	else
		trainButton.Text = "💪 운동하기"
		trainButton.BackgroundColor3 = T.Orange
	end

	local food = Foods.Get(data.EquippedFood) or Foods.Get(Foods.Default)
	local luckText = if c.LuckMult > 1 then string.format(" · 🍀x%.1f", c.LuckMult) else ""
	gaugeInfo.Text = string.format("먹이: %s (무한) · 행운 x%.1f%s", food.Name, c.Luck, luckText)

	slowLabel.Visible = c.Slowed

	if c.Holding and data.Animals[c.Holding] then
		local animal = Biomes.GetAnimal(data.Animals[c.Holding])
		holdingBar.Visible = true
		holdingText.Text = "🐾 " .. animal.Name .. " 들고 있음 → 내 우리 바닥을 클릭!"
	else
		holdingBar.Visible = false
	end

	local sig = signature(data)
	if sig ~= lastSignature or not previous then
		lastSignature = sig
		for _, panel in panels do
			panel.Refresh()
		end
	end
end)

Remotes.Get("Notify").OnClientEvent:Connect(function(text, kind)
	if kind == "error" and not chase then
		pendingThrow = false -- 던지기가 거절됐으면 바로 다시 던질 수 있게
	end
	Kit.toast(text, kind)
end)

-- 맵의 상점/체육관/경기장 프롬프트
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "ShopPrompt" then
		panels.Shop.Open("먹이")
	elseif prompt.Name == "ArenaPrompt" then
		panels.Battle.Open("경기장")
	end
end)

Kit.watchViewport()
Remotes.Get("RequestData"):FireServer()
