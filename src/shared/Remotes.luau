--!nocheck
-- 서버와 클라이언트가 주고받는 모든 RemoteEvent 목록.
-- 서버에서 처음 require 하면 ReplicatedStorage.Remotes 폴더에 만들어지고,
-- 클라이언트는 만들어질 때까지 기다린다.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EVENTS = {
	"RequestData", -- C->S 처음 데이터 요청
	"DataUpdate", -- S->C 내 데이터 스냅샷
	"Notify", -- S->C 알림 메시지
	"Throw", -- C->S 먹이 던지기 (파워 0~1)
	"ThrowFx", -- S->All 먹이 날아가는 연출
	"ChaseStart", -- S->C 동물이 나타남, 추격 시작
	"ChaseEnd", -- S->C 추격 결과
	"ToggleTrain", -- C->S 운동하기 켜기/끄기
	"BuyFood", -- C->S 먹이 구매
	"EquipFood", -- C->S 먹이 장착
	"UpgradeGym", -- C->S 운동기구 업그레이드
	"UpgradePen", -- C->S 우리 칸 확장 (돈)
	"TakeOut", -- C->S 가방에서 동물 꺼내기
	"CancelHold", -- C->S 꺼낸 동물 다시 넣기
	"RemoveFromPen", -- C->S 우리에서 빼기
	"EquipBest", -- C->S 최고 펫 장착
	"Release", -- C->S 동물 놓아주기
	"BattleNPC", -- C->S 경기장 NPC 대결
	"BattleResult", -- S->C 대결 결과(전투 기록)
	"PvpRequest", -- C->S 다른 플레이어에게 대결 신청
	"PvpInvite", -- S->C 대결 신청 받음
	"PvpRespond", -- C->S 대결 수락/거절
	"BuyProduct", -- C->S 로벅스 상품 구매
	"Teleport", -- C->S 순간이동
}

local Remotes = {}
local folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in EVENTS do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

function Remotes.Get(name: string): RemoteEvent
	return folder:WaitForChild(name)
end

return Remotes
