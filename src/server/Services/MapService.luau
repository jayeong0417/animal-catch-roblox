--!nocheck
-- 맵을 파트로 자동 생성한다 (레고 스터드 재질, 심플한 구성).
-- 좌표 정리:
--   시작 구역(스폰, 상점, 우리 5개 + 개인 운동기구, 경기장): z = -155 ~ 0, x = -100 ~ 100
--   던지기 선: z = 0 (하얀 선). 선 앞 z = -20 ~ 3 에서 던질 수 있다
--   던지기 길(바이옴): z = 0 ~ 440, x = -35 ~ 35. 거리 = z 좌표
--   맵 둘레는 거대한 흙 절벽(위에 풀)으로 감싼다
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Lego = require(Shared.Lego)

local MapService = {}
local S

MapService.FieldHalfWidth = 35
MapService.ThrowZone = { MinZ = -20, MaxZ = 3, HalfWidth = 37 }
MapService.Points = {
	Spawn = Vector3.new(0, 3, -35),
	ThrowLine = Vector3.new(0, 3, -10),
	Shop = Vector3.new(70, 3, -35),
	Arena = Vector3.new(0, 3, -130),
}

local HUB_HALF_X = 100
local HUB_BACK_Z = -155
local PLOT_COUNT = 5
local PLOT_SIZE = 28
local PLOT_Z = -95
local PLOT_SPACING = 40

local GRASS = Color3.fromRGB(75, 151, 75)
local DIRT = Color3.fromRGB(124, 92, 70)
local DIRT_DARK = Color3.fromRGB(105, 76, 58)

local mapFolder
local plots = {}
local plotClickCallbacks = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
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
		Color = color or Color3.fromRGB(99, 95, 98),
		CanCollide = false,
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
		label.TextStrokeTransparency = 0.3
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

