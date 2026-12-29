extends "res://prove/nucleo/base_battaglia.gd"
## La mano finta contro una nave (mano.gd). Il 28/12 op1-m2 col pollice finto si perdeva quasi sempre, e la colpa era sua: con le bombe appese
## girava per due minuti attorno al trasporto senza mai allargarsi, oppure scendeva fino a finirci contro.

const Mano := preload("res://prove/giocate/mano.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")


func _segno(specie: int, p: Vector2, dist: float) -> Dictionary:
	return {"specie": specie, "id": 9, "p": p, "dist": dist, "acceso": false, "angolo": 0.0, "nave": true}


## quello che la mano vede: la bomba appesa (il mirino di caduta) e i segni dati
func _visto(segni: Array, quota: float) -> Dictionary:
	return {"cieco": false, "segni": segni, "mira": Vector2(420, 190), "su": false, "fuoco": false, "traguardo": false, "quota": quota, "basso": quota < 100.0, "carico": true,
		"caduta": {"siluro": false, "buono": true, "a_segno": false, "bordo": false, "p": Vector2(420, 260), "porta": Vector2.INF}}


func _con_hud(che: Callable) -> void:
	var hud: HudVolo = (load("res://interfaccia/hud/hud.tscn") as PackedScene).instantiate() as HudVolo
	var radice: Window = (Engine.get_main_loop() as SceneTree).root
	radice.add_child(hud)
	var mano: Mano = Mano.new(1)
	mano.hud = hud
	che.call(mano)
	radice.remove_child(hud)
	hud.free()


func _nemica(dist: float, p: Vector2 = Vector2(420, 330)) -> Array:
	return [_segno(Segni.Specie.OBIETTIVO, p, dist), _segno(Segni.Specie.RIQUADRO, p, dist)]


func prova_passata_la_nave_ci_si_allarga_anche_con_le_bombe() -> void:
	_con_hud(func(mano: Mano) -> void:
		mano._decidi(_visto(_nemica(500.0), 300.0), 0.033)
		var leva: Vector2 = mano._decidi(_visto([_segno(Segni.Specie.OBIETTIVO_FUORI, Vector2(800, 190), 0.0)], 300.0), 0.033)
		uguale(mano.guida, &"si_allarga", "la nave è uscita dallo schermo: si tira dritto e poi si torna")
		uguale(leva, Vector2.ZERO, "tirando dritto il pollice sta fermo"))


## il pollice su e giù al primo sguardo (una mano nuova ogni volta: chi ha già guardato smorza il movimento): positivo = giù
func _picchia(segni: Array, quota: float) -> float:
	var v: Array[float] = [0.0]
	_con_hud(func(mano: Mano) -> void: v[0] = mano._decidi(_visto(segni, quota), 0.033).y)
	return v[0]


func prova_addosso_alla_nave_si_richiama() -> void:
	verifica(_picchia(_nemica(1500.0), 600.0) > 0.0, "da lontano e alti si picchia")
	verifica(_picchia(_nemica(150.0), 30.0) < 0.0, "a 30 m, con la nave sotto, si tira su")
	verifica(_picchia(_nemica(250.0), 120.0) < 0.0, "a 250 m dalla nave si smette di picchiare")
	verifica(_picchia([_segno(Segni.Specie.PUNTO, Vector2(420, 330), 450.0)], 30.0) < 0.0, "anche se la nave è solo un puntino")
	verifica(_picchia([_segno(Segni.Specie.OBIETTIVO, Vector2(420, 330), 150.0)], 30.0) > 0.0, "una nave amica non ha il riquadro: per appontare si scende")


## op2-s1: il rapporto si lascia passando sopra la nostra portaerei. La mano puntava il ponte, l'aereo si metteva da sé per posarsi e finiva
## contro l'isola subito dopo la consegna
func prova_dove_non_ci_si_posa_una_nave_amica_si_passa_alta() -> void:
	_con_hud(func(mano: Mano) -> void:
		mano.sorvola = 70.0
		var visto: Dictionary = _visto([_segno(Segni.Specie.OBIETTIVO, Vector2(420, 330), 150.0)], 30.0)
		visto.erase("caduta")                             # il ricognitore non ha bombe
		visto["carico"] = false
		var leva: Vector2 = mano._decidi(visto, 0.033)
		verifica(leva.y < 0.0, "a 30 m dal mare si tira su: %.0f" % leva.y))
