--!nocheck
-- 로벅스 상품.
-- ★ 실제 게임에 올리기 전에 Roblox 크리에이터 대시보드에서 게임패스/개발자 상품을 만들고 Id 를 채워 넣으세요.
-- Id 가 0 이면: Studio 테스트에서는 공짜로 바로 지급되고, 실제 서버에서는 "준비 중" 으로 표시됩니다.
local Products = {}

-- 한 번 사면 영구 (게임패스)
Products.GamePasses = {
	DoubleMoney = { Id = 0, Name = "💰 돈 2배", Desc = "우리 동물이 버는 돈과 대결 보상이 2배!", Price = 199 },
	DoubleStrength = { Id = 0, Name = "💪 경험치 2배", Desc = "운동할 때 오르는 경험치가 2배!", Price = 149 },
	Lucky = { Id = 0, Name = "🍀 행운", Desc = "좋은 동물이 나올 행운 x1.5", Price = 249 },
	FastRunner = { Id = 0, Name = "👟 빠른 발", Desc = "달리기 속도 +6", Price = 99 },
	VipPen = { Id = 0, Name = "🏠 VIP 우리", Desc = "우리 칸 +5", Price = 299 },
}

-- 여러 번 살 수 있는 상품 (개발자 상품)
Products.DevProducts = {
	PenSlot = { Id = 0, Name = "➕ 우리 1칸", Desc = "우리 칸을 1칸 늘려요", Price = 49 },
	LuckPotion = { Id = 0, Name = "🧪 행운 물약", Desc = "15분 동안 행운 x2", Price = 39 },
	CashPack = { Id = 0, Name = "💵 돈 주머니", Desc = "지금 버는 돈의 10분치 (최소 1,000)", Price = 29 },
	StrengthPack = { Id = 0, Name = "🏋️ 경험치 주머니", Desc = "지금 운동기구로 10분 운동한 만큼 경험치", Price = 29 },
}

Products.PassOrder = { "DoubleMoney", "DoubleStrength", "Lucky", "FastRunner", "VipPen" }
Products.ProductOrder = { "PenSlot", "LuckPotion", "CashPack", "StrengthPack" }

Products.LuckPassMultiplier = 1.5
Products.LuckPotionMultiplier = 2
Products.LuckPotionSeconds = 15 * 60
Products.FastRunnerBonus = 6

return Products
