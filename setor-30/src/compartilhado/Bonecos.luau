-- Os monstros são montados por código: ossos + formas ovais sobrepostas, sem quinas.
-- O servidor só move um ponto invisível; cada jogador desenha e anima o boneco
-- no próprio aparelho. Todos os desenhos são nossos.
local Bonecos = {}

local V = Vector3.new
local C = Color3.fromRGB
local cf = CFrame.new
local ang = CFrame.Angles

local PRETO, BRANCO = C(10, 9, 11), C(232, 226, 212)
local LARANJA, LARANJA2 = C(206, 88, 24), C(166, 66, 18)

-- ---------- ferramentas de modelagem ----------
-- osso = { pai, posição da junta em relação ao pai }
local Molde = {}
Molde.__index = Molde

local function molde(ossos)
	return setmetatable({ ossos = ossos, pecas = {} }, Molde)
end

function Molde:bola(osso, pos, tam, cor, material, giro)
	table.insert(self.pecas, { osso = osso, tam = tam, cf = giro and cf(pos) * giro or cf(pos), cor = cor, material = material or "SmoothPlastic" })
end

-- Tubo orgânico: passa por pontos { x, y, z, largura, fundura } e afina entre eles
function Molde:tubo(osso, pontos, cor, material, partes)
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local pa, pb = V(a[1], a[2], a[3]), V(b[1], b[2], b[3])
		local d = pb - pa
		local n = partes or 3
		local dir = d.Unit
		local giro = ang(math.atan2(dir.Z, dir.Y), 0, math.asin(math.clamp(-dir.X, -1, 1)))
		for k = 1, n do
			local t = (k - 0.5) / n
			local x, z = a[4] + (b[4] - a[4]) * t, a[5] + (b[5] - a[5]) * t
			self:bola(osso, pa + d * t, V(x, math.max(d.Magnitude / n * 2.6, math.min(x, z) * 1.15), z), cor, material, giro)
		end
	end
end

local function esqueleto(e)
	local a = e or {}
	local perna, braco, tronco, ombro = a.perna or 1.6, a.braco or 1.15, a.tronco or 1.95, a.ombro or 0.8
	return {
		quadril = { nil, V(0, perna * 2 + 0.15, 0) },
		tronco = { "quadril", V(0, 0.15, 0) },
		cabeca = { "tronco", V(0, tronco, 0) },
		bracoE = { "tronco", V(-ombro, tronco - 0.42, 0) },
		bracoD = { "tronco", V(ombro, tronco - 0.42, 0) },
		maoE = { "bracoE", V(0, -braco, 0) },
		maoD = { "bracoD", V(0, -braco, 0) },
		pernaE = { "quadril", V(-0.36, 0, 0) },
		pernaD = { "quadril", V(0.36, 0, 0) },
		canelaE = { "pernaE", V(0, -perna, 0) },
		canelaD = { "pernaD", V(0, -perna, 0) },
	}
end

-- Mão com palma, quatro dedos e polegar, na ponta do antebraço
local function mao(m, lado, y, tam, dedo, cor, material)
	local osso = "mao" .. lado
	local s = lado == "E" and 1 or -1
	m:bola(osso, V(0, y, 0), V(0.2, 0.46, 0.4) * tam, cor, material)
	for i = 0, 3 do
		local z = (i - 1.5) * 0.1 * tam
		local c = dedo * (i == 0 and 0.85 or i == 3 and 0.75 or 1)
		m:tubo(osso, { { 0, y - 0.16 * tam, z, 0.1 * tam, 0.1 * tam }, { 0.03 * s, y - 0.16 * tam - c * 0.55, z * 1.15, 0.09 * tam, 0.09 * tam }, { 0.1 * s, y - 0.16 * tam - c, z * 1.2, 0.06 * tam, 0.06 * tam } }, cor, material, 1)
	end
	m:bola(osso, V(0.06 * s, y - 0.08, -0.22 * tam), V(0.1, 0.34, 0.1) * tam, cor, material, ang(0.5, 0, 0))
end

local function pe(m, lado, y, cor, material)
	m:bola("canela" .. lado, V(0, y, -0.2), V(0.36, 0.26, 0.86), cor, material)
	m:bola("canela" .. lado, V(0, y + 0.08, 0.06), V(0.34, 0.36, 0.42), cor, material)
end

