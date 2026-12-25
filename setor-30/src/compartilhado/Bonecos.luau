-- Os monstros são montados por código: ossos + peças. O servidor só move um ponto
-- invisível; cada jogador desenha e anima o boneco no próprio aparelho.
local Bonecos = {}

local V = Vector3.new
local C = Color3.fromRGB
local cf = CFrame.new
local ang = CFrame.Angles

-- osso = { pai, posição da junta em relação ao pai }
-- peça = { osso, tamanho, posição em relação à junta, cor, material, forma }
local PEDRA, PRETO, BRANCO = C(166, 164, 156), C(12, 12, 14), C(235, 230, 220)
local LARANJA = C(226, 104, 28)

local function humano(cor, pele, material)
	return {
		quadril = { nil, V(0, 3, 0) },
		tronco = { "quadril", V(0, 0.2, 0) },
		cabeca = { "tronco", V(0, 2.3, 0) },
		bracoE = { "tronco", V(-1.45, 2, 0) },
		bracoD = { "tronco", V(1.45, 2, 0) },
		maoE = { "bracoE", V(0, -1.5, 0) },
		maoD = { "bracoD", V(0, -1.5, 0) },
		pernaE = { "quadril", V(-0.55, 0, 0) },
		pernaD = { "quadril", V(0.55, 0, 0) },
	},
		{
			{ "tronco", V(2, 2.2, 1.1), V(0, 1.1, 0), cor, material },
			{ "cabeca", V(1.3, 1.4, 1.3), V(0, 0.75, 0), pele, material, "esfera" },
			{ "bracoE", V(0.8, 1.6, 0.8), V(0, -0.75, 0), cor, material },
			{ "bracoD", V(0.8, 1.6, 0.8), V(0, -0.75, 0), cor, material },
			{ "maoE", V(0.7, 1.5, 0.7), V(0, -0.7, 0), pele, material },
			{ "maoD", V(0.7, 1.5, 0.7), V(0, -0.7, 0), pele, material },
			{ "pernaE", V(0.9, 3, 0.9), V(0, -1.5, 0), cor, material },
			{ "pernaD", V(0.9, 3, 0.9), V(0, -1.5, 0), cor, material },
		}
end

local tipos = {}

function tipos.estatua()
	local ossos, pecas = humano(PEDRA, PEDRA, "Marble")
	for _, p in {
		-- olhos fundos, sorriso rachado e uma folha de louro torta
		{ "cabeca", V(0.34, 0.42, 0.2), V(-0.28, 0.9, -0.58), PRETO, "Slate", "esfera" },
		{ "cabeca", V(0.34, 0.42, 0.2), V(0.28, 0.9, -0.58), PRETO, "Slate", "esfera" },
		{ "cabeca", V(0.1, 0.1, 0.1), V(-0.28, 0.9, -0.7), BRANCO, "Neon", "esfera" },
		{ "cabeca", V(0.1, 0.1, 0.1), V(0.28, 0.9, -0.7), BRANCO, "Neon", "esfera" },
		{ "cabeca", V(0.7, 0.12, 0.15), V(0, 0.4, -0.58), PRETO, "Slate" },
		{ "cabeca", V(1.45, 0.25, 1.45), V(0, 1.2, 0), C(120, 118, 90), "Slate", "esfera" },
		{ "tronco", V(2.3, 0.5, 1.4), V(0, 2.05, 0), C(140, 138, 130), "Marble" },
		{ "tronco", V(0.12, 1.6, 0.1), V(0.4, 1.1, -0.56), PRETO, "Slate" },
		{ "quadril", V(2.1, 0.9, 1.3), V(0, -0.1, 0), C(140, 138, 130), "Marble" },
	} do
		table.insert(pecas, p)
	end
	return ossos, pecas
end

