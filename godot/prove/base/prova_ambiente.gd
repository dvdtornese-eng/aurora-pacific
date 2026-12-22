extends Prova
## L'ambiente di una missione: mappa, sole vero, mare aperto; e la terra della simulazione uguale a quella disegnata.

const MISSIONE: Dictionary = { "id": "x", "ambiente": { "mappa": "midway", "data": "1942-06-04", "fuso": -12, "lat": 28.2075, "lon": -177.35, "ora": 6.27, "livello": 0.2, "foschia": 0.15, "vento": [0, 0, 0] } }


func prova_ora_e_sole_veri() -> void:
	var prima: Vector2 = Mondo.vento
	AmbienteMissione.applica(MISSIONE)
	vicino(rad_to_deg(asin(Mondo.direzione_sole().y)), SoleVero.posizione(1942, 6, 4, 6.27, -12.0, 28.2075, -177.35).x, 0.3, "altezza del sole")
	uguale([Mondo.livello, Mondo.foschia], [0.2, 0.15], "tempo e foschia")
	uguale(Mondo.vento, prima, "vento zero: onde e nuvole tengono il loro")
	var senza: Dictionary = MISSIONE.duplicate(true)
	(senza["ambiente"] as Dictionary).erase("data")
	vicino(AmbienteMissione.ora(senza), 6.27, 1e-9, "senza data l'ora si usa com'è")


func prova_mappe() -> void:
	uguale(AmbienteMissione.mappa({}), "midway", "volo libero")
	uguale(AmbienteMissione.mappa({ "ambiente": { "mappa": "mare" } }), "", "mare aperto")
	for id: StringName in Campagna.giocabili():
		verifica((Campagna.missione(id)["ambiente"] as Dictionary).has("mappa"), "%s dichiara la mappa" % id)


func prova_solo_missioni_pronte() -> void:
	var pronte: Array[StringName] = AmbienteMissione.giocabili()
	verifica(pronte.has(&"op3-m1"), "c'è Midway")
	for id: StringName in Campagna.giocabili():
		var manca: PackedStringArray = AmbienteMissione.manca(Campagna.missione(id))
		uguale(pronte.has(id), manca.is_empty(), "%s nel menu solo se pronta" % id)
		if not manca.is_empty():
			nota("%s aspetta: %s" % [id, ", ".join(manca)])
	uguale(_manca({"gruppi": [{"tipo": "non-esiste"}]}), ["non-esiste"], "un nemico senza modello tiene la missione fuori dal menu")
	uguale(_manca({"gruppi": [{"tipo": "non-esiste"}], "ripiego_modelli": {"non-esiste": "a6m"}}), [], "a meno che un altro ne faccia le veci")
	uguale(_manca({"bersagli": [{"tipo": "non-esiste"}]}), ["non-esiste"], "niente bersagli invisibili")
	uguale(_manca({"bersagli": [{"tipo": "posto_comando"}, {"tipo": "flak_76"}]}), [], "edifici e armi a terra che ci sono")
	uguale(_manca({"formato": 99, "ambiente": {"mappa": "non-esiste"}}), ["formato 99", "mappa non-esiste"], "formato e mappa")


func _manca(pezzo: Dictionary) -> Array:
	var m: Dictionary = {"formato": 5, "ambiente": {"mappa": "mare"}, "giocatore": {"tipo": "f6f"}, "gruppi": []}
	m.merge(pezzo, true)
	return Array(AmbienteMissione.manca(m))


func prova_la_stessa_terra() -> void:
	var m: MondoSim = MondoSim.new()
	uguale(m.quota_suolo(1872.0, 75.0), 0.0, "senza mappa: mare")
	m.apri("midway")
	var isole: Isole = (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	isole.imposta_mappa("midway")
	radice.add_child(isole)
	var caso: Caso = Caso.new(3)
	var terra: int = 0
	var peggio: float = 0.0
	for i: int in 4000:
		var x: float = caso.tra(-4500.0, 3500.0)
		var z: float = caso.tra(-1800.0, 1800.0)
		var q: float = m.quota_suolo(x, z)
		terra += 1 if q > 0.5 else 0
		peggio = maxf(peggio, absf(q - maxf(isole.quota(x, z), 0.0)))
	verifica(terra > 200, "si trova la terra: %d punti su 4000" % terra)
	verifica(peggio < 1.6, "nucleo (8 m) e disegno (2 m) d'accordo: scarto massimo %.2f m" % peggio)
	for p: Dictionary in m.mappa["piste"]:
		vicino(m.quota_suolo(p["centro"][0], p["centro"][1]), p["quota"], 0.15, "pista %s" % p["nome"])
	m.apri("mare")
	uguale(m.quota_suolo(1872.0, 75.0), 0.0, "mare aperto")
	isole.queue_free()
