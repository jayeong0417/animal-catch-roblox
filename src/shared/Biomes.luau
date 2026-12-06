--!nocheck
-- 바이옴(거리 구간)과 바이옴별 동물 목록.
-- 먹이가 떨어진 거리(스터드)로 바이옴이 정해지고, 그 바이옴의 동물 중에서 등급 확률로 뽑는다.
-- 동물 목록의 순서 = 등급 순서 (일반, 고급, 희귀, 에픽, 신화, 전설, 비밀, 신성)
local Rarities = require(script.Parent.Rarities)

local Biomes = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

Biomes.List = {
	{
		Id = "Meadow", Name = "초원", Start = 0, End = 80,
		Ground = rgb(110, 200, 90), IncomeBase = 1, PowerBase = 1,
		Animals = {
			{ "토끼", rgb(240, 240, 240) }, { "병아리", rgb(255, 225, 70) }, { "양", rgb(250, 250, 235) },
			{ "돼지", rgb(255, 170, 190) }, { "젖소", rgb(60, 60, 60) }, { "백마", rgb(255, 255, 255) },
			{ "황금 거위", rgb(255, 205, 50) }, { "무지개 유니콘", rgb(255, 160, 255) },
		},
	},
	{
		Id = "Forest", Name = "숲", Start = 80, End = 180,
		Ground = rgb(50, 130, 60), IncomeBase = 5, PowerBase = 2.2,
		Animals = {
			{ "다람쥐", rgb(170, 110, 60) }, { "고슴도치", rgb(130, 100, 80) }, { "너구리", rgb(120, 115, 110) },
			{ "사슴", rgb(190, 130, 80) }, { "여우", rgb(240, 120, 40) }, { "불곰", rgb(110, 70, 40) },
			{ "요정 사슴", rgb(170, 255, 200) }, { "숲의 정령", rgb(120, 255, 120) },
		},
	},
	{
		Id = "Desert", Name = "사막", Start = 180, End = 320,
		Ground = rgb(235, 205, 130), IncomeBase = 25, PowerBase = 4.8,
		Animals = {
			{ "도마뱀", rgb(150, 170, 80) }, { "미어캣", rgb(200, 160, 110) }, { "낙타", rgb(205, 165, 100) },
			{ "방울뱀", rgb(160, 120, 70) }, { "사막여우", rgb(240, 210, 160) }, { "스핑크스 고양이", rgb(230, 190, 150) },
			{ "황금 전갈", rgb(255, 200, 40) }, { "파라오 코브라", rgb(40, 60, 200) },
		},
	},
	{
		Id = "Snow", Name = "설원", Start = 320, End = 500,
		Ground = rgb(235, 245, 255), IncomeBase = 120, PowerBase = 10,
		Animals = {
			{ "펭귄", rgb(40, 40, 50) }, { "북극토끼", rgb(250, 250, 255) }, { "물개", rgb(130, 140, 150) },
			{ "북극여우", rgb(235, 240, 255) }, { "북극곰", rgb(245, 245, 240) }, { "매머드", rgb(120, 80, 50) },
			{ "얼음 용", rgb(140, 220, 255) }, { "설인 왕", rgb(200, 240, 255) },
		},
	},
	{
		Id = "Jungle", Name = "정글", Start = 500, End = 720,
		Ground = rgb(30, 110, 40), IncomeBase = 600, PowerBase = 22,
		Animals = {
			{ "개구리", rgb(80, 200, 60) }, { "앵무새", rgb(230, 50, 50) }, { "원숭이", rgb(140, 90, 50) },
			{ "나무늘보", rgb(150, 130, 100) }, { "표범", rgb(230, 180, 60) }, { "고릴라 왕", rgb(50, 50, 55) },
			{ "황금 재규어", rgb(255, 210, 60) }, { "정글 드래곤", rgb(40, 220, 120) },
		},
	},
	{
		Id = "Volcano", Name = "화산", Start = 720, End = 980,
		Ground = rgb(70, 40, 35), IncomeBase = 3000, PowerBase = 48,
		Animals = {
			{ "용암 달팽이", rgb(255, 120, 40) }, { "불도마뱀", rgb(255, 80, 30) }, { "용암 거북", rgb(120, 50, 30) },
			{ "화염 늑대", rgb(255, 100, 20) }, { "마그마 골렘", rgb(90, 30, 20) }, { "불사조", rgb(255, 160, 30) },
			{ "용암 드래곤", rgb(220, 30, 20) }, { "지옥 케르베로스", rgb(30, 10, 10) },
		},
	},
	{
		Id = "Sky", Name = "하늘섬", Start = 980, End = 1300,
		Ground = rgb(200, 230, 255), IncomeBase = 15000, PowerBase = 100,
		Animals = {
			{ "구름 양", rgb(255, 255, 255) }, { "바람 새", rgb(170, 230, 255) }, { "별 고양이", rgb(255, 240, 150) },
			{ "천둥 매", rgb(255, 255, 90) }, { "페가수스", rgb(250, 250, 255) }, { "은하 고래", rgb(60, 50, 160) },
			{ "천상 드래곤", rgb(255, 230, 120) }, { "우주 수호신", rgb(150, 100, 255) },
		},
	},
}

Biomes.MaxDistance = Biomes.List[#Biomes.List].End

-- 동물 전체 목록 만들기
Biomes.Animals = {} -- [animalId] = animal
Biomes.AnimalList = {}

for biomeIndex, biome in Biomes.List do
	biome.Index = biomeIndex
	biome.AnimalIds = {}
	for rarityIndex, entry in biome.Animals do
		local rarity = Rarities.List[rarityIndex]
		local id = biome.Id .. "_" .. rarityIndex
		local animal = {
			Id = id,
			Name = entry[1],
			Color = entry[2],
			Biome = biomeIndex,
			BiomeName = biome.Name,
			Rarity = rarityIndex,
			Income = math.max(1, math.floor(biome.IncomeBase * rarity.Income + 0.5)),
			Power = math.floor(10 * biome.PowerBase * rarity.Power + 0.5),
			Speed = rarity.Speed + (biomeIndex - 1) * 0.8, -- 먼 바이옴일수록 조금 더 빠름
			Scale = 1 + (rarityIndex - 1) * 0.12 + (biomeIndex - 1) * 0.05,
		}
		Biomes.Animals[id] = animal
		table.insert(Biomes.AnimalList, animal)
		biome.AnimalIds[rarityIndex] = id
	end
end

function Biomes.GetAnimal(id: string)
	return Biomes.Animals[id]
end

function Biomes.ForDistance(distance: number)
	for _, biome in Biomes.List do
		if distance < biome.End then
			return biome
		end
	end
	return Biomes.List[#Biomes.List]
end

-- 바이옴 안에서 행운에 따라 동물 하나 뽑기
function Biomes.Roll(biome, luck: number, rng: Random)
	local rarityIndex = Rarities.Roll(luck, rng)
	return Biomes.Animals[biome.AnimalIds[rarityIndex]]
end

return Biomes
