local Tempo = {}

-- 83.456 vira "01:23.45"
function Tempo.texto(s)
	local c = math.floor(s * 100 + 0.5)
	return string.format("%02d:%02d.%02d", c // 6000, c // 100 % 60, c % 100)
end

return Tempo
