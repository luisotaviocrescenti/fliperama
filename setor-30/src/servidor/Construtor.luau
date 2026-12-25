-- Constrói o mapa inteiro com peças. Roda na hora de gerar o arquivo do jogo,
-- por isso o mapa já aparece pronto no Studio.
local comp = game:GetService("ReplicatedStorage"):WaitForChild("Compartilhado")
local Mapas = require(comp.Mapas)
local Grade = require(comp.Grade)
local Config = require(comp.Config)
local Criaturas = require(comp.Criaturas)

local Construtor = {}

local T, H = Mapas.TAMANHO, Mapas.ALTURA
local V, C = Vector3.new, Color3.fromRGB
local PRETO, AMARELO = C(20, 20, 22), C(228, 176, 30)

local function parte(pai, nome, tam, onde, cor, material, extra)
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tam
	p.CFrame = typeof(onde) == "Vector3" and CFrame.new(onde) or onde
	p.Color = cor
	p.Material = Enum.Material[material or "Concrete"]
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	p.Parent = pai
	return p
end

local ENFEITE = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }

-- Placa com linhas de texto. linhas = { {texto, altura (0 a 1), cor, nome}, ... }
local function placa(pai, nome, tam, onde, fundo, linhas, brilho, margem)
	local p = parte(pai, nome, tam, onde, fundo, "Metal", { CanCollide = false })
	local s = Instance.new("SurfaceGui")
	s.Name = "Tela"
	s.Face = Enum.NormalId.Front
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = 50
	s.LightInfluence = brilho and 0 or 0.6
	s.Parent = p
	local y = 0
	for i, l in linhas do
		local t = Instance.new("TextLabel")
		t.Name = l[4] or ("Linha" .. i)
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(margem or 0.05, y)
		t.Size = UDim2.fromScale(1 - 2 * (margem or 0.05), l[2] * 0.9) -- sobra um respiro entre as linhas
		t.Text = l[1]
		t.TextColor3 = l[3] or C(235, 235, 225)
		t.TextScaled = true
		t.TextWrapped = true
		t.Font = Enum.Font[l[5] or "SpecialElite"]
		if l[6] then
			t.TextXAlignment = Enum.TextXAlignment.Left
		end
		t.Parent = s
		y += l[2]
	end
	return p
end

-- A plaquinha de uma criatura
local function plaquinha(pai, numero, onde)
	local f = Criaturas.lista[numero]
	local n = Criaturas.NIVEIS[f.nivel]
	local claro = C(225, 225, 215)
	local p = placa(pai, "Ficha" .. numero, V(5, 7, 0.2), onde, C(28, 30, 34), {
		{ string.format("%03d  %s", numero, f.nome), 0.13, C(255, 255, 255), nil, "SpecialElite" },
		{ n.nome .. ": " .. n.explica, 0.11, n.cor, nil, "GothamBold" },
		{ "O QUE FAZ: " .. f.faz, 0.15, claro, nil, "Gotham", true },
		{ "QUEM É: " .. f.significado, 0.15, claro, nil, "Gotham", true },
		{ "O QUE IRRITA: " .. f.irrita, 0.13, claro, nil, "Gotham", true },
		{ "COMO NEUTRALIZAR: " .. f.neutralizar, 0.16, claro, nil, "Gotham", true },
		{ "SE PERDER O CONTROLE: " .. f.descontrole, 0.16, claro, nil, "Gotham", true },
	}, true)
	p.Tela.PixelsPerStud = 110 -- letra pequena precisa de mais nitidez
	parte(pai, "Nivel" .. numero, V(5, 0.35, 0.3), onde * CFrame.new(0, 3.7, 0), n.cor, "Neon", ENFEITE)
end

local TEMAS = {
	ala1 = { parede = C(112, 74, 54), material = "CorrodedMetal", rodape = C(58, 40, 34), chao = C(70, 64, 60), piso = "DiamondPlate", luz = C(255, 176, 96) },
	ala2 = { parede = C(120, 142, 132), material = "Marble", rodape = C(44, 66, 60), chao = C(92, 104, 98), piso = "Marble", luz = C(150, 255, 210) },
	ala3 = { parede = C(74, 40, 62), material = "Brick", rodape = C(36, 20, 32), chao = C(60, 40, 34), piso = "WoodPlanks", luz = C(226, 110, 255) },
	dormitorio = { parede = C(118, 118, 114), material = "Concrete", rodape = C(66, 70, 74), chao = C(82, 82, 80), piso = "Concrete", luz = C(255, 236, 200) },
	fuga = { parede = C(84, 40, 36), material = "Metal", rodape = C(40, 22, 22), chao = C(52, 50, 50), piso = "DiamondPlate", luz = C(255, 70, 50) },
}

-- Junta quadrados vizinhos num retângulo só, para o mapa ter menos peças.
local function retangulos(grade, serve, chamar)
	local usado = {}
	local function ok(c, l)
		return not usado[l * 100 + c] and c >= 1 and l >= 1 and c <= grade.colunas and l <= grade.altura and serve(c, l)
	end
	for l = 1, grade.altura do
		for c = 1, grade.colunas do
			if ok(c, l) then
				local area = grade:areaDe(c, l)
				local function igual(x, y)
					return ok(x, y) and grade:areaDe(x, y) == area
				end
				local w, h = 1, 1
				while igual(c + w, l) do
					w += 1
				end
				local cresce = true
				while cresce do
					for x = c, c + w - 1 do
						if not igual(x, l + h) then
							cresce = false
						end
					end
					if cresce then
						h += 1
					end
				end
				for y = l, l + h - 1 do
					for x = c, c + w - 1 do
						usado[y * 100 + x] = true
					end
				end
				local meio = (grade:centro(c, l) + grade:centro(c + w - 1, l + h - 1)) / 2
				chamar(meio, w * T, h * T, TEMAS[area or "dormitorio"])
			end
		end
	end
