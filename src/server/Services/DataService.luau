--!nocheck
-- 데이터 저장/불러오기 (DataStore) 와 클라이언트로 데이터 보내기.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local Foods = require(Shared.Foods)

local DataService = {}

local STORE_NAME = "AnimalCatch_v1"
local AUTOSAVE_SECONDS = 90

local store
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local profiles = {} -- [player] = { Data = {...}, NoSave = bool }
local dirty = {}
local loadedCallbacks = {}
local removingCallbacks = {}
local snapshotHook = nil


local function template()
	return {
		Cash = 0,
		Strength = 0,
		GymLevel = 1, -- 운동기구 단계 (1~20)
		Level = 1, -- 플레이어 레벨
		Xp = 0, -- 지금 레벨의 경험치
		PenUpgrades = 0, -- 돈으로 늘린 우리 칸
		RobuxSlots = 0, -- 로벅스로 늘린 우리 칸
		Foods = {}, -- [foodId] = true (산 먹이, 무한 사용)
		EquippedFood = Foods.Default,
		Animals = {}, -- [uid] = animalId  (가방 + 우리 전부)
		Pen = {}, -- 우리에 들어간 uid 목록
		NextUid = 1,
		BattleStage = 1,
		BestStage = 0,
		PvpWins = 0,
		TotalCaught = 0,
		Index = {}, -- 도감 [animalId] = true
		Receipts = {}, -- 처리한 로벅스 영수증
		LuckPotionEnd = 0, -- os.time() 기준
	}
end

local function reconcile(data)
	for key, value in template() do
		if data[key] == nil then
			data[key] = value
		end
	end
	data.GymLevel = math.clamp(data.GymLevel, 1, 20)
	-- 예전 데이터(먹이 개수)를 '보유' 로 바꾸기
	for id, value in data.Foods do
		data.Foods[id] = if value == true or (typeof(value) == "number" and value > 0) then true else nil
	end
	return data
end

function DataService.Init(services)
	local _ = services
end

function DataService.OnLoaded(callback)
	table.insert(loadedCallbacks, callback)
end

function DataService.OnRemoving(callback)
	table.insert(removingCallbacks, callback)
end

function DataService.SetSnapshotHook(callback)
	snapshotHook = callback
end

function DataService.Get(player: Player)
	local profile = profiles[player]
	return profile and profile.Data
end

function DataService.Dirty(player: Player)
	dirty[player] = true
end

function DataService.AddCash(player: Player, amount: number)
	local data = DataService.Get(player)
	if data then
		data.Cash += amount
		DataService.Dirty(player)
	end
end

function DataService.NewUid(data): string
	local uid = "a" .. data.NextUid
	data.NextUid += 1
	return uid
end

function DataService.Notify(player: Player, text: string, kind: string?)
	Remotes.Get("Notify"):FireClient(player, text, kind or "info")
end

function DataService.NotifyAll(text: string, kind: string?)
	Remotes.Get("Notify"):FireAllClients(text, kind or "info")
end

local function key(player)
	return "Player_" .. player.UserId
end

local function load(player: Player)
	local data, ok, err
	local noSave = false
	if store then
		for attempt = 1, 3 do
			ok, err = pcall(function()
				data = store:GetAsync(key(player))
			end)
			if ok then
				break
			end
			task.wait(attempt * 1.5)
		end
	else
		ok = false
		err = "DataStore 를 쓸 수 없음"
	end

	if not ok then
		if RunService:IsStudio() then
			warn("[DataService] 저장소를 못 불러와서 저장 없이 진행합니다 (Studio). 게임 설정 > 보안 > 'Studio에서 API 서비스 사용' 을 켜면 저장됩니다.", err)
			noSave = true
		else
			player:Kick("데이터를 불러오지 못했어요. 잠시 후 다시 들어와 주세요!")
			return
		end
	end

	if not player.Parent then
		return
	end

	profiles[player] = { Data = reconcile(data or template()), NoSave = noSave }

	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "💰 돈"
	cash.Parent = leaderstats
	local strength = Instance.new("StringValue")
	strength.Name = "💪 힘"
	strength.Parent = leaderstats
	leaderstats.Parent = player

	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profiles[player].Data)
	end
	DataService.Dirty(player)
end

local function save(player: Player)
	local profile = profiles[player]
	if not profile or profile.NoSave or not store then
		return
	end
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return profile.Data
		end)
	end)
	if not ok then
		warn("[DataService] 저장 실패", player.Name, err)
	end
end
DataService.Save = save

local function snapshot(player)
	local data = DataService.Get(player)
	local copy = {}
	for k, v in data do
		if k ~= "Receipts" then
			copy[k] = v
		end
	end
	if snapshotHook then
		copy.Computed = snapshotHook(player, data)
	end
	return copy
end

function DataService.Start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		for _, callback in removingCallbacks do
			pcall(callback, player)
		end
		save(player)
		profiles[player] = nil
		dirty[player] = nil
	end)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		local start = os.clock()
		while pending > 0 and os.clock() - start < 25 do
			task.wait(0.1)
		end
	end)

	Remotes.Get("RequestData").OnServerEvent:Connect(function(player)
		DataService.Dirty(player)
	end)

	-- 자동 저장
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in profiles do
				task.spawn(save, player)
			end
		end
	end)

	-- 바뀐 데이터를 0.25초마다 보낸다
	local dataUpdate = Remotes.Get("DataUpdate")
	while true do
		task.wait(0.25)
		for player in dirty do
			dirty[player] = nil
			local data = DataService.Get(player)
			if data and player.Parent then
				dataUpdate:FireClient(player, snapshot(player))
				local leaderstats = player:FindFirstChild("leaderstats")
				if leaderstats then
					leaderstats["💰 돈"].Value = Format.Number(data.Cash)
					leaderstats["💪 힘"].Value = Format.Number(data.Strength)
				end
			end
		end
	end
end

return DataService
