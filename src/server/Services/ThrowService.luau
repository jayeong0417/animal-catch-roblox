--!nocheck
-- 먹이 던지기 -> 동물 등장 -> 도망가는 동물 잡기.
-- 다른 플레이어도 잡을 수(가로챌 수) 있지만, 남의 동물 근처에서는 속도가 느려진다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Foods = require(Shared.Foods)
local Gym = require(Shared.Gym)
local Rarities = require(Shared.Rarities)
local Remotes = require(Shared.Remotes)
local AnimalModel = require(Shared.AnimalModel)

local ThrowService = {}
local S

ThrowService.SlowRadius = 40 -- 남의 동물과 이 거리 안이면 느려짐
ThrowService.FleeRadius = 45 -- 플레이어가 이 거리 안에 오면 도망
ThrowService.RunSeconds = 3.5 -- 이만큼 달리면
ThrowService.RestSeconds = 1.1 -- 이만큼 쉰다 (지쳐서)
ThrowService.AnnounceRarity = 6 -- 이 등급 이상이 나오면 모두에게 알림
ThrowService.ReturnDelay = 2.5 -- 추격이 끝나고 던지기 선으로 돌아가기까지 (초)
ThrowService.LineZ = 1 -- 하얀 선. 먹이를 던진 뒤에만 넘을 수 있다

local rng = Random.new()
local wildFolder
local wilds = {} -- 활동 중인 야생 동물 목록

local function timeLimit(distance: number, rarity: number): number
	-- 멀리 갈수록 달려가는 시간이 필요하니 더 길게
	return math.floor(20 + distance / 15 + rarity * 2)
end

local function despawn(wild)
	local index = table.find(wilds, wild)
	if index then
		table.remove(wilds, index)
	end
	if wild.Model then
		wild.Model:Destroy()
	end
	local state = wild.Owner and S.PlayerState.Get(wild.Owner)
	if state and state.Active == wild then
		state.Active = nil
	end
end

-- 추격이 끝나면 잠시 뒤 던지기 선으로 돌려보낸다 (긴 길을 걸어오지 않게)
local function returnToLine(player: Player)
	task.delay(ThrowService.ReturnDelay, function()
		if not player.Parent or S.PlayerState.Get(player).Active then
			return
		end
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp.Position.Z > 1 then
			S.MapService.TeleportTo(player, S.MapService.Points.ThrowLine)
		end
	end)
end

local function endChase(wild, result: string, catcher: Player?)
	despawn(wild)
	local owner = wild.Owner
	if owner and owner.Parent then
		returnToLine(owner)
	end
	if owner and owner.Parent then
		Remotes.Get("ChaseEnd"):FireClient(owner, {
			Result = result,
			AnimalId = wild.Animal.Id,
			By = catcher and catcher.DisplayName or nil,
		})
	end
end

local function spawnWild(owner: Player, animal, biome, position: Vector3)
	local model = AnimalModel.Build(animal, true)
	model.Name = "Wild_" .. owner.UserId
	model:SetAttribute("OwnerUserId", owner.UserId)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local _, size = model:GetBoundingBox()
	local wild = {
		Owner = owner,
		Animal = animal,
		Biome = biome,
		Model = model,
		Height = size.Y / 2,
		CatchRadius = 5 + math.max(size.X, size.Z) / 2,
		Position = Vector3.new(position.X, 0, position.Z),
		Direction = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit,
		Speed = animal.Speed,
		RunTime = 0,
		RestUntil = 0,
		WanderChange = 0,
		EndTime = workspace:GetServerTimeNow() + timeLimit(position.Z, animal.Rarity),
	}
	model:PivotTo(CFrame.new(wild.Position + Vector3.new(0, wild.Height, 0)))
	model.Parent = wildFolder
	table.insert(wilds, wild)
	S.PlayerState.Get(owner).Active = wild

	Remotes.Get("ChaseStart"):FireClient(owner, {
		AnimalId = animal.Id,
		Model = model,
		EndTime = wild.EndTime,
		Distance = position.Z,
		BiomeName = biome.Name,
	})
	if animal.Rarity >= ThrowService.AnnounceRarity then
		local rarity = Rarities.List[animal.Rarity]
		S.DataService.NotifyAll(string.format("✨ %s님이 %s 등급 [%s]을(를) 불러냈어요! (%s)", owner.DisplayName, rarity.Name, animal.Name, biome.Name), "rare")
	end
