extends SorgenteComandi
## La tappa «folla» del collaudo (piano.json): porta avanti la partita vera fino al momento più affollato, con il pilota finto
## ai comandi di chi gioca. Così foto e misure sono sempre dello stesso istante della stessa battaglia.

const PER_FOTOGRAMMA: int = 60       ## passi di simulazione per fotogramma: gli effetti nascono e muoiono pochi alla volta

var _pilota: PilotaFinto = PilotaFinto.new()


func leggi(c: ComandiVolo, _passo: int) -> void:
	_pilota.comandi = c
	_pilota.decidi(Sessione.partita as Battaglia)


## vola per `secondi` di partita senza disegnare il mondo, poi restituisce i comandi a chi gioca (così l'HUD li mostra).
## Chi gioca non può cadere: la foto ha sempre lo stesso aereo. I filmati si saltano: tengono fermi i comandi
func avanti(secondi: float) -> void:
	(Sessione.partita as Battaglia).proteggi(&"giocatore", INF, 0.6)
	var vera: SorgenteComandi = Sessione.sorgente
	Sessione.sorgente = self
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var spento: bool = giro.root.disable_3d
	giro.root.disable_3d = true
	var regia: Regia = (giro.current_scene as Principale).attuale.get_node(^"Regia") as Regia
	for i: int in int(secondi * Engine.physics_ticks_per_second):
		regia.salta()
		Sessione.un_passo()
		if i % PER_FOTOGRAMMA == PER_FOTOGRAMMA - 1:
			await giro.process_frame
	regia.salta()
	Sessione.sorgente = vera
	giro.root.disable_3d = spento
