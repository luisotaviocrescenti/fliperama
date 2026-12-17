# Joguinhos

O Fliperama é a porta de entrada. Ele abre como um gabinete de fliperama visto de frente, com o letreiro em cima, a tela no meio e o painel com alavanca e botões embaixo. O menu aparece na tela do gabinete: a pessoa escolhe o jogo com as setas, a alavanca ou um clique e aperta Start. O jogo roda dentro da mesma tela, com as instruções impressas no painel, e o botão Sair volta para a escolha.

Os jogos de hoje:

- **Cobrinha.** Uma cobra-do-milho num jardim, com cinco modos (Clássico, Contra o relógio, Pedregulho, Turbo e Zen), velocidade de 1 a 9 e ciclo de dia e noite.
- **Pega-pega.** Num galpão, você tem um minuto para montar o esconderijo levantando caixas e rampas e mais um minuto para fugir do pegador, que só consegue empurrar.
- **Abismo.** Tiro em primeira pessoa numa estação de pesquisa escura, iluminada pela lanterna presa na arma. Os bichos são modelos 3D montados e animados por código, com sombra no chão e sangue que mancha o piso. No fim, atrás da porta azul, fica o ninho da Rainha: a porta se tranca, ela cospe leques de ácido, solta filhotes da barriga e avança de carga, e o painel de saída só destrava quando ela cai. Nome, mapa, desenhos e sons são originais. O quarto passa pelo Bairro Turbo: trânsito rodando, andar e dirigir, as quatro missões, a guarda chegando e desistindo, pegar arma, derrubar gangue, desmaiar e o procurado com 5 estrelas e 5 viaturas.
- **Bairro Turbo.** Uma cidade em 3D, com 10 × 10 quarteirões, para explorar a pé ou de carro com a câmera atrás de você. Tem trânsito, gente na calçada, missões (entregas da pizzaria, táxi, corrida e gatinhos fujões), quinze joias escondidas, armas no chão para pegar, duas gangues com território (a Gangue do Raio e a Gangue Sombra) e um nível de procurado de 1 a 5 estrelas: quanto mais estrelas, mais viaturas da guarda vêm atrás. Quem leva tiro cai e some numa nuvem, sem sangue. ▲ anda e acelera, ▼ volta e dá ré, ◀ ▶ viram. O 3D é desenhado com WebGL, sem biblioteca de fora. Nome, cidade, personagens e desenhos são originais.
- **Torre Bamba.** Um bloco vai e volta em cima da torre e um toque solta. O que sobra para fora é cortado e cai. Acertar em cheio dá "Perfeito!" com som subindo de tom, e a partir do terceiro seguido o bloco ganha tamanho de volta. O céu muda de cor conforme a torre sobe, até virar noite estrelada.
- **Pulo do Sapo.** Um toque pula para a próxima fileira de vitórias-régias, que andam com a correnteza. A folha em que o sapo está afunda se ele demorar, e a correnteza leva quem chega na margem. Moedas nas folhas liberam o sapo rosa (30) e o dourado (100), escolhidos no menu.
- **Bolinha Gulosa.** Segure e arraste (ou use as setas) para guiar a bolinha: as menores fogem e viram comida, as maiores, de sobrancelha brava, vêm atrás de você. A câmera abre conforme você cresce. No menu do jogo dá para escolher a dificuldade (Fácil, Normal ou Difícil, com as setas ou um toque), e cada uma tem o seu recorde. No Fácil e no Normal, as bravas são menos e mais lentas e você tem alguns segundos de proteção no começo.

- **Jardim Maluco.** Bichinhos tristes (joaninha, abelha, caracol, borboleta e o besouro rabugento) passam pela trilha. Toque na grama e plante margaridas (soltam pólen), girassóis (soltam uma onda de alegria) e lavandas (perfume que deixa os bichinhos devagar). Cada bichinho que fica feliz vira moeda; o que chega triste na toca tira um coração.
- **Fábrica de Doces.** Caixas passam na esteira e as máquinas do lado fazem as quatro etapas: pintura, recheio, embrulho (só depois das duas primeiras) e laço (só depois do embrulho). Doce completo vale mais e, seguido, vira combo. Caixa que sai vazia tira uma estrela da paciência do chefe.
- **Caçador de Vagalumes.** À noite, vagalumes voam pelo riacho. Potes puxam um vagalume de cada vez, redes pegam vários de uma vez e lanternas deixam todos mais lentos. Os azuis, rosas, dourados e o arco-íris valem muito mais. Cada um que foge apaga uma estrela, e sem estrelas amanhece.