end

local function onThrow(player: Player, power)
	local data = S.DataService.Get(player)
	local state = S.PlayerState.Get(player)
	if not data or typeof(power) ~= "number" or power ~= power then
		return
	end
	if not S.PlayerState.Cooldown(player, "Throw", 1) then
		return
	end
	if state.Active then
		S.DataService.Notify(player, "이미 나온 동물을 먼저 잡아야 해요!", "error")
		return
	end
	if state.Training then
		S.DataService.Notify(player, "운동을 먼저 멈춰주세요!", "error")
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not hrp or not humanoid or humanoid.Health <= 0 then
		return
	end
	if not S.MapService.InThrowZone(hrp.Position) then
		S.DataService.Notify(player, "하얀 던지기 선 앞에서만 던질 수 있어요!", "error")
		return
	end
	if not S.PenService.CanAdd(player) then
		S.DataService.Notify(player, "가방이 꽉 찼어요! 동물을 우리에 넣거나 놓아주세요.", "error")
		return
	end

	local food = Foods.Get(data.EquippedFood) or Foods.Get(Foods.Default)
	if not Foods.Owns(data, food.Id) then
		data.EquippedFood = Foods.Default
		food = Foods.Get(Foods.Default)
	end

	power = math.clamp(power, 0.05, 1)
	local distance = math.clamp(Gym.MaxDistance(data.Strength) * power, 6, Biomes.MaxDistance - 4)
	local look = hrp.CFrame.LookVector
	local half = S.MapService.FieldHalfWidth - 8
	local landing = Vector3.new(math.clamp(hrp.Position.X + look.X * distance * 0.3, -half, half), 0, distance)
	local biome = Biomes.ForDistance(distance)
	local luck = S.PlayerState.Luck(player, data)
	local animal = Biomes.Roll(biome, luck, rng)

	state.Active = { Pending = true } -- 먹이가 날아가는 동안 다시 못 던지게
	S.DataService.Dirty(player)

	local start = hrp.Position + Vector3.new(0, 2, 0)
	local flightTime = 0.8 + distance / 500
	Remotes.Get("ThrowFx"):FireAllClients({
		Start = start,
		Finish = landing + Vector3.new(0, 0.5, 0),
		FoodId = food.Id,
		Duration = flightTime,
		Thrower = player,
	})

	task.delay(flightTime, function()
		if not player.Parent then
			return
		end
		state.Active = nil
		spawnWild(player, animal, biome, landing)
	end)
end

local function nearestPlayer(position: Vector3)
	local best, bestDistance = nil, math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if hrp and humanoid and humanoid.Health > 0 then
			local flat = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
			local d = (flat - position).Magnitude
			if d < bestDistance then
				best, bestDistance = player, d
			end
		end
	end
	return best, bestDistance
end

local function tryCatch(wild): boolean
	-- 가까이 있는 플레이어 중 가방에 자리가 있는 사람이 잡는다 (주인 우선)
	local candidates = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if hrp and humanoid and humanoid.Health > 0 then
			local flat = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
			if (flat - wild.Position).Magnitude <= wild.CatchRadius and math.abs(hrp.Position.Y - wild.Height) < 12 then
				table.insert(candidates, player)
			end
		end
	end
	if #candidates == 0 then
		return false
	end
	table.sort(candidates, function(a, b)
		return a == wild.Owner and b ~= wild.Owner
	end)
	for _, catcher in candidates do
		if S.PenService.CanAdd(catcher) and S.PenService.AddAnimal(catcher, wild.Animal.Id) then
			local rarity = Rarities.List[wild.Animal.Rarity]
			if catcher == wild.Owner then
				S.DataService.Notify(catcher, string.format("🎉 %s [%s] 잡았다!", wild.Animal.Name, rarity.Name), "success")
				endChase(wild, "caught", catcher)
			else
				S.DataService.Notify(catcher, string.format("😎 %s님의 %s [%s]을(를) 가로챘어요!", wild.Owner.DisplayName, wild.Animal.Name, rarity.Name), "success")
				endChase(wild, "stolen", catcher)
			end
			return true
		end
	end
	return false
end

