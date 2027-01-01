# Caderno de estudo — “CRIE SEU JOGO 3D na Godot 4.2” (Clécio Espindola GameDev)

Estudo feito em 2026-12-27 a pedido do Barbosa: assistir a série inteira e
incluir o método no jogo do Ronin, devagar, cenário primeiro, rumo a um jogo
jogável pra Play Store.

**Como estudei:** achei a playlist oficial do canal (“CURSO
DESENSOLVIMENTO DE PLATAFORMA 3D na GODOT 4.2”, 28 vídeos). Os EP.01–24 são
a série; 2 vídeos de space shooter no meio da playlist não fazem parte dela.
Li as legendas automáticas em português de 25 vídeos (EP.01–24 + extra de
33s). **Único que não deu pra assistir: o EP.12 extra “HUD animada estilo
Crash Bandicoot” (5:37), que é conteúdo só pra membros do canal.** Legenda
automática erra termo técnico e número de vez em quando; onde o valor não
ficou claro, eu marco — não chuto.

## Lista de episódios

| EP | Título (resumo) | Duração | Link |
|---|---|---|---|
| 01 | Primeiros passos, viewport e movimentação | 19:23 | https://youtube.com/watch?v=i-5ESJPOz5M |
| 02 | World Environment | 19:46 | https://youtube.com/watch?v=Ilg4Vnvy3WA |
| 03 | Mesh + Physics Bodies 3D | 28:06 | https://youtube.com/watch?v=7_Zj0esOuGQ |
| 04 | Baixar e importar assets | 19:59 | https://youtube.com/watch?v=DvAdO3IOPew |
| 05 | Configurando a Camera 3D | 15:52 | https://youtube.com/watch?v=9W3ynoEv3no |
| 06 | Animações e rotação do player | 26:17 | https://youtube.com/watch?v=LnansOqF0c8 |
| 07 | Coletáveis (Area3D) | 16:29 | https://youtube.com/watch?v=9cFZESazgMs |
| 08 | Level com GridMap | 11:58 | https://youtube.com/watch?v=RBG4l-RtKnQ |
| 09 | Inimigo que segue o player (base) | 16:25 | https://youtube.com/watch?v=UgcTh2z7TCE |
| 10 | Inimigo: animação com AnimTree | 14:34 | https://youtube.com/watch?v=wCIjxcOaXI4 |
| 11 | Inimigo: ataque e knockback | 13:58 | https://youtube.com/watch?v=bHfljYsCwcw |
| 12 | HUD e contando moedas | 17:10 | https://youtube.com/watch?v=Nz01AhVLQgc |
| 12 extra | HUD animada estilo Crash (membros) | 5:37 | https://youtube.com/watch?v=uEv32qIbEbE |
| 13 | Contando vidas na HUD | 12:29 | https://youtube.com/watch?v=o2TpR2wNexQ |
| 14 | GameOver, dano e morte do player | 11:35 | https://youtube.com/watch?v=YmQ7t0Xjd0w |
| 15 | Dano e animação de morte do inimigo | 11:55 | https://youtube.com/watch?v=cBVDY2ZOJF0 |
| 16 | Água com Visual Shader | 17:59 | https://youtube.com/watch?v=pOJmW7VlsfA |
| 17 | Caixas quebráveis com RigidBody | 16:40 | https://youtube.com/watch?v=b7jdQ6xiPYc |
| 18 | Armadilha de espinhos (Area3D) | 9:27 | https://youtube.com/watch?v=qTCFtZ-BXZA |
| 19 | Death zone + grama simples | 16:26 | https://youtube.com/watch?v=9fRyA8g5w7Y |
| 20 | Jumping pad | 12:14 | https://youtube.com/watch?v=U72Rk_2idWU |
| 21 | Drop de moedas de caixas | 16:08 | https://youtube.com/watch?v=oqw62Kx4vMA |
| extra | Dropar moedas de quebráveis (33s) | 0:33 | https://youtube.com/watch?v=eScoS7RCQSc |
| 22 | Token: objetivo final | 18:12 | https://youtube.com/watch?v=QqAMLJ3w_Yk |
| 23 | Tela de início com fundo e animações | 20:09 | https://youtube.com/watch?v=wXyU6q4sdSA |
| 24 | Passando de fase, preparação pro boss | 9:23 | https://youtube.com/watch?v=Yy7049dNduI |

## O método da série, episódio a episódio

