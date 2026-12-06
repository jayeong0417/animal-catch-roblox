--!nocheck
-- 상점 창: 먹이 / 운동기구 / 우리 / 로벅스
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Foods = require(Shared.Foods)
local Gym = require(Shared.Gym)
local Pens = require(Shared.Pens)
local Products = require(Shared.Products)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content, tabs = Kit.panel(ctx.Gui, "🛒 상점", 600, 540)
	local current = "먹이"
	local TAB_NAMES = { "먹이", "운동기구", "우리", "로벅스" }

	local panel = { Frame = frame }

	local function infoRow(order, title, sub, color)
		local r = Kit.row(content, 64, order)
		Kit.swatch(r, color or T.Gray)
		Kit.label(r, title, { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -260, 0, 26), TextXAlignment = Enum.TextXAlignment.Left })
		Kit.label(r, sub, { Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -260, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })
		return r
	end

	local function buildFoods(data)
		Kit.label(content, "비싼 먹이일수록 좋은 등급 동물이 나올 확률이 올라가요!", { TextColor3 = T.Sub, LayoutOrder = 0 })
		for i, food in Foods.List do
			local owned = data.Foods[food.Id] or 0
			local tier = Rarities.List[food.Tier]
			local sub = string.format("행운 x%s · %s", tostring(food.Luck), if food.Price == 0 then "무료 · 무한" else ("가진 개수 " .. owned))
			local r = infoRow(i, food.Name .. "  [" .. tier.Name .. "]", sub, food.Color)
			r:FindFirstChildOfClass("TextLabel").TextColor3 = tier.Color
			local equipped = data.EquippedFood == food.Id
			if food.Price > 0 then
				Kit.button(r, "💰" .. Format.Number(food.Price), T.Green, function()
					Remotes.Get("BuyFood"):FireServer(food.Id, 1)
				end, { Size = UDim2.fromOffset(80, 40), Position = UDim2.new(1, -258, 0, 12) })
				Kit.button(r, "x10", T.Green, function()
					Remotes.Get("BuyFood"):FireServer(food.Id, 10)
				end, { Size = UDim2.fromOffset(60, 40), Position = UDim2.new(1, -172, 0, 12) })
			end
			Kit.button(r, if equipped then "장착됨" else "장착", if equipped then T.Yellow else T.Blue, function()
				Remotes.Get("EquipFood"):FireServer(food.Id)
			end, { Size = UDim2.fromOffset(100, 40), Position = UDim2.new(1, -106, 0, 12) })
		end
	end

	local function buildGym(data)
		local level = Gym.Levels[data.GymLevel]
		local nextLevel = Gym.Levels[data.GymLevel + 1]
		Kit.label(content, "운동기구를 업그레이드하면 1초마다 오르는 힘이 커져요!", { TextColor3 = T.Sub, LayoutOrder = 0 })
		infoRow(1, "지금: " .. level.Name .. " (Lv." .. data.GymLevel .. ")", "1초에 힘 +" .. Format.Number(data.Computed.TrainGain), T.Orange)
		if nextLevel then
			local r = infoRow(2, "다음: " .. nextLevel.Name, "1초에 힘 +" .. nextLevel.Gain .. " (기본)", T.Yellow)
			Kit.button(r, "💰" .. Format.Number(nextLevel.Cost), if data.Cash >= nextLevel.Cost then T.Green else T.Gray, function()
				Remotes.Get("UpgradeGym"):FireServer()
			end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
		else
			infoRow(2, "최고 레벨이에요! 🏆", "", T.Yellow)
		end
		infoRow(3, "💪 지금 힘: " .. Format.Number(data.Strength), "최대 던지기 거리: " .. math.floor(data.Computed.MaxDistance) .. "m", T.Red)
	end

	local function buildPen(data)
		local slots = data.Computed.Slots
		Kit.label(content, "우리 칸이 많을수록 돈 버는 동물을 더 넣을 수 있어요!", { TextColor3 = T.Sub, LayoutOrder = 0 })
		infoRow(1, "지금 우리: " .. slots .. "칸", "돈으로 늘린 횟수 " .. data.PenUpgrades .. "/" .. Pens.MaxMoneyUpgrades, T.Green)
		if data.PenUpgrades < Pens.MaxMoneyUpgrades and slots < Pens.MaxSlots then
			local cost = Pens.UpgradeCost(data.PenUpgrades)
			local r = infoRow(2, "우리 1칸 늘리기", "돈으로 확장", T.Yellow)
			Kit.button(r, "💰" .. Format.Number(cost), if data.Cash >= cost then T.Green else T.Gray, function()
				Remotes.Get("UpgradePen"):FireServer()
			end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
		else
			infoRow(2, "돈으로는 다 늘렸어요!", "로벅스 탭에서 더 늘릴 수 있어요", T.Yellow)
		end
		local p = Products.DevProducts.PenSlot
		local r = infoRow(3, p.Name .. " (로벅스)", p.Desc, T.Purple)
		Kit.button(r, "R$ " .. p.Price, T.Purple, function()
			Remotes.Get("BuyProduct"):FireServer("PenSlot")
		end, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
	end

	local function buildRobux(data)
		Kit.label(content, "⭐ 영구 상품 (게임패스)", { LayoutOrder = 0, TextXAlignment = Enum.TextXAlignment.Left })
		for i, key in Products.PassOrder do
			local pass = Products.GamePasses[key]
			local owned = data.Computed.Passes[key]
			local r = infoRow(i, pass.Name, pass.Desc, T.Purple)
			Kit.button(r, if owned then "보유 중" else ("R$ " .. pass.Price), if owned then T.Gray else T.Purple, function()
				if not owned then
					Remotes.Get("BuyProduct"):FireServer(key)
				end
			end, { Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -140, 0, 10) })
		end
		Kit.label(content, "🛍 여러 번 살 수 있는 상품", { LayoutOrder = 100, TextXAlignment = Enum.TextXAlignment.Left })
		for i, key in Products.ProductOrder do
			local product = Products.DevProducts[key]
			local r = infoRow(100 + i, product.Name, product.Desc, T.Blue)
			Kit.button(r, "R$ " .. product.Price, T.Purple, function()
				Remotes.Get("BuyProduct"):FireServer(key)
			end, { Size = UDim2.fromOffset(130, 44), Position = UDim2.new(1, -140, 0, 10) })
		end
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.setTabs(frame, tabs, TAB_NAMES, current, function(name)
			current = name
			content.CanvasPosition = Vector2.zero
			panel.Refresh()
		end)
		Kit.clear(content)
		if current == "먹이" then
			buildFoods(data)
		elseif current == "운동기구" then
			buildGym(data)
		elseif current == "우리" then
			buildPen(data)
		else
			buildRobux(data)
		end
		content.CanvasPosition = scroll
	end

	function panel.Open(tab)
		if tab then
			current = tab
		end
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
