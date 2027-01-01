# Ronin — Vale das Cinzas (Godot 4)

Port do jogo novo pro Godot, patrão: ronin de branco e samurai de vermelho
jogáveis, vila do Vale das Cinzas, e os vilões Bandido, Samurai Corrompido,
Yōkai e o chefe **General Kage**. Os modelos são os teus, já rigados com as
animações (idle, andar, correr, ataque rápido, giro 360, esquiva, defesa,
dano e morte) e crossfade suave entre elas.

> Os arquivos novos que tu mandou por último (os dois `tridify-dd67a2`, o
> `tridify-9c44f4` e o projeto Prisma) são **idênticos** aos que já estavam
> no jogo — conferi pelo hash. Ou seja: já tá tudo na versão mais recente,
> com os clipes Walking/Running/Panic Run/Stumble do teu Prisma.

## Como abrir

**No editor web (o link que tu mandou):**
1. Baixa o ZIP do projeto e extrai numa pasta.
2. Abre https://editor.godotengine.org/releases/latest/ no Chrome.
3. Importa a pasta do projeto (o arquivo `project.godot`).
4. Aperta **F5** (ou o botão ▶) pra rodar. Gira o celular de lado.

**No PC:** baixa o Godot 4.3+ grátis em godotengine.org, abre o editor,
"Importar" → escolhe o `project.godot` dessa pasta → F5.

Na primeira abertura o Godot importa os modelos `.glb` (demora um pouco,
é normal). Não tem APK aqui — pra gerar APK precisa exportar pelo editor
com os templates do Android instalados.

## Controles

- **Celular:** joystick na esquerda (empurrar pouco anda, até o fim corre),
  botões ATACAR / GIRO / ESQUIVA / DEFESA (segurar) / PULAR / MIRA na
  direita, arrastar no lado direito da tela gira a câmera.
- **Teclado:** WASD/setas, **J** atacar (apertar de novo no meio do golpe
  encadeia o combo de 4 cortes), **K** giro duplo, **L** esquiva,
  **H** defesa (segurar; no instante certo vira parry), **Espaço** pular,
  **Q** mira (lock-on), botão direito do mouse arrastando gira a câmera.
- **F** ou botão **EFEITOS**: liga/desliga os efeitos reativos.

## Multiplayer

Menu → **CRIAR SALA** num aparelho e **ENTRAR NA SALA** com o IP do amigo
no outro, os dois na **mesma rede Wi-Fi**. Um pode ir de ronin e o outro
de samurai; os vilões são simulados pelo host pra não dessincronizar.

Sendo sincero: isso usa ENet (UDP), que funciona no PC/Android na mesma
rede. **No editor web/navegador o multiplayer NÃO funciona assim** — na web
precisaria WebRTC + servidor de sinalização, que não tá incluído. No
navegador, joga o modo solo. Também não foi testado com dois aparelhos de
verdade ainda — só a estrutura e o solo foram validados aqui.

## Terreno (referência do vídeo do Terrain3D)

O terreno já vem pronto **sem plugin**: malha heightmap gerada no código
(`codigo-fonte/scripts/main.gd`, função `_terrain_height`) com montanhas ao redor da
vila, caminho de terra, mistura de materiais por cor de vértice (grama →
terra no caminho → pedra na encosta → cinza no topo), colisão e ~70
árvores seguindo a altura do chão.

Quer esculpir igual ao vídeo, com o plugin **Terrain3D** de verdade?
1. No editor **de PC** (plugin GDExtension não roda no editor web):
   AssetLib → procura "Terrain3D" → baixar e instalar, ou pega em
   github.com/TokisanGames/Terrain3D (grátis).
2. Projeto → Configurações do Projeto → Plugins → ativa o Terrain3D.
3. Na cena `main`, apaga o nó **Terreno** gerado (ou comenta
   `_build_terrain()` no `main.gd`) e adiciona um nó Terrain3D.
4. Importa `terreno/heightmap.png` (já é o mesmo relevo do jogo, 0–20 m)
   como mapa de altura inicial e esculpe/pinta com as ferramentas dele.
5. Vegetação: o Terrain3D tem instanciador próprio pra espalhar árvores.

Não incluí o plugin no ZIP porque ele é binário por plataforma e não deu
pra testar aqui no ambiente headless/web — não vou prometer o que não testei.

## Superfícies reativas (referência do vídeo do @artjoshii)

O addon do vídeo é do itch.io e pode ser pago — **não comprei nada**.
Fiz o equivalente grátis com shaders próprios (`shaders/`):

1. **Cinzas nos pés** — partículas de poeira/cinza levantando ao andar e
   correr (Vale das Cinzas, né).
2. **Névoa rasteira** — duas camadas de névoa com ruído que **abre ao
   redor do personagem** e fecha atrás dele (`nevoa_rasteira.gdshader`).
3. **Laguinho** — do lado esquerdo do caminho, com ondulação e anéis que
   saem do personagem quando ele entra na água, mais respingos
   (`agua_lago.gdshader`).

Se pesar no celular, aperta **EFEITOS** (ou F) que desliga. Diferença pro
addon do vídeo: lá neve/areia deformam o chão de verdade (pegada funda);
aqui é efeito visual por shader/partícula, mais leve pro Moto G60s.

## Estrutura

- `scenes/menu.tscn` — menu (personagem, solo, criar/entrar na sala)
- `scenes/main.tscn` — o jogo (vila, terreno, HUD, rede)
- `scripts/` — `main.gd`, `player.gd`, `enemy.gd`, `menu.gd`,
  `joystick.gd`, `game_state.gd`
- `personagens/jogadores/` — ronin branco, samurai vermelho
- `personagens/viloes/` — bandido, samurai corrompido, yōkai, general kage
- `cenario/modelos/` — casa, torii, lanterna, árvore
- `shaders/` — névoa rasteira e água do lago
- `terreno/heightmap.png` — relevo pra importar no Terrain3D

