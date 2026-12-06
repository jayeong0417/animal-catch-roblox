--!nocheck
-- 동물 임시 모델 (파트로 만든 블록 동물). 나중에 진짜 모델로 바꾸려면
-- ReplicatedStorage.AnimalModels 폴더에 동물 이름(예: "토끼")과 같은 이름의 Model 을 넣으면
-- 그 모델을 복사해서 쓴다. (PrimaryPart 를 꼭 지정하세요)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rarities = require(script.Parent.Rarities)
local Foods = require(script.Parent.Foods)
local Lego = require(script.Parent.Lego)

local AnimalModel = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

function AnimalModel.Build(animal, showLabel: boolean?)
	local rarity = Rarities.List[animal.Rarity]
	local scale = animal.Scale

	local custom = ReplicatedStorage:FindFirstChild("AnimalModels")
	custom = custom and custom:FindFirstChild(animal.Name)
	local model
	if custom and custom:IsA("Model") and custom.PrimaryPart then
		model = custom:Clone()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
	else
		model = Instance.new("Model")
		local bodySize = Vector3.new(2.2, 1.6, 3) * scale
		local body = part({ Name = "Body", Size = bodySize, Color = animal.Color, Parent = model })
		local headSize = Vector3.new(1.5, 1.5, 1.5) * scale
		local headCf = CFrame.new(0, bodySize.Y * 0.45, -bodySize.Z * 0.55)
		part({ Name = "Head", Size = headSize, Color = animal.Color, CFrame = headCf, Parent = model })
		for _, side in { -1, 1 } do
			part({
				Name = "Eye",
				Size = Vector3.new(0.25, 0.3, 0.1) * scale,
				Color = Color3.new(0.05, 0.05, 0.05),
				CFrame = headCf * CFrame.new(side * headSize.X * 0.25, headSize.Y * 0.1, -headSize.Z * 0.5),
				Parent = model,
			})
			part({
				Name = "Ear",
				Size = Vector3.new(0.35, 0.7, 0.2) * scale,
				Color = animal.Color:Lerp(Color3.new(0, 0, 0), 0.15),
				CFrame = headCf * CFrame.new(side * headSize.X * 0.3, headSize.Y * 0.6, 0),
				Parent = model,
			})
			for _, front in { -1, 1 } do
				part({
					Name = "Leg",
					Size = Vector3.new(0.45, 0.9, 0.45) * scale,
					Color = animal.Color:Lerp(Color3.new(0, 0, 0), 0.25),
					CFrame = CFrame.new(side * bodySize.X * 0.32, -bodySize.Y * 0.5 - 0.35 * scale, front * bodySize.Z * 0.32),
					Parent = model,
				})
			end
		end
		part({
			Name = "Tail",
			Size = Vector3.new(0.35, 0.35, 0.9) * scale,
			Color = animal.Color,
			CFrame = CFrame.new(0, bodySize.Y * 0.3, bodySize.Z * 0.55),
			Parent = model,
		})
		-- 높은 등급은 반짝반짝
		if animal.Rarity >= 6 then
			local light = Instance.new("PointLight")
			light.Color = rarity.Color
			light.Range = 10
			light.Brightness = 2
			light.Parent = body
		end
		if animal.Rarity >= 5 then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Color = ColorSequence.new(rarity.Color)
			sparkle.Rate = 6 + animal.Rarity * 2
			sparkle.Lifetime = NumberRange.new(0.6, 1.2)
			sparkle.Speed = NumberRange.new(1, 3)
			sparkle.Size = NumberSequence.new(0.4)
			sparkle.Parent = body
		end
		model.PrimaryPart = body
		Lego.Apply(model)
	end

	model.Name = animal.Name
	model:SetAttribute("AnimalId", animal.Id)

	if showLabel ~= false then
		local primary = model.PrimaryPart
		local bb = Instance.new("BillboardGui")
		bb.Name = "Label"
		bb.Size = UDim2.fromOffset(160, 44)
		bb.StudsOffset = Vector3.new(0, 2.5 * scale + 1, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 150
		bb.Parent = primary
		local nameLabel = Instance.new("TextLabel")
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0.55, 0)
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextScaled = true
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.TextStrokeTransparency = 0.3
		nameLabel.Text = animal.Name
		nameLabel.Parent = bb
		local rarityLabel = nameLabel:Clone()
		rarityLabel.Name = "Rarity"
		rarityLabel.Position = UDim2.new(0, 0, 0.55, 0)
		rarityLabel.Size = UDim2.new(1, 0, 0.45, 0)
		rarityLabel.TextColor3 = rarity.Color
		rarityLabel.Text = rarity.Name
		rarityLabel.Parent = bb
	end

	return model
end

-- 먹이 모양 파트
function AnimalModel.BuildFood(foodId: string)
	local food = Foods.Get(foodId) or Foods.Get(Foods.Default)
	local p = part({
		Name = "Food_" .. food.Id,
		Size = Vector3.one * food.Size,
		Color = food.Color,
		Material = if food.Neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		CanQuery = false,
	})
	p.Shape = Enum.PartType[food.Shape]
	Lego.ApplyPart(p)
	if food.Shape == "Cylinder" then
		p.Size = Vector3.new(food.Size * 1.6, food.Size * 0.6, food.Size * 0.6)
	end
	return p
end

return AnimalModel
