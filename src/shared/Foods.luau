--!nocheck
-- 먹이 목록. 비싼 먹이일수록 행운(Luck)이 높아 좋은 등급이 나올 확률이 올라간다.
-- 한 번 사면 영원히 무한으로 쓸 수 있다. 당근은 처음부터 가지고 있다.
local Foods = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Foods.List = {
	{ Id = "carrot", Name = "당근", Tier = 1, Price = 0, Luck = 1, Color = rgb(255, 140, 30), Shape = "Cylinder", Size = 1.2, Neon = false },
	{ Id = "apple", Name = "사과", Tier = 2, Price = 500, Luck = 1.5, Color = rgb(230, 40, 40), Shape = "Ball", Size = 1.3, Neon = false },
	{ Id = "fish", Name = "생선", Tier = 3, Price = 5000, Luck = 2.2, Color = rgb(90, 160, 230), Shape = "Block", Size = 1.4, Neon = false },
	{ Id = "meat", Name = "고기", Tier = 4, Price = 40000, Luck = 3.2, Color = rgb(170, 60, 50), Shape = "Block", Size = 1.6, Neon = false },
	{ Id = "goldenApple", Name = "황금 사과", Tier = 5, Price = 300000, Luck = 4.5, Color = rgb(255, 210, 40), Shape = "Ball", Size = 1.6, Neon = true },
	{ Id = "rainbowBerry", Name = "무지개 열매", Tier = 6, Price = 3000000, Luck = 6.5, Color = rgb(255, 120, 230), Shape = "Ball", Size = 1.8, Neon = true },
	{ Id = "starJelly", Name = "별 젤리", Tier = 7, Price = 30000000, Luck = 9, Color = rgb(90, 255, 230), Shape = "Ball", Size = 2, Neon = true },
}

Foods.ById = {}
for index, food in Foods.List do
	food.Index = index
	Foods.ById[food.Id] = food
end

Foods.Default = "carrot"

function Foods.Get(id: string)
	return Foods.ById[id]
end

-- 이 먹이를 가지고 있는지 (한 번 사면 영구)
function Foods.Owns(data, id: string): boolean
	local food = Foods.ById[id]
	return food ~= nil and (food.Price == 0 or data.Foods[id] ~= nil)
end

return Foods