## O que foi testado / o que falta

Testado aqui com Godot 4.3 headless: importação dos modelos, menu e cena
principal rodando sem erro de script/shader, e render de verdade da vila
(`preview_godot.png`). **Não testado:** desempenho no teu Moto G60s,
multiplayer com dois aparelhos, exportação Android/web e o plugin
Terrain3D instalado. A manga do quimono continua sem dobrar como tecido —
é o limite do rig nesses modelos.

## Fundo parallax + clima Cozy Hill + mundo aberto (referências dos vídeos)

- **Parallax em 4 camadas** (vídeo do @bitsouls.studios): céu crepuscular
  com lua cheia e estrelas, montanhas distantes, colinas médias e
  silhuetas próximas (torii, pinheiros, cerejeiras e faixa de névoa),
  em cilindros ao redor do mapa com texturas geradas na pasta `fundo/`
  e shader próprio (`shaders/parallax_fundo.gdshader`). Cada camada
  segue a câmera numa fração diferente (100% / 88% / 72% / 50%), então
  ao andar e girar a câmera o fundo se move em velocidades diferentes.
  O botão **EFEITOS** (ou tecla F) desliga a camada mais próxima junto
  com os efeitos reativos.
- **Clima Cozy Hill** (vídeo do @vi_3dartist): luz do sol quente de fim
  de tarde combinando com as lanternas, colinas arredondadas ao redor da
  vila e árvores estilizadas vermelhas/cerejeiras já do projeto.
- **Mundo mais aberto estilo RPG** (gameplay do Kragorn que tu curtiu):
  além da vila, caminhos secundários levam ao **Santuário das Cinzas**
  (oeste, cura quem fica perto), ao **Bosque Vermelho** (leste), ao
  **Lago Sereno** e ao **Mirante da Vila** (sul); o nome da área aparece
  no topo da tela ao explorar. Pedras e tufos de grama são instanciados
  (MultiMesh, 1 draw call cada) e vagalumes/brasas flutuam na vila, pra
  não pesar no celular. Câmera terceira pessoa suavizada (interpolação
  de rotação) e limites do mundo ampliados — inclusive o chefe em
  z=-52 agora é alcançável (antes o limite prendia em -44).

Limites honestos: o parallax é mais visível andando/girando a câmera do
que parado no spawn (o terreno da vila cobre parte do horizonte), a lua
fica numa direção só do céu, e o desempenho no teu celular ainda
depende do teu teste.

## Método da série do Clécio Espindola (estudado em 2026-12-27)

O Barbosa mandou assistir a série inteira "CRIE SEU JOGO 3D na Godot 4.2"
do Clécio Espindola GameDev e incluir o método no nosso jogo, devagar,
cenário primeiro, rumo à Play Store. O caderno completo, episódio a
episódio com os valores dele, tá em `ESTUDO_SERIE_CLECIO.md` (25 vídeos
estudados; só o EP.12 extra de HUD animada é conteúdo de membros e não
deu pra assistir).

Aplicado nesta versão: raiz da cena `World`, tonemap Filmic, camadas de
física nomeadas (Player/World/Enemy/DeathZone/Pickup/DroppedItem),
**orbes de cinza coletáveis** com contador na HUD, **caixas quebráveis**
no ataque (pedaços com física + drop de orbe), **death zone** com
respawn sem dano, **knockback** ao tomar golpe, **tela de game over**
com botões, blends da série (locomoção 0.3, vilões 0.2) e correção do
limite que prendia o chefe. Validado com Godot 4.3 headless + render
real (`preview_godot.png`), sem erro de script. Desempenho no Moto G60s
e multiplayer com dois aparelhos continuam dependendo do teste do Barbosa.

## Cenário com profundidade (passo atual, EP.01–04 da série)

Devagar, cenário primeiro: a vila foi reorganizada em **camadas de
profundidade** no eixo Z (tudo em metros, spawn em z=6 olhando pra -Z):

- **Frente (z=8 até 0):** cercas de madeira dos dois lados do caminho
  (com aberturas), árvores grandes e lanternas emoldurando a câmera.
- **Meio (z=0 até -38):** casas desencontradas — nada de fileira reta —
  em duas fileiras de cada lado (a de trás, mais alta no terreno, vira
  silhueta atrás da da frente), árvores entre as casas e lanternas em
  pares se afastando conforme o caminho avança.
- **Fundo (z=-38 até -52):** torii cada vez maiores no caminho
  (entrada, meio e porta do chefe) puxando o olho até o General Kage,
  com névoa de distância sumindo o fundo no crepúsculo.
- **Caminho guiando o olho:** centro claro com borda escura + lajes de
  pedra alternadas do spawn até a arena do chefe.
- **Colisão em tudo que é sólido (EP.03):** casas, cercas, troncos de
  árvore, lanternas, pedras grandes e os pilares dos torii (o meio do
  torii fica livre pra passar). Antes árvore/lanterna/torii não barravam.
- **Luz/ambiente (EP.02):** sol baixo de fim de tarde com sombras
  longas, menos luz ambiente pra frente/meio/fundo se separarem, névoa
  de distância mais forte — tudo em GL Compatibility (celular), sem
  efeito só-Forward+. Câmera do spawn um pouco mais longe e aberta pra
  enquadrar as três camadas de uma vez.

Parallax, orbes, caixas quebráveis, vilões, multiplayer e controles
continuam funcionando igual. Validado com Godot 4.3 headless (import +
menu + cena principal sem erro de script) e render real novo em
`preview_godot.png` mostrando as camadas. Desempenho no Moto G60s
continua dependendo do teste do Barbosa — entraram mais objetos com
colisão (cercas, lajes, troncos), mas tudo é mesh simples.

## Atualizacao 2026-12-27 (noite): personagens coloridos + vila na montanha

