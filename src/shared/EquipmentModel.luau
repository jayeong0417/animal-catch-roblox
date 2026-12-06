--!nocheck
-- 운동기구 임시 모델. 단계(1~20)마다 모양이 바뀐다.
--   재질(4단계마다): 나무 -> 쇠 -> 황금 -> 다이아 -> 우주
--   종류(단계마다): 아령 -> 벤치프레스 -> 러닝머신 -> 샌드백
-- 단계가 높을수록 크기도 조금씩 커지고, 반짝이·빛 효과가 붙는다.
local Lego = require(script.Parent.Lego)

local EquipmentModel = {}

local TIERS = {
	{ Main = Color3.fromRGB(160, 110, 65), Trim = Color3.fromRGB(110, 70, 40), Weight = Color3.fromRGB(90, 60, 35), Material = Enum.Material.WoodPlanks, TrimMaterial = Enum.Material.Wood },
	{ Main = Color3.fromRGB(150, 155, 165), Trim = Color3.fromRGB(70, 75, 85), Weight = Color3.fromRGB(40, 40, 45), Material = Enum.Material.DiamondPlate, TrimMaterial = Enum.Material.Metal },
	{ Main = Color3.fromRGB(255, 200, 50), Trim = Color3.fromRGB(200, 140, 20), Weight = Color3.fromRGB(255, 215, 80), Material = Enum.Material.Foil, TrimMaterial = Enum.Material.Metal, Sparkle = true },
	{ Main = Color3.fromRGB(140, 230, 255), Trim = Color3.fromRGB(60, 170, 255), Weight = Color3.fromRGB(180, 245, 255), Material = Enum.Material.Glass, TrimMaterial = Enum.Material.Neon, Sparkle = true, Light = true },
	{ Main = Color3.fromRGB(120, 60, 220), Trim = Color3.fromRGB(255, 90, 240), Weight = Color3.fromRGB(60, 255, 230), Material = Enum.Material.Neon, TrimMaterial = Enum.Material.Neon, Sparkle = true, Light = true, Orbit = true },
}