-- 거대한 흙 절벽 + 위에 풀. from/to 는 벽 안쪽 면의 시작/끝, outward 는 바깥 방향
local cliffRng = Random.new(3)
local function cliff(parent, from: Vector3, to: Vector3, outward: Vector3)
	local dir = to - from
	local length = dir.Magnitude
	local unit = dir.Unit
	local segment = 20
	local count = math.max(1, math.ceil(length / segment))
	local segLength = length / count
	for i = 0, count - 1 do
		local height = cliffRng:NextNumber(26, 36)
		local depth = cliffRng:NextNumber(18, 24)
		local center = from + unit * (segLength * (i + 0.5)) + outward * (depth / 2)
		local cf = CFrame.lookAt(center, center + unit)
		part({ Name = "Cliff", Size = Vector3.new(depth, height, segLength + 0.2), CFrame = cf + Vector3.new(0, height / 2 - 2, 0), Color = if i % 2 == 0 then DIRT else DIRT_DARK, Parent = parent })
		part({ Name = "CliffGrass", Size = Vector3.new(depth + 0.4, 2, segLength + 0.6), CFrame = cf + Vector3.new(0, height - 1, 0), Color = GRASS, Parent = parent })
	end
	-- 넘어가지 못하게 투명 벽
	local mid = (from + to) / 2 + outward * 0.5
	part({ Name = "CliffBlock", Size = Vector3.new(1, 80, length + 2), CFrame = CFrame.lookAt(mid, mid + unit) + Vector3.new(0, 40, 0), Transparency = 1, Parent = parent })
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = mapFolder

	part({ Name = "Ground", Size = Vector3.new(HUB_HALF_X * 2, 4, -HUB_BACK_Z + 1), Position = Vector3.new(0, -2, HUB_BACK_Z / 2 + 0.5), Color = GRASS, Parent = hub })

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, -35)
	spawn.Color = Color3.fromRGB(163, 162, 165)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = hub

	-- 던지기 선과 구역
	part({ Name = "ThrowZone", Size = Vector3.new(74, 0.2, 20), Position = Vector3.new(0, 0.1, -10), Color = Color3.fromRGB(245, 205, 48), CanCollide = false, Parent = hub })
	part({ Name = "ThrowLine", Size = Vector3.new(74, 0.4, 2), Position = Vector3.new(0, 0.2, -1), Color = Color3.new(1, 1, 1), CanCollide = false, Parent = hub })

	-- 먹이 상점
	local shop = Instance.new("Model")
	shop.Name = "Shop"
	shop.Parent = hub
	part({ Name = "Counter", Size = Vector3.new(16, 4, 4), Position = Vector3.new(70, 2, -40), Color = Color3.fromRGB(160, 95, 53), Parent = shop })
	for _, x in { -7.5, 7.5 } do
		part({ Name = "Pole", Size = Vector3.new(1, 10, 1), Position = Vector3.new(70 + x, 5, -42), Color = Color3.fromRGB(160, 95, 53), Parent = shop })
	end
	part({ Name = "Roof", Size = Vector3.new(18, 1, 8), Position = Vector3.new(70, 10.5, -41), Color = Color3.fromRGB(196, 40, 28), Parent = shop })
	sign(shop, "먹이 상점", CFrame.new(70, 13, -37), 14, Color3.fromRGB(218, 133, 65))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(70, 3, -36), Transparency = 1, CanCollide = false, Parent = shop }), "ShopPrompt", "상점 열기", "먹이 상점")

	-- 경기장
	local arena = Instance.new("Model")
	arena.Name = "Arena"
	arena.Parent = hub
	part({ Name = "Floor", Size = Vector3.new(44, 1, 30), Position = Vector3.new(0, 0.5, -132), Color = Color3.fromRGB(215, 197, 154), Parent = arena })
	for _, x in { -22, 22 } do
		part({ Name = "Rope", Size = Vector3.new(1, 3, 30), Position = Vector3.new(x, 2.5, -132), Color = Color3.fromRGB(196, 40, 28), Parent = arena })
	end
	part({ Name = "Rope", Size = Vector3.new(44, 3, 1), Position = Vector3.new(0, 2.5, -147), Color = Color3.fromRGB(196, 40, 28), Parent = arena })
	sign(arena, "경기장", CFrame.new(0, 10, -146), 16, Color3.fromRGB(107, 50, 124))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(0, 3, -125), Transparency = 1, CanCollide = false, Parent = arena }), "ArenaPrompt", "대결하기", "경기장")

	-- 우리 5개
	for i = 1, PLOT_COUNT do
		local x = -PLOT_SPACING * (PLOT_COUNT - 1) / 2 + (i - 1) * PLOT_SPACING
		local half = PLOT_SIZE / 2
		local model = Instance.new("Model")
		model.Name = "Pen" .. i
		model.Parent = hub
		local floorPart = part({ Name = "PenFloor", Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE), Position = Vector3.new(x, 0.5, PLOT_Z), Color = Color3.fromRGB(161, 196, 140), Parent = model })
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 80
		click.Parent = floorPart
		local fence = Color3.fromRGB(160, 95, 53)
		part({ Name = "Fence", Size = Vector3.new(PLOT_SIZE, 3, 1), Position = Vector3.new(x, 2.5, PLOT_Z - half), Color = fence, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x - half, 2.5, PLOT_Z), Color = fence, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x + half, 2.5, PLOT_Z), Color = fence, Parent = model })
		for _, side in { -1, 1 } do
			part({ Name = "Fence", Size = Vector3.new(half - 4, 3, 1), Position = Vector3.new(x + side * (half / 2 + 2), 2.5, PLOT_Z + half), Color = fence, Parent = model })
		end

		-- 우리 위 이름표 (주인 이름만, 빈 우리면 숨김)
		local nameAnchor = part({ Name = "NameAnchor", Size = Vector3.new(1, 1, 1), Position = Vector3.new(x, 22, PLOT_Z), Transparency = 1, CanCollide = false, CanQuery = false, Parent = model })
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.fromOffset(160, 28)
		billboard.MaxDistance = 200
		billboard.Enabled = false
		billboard.Parent = nameAnchor
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.fromScale(1, 1)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.3
		nameLabel.Text = ""
		nameLabel.Parent = billboard
		-- 우리 앞 작은 팻말
		local plaque = sign(model, "빈 우리", CFrame.new(x - half / 2 - 2, 4.6, PLOT_Z + half + 0.8), 7, Color3.fromRGB(99, 95, 98))

		-- 개인 운동기구 자리 (앞 왼쪽) + 업그레이드 표지판·버튼 (앞 오른쪽)
		local equipCenter = Vector3.new(x - 8, 0, PLOT_Z + half + 10)
		local equipFolder = Instance.new("Folder")
		equipFolder.Name = "Equipment"
		equipFolder.Parent = model
		local trainPart = part({ Name = "TrainSpot", Size = Vector3.new(6, 4, 6), Position = equipCenter + Vector3.new(0, 2, 0), Transparency = 1, CanCollide = false, Parent = model })
		local trainPrompt = prompt(trainPart, "TrainPrompt", "운동하기", "운동기구")
		trainPrompt.MaxActivationDistance = 12
		local upgradeSign = sign(model, "", CFrame.new(x + 9, 6, equipCenter.Z), 10, Color3.fromRGB(27, 42, 53))
		upgradeSign.Size = Vector3.new(10, 6, 0.6)
		for _, gui in upgradeSign:GetChildren() do
			if gui:IsA("SurfaceGui") then
				gui.CanvasSize = Vector2.new(400, 240)
			end
		end
		for _, px in { x + 5, x + 13 } do
			part({ Name = "SignLeg", Size = Vector3.new(0.6, 3, 0.6), Position = Vector3.new(px, 1.5, equipCenter.Z), Color = Color3.fromRGB(99, 95, 98), Parent = model })
		end
		local upgradeButton = part({ Name = "UpgradeButton", Size = Vector3.new(6, 1.4, 2.4), Position = Vector3.new(x + 9, 0.7, equipCenter.Z + 2.6), Color = Color3.fromRGB(75, 151, 75), Parent = model })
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
			label.Text = "업그레이드"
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

	-- 시작 구역 둘레 흙 절벽 (앞쪽은 던지기 길 자리만 비움)
	local fx = MapService.FieldHalfWidth
	cliff(hub, Vector3.new(-HUB_HALF_X, 0, HUB_BACK_Z), Vector3.new(HUB_HALF_X, 0, HUB_BACK_Z), Vector3.new(0, 0, -1))
	cliff(hub, Vector3.new(-HUB_HALF_X, 0, HUB_BACK_Z), Vector3.new(-HUB_HALF_X, 0, 0), Vector3.new(-1, 0, 0))
	cliff(hub, Vector3.new(HUB_HALF_X, 0, HUB_BACK_Z), Vector3.new(HUB_HALF_X, 0, 0), Vector3.new(1, 0, 0))
	cliff(hub, Vector3.new(-HUB_HALF_X - 20, 0, 0), Vector3.new(-fx, 0, 0), Vector3.new(0, 0, 1))
	cliff(hub, Vector3.new(fx, 0, 0), Vector3.new(HUB_HALF_X + 20, 0, 0), Vector3.new(0, 0, 1))
