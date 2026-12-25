-- Robôs jogam o jogo de verdade (os mesmos scripts) e conferem as regras.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
SIM.remotos()
SIM.montar("compartilhado", RS, "Compartilhado")
local servidor = SIM.montar("servidor", game:GetService("ServerScriptService"), "Setor30")
local cliente = SIM.montar("cliente", game:GetService("StarterPlayer"), "Setor30")
local comp = RS.Compartilhado
local Config, Mapas, Grade = require(comp.Config), require(comp.Mapas), require(comp.Grade)
require(servidor.Construtor).tudo(workspace)
local luz = game:GetService("Lighting")
local cor = Instance.new("ColorCorrectionEffect")
cor.Name = "Cor"
cor.Parent = luz

local falhas = 0
local function conferir(nome, ok, extra)
	if not ok then falhas += 1 end
	print((ok and "ok     " or "FALHOU ") .. nome .. (extra and ("  (" .. tostring(extra) .. ")") or ""))
end

-- mapas bem formados
for nome, m in { lab = Mapas.laboratorio, s1 = Mapas.sala1, s2 = Mapas.sala2, s3 = Mapas.sala3 } do
	local g = Grade.nova(m)
	local certo = true
	for _, l in m.linhas do certo = certo and #l == g.colunas end
	local o = g:achar("O")[1]
	local soltos = 0
	for l = 1, g.altura do
		for c = 1, g.colunas do
			if g:livre(c, l) and not g:proximo(o, g:centro(c, l), function(x, y) return g:livre(x, y) end) then soltos += 1 end
		end
	end
	conferir("mapa " .. nome .. " inteiro alcançável", certo and soltos == 0, soltos)