end

local function luminaria(pai, onde, cor, alcance, brilho)
	parte(pai, "Moldura", V(4.4, 0.3, 1.6), onde + V(0, 0.1, 0), PRETO, "Metal", ENFEITE)
	local l = parte(pai, "Luminaria", V(4, 0.2, 1), onde - V(0, 0.1, 0), cor, "Neon", ENFEITE)
	local p = Instance.new("PointLight")
	p.Name = "Luz"
	p.Color = cor
	p.Range = alcance or 22
	p.Brightness = brilho or 0.9
	p.Shadows = false
	p.Parent = l
end

local LADOS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function predio(pai, nome, mapa)
	local pasta = Instance.new("Folder")
	pasta.Name = nome
	pasta.Parent = pai
	local grade = Grade.nova(mapa)
	local sorte = Random.new(30)

	retangulos(grade, function(c, l)
		if grade:livre(c, l) then
			return false
		end
		for dc = -1, 1 do
			for dl = -1, 1 do
				if grade:livre(c + dc, l + dl) then
					return true
				end
			end
		end
		return false
	end, function(meio, w, h, tema)
		parte(pasta, "Parede", V(w, H, h), meio + V(0, H / 2, 0), tema.parede, tema.material)
		parte(pasta, "Rodape", V(w + 0.3, 2.6, h + 0.3), meio + V(0, 1.3, 0), tema.rodape, "Metal", ENFEITE)
		parte(pasta, "Faixa", V(w + 0.2, 0.25, h + 0.2), meio + V(0, 2.75, 0), AMARELO, "Metal", ENFEITE)
	end)
	retangulos(grade, function(c, l)
		return grade:livre(c, l)
	end, function(meio, w, h, tema)
		parte(pasta, "Chao", V(w, 1, h), meio - V(0, 0.5, 0), tema.chao, tema.piso)
		parte(pasta, "Teto", V(w, 1, h), meio + V(0, H + 0.5, 0), C(44, 44, 46), "Concrete")
	end)

	for l = 1, grade.altura do
		for c = 1, grade.colunas do
			if grade:livre(c, l) then
				local letra = grade:letra(c, l)
				local meio = grade:centro(c, l)
				local tema = TEMAS[grade:areaDe(c, l) or "dormitorio"]
				if (c * 2 + l * 3) % 7 == 0 then
					luminaria(pasta, meio + V(0, H - 0.3, 0), tema.luz)
				end
				-- manchas escuras no chão
				if sorte:NextNumber() < 0.22 then
					local r = sorte:NextNumber(2, 6)
					parte(
						pasta,
						"Mancha",
						V(0.06, r, r * sorte:NextNumber(0.6, 1)),
						CFrame.new(meio + V(sorte:NextNumber(-2, 2), 0.03, sorte:NextNumber(-2, 2))) * CFrame.Angles(0, 0, math.pi / 2),
						C(24, 22, 26),
						"Slate",
						{ CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Transparency = 0.25 }
					)
				end
				for _, lado in LADOS do
					if letra == "." and not grade:livre(c + lado[1], l + lado[2]) then
						local dir = V(lado[1], 0, lado[2])
						local ao = V(math.abs(lado[2]), 0, math.abs(lado[1]))
						local x = sorte:NextNumber()
						if x < 0.35 then
							-- canos enferrujados
							for i, cor in { C(96, 62, 44), C(72, 74, 78) } do
								parte(pasta, "Cano", V(0.7, 0.7, 0.7) + ao * (T - 0.7), meio + dir * (T / 2 - 0.5) + V(0, H - 1 - i * 0.9, 0), cor, "CorrodedMetal", ENFEITE)
							end
						elseif x < 0.43 then
							-- caixas no canto, fora do caminho
							local q = meio + dir * (T / 2 - 1.4) + ao * 3.4
							parte(pasta, "Caixa", V(2.4, 2.4, 2.4), CFrame.new(q + V(0, 1.2, 0)) * CFrame.Angles(0, sorte:NextNumber(-0.2, 0.2), 0), C(94, 72, 44), "WoodPlanks")
							parte(pasta, "Caixa", V(1.6, 1.6, 1.6), CFrame.new(q + V(0, 3.2, 0)) * CFrame.Angles(0, sorte:NextNumber(-0.6, 0.6), 0), C(110, 84, 52), "WoodPlanks")
						elseif x < 0.52 then
							-- arranhões de quem tentou sair
							for i = -1, 1 do
								local q = meio + dir * (T / 2 - 0.08) + ao * (i * 0.5) + V(0, 5.5, 0)
								parte(pasta, "Arranhao", V(0.1, 3, 0.1) + ao * 0.08, CFrame.new(q) * CFrame.Angles(dir.X ~= 0 and 0.3 or 0, 0, dir.Z ~= 0 and 0.3 or 0), PRETO, "Slate", ENFEITE)
							end
						end
					end
				end
			end
		end
	end
	return pasta, grade