-- Cabeça de gente: crânio, maçãs do rosto, queixo, nariz e orelhas
local function cabeca(m, cor, material, fino)
	local f = fino or 1
	m:bola("cabeca", V(0, 0.68, 0.06), V(0.82 * f, 0.92, 0.98), cor, material)
	m:bola("cabeca", V(0, 0.46, -0.14), V(0.7 * f, 0.84, 0.66), cor, material)
	m:bola("cabeca", V(0, 0.2, -0.22), V(0.42 * f, 0.36, 0.42), cor, material)
	m:bola("cabeca", V(0, 0.74, -0.36), V(0.6 * f, 0.16, 0.2), cor, material)
	m:bola("cabeca", V(0, 0.52, -0.49), V(0.12, 0.34, 0.16), cor, material, ang(0.25, 0, 0))
	m:bola("cabeca", V(0, 0.4, -0.52), V(0.19, 0.12, 0.17), cor, material)
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.23 * s * f, 0.45, -0.32), V(0.24, 0.2, 0.24), cor, material)
		m:bola("cabeca", V(0.4 * s * f, 0.56, 0.04), V(0.1, 0.28, 0.2), cor, material, ang(0, 0.3 * s, 0))
	end
	m:tubo("tronco", { { 0, m.ossos.cabeca[2].Y - 0.45, 0.06, 0.52 * f, 0.5 }, { 0, m.ossos.cabeca[2].Y + 0.3, 0, 0.4 * f, 0.42 } }, cor, material, 3)
end

-- Corpo de gente vestida
local function gente(m, roupa, sombra, pele, manga)
	local T = "Fabric"
	m:tubo("tronco", { { 0, -0.15, 0, 1, 0.7 }, { 0, 0.4, 0, 0.92, 0.64 }, { 0, 1.05, 0, 1.2, 0.74 }, { 0, 1.5, 0.02, 1.3, 0.66 } }, roupa, T, 2)
	m:bola("tronco", V(0, 1.6, 0.03), V(1.5, 0.42, 0.56), roupa, T)
	m:bola("quadril", V(0, 0, 0.02), V(1.06, 0.7, 0.74), roupa, T)
	for _, l in { "E", "D" } do
		m:bola("braco" .. l, V(0, -0.04, 0), V(0.46, 0.5, 0.48), roupa, T)
		m:tubo("braco" .. l, { { 0, 0, 0, 0.42, 0.44 }, { 0, -1.15, 0, 0.32, 0.34 } }, roupa, T, 3)
		m:tubo("mao" .. l, { { 0, 0.05, 0, 0.32, 0.33 }, { 0, -0.95, 0, 0.21, 0.24 } }, manga and roupa or pele, manga and T or "SmoothPlastic", 3)
		if not manga then
			m:bola("mao" .. l, V(0, 0.02, 0), V(0.42, 0.24, 0.44), sombra, T)
		end
		mao(m, l, -1.12, 0.9, 0.32, pele)
		m:tubo("perna" .. l, { { 0, 0.05, 0, 0.6, 0.66 }, { 0, -1.6, 0, 0.42, 0.46 } }, roupa, T, 4)
		m:tubo("canela" .. l, { { 0, 0.05, 0, 0.42, 0.46 }, { 0, -0.5, 0.05, 0.42, 0.46 }, { 0, -1.4, 0, 0.32, 0.34 } }, roupa, T, 2)
		pe(m, l, -1.55, C(26, 24, 26), "Leather")
	end
end

local tipos = {}