function tipos.dona()
	local VESTIDO, PELE = C(34, 26, 44), C(196, 190, 178)
	local ossos = {
		quadril = { nil, V(0, 4.2, 0) },
		tronco = { "quadril", V(0, 0, 0) },
		cabeca = { "tronco", V(0, 3, 0) },
		bracoE = { "tronco", V(-1, 2.6, 0) },
		bracoD = { "tronco", V(1, 2.6, 0) },
		maoE = { "bracoE", V(0, -2.2, 0) },
		maoD = { "bracoD", V(0, -2.2, 0) },
	}
	local pecas = {
		{ "quadril", V(3.4, 1.4, 3.4), V(0, -3.4, 0), VESTIDO, "Fabric", "esfera" },
		{ "quadril", V(2.8, 3, 2.8), V(0, -2.4, 0), VESTIDO, "Fabric", "esfera" },
		{ "quadril", V(2, 3.4, 1.9), V(0, -0.8, 0), VESTIDO, "Fabric", "esfera" },
		{ "tronco", V(1.6, 3, 1.1), V(0, 1.4, 0), VESTIDO, "Fabric" },
		{ "tronco", V(1.1, 0.5, 1.2), V(0, 2.9, 0), BRANCO, "Fabric", "esfera" },
		{ "cabeca", V(1.3, 1.8, 1.3), V(0, 0.8, 0), PELE, "SmoothPlastic", "esfera" },
		{ "cabeca", V(1.45, 1, 1.45), V(0, 1.5, 0.15), C(90, 88, 92), "Fabric", "esfera" },
		{ "cabeca", V(0.9, 0.9, 0.9), V(0, 2.2, 0.3), C(90, 88, 92), "Fabric", "esfera" },
		-- venda nos olhos e boca costurada
		{ "cabeca", V(1.4, 0.45, 1.4), V(0, 1, 0), C(150, 30, 34), "Fabric", "esfera" },
		{ "cabeca", V(0.6, 0.08, 0.1), V(0, 0.4, -0.58), PRETO, "Fabric" },
		{ "cabeca", V(0.06, 0.24, 0.1), V(-0.18, 0.4, -0.6), PRETO, "Fabric" },
		{ "cabeca", V(0.06, 0.24, 0.1), V(0.18, 0.4, -0.6), PRETO, "Fabric" },
	}
	for _, lado in { "E", "D" } do
		table.insert(pecas, { "braco" .. lado, V(0.5, 2.3, 0.5), V(0, -1.1, 0), VESTIDO, "Fabric" })
		table.insert(pecas, { "mao" .. lado, V(0.35, 1.8, 0.35), V(0, -0.9, 0), PELE, "SmoothPlastic" })
		for d = -1, 1 do
			table.insert(pecas, { "mao" .. lado, V(0.1, 1, 0.1), V(d * 0.15, -2.2, 0), PELE, "SmoothPlastic" })
		end
	end
	return ossos, pecas
end

function tipos.imitador(pele)
	local ossos, pecas = humano(LARANJA, pele or C(214, 168, 128), "SmoothPlastic")
	for _, p in {
		{ "cabeca", V(0.2, 0.28, 0.12), V(-0.26, 0.9, -0.6), PRETO, "SmoothPlastic", "esfera" },
		{ "cabeca", V(0.2, 0.28, 0.12), V(0.26, 0.9, -0.6), PRETO, "SmoothPlastic", "esfera" },
		{ "cabeca", V(0.7, 0.2, 0.14), V(0, 0.42, -0.57), BRANCO, "SmoothPlastic" },
		{ "tronco", V(1.2, 0.5, 0.05), V(0, 1.6, -0.56), BRANCO, "SmoothPlastic" },
		{ "tronco", V(0.9, 0.12, 0.06), V(0, 1.6, -0.58), PRETO, "SmoothPlastic" },
	} do
		table.insert(pecas, p)
	end
	return ossos, pecas
end

function tipos.estagiario()
	local ossos, pecas = humano(BRANCO, C(224, 180, 140), "SmoothPlastic")
	for _, p in {
		{ "cabeca", V(1.4, 0.7, 1.4), V(0, 1.25, 0.1), C(120, 60, 24), "Fabric", "esfera" },
		{ "cabeca", V(0.45, 0.45, 0.1), V(-0.3, 0.9, -0.62), C(150, 200, 230), "Glass" },
		{ "cabeca", V(0.45, 0.45, 0.1), V(0.3, 0.9, -0.62), C(150, 200, 230), "Glass" },
		{ "cabeca", V(0.5, 0.1, 0.1), V(0, 0.42, -0.6), C(140, 50, 40), "SmoothPlastic" },
		{ "tronco", V(0.3, 1.4, 0.08), V(0, 1.3, -0.57), C(30, 80, 160), "Fabric" },
		{ "tronco", V(0.5, 0.6, 0.08), V(0.6, 1.4, -0.58), C(80, 220, 120), "Neon" },
		{ "maoD", V(0.5, 0.7, 0.5), V(0, -1.4, -0.5), C(90, 50, 30), "SmoothPlastic" },
	} do
		table.insert(pecas, p)
	end
	return ossos, pecas
end

-- Cria o boneco. Devolve { modelo, ossos, pecas }.
function Bonecos.criar(tipo, pele)
	local ossos, lista = tipos[tipo](pele)
	local modelo = Instance.new("Model")
	modelo.Name = tipo
	local rig = { modelo = modelo, ossos = ossos, pecas = {}, offsets = {}, donos = {}, ordem = {} }
	local pronto = {}
	local function por(nome)
		if pronto[nome] then
			return
		end
		if ossos[nome][1] then
			por(ossos[nome][1])
		end
		pronto[nome] = true
		table.insert(rig.ordem, nome)
	end
	for nome in ossos do
		por(nome)
	end
	for _, d in lista do
		local p = Instance.new("Part")
		p.Name = d[1]
		p.Size = d[2]
		p.Color = d[4]
		p.Material = Enum.Material[d[5]]
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if d[6] == "esfera" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Parent = modelo
		table.insert(rig.pecas, p)
		table.insert(rig.offsets, cf(d[3]))
		table.insert(rig.donos, d[1])
	end
	return rig
