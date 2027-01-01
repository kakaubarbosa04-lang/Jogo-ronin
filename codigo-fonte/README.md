# Código-fonte

Todo o código do jogo, em GDScript (Godot 4).

## `scripts/`

- `main.gd` — cena principal: vila, fases, vilões, orbes, save, efeitos
- `player.gd` — jogador: movimento, combo de 4 cortes, esquiva, parry, mira
- `enemy.gd` — inteligência dos vilões
- `menu.gd` — menu inicial e seleção de personagem
- `game_state.gd` — estado global (personagem escolhido, multiplayer)
- `joystick.gd`, `hud_button.gd`, `hud_emblem.gd` — controles e HUD do celular

## `cenas/`

- `menu.tscn` — cena do menu (é a primeira que abre)
- `main.tscn` — cena do jogo

## `shaders/`

- `ceu_noite.gdshader` — céu com lua cheia, estrelas e estrela cadente
- `terreno_mistura.gdshader` — mistura de grama/terra/pedra do terreno
- `agua_lago`, `poca_lua`, `reflexo_molhado`, `brilho_molhado` — água e reflexos
- `raios_lua`, `nevoa_rasteira`, `janela_interior`, `parallax_fundo` — atmosfera