end

local function porta(pai, grade, letra, titulo)
	local meio = grade:achar(letra)[1]
	local c, l = grade:celula(meio)
	local passaX = grade:livre(c - 1, l) -- a porta fecha a passagem de lado
	local tam = passaX and V(1.4, H, T) or V(T, H, 1.4)
	local p = parte(pai, "Porta_" .. letra, tam, meio + V(0, H / 2, 0), C(70, 74, 80), "DiamondPlate")
	for _, s in { 1, -1 } do
		local frente = passaX and V(s, 0, 0) or V(0, 0, s)
		local onde = CFrame.lookAt(meio + frente * 1 + V(0, 7.5, 0), meio + frente * 5 + V(0, 7.5, 0))
		local t = placa(p, "Placa", V(7, 2.4, 0.2), onde, PRETO, { { titulo, 1, AMARELO } }, true)
		t.CanQuery = false
	end
	return p
end

local function aviso(p, texto, tempo, ligado)
	local a = Instance.new("ProximityPrompt")
	a.Name = "Aviso"
	a.ActionText = texto
	a.ObjectText = ""
	a.HoldDuration = tempo or 0
	a.MaxActivationDistance = 9
	a.RequiresLineOfSight = false
	a.Enabled = ligado ~= false
	a.Parent = p
	return a
end

local function maquina(pai, onde, cor, titulo, preco, item)
	local p = parte(pai, "Maquina_" .. item, V(3.4, 7, 2.6), onde * CFrame.new(0, 3.5, 0), cor, "Metal")
	placa(pai, "Vitrine", V(2.8, 4.6, 0.1), onde * CFrame.new(0, 4.2, -1.35), C(16, 18, 24), {
		{ titulo, 0.5, C(255, 255, 255), nil, "GothamBold" },
		{ preco .. " moedas", 0.3, AMARELO, nil, "GothamBold" },
	}, true)
	aviso(p, "Comprar", 0.3)
end

local function laboratorio(raiz)
	local pasta, grade = predio(raiz, "Laboratorio", Mapas.laboratorio)
	porta(pasta, grade, "a", "ALA 1")
	porta(pasta, grade, "b", "ALA 2")
	porta(pasta, grade, "c", "ALA 3")
	porta(pasta, grade, "x", "NÃO É A SAÍDA")
	for i, q in grade:achar("C") do
		local cama = parte(pasta, "Cama" .. i, V(4.4, 1, 8), q + V(0, 1.4, -0.6), C(70, 72, 76), "Metal")
		parte(pasta, "Colchao", V(4, 0.7, 7.6), q + V(0, 2.2, -0.6), C(196, 190, 170), "Fabric", ENFEITE)
		parte(pasta, "Travesseiro", V(3, 0.6, 1.6), q + V(0, 2.7, -3.4), C(226, 224, 214), "Fabric", ENFEITE)
		parte(pasta, "Cobertor", V(4.2, 0.4, 4), q + V(0, 2.5, 1.2), C(196, 92, 28), "Fabric", ENFEITE)
		aviso(cama, "Dormir", 0.5, false)
	end
	-- máquinas de lanche na parede oeste do dormitório, viradas para dentro
	local q = grade:achar("L")[1]
	for i, m in {
		{ "CAFÉ: corra mais hoje", Config.PRECOS.cafe, "cafe", C(110, 60, 30) },
		{ "PATO: faz barulho longe", Config.PRECOS.pato, "pato", C(200, 160, 30) },
		{ "COLETE: aguenta 1 susto", Config.PRECOS.colete, "colete", C(40, 90, 140) },
	} do
		local onde = q + V(-3.4, 0, (i - 2) * 4)
		maquina(pasta, CFrame.lookAt(onde, onde + V(1, 0, 0)), m[4], m[1], m[2], m[3])
	end
	-- fichas das criaturas ao lado das portas das alas
	local a, b, c = grade:achar("a")[1], grade:achar("b")[1], grade:achar("c")[1]
	plaquinha(pasta, 1, CFrame.lookAt(a + V(5.4, 6, -9), a + V(20, 6, -9)))
	plaquinha(pasta, 2, CFrame.lookAt(b + V(-5.4, 6, -9), b + V(-20, 6, -9)))
	plaquinha(pasta, 3, CFrame.lookAt(c + V(9, 6, 5.4), c + V(9, 6, 20)))
	local s = grade:achar("x")[1]
	placa(pasta, "Regras", V(8, 5, 0.2), CFrame.lookAt(s + V(-13, 6.5, -5.4), s + V(-13, 6.5, -20)), C(30, 32, 36), {
		{ "REGRAS DO SETOR 30", 0.25, AMARELO },
		{ "1. Faça a missão do dia.\n2. Volte e durma.\n3. Não morra (dá trabalho).", 0.7, nil, nil, nil, true },
	}, true)
	-- elevador da fuga
	local e = grade:achar("E")[1]
	parte(pasta, "ElevadorFuga", V(9, 0.3, 9), e + V(0, 0.15, 0), C(60, 200, 110), "Neon", { CanCollide = false })
	placa(pasta, "PlacaFuga", V(9, 2.4, 0.2), CFrame.lookAt(e + V(0, 9, 4.8), e + V(0, 9, -5)), PRETO, { { "LIBERDADE", 1, C(80, 255, 140) } }, true)
end

