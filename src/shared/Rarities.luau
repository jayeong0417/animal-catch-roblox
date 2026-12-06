--!nocheck
-- 동물 등급. 순서가 곧 등급의 높이 (1 = 가장 흔함).
-- Weight: 기본 뽑기 확률 가중치
-- 좋은 등급일수록 Speed 가 높아서 더 빨리 도망간다
-- Income: 1초에 버는 돈 배율 / Power: 대결 힘 배율 / Speed: 도망가는 속도
local Rarities = {}

Rarities.List = {
	{ Id = "Common", Name = "일반", Color = Color3.fromRGB(205, 205, 205), Weight = 600, Income = 1, Power = 1, Speed = 10 },
	{ Id = "Uncommon", Name = "고급", Color = Color3.fromRGB(95, 220, 95), Weight = 250, Income = 1.6, Power = 1.25, Speed = 12 },
	{ Id = "Rare", Name = "희귀", Color = Color3.fromRGB(70, 145, 255), Weight = 100, Income = 2.5, Power = 1.55, Speed = 14 },
	{ Id = "Epic", Name = "에픽", Color = Color3.fromRGB(175, 85, 255), Weight = 35, Income = 4, Power = 1.95, Speed = 16 },
	{ Id = "Mythic", Name = "신화", Color = Color3.fromRGB(255, 80, 160), Weight = 10, Income = 7, Power = 2.45, Speed = 18.5 },
	{ Id = "Legendary", Name = "전설", Color = Color3.fromRGB(255, 190, 40), Weight = 4, Income = 12, Power = 3.1, Speed = 21 },
	{ Id = "Secret", Name = "비밀", Color = Color3.fromRGB(60, 255, 230), Weight = 0.8, Income = 25, Power = 4, Speed = 23.5 },
	{ Id = "Divine", Name = "신성", Color = Color3.fromRGB(255, 250, 150), Weight = 0.2, Income = 60, Power = 5.2, Speed = 26 },
}

-- 행운이 높을수록 높은 등급의 가중치가 커진다.
-- 등급 r 의 가중치 = Weight * luck ^ ((r - 1) * LuckCurve)
Rarities.LuckCurve = 0.5

function Rarities.Get(index: number)
	return Rarities.List[index]
end

-- 주어진 행운으로 각 등급이 나올 확률(0~1) 목록
function Rarities.Chances(luck: number): { number }
	local weights = {}
	local total = 0
	for i, r in Rarities.List do
		local w = r.Weight * luck ^ ((i - 1) * Rarities.LuckCurve)
		weights[i] = w
		total += w
	end
	for i, w in weights do
		weights[i] = w / total
	end
	return weights
end

function Rarities.Roll(luck: number, rng: Random): number
	local chances = Rarities.Chances(luck)
	local roll = rng:NextNumber()
	local acc = 0
	for i, c in chances do
		acc += c
		if roll <= acc then
			return i
		end
	end
	return 1
end

return Rarities
