--!nocheck
-- 가방 창: 잡은 동물 목록. 꺼내기 -> 내 우리를 클릭하면 우리에 들어간다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Rarities = require(Shared.Rarities)
local Pens = require(Shared.Pens)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content = Kit.panel(ctx.Gui, "🎒 가방", 600, 540)
	local panel = { Frame = frame }
	local confirmUid = nil

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.clear(content)

		local inPen = {}
		for _, uid in data.Pen do
			inPen[uid] = true
		end
		local list = {}
		for uid, animalId in data.Animals do
			local animal = Biomes.GetAnimal(animalId)
			if animal and not inPen[uid] then
				table.insert(list, { Uid = uid, Animal = animal })
			end
		end
		table.sort(list, function(a, b)
			if a.Animal.Income == b.Animal.Income then
				return a.Uid < b.Uid
			end
			return a.Animal.Income > b.Animal.Income
		end)

		local indexCount = 0
		for _ in data.Index do
			indexCount += 1
		end
		frame.Title.Text = string.format("🎒 가방 (%d/%d)   📖 도감 %d/%d", #list, Pens.InventoryLimit, indexCount, #Biomes.AnimalList)

		if #list == 0 then
			Kit.label(content, "가방이 비었어요. 던지기 선에서 먹이를 던져 동물을 잡아보세요!", { TextColor3 = T.Sub, Size = UDim2.new(1, 0, 0, 60), TextWrapped = true })
		end

		for i, entry in list do
			local animal = entry.Animal
			local rarity = Rarities.List[animal.Rarity]
			local r = Kit.row(content, 64, i)
			Kit.swatch(r, animal.Color)
			Kit.label(r, animal.Name .. "  [" .. rarity.Name .. "]", { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -290, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rarity.Color })
			Kit.label(r, string.format("%s · 💰%s/초 · ⚔️%s", animal.BiomeName, Format.Number(animal.Income), Format.Number(animal.Power)), { Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -290, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })
			local holding = data.Computed.Holding == entry.Uid
			Kit.button(r, if holding then "들고 있음" else "꺼내기", if holding then T.Yellow else T.Green, function()
				Remotes.Get("TakeOut"):FireServer(entry.Uid)
				frame.Visible = false
			end, { Size = UDim2.fromOffset(110, 44), Position = UDim2.new(1, -232, 0, 10) })
			Kit.button(r, if confirmUid == entry.Uid then "정말?" else "놓아주기", T.Red, function()
				if confirmUid == entry.Uid then
					confirmUid = nil
					Remotes.Get("Release"):FireServer(entry.Uid)
				else
					confirmUid = entry.Uid
					panel.Refresh()
				end
			end, { Size = UDim2.fromOffset(110, 44), Position = UDim2.new(1, -116, 0, 10) })
		end
		content.CanvasPosition = scroll
	end

	function panel.Open()
		confirmUid = nil
		ctx.OpenPanel(panel)
		panel.Refresh()
	end

	return panel
end
