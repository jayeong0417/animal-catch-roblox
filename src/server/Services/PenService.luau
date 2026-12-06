--!nocheck
-- 가방(인벤토리)과 우리(펫).
-- 가방에서 동물을 꺼내 들고 -> 내 우리 바닥을 클릭하면 우리에 들어간다.
-- 우리에 있는 동물은 1초마다 자기 수입만큼 돈을 번다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Pens = require(Shared.Pens)
local Remotes = require(Shared.Remotes)
local AnimalModel = require(Shared.AnimalModel)
local Format = require(Shared.Format)

local PenService = {}
local S

local function inPen(data, uid): boolean
	return table.find(data.Pen, uid) ~= nil
end

local function animalCount(data): number
	local n = 0
	for _ in data.Animals do
		n += 1
	end
	return n
end
PenService.AnimalCount = animalCount

local function clearHeld(player)
	local character = player.Character
	local held = character and character:FindFirstChild("HeldAnimal")
	if held then
		held:Destroy()
	end
	S.PlayerState.Get(player).Holding = nil
end

local function showHeld(player, animal)
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local model = AnimalModel.Build(animal, false)
	model.Name = "HeldAnimal"
	model:ScaleTo(0.6)
	model:PivotTo(hrp.CFrame * CFrame.new(0, 4.5, 0))
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hrp
			weld.Part1 = d
			weld.Parent = d
		end
	end
	model.Parent = character
end

-- 동물 하나를 가방에 추가 (잡았을 때). 가방이 꽉 차면 false
function PenService.AddAnimal(player: Player, animalId: string): boolean
	local data = S.DataService.Get(player)
	if not data or not PenService.CanAdd(player) then
		return false
	end
	local uid = S.DataService.NewUid(data)
	data.Animals[uid] = animalId
	data.Index[animalId] = true
	data.TotalCaught += 1
	S.DataService.Dirty(player)
	return true
end

function PenService.CanAdd(player: Player): boolean
	local data = S.DataService.Get(player)
	return data ~= nil and animalCount(data) - #data.Pen < Pens.InventoryLimit
end

-- 우리 안 동물 모델 다시 그리기
function PenService.Render(player: Player)
	local data = S.DataService.Get(player)
	local plot = S.MapService.GetPlot(player)
	if not data or not plot then
		return
	end
	-- 칸 수가 줄었으면 넘치는 동물은 가방으로
	local slots = S.PlayerState.Slots(player, data)
	while #data.Pen > slots do
		table.remove(data.Pen)
	end
	plot.AnimalsFolder:ClearAllChildren()
	local perRow = 5
	local spacing = (plot.Size - 6) / perRow
	for i, uid in data.Pen do
		local animal = Biomes.GetAnimal(data.Animals[uid])
		if animal then
			local row = (i - 1) // perRow
			local col = (i - 1) % perRow
			local x = plot.Center.X - plot.Size / 2 + 3 + spacing * (col + 0.5)
			local z = plot.Center.Z - plot.Size / 2 + 3 + spacing * (row + 0.5)
			local model = AnimalModel.Build(animal, true)
			local scale = math.min(1, 1.6 / animal.Scale)
			model:ScaleTo(scale)
			local _, size = model:GetBoundingBox()
			model:PivotTo(CFrame.new(x, plot.Center.Y + size.Y / 2 + 0.2, z) * CFrame.Angles(0, math.rad(180), 0))
			local label = model.PrimaryPart:FindFirstChild("Label")
			if label then
				label.Rarity.Text = Rarities.List[animal.Rarity].Name .. "  💰" .. Format.Number(animal.Income) .. "/초"
				label.MaxDistance = 60
			end
			model.Parent = plot.AnimalsFolder
		end
	end
	S.DataService.Dirty(player)
end

local function placeHeld(player, plot)
	local state = S.PlayerState.Get(player)
	local data = S.DataService.Get(player)
	if not data or not state.Holding then
		return
	end
	if plot.Owner ~= player then
		S.DataService.Notify(player, "여기는 내 우리가 아니에요!", "error")
		return
	end
	local uid = state.Holding
	if not data.Animals[uid] or inPen(data, uid) then
		clearHeld(player)
		return
	end
	if #data.Pen >= S.PlayerState.Slots(player, data) then
		S.DataService.Notify(player, "우리가 꽉 찼어요! 상점에서 칸을 늘리거나 다른 동물을 빼주세요.", "error")
		return
	end
	table.insert(data.Pen, uid)
	clearHeld(player)
	local animal = Biomes.GetAnimal(data.Animals[uid])
	S.DataService.Notify(player, animal.Name .. "을(를) 우리에 넣었어요! 💰" .. Format.Number(animal.Income) .. "/초", "success")
	PenService.Render(player)
end

function PenService.Init(services)
	S = services
end

function PenService.Start()
	S.MapService.OnPlotClicked(placeHeld)

	Remotes.Get("TakeOut").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		if not data or typeof(uid) ~= "string" or not data.Animals[uid] or inPen(data, uid) then
			return
		end
		local state = S.PlayerState.Get(player)
		if state.Training then
			S.DataService.Notify(player, "운동을 먼저 멈춰주세요!", "error")
			return
		end
		clearHeld(player)
		state.Holding = uid
		showHeld(player, Biomes.GetAnimal(data.Animals[uid]))
		S.DataService.Notify(player, "🐾 이제 내 우리 바닥을 클릭하면 들어가요!", "info")
		S.DataService.Dirty(player)
	end)

	Remotes.Get("CancelHold").OnServerEvent:Connect(function(player)
		clearHeld(player)
		S.DataService.Dirty(player)
	end)

	Remotes.Get("RemoveFromPen").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		local index = data and table.find(data.Pen, uid)
		if not index then
			return
		end
		table.remove(data.Pen, index)
		PenService.Render(player)
	end)

	Remotes.Get("EquipBest").OnServerEvent:Connect(function(player)
		local data = S.DataService.Get(player)
		if not data or not S.PlayerState.Cooldown(player, "EquipBest", 1) then
			return
		end
		local uids = {}
		for uid, animalId in data.Animals do
			if Biomes.GetAnimal(animalId) then
				table.insert(uids, uid)
			end
		end
		table.sort(uids, function(a, b)
			local ia = Biomes.GetAnimal(data.Animals[a]).Income
			local ib = Biomes.GetAnimal(data.Animals[b]).Income
			if ia == ib then
				return a < b
			end
			return ia > ib
		end)
		local slots = S.PlayerState.Slots(player, data)
		data.Pen = {}
		for i = 1, math.min(slots, #uids) do
			data.Pen[i] = uids[i]
		end
		clearHeld(player)
		S.DataService.Notify(player, "⭐ 가장 돈을 많이 버는 동물들로 우리를 채웠어요!", "success")
		PenService.Render(player)
	end)

	Remotes.Get("Release").OnServerEvent:Connect(function(player, uid)
		local data = S.DataService.Get(player)
		if not data or typeof(uid) ~= "string" or not data.Animals[uid] or inPen(data, uid) then
			return
		end
		if S.PlayerState.Get(player).Holding == uid then
			clearHeld(player)
		end
		data.Animals[uid] = nil
		S.DataService.Dirty(player)
	end)

	-- 1초마다 우리 수입
	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and #data.Pen > 0 then
				data.Cash += S.PlayerState.IncomePerSecond(player, data)
				S.DataService.Dirty(player)
			end
		end
	end
end

return PenService
