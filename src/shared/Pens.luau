--!nocheck
-- 우리(펫 보관소) 칸 수 설정
local Pens = {}

Pens.BaseSlots = 3 -- 처음 칸 수
Pens.MaxMoneyUpgrades = 12 -- 돈으로 늘릴 수 있는 횟수
Pens.MaxSlots = 30 -- 로벅스 포함 최대 칸 수
Pens.VipPassSlots = 5 -- VIP 우리 게임패스 추가 칸
Pens.InventoryLimit = 150 -- 가방에 넣을 수 있는 최대 동물 수

function Pens.UpgradeCost(upgradesBought: number): number
	return math.floor(250 * 2.6 ^ upgradesBought)
end

return Pens
