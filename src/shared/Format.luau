--!nocheck
-- 숫자/시간 표시용 함수
local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx" }

function Format.Number(n: number): string
	n = math.floor(n or 0)
	if n < 1000 then
		return tostring(n)
	end
	local index = 1
	local value = n
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	if value < 10 then
		return string.format("%.2f%s", math.floor(value * 100) / 100, SUFFIXES[index])
	elseif value < 100 then
		return string.format("%.1f%s", math.floor(value * 10) / 10, SUFFIXES[index])
	end
	return string.format("%.0f%s", math.floor(value), SUFFIXES[index])
end

function Format.Time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local m = seconds // 60
	local s = seconds % 60
	if m > 0 then
		return string.format("%d분 %02d초", m, s)
	end
	return string.format("%d초", s)
end

return Format