end

-- Põe o boneco em "raiz" (os pés) com os giros de cada osso.
function Bonecos.posar(rig, raiz, giros)
	local mundo = {}
	for _, nome in rig.ordem do
		local osso = rig.ossos[nome]
		local base = osso[1] and mundo[osso[1]] or raiz
		mundo[nome] = base * cf(osso[2]) * (giros[nome] or cf())
	end
	for i, p in rig.pecas do
		p.CFrame = mundo[rig.donos[i]] * rig.offsets[i]
	end
end

local rad = math.rad
local function g(x, y, z)
	return ang(rad(x), rad(y or 0), rad(z or 0))
end

-- As poses do Estátua. A primeira é a de perseguição.
Bonecos.poses = {
	{ bracoE = g(95, 0, -8), bracoD = g(80, 0, 8), cabeca = g(-10, 0, 14), pernaE = g(25), pernaD = g(-25) },
	{ bracoE = g(20, 0, -150), maoE = g(0, 0, -20), bracoD = g(60, 0, 40), maoD = g(100, 0, 0), cabeca = g(-25, 40, 0) }, -- raio
	{ bracoE = g(0, 0, -90), maoE = g(0, 0, -95), bracoD = g(0, 0, 90), maoD = g(0, 0, 95), cabeca = g(0, 30, 0) }, -- musculoso
	{ bracoE = g(0, 0, -45), maoE = g(0, 0, 95), bracoD = g(0, 0, 160), cabeca = g(0, 0, 20), quadril = g(0, 20, 6) }, -- modelo
	{ bracoD = g(60, 0, -20), maoD = g(110, 0, 0), bracoE = g(30, 0, 30), tronco = g(-22), cabeca = g(-15) }, -- pensador
	{ bracoE = g(150, 0, -30), bracoD = g(150, 0, 30), pernaD = g(0, 0, 60), cabeca = g(20) }, -- bailarina
}

function Bonecos.animar(tipo, estado, t, extra)
	local s = math.sin
	if tipo == "estatua" then
		return Bonecos.poses[(extra.pose or 0) % #Bonecos.poses + 1]
	elseif tipo == "dona" then
		if estado == "caca" then
			return {
				bracoE = g(100 + s(t * 9) * 10, 0, -10),
				bracoD = g(95 + s(t * 11) * 10, 0, 10),
				cabeca = g(-10, s(t * 23) * 8, s(t * 31) * 14),
				tronco = g(-14),
			}
		end
		-- dedo na boca: shhh
		return {
			bracoD = g(48, 0, -18),
			maoD = g(100, 0, -12),
			bracoE = g(s(t) * 6, 0, -8),
			cabeca = g(0, s(t * 0.9) * 40, s(t * 0.7) * 8),
			quadril = cf(0, s(t * 2) * 0.12, 0),
		}
	elseif tipo == "imitador" then
		if estado == "caca" then
			local p = s(t * 13) * 45
			return {
				bracoE = g(170, 0, -20 + s(t * 20) * 15),
				bracoD = g(170, 0, 20 + s(t * 17) * 15),
				pernaE = g(p),
				pernaD = g(-p),
				cabeca = g(0, 0, s(t * 15) * 35),
			}
		end
		-- dança: todos no mesmo passo, menos um
		local b = t * 5
		local giros = {
			quadril = cf(s(b) * 0.4, math.abs(s(b)) * 0.3, 0) * g(0, s(b / 2) * 20),
			bracoE = g(90 + s(b) * 60, 0, -25),
			bracoD = g(90 - s(b) * 60, 0, 25),
			maoE = g(30),
			maoD = g(30),
			cabeca = g(0, s(b) * 20, 0),
			pernaE = g(math.max(0, s(b)) * 35),
			pernaD = g(math.max(0, -s(b)) * 35),
		}
		if extra.errado then
			-- de tempos em tempos ele erra um movimento; a cada rodada o erro fica menor
			local ciclo = t % 3.2
			local rodada = extra.rodada or 1
			if ciclo < 1.1 then
				if rodada == 1 then
					giros.bracoE = g(0, 0, -170 + s(t * 25) * 20)
					giros.cabeca = g(0, 0, 60)
				elseif rodada == 2 then
					giros.bracoD = g(90 + s(b) * 60, 0, 25)
					giros.cabeca = g(0, -s(b) * 60, 0)
				else
					giros.cabeca = g(0, 180 * math.min(1, ciclo * 4), 0)
				end
			end
		end
		return giros
	end
	-- estagiário: respira, treme e toma café
	local gole = math.max(0, s(t * 0.8)) ^ 4
	return {
		bracoD = g(20 + gole * 40),
		maoD = g(60 + gole * 60),
		bracoE = g(s(t * 2) * 5, 0, -5),
		cabeca = g(gole * 12, s(t * 0.5) * 25, 0),
	}
end

return Bonecos
