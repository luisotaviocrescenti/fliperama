-- O cérebro dos monstros. Aqui só existe um ponto invisível que anda;
-- quem desenha e anima o boneco é cada jogador (cliente/Visual).
local RS = game:GetService("ReplicatedStorage")
local comp = RS:WaitForChild("Compartilhado")
local Config = require(comp.Config)
local Falas = require(comp.Falas)
local Remotos = RS:WaitForChild("Remotos")
local Pessoas = require(script.Parent.Pessoas)

local Monstros = {}
local ativos = {}
local patos = {}
local dancas = {}
local sorte = Random.new()

local pasta = Instance.new("Folder")
pasta.Name = "Monstros"
pasta.Parent = workspace

local function plano(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- mundo = { lugar, grade, area, aoPegar(jogador, tipo) }
local function permitido(m)
	return function(c, l)
		local letra = m.mundo.grade:letra(c, l)
		return letra ~= "#" and not string.find("abcxO", letra, 1, true) and m.mundo.grade:naArea(m.area, c, l)
	end
end

local function dentro(m, pos)
	return m.permitido(m.mundo.grade:celula(pos))
end

function Monstros.criar(tipo, mundo, area, pos, pausa)
	local raiz = Instance.new("Part")
	raiz.Name = tipo
	raiz.Size = Vector3.new(2, 6, 2)
	raiz.Transparency = 1
	raiz.Anchored = true
	raiz.CanCollide = false
	raiz.CanQuery = false
	raiz.CanTouch = false
	raiz.CFrame = CFrame.new(pos)
	raiz:SetAttribute("Tipo", tipo)
	raiz:SetAttribute("Estado", "calmo")
	raiz:SetAttribute("Pose", 0)
	raiz.Parent = pasta
	local m = { tipo = tipo, mundo = mundo, area = area, casa = pos, pos = pos, raiz = raiz, pausa = pausa or 0, olhado = 0, estado = "calmo" }
	m.permitido = permitido(m)
	table.insert(ativos, m)
	return m
end

function Monstros.remover(m)
	local i = table.find(ativos, m)
	if i then
		table.remove(ativos, i)
	end
	m.raiz:Destroy()
end

-- Apaga tudo o que pertence a um lugar
function Monstros.limpar(lugar)
	for i = #ativos, 1, -1 do
		if ativos[i].mundo.lugar == lugar then
			ativos[i].raiz:Destroy()
			table.remove(ativos, i)
		end
	end
	for i = #patos, 1, -1 do
		if patos[i].lugar == lugar then
			patos[i].parte:Destroy()
			table.remove(patos, i)
		end
	end
	for i = #dancas, 1, -1 do
		if dancas[i].mundo.lugar == lugar then
			dancas[i].fim = true
			table.remove(dancas, i)
		end
	end
end

local function estado(m, nome)
	if m.estado ~= nome then
		m.estado = nome
		m.raiz:SetAttribute("Estado", nome)
	end
end

local function ir(m, destino, velocidade, dt)
	local alvo = m.mundo.grade:proximo(m.pos, destino, m.permitido)
	if not alvo then
		return false
	end
	local d = plano(alvo - m.pos)
	if d.Magnitude < 0.05 then
		return true
	end
	local passo = math.min(d.Magnitude, velocidade * dt)
	m.pos += d.Unit * passo
	m.raiz.CFrame = CFrame.lookAt(m.pos, m.pos + d.Unit)
	return true
end

local filtro = RaycastParams.new()
filtro.FilterType = Enum.RaycastFilterType.Include

local function livreEntre(a, b)
	filtro.FilterDescendantsInstances = { workspace:FindFirstChild("Mapa") }
	return workspace:Raycast(a, b - a, filtro) == nil
end

-- Alguém está vendo o monstro?
local function visto(m, alvos)
	for _, alvo in alvos do
		for _, altura in { 5.5, 2 } do
			local d = m.pos + Vector3.new(0, altura, 0) - alvo.olho
			if d.Magnitude < 130 and (d.Magnitude < 2 or d.Unit:Dot(alvo.olhar) > 0.6) and livreEntre(alvo.olho, alvo.olho + d) then
				return true
			end
		end
	end
	return false
end

local function maisPerto(m, alvos)
	local melhor, dist
	for _, alvo in alvos do
		if dentro(m, alvo.pos) then
			local d = plano(alvo.pos - m.pos).Magnitude
			if not dist or d < dist then
				melhor, dist = alvo, d
			end
		end
	end
	return melhor, dist
end

local function pegar(m, alvo)
	local j = alvo.jogador
	-- depois de pegar alguém, ele volta para casa e dá um tempo
	m.pos = m.casa
	m.raiz.CFrame = CFrame.new(m.casa)
	m.pausa = 4
	m.ouviu = nil
	estado(m, "calmo")
	if j:GetAttribute("Colete") then
		j:SetAttribute("Colete", false)
		Remotos.Susto:FireClient(j, m.tipo, "O colete salvou você!", true)
		return
	end
	local frases = Falas.susto[m.tipo]
	Remotos.Susto:FireClient(j, m.tipo, frases[sorte:NextInteger(1, #frases)], false)
	m.mundo.aoPegar(j, m.tipo)
end

local pensar = {}

function pensar.estatua(m, alvos, dt)
	local cfg = Config.MONSTROS.estatua
	if visto(m, alvos) then
		m.olhado += dt
		if m.olhado > 5 then
			-- encarado demais: ele faz pose
			m.olhado = 0
			m.raiz:SetAttribute("Pose", (m.raiz:GetAttribute("Pose") or 0) % 5 + 1)
			Pessoas.avisarTodos(m.mundo.lugar, Falas.poses[sorte:NextInteger(1, #Falas.poses)], "piada")
			m.pausa = 1.5
		end
		estado(m, "parado")
		return
	end
	m.olhado = math.max(0, m.olhado - dt)
	local alvo, dist = maisPerto(m, alvos)
	if not alvo then
		estado(m, "calmo")
		return
	end
	if m.raiz:GetAttribute("Pose") ~= 0 then
		m.raiz:SetAttribute("Pose", 0)
	end
	estado(m, "caca")
	if dist < cfg.alcance then
		pegar(m, alvo)
		return
	end
	ir(m, alvo.pos, cfg.velocidade, dt)
end

function pensar.dona(m, alvos, dt)
	local cfg = Config.MONSTROS.dona
	-- passos de quem anda ou corre
	for _, alvo in alvos do
		local v = plano(alvo.raiz.AssemblyLinearVelocity).Magnitude
		local raio = v > 17 and Config.RUIDO.correr or v > 10 and Config.RUIDO.andar or 0
		if raio > 0 and dentro(m, alvo.pos) and plano(alvo.pos - m.pos).Magnitude < raio then
			m.ouviu, m.busca = alvo.pos, 2.5
		end
	end
	local perto, dist = maisPerto(m, alvos)
	if perto and dist < (m.ouviu and cfg.alcance or 2.6) and livreEntre(m.pos + Vector3.new(0, 4, 0), perto.pos) then
		pegar(m, perto)
		return
	end
	if m.ouviu then
		estado(m, "caca")
		if plano(m.ouviu - m.pos).Magnitude < 1.5 or not ir(m, m.ouviu, cfg.caca, dt) then
			m.busca -= dt
			if m.busca <= 0 then
				m.ouviu = nil
			end
		end
		return
	end
	estado(m, "calmo")
	if not m.passeio or plano(m.passeio - m.pos).Magnitude < 1.5 then
		local a = m.mundo.grade.mapa.areas[m.area]
		for _ = 1, 30 do
			local c, l = sorte:NextInteger(a[1], a[3]), sorte:NextInteger(a[2], a[4])
			if m.permitido(c, l) then
				m.passeio = m.mundo.grade:centro(c, l)
				break
			end
		end
	end
	if m.passeio and not ir(m, m.passeio, cfg.patrulha, dt) then
		m.passeio = nil
	end
end

function pensar.imitador(m, alvos, dt)
	local cfg = Config.MONSTROS.imitador
	if m.tempo then
		m.tempo -= dt
		if m.tempo <= 0 then
			m.acabou = true
			return
		end
	end
	local alvo, dist = maisPerto(m, alvos)
	if not alvo then
		estado(m, "calmo")
		return
	end
	estado(m, "caca")
	if dist < cfg.alcance then
		pegar(m, alvo)
		return
	end
	-- corre um pouco, cansa e para para respirar
	m.cansaco = (m.cansaco or 0) + dt
	if m.cansaco > cfg.folego then
		m.cansaco = 0
		m.pausa = cfg.descanso
		estado(m, "calmo")
		return
	end
	ir(m, alvo.pos, cfg.velocidade, dt)
end

-- Um barulho num ponto: atrai a Dona Silêncio
function Monstros.barulho(lugar, pos, raio)
	for _, m in ativos do
		if m.tipo == "dona" and m.mundo.lugar == lugar and dentro(m, pos) and plano(pos - m.pos).Magnitude < raio then
			m.ouviu, m.busca = pos, 3.5
		end
	end
end

local function fazerPato(lugar, pos)
	local p = Instance.new("Part")
	p.Name = "Pato"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.3, 1.3, 1.3)
	p.Color = Color3.fromRGB(255, 205, 40)
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.65, 0)) * CFrame.Angles(0, sorte:NextNumber(0, 6), 0)
	p.Parent = pasta
	return { parte = p, lugar = lugar, pos = pos, espera = 0 }
end

-- Espalha patos de borracha pelo chão da área
function Monstros.espalharPatos(mundo, area, quantos)
	local a = mundo.grade.mapa.areas[area]
	local usados = {}
	for _ = 1, quantos * 20 do
		if quantos <= 0 then
			return
		end
		local c, l = sorte:NextInteger(a[1], a[3]), sorte:NextInteger(a[2], a[4])
		if mundo.grade:letra(c, l) == "." and not usados[l * 100 + c] then
			usados[l * 100 + c] = true
			quantos -= 1
			table.insert(patos, fazerPato(mundo.lugar, mundo.grade:centro(c, l) + Vector3.new(sorte:NextNumber(-3.5, 3.5), 0, sorte:NextNumber(-3.5, 3.5))))
		end
	end
end

-- Pato arremessado: cai longe e faz barulho
function Monstros.jogarPato(jogador, lugar)
	local r = Pessoas.raiz(jogador)
	if not r then
		return false
	end
	local dir = plano(Pessoas.olhar(jogador) or r.CFrame.LookVector)
	if dir.Magnitude < 0.1 then
		return false
	end
	dir = dir.Unit * 45
	filtro.FilterDescendantsInstances = { workspace:FindFirstChild("Mapa") }
	local bate = workspace:Raycast(r.Position, dir, filtro)
	local pos = bate and bate.Position - dir.Unit * 1.5 or r.Position + dir
	pos = Vector3.new(pos.X, 0, pos.Z)
	local pato = fazerPato(lugar, pos)
	pato.espera = 6
	table.insert(patos, pato)
	Remotos.Som:FireAllClients("quac", pato.parte)
	Monstros.barulho(lugar, pos, Config.RUIDO.pato)
	return true
end

-- A dança do Imitador. Cinco dançam igual e um deles erra.
-- opcoes = { mundo, area, centro, rodadas, aoAcertar(rodada, jogador) }
function Monstros.dancar(opcoes)
	local d = { mundo = opcoes.mundo, fim = false }
	table.insert(dancas, d)
	local rodada = 1
	local montar

	local function castigo(jogador, dancarino)
		for _, m in d.grupo do
			if m ~= dancarino then
				Monstros.remover(m)
			end
		end
		Monstros.remover(dancarino)
		d.grupo = {}
		Pessoas.avisarTodos(opcoes.mundo.lugar, "Pessoa errada! CORRE!", "perigo")
		local bravo = Monstros.criar("imitador", opcoes.mundo, opcoes.area, opcoes.centro, 1.2)
		bravo.raiz:SetAttribute("Nome", Monstros.nomeErrado(jogador.DisplayName))
		bravo.raiz:SetAttribute("Pele", Pessoas.corDaPele(jogador))
		bravo.tempo = Config.MONSTROS.imitador.castigo
		task.spawn(function()
			while not bravo.acabou and not d.fim do
				task.wait(0.2)
			end
			if not d.fim then
				Monstros.remover(bravo)
				montar()
			end
		end)
	end

	function montar()
		d.grupo = {}
		local errado = sorte:NextInteger(1, 5)
		for i = 1, 5 do
			local pos = opcoes.centro + Vector3.new((i - 3) * 6, 0, 0)
			local m = Monstros.criar("imitador", opcoes.mundo, opcoes.area, pos)
			m.dancando = true
			m.raiz.CFrame = CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1))
			m.raiz:SetAttribute("Estado", "danca")
			m.raiz:SetAttribute("Errado", i == errado)
			m.raiz:SetAttribute("Rodada", rodada)
			table.insert(d.grupo, m)
			local aviso = Instance.new("ProximityPrompt")
			aviso.Name = "Aviso"
			aviso.ActionText = "Acusar"
			aviso.ObjectText = "Prisioneiro " .. i
			aviso.HoldDuration = 0.6
			aviso.MaxActivationDistance = 7
			aviso.RequiresLineOfSight = false
			aviso.Parent = m.raiz
			aviso.Triggered:Connect(function(jogador)
				if d.fim or #d.grupo == 0 or jogador:GetAttribute("Local") ~= opcoes.mundo.lugar or not jogador:GetAttribute("Vivo") or not Pessoas.perto(jogador, pos, 14) then
					return
				end
				if i ~= errado then
					castigo(jogador, m)
					return
				end
				for _, x in d.grupo do
					Monstros.remover(x)
				end
				d.grupo = {}
				local feita = rodada
				rodada += 1
				opcoes.aoAcertar(feita, jogador)
				if feita < opcoes.rodadas and not d.fim then
					task.delay(1.5, function()
						if not d.fim then
							montar()
						end
					end)
				end
			end)
		end
	end
	montar()
	return d
end

-- Troca duas letras do nome: "Ricardo" vira "Ricadro"
function Monstros.nomeErrado(nome)
	local letras = {}
	for _, codigo in utf8.codes(nome) do
		table.insert(letras, utf8.char(codigo))
	end
	if #letras < 3 then
		return nome .. nome
	end
	local i = math.floor(#letras / 2) + 1
	letras[i], letras[i + 1] = letras[i + 1] or "", letras[i]
	return table.concat(letras)
end

function Monstros.passo(dt)
	local alvosDe = {}
	local function alvos(lugar)
		if not alvosDe[lugar] then
			alvosDe[lugar] = Pessoas.alvos(lugar)
		end
		return alvosDe[lugar]
	end
	for _, m in table.clone(ativos) do
		if m.dancando or m.raiz.Parent == nil then
			continue
		elseif m.pausa > 0 then
			m.pausa -= dt
		else
			pensar[m.tipo](m, alvos(m.mundo.lugar), dt)
		end
	end
	for _, p in patos do
		p.espera = math.max(0, p.espera - dt)
		if p.espera == 0 then
			for _, alvo in alvos(p.lugar) do
				if plano(alvo.pos - p.pos).Magnitude < 1.7 then
					p.espera = 4
					Remotos.Som:FireAllClients("quac", p.parte)
					Monstros.barulho(p.lugar, p.pos, Config.RUIDO.pato)
				end
			end
		end
	end
end

function Monstros.lista()
	return ativos
end

return Monstros
