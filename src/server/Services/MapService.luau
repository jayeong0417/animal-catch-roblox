--!nocheck
-- 임시 맵을 파트로 자동 생성한다. (나중에 직접 만든 맵으로 바꿔도 됨)
-- 좌표 정리:
--   허브(스폰, 상점, 우리+개인 운동기구, 경기장): z = -260 ~ 0
--   던지기 선: z = 0 (하얀 선). 선 앞 z = -30 ~ 3 에서 던질 수 있다
--   들판(바이옴): z = 0 ~ 1300, x = -70 ~ 70. 거리 = z 좌표
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)

local MapService = {}
local S

MapService.FieldHalfWidth = 70
MapService.ThrowZone = { MinZ = -30, MaxZ = 3, HalfWidth = 72 }
MapService.Points = {
	Spawn = Vector3.new(0, 3, -45),
	ThrowLine = Vector3.new(0, 3, -12),
	Shop = Vector3.new(110, 3, -40),
	Arena = Vector3.new(0, 3, -215),
}

local PLOT_COUNT = 8
local PLOT_SIZE = 32
local PLOT_Z = -130

local mapFolder
local plots = {}
local plotClickCallbacks = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent or mapFolder
	return p
end

local function sign(parent, text, cframe, width, color)
	local board = part({
		Name = "Sign",
		Size = Vector3.new(width, width * 0.3, 0.6),
		CFrame = cframe,
		Color = color or Color3.fromRGB(60, 45, 35),
		Parent = parent,
	})
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(400, 120)
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBlack
		label.TextScaled = true
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.2
		label.Text = text
		label.Parent = gui
	end
	return board
end

local function setSignText(board, text)
	for _, gui in board:GetChildren() do
		if gui:IsA("SurfaceGui") then
			gui.Text.Text = text
		end
	end
end

local function prompt(parentPart, name, actionText, objectText)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = actionText
	p.ObjectText = objectText
	p.HoldDuration = 0
	p.MaxActivationDistance = 14
	p.RequiresLineOfSight = false
	p.Parent = parentPart
	return p
end

local PEN_COLORS = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 160, 50),
	Color3.fromRGB(255, 215, 60),
	Color3.fromRGB(90, 210, 90),
	Color3.fromRGB(60, 200, 220),
	Color3.fromRGB(80, 130, 255),
	Color3.fromRGB(170, 100, 255),
	Color3.fromRGB(255, 110, 200),
}

local function hubDeco(parent, props)
	props.CanCollide = false
	props.Parent = parent
	return part(props)
end

-- 동글동글한 만화풍 나무
local function cartoonTree(parent, pos, scale, leaf)
	local trunk = hubDeco(parent, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(7 * scale, 2 * scale, 2 * scale), Color = Color3.fromRGB(150, 100, 60) })
	trunk.CFrame = CFrame.new(pos + Vector3.new(0, 3.5 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	hubDeco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 8 * scale, Position = pos + Vector3.new(0, 9 * scale, 0), Color = leaf })
	hubDeco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 5 * scale, Position = pos + Vector3.new(2.5 * scale, 7.5 * scale, 1.5 * scale), Color = leaf:Lerp(Color3.new(1, 1, 1), 0.15) })
end

local function lampPost(parent, pos, color)
	hubDeco(parent, { Size = Vector3.new(0.8, 10, 0.8), Position = pos + Vector3.new(0, 5, 0), Color = Color3.fromRGB(60, 60, 80) })
	local bulb = hubDeco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, Position = pos + Vector3.new(0, 10.6, 0), Color = color, Material = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 18
	light.Brightness = 1
	light.Parent = bulb
end

local function balloon(parent, pos, color, height)
	hubDeco(parent, { Size = Vector3.new(0.1, height, 0.1), Position = pos + Vector3.new(0, height / 2, 0), Color = Color3.new(1, 1, 1) })
	hubDeco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.new(2.6, 3.2, 2.6), Position = pos + Vector3.new(0, height + 1.4, 0), Color = color, Material = Enum.Material.SmoothPlastic })
end