- **Coloracao (sem deformar nenhum modelo, so cor):** samurai vermelho,
  samurai corrompido e General Kage ja tinham textura propria e nao foram
  tocados. O ronin estava lavado por um fator cinza no material — removido,
  o quimono branco dele aparece. Bandido e yokai foram pintados por regiao
  (cor de vertice): bandido de roupa azul, calca marrom, mascara de pano e
  pele nas maos; yokai azul-acinzentado com saia de pelo marrom e chifres
  de osso. Ver `preview_personagens_coloridos.png`.
- **A vila fica numa montanha:** plato elevado e plano no topo (casas,
  torii e viloes), encostas descendo pra um vale em neblina, anel de
  montanhas 3D cercando o mapa em todas as direcoes (alem do fundo
  parallax), e caminho de subida pelo sul chegando na vila. Cair da borda
  do plato = DeathZone devolve o jogador pro spawn. Ver
  `preview_vila_montanha.png` e `preview_caminho_subida.png`.
- Limites: montanhas low-poly suaves (sem penhasco recortado), bandido e
  yokai mantem a silhueta de quimono/hakama do modelo base (sem clava do
  yokai), desempenho no Moto G60s ainda depende do teste dele.

## Atualizacao 2026-12-27 (noite): ceu com lua e estrelas

- **Ceu de verdade no WorldEnvironment** (shader proprio
  `shaders/ceu_noite.gdshader`, sem textura): lua cheia grande e baixa
  sobre o fundo da vila, com halo e crateras suaves, visivel ja no
  spawn; campo de estrelas cintilantes em duas camadas; Via Lactea
  leve; estrela cadente a cada ~14 segundos; gradiente de horizonte
  quente (crepusculo/lanternas) subindo pro azul-noite.
- A camada antiga de ceu do parallax (textura `ceu_lua.png`) saiu pra
  nao ter lua duplicada: o parallax ficou com 3 camadas de silhueta
  (montanhas, colinas, silhuetas proximas) na frente do ceu novo.
- A luz direcional agora vem do lado da lua (frente-esquerda da vila),
  um pouco mais alta que o disco pra nao deixar a vila no escuro;
  ambiente azul-noite e nevoa quase nao apaga lua/estrelas.
- Prints: `preview_godot.png` (spawn, lua no fundo) e
  `preview_ceu_lua.png` (olhando pra lua, estrelas).
- Limites: a lua fica numa direcao fixa do ceu (nao acompanha o
  personagem), o shader e procedural simples pra nao pesar no celular
  e o desempenho no Moto G60s continua dependendo do teste dele.

## Atualizacao 2026-12-27 (noite): combate souls-like

Referencia: demo "Godot souls-like combat demo: Real-time mesh
slicing" (MoonG Dev). Adaptado pro celular, sem cortar malha de
verdade (os modelos do Barbosa ficam exatamente como ele mandou):

- **Lock-on (MIRA)**: botao touch MIRA, tecla Q/Tab ou botao do meio
  do mouse mira no vilao vivo mais perto (ate 24m): marcador amarelo
  sobre ele, anel no chao, camera acompanha e o personagem encara o
  alvo (strafe). Tocar de novo solta; solta sozinho se o vilao morrer
  ou ficar longe demais.
- **Parry**: apertar DEFESA no instante certo (janela de 0.22s, de
  frente pro vilao) anula o golpe, deixa o vilao desequilibrado por
  2.2s ("ABERTO!", sem atacar) e o proximo golpe nele doi 1.5x.
- **Estamina de verdade**: ataque 12, giro 25, esquiva 18, defender
  golpe consome estamina e, se zerar, a guarda quebra e o personagem
  fica desequilibrado. Segurando a defesa a estamina volta devagar;
  depois de gastar, ela espera 0.55s pra voltar.
- **Esquiva com i-frames**: 0.28s de invencibilidade no rolamento.
- **Rastro da lamina** no ataque/giro e **hitstop** breve no acerto
  (mais forte no parry e no golpe fatal).
- **Golpe fatal "baked slicing" leve**: linha de corte brilhante,
  explosao de cinzas/brasas e o corpo tombando de lado na animacao de
  morte. NAO e corte de malha em tempo real: nenhum modelo e cortado
  nem deformado; e o equivalente leve que o proprio autor do video
  usa como fallback pra aparelho fraco.
- Print: `preview_combate.png` (lock-on no Bandido, botao MIRA,
  estamina consumida). Teste automatico encenado confirmou lock-on,
  gasto de estamina, janela de parry e dano.
- Limites: parry/lock-on valem pro jogador local (no multiplayer o
  parceiro remoto nao tem parry sincronizado); desempenho no Moto
  G60s ainda depende do teste dele.


## Atualizacao 2026-12-27 (noite): pulo, combo de 4 golpes e telegrafia

Referencias: video "How to build AAA combat under 15 minutes in Godot"
(Fair Fight, sistema de Moves com prioridade) e o codigo GDScript que o
Barbosa fez com o Claude (arena de teste). Incorporado o que melhora o
combate, com os numeros ajustados pra escala dos nossos viloes; modelos
exatamente como ele mandou, nada deformado:

- **Moves com prioridade**: idle 1, correr 2, sprint 3, pulo 10, corte
  15, giro 16, esquiva 18, dano 20. Acao maior interrompe a menor
  (ataque corta a corrida; esquiva sai do meio do combo).
- **Pulo**: botao PULAR / Espaco, impulso maior correndo, controle no
  ar mantendo o embalo, queda mais pesada que a subida e aterrissagem
  detectada por RayCast antes do chao (altura 1.163, como no video),
  com ~0.2s de pouso devolvendo o controle. Sem animacao de pulo nos
  modelos: no ar usa a corrida em camera lenta.