local function sala(raiz, n)
	local pasta, grade = predio(raiz, "Sala" .. n, Mapas["sala" .. n])
	local o = grade:achar("O")[1]
	local p = parte(pasta, "Volta", V(9.6, 10, 0.8), o + V(0, 5, 4.4), C(60, 64, 70), "DiamondPlate")
	placa(p, "Placa", V(6, 2, 0.2), CFrame.lookAt(o + V(0, 7.5, 3.9), o + V(0, 7.5, -5)), PRETO, { { "SAÍDA", 1, C(80, 255, 140) } }, true)
	aviso(p, "Voltar ao corredor")
	parte(pasta, "FaixaSaida", V(9, 0.1, 9), o + V(0, 0.05, 0), C(40, 130, 80), "Neon", ENFEITE)
end

-- Sala simples: chão, teto e quatro paredes
local function caixa(pasta, centro, w, d, h, tema, aberturas)
	parte(pasta, "Chao", V(w, 1, d), centro - V(0, 0.5, 0), tema.chao, tema.piso)
	parte(pasta, "Teto", V(w, 1, d), centro + V(0, h + 0.5, 0), C(40, 40, 42), "Concrete")
	for _, s in { 1, -1 } do
		for eixo = 1, 2 do
			local nome = (eixo == 1 and "x" or "z") .. (s == 1 and "+" or "-")
			local comp2 = eixo == 1 and d or w
			local dist = (eixo == 1 and w or d) / 2 + 0.5
			local function trecho(ini, fim, y0, y1)
				local m = (ini + fim) / 2
				local onde = eixo == 1 and V(s * dist, 0, m) or V(m, 0, s * dist)
				local tam = eixo == 1 and V(1, y1 - y0, fim - ini) or V(fim - ini, y1 - y0, 1)
				parte(pasta, "Parede", tam, centro + onde + V(0, (y0 + y1) / 2, 0), tema.parede, tema.material)
				if y0 == 0 then
					parte(pasta, "Rodape", V(tam.X + 0.2, 2.4, tam.Z + 0.2), centro + onde + V(0, 1.2, 0), tema.rodape, "Metal", ENFEITE)
				end
			end
			local a = aberturas[nome]
			if a then
				trecho(-comp2 / 2, -a / 2, 0, h)
				trecho(a / 2, comp2 / 2, 0, h)
				trecho(-a / 2, a / 2, math.min(h - 0.5, 10), h)
			else
				trecho(-comp2 / 2, comp2 / 2, 0, h)
			end
		end
	end
end

-- ---------- a cafeteria (lobby) ----------
local CAFE = { parede = C(150, 84, 62), material = "Brick", rodape = C(74, 46, 32), chao = C(122, 82, 52), piso = "WoodPlanks" }
local CIL = Enum.PartType.Cylinder
local EM_PE = CFrame.Angles(0, 0, math.pi / 2)
local MADEIRA, ESCURA, LATAO, CREME = C(128, 82, 46), C(62, 40, 28), C(190, 146, 70), C(238, 228, 206)

-- Cilindro em pé: "onde" é o centro da base
local function cilindro(pai, nome, raio, alto, onde, cor, material, extra)
	local e = table.clone(extra or {})
	e.Shape = CIL
	return parte(pai, nome, V(alto, raio * 2, raio * 2), CFrame.new(onde + V(0, alto / 2, 0)) * EM_PE, cor, material, e)
end

local function pendente(pai, onde, teto)
	cilindro(pai, "Fio", 0.06, teto - onde.Y - 0.8, onde + V(0, 0.8, 0), PRETO, "Metal", ENFEITE)
	cilindro(pai, "Cupula", 0.5, 0.5, onde + V(0, 0.5, 0), LATAO, "Metal", ENFEITE)
	cilindro(pai, "Cupula", 1.1, 0.5, onde, C(40, 66, 54), "Metal", ENFEITE)
	local l = parte(pai, "Lampada", V(0.9, 0.9, 0.9), onde - V(0, 0.1, 0), C(255, 206, 130), "Neon", { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Ball })
	local p = Instance.new("PointLight")
	p.Name = "Luz"
	p.Color = C(255, 188, 112)
	p.Range = 24
	p.Brightness = 1.1
	p.Shadows = false
	p.Parent = l
end

local function xicara(pai, onde)
	cilindro(pai, "Pires", 0.42, 0.06, onde, CREME, "SmoothPlastic", ENFEITE)
	cilindro(pai, "Xicara", 0.25, 0.34, onde + V(0, 0.06, 0), CREME, "SmoothPlastic", ENFEITE)
	cilindro(pai, "Cafe", 0.2, 0.02, onde + V(0, 0.39, 0), C(52, 28, 14), "SmoothPlastic", ENFEITE)
end

local function cadeira(pai, onde, frente)
	local q = CFrame.lookAt(onde, onde + frente)
	local function peca(nome, tam, pos, cor, material)
		parte(pai, nome, tam, q * CFrame.new(pos), cor, material)
	end
	cilindro(pai, "Assento", 1, 0.3, onde + V(0, 1.7, 0), C(136, 44, 40), "Fabric")
	peca("Encosto", V(1.9, 0.9, 0.2), V(0, 3.5, 0.95), MADEIRA, "Wood")
	for _, x in { -0.75, 0.75 } do
		peca("Pe", V(0.2, 4, 0.2), V(x, 2, 0.85), ESCURA, "Wood")
		peca("Pe", V(0.2, 1.7, 0.2), V(x * 0.9, 0.85, -0.65), ESCURA, "Wood")
	end