-- Estátua de mármore antiga: rosto oco chorando preto, rachaduras e um manto
function tipos.estatua()
	local m = molde(esqueleto({ ombro = 0.92, tronco = 2.05 }))
	local P, P2, M = C(188, 184, 172), C(150, 146, 134), "Marble"
	m:tubo("tronco", { { 0, -0.1, 0, 0.98, 0.7 }, { 0, 0.45, 0, 0.92, 0.62 }, { 0, 1.1, 0, 1.32, 0.76 }, { 0, 1.55, 0.03, 1.42, 0.7 } }, P, M, 2)
	m:bola("tronco", V(0, 1.7, 0.05), V(1.7, 0.46, 0.58), P, M)
	for _, s in { -1, 1 } do
		m:bola("tronco", V(0.32 * s, 1.32, -0.25), V(0.66, 0.46, 0.38), P, M)
		for i = 0, 2 do
			m:bola("tronco", V(0.15 * s, 0.86 - i * 0.27, -0.27 + i * 0.01), V(0.27, 0.24, 0.2), P, M)
		end
	end
	m:bola("quadril", V(0, 0, 0.02), V(1.1, 0.74, 0.8), P, M)
	for _, l in { "E", "D" } do
		m:bola("braco" .. l, V(0, -0.05, 0), V(0.62, 0.62, 0.6), P, M)
		m:tubo("braco" .. l, { { 0, 0, 0, 0.46, 0.48 }, { 0, -0.5, -0.02, 0.46, 0.5 }, { 0, -1.15, 0, 0.3, 0.32 } }, P, M, 2)
		m:tubo("mao" .. l, { { 0, 0.05, 0, 0.32, 0.34 }, { 0, -0.35, 0, 0.36, 0.36 }, { 0, -1.05, 0, 0.2, 0.24 } }, P, M, 2)
		mao(m, l, -1.24, 1.1, 0.46, P, M)
		m:tubo("perna" .. l, { { 0, 0.05, 0, 0.64, 0.7 }, { 0, -1.6, 0, 0.42, 0.46 } }, P, M, 4)
		m:tubo("canela" .. l, { { 0, 0.05, -0.03, 0.42, 0.46 }, { 0, -0.5, 0.08, 0.44, 0.5 }, { 0, -1.45, 0, 0.25, 0.28 } }, P, M, 2)
		pe(m, l, -1.55, P, M)
	end
	-- manto: dobras caindo do ombro e em volta da cintura
	for i = 0, 6 do
		local t = i / 6
		m:bola("tronco", V(-0.75 + t * 1.3, 1.75 - t * 1.75, -0.36 - math.sin(t * 3.1) * 0.12), V(0.34, 0.62, 0.22), i % 2 == 0 and P2 or P, M, ang(0, 0, 0.75))
	end
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		m:bola("quadril", V(math.cos(a) * 0.5, -0.35 - (i % 3) * 0.08, math.sin(a) * 0.38), V(0.3, 1.3 + (i % 2) * 0.24, 0.26), i % 2 == 0 and P2 or P, M)
	end
	cabeca(m, P, M)
	-- cachos do cabelo
	for i = 0, 27 do
		local a = i * 2.4
		local h = 1 - i / 27
		local r = math.sqrt(math.max(0, 1 - h * h))
		local x, z = math.cos(a) * r, math.sin(a) * r
		if z > -0.5 or h > 0.55 then
			m:bola("cabeca", V(x * 0.42, 0.74 + h * 0.42, 0.08 + z * 0.5), V(0.26, 0.22, 0.26), P2, M)
		end
	end
	-- olhos ocos, lágrimas pretas e boca aberta num grito
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.18 * s, 0.6, -0.42), V(0.25, 0.2, 0.18), PRETO, "Slate")
		m:bola("cabeca", V(0.18 * s, 0.6, -0.5), V(0.045, 0.045, 0.04), C(255, 250, 235), "Neon")
		m:bola("cabeca", V(0.2 * s, 0.38, -0.44), V(0.05, 0.42, 0.06), PRETO, "Slate", ang(0.12, 0, 0.04 * s))
		m:bola("cabeca", V(0.13 * s, 0.4, -0.45), V(0.035, 0.26, 0.05), PRETO, "Slate")
	end
	m:bola("cabeca", V(0, 0.2, -0.38), V(0.25, 0.32, 0.2), PRETO, "Slate")
	-- rachaduras
	for _, r in { { "tronco", -0.3, 1.2, -0.44, 0.9, 0.5 }, { "tronco", -0.12, 0.85, -0.38, 0.5, -0.4 }, { "cabeca", 0.27, 0.82, -0.36, 0.42, 0.5 }, { "cabeca", 0.17, 0.98, -0.32, 0.3, -0.5 } } do
		m:bola(r[1], V(r[2], r[3], r[4]), V(0.035, r[5], 0.06), PRETO, "Slate", ang(0, 0, r[6]))
	end
	return m
end