end

local function groundText(parent, text, position, width)
	local p = part({ Name = "DistanceText", Size = Vector3.new(width, 0.2, width * 0.35), Position = position, Transparency = 1, CanCollide = false, CanQuery = false, Parent = parent })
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
	label.TextTransparency = 0.2
	label.TextStrokeTransparency = 0.5
	label.Rotation = 180 -- 던지기 선 쪽에서 바르게 보이도록
	label.Text = text
	label.Parent = gui
end

local function buildField()
	local field = Instance.new("Folder")
	field.Name = "Field"
	field.Parent = mapFolder
	local half = MapService.FieldHalfWidth
	local width = half * 2
	local total = Biomes.MaxDistance

	for _, biome in Biomes.List do
		local length = biome.End - biome.Start
		-- 바이옴마다 땅 색만 다르게 (초원은 풀색)
		part({ Name = biome.Id, Size = Vector3.new(width + 4, 4, length), Position = Vector3.new(0, -2, (biome.Start + biome.End) / 2), Color = biome.Ground, Parent = field })
		-- 바이옴 시작 표지판 (왼쪽 절벽 앞)
		local board = sign(field, string.format("%s %dm", biome.Name, biome.Start), CFrame.new(-half + 6, 7, biome.Start + 2), 12, Color3.fromRGB(99, 95, 98))
		board.Name = "BiomeSign"
		part({ Name = "SignPost", Size = Vector3.new(0.8, 6, 0.8), Position = Vector3.new(-half + 6, 3, biome.Start + 2), Color = Color3.fromRGB(99, 95, 98), CanCollide = false, Parent = field })
	end

	-- 길 양옆, 끝 흙 절벽
	cliff(field, Vector3.new(-half, 0, 0), Vector3.new(-half, 0, total), Vector3.new(-1, 0, 0))
	cliff(field, Vector3.new(half, 0, 0), Vector3.new(half, 0, total), Vector3.new(1, 0, 0))
	cliff(field, Vector3.new(-half - 20, 0, total), Vector3.new(half + 20, 0, total), Vector3.new(0, 0, 1))

	-- 50m 마다 거리 줄
	for d = 50, total - 1, 50 do
		part({ Name = "Marker", Size = Vector3.new(width, 0.12, 0.8), Position = Vector3.new(0, 0.06, d), Color = Color3.new(1, 1, 1), Transparency = 0.3, CanCollide = false, CanQuery = false, Parent = field })
		groundText(field, d .. "m", Vector3.new(0, 0.12, d + 4), 14)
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
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	buildHub()
	buildField()
	Lego.Apply(mapFolder)

	local Lighting = game:GetService("Lighting")
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 140)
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
