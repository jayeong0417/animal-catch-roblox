--!nocheck
-- 레고 같은 재질: 플라스틱 + 윗면 스터드(뽈록뽈록) + 아랫면 홈.
-- 모델이나 폴더를 넣으면 안의 모든 파트에 적용한다.
local Lego = {}

function Lego.ApplyPart(p: BasePart)
	if p:IsA("SpawnLocation") or p:IsA("Part") or p:IsA("WedgePart") then
		p.Material = Enum.Material.Plastic
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
	elseif p:IsA("BasePart") then
		p.Material = Enum.Material.Plastic
	end
end

function Lego.Apply(root: Instance)
	if root:IsA("BasePart") then
		Lego.ApplyPart(root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			Lego.ApplyPart(d)
		end
	end
	return root
end

return Lego
