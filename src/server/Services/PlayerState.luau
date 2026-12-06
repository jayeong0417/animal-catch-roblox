--!nocheck
-- 저장하지 않는 플레이어 상태(운동 중, 추격 중 등)와 각종 배율 계산.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Gym = require(Shared.Gym)
local Foods = require(Shared.Foods)
local Pens = require(Shared.Pens)
local Biomes = require(Shared.Biomes)
local Products = require(Shared.Products)

local PlayerState = {}
local states = {}
local S

PlayerState.BaseWalkSpeed = 16
PlayerState.StealSlowMultiplier = 0.6 -- 남의 동물 근처에서 속도 (60%)

function PlayerState.Get(player: Player)
	local state = states[player]
	if not state then
		state = {
			Training = false,
			Holding = nil, -- 꺼내 든 동물 uid
			Active = nil, -- 내가 불러낸 야생 동물
			Slowed = false,
			Battling = false,
			Passes = {}, -- [passKey] = true
			Cooldowns = {},
		}
		states[player] = state
	end
	return state
end

-- key 별 쿨다운. 사용 가능하면 true
function PlayerState.Cooldown(player: Player, key: string, seconds: number): boolean
	local state = PlayerState.Get(player)
	local now = os.clock()
	if (state.Cooldowns[key] or 0) > now then
		return false
	end
	state.Cooldowns[key] = now + seconds
	return true
end

function PlayerState.HasPass(player: Player, passKey: string): boolean
	return PlayerState.Get(player).Passes[passKey] == true
end

function PlayerState.MoneyMult(player: Player): number
	return if PlayerState.HasPass(player, "DoubleMoney") then 2 else 1
end

function PlayerState.StrengthMult(player: Player): number
	return if PlayerState.HasPass(player, "DoubleStrength") then 2 else 1
end

function PlayerState.LuckMult(player: Player, data): number
	local mult = 1
	if PlayerState.HasPass(player, "Lucky") then
		mult *= Products.LuckPassMultiplier
	end
	if (data.LuckPotionEnd or 0) > os.time() then
		mult *= Products.LuckPotionMultiplier
	end
	return mult
end

function PlayerState.Luck(player: Player, data): number
	local food = Foods.Get(data.EquippedFood) or Foods.Get(Foods.Default)
	return food.Luck * PlayerState.LuckMult(player, data)
end

function PlayerState.Slots(player: Player, data): number
	local slots = Pens.BaseSlots + data.PenUpgrades + data.RobuxSlots
	if PlayerState.HasPass(player, "VipPen") then
		slots += Pens.VipPassSlots
	end
	return math.min(slots, Pens.MaxSlots)
end

function PlayerState.IncomePerSecond(player: Player, data): number
	local total = 0
	for _, uid in data.Pen do
		local animal = Biomes.GetAnimal(data.Animals[uid])
		if animal then
			total += animal.Income
		end
	end
	return total * PlayerState.MoneyMult(player)
end

function PlayerState.TrainGain(player: Player, data): number
	local level = Gym.Levels[data.GymLevel] or Gym.Levels[1]
	return level.Gain * PlayerState.StrengthMult(player)
end

function PlayerState.UpdateWalkSpeed(player: Player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local data = S.DataService.Get(player)
	if not humanoid or not data then
		return
	end
	local state = PlayerState.Get(player)
	if state.Training then
		humanoid.WalkSpeed = 0
		humanoid.JumpPower = 0
		humanoid.JumpHeight = 0
		return
	end
	humanoid.JumpPower = 50
	humanoid.JumpHeight = 7.2
	local speed = PlayerState.BaseWalkSpeed + Gym.WalkBonus(data.Strength)
	if PlayerState.HasPass(player, "FastRunner") then
		speed += Products.FastRunnerBonus
	end
	if state.Slowed then
		speed *= PlayerState.StealSlowMultiplier
	end
	humanoid.WalkSpeed = speed
end

function PlayerState.Init(services)
	S = services
	S.DataService.SetSnapshotHook(function(player, data)
		local state = PlayerState.Get(player)
		return {
			MaxDistance = Gym.MaxDistance(data.Strength),
			Luck = PlayerState.Luck(player, data),
			LuckMult = PlayerState.LuckMult(player, data),
			IncomePerSecond = PlayerState.IncomePerSecond(player, data),
			TrainGain = PlayerState.TrainGain(player, data),
			XpNeeded = Gym.XpNeeded(data.Level),
			LevelStrength = Gym.LevelStrength(data.Level),
			Slots = PlayerState.Slots(player, data),
			Passes = state.Passes,
			Training = state.Training,
			Holding = state.Holding,
			Slowed = state.Slowed,
			LuckPotionLeft = math.max(0, (data.LuckPotionEnd or 0) - os.time()),
		}
	end)
end

function PlayerState.Start()
	local function onCharacter(player)
		player.CharacterAdded:Connect(function()
			local state = PlayerState.Get(player)
			state.Training = false
			state.Holding = nil
			task.wait(0.2)
			PlayerState.UpdateWalkSpeed(player)
			S.DataService.Dirty(player)
		end)
	end
	Players.PlayerAdded:Connect(onCharacter)
	for _, player in Players:GetPlayers() do
		onCharacter(player)
	end
	S.DataService.OnLoaded(function(player)
		PlayerState.UpdateWalkSpeed(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		task.defer(function()
			states[player] = nil
		end)
	end)
end

return PlayerState
