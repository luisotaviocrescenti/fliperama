-- Sons do jogo. Os que começam com rbxasset já vêm dentro do Roblox.
-- Para trocar: ache um áudio na Toolbox do Studio, copie o ID e use "rbxassetid://NUMERO".
local SoundService = game:GetService("SoundService")

local Sons = {}

Sons.lista = {
	ambiente = { id = "rbxasset://sounds/bass.wav", volume = 0.25, tom = 0.12, repete = true },
	susto = { id = "rbxasset://sounds/collide.wav", volume = 2, tom = 0.35 },
	quac = { id = "rbxasset://sounds/Rubber band.wav", volume = 1.2, tom = 1.6 },
	pegar = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.6, tom = 1 },
	porta = { id = "rbxasset://sounds/switch.wav", volume = 1, tom = 0.5 },
	vitoria = { id = "rbxasset://sounds/victory.wav", volume = 0.8, tom = 1 },
	aviso = { id = "rbxasset://sounds/clickfast.wav", volume = 0.6, tom = 0.8 },
	coracao = { id = "rbxasset://sounds/bass.wav", volume = 1, tom = 0.5 },
	pose = { id = "rbxasset://sounds/snap.mp3", volume = 1, tom = 0.8 },
	buu = { id = "rbxasset://sounds/swordlunge.wav", volume = 1, tom = 0.4 },
}

-- Toca um som. Com "lugar" (uma Part), ele vem daquele ponto do mapa.
function Sons.tocar(nome, lugar)
	local info = Sons.lista[nome]
	if not info then
		return nil
	end
	local som = Instance.new("Sound")
	som.Name = nome
	som.SoundId = info.id
	som.Volume = info.volume
	som.PlaybackSpeed = info.tom
	som.Looped = info.repete == true
	som.RollOffMaxDistance = 120
	som.Parent = lugar or SoundService
	som:Play()
	if not som.Looped then
		task.delay(4, function()
			som:Destroy()
		end)
	end
	return som
end

return Sons
