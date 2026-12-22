extends RefCounted
## La tappa «danni» del collaudo (piano.json): spara sull'aereo di chi gioca, a gruppi e con qualche fotogramma in mezzo, e lascia bruciare
## il motore. Nella battaglia i colpi arrivano quando capita: qui fori e bruciature si aggiornano di sicuro più volte, e la foto è sempre quella.
## Il 22/12 sui telefoni con OpenGL i danni restavano fermi al primo colpo, e lo dicevano solo i simulatori dopo ore.

const COLPI: Array[Vector3] = [Vector3(-3.6, 0.2, 0.3), Vector3(-2.1, 0.2, 0.7), Vector3(1.8, 0.2, 0.5), Vector3(3.3, 0.2, 0.8), Vector3(0.0, 0.8, 1.6), Vector3(4.4, 0.2, 0.4)]
const PER_GRUPPO: int = 2
const FOTOGRAMMI: int = 3


func ferisci() -> void:
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var volo: ScenaVolo = (giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("danni: non si sta volando")
		return
	var effetti: Effetti = volo.pezzi[&"effetti"] as Effetti
	var a: Mezzo = Sessione.partita.giocatore
	for i: int in COLPI.size():
		var e: Evento = _evento(Evento.Tipo.COLPO_AEREO, a, COLPI[i])
		e.verso = a.assetto * Vector3(0.1, -0.9, -0.4).normalized()
		e.forza = 0.9 if i % 2 == 0 else 0.3
		effetti.evento(e)
		if i % PER_GRUPPO == PER_GRUPPO - 1:
			for f: int in FOTOGRAMMI:
				await giro.process_frame
	var fumo: Evento = _evento(Evento.Tipo.FUMO, a, Vector3(0.0, 0.3, -2.0))
	fumo.nome = &"nero"
	effetti.evento(fumo)
	if effetti.danni.quanti() == 0:
		push_error("danni: sei colpi sull'aereo e nessun segno")


static func _evento(tipo: Evento.Tipo, a: Mezzo, dove: Vector3) -> Evento:
	var e := Evento.new(tipo, a.pos + a.assetto * dove)
	e.chi = a.id
	e.vel = a.vel
	return e