- **Combo de 4 golpes** (tabela dele [duracao,dano,arco] ajustada):
  20/20/26/44 de dano, arcos alternando o lado da varredura, 4o corte
  dourado e mais pesado. Fila/buffer: apertar ATACAR durante o golpe
  encadeia o proximo apos 70% dele; janela de 0.6s pra continuar.
  Avanco pro alvo durante o ataque se estiver longe (lock-on).
- **Giro 360 duplo**: duas voltas com dois acertos, custo 35 de
  folego. **Esquiva**: custo 20, velocidade 11 por ~0.3s, i-frames.
- **Defesa/parry** (numeros dele): parry se defender nos primeiros
  0.25s — vilao atordoado 1.8s tomando +50% e folego volta a 100.
  Defesa normal: custo fixo 15 e dano cai pra ~3 (sem folego, quebra).
- **Telegrafia dos viloes**: 0.55s de "prepara" com espada erguida e
  "!" sobre a cabeca antes de cortar; sequencia de 1-2 golpes (chefe
  2-3, yokai 1 pesado), preparo mais curto entre golpes da sequencia.
- **Camera de lock-on lateral**: deslocada pro lado (1.2), mais alta e
  mais perto quando mirando, pra ver jogador e vilao juntos. Pitch da
  camera limitado a +-60 graus.
- **Faiscas** no acerto, no parry e ao tomar dano.
- Print: `preview_combo.png` (4o corte com lock-on, faiscas e botao
  PULAR). Teste automatico encenado confirmou: pulo subiu 1.54m e
  pousou no chao, combo encadeou 20+20+26+44 com buffer, vilao
  telegrafou antes de acertar (jogador 120 -> 110 so depois do aviso).
- Limites: pulo/combo/telegrafia valem pro jogador local e pro host;
  no multiplayer o parceiro remoto ve posicao/animacao (pulo aparece),
  mas parry e telegrafia nao sao sincronizados pro cliente. Desempenho
  no Moto G60s continua dependendo do teste dele.

## Atualizacao 2026-12-27 (noite): direcao de arte da referencia + lerp

Referencia do Barbosa (imagem Dola AI da vila) e TikTok do @noneclass
("Lerp: o segredo de um jogo gostoso"). Modelos dele intactos; so cor,
luz, HUD e suavizacao:

- **Paleta noturna quente**: chao azul-esverdeado escuro, caminho ocre,
  saturacao/contraste maiores, ambiente azul-noite e nevoa roxa.
- **Glow/bloom** (limiar alto): janelas e lanternas com emissivo forte
  vazam luz; halo aditivo barato em volta de cada lanterna do caminho
  (sem adicionar luz pontual nova alem das que ja existiam, reforcadas).
- **Arvores vermelhas e torii** com tingimento + fio de emissivo pra nao
  apagarem na noite; casas com parede quente e telhado azulado.
- **Lajes de pedra** maiores, azul-arroxeadas e mais marcadas no caminho.
- **Brasas/petalas vermelhas** derivando no vento + vagalumes reforcados
  (botao EFEITOS desliga junto).
- **Lua** reposicionada pra aparecer sobre o torii ja no spawn.
- **HUD ornamentada dourada/vermelha**: emblema de cerejeira nas barras
  (vida vermelha, estamina dourada, aro dourado), botoes circulares com
  aro dourado e icone desenhado (espada, espiral, esquiva, escudo, mira,
  pulo) — ATACAR/GIRO/ESQUIVA/DEFESA/MIRA/PULAR todos funcionais,
  DEFESA continua segurada pro parry. Joystick no mesmo idioma visual,
  contador de orbes em pilula dourada, nome da area maior no topo.
- **Lerp (jogo gostoso)**: arranque, freio e virada do personagem
  interpolados (taxas exponenciais independentes de FPS: arranque 8.5,
  freio 11, virada 10, rotacao do corpo 11); animacao acompanha a
  velocidade real pra o pe nao deslizar; camera ja seguia com lerp
  (rotacao, lock-on lateral e distancia); barras de vida/estamina/chefe
  deslizam em vez de pular. Ataque, esquiva, parry e knockback NAO
  passam pelo lerp: continuam instantaneos, combate sem moleza.
- Prints: `preview_arte_referencia.png` (spawn olhando torii/lua, HUD
  nova) e `preview_combo.png` atualizado. Teste encenado do lerp:
  velocidade 0 -> 3.8 em 0.15s -> 5.54 em 0.6s; freio 5.54 -> 1.28 em
  0.15s -> 0; barra de vida deslizou 100 -> 59.7 -> 33.3.
- Limites honestos: a referencia e imagem de IA (pintura com luz
  impossivel em tempo real); aqui e 3D no Moto G60s — sem reflexo
  molhado no chao, sem sombra de contato pintada, ornamentos da HUD sao
  desenhados em codigo (nao a arte detalhada da imagem) e o glow no
  renderer Compatibility e mais simples que um bloom de PC. Desempenho
  no aparelho continua dependendo do teste dele.

## Atualizacao 2026-12-27 (noite): reflexo de chao molhado + juice de combate

Pedido do Barbosa a partir da referencia Dola AI (vila noturna com
reflexo no chao) e do video de gameplay dela (combate rapido com
arcos vermelhos). Modelos dele intactos; so efeito por cima.

### Reflexo molhado (falso, barato)
- O renderer **Compatibility nao tem SSR** (reflexo de verdade na
  tela), entao o reflexo e pintado: manchas alongadas aditivas com
  fresnel (brilham mais olhando de raspao) e cintilacao sob cada
  lanterna do caminho, janelas das casas e pilares dos torii
  (`shaders/reflexo_molhado.gdshader`, 39 nos no total).
- **Pocas no caminho** com faixa de brilho da lua tremendo na agua
  (`shaders/poca_lua.gdshader`) e faixa de brilho molhado sobre o
  caminho inteiro (`shaders/brilho_molhado.gdshader`).
- Lajes e terreno com roughness baixa/especular: brilho de pedra
  molhada pegando luz de lanterna e lua.