Os seis últimos são jogos em pé, desenhados num canvas só (menu, placar, loja e fim de jogo ficam dentro do desenho), e no menu ficam jogando sozinhos até alguém tocar. Os três de montar (Jardim, Fábrica e Vagalumes) usam o mesmo jeito de jogar: toque num quadrado livre e escolha o cartão embaixo (ou escolha o cartão e toque nos quadrados), toque numa torre para melhorar até o nível 3 ou vender, e o botão verde chama a próxima onda antes da hora (dá moedas de bônus). Durante a onda o mesmo botão acelera o jogo. No teclado, as setas andam pela grade, Espaço toca no quadrado, 1 a 4 escolhem o cartão e Enter chama a onda. As ondas não acabam: cada uma vem com mais bichos, caixas ou vagalumes, e mais difíceis.

Os recordes e as configurações ficam salvos no navegador de quem joga.

## Como abrir

Abra o `index.html` no navegador. Não precisa instalar nada.

Com o GitHub Pages ligado (Settings > Pages, publicando a partir de um branch, pasta raiz), o jogo abre em https://luisotaviocrescenti.github.io/joguinhos/, no computador ou no celular.

## Como os arquivos se juntam

Cada jogo tem o seu arquivo: `cobrinha.html`, `pega-pega.html`, `abismo.html`, `bairro-turbo.html`, `torre-bamba.html`, `pulo-do-sapo.html`, `bolinha-gulosa.html`, `jardim-maluco.html`, `fabrica-de-doces.html` e `cacador-de-vagalumes.html`. O `hub.html` é o gabinete com o menu. O `build.js` junta tudo:

```
node build.js
```

Ele grava dois arquivos. O `fliperama.html` é o mesmo que foi publicado no claude.ai. O `index.html` é esse mesmo conteúdo com o cabeçalho de página completo, para abrir direto no navegador e no GitHub Pages.

O GitHub Pages serve o `index.html` como está no repositório. Depois de mexer num jogo, rode o build e faça commit dos arquivos gerados junto com a mudança.

Dentro do gabinete, o estilo de cada jogo vale só para a tela e fica sempre no tema escuro; o build faz essa troca sozinho.

No celular o gabinete se ajusta. Em pé, as bordas ficam finas e a alavanca some, porque cada jogo tem os seus controles de toque. Deitado, a tela ocupa a altura toda, com os botões na lateral, e os controles de toque e o painel de status do jogo vão para o lado da área do jogo. Em qualquer tamanho, os menus de cada jogo (início, pausa e fim) cobrem a tela inteira do gabinete, e não só a área do jogo, e os botões deles ficam sempre à vista.

Um jogo novo entra como mais um item na lista `GAMES` do `build.js` e mais um item na `GAME_LIST` do `hub.html`. O build confere o formato do arquivo do jogo e para com uma mensagem quando algo está fora do esperado.

## Testes

Os `harness*.js` testam a lógica dos jogos no Node, sem navegador. Rode de dentro da pasta do repositório:

```
node harness.js cobrinha.html
node harness3.js
node harness5.js
node harness6.js
node harness7.js
node harness8.js
```

O primeiro passa pelos cinco modos da Cobrinha e pelas configurações. O segundo testa esconderijos do Pega-pega contra o pegador. O terceiro confere no Abismo se os cartões e a saída são alcançáveis, as portas, o tiro, os monstros e a luta com a Rainha (porta trancada, ataques, saída liberada depois que ela cai). Ele desenha cada quadro também, então demora cerca de um minuto. O quarto passa pelo Bairro Turbo: trânsito rodando, andar e dirigir, as quatro missões, a guarda chegando e desistindo, pegar arma, derrubar gangue, desmaiar e o procurado com 5 estrelas e 5 viaturas. O `harness7.js` testa os três joguinhos de um toque: acerto em cheio e corte na Torre Bamba, folhas, moedas, afundar e splash no Pulo do Sapo, comer, ser engolido e a escolha de dificuldade na Bolinha Gulosa, e os recordes salvos de cada um. O `harness8.js` testa os três jogos de montar: menu jogando sozinho, montar, melhorar e vender, falta de moedas, ondas, acelerar, fim de jogo com recorde, as regras de cada um (etapas e combo da Fábrica, bichinho triste no Jardim, pote pegando vagalume) e uma partida inteira jogada por um robô simples até a onda 15.

O `harness2.js` foi escrito para a primeira versão do Pega-pega e não roda sozinho com a atual. Ele continua aqui porque o `harness3.js` usa a preparação dele.

## De onde veio

Os jogos foram feitos em 12/10/2026 num chat do Claude Code aberto por engano no projeto DevMaster. Os arquivos estavam só na pasta temporária daquele chat e foram reconstruídos aqui a partir do histórico de edições. O build gera o mesmo Fliperama que estava publicado no claude.ai, byte a byte.