### EP.01 — Viewport e profundidade
Projeto em pasta vazia; cena raiz **Node3D chamada World**; objetos
MeshInstance3D com tamanho **em metros** (chão de exemplo 5 × 0,5 × 5).
Eixos: X vermelho, Y verde (altura), **Z azul (profundidade)** — é o Z que
dá frente/fundo ao cenário. Navegação: botão do meio orbita, rodinha zoom,
Shift+meio arrasta; tecla 5 alterna perspectiva/ortogonal. Sem **Camera3D
marcada Current**, o jogo roda com tela vazia. Viewport dividida + Preview
pra enquadrar a câmera sem dar Play toda hora.
**No Ronin:** raiz da cena renomeada pra `World`; tudo em metros (personagem
1,8 m).

### EP.02 — WorldEnvironment + luz
O céu/luz do editor não existem no jogo: precisa **WorldEnvironment**
(recurso Environment) + **DirectionalLight3D** com sombra. Céu procedural
(ângulo do sol padrão 30°, Sky Energy 1), panorama HDRI, luz ambiente,
tonemap (ele gosta de Filmic/ACES), névoa. **SSR/SSAO/SSIL/SDFGI só no
Forward+** — não rodam no modo mobile/Compatibility. Salvar o Environment
como recurso reutilizável. Regra dele: não ligar efeito só porque existe;
cada um custa desempenho.
**No Ronin:** já tinha os dois; adicionei tonemap Filmic + ajuste leve de
cor. Nada de efeito Forward+ — alvo é celular.

### EP.03 — Mesh e corpos físicos
MeshInstance3D + primitivas ou modelo; StandardMaterial3D (albedo,
metallic, roughness, emission). Corpos: **StaticBody3D** cenário parado,
**RigidBody3D** física nativa, **CharacterBody3D** controlado por script,
Area3D detecção. Todo corpo precisa CollisionShape3D compatível, senão
atravessa. Menu Mesh > Create Trimesh Static Body cria colisão no tamanho
do mesh. Ctrl+G agrupa (move mesh+colisão juntos).
**No Ronin:** casas/terreno StaticBody, jogadores/vilões CharacterBody,
caixas com pedaços RigidBody.

### EP.04 — Importar assets
Importar = extrair dentro da pasta do projeto (zip não é reconhecido).
Formato recomendado **glTF/.glb**. Modelo importado é PackedScene travada;
pra modificar, cena herdada e nós por cima (ex.: colisão), ou mudar Root
Type no dock de importação e reimportar. Organizar pastas (assets/actors).
Nunca apagar pasta de materiais/texturas compartilhados.
**No Ronin:** modelos do Barbosa já são .glb em `modelos/`; cuidado mantido.

### EP.05 — Câmera em pivô
**Node3D `camera_pivot`** segue o player, Camera3D filha (tripé). Alvo
exportado e tipado CharacterBody3D; `@export_group` organiza o Inspector.
Limites de pitch −80° a −10°; zoom com clamp + lerp (sem clamp treme).
Ações no Input Map com grafia idêntica à do script.
**No Ronin:** já era pivô + SpringArm; arrastar o dedo substitui as teclas.

### EP.06 — Animação e rotação do player
Movimento **relativo à câmera** (entrada rotacionada pelo Y da câmera),
corpo gira suave com lerp_angle, idle/run/jump/fall por estado com
**blend 0.3**. Números dele: SPEED 200 × delta (≈3,3 m/s a 60 fps),
JUMP_VELOCITY 10, gravidade acumulando 25/s, fall quando gravity > 2,
suavizações com peso delta×10. Funções separadas chamadas no
`_physics_process` — criar e esquecer de chamar é o erro clássico.
**No Ronin:** blends de locomoção ajustados pra 0.3; andar 2,6 / correr
5,6 m/s (mundo aberto pede mais que os 3,3 dele).

### EP.07 — Coletáveis com Area3D
Moeda é **Area3D**, não corpo: atravessa, dispara `body_entered`, some.
Colisão um pouco maior que o modelo (“vantagem pro player”): cilindro
raio 0,35 girado 90° em X. Gira no Y com delta + sobe/desce com Tween de
1s em loop. Instâncias agrupadas num Node3D organizador.
**No Ronin:** aplicado — **orbes de cinza** coletáveis (Area3D, camada
Pickup, grupo players), girando/flutuando, contador na HUD.

### EP.08 — GridMap
Blocagem do level em grade 3D: MeshLibrary com peças 1×1×1, célula do
GridMap igualada pra 1×1×1 (vem 2×2×2), clique pinta, Q/E muda altura.
Colisão por peça + **reexportar a biblioteca** (só salvar a cena não
atualiza). Material duplicado é compartilhado até Make Unique.
**No Ronin:** nosso terreno já é heightmap com colisão; GridMap fica como
ferramenta de blocagem pra áreas novas (fortaleza) quando formos desenhar.

