extends Node
## Estado global escolhido no menu (autoload "GameState").

var character: String = "ronin" # "ronin" (branco) ou "samurai" (vermelho)
var mode: String = "solo" # "solo", "host" ou "join"
var join_ip: String = "127.0.0.1"
var port: int = 7777

const MODELS := {
	"ronin": "res://personagens/jogadores/ronin_branco.glb",
	"samurai": "res://personagens/jogadores/samurai_vermelho.glb",
	"dragao": "res://personagens/jogadores/ronin_dragao_branco.glb",
}

func model_path_for(ch: String) -> String:
	return MODELS.get(ch, MODELS["ronin"])
