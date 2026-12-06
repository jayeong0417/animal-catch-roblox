--!nocheck
-- 돈으로 사는 것들: 먹이, 운동기구 업그레이드, 우리 칸 확장
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Foods = require(Shared.Foods)
local Gym = require(Shared.Gym)
local Pens = require(Shared.Pens)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local ShopService = {}
local S

local function spend(player, data, cost): boolean
	if data.Cash < cost then
		S.DataService.Notify(player, "돈이 부족해요! (" .. Format.Number(cost - data.Cash) .. " 더 필요)", "error")
		return false
	end
	data.Cash -= cost
	return true
end

function ShopService.Init(services)
	S = services
end

function ShopService.Start()
	Remotes.Get("BuyFood").OnServerEvent:Connect(function(player, foodId)
		local data = S.DataService.Get(player)
		local food = typeof(foodId) == "string" and Foods.Get(foodId)
		if not data or not food or not S.PlayerState.Cooldown(player, "Shop", 0.15) then
			return
		end
		if Foods.Owns(data, food.Id) then
			S.DataService.Notify(player, "이미 가지고 있어요! 무한으로 쓸 수 있어요.", "info")
			return
		end
		if not spend(player, data, food.Price) then
			return
		end
		data.Foods[food.Id] = true
		data.EquippedFood = food.Id -- 산 먹이는 바로 장착
		S.DataService.Notify(player, food.Name .. " 구매! 이제 무한으로 던질 수 있어요!", "success")
		S.DataService.Dirty(player)
	end)

	Remotes.Get("EquipFood").OnServerEvent:Connect(function(player, foodId)
		local data = S.DataService.Get(player)
		local food = typeof(foodId) == "string" and Foods.Get(foodId)
		if not data or not food then
			return
		end
		if not Foods.Owns(data, food.Id) then
			S.DataService.Notify(player, "먼저 상점에서 사야 해요!", "error")
			return
		end
		data.EquippedFood = food.Id
		S.DataService.Dirty(player)
	end)

	Remotes.Get("UpgradeGym").OnServerEvent:Connect(function(player)
		local data = S.DataService.Get(player)
		if not data or not S.PlayerState.Cooldown(player, "Shop", 0.15) then
			return
		end
		local nextLevel = Gym.Levels[data.GymLevel + 1]
		if not nextLevel then
			S.DataService.Notify(player, "이미 최고 운동기구예요!", "info")
			return
		end
		if spend(player, data, nextLevel.Cost) then
			data.GymLevel += 1
			S.DataService.Notify(player, "💪 " .. nextLevel.Name .. " 으로 업그레이드! (1초에 힘 +" .. nextLevel.Gain .. ")", "success")
			S.DataService.Dirty(player)
		end
	end)

	Remotes.Get("UpgradePen").OnServerEvent:Connect(function(player)
		local data = S.DataService.Get(player)
		if not data or not S.PlayerState.Cooldown(player, "Shop", 0.15) then
			return
		end
		if data.PenUpgrades >= Pens.MaxMoneyUpgrades or S.PlayerState.Slots(player, data) >= Pens.MaxSlots then
			S.DataService.Notify(player, "돈으로는 더 늘릴 수 없어요! (로벅스 상점을 확인해 보세요)", "info")
			return
		end
		if spend(player, data, Pens.UpgradeCost(data.PenUpgrades)) then
			data.PenUpgrades += 1
			S.DataService.Notify(player, "🏠 우리 칸이 늘었어요!", "success")
			S.DataService.Dirty(player)
		end
	end)
end

return ShopService
