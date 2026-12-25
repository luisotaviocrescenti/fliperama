# Setor 30 (Roblox)

Terror com humor, de 1 a 4 jogadores. Dois modos: **Sobreviver** (30 dias em 6 capítulos, o primeiro está pronto) e **Arquivo Proibido** (uma porta por criatura). Universo próprio.

## Gerar o arquivo do jogo

Precisa do [Rojo](https://rojo.space) (`cargo install rojo`) e do Node.

```
cd ferramentas && npm install
npm run mapa      # desenha o mapa em mapa/Mapa.model.json
npm run teste     # confere as regras e põe um robô para jogar os 5 dias
cd .. && rojo build -o Setor30.rbxl
```

## Onde mexer

- `src/compartilhado/Config.luau`: dias, capítulos, velocidades, preços, chances.
- `src/compartilhado/Criaturas.luau`: plaquinhas e nomes dos níveis de perigo.
- `src/compartilhado/Mapas.luau`: mapas desenhados com letras.
- `src/compartilhado/Falas.luau`: frases do Estagiário, recados e sustos.
- `src/compartilhado/Sons.luau`: sons.
- `src/compartilhado/Bonecos.luau`: modelos e animações dos monstros.

O teste usa um Roblox de mentira (`ferramentas/roblox.luau`). Ele confere regras e nomes de propriedades, mas não substitui jogar no Studio.
O placar e o progresso só ficam salvos com o jogo publicado.
