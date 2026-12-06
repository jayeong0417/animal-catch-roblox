--!nocheck
-- 대결: 경기장 NPC 단계 대결 + 플레이어끼리 PvP. 모두 자동 전투.
-- NPC: 이기면 단계별 돈 보상 + 다음 단계, 지면 보상 없이 1단계로 (동물은 안 잃음)
-- PvP: 서로 가장 힘센 동물이 싸우고, 이긴 사람이 상대 동물 힘에 비례한 돈을 받음
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Battle = require(Shared.Battle)
local Biomes = require(Shared.Biomes)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local BattleService = {}
local S
local rng = Random.new()
local invites = {} -- [target] = { From = player, Expires = time }

-- 전투 연출이 끝날 때까지 다음 대결을 막는 시간
local function battleDuration(result)
	return 2 + #result.Log * 0.45
end

local function lock(players, seconds)
	for _, p in players do
		S.PlayerState.Get(p).Battling = true
	end
	task.delay(seconds, function()
		for _, p in players do
			if p.Parent then
				S.PlayerState.Get(p).Battling = false
			end
		end
	end)
end

local function strongest(data)
	local bestUid, bestAnimal
	for uid, animalId in data.Animals do
		local animal = Biomes.GetAnimal(animalId)
		if animal and (not bestAnimal or animal.Power > bestAnimal.Power) then
			bestUid, bestAnimal = uid, animal
		end
	end
	return bestUid, bestAnimal
end

local function flipLog(log)
	local flipped = {}
	for i, e in log do
		flipped[i] = {
			Attacker = if e.Attacker == 1 then 2 else 1,
			Damage = e.Damage,
			Crit = e.Crit,
			Dodge = e.Dodge,
			HpA = e.HpB,
			HpB = e.HpA,
		}
	end
	return flipped
end

local function nearArena(player): boolean
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local arena = S.MapService.Points.Arena
	return (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(arena.X, 0, arena.Z)).Magnitude <= Battle.ArenaRadius
end

local function onBattleNPC(player: Player, uid)
	local data = S.DataService.Get(player)
	local state = S.PlayerState.Get(player)
	if not data or typeof(uid) ~= "string" or state.Battling then
		return
	end
	local animal = Biomes.GetAnimal(data.Animals[uid])
	if not animal then
		return
	end
	if not nearArena(player) then
		S.DataService.Notify(player, "⚔️ 경기장에 가야 대결할 수 있어요!", "error")
		return
	end
	local stageIndex = math.clamp(data.BattleStage, 1, Battle.StageCount)
	local stage = Battle.Stages[stageIndex]
	local result = Battle.Simulate(animal.Power, stage.Power, rng)
	local win = result.Winner == 1
	local reward = 0
	if win then
		reward = stage.Reward * S.PlayerState.MoneyMult(player)
		data.Cash += reward
		data.BestStage = math.max(data.BestStage, stageIndex)
		data.BattleStage = math.min(stageIndex + 1, Battle.StageCount)
	else
		data.BattleStage = 1
	end
	lock({ player }, battleDuration(result))

	-- 결과는 연출이 끝날 쯤 반영되어 보이도록 바로 저장하되 알림만 클라이언트가 띄운다
	S.DataService.Dirty(player)
	Remotes.Get("BattleResult"):FireClient(player, {
		Mode = "NPC",
		Stage = stageIndex,
		Cleared = win and stageIndex == Battle.StageCount,
		Me = { Name = animal.Name, AnimalId = animal.Id, Power = animal.Power, MaxHp = result.MaxA },
		Enemy = { Name = stage.Name, AnimalId = stage.AnimalId, Power = stage.Power, MaxHp = result.MaxB },
		Log = result.Log,
		Win = win,
		Reward = reward,
	})
end