### EP.09 — Inimigo que segue (base)
CharacterBody3D + **NavigationAgent3D**; NavigationRegion3D com bake
(cenário dentro da região). SPEED 100 × delta (≈1,7 m/s), CHASE_RANGE
4,0. `look_at` com Y travado pra não inclinar; skin girada 180° se o
modelo vier de costas; path_height_offset 1 pra não flutuar.
**No Ronin:** vilões perseguem direto (sem navmesh ainda) com raio maior
(17–26 m, mundo aberto); navmesh é o próximo passo quando as casas
virarem obstáculo de verdade na perseguição.

### EP.10 — AnimTree do inimigo
Máquina de estados idle/walk/attack com condições nomeadas e
**crossfade 0.2**; volta do ataque em At End. `match` pelo estado atual:
em idle/attack só gira, em walk move — sem deslizar atacando.
ATTACK_RANGE 1.
**No Ronin:** crossfades dos vilões ajustados pra 0.2; estados já
separados por timer de ação (equivalente prático).

### EP.11 — Ataque e knockback
HurtBox (Area3D) no player mascarando a camada do inimigo; hitbox ativa
só no frame do golpe (animando `disabled`). Knockback: direção pra longe
do atacante, Y sempre pra cima, velocidade limitada a 15, força ×10,
**flag trava o controle por ~0,3s** pra o input não sobrescrever o empurrão.
**No Ronin:** aplicado — golpe de vilão empurra o jogador e trava o
controle 0,3s (empurrão menor, 6,5 m/s, pra não voar pra fora da vila).

### EP.12 — HUD e moedas
HUD é Control 2D mesmo em jogo 3D; container + Label contador. Ícone 3D
na HUD via SubViewport (câmera/luz próprias, mundo próprio, fundo
transparente, 82×82, FOV 20). Contagem: variável no player + função
`update_*` no HUD.
**No Ronin:** contador de orbes na HUD (texto, sem SubViewport — mais leve
pro celular; ícone 3D fica pra depois se ele quiser).

### EP.13 — Vidas na HUD
`health = 3`, dano −1 por acerto, função espelhada de update, valor
inicial setado no `_ready`. Hurtbox maior que a hitbox pra registrar de
qualquer ângulo. Sem singleton ainda (dívida assumida).
**No Ronin:** vida já é barra 120 HP; estado global já existe (GameState).

### EP.14 — Game over
CanvasLayer por cima de tudo com `process_mode = Always` (botões vivos na
pausa), fundo dessaturado por shader, botões tentar de novo
(`reload_current_scene`) e sair. Morte: trava input, toca animação,
espera terminar, mostra tela, pausa.
**No Ronin:** aplicado — tela “VOCÊ CAIU” com TENTAR DE NOVO / VOLTAR AO
MENU, pausando o jogo.

### EP.15 — Morte do inimigo
Estado de morte na máquina, `is_dead` trava tudo, desliga colisão de dano
com `set_deferred`, espera animação, efeito nasce como filho do pai na
posição do inimigo, espera, `queue_free`. Sem vida numérica (1 toque).
**No Ronin:** vilões já têm HP, animação de morte e colisão desligada ao
morrer; efeito de fumaça/folhas na morte fica pra próxima passada.

### EP.16 — Água com Visual Shader
Plano 50×50 subdividido 20×20 (vertex shader precisa de vértice), ruído
celular seamless, duas camadas em sentidos opostos (wave_speed ±0,1),
alpha 0,7, emissão com potência 1,2, ondulação da malha ~0,05.
**No Ronin:** laguinho já tem shader próprio com ondulação/anéis ao
entrar; os parâmetros dele (duas camadas contrárias) são referência pra
melhorar o nosso depois.

### EP.17 — Caixas quebráveis
Troca de cena: caixa inteira (grupo `breakables`) some, versão quebrada
(4 RigidBody) nasce no lugar explodindo com força aleatória, pedaços
congelam depois. Gatilho dele: pisar em cima.
**No Ronin:** aplicado com gatilho de katana — **caixas de madeira** na
vila quebram no ataque/giro, pedaços RigidBody voam e somem em 2s.

### EP.18 — Armadilha de espinhos
Area3D + AnimationPlayer (ciclo 0,8s) + Timer 2,0s; dano pela camada de
dano que a hurtbox mascara; refatorar `handle_damage`/`set_knockback`
pra reusar. Alerta: armadilhas juntas = dano duplo sem i-frames.
**No Ronin:** ainda não — estacas de bambu na fortaleza são candidato
natural quando desenharmos essa área.

