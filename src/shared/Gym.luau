--!nocheck
-- 운동기구(20단계)와 레벨/경험치.
-- 운동하면 1초마다 운동기구의 Gain 만큼 경험치가 오른다.
-- 경험치를 다 채우면 레벨 업 -> 힘이 오른다. 레벨이 높을수록 필요한 경험치도, 오르는 힘도 많아진다.
local Gym = {}

-- 4단계마다 재질이 바뀌고(나무 -> 쇠 -> 황금 -> 다이아 -> 우주), 단계마다 기구 종류가 바뀐다.
Gym.Levels = {
	{ Name = "나무 아령", Gain = 2, Cost = 0 },
	{ Name = "나무 벤치프레스", Gain = 3, Cost = 150 },
	{ Name = "나무 러닝머신", Gain = 5, Cost = 600 },
	{ Name = "나무 샌드백", Gain = 8, Cost = 2500 },
	{ Name = "쇠 아령", Gain = 12, Cost = 9000 },
	{ Name = "쇠 벤치프레스", Gain = 18, Cost = 30000 },
	{ Name = "쇠 러닝머신", Gain = 27, Cost = 100000 },
	{ Name = "쇠 샌드백", Gain = 40, Cost = 350000 },
	{ Name = "황금 아령", Gain = 60, Cost = 1200000 },
	{ Name = "황금 벤치프레스", Gain = 90, Cost = 4000000 },
	{ Name = "황금 러닝머신", Gain = 135, Cost = 13000000 },
	{ Name = "황금 샌드백", Gain = 200, Cost = 45000000 },
	{ Name = "다이아 아령", Gain = 300, Cost = 150000000 },
	{ Name = "다이아 벤치프레스", Gain = 450, Cost = 500000000 },
	{ Name = "다이아 러닝머신", Gain = 680, Cost = 1600000000 },
	{ Name = "다이아 샌드백", Gain = 1000, Cost = 5000000000 },
	{ Name = "우주 아령", Gain = 1500, Cost = 16000000000 },
	{ Name = "우주 벤치프레스", Gain = 2300, Cost = 50000000000 },
	{ Name = "우주 러닝머신", Gain = 3500, Cost = 160000000000 },
	{ Name = "우주 샌드백", Gain = 5000, Cost = 500000000000 },
}

Gym.MaxLevel = #Gym.Levels
Gym.TrainInterval = 1 -- 초
Gym.UseDistance = 22 -- 내 운동기구에서 이 거리 안에 있어야 운동 가능

-- 레벨 L 에서 다음 레벨까지 필요한 경험치
function Gym.XpNeeded(level: number): number
	return math.floor(20 * 1.15 ^ (level - 1))
end

-- 레벨 L 에서 L+1 로 올라갈 때 오르는 힘
function Gym.LevelStrength(level: number): number
	return math.floor(10 * 1.12 ^ (level - 1))
end

-- 힘 -> 최대 던지기 거리 (스터드)
function Gym.MaxDistance(strength: number): number
	return math.min(30 + 5 * math.sqrt(math.max(0, strength)), 1295)
end

-- 힘이 세지면 조금 더 빨리 달린다 (최대 +12)
function Gym.WalkBonus(strength: number): number
	return math.min(12, math.log10(math.max(0, strength) + 1) * 2.5)
end

return Gym