local function flowerPatch(parent, pos, rng)
	for _ = 1, 6 do
		local color = PEN_COLORS[rng:NextInteger(1, #PEN_COLORS)]
		local p = pos + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
		hubDeco(parent, { Size = Vector3.new(0.2, 1, 0.2), Position = p + Vector3.new(0, 0.5, 0), Color = Color3.fromRGB(60, 160, 60) })
		hubDeco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * 1, Position = p + Vector3.new(0, 1.2, 0), Color = color })
	end
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = mapFolder
	local rng = Random.new(11)

	-- 체크무늬 잔디 바닥
	part({ Name = "HubBase", Size = Vector3.new(340, 4, 262), Position = Vector3.new(0, -2.05, -130), Color = Color3.fromRGB(110, 200, 90), Material = Enum.Material.SmoothPlastic, Parent = hub })
	local tilesX, tilesZ = 17, 13
	local tileW, tileD = 340 / tilesX, 262 / tilesZ
	for ix = 0, tilesX - 1 do
		for iz = 0, tilesZ - 1 do
			if (ix + iz) % 2 == 0 then
				hubDeco(hub, { Name = "Tile", Size = Vector3.new(tileW, 0.1, tileD), Position = Vector3.new(-170 + tileW * (ix + 0.5), 0.02, -261 + tileD * (iz + 0.5)), Color = Color3.fromRGB(130, 215, 105), Material = Enum.Material.SmoothPlastic })
			end
		end
	end

	-- 길 (베이지색)
	local pathColor = Color3.fromRGB(245, 225, 175)
	hubDeco(hub, { Name = "Path", Size = Vector3.new(16, 0.15, 110), Position = Vector3.new(0, 0.08, -55), Color = pathColor })
	hubDeco(hub, { Name = "Path", Size = Vector3.new(7, 0.15, 64), Position = Vector3.new(0, 0.08, -150), Color = pathColor }) -- 우리 사이로 경기장 가는 길
	hubDeco(hub, { Name = "Path", Size = Vector3.new(320, 0.15, 12), Position = Vector3.new(0, 0.08, -85), Color = pathColor })
	hubDeco(hub, { Name = "Path", Size = Vector3.new(12, 0.15, 30), Position = Vector3.new(110, 0.08, -70), Color = pathColor })

	-- 스폰 (동그란 무대)
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Shape = Enum.PartType.Cylinder
	spawn.Size = Vector3.new(1, 16, 16)
	spawn.CFrame = CFrame.new(0, 0.5, -45) * CFrame.Angles(0, 0, math.rad(90))
	spawn.Color = Color3.fromRGB(255, 230, 120)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = hub
	local ring = hubDeco(hub, { Name = "SpawnRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 20, 20), Color = Color3.fromRGB(255, 120, 160) })
	ring.CFrame = CFrame.new(0, 0.4, -45) * CFrame.Angles(0, 0, math.rad(90))
	for i = 0, 5 do
		local angle = math.rad(i * 60)
		balloon(hub, Vector3.new(math.cos(angle) * 11, 0, -45 + math.sin(angle) * 11), PEN_COLORS[i + 1], 9 + (i % 2) * 2)
	end

	-- 던지기 구역 (노랑/하양 줄무늬 발판)
	for i = 0, 11 do
		hubDeco(hub, { Name = "ThrowZoneStripe", Size = Vector3.new(12, 0.2, 30), Position = Vector3.new(-66 + i * 12, 0.1, -16), Color = if i % 2 == 0 then Color3.fromRGB(255, 225, 80) else Color3.fromRGB(255, 250, 230) })
	end
	hubDeco(hub, { Name = "ThrowLine", Size = Vector3.new(144, 0.3, 2), Position = Vector3.new(0, 0.2, -1), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon })

	-- 가로등과 나무, 꽃
	for z = -70, -10, 30 do
		for _, sx in { -10, 10 } do
			lampPost(hub, Vector3.new(sx, 0, z), PEN_COLORS[((z // 30) % #PEN_COLORS) + 1])
		end
	end
	for _ = 1, 18 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		local z = if rng:NextNumber() < 0.5 then rng:NextNumber(-250, -160) else rng:NextNumber(-80, -10)
		cartoonTree(hub, Vector3.new(side * rng:NextNumber(150, 164), 0, z), rng:NextNumber(0.9, 1.3), Color3.fromRGB(80, rng:NextInteger(170, 210), 70))
	end
	for _ = 1, 8 do
		cartoonTree(hub, Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-255, -248)), rng:NextNumber(1, 1.4), Color3.fromRGB(90, 190, 80))
	end
	for _ = 1, 16 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		flowerPatch(hub, Vector3.new(side * rng:NextNumber(20, 70), 0, rng:NextNumber(-75, -35)), rng)
	end

	-- 먹이 상점 (줄무늬 차양 가게)
	local shop = Instance.new("Model")
	shop.Name = "Shop"
	shop.Parent = hub
	part({ Name = "Counter", Size = Vector3.new(24, 4, 6), Position = Vector3.new(110, 2, -55), Color = Color3.fromRGB(255, 200, 120), Parent = shop })
	part({ Name = "CounterTop", Size = Vector3.new(25, 0.6, 7), Position = Vector3.new(110, 4.3, -55), Color = Color3.new(1, 1, 1), Parent = shop })
	for _, x in { -12, 12 } do
		part({ Name = "Pole", Size = Vector3.new(1, 11, 1), Position = Vector3.new(110 + x, 6, -55), Color = Color3.new(1, 1, 1), Parent = shop })
	end
	for i = 0, 6 do
		local stripe = part({ Name = "Awning", Size = Vector3.new(4, 0.6, 14), Color = if i % 2 == 0 then Color3.fromRGB(255, 80, 90) else Color3.new(1, 1, 1), CanCollide = false, Parent = shop })
		stripe.CFrame = CFrame.new(98 + i * 4, 12, -55) * CFrame.Angles(math.rad(-12), 0, 0)
	end
	-- 지붕 위 큰 당근
	local carrot = hubDeco(shop, { Name = "BigCarrot", Shape = Enum.PartType.Cylinder, Size = Vector3.new(7, 2.6, 2.6), Color = Color3.fromRGB(255, 140, 30) })
	carrot.CFrame = CFrame.new(110, 17, -55) * CFrame.Angles(0, 0, math.rad(60))
	hubDeco(shop, { Name = "CarrotLeaf", Shape = Enum.PartType.Ball, Size = Vector3.new(1.6, 2.4, 1.6), Position = Vector3.new(111.8, 20.5, -55), Color = Color3.fromRGB(70, 190, 70) })
	sign(shop, "🥕 먹이 상점", CFrame.new(110, 8, -51.5), 14, Color3.fromRGB(255, 140, 40))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(110, 3, -50), Transparency = 1, CanCollide = false, Parent = shop }), "ShopPrompt", "상점 열기", "먹이 상점")

	-- 경기장 (알록달록 링 + 관중석 계단 + 깃발)
	local arena = Instance.new("Model")
	arena.Name = "Arena"
	arena.Parent = hub
	local floor = part({ Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 64, 64), Color = Color3.fromRGB(250, 235, 200), Parent = arena })
	floor.CFrame = CFrame.new(0, 0.5, -215) * CFrame.Angles(0, 0, math.rad(90))
	local inner = hubDeco(arena, { Name = "Inner", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 40, 40), Color = Color3.fromRGB(190, 120, 255) })
	inner.CFrame = CFrame.new(0, 1.05, -215) * CFrame.Angles(0, 0, math.rad(90))
	hubDeco(arena, { Name = "Center", Size = Vector3.new(16, 0.2, 2), Position = Vector3.new(0, 1.2, -215), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon })
	for i = 0, 15 do
		local angle = math.rad(i * 22.5)
		if math.sin(angle) < 0.9 then -- 입구 쪽은 비워둠
			local pos = Vector3.new(math.cos(angle) * 36, 0, -215 + math.sin(angle) * 36)
			local seat = part({ Name = "Seat", Size = Vector3.new(12, 2, 4), Color = PEN_COLORS[(i % #PEN_COLORS) + 1], Parent = arena })
			seat.CFrame = CFrame.lookAt(pos + Vector3.new(0, 1, 0), Vector3.new(0, 1, -215))
			local seat2 = part({ Name = "Seat", Size = Vector3.new(12, 2, 4), Color = PEN_COLORS[((i + 3) % #PEN_COLORS) + 1], Parent = arena })
			seat2.CFrame = CFrame.lookAt(Vector3.new(math.cos(angle) * 40, 3, -215 + math.sin(angle) * 40), Vector3.new(0, 3, -215))
		end
	end
	for _, fx in { -30, 30 } do
		hubDeco(arena, { Name = "FlagPole", Size = Vector3.new(0.6, 18, 0.6), Position = Vector3.new(fx, 9, -184), Color = Color3.new(1, 1, 1) })
		hubDeco(arena, { Name = "Flag", Size = Vector3.new(0.2, 4, 6), Position = Vector3.new(fx, 16, -181), Color = if fx < 0 then Color3.fromRGB(255, 90, 90) else Color3.fromRGB(80, 130, 255) })
	end
	sign(arena, "⚔️ 경기장", CFrame.new(0, 18, -184), 30, Color3.fromRGB(150, 70, 230))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(0, 3, -205), Transparency = 1, CanCollide = false, Parent = arena }), "ArenaPrompt", "대결하기", "경기장")

	-- 우리(플롯)
	for i = 1, PLOT_COUNT do
		local x = -140 + (i - 1) * 40
		local model = Instance.new("Model")
		model.Name = "Pen" .. i
		model.Parent = hub
		local floorPart = part({
			Name = "PenFloor",
			Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE),
			Position = Vector3.new(x, 0.5, PLOT_Z),
			Color = PEN_COLORS[i]:Lerp(Color3.new(1, 1, 1), 0.55),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 80
		click.Parent = floorPart
		local fenceColor = PEN_COLORS[i]
		local half = PLOT_SIZE / 2
		-- 바닥 테두리
		part({ Name = "Border", Size = Vector3.new(PLOT_SIZE + 2, 0.8, PLOT_SIZE + 2), Position = Vector3.new(x, 0.4, PLOT_Z), Color = Color3.new(1, 1, 1), CanCollide = false, Parent = model })
		-- 모서리 기둥 + 동그란 꼭지
		for _, cx in { -half, half } do
			for _, cz in { -half, half } do
				part({ Name = "Corner", Size = Vector3.new(1.6, 4.4, 1.6), Position = Vector3.new(x + cx, 2.2, PLOT_Z + cz), Color = Color3.new(1, 1, 1), Parent = model })
				local knob = part({ Name = "Knob", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.2, Position = Vector3.new(x + cx, 5, PLOT_Z + cz), Color = fenceColor, CanCollide = false, Parent = model })
				knob.Material = Enum.Material.SmoothPlastic
			end
		end
		-- 입구 아치
		for _, gx in { -6, 6 } do
			part({ Name = "GatePost", Size = Vector3.new(1.4, 9, 1.4), Position = Vector3.new(x + gx, 4.5, PLOT_Z + half), Color = Color3.new(1, 1, 1), Parent = model })
		end
		part({ Name = "GateTop", Size = Vector3.new(14, 1.6, 1.8), Position = Vector3.new(x, 9.6, PLOT_Z + half), Color = fenceColor, CanCollide = false, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(PLOT_SIZE, 3, 1), Position = Vector3.new(x, 2.5, PLOT_Z - half), Color = fenceColor, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x - half, 2.5, PLOT_Z), Color = fenceColor, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x + half, 2.5, PLOT_Z), Color = fenceColor, Parent = model })
		for _, side in { -1, 1 } do
			part({ Name = "Fence", Size = Vector3.new(10, 3, 1), Position = Vector3.new(x + side * 11, 2.5, PLOT_Z + half), Color = fenceColor, Parent = model })
		end
		-- 우리 위에 떠 있는 이름표 (소유자 / 빈 우리)
		local nameAnchor = part({ Name = "NameAnchor", Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, 24, PLOT_Z), Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(170, 30)
		billboard.MaxDistance = 220
		billboard.Enabled = false -- 주인이 있을 때만 보임
		billboard.Parent = nameAnchor
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.fromScale(1, 1)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBlack
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.2
		nameLabel.Text = ""
		nameLabel.Parent = billboard
		-- 우리 앞 작은 팻말
		local plaque = sign(model, "빈 우리", CFrame.new(x - 11, 4.6, PLOT_Z + half + 0.8), 8, Color3.fromRGB(90, 60, 40))
		plaque.CanCollide = false

		-- 개인 운동기구 자리 (우리 앞 왼쪽) + 업그레이드 표지판·버튼 (오른쪽)
		local equipCenter = Vector3.new(x - 10, 0, PLOT_Z + half + 11)
		local equipFolder = Instance.new("Folder")
		equipFolder.Name = "Equipment"
		equipFolder.Parent = model
		local trainPart = part({ Name = "TrainSpot", Size = Vector3.new(6, 4, 6), Position = equipCenter + Vector3.new(0, 2, 0), Transparency = 1, CanCollide = false, Parent = model })
		local trainPrompt = prompt(trainPart, "TrainPrompt", "운동하기", "운동기구")
		trainPrompt.MaxActivationDistance = 12
		local upgradeSign = sign(model, "", CFrame.new(x + 10, 6.5, equipCenter.Z), 12, Color3.fromRGB(40, 40, 60))
		upgradeSign.Size = Vector3.new(12, 7, 0.6)
		for _, gui in upgradeSign:GetChildren() do
			if gui:IsA("SurfaceGui") then
				gui.CanvasSize = Vector2.new(400, 233)
			end
		end
		for _, px in { x + 5, x + 15 } do
			part({ Name = "SignLeg", Size = Vector3.new(0.6, 3, 0.6), Position = Vector3.new(px, 1.5, equipCenter.Z), Color = Color3.fromRGB(60, 60, 70), Parent = model })
		end
		local upgradeButton = part({ Name = "UpgradeButton", Size = Vector3.new(8, 1.6, 2.4), Position = Vector3.new(x + 10, 1.4, equipCenter.Z + 2.5), Color = Color3.fromRGB(60, 200, 100), Material = Enum.Material.Neon, Parent = model })
		for _, face in { Enum.NormalId.Top, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.CanvasSize = Vector2.new(300, 90)
			gui.Parent = upgradeButton
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Font = Enum.Font.GothamBlack
			label.TextScaled = true
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.3
			label.Text = "⬆ 업그레이드"
			label.Parent = gui
		end
		local upgradeClick = Instance.new("ClickDetector")
		upgradeClick.MaxActivationDistance = 30
		upgradeClick.Parent = upgradeButton
		local animals = Instance.new("Folder")
		animals.Name = "Animals"
		animals.Parent = model

		local plot = {
			Index = i,
			Model = model,
			Floor = floorPart,
			NameLabel = nameLabel,
			Plaque = plaque,
			EquipFolder = equipFolder,
			EquipBase = CFrame.new(equipCenter) * CFrame.Angles(0, math.rad(180), 0),
			EquipCenter = equipCenter,
			TrainPrompt = trainPrompt,
			UpgradeSign = upgradeSign,
			UpgradeClick = upgradeClick,
			AnimalsFolder = animals,
			Center = Vector3.new(x, 1, PLOT_Z),
			Size = PLOT_SIZE,
			Front = Vector3.new(x, 3, PLOT_Z + half + 6),
			Owner = nil,
		}
		plots[i] = plot
		click.MouseClick:Connect(function(player)
			for _, callback in plotClickCallbacks do
				task.spawn(callback, player, plot)
			end
		end)
	end
end

-------------------------------------------------------------------------------
-- 들판 꾸미기용 소품 (전부 파트로 만든 임시 모델, 충돌 없음)
-------------------------------------------------------------------------------
local function deco(parent, props)
	props.CanCollide = false
	props.CanQuery = false
	props.Parent = parent
	return part(props)
end

local function ball(parent, pos, size, color, material)
	return deco(parent, { Shape = Enum.PartType.Ball, Size = Vector3.one * size, Position = pos, Color = color, Material = material or Enum.Material.SmoothPlastic })
end

local function cylinder(parent, pos, height, diameter, color, material)
	local c = deco(parent, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, diameter, diameter), Color = color, Material = material or Enum.Material.SmoothPlastic })
	c.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	return c
end

local Props = {}

function Props.tree(parent, pos, scale, leafColor)
	cylinder(parent, pos + Vector3.new(0, 4 * scale, 0), 8 * scale, 1.6 * scale, Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	ball(parent, pos + Vector3.new(0, 9 * scale, 0), 7 * scale, leafColor, Enum.Material.Grass)
	ball(parent, pos + Vector3.new(1.8 * scale, 7.5 * scale, 0.8 * scale), 4.5 * scale, leafColor:Lerp(Color3.new(1, 1, 1), 0.1), Enum.Material.Grass)
end

function Props.pine(parent, pos, scale, snowy)
	cylinder(parent, pos + Vector3.new(0, 2 * scale, 0), 4 * scale, 1.4 * scale, Color3.fromRGB(100, 70, 45), Enum.Material.Wood)
	for i = 0, 2 do
		local w = (6 - i * 1.6) * scale
		local layer = deco(parent, { Size = Vector3.new(w, 2.6 * scale, w), Position = pos + Vector3.new(0, (4.5 + i * 2.4) * scale, 0), Color = if snowy then Color3.fromRGB(235, 245, 255) else Color3.fromRGB(35, 110, 55), Material = if snowy then Enum.Material.Snow else Enum.Material.Grass })
		layer.CFrame = layer.CFrame * CFrame.Angles(0, math.rad(45 * i), 0)
	end
end

function Props.bush(parent, pos, scale, color)
	ball(parent, pos + Vector3.new(0, 1.2 * scale, 0), 3 * scale, color, Enum.Material.Grass)
	ball(parent, pos + Vector3.new(1.4 * scale, 1 * scale, 0.5), 2.2 * scale, color, Enum.Material.Grass)
end

function Props.flowers(parent, pos, rng)
	local colors = { Color3.fromRGB(255, 90, 120), Color3.fromRGB(255, 230, 80), Color3.fromRGB(180, 120, 255), Color3.fromRGB(255, 255, 255) }
	for _ = 1, 5 do
		local offset = Vector3.new(rng:NextNumber(-3, 3), 0.5, rng:NextNumber(-3, 3))
		ball(parent, pos + offset, 0.8, colors[rng:NextInteger(1, #colors)])
	end
end

function Props.rock(parent, pos, scale, color)
	local r = deco(parent, { Size = Vector3.new(4, 2.6, 3.4) * scale, Position = pos + Vector3.new(0, 1.2 * scale, 0), Color = color, Material = Enum.Material.Slate })
	r.CFrame = r.CFrame * CFrame.Angles(math.rad(10), math.rad(30), math.rad(-8))
end

function Props.cactus(parent, pos, scale)
	local green = Color3.fromRGB(70, 150, 70)
	cylinder(parent, pos + Vector3.new(0, 4 * scale, 0), 8 * scale, 1.8 * scale, green)
	cylinder(parent, pos + Vector3.new(1.6 * scale, 4.5 * scale, 0), 3 * scale, 1.1 * scale, green)
	cylinder(parent, pos + Vector3.new(-1.6 * scale, 5.5 * scale, 0), 2.6 * scale, 1.1 * scale, green)
	deco(parent, { Size = Vector3.new(1.6, 0.8, 0.8) * scale, Position = pos + Vector3.new(1.1 * scale, 3.2 * scale, 0), Color = green })
	deco(parent, { Size = Vector3.new(1.6, 0.8, 0.8) * scale, Position = pos + Vector3.new(-1.1 * scale, 4.4 * scale, 0), Color = green })
end

function Props.palm(parent, pos, scale)
	for i = 0, 4 do
		cylinder(parent, pos + Vector3.new(i * 0.35 * scale, (1 + i * 2) * scale, 0), 2.2 * scale, 1.3 * scale, Color3.fromRGB(150, 110, 60), Enum.Material.Wood)
	end
	local top = pos + Vector3.new(1.75 * scale, 10.5 * scale, 0)
	for i = 0, 4 do
		local leaf = deco(parent, { Size = Vector3.new(1.6 * scale, 0.3, 6 * scale), Color = Color3.fromRGB(40, 160, 60), Material = Enum.Material.Grass })
		leaf.CFrame = CFrame.new(top) * CFrame.Angles(0, math.rad(i * 72), 0) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(0, 0, -2.6 * scale)
	end
	ball(parent, top + Vector3.new(0, -0.6, 0), 1.2 * scale, Color3.fromRGB(120, 80, 40))
end

function Props.lavaPool(parent, pos, scale)
	local p = deco(parent, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 10 * scale, 10 * scale), Color = Color3.fromRGB(255, 100, 20), Material = Enum.Material.Neon })
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 40)
	light.Range = 14
	light.Parent = p
end

function Props.spire(parent, pos, scale)
	local dark = Color3.fromRGB(45, 30, 30)
	deco(parent, { Size = Vector3.new(4, 10, 4) * scale, Position = pos + Vector3.new(0, 5 * scale, 0), Color = dark, Material = Enum.Material.Basalt })
	deco(parent, { Size = Vector3.new(2.4, 5, 2.4) * scale, Position = pos + Vector3.new(0, 12 * scale, 0), Color = dark, Material = Enum.Material.Basalt })
	deco(parent, { Size = Vector3.new(4.2, 0.5, 4.2) * scale, Position = pos + Vector3.new(0, 9 * scale, 0), Color = Color3.fromRGB(255, 110, 30), Material = Enum.Material.Neon })
end

function Props.iceCrystal(parent, pos, scale)
	for i = 0, 2 do
		local c = deco(parent, { Size = Vector3.new(1.5, 6 - i, 1.5) * scale, Color = Color3.fromRGB(160, 220, 255), Material = Enum.Material.Glass, Transparency = 0.3 })
		c.CFrame = CFrame.new(pos + Vector3.new((i - 1) * 1.2 * scale, (3 - i * 0.5) * scale, 0)) * CFrame.Angles(0, 0, math.rad((i - 1) * 20))
	end
end

function Props.cloud(parent, pos, scale)
	for i = -1, 1 do
		ball(parent, pos + Vector3.new(i * 3 * scale, (if i == 0 then 1 else 0) * scale, 0), (if i == 0 then 6 else 4.5) * scale, Color3.new(1, 1, 1))
	end
end

function Props.rainbow(parent, pos)
	local colors = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 240, 80), Color3.fromRGB(90, 220, 90), Color3.fromRGB(80, 160, 255), Color3.fromRGB(160, 90, 255) }
	for i, color in colors do
		local radius = 22 - i * 1.4
		for step = 0, 12 do
			local angle = math.rad(step * 15)
			deco(parent, { Size = Vector3.new(1.5, 1.4, 3.4), CFrame = CFrame.new(pos + Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, 0)) * CFrame.Angles(0, 0, angle), Color = color, Material = Enum.Material.Neon })
		end
	end
end

-- 바이옴별로 어떤 소품을 놓을지
local BIOME_PROPS = {
	Meadow = function(f, pos, rng)
		local r = rng:NextNumber()
		if r < 0.35 then
			Props.tree(f, pos, rng:NextNumber(0.9, 1.3), Color3.fromRGB(90, 190, 70))
		elseif r < 0.65 then
			Props.flowers(f, pos, rng)
		else
			Props.bush(f, pos, rng:NextNumber(1, 1.5), Color3.fromRGB(80, 170, 60))
		end
	end,
	Forest = function(f, pos, rng)
		if rng:NextNumber() < 0.7 then
			Props.pine(f, pos, rng:NextNumber(1.2, 2), false)
		else
			Props.tree(f, pos, rng:NextNumber(1.1, 1.6), Color3.fromRGB(40, 120, 50))
		end
	end,
	Desert = function(f, pos, rng)
		if rng:NextNumber() < 0.6 then
			Props.cactus(f, pos, rng:NextNumber(0.9, 1.4))
		else
			Props.rock(f, pos, rng:NextNumber(1, 2.2), Color3.fromRGB(200, 150, 90))
		end
	end,
	Snow = function(f, pos, rng)
		local r = rng:NextNumber()
		if r < 0.55 then
			Props.pine(f, pos, rng:NextNumber(1.1, 1.8), true)
		elseif r < 0.8 then
			Props.iceCrystal(f, pos, rng:NextNumber(1, 1.8))
		else
			ball(f, pos + Vector3.new(0, 1.5, 0), 3, Color3.new(1, 1, 1), Enum.Material.Snow)
		end
	end,
	Jungle = function(f, pos, rng)
		if rng:NextNumber() < 0.6 then
			Props.palm(f, pos, rng:NextNumber(1, 1.5))
		else
			Props.bush(f, pos, rng:NextNumber(1.6, 2.4), Color3.fromRGB(30, 140, 50))
		end
	end,
	Volcano = function(f, pos, rng)
		local r = rng:NextNumber()
		if r < 0.4 then
			Props.lavaPool(f, pos, rng:NextNumber(0.7, 1.3))
		elseif r < 0.75 then
			Props.spire(f, pos, rng:NextNumber(0.8, 1.4))
		else
			Props.rock(f, pos, rng:NextNumber(1.2, 2.2), Color3.fromRGB(60, 40, 35))
		end
	end,
	Sky = function(f, pos, rng)
		if rng:NextNumber() < 0.7 then
			Props.cloud(f, pos + Vector3.new(0, rng:NextNumber(1, 14), 0), rng:NextNumber(0.8, 1.6))
		else
			Props.iceCrystal(f, pos, rng:NextNumber(1, 1.6))
		end
	end,
}


local function groundText(parent, text, position, width)
	local p = deco(parent, { Name = "DistanceText", Size = Vector3.new(width, 0.2, width * 0.35), Position = position, Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(400, 140)
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 0.15
	label.TextStrokeTransparency = 0.4
	label.Rotation = 180 -- 던지기 선 쪽에서 바르게 보이도록
	label.Text = text
	label.Parent = gui
end

-------------------------------------------------------------------------------
-- 바이옴별 벽 디자인
-------------------------------------------------------------------------------
local WALL_HEIGHT = 14
local buildBiomeWall

local function wallBody(f, x, z0, z1, height, color, material, props)
	local p = deco(f, { Name = "BiomeWall", Size = Vector3.new(3, height, z1 - z0), Position = Vector3.new(x, height / 2, (z0 + z1) / 2), Color = color, Material = material })
	for k, v in props or {} do
		p[k] = v
	end
	return p
end

local WALL_THEMES = {
	-- 초원: 나무 판자 울타리 + 하얀 뾰족 말뚝
	Meadow = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, 8, Color3.fromRGB(190, 140, 90), Enum.Material.WoodPlanks)
		for z = z0 + 2, z1 - 1, 4 do
			deco(f, { Size = Vector3.new(1.2, 3, 1.6), Position = Vector3.new(x, 9.5, z), Color = Color3.new(1, 1, 1) })
			local tip = deco(f, { Size = Vector3.new(1.2, 1.1, 1.1), Color = Color3.new(1, 1, 1) })
			tip.CFrame = CFrame.new(x, 11.2, z) * CFrame.Angles(math.rad(45), 0, 0)
		end
	end,
	-- 숲: 통나무를 쌓은 벽
	Forest = function(f, x, z0, z1, side)
		for i = 0, 3 do
			local log = deco(f, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(z1 - z0, 3.4, 3.4), Color = Color3.fromRGB(105 + i * 6, 70, 40), Material = Enum.Material.Wood })
			log.CFrame = CFrame.new(x, 1.7 + i * 3.2, (z0 + z1) / 2) * CFrame.Angles(0, math.rad(90), 0)
		end
		for z = z0 + 6, z1 - 4, 14 do
			deco(f, { Size = Vector3.new(1.6, 2, 1.6), Position = Vector3.new(x, 14, z), Color = Color3.fromRGB(60, 140, 60), Material = Enum.Material.Grass })
		end
	end,
	-- 사막: 사암 성벽 + 톱니 모양 위쪽
	Desert = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, 11, Color3.fromRGB(225, 190, 130), Enum.Material.Sandstone)
		deco(f, { Size = Vector3.new(3.6, 1, z1 - z0), Position = Vector3.new(x, 11.5, (z0 + z1) / 2), Color = Color3.fromRGB(200, 160, 100), Material = Enum.Material.Sandstone })
		for z = z0 + 2, z1 - 2, 6 do
			deco(f, { Size = Vector3.new(3.6, 2.4, 3), Position = Vector3.new(x, 13.2, z), Color = Color3.fromRGB(225, 190, 130), Material = Enum.Material.Sandstone })
		end
	end,
	-- 설원: 반투명 얼음벽 + 눈 덮인 위쪽 + 고드름
	Snow = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, WALL_HEIGHT, Color3.fromRGB(170, 220, 255), Enum.Material.Ice, { Transparency = 0.2 })
		deco(f, { Size = Vector3.new(4, 1.4, z1 - z0), Position = Vector3.new(x, WALL_HEIGHT + 0.5, (z0 + z1) / 2), Color = Color3.new(1, 1, 1), Material = Enum.Material.Snow })
		for z = z0 + 3, z1 - 2, 5 do
			local icicle = deco(f, { Size = Vector3.new(0.6, 2.4, 0.6), Color = Color3.fromRGB(200, 240, 255), Material = Enum.Material.Glass, Transparency = 0.2 })
			icicle.CFrame = CFrame.new(x - side * 1.9, WALL_HEIGHT - 1.4, z)
		end
	end,
	-- 정글: 이끼 낀 돌벽 + 늘어진 덩굴
	Jungle = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, 12, Color3.fromRGB(90, 115, 80), Enum.Material.Cobblestone)
		deco(f, { Size = Vector3.new(4, 1.5, z1 - z0), Position = Vector3.new(x, 12.5, (z0 + z1) / 2), Color = Color3.fromRGB(50, 140, 50), Material = Enum.Material.Grass })
		for z = z0 + 2, z1 - 2, 3.5 do
			deco(f, { Size = Vector3.new(0.4, 3 + (z % 5), 0.6), Position = Vector3.new(x - side * 1.7, 11 - (3 + (z % 5)) / 2, z), Color = Color3.fromRGB(40, 150 + (z % 40), 50), Material = Enum.Material.Grass })
		end
	end,
	-- 화산: 검은 현무암 벽 + 용암 줄무늬
	Volcano = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, WALL_HEIGHT, Color3.fromRGB(45, 35, 35), Enum.Material.Basalt)
		for _, y in { 4, 9 } do
			deco(f, { Size = Vector3.new(3.2, 0.5, z1 - z0), Position = Vector3.new(x, y, (z0 + z1) / 2), Color = Color3.fromRGB(255, 100, 20), Material = Enum.Material.Neon })
		end
		for z = z0 + 4, z1 - 4, 12 do
			deco(f, { Size = Vector3.new(3.4, 4, 3.4), Position = Vector3.new(x, WALL_HEIGHT + 2, z), Color = Color3.fromRGB(35, 25, 25), Material = Enum.Material.Basalt })
		end
	end,
	-- 하늘섬: 하얀 대리석 벽 + 금 장식 + 떠 있는 수정
	Sky = function(f, x, z0, z1, side)
		wallBody(f, x, z0, z1, 12, Color3.fromRGB(245, 245, 255), Enum.Material.Marble)
		deco(f, { Size = Vector3.new(3.6, 1.2, z1 - z0), Position = Vector3.new(x, 12.4, (z0 + z1) / 2), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Foil })
		for z = z0 + 8, z1 - 8, 20 do
			local crystal = deco(f, { Size = Vector3.new(1.6, 3.2, 1.6), Color = Color3.fromRGB(150, 200, 255), Material = Enum.Material.Neon })
			crystal.CFrame = CFrame.new(x, 16, z) * CFrame.Angles(0, math.rad(45), math.rad(45))
		end
	end,
}

