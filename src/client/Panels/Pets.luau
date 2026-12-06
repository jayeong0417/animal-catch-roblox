--!nocheck
-- 펫 창 (화면 오른쪽 "펫" 버튼): 우리 안 동물 명단 + 최고 펫 장착
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "🐾 펫", 560, 540)
	local panel = { Frame = frame }

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.clear(content)
		frame.Title.Text = string.format("🐾 우리 (%d/%d칸)", #data.Pen, data.Computed.Slots)

		local top = Kit.row(content, 64, 0)
		Kit.label(top, "💰 1초에 " .. Format.Number(data.Computed.IncomePerSecond) .. " 벌어요", { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -230, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Yellow })
		Kit.button(top, "⭐ 최고 펫 장착", T.Orange, function()
			Remotes.Get("EquipBest"):FireServer()
		end, { Size = UDim2.fromOffset(200, 48), Position = UDim2.new(1, -210, 0, 8) })

		if #data.Pen == 0 then
			Kit.label(content, "우리가 비었어요. 가방에서 동물을 꺼내 내 우리 바닥을 클릭하거나, '최고 펫 장착' 을 눌러보세요!", { TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 70), TextWrapped = true, LayoutOrder = 1 })
		end

		for i, uid in data.Pen do
			local animal = Biomes.GetAnimal(data.Animals[uid])
			if animal then
				local rarity = Rarities.List[animal.Rarity]
				local r = Kit.row(content, 64, i + 1)
				Kit.swatch(r, animal.Color)
				Kit.label(r, animal.Name .. "  [" .. rarity.Name .. "]", { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -190, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rarity.Color })
				Kit.label(r, string.format("%s · 💰%s/초 · ⚔️%s", animal.BiomeName, Format.Number(animal.Income), Format.Number(animal.Power)), { Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -190, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })
				Kit.button(r, "빼기", T.Red, function()
					Remotes.Get("RemoveFromPen"):FireServer(uid)
				end, { Size = UDim2.fromOffset(100, 44), Position = UDim2.new(1, -110, 0, 10) })
			end
		end
		content.CanvasPosition = scroll
	end

	function panel.Open()
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