local function runPvp(a: Player, b: Player)
	local dataA, dataB = S.DataService.Get(a), S.DataService.Get(b)
	if not dataA or not dataB then
		return
	end
	local _, animalA = strongest(dataA)
	local _, animalB = strongest(dataB)
	if not animalA or not animalB then
		local msg = "둘 다 동물이 한 마리 이상 있어야 대결할 수 있어요!"
		S.DataService.Notify(a, msg, "error")
		S.DataService.Notify(b, msg, "error")
		return
	end
	local result = Battle.Simulate(animalA.Power, animalB.Power, rng)
	local winner = if result.Winner == 1 then a else b
	local loserAnimal = if result.Winner == 1 then animalB else animalA
	local reward = loserAnimal.Power * Battle.PvpRewardPerPower * S.PlayerState.MoneyMult(winner)
	local winnerData = S.DataService.Get(winner)
	winnerData.Cash += reward
	winnerData.PvpWins += 1
	lock({ a, b }, battleDuration(result))
	S.DataService.Dirty(a)
	S.DataService.Dirty(b)

	local base = {
		Mode = "PVP",
		Log = result.Log,
	}
	local forA = table.clone(base)
	forA.Me = { Name = animalA.Name, AnimalId = animalA.Id, Power = animalA.Power, MaxHp = result.MaxA, Owner = a.DisplayName }
	forA.Enemy = { Name = animalB.Name, AnimalId = animalB.Id, Power = animalB.Power, MaxHp = result.MaxB, Owner = b.DisplayName }
	forA.Win = winner == a
	forA.Reward = if winner == a then reward else 0
	local forB = table.clone(base)
	forB.Log = flipLog(result.Log)
	forB.Me = forA.Enemy
	forB.Enemy = forA.Me
	forB.Win = winner == b
	forB.Reward = if winner == b then reward else 0
	Remotes.Get("BattleResult"):FireClient(a, forA)
	Remotes.Get("BattleResult"):FireClient(b, forB)
end

function BattleService.Init(services)
	S = services
end

function BattleService.Start()
	Remotes.Get("BattleNPC").OnServerEvent:Connect(onBattleNPC)

	Remotes.Get("PvpRequest").OnServerEvent:Connect(function(player, targetUserId)
		if typeof(targetUserId) ~= "number" or not S.PlayerState.Cooldown(player, "PvpRequest", 3) then
			return
		end
		local target = Players:GetPlayerByUserId(targetUserId)
		if not target or target == player or not S.DataService.Get(target) then
			return
		end
		if S.PlayerState.Get(target).Battling or S.PlayerState.Get(player).Battling then
			S.DataService.Notify(player, "지금은 대결 중이에요. 잠시 후 다시 해보세요!", "error")
			return
		end
		local _, mine = strongest(S.DataService.Get(player))
		if not mine then
			S.DataService.Notify(player, "먼저 동물을 잡아야 대결할 수 있어요!", "error")
			return
		end
		invites[target] = { From = player, Expires = os.clock() + 15 }
		Remotes.Get("PvpInvite"):FireClient(target, { FromUserId = player.UserId, FromName = player.DisplayName, AnimalName = mine.Name, Power = mine.Power })
		S.DataService.Notify(player, target.DisplayName .. "님에게 대결을 신청했어요!", "info")
	end)

	Remotes.Get("PvpRespond").OnServerEvent:Connect(function(player, fromUserId, accept)
		local invite = invites[player]
		if not invite or invite.From.UserId ~= fromUserId then
			return
		end
		invites[player] = nil
		local from = invite.From
		if not from.Parent or os.clock() > invite.Expires then
			S.DataService.Notify(player, "대결 신청이 만료됐어요.", "error")
			return
		end
		if not accept then
			S.DataService.Notify(from, player.DisplayName .. "님이 대결을 거절했어요.", "info")
			return
		end
		if S.PlayerState.Get(from).Battling or S.PlayerState.Get(player).Battling then
			return
		end
		runPvp(from, player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		invites[player] = nil
	end)
end

BattleService.FormatReward = Format.Number

return BattleService