end

local function mesa(pai, onde, comBolo)
	cilindro(pai, "PeMesa", 1.2, 0.2, onde, ESCURA, "Metal")
	cilindro(pai, "PeMesa", 0.2, 2.7, onde + V(0, 0.2, 0), ESCURA, "Metal")
	cilindro(pai, "Mesa", 2.1, 0.25, onde + V(0, 2.9, 0), MADEIRA, "Wood")
	xicara(pai, onde + V(-0.9, 3.15, 0.3))
	if comBolo then
		cilindro(pai, "Prato", 0.6, 0.06, onde + V(0.8, 3.15, -0.3), CREME, "SmoothPlastic", ENFEITE)
		parte(pai, "Bolo", V(0.8, 0.5, 0.5), onde + V(0.8, 3.45, -0.3), C(92, 50, 30), "Fabric", ENFEITE)
		parte(pai, "Cobertura", V(0.82, 0.12, 0.52), onde + V(0.8, 3.75, -0.3), C(236, 170, 180), "SmoothPlastic", ENFEITE)
	else
		xicara(pai, onde + V(0.9, 3.15, -0.4))
	end
	cadeira(pai, onde + V(-3.1, 0, 0), V(1, 0, 0))
	cadeira(pai, onde + V(3.1, 0, 0), V(-1, 0, 0))
end

local function planta(pai, onde)
	cilindro(pai, "Vaso", 1, 1.8, onde, C(160, 92, 60), "Concrete")
	for i = 0, 8 do
		local a = i * 2.4
		local dir = CFrame.new(onde + V(0, 1.7, 0)) * CFrame.Angles(0, a, 0) * CFrame.Angles(0.35 + (i % 3) * 0.25, 0, 0)
		local folha = parte(pai, "Folha", V(0.8, 3.4 + i % 3, 0.16), dir * CFrame.new(0, 1.7, 0), i % 2 == 0 and C(44, 92, 52) or C(60, 116, 62), "Grass", ENFEITE)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = folha
	end
end

-- Janela falsa: dá para uma rua de noite que não existe (estamos no subsolo)
local function janela(pai, onde, para)
	local q = CFrame.lookAt(onde, para)
	parte(pai, "Rua", V(11, 6.4, 0.2), q, C(18, 26, 52), "SmoothPlastic", ENFEITE)
	cilindro(pai, "Lua", 0.1, 0.1, onde, CREME, "Neon", ENFEITE).CFrame = q * CFrame.new(-3, 1.7, -0.12) * CFrame.Angles(0, math.pi / 2, 0)
	for i = 0, 6 do
		local alto = 1.6 + (i * 5 % 4) * 0.6
		parte(pai, "Predio", V(1.3, alto, 0.1), q * CFrame.new(-4.4 + i * 1.45, -3.2 + alto / 2, -0.15), C(12, 14, 24), "SmoothPlastic", ENFEITE)
		parte(pai, "JanelaAcesa", V(0.3, 0.3, 0.06), q * CFrame.new(-4.6 + i * 1.45, -3.6 + alto * 0.8, -0.22), C(255, 200, 100), "Neon", ENFEITE)
	end
	for _, y in { -3.3, 0, 3.3 } do
		parte(pai, "Caixilho", V(11.6, 0.3, 0.5), q * CFrame.new(0, y, -0.2), ESCURA, "Wood", ENFEITE)
	end
	for _, x in { -5.7, 0, 5.7 } do
		parte(pai, "Caixilho", V(0.3, 6.9, 0.5), q * CFrame.new(x, 0, -0.2), ESCURA, "Wood", ENFEITE)
	end
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			cilindro(pai, "Cortina", 0.35, 7.6, onde, C(120, 34, 36), "Fabric", ENFEITE).CFrame = q * CFrame.new(s * (6.1 - i * 0.55), 0, -0.6) * EM_PE
		end
	end
end

