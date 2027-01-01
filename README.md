# Ronin — Vale das Cinzas

Jogo 3D feito no **Godot 4** pelo Barbosa: ronin de branco, samurai de
vermelho e Ronin do Dragão Branco jogáveis, vila do Vale das Cinzas à
noite, 5 fases (tutorial na vila → Santuário → Lago → Bosque → Fortaleza
do **General Kage**), save, orbes de cinza e multiplayer na mesma Wi-Fi.

![Vila do Vale das Cinzas](arte/preview_v14.png)

## Jogar agora

- **No navegador (solo):** https://kakaubarbosa04-lang.github.io/Jogo-ronin/
- **Baixar o projeto completo (ZIP):** aba **Releases** deste repositório
  (versão mais recente, ex. `ronin_godot_v14.zip`).

## Como o repositório está organizado

| Pasta | O que tem dentro |
|---|---|
| [`personagens/`](personagens/) | Modelos 3D dos personagens — `jogadores/` (ronin branco, samurai vermelho, Ronin do Dragão Branco + katana/bainha) e `viloes/` (Bandido, Samurai Corrompido, Yōkai, General Kage), com as texturas de cada um |
| [`codigo-fonte/`](codigo-fonte/) | O código do jogo — `scripts/` (GDScript: jogador, vilões, menu, HUD, joystick), `cenas/` (menu e cena principal) e `shaders/` (céu da noite, terreno, água, reflexos) |
| [`cenario/`](cenario/) | Modelos 3D do cenário: casas, torii, lanternas de pedra, árvores + texturas |
| [`arte/`](arte/) | Imagens: fundo em camadas (lua, montanhas, colinas), heightmap do terreno e print do jogo |
| [`docs/`](docs/) | Documentação: README detalhado do projeto (controles, versões) e caderno de estudo |

Na raiz ficam `project.godot` e `export_presets.cfg` — é o arquivo que o
Godot abre pra carregar o jogo inteiro.

## Abrir no Godot

1. Baixa o ZIP da Release mais recente (ou este repositório em
   **Code → Download ZIP**) e extrai.
2. Abre o **Godot 4** (app no celular ou PC), **Importar** → escolhe o
   `project.godot` da pasta extraída.
3. Aperta **▶ / F5** e gira o celular de lado (o jogo é horizontal).

Na primeira abertura o Godot importa os modelos `.glb` — demora um pouco,
é normal.

## Controles (resumo)

- **Celular:** joystick na esquerda; botões ATACAR / GIRO / ESQUIVA /
  DEFESA / PULAR / MIRA na direita; arrastar no lado direito gira a câmera.
- **Teclado:** WASD, **J** atacar (combo de 4 cortes), **K** giro,
  **L** esquiva, **H** defesa/parry, **Espaço** pular, **Q** mira.
- **Multiplayer:** CRIAR SALA num aparelho e ENTRAR NA SALA com o IP no
  outro, os dois na mesma Wi-Fi (no navegador é só solo).

Detalhes de cada versão e controles completos: [`docs/README-projeto.md`](docs/README-projeto.md).