buildBiomeWall = function(f, biome, x, side)
	local theme = WALL_THEMES[biome.Id]
	if theme then
		theme(f, x, biome.Start, biome.End, side)
	end
end

-- 허브(시작 구역)를 감싸는 벽돌 벽
local function buildHubWalls(hub)
	local brick = Color3.fromRGB(255, 245, 230)
	local trim = Color3.fromRGB(255, 120, 150)
	local segments = {
		{ Vector3.new(0, 0, -261), Vector3.new(342, 0, 3) }, -- 뒤
		{ Vector3.new(-170, 0, -130), Vector3.new(3, 0, 262) }, -- 왼쪽
		{ Vector3.new(170, 0, -130), Vector3.new(3, 0, 262) }, -- 오른쪽
		{ Vector3.new(-121, 0, 0.5), Vector3.new(98, 0, 3) }, -- 앞 왼쪽 (던지기 길 옆)
		{ Vector3.new(121, 0, 0.5), Vector3.new(98, 0, 3) }, -- 앞 오른쪽
	}
	for _, seg in segments do
		local pos, size = seg[1], seg[2]
		part({ Name = "HubWall", Size = Vector3.new(size.X, 10, size.Z), Position = pos + Vector3.new(0, 5, 0), Color = brick, Material = Enum.Material.SmoothPlastic, Parent = hub })
		part({ Name = "HubWallStripe", Size = Vector3.new(size.X + 0.2, 2, size.Z + 0.2), Position = pos + Vector3.new(0, 5, 0), Color = Color3.fromRGB(120, 200, 255), CanCollide = false, Parent = hub })
		-- 기둥 위 동그란 장식
		local long = math.max(size.X, size.Z)
		for t = -long / 2, long / 2, 20 do
			local offset = if size.X > size.Z then Vector3.new(t, 0, 0) else Vector3.new(0, 0, t)
			part({ Name = "WallKnob", Shape = Enum.PartType.Ball, Size = Vector3.one * 3, Position = pos + offset + Vector3.new(0, 14, 0), Color = PEN_COLORS[(math.floor(t / 20) % #PEN_COLORS) + 1], CanCollide = false, Parent = hub })
			part({ Name = "WallPost", Size = Vector3.new(3.2, 13, 3.2), Position = pos + offset + Vector3.new(0, 6.5, 0), Color = Color3.new(1, 1, 1), Parent = hub })
		end
		part({ Name = "HubWallTrim", Size = Vector3.new(size.X + 0.6, 1, size.Z + 0.6), Position = pos + Vector3.new(0, 10.5, 0), Color = trim, Parent = hub })
		part({ Name = "HubWallBlock", Size = Vector3.new(size.X, 50, size.Z), Position = pos + Vector3.new(0, 38, 0), Transparency = 1, Parent = hub })
	end
end

local function buildField()
	local field = Instance.new("Folder")
	field.Name = "Field"
	field.Parent = mapFolder
	local half = MapService.FieldHalfWidth
	local width = half * 2
	local outer = 70 -- 길 바깥 풍경 폭
	local rng = Random.new(7)

	for _, biome in Biomes.List do
		local length = biome.End - biome.Start
		local center = (biome.Start + biome.End) / 2
		local material = Enum.Material.SmoothPlastic -- 매끈한 만화풍
		-- 던지기 길
		part({ Name = biome.Id, Size = Vector3.new(width + 4, 4, length), Position = Vector3.new(0, -2, center), Color = biome.Ground, Material = material, Parent = field })
		-- 길 가운데 살짝 밝은 줄
		deco(field, { Name = "Lane", Size = Vector3.new(24, 0.1, length), Position = Vector3.new(0, 0.05, center), Color = biome.Ground:Lerp(Color3.new(1, 1, 1), 0.18), Material = material })
		-- 길 바깥 풍경 땅 (조금 높게)
		for _, side in { -1, 1 } do
			part({ Name = "Outer", Size = Vector3.new(outer, 6, length), Position = Vector3.new(side * (half + 2 + outer / 2), -1, center), Color = biome.Ground:Lerp(Color3.new(0, 0, 0), 0.12), Material = material, Parent = field })
		end
		if biome.Id == "Sky" then
			for _ = 1, 10 do
				local side = if rng:NextNumber() < 0.5 then -1 else 1
				Props.cloud(field, Vector3.new(side * rng:NextNumber(half + 15, half + 60), rng:NextNumber(12, 30), rng:NextNumber(biome.Start, biome.End)), rng:NextNumber(1.5, 3))
			end
			Props.rainbow(field, Vector3.new(0, 0, biome.End - 30))
		end

		-- 바이옴 입구 아치
		local accent = biome.Ground:Lerp(Color3.new(0, 0, 0), 0.4)
		for _, side in { -1, 1 } do
			deco(field, { Name = "GatePillar", Size = Vector3.new(4, 26, 4), Position = Vector3.new(side * (half - 3), 13, biome.Start + 2), Color = accent, Material = Enum.Material.Wood })
			ball(field, Vector3.new(side * (half - 3), 27, biome.Start + 2), 5, biome.Ground:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.Neon)
		end
		deco(field, { Name = "GateBeam", Size = Vector3.new(width - 2, 3, 3), Position = Vector3.new(0, 24, biome.Start + 2), Color = accent, Material = Enum.Material.Wood })
		local gateText = if biome.Start == 0 then "🥕 먹이를 던져요! · 초원" else string.format("%s  %dm", biome.Name, biome.Start)
		local gateSign = sign(field, gateText, CFrame.new(0, 30, biome.Start + 2), 44, accent)
		gateSign.CanCollide = false

		-- 길 양옆 소품 (길 안쪽 가장자리 조금 + 바깥 풍경 많이)
		local placeProp = BIOME_PROPS[biome.Id]
		local count = math.floor(length / 9)
		for _ = 1, count do
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local x = side * rng:NextNumber(half + 8, half + outer - 6)
			placeProp(field, Vector3.new(x, 2, rng:NextNumber(biome.Start + 4, biome.End - 4)), rng)
		end
		for _ = 1, math.floor(length / 40) do
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			placeProp(field, Vector3.new(side * rng:NextNumber(half - 14, half - 6), 0, rng:NextNumber(biome.Start + 8, biome.End - 8)), rng)
		end
	end

	-- 길 양옆 투명 충돌벽 (높게) + 바이옴별 장식 벽
	local total = Biomes.MaxDistance
	for _, side in { -1, 1 } do
		part({ Name = "Wall", Size = Vector3.new(2, 60, total + 4), Position = Vector3.new(side * (half + 1), 30, total / 2), Transparency = 1, Parent = field })
	end
	for _, biome in Biomes.List do
		for _, side in { -1, 1 } do
			buildBiomeWall(field, biome, side * (half + 1.5), side)
		end
	end
	-- 끝 벽 (하늘섬 스타일)
	part({ Name = "EndWall", Size = Vector3.new(width + 8, 60, 2), Position = Vector3.new(0, 30, total + 2), Transparency = 1, Parent = field })
	deco(field, { Name = "EndWallDeco", Size = Vector3.new(width + 8, 18, 3), Position = Vector3.new(0, 9, total + 2.5), Color = Color3.fromRGB(245, 245, 255), Material = Enum.Material.Marble })
	deco(field, { Name = "EndWallTrim", Size = Vector3.new(width + 9, 1.4, 3.6), Position = Vector3.new(0, 18, total + 2.5), Color = Color3.fromRGB(255, 205, 60), Material = Enum.Material.Foil })

	-- 50m 마다 거리 줄, 100m 마다 큰 숫자
	for d = 50, total - 1, 50 do
		deco(field, { Name = "Marker", Size = Vector3.new(width, 0.12, if d % 100 == 0 then 1.2 else 0.5), Position = Vector3.new(0, 0.08, d), Color = Color3.new(1, 1, 1), Transparency = if d % 100 == 0 then 0.2 else 0.55, Material = Enum.Material.Neon })
		if d % 100 == 0 then
			groundText(field, d .. "m", Vector3.new(0, 0.12, d + 6), 22)
		end
	end
end

function MapService.InThrowZone(position: Vector3): boolean
	local zone = MapService.ThrowZone
	return position.Z >= zone.MinZ and position.Z <= zone.MaxZ and math.abs(position.X) <= zone.HalfWidth
end

-- 우리 위에는 주인 이름만 (빈 우리면 안 보임), 앞 팻말에는 주인 / 빈 우리
function MapService.SetPlotOwner(plot, player: Player?)
	if player then
		plot.NameLabel.Text = player.DisplayName
		plot.NameLabel.Parent.Enabled = true
		setSignText(plot.Plaque, player.DisplayName .. "의 우리")
	else
		plot.NameLabel.Text = ""
		plot.NameLabel.Parent.Enabled = false
		setSignText(plot.Plaque, "빈 우리")
	end
end

MapService.SetSignText = setSignText

function MapService.GetPlots()
	return plots
end

function MapService.GetPlot(player: Player)
	for _, plot in plots do
		if plot.Owner == player then
			return plot
		end
	end
	return nil
end

function MapService.OnPlotClicked(callback)
	table.insert(plotClickCallbacks, callback)
end

function MapService.TeleportTo(player: Player, position: Vector3)
	local character = player.Character
	if character and character.PrimaryPart then
		character:PivotTo(CFrame.new(position + Vector3.new(0, 2, 0)))
	end
end

function MapService.Init(services)
	S = services
	mapFolder = workspace:FindFirstChild("Map")
	if mapFolder then
		mapFolder:Destroy()
	end
	mapFolder = Instance.new("Folder")
	mapFolder.Name = "Map"
	mapFolder.Parent = workspace
	-- 기본 Baseplate 가 있으면 치운다
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	buildHub()
	buildHubWalls(mapFolder:FindFirstChild("Hub"))
	buildField()
	-- 밝고 쨍한 만화풍 조명
	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 13
	Lighting.Brightness = 3
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 180)
	Lighting.Ambient = Color3.fromRGB(120, 120, 130)
	Lighting.GlobalShadows = true
	if not Lighting:FindFirstChild("CartoonColor") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "CartoonColor"
		cc.Saturation = 0.25
		cc.Contrast = 0.05
		cc.Brightness = 0.03
		cc.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.25
		atmosphere.Haze = 0.5
		atmosphere.Color = Color3.fromRGB(200, 225, 255)
		atmosphere.Decay = Color3.fromRGB(150, 190, 255)
		atmosphere.Parent = Lighting
	end
end

function MapService.Start()
	S.DataService.OnLoaded(function(player)
		for _, plot in plots do
			if not plot.Owner then
				plot.Owner = player
				plot.Floor:SetAttribute("OwnerUserId", player.UserId)
				MapService.SetPlotOwner(plot, player)
				break
			end
		end
		if S.PenService then
			S.PenService.Render(player)
		end
		if S.GymService then
			S.GymService.Render(player)
		end
	end)
	S.DataService.OnRemoving(function(player)
		local plot = MapService.GetPlot(player)
		if plot then
			plot.Owner = nil
			plot.Floor:SetAttribute("OwnerUserId", nil)
			plot.AnimalsFolder:ClearAllChildren()
			MapService.SetPlotOwner(plot, nil)
			if S.GymService then
				S.GymService.RenderPlot(plot)
			end
		end
	end)
end

return MapService