end
conferir("5 recados no mapa", #Grade.nova(Mapas.laboratorio):achar("n") == Config.TOTAL_RECADOS)

local lab = Grade.nova(Mapas.laboratorio)
local recebidos = {}
local causa = "?"
SIM.aoReceber = function(j, tipo, a)
	recebidos[tipo] = (recebidos[tipo] or 0) + 1
	if tipo == "Susto" then
		local p = j.Character.HumanoidRootPart.Position
		local c, l = lab:celula(p)
		causa = string.format("%s@%d,%d", a, c, l)
	end
end

SIM.executar(servidor.Principal)
local eu = SIM.entrar("Ricardo", 11)
eu.Parent = Players
Players.LocalPlayer = eu
Players.PlayerAdded.disparar(eu)
SIM.nascer(eu)
SIM.executar(cliente.Principal)

local DT = 1 / 20
local function esperar(s) for _ = 1, math.ceil(s / DT) do SIM.passo(DT) end end
local function raiz(j) return j.Character.HumanoidRootPart end
local function plano(v) return Vector3.new(v.X, 0, v.Z) end
local function levar(j, p) raiz(j).CFrame = CFrame.new(p + Vector3.new(0, 3, 0)) end
local function apertar(j, objeto) objeto.Aviso.Triggered.disparar(j) end
local Monstros = require(servidor.Monstros)
local Pessoas = require(servidor.Pessoas)
local situ = RS.Situacao
-- vira a câmera; o cliente conta ao servidor para onde ela aponta
local function olhar(j, v)
	Pessoas.guardarOlhar(j, v)
	if j == eu then
		local p = raiz(j).Position + Vector3.new(0, 1.5, 0)
		workspace.CurrentCamera.CFrame = CFrame.lookAt(p, p + v)
	end
end

local function monstro(tipo, lugar)
	for _, m in Monstros.lista() do
		if m.tipo == tipo and m.mundo.lugar == (lugar or "partida") and not m.dancando then return m end
	end
	return nil
end

-- anda pelo mapa; cuidado = olha para o Estátua quando ele está por perto
local mortes = 0
local function andar(j, destino, velocidade, cuidado, limite)
	local g = lab
	local t = 0
	while t < (limite or 200) do
		if not j:GetAttribute("Vivo") or j:GetAttribute("Local") ~= "partida" then return false end
		local p = plano(raiz(j).Position) 
		local d = plano(destino) - p
		if d.Magnitude < 3 then
			raiz(j).AssemblyLinearVelocity = Vector3.new()
			return true
		end
		local prox = g:proximo(p, plano(destino), function(c, l)
			local letra = g:letra(c, l)
			if letra == "#" then return false end
			local porta = string.find("abcx", letra, 1, true) and workspace.Mapa.Laboratorio["Porta_" .. letra]
			return not porta or not porta.CanCollide
		end)
		-- desvia da Dona Silêncio: não entra em quadrado perto dela; encurralado, recua
		local dona = monstro("dona")
		if dona and (dona.pos - p).Magnitude < 45 then
			local function longe(c, l)
				return (g:centro(c, l) - dona.pos).Magnitude > 15
			end
			local function aberto(c, l)
				local letra = g:letra(c, l)
				return letra ~= "#" and not string.find("acx", letra, 1, true)
			end
			prox = g:proximo(p, plano(destino), function(c, l) return aberto(c, l) and longe(c, l) end)
			if not prox then
				local c0, l0 = g:celula(p)
				local melhor = -1
				for _, v in { { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
					if aberto(c0 + v[1], l0 + v[2]) then
						local q = g:centro(c0 + v[1], l0 + v[2])
						if (q - dona.pos).Magnitude > melhor then melhor, prox = (q - dona.pos).Magnitude, q end
					end
				end
			end
		end
		-- foge do Imitador enquanto ele corre; quando ele cansa, segue em frente
		local im = monstro("imitador")
		local rapido = velocidade
		if im and not limite and im.pausa <= 0 and (im.pos - p).Magnitude < 32 and im.permitido(g:celula(p)) then
			local c0, l0 = g:celula(p)
			local melhor = -1
			for _, v in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
				local c, l = c0 + v[1], l0 + v[2]
				if im.permitido(c, l) and g:livre(c0 + v[1], l0) and g:livre(c0, l0 + v[2]) then
					local q = g:centro(c, l)
					local saidas = 0
					for dc = -1, 1 do for dl = -1, 1 do if im.permitido(c + dc, l + dl) then saidas += 1 end end end
					local nota = (q - im.pos).Magnitude + saidas * 2 + ((q - p).Unit:Dot(raiz(j).CFrame.LookVector)) * 4
					if nota > melhor then melhor, prox = nota, q end
				end
			end
			rapido = 22
		end
		if not prox then prox = p end -- porta ainda fechada: espera
		local dir = plano(prox - p)
		dir = dir.Magnitude > 0.2 and dir.Unit or Vector3.new(0, 0, 0.001)
		-- desvia dos patos no chão
		for _, x in workspace.Monstros:GetChildren() do
			local f = plano(x.Position) - p
			if x.Name == "Pato" and f.Magnitude < 4.5 and f:Dot(dir) > 0 then
				local lado = Vector3.new(-dir.Z, 0, dir.X)
				local s = f:Dot(lado) > 0 and -1 or 1
				if math.abs(f:Dot(lado)) < 2.4 then dir = (dir * 0.4 + lado * s).Unit end
				break
			end
		end
		raiz(j).CFrame = CFrame.lookAt(raiz(j).Position + dir * rapido * DT, raiz(j).Position + dir * 10)
		raiz(j).AssemblyLinearVelocity = dir * rapido
		local vista = dir
		local m = monstro("estatua")
		if cuidado and m and (m.pos - p).Magnitude < 70 then vista = (m.pos + Vector3.new(0, 4, 0) - raiz(j).Position).Unit end
		olhar(j, vista)
		t += DT
		SIM.passo(DT)
	end
	return false
end

local function segurar(j, s, cuidado)
	raiz(j).AssemblyLinearVelocity = Vector3.new()
	for _ = 1, math.ceil(s / DT) do
		local m = monstro("estatua")
		if cuidado and m and (m.pos - raiz(j).Position).Magnitude < 90 then
			olhar(j, (m.pos + Vector3.new(0, 4, 0) - raiz(j).Position).Unit)
		end
		SIM.passo(DT)
	end
end

local function embarcar()
	levar(eu, Vector3.new(0, 0, -22))
	esperar(Config.ESPERA_ELEVADOR + 1.5)
	esperar(4.5)
end

local function objetos(nome)
	local l = {}
	for _, o in workspace.Objetos:GetChildren() do
		if o.Name == nome and o.Aviso.Enabled then table.insert(l, o) end
	end
	return l
end

-- joga um dia inteiro; devolve se conseguiu
local function jogarDia(n)
	local dia = Config.CAPITULOS[1].dias[n]
	if dia.danca then
		for _ = 1, 3 do
			local certo
			for _, m in Monstros.lista() do
				if m.dancando and m.raiz:GetAttribute("Errado") and m.mundo.lugar == "partida" then certo = m end
			end
			if not andar(eu, certo.pos + Vector3.new(0, 0, 5), 20) then return false end
			segurar(eu, 0.6)
			apertar(eu, certo.raiz)
			segurar(eu, 1.8)
		end
	else
		while situ:GetAttribute("Fase") == "missao" do
			local melhor
			for _, o in objetos(dia.objeto) do
				local _, d = lab:proximo(plano(raiz(eu).Position), plano(o.Position), function(c, l) return lab:livre(c, l) end)
				if not melhor or d < melhor.d then melhor = { o = o, d = d } end
			end
			local naAla2 = melhor.o.Position.X > 50 or raiz(eu).Position.X > 50
			if not andar(eu, melhor.o.Position, naAla2 and 7 or 20, true) then return false end
			segurar(eu, 1, true)
			if not eu:GetAttribute("Vivo") then return false end
			apertar(eu, melhor.o)
			SIM.passo(DT)
		end
	end
	if dia.fuga then
		esperar(1.3)
		return andar(eu, lab:achar("E")[1], 22, true, 60) or eu:GetAttribute("Local") == "recepcao"
	end
	local cama = workspace.Mapa.Laboratorio.Cama1
	local naAla2 = raiz(eu).Position.X > 50
	if naAla2 and not andar(eu, lab:achar("b")[1], 7) then return false end
	if not andar(eu, plano(cama.Position) + Vector3.new(0, 0, 5), 20, true) then return false end
	apertar(eu, cama)
	esperar(0.3)
	return true
end

if MODO == "partida" then
-- 1. partida inteira
embarcar()
conferir("elevador começa a partida", eu:GetAttribute("Local") == "partida" and situ:GetAttribute("Dia") == 1)
conferir("câmera em primeira pessoa", eu.CameraMode == Enum.CameraMode.LockFirstPerson)
conferir("botões ligados", SIM.botoes.Correr ~= nil)
local tempos = {}
local ondeCaiu = {}
local guarda = 0
-- 3 quedas acabam a partida
while eu:GetAttribute("Local") == "partida" and guarda < 9 do
	guarda += 1
	local n = situ:GetAttribute("Dia")
	local t0 = SIM.agora
	local ok = jogarDia(n)
	if ok then
		tempos[n] = math.floor(SIM.agora - t0)
	else
		mortes += 1
		table.insert(ondeCaiu, n .. causa)
	end
	-- o robô recomeça quantas vezes precisar (as chances são repostas para o teste andar)
	esperar(ok and 5.7 or 9.2)
	if mortes >= 3 then break end
end
local resumo = {}
for n, t in tempos do table.insert(resumo, n .. ":" .. t .. "s") end
conferir("robô escapa no dia 5", eu:GetAttribute("Local") == "recepcao" and (eu:GetAttribute("Recorde") or 0) > 0, table.concat(resumo, " ") .. " caiu nos dias [" .. table.concat(ondeCaiu, ",") .. "]" .. " recorde " .. tostring(eu:GetAttribute("Recorde")))
esperar(1)
local linha = workspace.Mapa.Recepcao.Placar.Tela.Lugar1.Text
conferir("tempo aparece no placar", string.find(linha, "Ricardo") ~= nil, linha)
conferir("tela de fim apareceu", recebidos.Fim ~= nil and recebidos.Fim >= 1)
conferir("capítulo 2 liberado", eu:GetAttribute("Capitulo") == 2)
conferir("tudo limpo depois da partida", #Monstros.lista() == 0 and #workspace.Objetos:GetChildren() == 0)
else
-- 2. quem dá as costas ao Estátua morre, e as chances acabam
embarcar()
conferir("segunda partida começa", eu:GetAttribute("Local") == "partida")
eu:SetAttribute("Colete", true)
local fimAntes = recebidos.Fim or 0
levar(eu, lab:achar("f")[1])
esperar(0.2)
olhar(eu, Vector3.new(0, 0, -1))
local m = monstro("estatua")
for _ = 1, 400 do
	olhar(eu, (raiz(eu).Position - m.pos).Unit)
	SIM.passo(DT)
	if not eu:GetAttribute("Colete") then break end
end
conferir("colete salva uma vez", eu:GetAttribute("Colete") == false and eu:GetAttribute("Vivo"))
-- encarar segura o monstro e ele faz pose
levar(eu, lab:centro(3, 12))
m.pos = lab:centro(6, 12)
m.pausa = 0
local antes = m.pos
for _ = 1, 140 do
	olhar(eu, (m.pos + Vector3.new(0, 4, 0) - raiz(eu).Position).Unit)
	SIM.passo(DT)
end
conferir("Estátua parado quando olhado", (m.pos - antes).Magnitude < 0.1, (m.pos - antes).Magnitude)
conferir("Estátua faz pose", m.raiz:GetAttribute("Pose") > 0)
for _ = 1, 400 do
	olhar(eu, (raiz(eu).Position - m.pos).Unit)
	SIM.passo(DT)
	if not eu:GetAttribute("Vivo") then break end
end
conferir("Estátua pega quem não olha", eu:GetAttribute("Vivo") == false)
Players.LocalPlayer = eu
RS.Remotos.Acao.OnServerEvent.disparar(eu, "buu")
esperar(9.2)
conferir("dia recomeça com uma chance a menos", situ:GetAttribute("Chances") == Config.CHANCES - 1 and eu:GetAttribute("Vivo") == true, situ:GetAttribute("Chances"))
for _ = 1, 2 do
	require(servidor.Partida).cair(eu)
	esperar(9.5)
end
conferir("acabaram as chances: volta à recepção", eu:GetAttribute("Local") == "recepcao" and recebidos.Fim > fimAntes)

-- 3. dois jogadores: um cai, o outro continua; quem sai não trava
local ana = SIM.entrar("Ana", 22)
ana.Parent = Players
Players.PlayerAdded.disparar(ana)
SIM.nascer(ana)
esperar(2)
levar(ana, Vector3.new(3, 0, -22))
embarcar()
conferir("dois na partida", #Pessoas.em("partida") == 2)
require(servidor.Partida).cair(ana)
esperar(3)
conferir("partida segue com um vivo", situ:GetAttribute("Chances") == Config.CHANCES and #Pessoas.em("partida") == 2)
raiz(ana).Parent.Humanoid.Died.disparar()
SIM.nascer(ana)
esperar(1)
conferir("fantasma renasce no laboratório", raiz(ana).Position.Z > 800 and ana:GetAttribute("Vivo") == false)
eu:SetAttribute("Moedas", 12)
levar(eu, plano(workspace.Mapa.Laboratorio.Maquina_pato.Position) + Vector3.new(4, 0, 0))
apertar(eu, workspace.Mapa.Laboratorio.Maquina_pato)
apertar(eu, workspace.Mapa.Laboratorio.Maquina_cafe)
SIM.passo(DT)
conferir("compra só com moedas", eu:GetAttribute("Moedas") == 2 and eu:GetAttribute("Patos") == 1 and not eu:GetAttribute("Cafe"))
olhar(eu, Vector3.new(1, 0, 0))
RS.Remotos.Acao.OnServerEvent.disparar(eu, "pato")
SIM.passo(DT)
conferir("joga o pato", eu:GetAttribute("Patos") == 0)
RS.Remotos.Acao.OnServerEvent.disparar(ana, "sair")
RS.Remotos.Acao.OnServerEvent.disparar(eu, "sair")
esperar(3)
conferir("desistir devolve todos", #Pessoas.em("partida") == 0)
ana.Parent = nil
Players.PlayerRemoving.disparar(ana)

-- 4. Dona Silêncio: quieto passa, barulho atrai
local arq = workspace.Mapa.Arquivo
levar(eu, plano(arq.Porta002.Position))
apertar(eu, arq.Porta002)
esperar(0.3)
conferir("entra na sala 2", eu:GetAttribute("Local") == "sala2")
local dona = monstro("dona", "sala2")
raiz(eu).AssemblyLinearVelocity = Vector3.new(7, 0, 0)
esperar(3.5)
conferir("Dona não ouve quem anda agachado", dona.ouviu == nil)
raiz(eu).AssemblyLinearVelocity = Vector3.new(22, 0, 0)
levar(eu, Grade.nova(Mapas.sala2):centro(5, 8))
raiz(eu).AssemblyLinearVelocity = Vector3.new(22, 0, 0)
for _ = 1, 300 do
	SIM.passo(DT)
	if not eu:GetAttribute("Vivo") then break end
end
conferir("Dona pega quem corre", eu:GetAttribute("Vivo") == false)
esperar(4)
conferir("volta para o corredor", eu:GetAttribute("Local") == "recepcao" and eu:GetAttribute("Vivo") and #Monstros.lista() == 0)

-- 5. fichas do Arquivo
levar(eu, plano(arq.Porta001.Position))
apertar(eu, arq.Porta001)
SIM.passo(DT)
levar(eu, plano(workspace.Ficha1.Position))
apertar(eu, workspace.Ficha1)
local e1 = monstro("estatua", "sala1")
e1.pausa = 99
levar(eu, plano(workspace.Mapa.Sala1.Volta.Position))
apertar(eu, workspace.Mapa.Sala1.Volta)
SIM.passo(DT)
conferir("ficha 001 ganha", eu:GetAttribute("Fichas") == "1", eu:GetAttribute("Fichas"))
levar(eu, plano(arq.Porta003.Position))
apertar(eu, arq.Porta003)
esperar(1)
local errado, certo
for _, x in Monstros.lista() do
	if x.dancando then if x.raiz:GetAttribute("Errado") then certo = x else errado = x end end
end
levar(eu, errado.pos + Vector3.new(0, 0, 5))
apertar(eu, errado.raiz)
esperar(1)
conferir("acusar errado solta o Imitador", monstro("imitador", "sala3") ~= nil)
levar(eu, Vector3.new(400, 0, -965))
esperar(0.5)
eu:SetAttribute("Colete", true)
esperar(16)
for _, x in Monstros.lista() do if x.dancando and x.raiz:GetAttribute("Errado") then certo = x end end
conferir("a dança recomeça depois do castigo", certo.raiz.Parent ~= nil, monstro("imitador", "sala3") == nil)
if eu:GetAttribute("Local") ~= "sala3" then
	esperar(3)
	levar(eu, plano(arq.Porta003.Position))
	apertar(eu, arq.Porta003)
	esperar(1)
	for _, x in Monstros.lista() do if x.dancando and x.raiz:GetAttribute("Errado") then certo = x end end
end
levar(eu, certo.pos + Vector3.new(0, 0, 5))
apertar(eu, certo.raiz)
SIM.passo(DT)
conferir("ficha 003 ganha", eu:GetAttribute("Fichas") == "1,3", eu:GetAttribute("Fichas"))
RS.Remotos.Acao.OnServerEvent.disparar(eu, "sair")
SIM.passo(DT)

-- 6. porta 000
levar(eu, plano(arq.Porta000.Position) - Vector3.new(4, 0, 0))
apertar(eu, arq.Porta000)
local fechada = raiz(eu).Position.X < arq.Porta000.Position.X
for i = 1, 5 do require(servidor.Dados).recado(eu, i) end
apertar(eu, arq.Porta000)
conferir("porta 000 só abre com os 5 recados", fechada and raiz(eu).Position.X > arq.Porta000.Position.X)

-- 7. salvar e carregar
require(servidor.Dados).sair(eu)
require(servidor.Dados).carregar(eu)
conferir("progresso volta depois de sair", eu:GetAttribute("Recados") == 5 and eu:GetAttribute("Fichas") == "1,3")
SIM.semInternet = true
local n0 = #SIM.avisos
require(servidor.Placar).registrar(eu, 1, 200)
esperar(1)
conferir("placar funciona sem DataStore (teste no Studio)", string.find(workspace.Mapa.Recepcao.Placar.Tela.Lugar1.Text, "Ricardo") ~= nil)
conferir("tempo de trapaça é recusado", (function()
	require(servidor.Placar).registrar(eu, 1, 3)
	esperar(0.5)
	return not string.find(workspace.Mapa.Recepcao.Placar.Tela.Lugar1.Text, "00:03", 1, true)
end)())
end

local erros = 0
for _, a in SIM.avisos do
	if string.sub(a, 1, 4) == "ERRO" or not string.find(a, "normal no teste") then
		erros += 1
		if erros < 6 then print(a) end
	end
end
conferir("nenhum erro nos scripts", erros == 0, erros)
print(falhas == 0 and "TUDO CERTO" or falhas .. " FALHAS")
return falhas == 0
