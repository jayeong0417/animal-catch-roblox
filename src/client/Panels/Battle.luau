--!nocheck
-- 대결 창: 경기장 NPC 단계 대결 / 플레이어 PvP, 그리고 자동 전투 화면.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Biomes = require(Shared.Biomes)
local Battle = require(Shared.Battle)
local Rarities = require(Shared.Rarities)
local Format = require(Shared.Format)
local Remotes = require(Shared.Remotes)

return function(ctx)
	local Kit = ctx.Kit
	local T = Kit.Theme
	local frame, content, tabs = Kit.panel(ctx.Gui, "⚔️ 대결", 600, 540)
	local panel = { Frame = frame }
	local current = "경기장"

	local function animalRow(order, animal, buttonText, color, onClick)
		local rarity = Rarities.List[animal.Rarity]
		local r = Kit.row(content, 64, order)
		Kit.swatch(r, animal.Color)
		Kit.label(r, animal.Name .. "  [" .. rarity.Name .. "]", { Position = UDim2.fromOffset(64, 6), Size = UDim2.new(1, -230, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = rarity.Color })
		Kit.label(r, "⚔️ 힘 " .. Format.Number(animal.Power) .. " · ❤️ " .. Format.Number(animal.Power * Battle.HpPerPower), { Position = UDim2.fromOffset(64, 34), Size = UDim2.new(1, -230, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })
		Kit.button(r, buttonText, color, onClick, { Size = UDim2.fromOffset(150, 44), Position = UDim2.new(1, -160, 0, 10) })
	end

	local function buildArena(data)
		local stageIndex = math.clamp(data.BattleStage, 1, Battle.StageCount)
		local stage = Battle.Stages[stageIndex]
		local enemy = Biomes.GetAnimal(stage.AnimalId)
		local info = Kit.row(content, 96, 0)
		Kit.swatch(info, enemy.Color, 70)
		Kit.label(info, string.format("%d단계 / %d  ·  상대: %s", stageIndex, Battle.StageCount, stage.Name), { Position = UDim2.fromOffset(92, 8), Size = UDim2.new(1, -100, 0, 28), TextXAlignment = Enum.TextXAlignment.Left })
		Kit.label(info, string.format("⚔️ 힘 %s  ·  이기면 💰%s", Format.Number(stage.Power), Format.Number(stage.Reward)), { Position = UDim2.fromOffset(92, 38), Size = UDim2.new(1, -100, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Yellow })
		Kit.label(info, "지면 보상 없이 1단계로! (동물은 안 잃어요) · 최고 " .. data.BestStage .. "단계", { Position = UDim2.fromOffset(92, 66), Size = UDim2.new(1, -100, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Sub })

		Kit.button(content, "🏟 경기장으로 이동", T.Purple, function()
			Remotes.Get("Teleport"):FireServer("Arena")
		end, { Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 1 })
		Kit.label(content, "싸울 동물을 고르세요 (힘 순서)", { LayoutOrder = 2, TextColor3 = T.Sub, TextXAlignment = Enum.TextXAlignment.Left })

		local list = {}
		for uid, animalId in data.Animals do
			local animal = Biomes.GetAnimal(animalId)
			if animal then
				table.insert(list, { Uid = uid, Animal = animal })
			end
		end
		table.sort(list, function(a, b)
			if a.Animal.Power == b.Animal.Power then
				return a.Uid < b.Uid
			end
			return a.Animal.Power > b.Animal.Power
		end)
		if #list == 0 then
			Kit.label(content, "아직 동물이 없어요. 먼저 동물을 잡아오세요!", { LayoutOrder = 3, TextColor3 = T.Sub })
		end
		for i = 1, math.min(#list, 40) do
			local entry = list[i]
			animalRow(i + 3, entry.Animal, "대결!", T.Red, function()
				Remotes.Get("BattleNPC"):FireServer(entry.Uid)
			end)
		end
	end

	local function buildPvp(data)
		Kit.label(content, "서로 가장 힘센 동물로 자동 대결! 이기면 상대 동물 힘 x" .. Battle.PvpRewardPerPower .. " 만큼 돈을 받아요.", { LayoutOrder = 0, TextColor3 = T.Sub, TextWrapped = true, Size = UDim2.new(1, 0, 0, 48) })
		local others = 0
		for i, player in Players:GetPlayers() do
			if player ~= Players.LocalPlayer then
				others += 1
				local r = Kit.row(content, 60, i)
				Kit.label(r, "👤 " .. player.DisplayName, { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -180, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
				Kit.button(r, "도전!", T.Red, function()
					Remotes.Get("PvpRequest"):FireServer(player.UserId)
				end, { Size = UDim2.fromOffset(140, 44), Position = UDim2.new(1, -150, 0, 8) })
			end
		end
		if others == 0 then
			Kit.label(content, "지금 서버에 다른 플레이어가 없어요.", { LayoutOrder = 1, TextColor3 = T.Sub })
		end
	end

	function panel.Refresh()
		local data = ctx.GetData()
		if not frame.Visible or not data then
			return
		end
		local scroll = content.CanvasPosition
		Kit.setTabs(frame, tabs, { "경기장", "플레이어 대결" }, current, function(name)
			current = name
			panel.Refresh()
		end)
		Kit.clear(content)
		if current == "경기장" then
			buildArena(data)
		else
			buildPvp(data)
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

	-------------------------------------------------------------------------
	-- 전투 화면
	-------------------------------------------------------------------------
	local viewer = Kit.new("Frame", {
		Name = "BattleViewer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(640, 330),
		BackgroundColor3 = T.Bg,
		Visible = false,
		ZIndex = 10,
		Parent = ctx.Gui,
	})
	Kit.corner(viewer, 16)
	Kit.stroke(viewer, T.Yellow, 3)
	Kit.autoScale(viewer)

	local function side(xScale, color)
		local holder = Kit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.new(xScale, 10, 0, 50), Size = UDim2.new(0.5, -20, 0, 200), Parent = viewer })
		local swatch = Kit.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(90, 90), BackgroundColor3 = color, Parent = holder })
		Kit.corner(swatch, 14)
		Kit.stroke(swatch, Color3.new(0, 0, 0), 3)
		local name = Kit.label(holder, "", { Position = UDim2.fromOffset(0, 96), Size = UDim2.new(1, 0, 0, 28) })
		local owner = Kit.label(holder, "", { Position = UDim2.fromOffset(0, 124), Size = UDim2.new(1, 0, 0, 20), TextColor3 = T.Sub })
		local barBg = Kit.new("Frame", { Position = UDim2.fromOffset(0, 150), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = Color3.fromRGB(60, 20, 20), Parent = holder })
		Kit.corner(barBg, 8)
		local bar = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Green, Parent = barBg })
		Kit.corner(bar, 8)
		local hp = Kit.label(barBg, "", { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		return { Holder = holder, Swatch = swatch, Name = name, Owner = owner, Bar = bar, Hp = hp }
	end

	local title = Kit.label(viewer, "", { Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 32) })
	local left = side(0, T.Blue)
	local right = side(0.5, T.Red)
	Kit.label(viewer, "VS", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.fromOffset(60, 40), TextColor3 = T.Yellow, Font = Enum.Font.GothamBlack })
	local logLabel = Kit.label(viewer, "", { Position = UDim2.new(0, 10, 0, 254), Size = UDim2.new(1, -20, 0, 28), TextColor3 = T.Yellow })
	local closeBtn = Kit.button(viewer, "닫기", T.Gray, function()
		viewer.Visible = false
	end, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 286), Size = UDim2.fromOffset(140, 36) })

	local playing = 0
	local function setHp(s, hp, maxHp)
		local ratio = math.clamp(hp / maxHp, 0, 1)
		TweenService:Create(s.Bar, TweenInfo.new(0.25), { Size = UDim2.fromScale(ratio, 1) }):Play()
		s.Bar.BackgroundColor3 = if ratio > 0.5 then T.Green elseif ratio > 0.2 then T.Yellow else T.Red
		s.Hp.Text = Format.Number(hp) .. " / " .. Format.Number(maxHp)
	end

	local function shake(s)
		local base = s.Swatch.Position
		for _, dx in { 8, -8, 5, -5, 0 } do
			s.Swatch.Position = base + UDim2.fromOffset(dx, 0)
			task.wait(0.03)
		end
		s.Swatch.Position = base
	end

	function panel.ShowResult(result)
		playing += 1
		local token = playing
		frame.Visible = false
		viewer.Visible = true
		closeBtn.Visible = false
		local meAnimal = Biomes.GetAnimal(result.Me.AnimalId)
		local enemyAnimal = Biomes.GetAnimal(result.Enemy.AnimalId)
		title.Text = if result.Mode == "NPC" then ("⚔️ 경기장 " .. result.Stage .. "단계") else "⚔️ 플레이어 대결"
		left.Name.Text = result.Me.Name
		right.Name.Text = result.Enemy.Name
		left.Owner.Text = (result.Me.Owner or "나") .. " · 힘 " .. Format.Number(result.Me.Power)
		right.Owner.Text = (result.Enemy.Owner or "야생") .. " · 힘 " .. Format.Number(result.Enemy.Power)
		left.Swatch.BackgroundColor3 = meAnimal and meAnimal.Color or T.Blue
		right.Swatch.BackgroundColor3 = enemyAnimal and enemyAnimal.Color or T.Red
		setHp(left, result.Me.MaxHp, result.Me.MaxHp)
		setHp(right, result.Enemy.MaxHp, result.Enemy.MaxHp)
		logLabel.Text = "준비... 시작!"
		task.wait(0.8)

		for _, e in result.Log do
			if token ~= playing then
				return
			end
			local attacker = if e.Attacker == 1 then result.Me.Name else result.Enemy.Name
			local target = if e.Attacker == 1 then right else left
			if e.Dodge then
				logLabel.Text = attacker .. "의 공격! ...하지만 피했다!"
			elseif e.Crit then
				logLabel.Text = "💥 " .. attacker .. "의 치명타! -" .. Format.Number(e.Damage)
			else
				logLabel.Text = attacker .. "의 공격! -" .. Format.Number(e.Damage)
			end
			setHp(left, e.HpA, result.Me.MaxHp)
			setHp(right, e.HpB, result.Enemy.MaxHp)
			if not e.Dodge then
				task.spawn(shake, target)
			end
			task.wait(0.45)
		end
		if token ~= playing then
			return
		end

		if result.Win then
			logLabel.Text = "🏆 승리! 💰 +" .. Format.Number(result.Reward)
			Kit.bigText(ctx.Gui, "승리!", T.Yellow)
			if result.Cleared then
				Kit.toast("🎉 모든 단계를 클리어했어요! 최고 단계에 계속 도전할 수 있어요.", "rare")
			end
		else
			logLabel.Text = if result.Mode == "NPC" then "패배... 1단계로 돌아가요 (동물은 안 잃어요)" else "패배... 다음엔 이길 수 있어요!"
			Kit.bigText(ctx.Gui, "패배...", T.Red)
		end
		closeBtn.Visible = true
	end

	Remotes.Get("BattleResult").OnClientEvent:Connect(function(result)
		task.spawn(panel.ShowResult, result)
	end)

	-------------------------------------------------------------------------
	-- PvP 신청 받기
	-------------------------------------------------------------------------
	local invite = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 90),
		Size = UDim2.fromOffset(460, 130),
		BackgroundColor3 = T.Panel,
		Visible = false,
		ZIndex = 15,
		Parent = ctx.Gui,
	})
	Kit.corner(invite, 14)
	Kit.stroke(invite, T.Red, 3)
	Kit.autoScale(invite)
	local inviteText = Kit.label(invite, "", { Position = UDim2.fromOffset(10, 8), Size = UDim2.new(1, -20, 0, 56), TextWrapped = true })
	local inviteFrom = nil
	local function respond(accept)
		invite.Visible = false
		if inviteFrom then
			Remotes.Get("PvpRespond"):FireServer(inviteFrom, accept)
			inviteFrom = nil
		end
	end
	Kit.button(invite, "수락", T.Green, function()
		respond(true)
	end, { Position = UDim2.new(0.5, -150, 0, 74), Size = UDim2.fromOffset(140, 44) })
	Kit.button(invite, "거절", T.Red, function()
		respond(false)
	end, { Position = UDim2.new(0.5, 10, 0, 74), Size = UDim2.fromOffset(140, 44) })

	Remotes.Get("PvpInvite").OnClientEvent:Connect(function(info)
		inviteFrom = info.FromUserId
		inviteText.Text = string.format("⚔️ %s님이 대결을 신청했어요!\n상대: %s (힘 %s)", info.FromName, info.AnimalName, Format.Number(info.Power))
		invite.Visible = true
		local myFrom = inviteFrom
		task.delay(15, function()
			if inviteFrom == myFrom then
				invite.Visible = false
				inviteFrom = nil
			end
		end)
	end)

	return panel
end
