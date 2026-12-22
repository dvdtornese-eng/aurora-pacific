extends Node
## Il primo nodo del gioco: decide che cosa si vede (menu, hangar, volo) e tiene viva una sola scena alla volta.
## Da riga di comando, dopo `--`:  --scena=volo   --profilo=mobile   (servono a prove, foto e misure)

const SCENE: Dictionary[StringName, String] = {
	&"menu": "res://interfaccia/menu.tscn",
	&"volo": "res://avvio/scena_volo.tscn",
}

var attuale: Node = null


func _ready() -> void:
	var opzioni: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	if opzioni.has("profilo"):
		Impostazioni.salva_su_disco = false
		Impostazioni.scrivi("grafica/profilo", opzioni["profilo"])
	var prima: StringName = &"menu" if ResourceLoader.exists(SCENE[&"menu"]) else &"volo"
	vai(StringName(opzioni.get("scena", prima)))


func vai(nome: StringName) -> void:
	assert(SCENE.has(nome), "scena sconosciuta: " + nome)
	if attuale != null:
		attuale.queue_free()
	attuale = (load(SCENE[nome]) as PackedScene).instantiate()
	add_child(attuale)
	print("SCENA ", nome)
