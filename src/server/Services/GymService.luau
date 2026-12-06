--!nocheck
-- 개인 운동기구 (각 우리 앞에 하나씩, 주인만 사용 가능).
-- 운동하기를 켜면 1초마다 경험치가 오르고, 경험치를 다 채우면 레벨 업 -> 힘이 오른다.
-- 운동기구 옆 표지판의 업그레이드 버튼으로 운동기구를 업그레이드 (20단계, 단계마다 모양이 바뀜).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gym = require(Shared.Gym)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)
local EquipmentModel = require(Shared.EquipmentModel)

local GymService = {}
local S

local function updateSign(plot, data)
	local level = if data then data.GymLevel else 1
	local current = Gym.Levels[level]
	local nextLevel = Gym.Levels[level + 1]
	local text
	if not plot.Owner then
		text = "💪 운동기구\n주인 없음"
	elseif nextLevel then
		text = string.format("💪 %d단계 %s\n경험치 +%s/초\n다음: %s\n💰 %s", level, current.Name, Format.Number(current.Gain), nextLevel.Name, Format.Number(nextLevel.Cost))
	else
		text = string.format("💪 %d단계 %s\n경험치 +%s/초\n🏆 최고 단계!", level, current.Name, Format.Number(current.Gain))
	end
	S.MapService.SetSignText(plot.UpgradeSign, text)
end

-- 우리 앞 운동기구 모델 다시 만들기
function GymService.RenderPlot(plot)
	local data = plot.Owner and S.DataService.Get(plot.Owner)
	plot.EquipFolder:ClearAllChildren()
	local model = EquipmentModel.Build(if data then data.GymLevel else 1, plot.EquipBase, data == nil)
	model.Parent = plot.EquipFolder
	updateSign(plot, data)
end

function GymService.Render(player: Player)
	local plot = S.MapService.GetPlot(player)
	if plot then
		GymService.RenderPlot(plot)
	end
end

local function setTraining(player: Player, on: boolean)
	local state = S.PlayerState.Get(player)
	if state.Training == on then
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if on then
		if state.Active then
			S.DataService.Notify(player, "동물을 쫓는 중에는 운동할 수 없어요!", "error")
			return
		end
		local plot = S.MapService.GetPlot(player)
		if not plot or not hrp then
			return
		end
		local flat = Vector3.new(hrp.Position.X, 0, hrp.Position.Z)
		if (flat - plot.EquipCenter).Magnitude > Gym.UseDistance then
			S.DataService.Notify(player, "내 우리 앞 운동기구에 가서 운동할 수 있어요!", "error")
			return
		end
		-- 운동기구 앞에 서기
		character:PivotTo(CFrame.lookAt(plot.EquipCenter + Vector3.new(0, 3, 7), plot.EquipCenter + Vector3.new(0, 3, 0)))
	end
	state.Training = on
	if character then
		local existing = character:FindFirstChild("TrainingDumbbell")
		if existing then
			existing:Destroy()
		end
		if on and hrp then
			-- 머리 위에 아령 (임시 연출)
			local barCf = hrp.CFrame * CFrame.new(0, 4, 0)
			local bar = Instance.new("Part")
			bar.Name = "TrainingDumbbell"
			bar.Size = Vector3.new(4, 0.4, 0.4)
			bar.Color = Color3.fromRGB(70, 70, 70)
			bar.CanCollide = false
			bar.Massless = true
			bar.CFrame = barCf
			for _, side in { -1, 1 } do
				local w = Instance.new("Part")
				w.Shape = Enum.PartType.Ball
				w.Size = Vector3.new(1.2, 1.2, 1.2)
				w.Color = Color3.fromRGB(30, 30, 30)
				w.CanCollide = false
				w.Massless = true
				w.CFrame = barCf * CFrame.new(side * 2, 0, 0)
				w.Parent = bar
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = bar
				weld.Part1 = w
				weld.Parent = w
			end
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hrp
			weld.Part1 = bar
			weld.Parent = bar
			bar.Parent = character
		end
	end
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)
end

GymService.SetTraining = setTraining

-- 경험치 추가 (레벨 업 처리 포함)
function GymService.AddXp(player: Player, amount: number)
	local data = S.DataService.Get(player)
	if not data then
		return
	end
	data.Xp += amount
	local gained = 0
	local levels = 0
	while data.Xp >= Gym.XpNeeded(data.Level) do
		data.Xp -= Gym.XpNeeded(data.Level)
		local strength = Gym.LevelStrength(data.Level)
		data.Strength += strength
		gained += strength
		data.Level += 1
		levels += 1
	end
	if levels > 0 then
		S.DataService.Notify(player, string.format("⭐ 레벨 업! Lv.%d  (힘 +%s)", data.Level, Format.Number(gained)), "success")
		S.PlayerState.UpdateWalkSpeed(player)
	end
	S.DataService.Dirty(player)
end

local function upgrade(player: Player)
	local data = S.DataService.Get(player)
	if not data or not S.PlayerState.Cooldown(player, "UpgradeGym", 0.3) then
		return
	end
	local nextLevel = Gym.Levels[data.GymLevel + 1]
	if not nextLevel then
		S.DataService.Notify(player, "이미 최고 단계 운동기구예요!", "info")
		return
	end
	if data.Cash < nextLevel.Cost then
		S.DataService.Notify(player, "돈이 부족해요! (" .. Format.Number(nextLevel.Cost - data.Cash) .. " 더 필요)", "error")
		return
	end
	data.Cash -= nextLevel.Cost
	data.GymLevel += 1
	S.DataService.Notify(player, string.format("💪 %d단계 %s 으로 업그레이드! (경험치 +%s/초)", data.GymLevel, nextLevel.Name, Format.Number(nextLevel.Gain)), "success")
	GymService.Render(player)
	S.DataService.Dirty(player)
end

function GymService.Init(services)
	S = services
end

function GymService.Start()
	for _, plot in S.MapService.GetPlots() do
		GymService.RenderPlot(plot)
		plot.TrainPrompt.Triggered:Connect(function(player)
			if plot.Owner ~= player then
				S.DataService.Notify(player, "다른 사람의 운동기구예요! 내 우리 앞 운동기구를 써 주세요.", "error")
				return
			end
			setTraining(player, not S.PlayerState.Get(player).Training)
		end)
		plot.UpgradeClick.MouseClick:Connect(function(player)
			if plot.Owner ~= player then
				S.DataService.Notify(player, "다른 사람의 운동기구예요!", "error")
				return
			end
			upgrade(player)
		end)
	end

	Remotes.Get("ToggleTrain").OnServerEvent:Connect(function(player)
		if not S.DataService.Get(player) or not S.PlayerState.Cooldown(player, "ToggleTrain", 0.3) then
			return
		end
		setTraining(player, not S.PlayerState.Get(player).Training)
	end)
	Remotes.Get("UpgradeGym").OnServerEvent:Connect(upgrade)

	while true do
		task.wait(Gym.TrainInterval)
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and S.PlayerState.Get(player).Training then
				GymService.AddXp(player, S.PlayerState.TrainGain(player, data))
			end
		end
	end
end

return GymService
