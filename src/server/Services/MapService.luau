--!nocheck
-- 임시 맵을 파트로 자동 생성한다. (나중에 직접 만든 맵으로 바꿔도 됨)
-- 좌표 정리:
--   허브(스폰, 체육관, 상점, 우리, 경기장): z = -260 ~ 0
--   던지기 선: z = 0 (하얀 선). 선 앞 z = -30 ~ 3 에서 던질 수 있다
--   들판(바이옴): z = 0 ~ 1300, x = -70 ~ 70. 거리 = z 좌표
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Remotes = require(Shared.Remotes)

local MapService = {}
local S

MapService.FieldHalfWidth = 70
MapService.ThrowZone = { MinZ = -30, MaxZ = 3, HalfWidth = 72 }
MapService.Points = {
	Spawn = Vector3.new(0, 3, -45),
	ThrowLine = Vector3.new(0, 3, -12),
	Gym = Vector3.new(-110, 3, -40),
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

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = mapFolder

	part({ Name = "HubGround", Size = Vector3.new(340, 4, 262), Position = Vector3.new(0, -2, -130), Color = Color3.fromRGB(120, 190, 100), Material = Enum.Material.Grass, Parent = hub })

	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, -45)
	spawn.Color = Color3.fromRGB(255, 220, 120)
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.TopSurface = Enum.SurfaceType.Smooth
	spawn.Parent = hub

	-- 던지기 선과 구역 표시
	part({ Name = "ThrowLine", Size = Vector3.new(144, 0.3, 2), Position = Vector3.new(0, 0.15, -1), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, CanCollide = false, Parent = hub })
	part({ Name = "ThrowZone", Size = Vector3.new(144, 0.2, 30), Position = Vector3.new(0, 0.1, -16), Color = Color3.fromRGB(255, 245, 200), Transparency = 0.5, CanCollide = false, Parent = hub })
	sign(hub, "🥕 여기서 먹이를 던져요!", CFrame.new(0, 32, -2), 40, Color3.fromRGB(230, 120, 40))

	-- 체육관
	local gym = Instance.new("Model")
	gym.Name = "Gym"
	gym.Parent = hub
	part({ Name = "Floor", Size = Vector3.new(44, 1, 40), Position = Vector3.new(-110, 0.5, -55), Color = Color3.fromRGB(90, 90, 110), Parent = gym })
	for i = 0, 3 do
		part({ Name = "Bar", Size = Vector3.new(8, 0.6, 0.6), Position = Vector3.new(-125 + i * 10, 4, -65), Color = Color3.fromRGB(60, 60, 60), Parent = gym })
		for _, side in { -1, 1 } do
			local weight = part({ Name = "Weight", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 3, 3), Position = Vector3.new(-125 + i * 10 + side * 4, 4, -65), Color = Color3.fromRGB(30, 30, 30), Parent = gym })
			weight.CFrame = CFrame.new(weight.Position)
		end
	end
	local gymSign = sign(gym, "💪 체육관", CFrame.new(-110, 14, -40), 24, Color3.fromRGB(200, 50, 50))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(-110, 3, -45), Transparency = 1, CanCollide = false, Parent = gym }), "GymPrompt", "운동기구 보기", "체육관")
	gymSign.Name = "GymSign"

	-- 먹이 상점
	local shop = Instance.new("Model")
	shop.Name = "Shop"
	shop.Parent = hub
	part({ Name = "Counter", Size = Vector3.new(24, 4, 6), Position = Vector3.new(110, 2, -55), Color = Color3.fromRGB(170, 110, 60), Parent = shop })
	part({ Name = "Roof", Size = Vector3.new(28, 1, 14), Position = Vector3.new(110, 12, -55), Color = Color3.fromRGB(240, 80, 80), Parent = shop })
	for _, x in { -12, 12 } do
		part({ Name = "Pole", Size = Vector3.new(1, 11, 1), Position = Vector3.new(110 + x, 6, -55), Color = Color3.fromRGB(240, 240, 240), Parent = shop })
	end
	sign(shop, "🥕 먹이 상점", CFrame.new(110, 15, -48), 24, Color3.fromRGB(240, 140, 40))
	prompt(part({ Name = "PromptPart", Size = Vector3.new(4, 4, 4), Position = Vector3.new(110, 3, -50), Transparency = 1, CanCollide = false, Parent = shop }), "ShopPrompt", "상점 열기", "먹이 상점")

	-- 경기장
	local arena = Instance.new("Model")
	arena.Name = "Arena"
	arena.Parent = hub
	local floor = part({ Name = "Floor", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 64, 64), Color = Color3.fromRGB(200, 170, 120), Material = Enum.Material.Sand, Parent = arena })
	floor.CFrame = CFrame.new(0, 0.5, -215) * CFrame.Angles(0, 0, math.rad(90))
	part({ Name = "Center", Size = Vector3.new(16, 0.2, 2), Position = Vector3.new(0, 1.05, -215), Color = Color3.new(1, 1, 1), Material = Enum.Material.Neon, CanCollide = false, Parent = arena })
	sign(arena, "⚔️ 경기장", CFrame.new(0, 18, -184), 30, Color3.fromRGB(150, 40, 200))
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
			Color = Color3.fromRGB(190, 160, 110),
			Material = Enum.Material.WoodPlanks,
			Parent = model,
		})
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance = 80
		click.Parent = floorPart
		local fenceColor = Color3.fromRGB(140, 90, 50)
		local half = PLOT_SIZE / 2
		part({ Name = "Fence", Size = Vector3.new(PLOT_SIZE, 3, 1), Position = Vector3.new(x, 2.5, PLOT_Z - half), Color = fenceColor, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x - half, 2.5, PLOT_Z), Color = fenceColor, Parent = model })
		part({ Name = "Fence", Size = Vector3.new(1, 3, PLOT_SIZE), Position = Vector3.new(x + half, 2.5, PLOT_Z), Color = fenceColor, Parent = model })
		for _, side in { -1, 1 } do
			part({ Name = "Fence", Size = Vector3.new(10, 3, 1), Position = Vector3.new(x + side * 11, 2.5, PLOT_Z + half), Color = fenceColor, Parent = model })
		end
		local board = sign(model, "빈 우리", CFrame.new(x, 9, PLOT_Z + half + 1), 22, Color3.fromRGB(90, 60, 40))
		local animals = Instance.new("Folder")
		animals.Name = "Animals"
		animals.Parent = model

		local plot = {
			Index = i,
			Model = model,
			Floor = floorPart,
			Sign = board,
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

local function buildField()
	local field = Instance.new("Folder")
	field.Name = "Field"
	field.Parent = mapFolder
	local width = MapService.FieldHalfWidth * 2
	local rng = Random.new(7)

	for _, biome in Biomes.List do
		local length = biome.End - biome.Start
		local center = (biome.Start + biome.End) / 2
		part({
			Name = biome.Id,
			Size = Vector3.new(width + 4, 4, length),
			Position = Vector3.new(0, -2, center),
			Color = biome.Ground,
			Material = if biome.Id == "Snow" then Enum.Material.Snow elseif biome.Id == "Desert" then Enum.Material.Sand elseif biome.Id == "Volcano" then Enum.Material.Basalt else Enum.Material.Grass,
			Parent = field,
		})
		-- 바이옴 표지판 (아치)
		local archColor = biome.Ground:Lerp(Color3.new(0, 0, 0), 0.35)
		part({ Name = "ArchL", Size = Vector3.new(2, 16, 2), Position = Vector3.new(-MapService.FieldHalfWidth + 2, 8, biome.Start + 1), Color = archColor, CanCollide = false, Parent = field })
		part({ Name = "ArchR", Size = Vector3.new(2, 16, 2), Position = Vector3.new(MapService.FieldHalfWidth - 2, 8, biome.Start + 1), Color = archColor, CanCollide = false, Parent = field })
		sign(field, string.format("%s  (%dm~)", biome.Name, biome.Start), CFrame.new(0, 18, biome.Start + 1), 46, archColor)

		-- 장식 (나무/바위 느낌의 블록)
		for _ = 1, 14 do
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			local size = rng:NextNumber(3, 7)
			part({
				Name = "Deco",
				Size = Vector3.new(size, size * rng:NextNumber(1, 2.2), size),
				Position = Vector3.new(side * rng:NextNumber(45, 66), size, rng:NextNumber(biome.Start + 6, biome.End - 6)),
				Color = biome.Ground:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0.2, 0.5)),
				CanCollide = false,
				Parent = field,
			})
		end
	end

	-- 옆 벽과 끝 벽 (반투명)
	local total = Biomes.MaxDistance
	for _, side in { -1, 1 } do
		part({ Name = "Wall", Size = Vector3.new(2, 30, total + 4), Position = Vector3.new(side * (MapService.FieldHalfWidth + 3), 15, total / 2), Transparency = 0.85, Color = Color3.fromRGB(180, 220, 255), Parent = field })
	end
	part({ Name = "EndWall", Size = Vector3.new(MapService.FieldHalfWidth * 2 + 8, 30, 2), Position = Vector3.new(0, 15, total + 2), Transparency = 0.85, Color = Color3.fromRGB(180, 220, 255), Parent = field })

	-- 100m 마다 거리 표시
	for d = 100, total - 1, 100 do
		part({ Name = "Marker", Size = Vector3.new(width, 0.2, 0.6), Position = Vector3.new(0, 0.1, d), Color = Color3.new(1, 1, 1), Transparency = 0.5, CanCollide = false, Parent = field })
	end
