extends RefCounted
## La prova lunga del collaudo («lunga» in piano.json): tiene la battaglia sempre accesa, con il pilota finto ai comandi.
## Quando finisce ne comincia un'altra uguale: si vede se il telefono si scalda, e se ogni partita lascia memoria occupata.

const ASSESTA: int = 60              ## fotogrammi dopo il caricamento che non contano: sono del sipario

var in_gioco: bool = false
var partite: int = 0

var _principale: Principale


## i comandi veri, così l'HUD li mostra e pesa come quando si gioca: decide il pilota finto
class Automatico extends ComandiGiocatore:
	var _pilota: PilotaFinto = PilotaFinto.new()

	func leggi(c: ComandiVolo, passo: int) -> void:
		super(c, passo)
		_pilota.comandi = c
		_pilota.decidi(Sessione.partita as Battaglia)


func comincia(principale: Principale = null) -> void:
	_principale = principale if principale != null else (Engine.get_main_loop() as SceneTree).current_scene as Principale
	_principale.nuovi_comandi = func() -> SorgenteComandi: return Automatico.new()
	Sessione.partita_finita.connect(_un_altra.unbind(1))
	_un_altra()


## per la traccia al secondo: a che punto è la partita e dove si trova la camera
func stato() -> Dictionary:
	if Sessione.partita == null:
		return {}
	var c: Camera3D = _principale.get_viewport().get_camera_3d()
	return {"partita": partite, "partita_s": snappedf(Sessione.partita.passo_n / float(Engine.physics_ticks_per_second), 0.1),
		"quota": snappedf(c.global_position.y + Mondo.origine.y, 1.0) if c != null else null}


func _un_altra() -> void:
	in_gioco = false
	await _principale.vai(&"volo")
	partite += 1
	# chi gioca non può cadere: la battaglia finisce sempre allo stesso punto
	(Sessione.partita as Battaglia).proteggi(&"giocatore", INF, 0.6)
	var regia: Regia = _principale.attuale.get_node(^"Regia") as Regia
	regia.salta()
	for i: int in ASSESTA:
		await _principale.get_tree().process_frame
	in_gioco = true
