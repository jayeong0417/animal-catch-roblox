--!nocheck
-- 운동 동작. 서버가 캐릭터에 TrainKind 속성(1~4)을 붙이면 모든 클라이언트가 각자 그 캐릭터의 관절을 움직여 보여준다.
--   1 아령: 양팔을 번갈아 머리 위로 들어올리기 (손에 아령)
--   2 벤치프레스: 양팔을 같이 쭉 밀어 올리기 (손에 큰 원판 아령)
--   3 러닝머신: 제자리 달리기 (팔다리 번갈아 흔들기 + 통통 튀기)
--   4 샌드백: 양주먹 번갈아 앞으로 펀치 (손에 권투 장갑)
-- R6, R15 캐릭터 모두 지원. 진짜 애니메이션을 만들면 이 파일 대신 Animation 재생으로 바꾸면 된다.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Animator = {}

local active = {} -- [character] = rig

local function findJoints(character)
	local r15 = character:FindFirstChild("RightUpperArm") ~= nil
	local function joint(partName, jointName)
		local p = character:FindFirstChild(partName)
		return p and p:FindFirstChild(jointName)
	end
	if r15 then
		return {
			R15 = true,
			RightArm = joint("RightUpperArm", "RightShoulder"),
			LeftArm = joint("LeftUpperArm", "LeftShoulder"),
			RightLeg = joint("RightUpperLeg", "RightHip"),
			LeftLeg = joint("LeftUpperLeg", "LeftHip"),
			Root = joint("LowerTorso", "Root"),
			RightHand = character:FindFirstChild("RightHand"),
			LeftHand = character:FindFirstChild("LeftHand"),
		}
	end
	return {
		R15 = false,
		RightArm = joint("Torso", "Right Shoulder"),
		LeftArm = joint("Torso", "Left Shoulder"),
		RightLeg = joint("Torso", "Right Hip"),
		LeftLeg = joint("Torso", "Left Hip"),
		Root = joint("HumanoidRootPart", "RootJoint"),
		RightHand = character:FindFirstChild("Right Arm"),
		LeftHand = character:FindFirstChild("Left Arm"),
	}
end

-- 팔/다리를 앞(+)뒤(-)로 돌리는 CFrame. R15 는 X축, R6 는 Z축(왼쪽은 반대 방향)
local function swing(rig, name, angle)
	if rig.R15 then
		return CFrame.Angles(angle, 0, 0)
	end
	local sign = if name == "LeftArm" or name == "LeftLeg" then -1 else 1
	return CFrame.Angles(0, 0, sign * angle)
end

local function prop(rig, hand, kind)
	if not hand then
		return nil
	end
	local gripOffset = if rig.R15 then CFrame.new(0, -0.3, 0) else CFrame.new(0, -1.1, 0)
	local cf = hand.CFrame * gripOffset
	local model = Instance.new("Model")
	model.Name = "WorkoutProp"
	local function piece(shape, size, color, offset, material)
		local p = Instance.new("Part")
		p.Shape = shape
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = cf * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = p
		weld.Parent = p
		p.Parent = model
		return p
	end
	if kind == 1 or kind == 2 then
		local plate = if kind == 1 then 1.1 else 1.8
		local length = if kind == 1 then 1.8 else 2.6
		piece(Enum.PartType.Cylinder, Vector3.new(length, 0.3, 0.3), Color3.fromRGB(90, 90, 100), CFrame.new())
		for _, side in { -1, 1 } do
			piece(Enum.PartType.Cylinder, Vector3.new(0.4, plate, plate), if kind == 1 then Color3.fromRGB(255, 90, 90) else Color3.fromRGB(60, 60, 70), CFrame.new(side * length * 0.42, 0, 0))
		end
	elseif kind == 4 then
		piece(Enum.PartType.Ball, Vector3.one * 1.3, Color3.fromRGB(230, 40, 40), CFrame.new(0, 0.1, 0))
	end
	model.Parent = hand.Parent
	return model