- Botao **EFEITOS** desliga reflexos/pocas/faixa junto com o resto.
- Print: `preview_reflexo.png` (spawn olhando torii/lua).

### Juice de combate (estilo video)
- **Arcos de corte vermelhos grandes e emissivos** (valor HDR pra
  estourar no glow), nucleo branco-quente, corte diagonal alternado,
  expansao durante a varredura; 4o corte maior e mais quente.
- **Faiscas** maiores/mais rapidas no acerto, cor HDR.
- **Numeros de dano flutuantes** subindo do vilao (dourado e maior
  no 4o corte/giro/fatal/vilao aberto pelo parry).
- **Contador de combo** na HUD ("2o CORTE!", "4o CORTE!"...) com
  pop de escala, janela de 2,4s pra manter vivo.
- **Barra de vida do alvo travado** no topo (nome + barra vermelha
  deslizando); a barra do chefe tem prioridade quando aparece.
- **Shake de camera** leve no 4o corte e no golpe fatal.
- EFEITOS desliga arco/faisca/numero/shake (combo e barra ficam,
  sao HUD). Print: `preview_juice.png` (meio do combo, 4o corte).

Validacao: Godot 4.3 headless (import sem erro) + Xvfb/Mesa rodando
a cena principal: print do spawn com reflexo (39 nos de reflexo) e
teste encenado do combo passando (pulo 1,54m, combo 500->390,
contador em 4 no print, barra do alvo visivel em 80%). Limites
honestos: nao e reflexo real — nao reflete personagem/vilao/casas
de verdade, e mancha pintada que nao muda com a posicao exata da
camera alem do fresnel; arco e setor plano, nao rastro preso na
lamina; desempenho no Moto G60s so o teste dele confirma.


## v3 — feedback do teste no celular (2026-12-27)
- **Câmera corrigida e mais perto**: o pivô da câmera era filho do corpo, então girar com o analógico girava a câmera junto. Agora a câmera é desacoplada: analógico esquerdo só move o personagem; câmera segue atrás suave e só gira arrastando o lado direito da tela (pitch limitado a ±60°) ou no lock-on. Enquadramento perto: distância 4,2 m (era 6,4), altura 1,55 m, FOV 50 (era 57); lock-on 3,9 m, deslocamento lateral 0,9 m, altura 2,0 m.
- **Cutscene de saque (~2,1 s)** ao entrar (e ao tentar de novo após cair): barras de cinema, câmera perto girando devagar, espada sai da cintura pra mão com arco de luz e faíscas, depois libera o controle. Toque na tela pula. Cair no precipício não repete a cutscene.
- **Ataque com corpo inteiro**: tronco gira e inclina em cada corte (overlay de rotação, modelo sem deformação), passo à frente maior, katana visível empunhada na mão direita durante o jogo (acessório preso no osso da mão; bainha na cintura antes do saque). Arco vermelho, hitstop e faíscas mantidos.
- Limite honesto: não existe animação de saque nos modelos — a pose é feita com rotação do corpo + arco de luz. Uma animação de saque feita pelo Barbosa no Prisma encaixa no lugar.
- Teste encenado: `-- --test-v3` (cutscene saqueia e libera, câmera yaw fica 0 andando pra esquerda com corpo virando 1,57 rad, katana na mão no ataque). Prints: `preview_saque.png`, `preview_ataque_v3.png`.

## v4 — animação feita no Godot + orbes de vilão derrotado (2026-12-27)