### EP.19 — Death zone + grama
Area3D invisível sob o mapa (camada própria, mascarando só o player),
`body_entered` + grupo → `respawn_player()` pra posição guardada, sem
dano. **Nomear as camadas de física** evita o bug de cair na camada de dano.
**No Ronin:** aplicado — DeathZone sob o mapa devolve o jogador ao spawn;
camadas nomeadas no projeto (Player/World/Enemy/DeathZone/Pickup/DroppedItem).

### EP.20 — Jumping pad
Area3D + squash (escala Y 1 → 0,65 → 1,1 → 1), impulso exportado
(`bounce_impulse = 2.0` = dobro do pulo). Lição: `@onready` pra ler
posição já instanciada.
**No Ronin:** ainda não — tambor/tronco que lança pra telhado é ideia
guardada; nosso jogo nem tem pulo ainda (decisão a tomar com o Barbosa).

### EP.21 — Drop de moedas
Caixa quebrada dropa 1–5 moedas RigidBody com impulso aleatório
(range 1–3, altura 2–4), camada própria colidindo só com o mundo,
limpeza com timer + `queue_free` (pedaços 2s, moeda 1s) pra performance.
**No Ronin:** aplicado simplificado — caixa quebrada dropa 1 orbe de
cinza coletável; limpeza dos pedaços em 2s igual à dele.

### EP.22 — Token, objetivo final
Coletável especial contado “pegos/total”, total **contado pelo grupo**
(sem número mágico), autoload Global guarda o total, ao completar emite
sinal/vitória.
**No Ronin:** orbes já contam pegos/total; os **3 Metais Celestiais**
são os tokens naturais do Capítulo 1 quando entrarmos na história.

### EP.23 — Tela de início
Control full rect, containers com margem 30 e separação 15, tema de
botão (fonte 48, hover amarelo #F2A400, outline 10), fundo em mosaico
com shader deslizando, intro animada com autoplay, `@export game_scene`
pro botão iniciar. Renomear variável exportada esvazia o campo.
**No Ronin:** menu já existe (personagem/solo/sala); o acabamento visual
dele (fundo animado, intro) é a próxima passada do menu.

### EP.24 — Passando de fase
Todos os tokens → sinal global `all_token_collected` → mundo troca pra
`@export next_scene` (arena do boss), **esperando 1s** antes pra não
trocar de cena no meio do sinal de física.
**No Ronin:** padrão guardado pros 3 Metais → fortaleza do Kurogane;
hoje o chefe já está no mesmo mapa.

## Regras que atravessam a série (nosso padrão daqui pra frente)

1. Cenário primeiro, em metros, com profundidade no Z; câmera Current.
2. WorldEnvironment + DirectionalLight desde o início; efeito que só roda
   em Forward+ não entra (alvo é celular/Play Store).
3. Mesh sem colisão atravessa; colisão maior que o modelo facilita coleta.
4. Camadas de física nomeadas + grupos, nunca teste por nome de nó.
5. Prefab reutilizável + parâmetro `@export` pra variar por instância.
6. Timer + `queue_free` pra limpar física/partícula — performance no celular.
7. Autoload Global pra estado que sobrevive à troca de cena.
8. Função criada precisa ser chamada; nome no Input Map idêntico ao script.
9. Salvar cena não basta: reexportar biblioteca/recurso quando ele é gerado.
10. Devagar, um sistema por vez, testando — igual ele ensina e o Barbosa pediu.

## O que foi aplicado agora (2026-12-27)

- Raiz da cena `World`, nós Sun/WorldEnvironment nomeados, tonemap Filmic.
- Camadas de física nomeadas e atribuídas (Player/World/Enemy/DeathZone/
  Pickup/DroppedItem).
- Orbes de cinza coletáveis (12) + contador na HUD.
- Caixas quebráveis (6) com pedaços RigidBody + drop de orbe.
- DeathZone com respawn sem dano.
- Knockback com trava de controle 0,3s ao tomar golpe.
- Tela de game over com botões (pausa + process always).
- Blends: locomoção do player 0.3, crossfade dos vilões 0.2.
- Correção: limite dos vilões não prende mais o chefe em z=-52.

## Próximos passos (na ordem, devagar)

1. Testar no Moto G60s (desempenho + sensação) e ajustar números.
2. Navmesh pros vilões desviarem das casas (EP.09).
3. Menu com fundo animado/intro (EP.23) e ícone de orbe mais bonito (EP.12).
4. Armadilhas de bambu na área do chefe (EP.18) e/ou jumping pad (EP.20),
   se o Barbosa quiser pulo no jogo.
5. Os 3 Metais Celestiais como tokens + sinal global (EP.22/24) quando
   entrarmos na história do Capítulo 1.
6. Export Android + conta de desenvolvedor (US$ 25 uma vez) pra Play Store.