-- Velha bibliotecária altíssima: pele murcha, venda, boca costurada, vestido rasgado
function tipos.dona()
	local PELE, PELE2 = C(176, 168, 152), C(140, 130, 118)
	local VEST, VEST2, CAB = C(30, 24, 36), C(20, 16, 25), C(118, 116, 118)
	local m = molde({
		quadril = { nil, V(0, 4.2, 0) },
		tronco = { "quadril", V(0, 0, 0) },
		cabeca = { "tronco", V(0, 3.05, -0.32) },
		bracoE = { "tronco", V(-0.72, 2.3, 0) },
		bracoD = { "tronco", V(0.72, 2.3, 0) },
		maoE = { "bracoE", V(0, -1.75, 0) },
		maoD = { "bracoD", V(0, -1.75, 0) },
	})
	m:tubo("tronco", { { 0, -0.2, 0, 0.92, 0.66 }, { 0, 0.7, 0, 0.7, 0.52 }, { 0, 1.5, 0, 1, 0.66 }, { 0, 2.2, 0.08, 1.16, 0.62 } }, VEST, "Fabric", 3)
	m:bola("tronco", V(0, 2.36, 0.08), V(1.5, 0.44, 0.58), VEST, "Fabric")
	-- corcunda e gola de renda
	m:bola("tronco", V(0, 2.3, 0.32), V(0.95, 0.9, 0.6), VEST, "Fabric")
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		m:bola("tronco", V(math.cos(a) * 0.32, 2.56, -0.02 + math.sin(a) * 0.28), V(0.24, 0.18, 0.24), C(150, 142, 128), "Fabric")
	end
	-- saia: tiras longas de pano rasgado, abrindo até o chão
	m:tubo("quadril", { { 0, 0, 0, 0.98, 0.72 }, { 0, -1.8, 0, 1.4, 1.2 }, { 0, -3.7, 0, 1.9, 1.7 } }, VEST2, "Fabric", 3)
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local x, z = math.cos(a), math.sin(a)
		local fim = -3.75 - (i * 7 % 5) * 0.1
		m:tubo("quadril", { { x * 0.4, 0, z * 0.28, 0.24, 0.2 }, { x * 0.66, -1.8, z * 0.55, 0.32, 0.28 }, { x * (1 + i % 3 * 0.08), fim, z * (0.92 + i % 2 * 0.1), 0.18, 0.18 } }, i % 2 == 0 and VEST or VEST2, "Fabric", 2)
	end
	-- pescoço fino com tendões
	m:tubo("tronco", { { 0, 2.35, 0.05, 0.36, 0.36 }, { 0, 3.2, -0.3, 0.27, 0.29 } }, PELE, nil, 3)
	for _, s in { -1, 1 } do
		m:tubo("tronco", { { 0.13 * s, 2.45, -0.08, 0.07, 0.07 }, { 0.11 * s, 3.15, -0.4, 0.07, 0.07 } }, PELE2, nil, 2)
	end
	for _, l in { "E", "D" } do
		m:bola("braco" .. l, V(0, -0.02, 0), V(0.42, 0.48, 0.44), VEST, "Fabric")
		m:tubo("braco" .. l, { { 0, 0, 0, 0.36, 0.38 }, { 0, -1.75, 0, 0.23, 0.25 } }, VEST, "Fabric", 4)
		m:tubo("mao" .. l, { { 0, 0.06, 0, 0.22, 0.24 }, { 0, -1.35, 0, 0.12, 0.15 } }, PELE, nil, 4)
		mao(m, l, -1.5, 0.85, 0.8, PELE)
		for i = 0, 3 do
			m:bola("mao" .. l, V(l == "E" and 0.11 or -0.11, -2.42, (i - 1.5) * 0.1), V(0.05, 0.22, 0.05), C(40, 34, 32))
		end
	end
	cabeca(m, PELE, nil, 0.86)
	-- faces encovadas e rugas
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.21 * s, 0.3, -0.33), V(0.1, 0.26, 0.16), PELE2, nil, ang(0, 0, 0.25 * s))
		m:bola("cabeca", V(0.12 * s, 0.33, -0.44), V(0.03, 0.22, 0.05), PELE2, nil, ang(0, 0, 0.35 * s))
	end
	-- venda manchada nos olhos
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		m:bola("cabeca", V(math.cos(a) * 0.35, 0.62 + (i % 2) * 0.03, 0.02 + math.sin(a) * 0.46), V(0.2, 0.24, 0.2), i % 3 == 0 and C(104, 92, 78) or C(142, 130, 110), "Fabric")
	end
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.16 * s, 0.6, -0.5), V(0.17, 0.15, 0.06), C(34, 22, 22), "Fabric")
		m:bola("cabeca", V(0.17 * s, 0.4, -0.45), V(0.035, 0.34, 0.05), C(34, 22, 22))
	end
	-- boca costurada
	m:bola("cabeca", V(0, 0.2, -0.43), V(0.34, 0.045, 0.06), PRETO)
	for i = -2, 2 do
		m:bola("cabeca", V(i * 0.065, 0.2, -0.445), V(0.02, 0.16, 0.05), PRETO, nil, ang(0, 0, i % 2 == 0 and 0.3 or -0.3))
	end
	-- coque e fios soltos
	m:bola("cabeca", V(0, 0.84, 0.12), V(0.8, 0.72, 0.92), CAB, "Fabric")
	m:bola("cabeca", V(0, 1.24, 0.3), V(0.48, 0.42, 0.48), CAB, "Fabric")
	m:tubo("cabeca", { { -0.4, 1.4, 0.34, 0.04, 0.04 }, { 0.42, 1.12, 0.26, 0.04, 0.04 } }, C(120, 84, 40), "Wood", 3)
	for i = 0, 11 do
		local a = -0.35 + i / 11 * (math.pi + 0.7)
		local x, z = math.cos(a) * 0.38, 0.12 + math.sin(a) * 0.4
		m:tubo("cabeca", { { x, 0.85, z, 0.07, 0.07 }, { x * 1.15, 0.2, z * 1.1, 0.06, 0.06 }, { x * 1.1, -0.35 - (i * 5 % 4) * 0.13, z, 0.03, 0.03 } }, CAB, "Fabric", 2)
	end
	return m