local function balcaoDoCafe(pasta)
	-- balcão com tampo, vitrine de doces e bancos altos
	parte(pasta, "Balcao", V(20, 3.4, 3), V(23, 1.7, -16), ESCURA, "WoodPlanks")
	for i = 0, 6 do
		parte(pasta, "Ripa", V(2.4, 2.6, 0.2), V(14.8 + i * 2.75, 1.7, -14.45), C(44, 82, 66), "Wood", ENFEITE)
	end
	parte(pasta, "Tampo", V(20.8, 0.35, 3.8), V(23, 3.55, -16), C(206, 198, 186), "Marble")
	parte(pasta, "Vitrine", V(6, 2.2, 2.4), V(29, 4.8, -16), C(200, 226, 232), "Glass", { Transparency = 0.7, CanQuery = false })
	parte(pasta, "Prateleira", V(5.8, 0.1, 2.2), V(29, 4.8, -16), CREME, "SmoothPlastic", ENFEITE)
	parte(pasta, "TopoVitrine", V(6.2, 0.15, 2.6), V(29, 5.95, -16), LATAO, "Metal", ENFEITE)
	for i = 0, 4 do
		local x = 26.9 + i * 1.05
		cilindro(pasta, "Torta", 0.42, 0.45, V(x, 3.75, -16), i % 2 == 0 and C(104, 56, 32) or C(222, 170, 96), "Fabric", ENFEITE)
		cilindro(pasta, "Cobertura", 0.43, 0.1, V(x, 4.2, -16), i % 2 == 0 and C(240, 180, 190) or CREME, "SmoothPlastic", ENFEITE)
		parte(pasta, "Rosquinha", V(0.6, 0.35, 0.6), V(x, 5.05, -16), i % 2 == 0 and C(214, 90, 130) or C(120, 70, 40), "SmoothPlastic", ENFEITE)
	end
	for i = 0, 3 do
		local x = 15.5 + i * 3
		cilindro(pasta, "BancoPe", 0.18, 2.4, V(x, 0, -12), LATAO, "Metal")
		cilindro(pasta, "BancoPe", 0.8, 0.12, V(x, 0, -12), LATAO, "Metal")
		cilindro(pasta, "Banco", 0.95, 0.35, V(x, 2.4, -12), C(136, 44, 40), "Fabric")
	end
	-- máquina de café expresso
	parte(pasta, "Expresso", V(4, 2.2, 1.9), V(16, 4.85, -16.4), C(178, 182, 186), "Metal")
	parte(pasta, "Expresso", V(4.2, 0.3, 2.3), V(16, 6.05, -16.4), C(130, 34, 32), "Metal")
	for _, x in { 15, 17 } do
		cilindro(pasta, "Bico", 0.16, 0.6, V(x, 4.6, -17.6), PRETO, "Metal", ENFEITE)
		xicara(pasta, V(x, 3.75, -17.6))
	end
	cilindro(pasta, "Moedor", 0.5, 1.2, V(19.4, 3.75, -16.4), PRETO, "Metal", ENFEITE)
	cilindro(pasta, "Graos", 0.45, 0.9, V(19.4, 4.95, -16.4), C(80, 46, 26), "Glass", ENFEITE)
	-- prateleiras no fundo com canecas e potes
	for _, y in { 5.4, 8 } do
		parte(pasta, "Estante", V(18, 0.3, 1.4), V(23, y, -29), MADEIRA, "Wood", ENFEITE)
		for i = 0, 9 do
			local x = 15 + i * 1.75
			local cor = ({ CREME, C(120, 44, 40), C(50, 90, 72), LATAO })[(i * 3 + math.floor(y)) % 4 + 1]
			cilindro(pasta, "Pote", i % 3 == 0 and 0.5 or 0.33, i % 3 == 0 and 1.3 or 0.7, V(x, y + 0.15, -29), cor, "SmoothPlastic", ENFEITE)
		end
	end
	placa(pasta, "Cardapio", V(18, 4.2, 0.3), CFrame.lookAt(V(23, 12, -29.7), V(23, 12, 0)), C(28, 36, 32), {
		{ "CARDÁPIO", 0.22, LATAO },
		{ "Café de ontem ............ 1 grito", 0.18, CREME, nil, nil, true },
		{ "Bolo que se mexe ......... 2 gritos", 0.18, CREME, nil, nil, true },
		{ "Sanduíche da Geladeira ... não pergunte", 0.18, CREME, nil, nil, true },
		{ "Pato quente .............. QUAC", 0.18, CREME, nil, nil, true },
	}, true)
	local est = parte(pasta, "Estagiario", V(2, 5, 2), CFrame.lookAt(V(22.5, 2.5, -20.5), V(22.5, 2.5, 0)), PRETO, "Plastic", { Transparency = 1, CanCollide = false, CanQuery = false })
	aviso(est, "Conversar").ObjectText = "O Estagiário"
	est.Aviso.MaxActivationDistance = 12
end

