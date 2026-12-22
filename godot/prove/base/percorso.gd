extends Node
## Una missione dal menu alla fine, come la vive chi gioca, con una foto a ogni tappa: menu, briefing, apertura, fine, debriefing.
## Il percorso è quello vero (Principale); gioca il pilota finto. Fra una foto e l'altra non si disegna, così dura un minuto.
##   SCENA=res://prove/base/percorso.tscn strumenti/mondo/scatta.sh --res 1280x590 --profilo=mobile --missione=op3-m1 --bravura=1
## Chi gioca ha un copione (PilotaMissione) o attacca ciò che trova; --nave=kaga --poi=casa: porta il carico su quella nave, poi vola lì.
##     [--seme=1] [--tocco=1.516] [--lingua=it] [--nome=tel] --foto=CARTELLA

const Foto := preload("res://prove/modelli/foto.gd")
const TETTO: float = 900.0             ## s di partita: oltre, la missione non finisce mai

var _opzioni: Dictionary[String, String] = {}
var _principale: Principale
var _numero: int = 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		_opzioni[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Impostazioni.salva_su_disco = false
	Risoluzione.viva = false
	Impostazioni.scrivi("grafica/profilo", _opzioni.get("profilo", "mobile"))
	if _opzioni.has("lingua"):
		Impostazioni.scrivi("gioco/lingua", _opzioni["lingua"])
	if _opzioni.has("tocco"):
		HudVolo.tocco_prova = 1
		var punti: Vector2 = Vector2(DisplayServer.window_get_size()) / float(_opzioni["tocco"])
		HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	_principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	_principale.nuovi_comandi = func() -> SorgenteComandi:
		var chi: Pilota = Pilota.new()
		var id: StringName = StringName(_opzioni.get("missione", "op3-m1"))
		if PilotaMissione.COPIONI.has(id):
			chi.pilota = PilotaMissione.per(id)
		chi.pilota.nave = StringName(_opzioni.get("nave", ""))
		chi.pilota.poi = StringName(_opzioni.get("poi", ""))
		chi.pilota.bravura = float(_opzioni.get("bravura", "1"))
		return chi
	add_child(_principale)
	_principale.seme = _opzioni.get("seme", "1").to_int()
	await _gioca()
	get_tree().quit()


func _gioca() -> void:
	await _aspetta(2.0)
	await _scatta("menu")
	_principale._chiede(&"gioca", {"missione": _opzioni.get("missione", "op3-m1")})
	await _aspetta(4.0)
	await _scatta("briefing")
	_principale._chiede(&"vola")
	while Sessione.partita == null:
		await get_tree().process_frame
	var b: Battaglia = Sessione.partita as Battaglia
	await _aspetta(5.0)
	await _scatta("apertura")
	while Sessione.comandi_fermi:                  # il filmato finisce da solo solo se passano i fotogrammi
		await _aspetta(0.5)
	Sessione.set_block_signals(true)
	while b.storia.esito == &"" and b.secondi() < TETTO:
		Sessione.un_passo()
	Sessione.set_block_signals(false)
	Sessione._fine_detta = false                   # l'esito è uscito a segnali chiusi: al prossimo passo si ridice, e il gioco va al debriefing
	var presi: PackedStringArray = []
	for g: GruppoMissione in b.elenco:
		presi.append("%s %d/%d" % [g.nome, g.vivi(), g.membri.size()])
	print("ESITO %s a %.0f s · salute %.2f · %s" % [b.storia.esito, b.secondi(), b.giocatore.salute, " ".join(presi)])
	while _principale.scena != &"debriefing" and b.secondi() < TETTO + 60.0:
		await _aspetta(1.0)
	await _aspetta(1.0)
	await _scatta("debriefing")
	await _aspetta(6.0)
	await _scatta("debriefing-pieno")


## lascia passare del tempo di gioco senza disegnare. Si spegne la vista: con render_loop_enabled Godot disegna lo stesso, se c'è qualcosa
## da aggiornare, e gli ultimi 16 secondi della missione duravano sei minuti
func _aspetta(secondi: float) -> void:
	var vista: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_active(vista, false)
	await get_tree().create_timer(secondi).timeout
	RenderingServer.viewport_set_active(vista, true)


func _scatta(tappa: String) -> void:
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_numero += 1
	var via: String = _opzioni.get("foto", "user://").path_join("%s-%d-%s.png" % [_opzioni.get("nome", "percorso"), _numero, tappa])
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)


class Pilota:
	extends Foto.MandaPilota

	func leggi(c: ComandiVolo, passo: int) -> void:
		battaglia = Sessione.partita as Battaglia
		super.leggi(c, passo)