end

-- Prisioneiro quase normal: olhos arregalados demais e sorriso largo demais
function tipos.imitador(pele)
	local P = pele or C(204, 160, 126)
	local m = molde(esqueleto())
	gente(m, LARANJA, LARANJA2, P)
	-- gola, zíper e número do uniforme
	m:bola("tronco", V(0, 1.72, -0.02), V(0.72, 0.2, 0.6), LARANJA2, "Fabric")
	m:tubo("tronco", { { 0, 1.55, -0.32, 0.04, 0.05 }, { 0, 0.05, -0.35, 0.04, 0.05 } }, C(90, 90, 92), "Metal", 4)
	m:bola("tronco", V(0.32, 1.32, -0.33), V(0.42, 0.2, 0.08), BRANCO, "Fabric")
	cabeca(m, P)
	m:bola("cabeca", V(0, 0.88, 0.12), V(0.84, 0.62, 0.94), C(40, 30, 26), "Fabric")
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.17 * s, 0.6, -0.42), V(0.24, 0.22, 0.17), C(240, 238, 230))
		m:bola("cabeca", V(0.17 * s, 0.6, -0.5), V(0.07, 0.07, 0.04), PRETO)
		m:bola("cabeca", V(0.18 * s, 0.77, -0.45), V(0.22, 0.04, 0.08), C(40, 30, 26), nil, ang(0, 0, 0.2 * s))
	end
	-- o sorriso vai de orelha a orelha
	for i = -5, 5 do
		local x = i * 0.052
		local y, z = 0.2 + x * x * 1.7, -0.45 + x * x * 1.5
		m:bola("cabeca", V(x, y, z), V(0.09, 0.15, 0.08), C(70, 12, 16))
		m:bola("cabeca", V(x, y + 0.025, z - 0.025), V(0.046, 0.08, 0.05), C(238, 230, 206))
	end
	return m
end

-- O Estagiário, agora de barista
function tipos.estagiario()
	local P, CAB = C(226, 178, 140), C(112, 58, 26)
	local m = molde(esqueleto())
	gente(m, C(232, 228, 216), C(210, 204, 190), P)
	-- avental verde com crachá
	m:tubo("tronco", { { 0, 1.35, -0.29, 0.66, 0.2 }, { 0, 0.3, -0.28, 0.86, 0.22 }, { 0, -0.75, -0.3, 0.94, 0.24 } }, C(34, 74, 54), "Fabric", 3)
	m:bola("tronco", V(0.26, 1.16, -0.42), V(0.24, 0.3, 0.05), C(240, 240, 235))
	cabeca(m, P)
	for i = 0, 17 do
		local a = i * 2.4
		local r = math.sqrt(i / 17)
		m:bola("cabeca", V(math.cos(a) * r * 0.36, 1.16 - r * r * 0.34, 0.1 + math.sin(a) * r * 0.42), V(0.32, 0.3, 0.32), CAB, "Fabric")
	end
	for _, s in { -1, 1 } do
		m:bola("cabeca", V(0.17 * s, 0.6, -0.43), V(0.18, 0.15, 0.13), C(245, 245, 240))
		m:bola("cabeca", V(0.17 * s, 0.6, -0.49), V(0.07, 0.08, 0.04), C(50, 34, 24))
		m:bola("cabeca", V(0.17 * s, 0.49, -0.46), V(0.17, 0.05, 0.06), C(170, 120, 110)) -- olheiras
		-- óculos redondos
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			m:bola("cabeca", V(0.18 * s + math.cos(a) * 0.14, 0.6 + math.sin(a) * 0.13, -0.54), V(0.07, 0.07, 0.04), C(30, 28, 30))
		end
	end
	m:bola("cabeca", V(0.02, 0.21, -0.42), V(0.24, 0.05, 0.07), C(150, 70, 64), nil, ang(0, 0, 0.12))
	-- caneca de café
	m:tubo("maoD", { { 0, -1.1, -0.34, 0.36, 0.36 }, { 0, -1.42, -0.34, 0.34, 0.34 } }, C(240, 236, 226), nil, 3)
	return m
