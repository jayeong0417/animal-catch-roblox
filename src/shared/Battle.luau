--!nocheck
-- 경기장 단계와 자동 전투 계산.
local Biomes = require(script.Parent.Biomes)

local Battle = {}

Battle.StageCount = 20
Battle.HpPerPower = 8
Battle.MaxTurns = 60
Battle.ArenaRadius = 70 -- 경기장 중심에서 이 거리 안에 있어야 NPC 대결 가능
Battle.PvpRewardPerPower = 25 -- PvP 승리 보상 = 상대 동물 힘 x 이 값

Battle.Stages = {}
for stage = 1, Battle.StageCount do
	local biome = Biomes.List[math.min(#Biomes.List, math.ceil(stage / 3))]
	local rarityIndex = math.min(8, ((stage - 1) % 3) + 1 + math.floor(stage / 4))
	local animal = Biomes.Animals[biome.AnimalIds[rarityIndex]]
	table.insert(Battle.Stages, {
		Stage = stage,
		Name = "야생 " .. animal.Name,
		AnimalId = animal.Id,
		Power = math.floor(8 * 1.4 ^ (stage - 1) + 0.5),
		Reward = math.floor(80 * 1.9 ^ (stage - 1) + 0.5),
	})
end

-- 자동 전투. 결과로 전투 기록과 승자(1 또는 2)를 돌려준다.
function Battle.Simulate(powerA: number, powerB: number, rng: Random)
	local maxA = powerA * Battle.HpPerPower
	local maxB = powerB * Battle.HpPerPower
	local hpA, hpB = maxA, maxB
	local log = {}
	local turn = rng:NextInteger(1, 2)

	for _ = 1, Battle.MaxTurns do
		local attackPower = if turn == 1 then powerA else powerB
		local crit = rng:NextNumber() < 0.12
		local dodge = rng:NextNumber() < 0.06
		local damage = math.floor(attackPower * rng:NextNumber(0.85, 1.15) * (if crit then 2 else 1) + 0.5)
		if dodge then
			damage = 0
		end
		if turn == 1 then
			hpB = math.max(0, hpB - damage)
		else
			hpA = math.max(0, hpA - damage)
		end
		table.insert(log, { Attacker = turn, Damage = damage, Crit = crit, Dodge = dodge, HpA = hpA, HpB = hpB })
		if hpA <= 0 or hpB <= 0 then
			break
		end
		turn = if turn == 1 then 2 else 1
	end

	local winner
	if hpB <= 0 then
		winner = 1
	elseif hpA <= 0 then
		winner = 2
	else
		winner = if hpA / maxA >= hpB / maxB then 1 else 2
	end
	return { Log = log, Winner = winner, MaxA = maxA, MaxB = maxB }
end

return Battle
