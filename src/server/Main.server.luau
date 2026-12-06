--!nocheck
-- 서버 시작점. 모든 서비스를 불러와서 Init -> Start 순서로 실행한다.
local Services = script.Parent:WaitForChild("Services")

local ORDER = {
	"DataService",
	"PlayerState",
	"MapService",
	"MonetizationService",
	"GymService",
	"ShopService",
	"PenService",
	"ThrowService",
	"BattleService",
}

local S = {}
for _, name in ORDER do
	S[name] = require(Services:WaitForChild(name))
end
for _, name in ORDER do
	if S[name].Init then
		S[name].Init(S)
	end
end
for _, name in ORDER do
	if S[name].Start then
		task.spawn(S[name].Start)
	end
end