end

-- Cria o boneco pronto para posar.
function Bonecos.criar(tipo, pele)
	local m = tipos[tipo](pele)
	local ossos = m.ossos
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
	for _, d in m.pecas do
		local p = Instance.new("Part")
		p.Name = d.osso
		p.Size = V(math.max(d.tam.X, 0.05), math.max(d.tam.Y, 0.05), math.max(d.tam.Z, 0.05))
		p.Color = d.cor
		p.Material = Enum.Material[d.material]
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = d.tam.Magnitude > 0.7 -- detalhe pequeno não precisa de sombra
		local malha = Instance.new("SpecialMesh")
		malha.MeshType = Enum.MeshType.Sphere
		malha.Parent = p
		p.Parent = modelo
		table.insert(rig.pecas, p)
		table.insert(rig.offsets, d.cf)
		table.insert(rig.donos, d.osso)
	end
	return rig
end

-- Põe o boneco em "raiz" (os pés) com os giros de cada osso. Devolve onde ficou o rosto.
function Bonecos.posar(rig, raiz, giros)
	local mundo = {}
	for _, nome in rig.ordem do
		local osso = rig.ossos[nome]
		local base = osso[1] and mundo[osso[1]] or raiz
		mundo[nome] = base * cf(osso[2]) * (giros[nome] or cf())
	end
	local lugares = table.create(#rig.pecas)
	for i in rig.pecas do
		lugares[i] = mundo[rig.donos[i]] * rig.offsets[i]
	end
	if rig.modelo:IsDescendantOf(workspace) then
		workspace:BulkMoveTo(rig.pecas, lugares, Enum.BulkMoveMode.FireCFrameChanged)
	else
		for i, p in rig.pecas do
			p.CFrame = lugares[i]
		end
	end
	return mundo.cabeca * V(0, 0.45, 0)
end

local rad = math.rad
local function g(x, y, z)
	return ang(rad(x), rad(y or 0), rad(z or 0))
end

-- As poses do Estátua. A primeira é a de perseguição.
Bonecos.poses = {
	{ bracoE = g(95, 0, -8), bracoD = g(80, 0, 8), cabeca = g(-10, 0, 14), pernaE = g(35), canelaE = g(-20), pernaD = g(-15), canelaD = g(-30), tronco = g(-10) },
	{ bracoE = g(20, 0, -150), maoE = g(0, 0, -20), bracoD = g(60, 0, 40), maoD = g(100, 0, 0), cabeca = g(-25, 40, 0) }, -- raio
	{ bracoE = g(0, 0, -90), maoE = g(0, 0, -95), bracoD = g(0, 0, 90), maoD = g(0, 0, 95), cabeca = g(0, 30, 0) }, -- musculoso
	{ bracoE = g(0, 0, -45), maoE = g(0, 0, 95), bracoD = g(0, 0, 160), cabeca = g(0, 0, 20), quadril = g(0, 20, 6) }, -- modelo
	{ bracoD = g(60, 0, -20), maoD = g(110, 0, 0), bracoE = g(30, 0, 30), tronco = g(-22), cabeca = g(-15) }, -- pensador
	{ bracoE = g(150, 0, -30), bracoD = g(150, 0, 30), pernaD = g(0, 0, 60), canelaD = g(-70, 0, 0), cabeca = g(20) }, -- bailarina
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
			bracoD = g(22, 0, 14),
			maoD = g(150, 0, -16),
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
				canelaE = g(-30 + p * 0.6),
				canelaD = g(-30 - p * 0.6),
				tronco = g(-15),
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
			pernaE = g(math.max(0, s(b)) * 45),
			pernaD = g(math.max(0, -s(b)) * 45),
			canelaE = g(math.max(0, s(b)) * -60),
			canelaD = g(math.max(0, -s(b)) * -60),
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
