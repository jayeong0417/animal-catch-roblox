--!nocheck
-- 운동하기: 켜두면 1초마다 힘이 오른다. 운동 중에는 움직일 수 없다.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gym = require(Shared.Gym)
local Remotes = require(Shared.Remotes)

local GymService = {}
local S

local function setTraining(player: Player, on: boolean)
	local state = S.PlayerState.Get(player)
	if state.Training == on then
		return
	end
	if on and state.Active then
		S.DataService.Notify(player, "동물을 쫓는 중에는 운동할 수 없어요!", "error")
		return
	end
	state.Training = on
	local character = player.Character
	if character then
		local hrp = character:FindFirstChild("HumanoidRootPart")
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

function GymService.Init(services)
	S = services
end

function GymService.Start()
	Remotes.Get("ToggleTrain").OnServerEvent:Connect(function(player)
		if not S.DataService.Get(player) or not S.PlayerState.Cooldown(player, "ToggleTrain", 0.3) then
			return
		end
		setTraining(player, not S.PlayerState.Get(player).Training)
	end)

	while true do
		task.wait(Gym.TrainInterval)
		for _, player in Players:GetPlayers() do
			local data = S.DataService.Get(player)
			if data and S.PlayerState.Get(player).Training then
				data.Strength += S.PlayerState.TrainGain(player, data)
				S.PlayerState.UpdateWalkSpeed(player)
				S.DataService.Dirty(player)
			end
		end
	end
end

return GymService