local function step(dt: number)
	local now = workspace:GetServerTimeNow()
	for i = #wilds, 1, -1 do
		local wild = wilds[i]
		if not wild.Owner.Parent then
			despawn(wild)
			continue
		end
		if now >= wild.EndTime then
			endChase(wild, "escaped")
			continue
		end
		if tryCatch(wild) then
			continue
		end

		local chaser, chaserDistance = nearestPlayer(wild.Position)
		local speed
		if now < wild.RestUntil then
			speed = 0
		elseif chaser and chaserDistance < ThrowService.FleeRadius then
			local hrp = chaser.Character.HumanoidRootPart
			local away = wild.Position - Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
			if away.Magnitude > 0.1 then
				local jitter = Vector3.new(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35))
				local desired = (away.Unit + jitter).Unit
				wild.Direction = wild.Direction:Lerp(desired, math.min(1, dt * 6))
				if wild.Direction.Magnitude > 0.01 then
					wild.Direction = wild.Direction.Unit
				end
			end
			speed = wild.Speed
			wild.RunTime += dt
			if wild.RunTime >= ThrowService.RunSeconds then
				wild.RunTime = 0
				wild.RestUntil = now + ThrowService.RestSeconds
			end
		else
			-- 아무도 없으면 천천히 돌아다님
			wild.WanderChange -= dt
			if wild.WanderChange <= 0 then
				wild.WanderChange = rng:NextNumber(1.5, 3)
				wild.Direction = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
			end
			speed = wild.Speed * 0.3
		end

		-- 자기 바이옴 안에서만 움직인다
		local half = S.MapService.FieldHalfWidth - 3
		local nextPos = wild.Position + wild.Direction * speed * dt
		local clamped = Vector3.new(
			math.clamp(nextPos.X, -half, half),
			0,
			math.clamp(nextPos.Z, wild.Biome.Start + 3, wild.Biome.End - 3)
		)
		if clamped.X ~= nextPos.X then
			wild.Direction = Vector3.new(-wild.Direction.X, 0, wild.Direction.Z)
		end
		if clamped.Z ~= nextPos.Z then
			wild.Direction = Vector3.new(wild.Direction.X, 0, -wild.Direction.Z)
		end
		wild.Position = clamped

		local bob = if speed > 0 then math.abs(math.sin(now * 12)) * 0.6 else 0
		local facing = if wild.Direction.Magnitude > 0.01 then wild.Direction else Vector3.new(0, 0, 1)
		local pos = wild.Position + Vector3.new(0, wild.Height + bob, 0)
		wild.Model:PivotTo(CFrame.lookAt(pos, pos + facing))
	end
end

-- 하얀 선은 먹이를 던진 뒤에만 넘을 수 있다 (클라이언트 벽 + 서버 확인)
local function checkLine(player, hrp)
	local state = S.PlayerState.Get(player)
	local z = hrp.Position.Z
	local crossed = z > ThrowService.LineZ and (state.LastZ or -100) <= ThrowService.LineZ
	if crossed and not state.Active then
		S.MapService.TeleportTo(player, S.MapService.Points.ThrowLine)
		S.DataService.Notify(player, "먹이를 던진 다음에 하얀 선을 넘을 수 있어요!", "error")
		z = S.MapService.Points.ThrowLine.Z
	end
	state.LastZ = z
end

-- 남의 동물 근처에 있으면 느려지게
local function updateSlow()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp then
			checkLine(player, hrp)
		end
		local slowed = false
		if hrp then
			for _, wild in wilds do
				if wild.Owner ~= player then
					local d = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - wild.Position).Magnitude
					if d < ThrowService.SlowRadius then
						slowed = true
						break
					end
				end
			end
		end
		local state = S.PlayerState.Get(player)
		if state.Slowed ~= slowed then
			state.Slowed = slowed
			S.PlayerState.UpdateWalkSpeed(player)
			S.DataService.Dirty(player)
		end
	end
end

function ThrowService.Init(services)
	S = services
	wildFolder = Instance.new("Folder")
	wildFolder.Name = "WildAnimals"
	wildFolder.Parent = workspace
end

function ThrowService.Start()
	Remotes.Get("Throw").OnServerEvent:Connect(onThrow)
	S.DataService.OnRemoving(function(player)
		for i = #wilds, 1, -1 do
			if wilds[i].Owner == player then
				despawn(wilds[i])
			end
		end
	end)
	RunService.Heartbeat:Connect(step)
	while true do
		task.wait(0.1)
		updateSlow()
	end
end

return ThrowService