end

function MapService.InThrowZone(position: Vector3): boolean
	local zone = MapService.ThrowZone
	return position.Z >= zone.MinZ and position.Z <= zone.MaxZ and math.abs(position.X) <= zone.HalfWidth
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
	buildField()
end

function MapService.Start()
	S.DataService.OnLoaded(function(player)
		for _, plot in plots do
			if not plot.Owner then
				plot.Owner = player
				plot.Floor:SetAttribute("OwnerUserId", player.UserId)
				setSignText(plot.Sign, player.DisplayName .. "의 우리")
				break
			end
		end
		if S.PenService then
			S.PenService.Render(player)
		end
	end)
	S.DataService.OnRemoving(function(player)
		local plot = MapService.GetPlot(player)
		if plot then
			plot.Owner = nil
			plot.Floor:SetAttribute("OwnerUserId", nil)
			plot.AnimalsFolder:ClearAllChildren()
			setSignText(plot.Sign, "빈 우리")
		end
	end)

	Remotes.Get("Teleport").OnServerEvent:Connect(function(player, where)
		if not S.PlayerState.Cooldown(player, "Teleport", 1.5) then
			return
		end
		if S.PlayerState.Get(player).Training then
			S.DataService.Notify(player, "운동을 먼저 멈춰주세요!", "error")
			return
		end
		if where == "Home" then
			local plot = MapService.GetPlot(player)
			if plot then
				MapService.TeleportTo(player, plot.Front)
			end
		elseif typeof(where) == "string" and MapService.Points[where] then
			MapService.TeleportTo(player, MapService.Points[where])
		end
	end)
end

return MapService