local function recepcao(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Recepcao"
	pasta.Parent = raiz
	caixa(pasta, V(0, 0, 0), 80, 60, 16, CAFE, { ["x+"] = 16 })
	for x = -30, 30, 15 do
		parte(pasta, "Viga", V(1, 1, 60), V(x, 15.4, 0), ESCURA, "Wood", ENFEITE)
	end
	for _, q in { V(-26, 9.5, -12), V(-26, 9.5, 12), V(-8, 9.5, 14), V(10, 9.5, 14), V(27, 9.5, 14), V(16, 9.5, -8), V(28, 9.5, -8), V(-14, 9.5, -12) } do
		pendente(pasta, q, 16)
	end
	parte(pasta, "Tapete", V(12, 0.08, 26), V(0, 0.04, 4), C(110, 36, 38), "Fabric", ENFEITE)
	parte(pasta, "Tapete", V(10.8, 0.1, 24.8), V(0, 0.05, 4), C(140, 60, 48), "Fabric", ENFEITE)
	local nascer = Instance.new("SpawnLocation")
	nascer.Name = "Chegada"
	nascer.Anchored = true
	nascer.CanCollide = false
	nascer.Transparency = 1
	nascer.Size = V(10, 0.4, 10)
	nascer.CFrame = CFrame.new(0, 0.2, 14)
	nascer.TopSurface = Enum.SurfaceType.Smooth
	nascer.Neutral = true
	nascer.Duration = 0
	nascer.Parent = pasta

	for i, q in { V(-28, 0, -14), V(-17, 0, -14), V(-28, 0, 14), V(-17, 0, 19), V(17, 0, 10), V(28, 0, 12), V(17, 0, 21) } do
		mesa(pasta, q, i % 2 == 0)
	end
	for _, q in { V(-37, 0, -27), V(37, 0, 27), V(-37, 0, 27), V(37, 0, -10.5) } do
		planta(pasta, q)
	end
	janela(pasta, V(-24, 8, -29.8), V(-24, 8, 0))
	janela(pasta, V(4, 8, 29.8), V(4, 8, 0))
	balcaoDoCafe(pasta)

	-- a porta dos fundos da cafeteria é o elevador para o Setor 30
	parte(pasta, "Elevador", V(16, 0.4, 12), V(0, 0.2, -22), C(226, 110, 30), "Neon", { CanCollide = false })
	parte(pasta, "PisoElevador", V(14, 0.5, 10), V(0, 0.25, -22), C(60, 60, 64), "DiamondPlate")
	parte(pasta, "FundoElevador", V(16, 12, 0.6), V(0, 6, -29.5), C(70, 72, 78), "DiamondPlate")
	for _, x in { -8.5, 8.5 } do
		parte(pasta, "Lateral", V(0.8, 12, 13), V(x, 6, -22.7), C(70, 60, 54), "CorrodedMetal")
	end
	placa(pasta, "TituloElevador", V(18.4, 3.6, 0.4), CFrame.lookAt(V(0, 13, -15.6), V(0, 13, 10)), PRETO, {
		{ "SOBREVIVER", 0.6, C(255, 130, 40) },
		{ "Suba no elevador para começar", 0.35, nil, "Situacao", "Gotham" },
	}, true)
	placa(pasta, "NomeDoJogo", V(13, 6, 0.3), CFrame.lookAt(V(0, 7, -29.1), V(0, 7, 10)), PRETO, {
		{ "SETOR 30", 0.6, C(230, 60, 50) },
		{ "Só funcionários e quem já desistiu", 0.3 },
	}, true)
	placa(pasta, "NomeDoCafe", V(16, 3, 0.4), CFrame.lookAt(V(22, 13, 29.7), V(22, 13, 0)), C(44, 82, 66), {
		{ "CAFÉ TRINTA", 0.95, CREME },
	}, true)

	-- placar dos mais rápidos
	local linhas = {
		{ "OS MAIS RÁPIDOS", 0.13, AMARELO, "Titulo" },
		{ "Quem terminou o Capítulo 1 em menos tempo", 0.06, C(190, 190, 180), "Legenda", "Gotham" },
	}
	for i = 1, 10 do
		local cor = i == 1 and C(255, 215, 80) or i == 2 and C(210, 216, 224) or i == 3 and C(214, 140, 80) or nil
		table.insert(linhas, { i .. ".  ---", 0.076, cor, "Lugar" .. i, "RobotoMono", true })
	end
	placa(pasta, "Placar", V(18, 12.5, 0.4), CFrame.lookAt(V(-39.7, 7.6, 0), V(0, 7.6, 0)), C(16, 18, 22), linhas, true)
	parte(pasta, "MolduraPlacar", V(0.3, 13.3, 18.8), V(-39.95, 7.6, 0), AMARELO, "Neon", ENFEITE)

	-- painel dos capítulos
	local caps = { { "CAPÍTULOS", 0.16, AMARELO } }
	for i, cap in Config.CAPITULOS do
		local dias = string.format("Dias %d a %d", i * 5 - 4, i * 5)
		table.insert(caps, {
			string.format("%d. %s  (%s)  %s", i, cap.nome, dias, cap.dias and "ABERTO" or "em breve"),
			0.12,
			cap.dias and C(90, 230, 130) or C(140, 140, 140),
			"Capitulo" .. i,
			"Gotham",
			true,
		})
	end
	placa(pasta, "Capitulos", V(15, 9, 0.3), CFrame.lookAt(V(-24, 7.4, 29.7), V(-24, 7.4, 0)), C(16, 18, 22), caps, true)

	-- níveis de perigo
	local niveis = { { "NÍVEIS DE PERIGO", 0.2, C(255, 255, 255) } }
	for _, n in { "verde", "amarelo", "vermelho", "preto" } do
		local x = Criaturas.NIVEIS[n]
		table.insert(niveis, { x.nome .. ": " .. x.explica, 0.18, x.cor, n, "GothamBold", true })
	end
	placa(pasta, "Niveis", V(15, 9, 0.3), CFrame.lookAt(V(22, 6.6, 29.7), V(22, 6.6, 0)), C(16, 18, 22), niveis, true)

	placa(pasta, "TituloArquivo", V(16, 3, 0.4), CFrame.lookAt(V(39.6, 12, 0), V(0, 12, 0)), PRETO, {
		{ "ARQUIVO PROIBIDO", 0.95, C(190, 120, 255) },
	}, true)
end

local function arquivo(raiz)
	local pasta = Instance.new("Folder")
	pasta.Name = "Arquivo"
	pasta.Parent = raiz
	local porLado = Criaturas.TOTAL_PORTAS / 2
	local passo = 16
	local comprimento = porLado * passo + 20
	local x0 = 41
	local tema = { parede = C(66, 62, 76), material = "Concrete", rodape = C(34, 30, 44), chao = C(58, 56, 64), piso = "Slate" }
	caixa(pasta, V(x0 + comprimento / 2, 0, 0), comprimento, 20, 13, tema, { ["x-"] = 16, ["x+"] = 8 })
	for i = 1, Criaturas.TOTAL_PORTAS do
		local lado = i % 2 == 1 and -1 or 1
		local x = x0 + 12 + math.floor((i - 1) / 2) * passo
		local z = lado * 9.7
		local f = Criaturas.lista[i]
		local pronta = f and f.tipo
		local cor = f and Criaturas.NIVEIS[f.nivel].cor or C(70, 70, 76)
		local function vira(px, y, pz)
			return CFrame.lookAt(V(px, y, pz), V(px, y, 0))
		end
		local p = parte(pasta, "Porta" .. string.format("%03d", i), V(6, 9, 0.8), vira(x - 3, 4.5, z), C(74, 78, 84), "DiamondPlate")
		parte(pasta, "Batente", V(7, 9.6, 0.5), vira(x - 3, 4.8, z + lado * 0.1), cor, pronta and "Neon" or "Metal", ENFEITE)
		placa(pasta, "Numero", V(4.4, 2.2, 0.2), vira(x - 3, 6.8, z - lado * 0.45), PRETO, {
			{ string.format("%03d", i), pronta and 1 or 0.62, C(240, 240, 230) },
			{ pronta and "" or "em breve", pronta and 0.01 or 0.35, C(150, 150, 150), nil, "Gotham" },
		}, true)
		if pronta then
			aviso(p, "Entrar").ObjectText = f.nome
		end
		if f then
			plaquinha(pasta, i, vira(x + 3.6, 5, z))
		end
		if i % 4 == 1 then
			luminaria(pasta, V(x, 12.7, 0), i > 8 and C(255, 70, 60) or C(210, 190, 255), 24, 0.8)
		end
	end

	-- porta 000 e o fliperama escondido
	local xf = x0 + comprimento
	local p = parte(pasta, "Porta000", V(1, 10, 8), V(xf + 0.5, 5, 0), C(66, 62, 76), "Concrete")
	placa(pasta, "Numero000", V(2, 0.8, 0.1), CFrame.lookAt(V(xf - 0.1, 5, 0), V(0, 5, 0)), C(60, 56, 70), { { "000", 1, C(96, 92, 108) } })
	aviso(p, "???", 1)
	local sala0 = V(xf + 21, 0, 0)
	caixa(pasta, sala0, 40, 36, 13, { parede = C(40, 20, 70), material = "Fabric", rodape = C(240, 60, 180), chao = C(30, 20, 50), piso = "Fabric" }, { ["x-"] = 8 })
	luminaria(pasta, sala0 + V(-8, 12.7, 0), C(80, 220, 255), 34, 1.2)
	luminaria(pasta, sala0 + V(8, 12.7, 0), C(255, 80, 200), 34, 1.2)
	local jogos = { "COBRINHA", "PEGA-PEGA", "ABISMO", "BAIRRO TURBO", "TORRE BAMBA", "PULO DO SAPO", "BOLINHA GULOSA" }
	local cores = { C(80, 220, 100), C(255, 150, 60), C(200, 40, 50), C(60, 160, 255), C(250, 210, 60), C(255, 120, 190), C(160, 100, 255) }
	for i, nome in jogos do
		local lado = i % 2 == 1 and -1 or 1
		local q = sala0 + V(-12 + math.floor((i - 1) / 2) * 8, 0, lado * 14.5)
		local onde = CFrame.lookAt(q, V(q.X, 0, 0))
		parte(pasta, "Gabinete", V(4, 7.5, 3), onde * CFrame.new(0, 3.75, 0), C(24, 22, 34), "SmoothPlastic")
		parte(pasta, "Painel", V(4, 0.4, 2), onde * CFrame.new(0, 3.2, -2) * CFrame.Angles(-0.2, 0, 0), cores[i], "SmoothPlastic")
		placa(pasta, "TelaJogo", V(3.4, 2.8, 0.1), onde * CFrame.new(0, 5, -1.55), C(8, 10, 24), {
			{ nome, 0.6, cores[i], nil, "Arcade" },
			{ "INSIRA FICHA", 0.3, C(240, 240, 240), nil, "Arcade" },
		}, true)
		parte(pasta, "Letreiro", V(4, 0.8, 0.3), onde * CFrame.new(0, 7.1, -1.6), cores[i], "Neon", ENFEITE)
	end
	-- o Pato Supremo
	local d = sala0 + V(16, 0, 0)
	parte(pasta, "Pedestal", V(4, 3, 4), d + V(0, 1.5, 0), C(230, 230, 236), "Marble")
	local corpo = parte(pasta, "PatoSupremo", V(2.6, 2.6, 2.6), d + V(0, 4.2, 0), C(255, 205, 40), "SmoothPlastic", { Shape = Enum.PartType.Ball })
	parte(pasta, "CabecaPato", V(1.7, 1.7, 1.7), d + V(-0.9, 5.9, 0), C(255, 205, 40), "SmoothPlastic", { Shape = Enum.PartType.Ball })
	parte(pasta, "BicoPato", V(0.9, 0.3, 0.8), d + V(-2, 5.8, 0), C(255, 120, 20), "SmoothPlastic")
	for _, z in { -0.45, 0.45 } do
		parte(pasta, "OlhoPato", V(0.3, 0.3, 0.3), d + V(-1.6, 6.25, z), PRETO, "SmoothPlastic", { Shape = Enum.PartType.Ball })
	end
	aviso(corpo, "Apertar o Pato Supremo")
end

function Construtor.tudo(pai)
	local raiz = Instance.new("Folder")
	raiz.Name = "Mapa"
	raiz.Parent = pai
	recepcao(raiz)
	arquivo(raiz)
	laboratorio(raiz)
	for n = 1, 3 do
		sala(raiz, n)
	end
	return raiz
end

return Construtor