Descoberta do Barbosa (TikTok @landnsword, "HOW I MAKE ANIMATIONS
with Godot"): dá pra animar dentro do Godot. Feito:

- **Biblioteca de animações `godot`** criada em código do mesmo jeito
  que no editor: `Animation` + trilhas de rotação por osso
  (`Rig/Skeleton3D:<osso>`) com keyframes sobre a pose base do idle
  dele, somada ao AnimationPlayer do modelo. As animações do Prisma
  (idle/walk/run/attack_fast/giro/esquiva/defesa/dano/morte) não
  foram tocadas; a malha não é deformada, só os ossos giram.
- **`godot/saque` (1,2 s)** na cutscene: mão direita cruza até a
  cintura, segura o cabo, puxa com o cotovelo e empunha em guarda;
  a lâmina troca da bainha pra mão no meio do puxão com arco de luz.
  Substitui a pose falsa da v3.
- **`godot/corte1` a `corte4`** no combo: quadril, tronco, ombros e
  braços giram juntos em cada golpe (horizontal, volta, diagonal e
  o 4º pesado armado alto com os dois braços), duração casada com
  cada golpe do combo. Giro continua na animação existente.
- **Espada presa ao esqueleto**: katana em `BoneAttachment3D` no
  osso `hand.R` (acompanha a mão em saque, combo, corrida e idle,
  cabo dentro do punho e lâmina pra frente na guarda) e bainha em
  `BoneAttachment3D` no osso `hips`, lado esquerdo da cintura com
  o cabo perto da barriga. Nada flutuando.
- **Orbes vêm de derrotar**: acabaram as orbes espalhadas no chão.
  Ao derrotar, as orbes saem do vilão voando em arco pro jogador e
  contam no HUD ao chegar — Bandido 2, Samurai Corrompido 4, Yōkai
  6, **General Kage 12**; caixa quebrada solta 1 voando. Total 42.
- Prints: `preview_saque_v4.png`, `preview_ataque_v4.png`,
  `preview_orbes_v4.png`, `preview_mao_v4.png` (close da mão).
- Testes: `-- --test-v4` (saque rodando na cutscene, 0 orbes no
  chão, bandido derrotado soltou 2 que voaram e contaram 2/42,
  combo inteiro nas animações godot/corte1-4, dano 500→390),
  `-- --shot-mao` (katana_osso=hand.R, bainha_osso=hips),
  `-- --shot-combo` de regressão e menu headless sem erro.
- Limites honestos: o rig não tem osso de dedos nem de clavícula,
  então a pegada é a mão inteira (dedo não fecha no cabo); a katana
  continua acessório simples de caixas, não a espada detalhada do
  modelo; keyframes foram ajustados por pose/ângulo, sem IK — se
  algum corte parecer torto no celular, é ajuste de ângulo. No
  multiplayer cada tela conta as orbes do seu jogador. Desempenho
  no Moto G60s só o teste dele confirma.

## v5 — espada empunhada de verdade (2026-12-27, noite)

O Barbosa rejeitou a v4: no print a espada estava flutuando fora da mão.
Ele reenviou os modelos (`tridify-dd67a2` = samurai vermelho,
`tridify-9c44f4` = General Kage, originais sem rig com ~141–150 mil
triângulos) e os projetos Prisma. Conferido: são os mesmos personagens
que já estão no jogo nas cópias rigadas (~28 mil triângulos, esqueleto
de 17 ossos, 9 animações dele do Prisma) — redução feita nas versões
anteriores, disclose aqui; os originais dele não foram alterados.

Correção da espada: cena de calibração isolada com câmera colada na mão,
grade de offsets renderizada e conferida visualmente de vários ângulos
nos dois personagens jogáveis. O cabo agora fica na palma, com os dedos
junto à guarda (tsuba) — offset por personagem, porque os rigs têm
eixos diferentes (ronin Y=0.08, samurai Y=0.14 no osso `hand.R`).
Bainha segue presa no osso `hips`. Prova: `preview_mao_v5_close.png`
(close da mão dos dois, vários ângulos), `preview_saque_v5.png`,
`preview_ataque_v5.png`.

Limites honestos: o modelo não tem osso de dedos, então a mão fica
aberta ao redor do cabo (não fecha o punho); a katana continua
acessório simples, não a espada detalhada do modelo; desempenho no
Moto G60s só o teste dele confirma.

## v6 — Ronin do Dragão Branco jogável (2026-12-28)

Modelo novo do Barbosa (Meshy AI, .blend) aprovado com textura
detalhada gerada. O que foi feito, sem tocar no arquivo original dele
(39 MB, intacto):

- Separadas as 6 peças: descartadas as 2 calças/hakama extras que
  flutuavam do lado; katana e bainha soltas do próprio modelo viraram
  a arma empunhada e a bainha da cintura. A katana/bainha embutidas na
  malha do personagem foram removidas pra não duplicar a espada.
- Redução disclose: personagem de ~550 mil pra **40 mil triângulos**
  (detalhe fino some; é o preço pra rodar no Moto G60s). Escalado pra
  1,8 m.
- UV novo (smart project) + textura 1024 pintada por região e assada:
  kimono branco com gola escura e emblema de dragão no peito, kasa de
  palha com anéis, capa azul-ardósia com dragão branco nas costas,
  máscara escura, cinto, hakama claro, botas marrons com amarração.
- Rig de 17 ossos com os mesmos nomes (`hips`, `hand.R`...) e as 9
  animações do ronin atual reaproveitadas (idle/walk/run/attack_fast/
  attack_spin/dash/block/hit/death) + saque/cortes keyframados no
  Godot da v4, que funcionam pelos nomes dos ossos.
- Katana do modelo presa no osso `hand.R` (cabo na palma, offset
  Y=0.08 como o ronin) e bainha no `hips`, no lugar do acessório de
  caixas — só pra esse personagem; ronin branco e samurai vermelho
  intactos. Menu ganhou o terceiro botão "Ronin do Dragao Branco".
- Prints: `preview_dragao_v6.png` (frente/costas pintado),
  `preview_mao_v6.png` (close da mão no jogo, quando gerado).
  Teste rápido: `-- --dragao` entra direto com ele.

Limites honestos: a capa do modelo Meshy é painel sólido, não tecido
— nos cortes ela gira meio rígida e pode atravessar pernas/corpo
correndo; a pintura é procedural por região (dragão estilizado, não
arte pintada à mão); sem osso de dedos a mão não fecha no cabo;
desempenho e sensação no Moto G60s só o teste dele confirma.

## v7 — termos cinematográficos do @gblasmar (2026-12-29)

Barbosa mandou 12 termos pra pedir cena cinematográfica pra IA.
Entraram os que fazem sentido num jogo 3D de celular, todos baratos
(sem raymarching, sem textura pesada; botão EFEITOS desliga os raios):

- **Dispersão de Rayleigh** no céu (`shaders/ceu_noite.gdshader`):
  profundidade óptica ~1/(h+k) e espalhamento por canal (azul >>
  vermelho, beta ~1/lambda^4) — horizonte avermelha do lado da lua,
  zênite azul profundo.
- **Raios crepusculares** da lua (`shaders/raios_lua.gdshader`):
  7 feixes aditivos inclinados com ruído animado sobre a vila —
  volumétrica falsa, custo de quad transparente.
- **Mistura de texturas** no terreno (`shaders/terreno_mistura.gdshader`):
  grama/terra/pedra/cinza misturados por altura e inclinação com
  ruído procedural fino, sobre a cor de vértice que já desenhava o
  caminho.
- **Erosão hidráulica** (aproximação): canais radiais escavados na
  altura do anel de montanhas + sulcos escuros no shader do terreno,
  como marcas de chuva descendo a encosta. Não é simulação de água.
- **Luz baseada em imagem (IBL)**: ambiente e reflexos agora vêm do
  próprio céu (lua/crepúsculo), não de cor chapada; energia calibrada
  pra não lavar a vila.
- **Mapeamento de interiores** (`shaders/janela_interior.gdshader`):
  cada janela das casas finge um quarto 3D aceso atrás da grade shoji
  (parede, prateleira, tatami, lamparina) com parallax ao andar —
  1 quad por janela, sem geometria extra.

Não entraram (não fazem sentido aqui): **clipmaps de geometria**
(terreno já é leve, sem necessidade de LOD em anéis), **vórtices de
ponta de asa**, **diamantes de choque** e **cone de vapor** (fenômenos
de jato/avião), **colapso da função de onda** (algoritmo de geração
procedural; a vila é montada à mão) e **rotação por quatérnios**
(o motor já usa por dentro, não é efeito visual).

Prints: `preview_v7.png` (spawn com céu/raios/janelas) e
`preview_v7_janela.png` (close da janela com interior). Testes:
`-- --shot-v7`, `-- --shot-v7-janela`, regressão `-- --test-v4`
(saque, orbes 2/42, combo corte1-4 dano 500→390) e menu headless
sem erro. Desempenho no Moto G60s só o teste dele confirma.

## v8 — menu centralizado (2026-12-30)

Menu ancorava no centro e crescia pra direita/baixo, ficando cortado
no canto inferior direito no celular. Agora `CenterContainer` de
tela cheia + encolhimento automático se a janela for menor que o
menu. Print: `preview_menu_v8.png` (2400x1080).

## v9 — menu chamativo (2026-12-30)

Pedido do Barbosa: "deixa mais chamativo". Tela inicial refeita em
`scripts/menu.gd`, tudo desenhado por código 2D no próprio Godot
(sem textura nova, leve pro Moto G60s):

- Fundo da vila à noite animado: céu em gradiente quente, estrelas
  piscando, lua cheia grande com halo, torii vermelho em silhueta,
  montanhas, telhados com janelas acesas tremulando, lanternas de
  pedra e brasas subindo.
- Painel escuro translúcido com borda dourada, título RONIN gigante
  com contorno vermelho e brilho, subtítulo VALE DAS CINZAS dourado.
- Botões vermelho/dourado com hover; personagem escolhido em dourado
  cheio com estrela; JOGAR SOZINHO vermelho grande em destaque.
- Centralização responsiva da v8 mantida.

Prints: `preview_menu_v9.png` (2400x1080) e `preview_menu_v9_720.png`
(1280x720), gerados com `-- --shot-menu`. Regressão `-- --test-v4`
passando (saque, orbes 2/42, combo 500→390). Desempenho no Moto
G60s só o teste dele confirma.

## v10 — câmera/céu + desempenho web
- Pitch da câmera travado (máx. +18° pra cima): nunca abre só no céu.
- Teto de queda e respawn de segurança se cair do mundo em FPS baixo; câmera reposiciona no respawn.
- Web/celular: render 3D a 70%, sem glow, 16 luzes pontuais desligadas (emissivo+brilho fingem), objetos pequenos somem a 50m, partículas a 40%, sombras curtas. Medido no spawn: draw calls 8.922 → 2.327, primitivas 1,36M → 426k.
- Qualidade adaptativa: FPS <24 por 2s desce degrau (55% + efeitos fora; depois 45% + sem sombras).

## v11 — game feel / juice em 5 camadas (2026-12-31)

Referência do Barbosa (@thor.estdios.games): impacto com 5 camadas.
Tudo barato e respeitando a qualidade adaptativa da v10 (faíscas
diminuem de quantidade nos degraus leves e somem com EFEITOS fora;
flash/knockback/barra/hitstop são só troca de material e números):

1. **Flash branco** no vilão ao acertar (0,12s, shader branco puro
   compartilhado — material comum era multiplicado pela cor de
   vértice escura e não aparecia). Cliente multiplayer também vê.
2. **Barra de vida animada**: principal desce rápido piscando branco,
   faixa clara "fantasma" segura 0,35s e escorre atrás. Vale pra vida
   do jogador, alvo travado e chefe.
3. **Faíscas no ponto do golpe**, voando pra longe do atacante
   (antes saíam do centro do corpo pra cima).
4. **Knockback + screen shake leve em todo acerto**, crescendo com o
   peso do corte (giro/fatal empurram mais; yokai/chefe resistem).
   Receber golpe também treme a câmera um pouco.
5. **Hitstop calibrado** por peso: 0,035–0,07s no combo, 0,11s no
   fatal, tempo a 6% durante o piscar.

Validação: `-- --shot-v11 --force-web-quality` (2400x1080, print
`preview_v11.png`): hp 500→480, knockback deslocou 0,51m, barra
96 com fantasma em 100 descendo pra 96, hitstop time_scale 0,06→1.
Regressão `-- --test-v4` passando (saque, orbes 2/42, combo 500→390).
Desempenho/sensação no Moto G60s só o teste dele confirma.

## v12 — técnicas visuais pelo nome (@euvitordallas, 2027-01-01)

Referência do Barbosa: pedir "deixa realista" não funciona; tem que
pedir a técnica pelo nome. Aplicadas as baratas pro Moto G60s/web,
modelos e gameplay intactos, qualidade adaptativa da v10/v11 mantida:

1. **Ruído procedural** (FastNoiseLite, 256px sem emenda, uma textura
   compartilhada) gerando **normal map** + **mapa de roughness** —
   relevo de superfície sem geometria nova nem arquivo pesado.
2. **Normal map + roughness por material (PBR)**: pedra das casas/
   lanternas, reboco, telha (brilha mais), madeira, laca vermelha do
   torii, lajes do caminho, cercas e pedras espalhadas. Molhado
   reflete lanterna/lua, seco fica fosco.
3. **Roughness no terreno** (shader): mancha molhada no caminho com
   roughness baixa e especular forte, terra seca fosca, pedra da
   encosta no meio — mesmo ruído do detalhe, custo zero extra.
4. **Color grading** ("cor de cinema"): saturação 1.30, contraste
   1.13, exposição filmica 1.06 no WorldEnvironment.
5. **Bloom**: já existia (glow) e continua só fora do web/celular —
   no Moto G60s o halo aditivo das lanternas finge o vazamento de luz
   sem custo de pós-processamento.

Não entrou: **motion blur** — no renderer Compatibility (o do celular/
web) ele não existe; só no Forward+, que pesaria demais no Moto G60s.
O arco de corte e as faíscas da v11 já dão a sensação de velocidade.

Validação: `-- --shot-v12 --force-web-quality` (1280x720, print
`preview_v12.png`): draw calls 2.172, primitivas 424k, glow desligado
no modo web — mesmo patamar da v10/v11. Regressão `-- --test-v4`
passando (saque, orbes 2/42, combo 500→390). Desempenho/sensação no
Moto G60s só o teste dele confirma.

## v13 — inicio, meio e fim por fases + save + otimizacao (2027-01-01)

Pedido do Barbosa a partir dos videos que ele mandou: o jogo agora tem
comeco, meio e fim de verdade, nao e so andar pela vila batendo.

### 5 fases (layout / ritmo / recompensa)
1. **Vila do Vale das Cinzas (tutorial)** — objetivos guiados na tela
   aprendendo os golpes um a um: mover, ATACAR/combo, ESQUIVA,
   DEFESA/parry e MIRA; depois derrotar 2 bandidos fracos (vida e
   dano reduzidos, nao atacam de longe).
2. **Santuario das Cinzas** — samurai corrompido + bandido; o
   santuario cura e vira checkpoint de save (respiro).
3. **Lago Sereno** — 2 bandidos + samurai corrompido mais fortes.
4. **Bosque Vermelho** — 2 samurais corrompidos + yokai.
5. **Fortaleza do General Kage** — yokai, 2 guardas corrompidos e o
   chefe. Um **selo vermelho** atravessa o plato antes da fortaleza
   e so abre na Fase 5: nao da pra pular direto pro fim.

- Objetivo da fase sempre na tela (painel embaixo, com quantos
  viloes faltam) + **feixe dourado "OBJETIVO"** visivel de longe
  marcando onde e a fase.
- Vilao de fase futura fica dormente (invisivel, sem IA, sem
  colisao, sem animacao): a dificuldade sobe em ordem.
- Fechar fase = recompensa: cura +45, +3 orbes voando, banner de
  fase concluida e checkpoint automatico. Total de orbes: 76.
- **Vitoria**: tela final com orbes/tempo, jogar de novo (apaga o
  save) ou voltar ao menu. **Derrota**: tentar de novo volta do
  ultimo save/checkpoint.

### Save manual binario (video do @toodarkstudios0)
- Dicionario (fase, orbes, vida, posicao, tutorial, tempo) gravado
  com `store_var` em `user://savegame.save` — binario, nao texto
  editavel. Carrega sozinho ao abrir no modo solo; menu mostra o
  save encontrado e tem **NOVO JOGO (apaga o save)**.
- Salva: botao **SALVAR** na HUD, checkpoint ao encostar no
  santuario e automatico ao fechar cada fase. Multiplayer nao usa
  save (pra nao dessincronizar).

### Otimizacao (video do @peviradojogos)
"O que voce nao ve, o jogo nao desenha": visibility range por
tamanho em 3.386 nos (objeto pequeno some a 34-48m, casa a 95m),
`lod_bias` menor, MultiMesh de grama/pedra com alcance, nome de
vilao some longe, IA so pensa perto (procura jogador a cada 0,15s
espalhado entre viloes; longe fica em idle) e **occlusion culling**
ligado com occluders nas 16 casas. Medido no spawn (web forcado,
1280x720): draw calls 2.172 (v12) -> **1.500**, primitivas 424k ->
**257k**, glow desligado no web como antes. Qualidade adaptativa
da v10/v11 mantida.

Validacao: `-- --test-v13` (tutorial mover/atacar/esquiva/defesa/
mira, fase 1 fecha e abre a 2 com fase 3 dormente e selo fechado,
save binario salva/carrega fase/orbes/vida/posicao, fase 5 abre o
selo, chefe cai e tela de vitoria aparece), `-- --shot-v13
--force-web-quality` (print `preview_v13.png`) e regressao
`-- --test-v4` em render real (saque, orbes 2/76, combo 500->390).
Limites honestos: fases sao areas do mesmo mapa (sem mapa novo por
fase), save no navegador depende do armazenamento do browser,
multiplayer nao sincroniza fases/save entre aparelhos e desempenho
no Moto G60s so o teste dele confirma.

## v14 — correcao urgente: vila sumia no navegador (2027-01-01)

Print do Barbosa na v13 (GitHub Pages, CRIAR SALA): so ceu, lua e HUD,
sem vila nem personagem. Causa provavel: **occlusion culling** novo da
v13 (occluders nas 16 casas + project.godot) escondendo tudo no
renderer Compatibility do navegador do celular — localmente renderizava,
na web nao. Correcoes:

1. **Occlusion culling desligado** (project.godot) e occluders removidos.
   Visibility ranges da v13 continuam; draw calls no spawn web forcado:
   1.519 (solo) / 1.585 (sala), primitivas ~257k — mesmo patamar da v13.
2. **Personagem nunca some**: visibility range nao se aplica mais a
   jogador/viloes.
3. **Camera travada no spawn**: pitch inicial -0,20 com snap, teto do
   pitch baixado de +0,32 pra +0,05 (arrastar pra cima nao deixa mais
   so ceu na tela).
4. **CRIAR/ENTRAR SALA no navegador cai pra solo com aviso** (ENet nao
   funciona na web; antes criava sala fantasma). Multiplayer continua
   pelo app, mesma Wi-Fi.

Validacao: `-- --shot-v14 --force-web-quality` e `-- --shot-v14-host
--host-test --force-web-quality` (1280x720, prints `preview_v14.png` /
`preview_v14_host.png`): vila + personagem no quadro nos dois, pitch
-0,20, occlusion=false. Desempenho no Moto G60s so o teste dele confirma.
