--!nocheck
-- 운동기구 레벨과 힘 관련 공식.
-- 운동하기를 켜면 1초마다 Gain 만큼 힘이 오른다. 업그레이드하면 Gain 이 커진다.
local Gym = {}

Gym.Levels = {
	{ Name = "나무 아령", Gain = 1, Cost = 0 },
	{ Name = "쇠 아령", Gain = 2, Cost = 150 },
	{ Name = "줄넘기", Gain = 3, Cost = 600 },
	{ Name = "바벨", Gain = 5, Cost = 2500 },
	{ Name = "러닝머신", Gain = 8, Cost = 9000 },
	{ Name = "벤치프레스", Gain = 12, Cost = 30000 },
	{ Name = "철봉", Gain = 18, Cost = 100000 },
	{ Name = "타이어 뒤집기", Gain = 27, Cost = 350000 },
	{ Name = "황금 바벨", Gain = 40, Cost = 1200000 },
	{ Name = "다이아 덤벨", Gain = 60, Cost = 4000000 },
	{ Name = "우주 러닝머신", Gain = 90, Cost = 13000000 },
	{ Name = "번개 샌드백", Gain = 135, Cost = 45000000 },
	{ Name = "전설의 바위", Gain = 200, Cost = 150000000 },
}

Gym.TrainInterval = 1 -- 초

-- 힘 -> 최대 던지기 거리 (스터드)
function Gym.MaxDistance(strength: number): number
	return math.min(30 + 5 * math.sqrt(math.max(0, strength)), 1295)
end

-- 힘이 세지면 조금 더 빨리 달린다 (최대 +12)
function Gym.WalkBonus(strength: number): number
	return math.min(12, math.log10(math.max(0, strength) + 1) * 2.5)
end

return Gym