local function newPart(model, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	p.Parent = model
	return p
end

-- 원기둥: 축 방향 axis ("X" 또는 "Y" 또는 "Z")
local function cyl(model, cf, length, diameter, color, material, axis)
	local p = newPart(model, { Shape = Enum.PartType.Cylinder, Size = Vector3.new(length, diameter, diameter), Color = color, Material = material })
	local rot = if axis == "Y" then CFrame.Angles(0, 0, math.rad(90)) elseif axis == "Z" then CFrame.Angles(0, math.rad(90), 0) else CFrame.new()
	p.CFrame = cf * rot
	return p
end

local function dumbbell(model, cf, t, s, length)
	cyl(model, cf, length * s, 0.4 * s, t.Trim, t.TrimMaterial, "X")
	for _, side in { -1, 1 } do
		cyl(model, cf * CFrame.new(side * length * 0.42 * s, 0, 0), 0.5 * s, 1.6 * s, t.Weight, t.Material, "X")
	end
end

local BUILDERS = {}

-- 아령 거치대
BUILDERS[1] = function(model, base, t, s)
	newPart(model, { Size = Vector3.new(8, 1, 3) * s, CFrame = base * CFrame.new(0, 2.5 * s, 0), Color = t.Main, Material = t.Material })
	for _, x in { -3.5, 3.5 } do
		newPart(model, { Size = Vector3.new(0.6, 2.5, 2.4) * s, CFrame = base * CFrame.new(x * s, 1.25 * s, 0), Color = t.Trim, Material = t.TrimMaterial })
	end
	for i = -1, 1 do
		dumbbell(model, base * CFrame.new(i * 2.6 * s, 3.6 * s, 0), t, s, 2.4)
	end
end

-- 벤치프레스
BUILDERS[2] = function(model, base, t, s)
	newPart(model, { Size = Vector3.new(2.4, 0.8, 6) * s, CFrame = base * CFrame.new(0, 2 * s, 0), Color = t.Main, Material = t.Material })
	for _, z in { -2.4, 2.4 } do
		newPart(model, { Size = Vector3.new(0.6, 1.6, 0.6) * s, CFrame = base * CFrame.new(0, 0.8 * s, z * s), Color = t.Trim, Material = t.TrimMaterial })
	end
	for _, x in { -2.6, 2.6 } do
		newPart(model, { Size = Vector3.new(0.6, 5, 0.6) * s, CFrame = base * CFrame.new(x * s, 2.5 * s, -2.2 * s), Color = t.Trim, Material = t.TrimMaterial })
	end
	dumbbell(model, base * CFrame.new(0, 5 * s, -2.2 * s), t, s, 8)
	cyl(model, base * CFrame.new(-2.6 * s, 5 * s, -2.2 * s), 0.8 * s, 2.8 * s, t.Weight, t.Material, "X")
	cyl(model, base * CFrame.new(2.6 * s, 5 * s, -2.2 * s), 0.8 * s, 2.8 * s, t.Weight, t.Material, "X")
end

-- 러닝머신
BUILDERS[3] = function(model, base, t, s)
	newPart(model, { Size = Vector3.new(3.4, 1, 8) * s, CFrame = base * CFrame.new(0, 0.5 * s, 0), Color = t.Main, Material = t.Material })
	newPart(model, { Size = Vector3.new(2.8, 0.15, 7.4) * s, CFrame = base * CFrame.new(0, 1.05 * s, 0), Color = Color3.fromRGB(30, 30, 35), Material = Enum.Material.Fabric })
	for _, x in { -1.6, 1.6 } do
		newPart(model, { Size = Vector3.new(0.4, 4.5, 0.4) * s, CFrame = base * CFrame.new(x * s, 2.75 * s, -3.6 * s), Color = t.Trim, Material = t.TrimMaterial })
		newPart(model, { Size = Vector3.new(0.3, 0.3, 3) * s, CFrame = base * CFrame.new(x * s, 3.8 * s, -2.2 * s), Color = t.Trim, Material = t.TrimMaterial })
	end
	local screen = newPart(model, { Size = Vector3.new(3.4, 1.8, 0.4) * s, CFrame = base * CFrame.new(0, 5 * s, -3.6 * s) * CFrame.Angles(math.rad(-20), 0, 0), Color = t.Main, Material = t.Material })
	newPart(model, { Size = Vector3.new(2.6, 1.1, 0.1) * s, CFrame = screen.CFrame * CFrame.new(0, 0, 0.22 * s), Color = Color3.fromRGB(80, 255, 120), Material = Enum.Material.Neon })
end

-- 샌드백
BUILDERS[4] = function(model, base, t, s)
	newPart(model, { Size = Vector3.new(5, 0.6, 5) * s, CFrame = base * CFrame.new(0, 0.3 * s, 0), Color = t.Trim, Material = t.TrimMaterial })
	newPart(model, { Size = Vector3.new(0.8, 9, 0.8) * s, CFrame = base * CFrame.new(-2 * s, 4.8 * s, 0), Color = t.Trim, Material = t.TrimMaterial })
	newPart(model, { Size = Vector3.new(3.6, 0.6, 0.6) * s, CFrame = base * CFrame.new(-0.4 * s, 9 * s, 0), Color = t.Trim, Material = t.TrimMaterial })
	newPart(model, { Size = Vector3.new(0.15, 1.2, 0.15) * s, CFrame = base * CFrame.new(1 * s, 8.1 * s, 0), Color = Color3.fromRGB(40, 40, 40) })
	cyl(model, base * CFrame.new(1 * s, 5.2 * s, 0), 4.6 * s, 2.2 * s, t.Main, t.Material, "Y")
	for _, y in { 3.2, 7.2 } do
		cyl(model, base * CFrame.new(1 * s, y * s, 0), 0.3 * s, 2.35 * s, t.Weight, t.TrimMaterial, "Y")
	end
end

-- level: 1~20, base: 바닥 가운데 CFrame (앞쪽이 -Z)
function EquipmentModel.Build(level: number, base: CFrame, dim: boolean?)
	level = math.clamp(level, 1, 20)
	local tierIndex = math.ceil(level / 4)
	local t = TIERS[tierIndex]
	local kind = ((level - 1) % 4) + 1
	local s = 0.9 + level * 0.025

	local model = Instance.new("Model")
	model.Name = "Equipment"
	-- 받침대 (단계가 오를수록 테두리 색이 화려해짐)
	local pad = newPart(model, { Name = "Pad", Size = Vector3.new(11, 0.4, 11), CFrame = base * CFrame.new(0, 0.2, 0), Color = t.Trim:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Rubber })
	newPart(model, { Size = Vector3.new(11.6, 0.3, 11.6), CFrame = base * CFrame.new(0, 0.05, 0), Color = t.Trim, Material = if tierIndex >= 3 then Enum.Material.Neon else t.TrimMaterial })
	BUILDERS[kind](model, base * CFrame.new(0, 0.4, 0), t, s)

	if not dim then
		if t.Sparkle then
			local sparkle = Instance.new("ParticleEmitter")
			sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparkle.Color = ColorSequence.new(t.Trim)
			sparkle.Rate = 4 + level
			sparkle.Lifetime = NumberRange.new(0.8, 1.5)
			sparkle.Speed = NumberRange.new(1, 3)
			sparkle.Size = NumberSequence.new(0.5)
			sparkle.SpreadAngle = Vector2.new(60, 60)
			sparkle.Parent = pad
		end
		if t.Light then
			local light = Instance.new("PointLight")
			light.Color = t.Trim
			light.Range = 16
			light.Brightness = 2
			light.Parent = pad
		end
		if t.Orbit then
			-- 우주 단계: 위에 떠 있는 별 고리
			for i = 0, 5 do
				local angle = math.rad(i * 60)
				newPart(model, { Shape = Enum.PartType.Ball, Size = Vector3.one * 0.9, CFrame = base * CFrame.new(math.cos(angle) * 5, 11, math.sin(angle) * 5), Color = t.Weight, Material = Enum.Material.Neon })
			end
		end
	else
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = math.max(d.Transparency, 0.5)
			end
		end
	end

	model.PrimaryPart = pad
	Lego.Apply(model)
	return model
end

return EquipmentModel