end

local function setup(character, kind)
	local rig = findJoints(character)
	rig.Kind = kind
	rig.Start = os.clock()
	rig.Original = {}
	for _, name in { "RightArm", "LeftArm", "RightLeg", "LeftLeg", "Root" } do
		if rig[name] then
			rig.Original[name] = rig[name].C0
		end
	end
	rig.Props = {}
	if kind ~= 3 then
		table.insert(rig.Props, prop(rig, rig.RightHand, kind))
		table.insert(rig.Props, prop(rig, rig.LeftHand, kind))
	end
	return rig
end

local function teardown(rig)
	for name, c0 in rig.Original do
		if rig[name] and rig[name].Parent then
			rig[name].C0 = c0
		end
	end
	for _, p in rig.Props do
		if p then
			p:Destroy()
		end
	end
end

local function pose(rig, name, angle, extra)
	local joint = rig[name]
	local original = rig.Original[name]
	if joint and original then
		joint.C0 = original * swing(rig, name, angle) * (extra or CFrame.new())
	end
end

local function animate(rig)
	local t = os.clock() - rig.Start
	local kind = rig.Kind
	local bob = 0
	if kind == 1 then
		-- 아령: 번갈아 위로 쭉
		local r = (math.sin(t * 5) + 1) / 2
		local l = (math.sin(t * 5 + math.pi) + 1) / 2
		pose(rig, "RightArm", math.rad(40 + 130 * r))
		pose(rig, "LeftArm", math.rad(40 + 130 * l))
		bob = 0.1 * math.abs(math.sin(t * 5))
	elseif kind == 2 then
		-- 벤치프레스: 같이 밀어 올리기
		local up = (math.sin(t * 4) + 1) / 2
		pose(rig, "RightArm", math.rad(90 + 80 * up))
		pose(rig, "LeftArm", math.rad(90 + 80 * up))
		pose(rig, "RightLeg", math.rad(20 * up))
		pose(rig, "LeftLeg", math.rad(20 * up))
		bob = -0.25 * (1 - up)
	elseif kind == 3 then
		-- 러닝머신: 제자리 달리기
		local s = math.sin(t * 11)
		pose(rig, "RightArm", math.rad(55 * s))
		pose(rig, "LeftArm", math.rad(-55 * s))
		pose(rig, "RightLeg", math.rad(-50 * s))
		pose(rig, "LeftLeg", math.rad(50 * s))
		bob = 0.35 * math.abs(math.sin(t * 11))
	elseif kind == 4 then
		-- 샌드백: 번갈아 펀치
		local phase = (t * 3.5) % 2
		local right = math.max(0, math.sin(math.min(phase, 1) * math.pi))
		local left = math.max(0, math.sin(math.max(phase - 1, 0) * math.pi))
		pose(rig, "RightArm", math.rad(30 + 65 * right))
		pose(rig, "LeftArm", math.rad(30 + 65 * left))
		bob = 0.08 * math.abs(math.sin(t * 7))
	end
	if rig.Root and rig.Original.Root then
		rig.Root.C0 = rig.Original.Root + Vector3.new(0, bob, 0)
	end
end

function Animator.Start()
	RunService.RenderStepped:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				local kind = character:GetAttribute("TrainKind")
				local rig = active[character]
				if kind and rig and rig.Kind ~= kind then
					teardown(rig)
					rig = nil
					active[character] = nil
				end
				if kind and not rig then
					rig = setup(character, kind)
					active[character] = rig
				elseif not kind and rig then
					teardown(rig)
					active[character] = nil
					rig = nil
				end
				if rig then
					animate(rig)
				end
			end
		end
		-- 사라진 캐릭터 정리
		for character, rig in active do
			if not character.Parent then
				teardown(rig)
				active[character] = nil
			end
		end
	end)
end

return Animator
