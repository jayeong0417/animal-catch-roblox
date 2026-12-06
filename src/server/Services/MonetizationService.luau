--!nocheck
-- 로벅스 상품 (게임패스 + 개발자 상품) 처리.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared.Products)
local Pens = require(Shared.Pens)
local Remotes = require(Shared.Remotes)
local Format = require(Shared.Format)

local MonetizationService = {}
local S

local function grantProduct(player: Player, key: string): boolean
	local data = S.DataService.Get(player)
	if not data then
		return false
	end
	local ps = S.PlayerState
	if key == "PenSlot" then
		data.RobuxSlots += 1
		S.DataService.Notify(player, "우리 칸이 1칸 늘었어요!", "success")
	elseif key == "LuckPotion" then
		local now = os.time()
		data.LuckPotionEnd = math.max(data.LuckPotionEnd or 0, now) + Products.LuckPotionSeconds
		S.DataService.Notify(player, "🧪 행운 물약! 15분 동안 행운 x2", "success")
	elseif key == "CashPack" then
		local amount = math.max(1000, ps.IncomePerSecond(player, data) * 600)
		data.Cash += amount
		S.DataService.Notify(player, "💵 돈 +" .. Format.Number(amount), "success")
	elseif key == "StrengthPack" then
		local amount = ps.TrainGain(player, data) * 600
		data.Strength += amount
		S.DataService.Notify(player, "🏋️ 힘 +" .. Format.Number(amount), "success")
		ps.UpdateWalkSpeed(player)
	else
		return false
	end
	S.DataService.Dirty(player)
	if S.PenService then
		S.PenService.Render(player)
	end
	return true
end

local function setPass(player: Player, key: string)
	S.PlayerState.Get(player).Passes[key] = true
	S.PlayerState.UpdateWalkSpeed(player)
	S.DataService.Dirty(player)
end

function MonetizationService.Init(services)
	S = services
end

function MonetizationService.Start()
	-- 접속할 때 게임패스 보유 확인
	S.DataService.OnLoaded(function(player)
		for key, pass in Products.GamePasses do
			if pass.Id ~= 0 then
				local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
				if ok and owns then
					setPass(player, key)
				end
			end
		end
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in Products.GamePasses do
			if pass.Id == passId then
				setPass(player, key)
				S.DataService.Notify(player, pass.Name .. " 구매 완료! 고마워요!", "success")
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		local data = player and S.DataService.Get(player)
		if not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		if table.find(data.Receipts, receipt.PurchaseId) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local key
		for k, product in Products.DevProducts do
			if product.Id == receipt.ProductId then
				key = k
			end
		end
		if not key or not grantProduct(player, key) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(data.Receipts, receipt.PurchaseId)
		while #data.Receipts > 50 do
			table.remove(data.Receipts, 1)
		end
		S.DataService.Save(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	Remotes.Get("BuyProduct").OnServerEvent:Connect(function(player, key)
		if typeof(key) ~= "string" or not S.PlayerState.Cooldown(player, "BuyProduct", 1) then
			return
		end
		local data = S.DataService.Get(player)
		if not data then
			return
		end
		local pass = Products.GamePasses[key]
		local product = Products.DevProducts[key]
		if key == "PenSlot" and S.PlayerState.Slots(player, data) >= Pens.MaxSlots then
			S.DataService.Notify(player, "우리가 이미 최대 크기예요!", "error")
			return
		end
		if pass then
			if S.PlayerState.HasPass(player, key) then
				S.DataService.Notify(player, "이미 가지고 있어요!", "info")
			elseif pass.Id == 0 then
				if RunService:IsStudio() then
					setPass(player, key)
					S.DataService.Notify(player, "[테스트] " .. pass.Name .. " 지급 (Studio 전용)", "success")
				else
					S.DataService.Notify(player, "준비 중인 상품이에요!", "error")
				end
			else
				MarketplaceService:PromptGamePassPurchase(player, pass.Id)
			end
		elseif product then
			if product.Id == 0 then
				if RunService:IsStudio() then
					grantProduct(player, key)
				else
					S.DataService.Notify(player, "준비 중인 상품이에요!", "error")
				end
			else
				MarketplaceService:PromptProductPurchase(player, product.Id)
			end
		end
	end)
end

return MonetizationService
