extends Prova
## Le interfacce fra le parti (CONTRATTI.md) provate sulla base vera: passo, eventi, origine mobile, replay, impostazioni.


func _vola(passi: int) -> PartitaFinta:
	var p: PartitaFinta = PartitaFinta.new()
	Sessione.inizia(p, {}, 7, ComandiFinti.new())
	for i: int in passi:
		Sessione.un_passo()
	return p


func prova_eventi_in_ordine() -> void:
	var visti: Array[int] = []
	var ascolta: Callable = func(e: Evento) -> void: visti.append(e.passo * 100 + e.tipo)
	Sessione.evento.connect(ascolta)
	_vola(61)
	Sessione.evento.disconnect(ascolta)
	uguale(visti.size(), 8, "7 spari e un abbattuto in 61 passi")
	var ordinati: Array[int] = visti.duplicate()
	ordinati.sort()
	verifica(visti == ordinati, "gli eventi arrivano nell'ordine dei passi")


func prova_scena_segue_l_origine() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	Mondo.metti_origine(Vector3.ZERO)
	var salti: Array[Vector3] = []
	var ascolta: Callable = func(d: Vector3) -> void: salti.append(d)
	Mondo.origine_spostata.connect(ascolta)
	var p: PartitaFinta = _vola(0)
	uguale(s.viste.size(), 3, "una vista per aereo")
	var peggio: float = 0.0
	var distacco: float = 0.0
	for i: int in 60 * 40:   # 40 s a 180 m/s: 7,2 km, l'origine deve spostarsi almeno una volta in volo
		Sessione.un_passo()
		if i % 6 == 0:
			s._process(0.1)
			var v: VistaMezzo = s.viste[p.giocatore.id]
			peggio = maxf(peggio, maxf(absf(v.global_position.x), absf(v.global_position.z)))
			distacco = maxf(distacco, (v.global_position - Mondo.in_scena(v.position)).length())
	Mondo.origine_spostata.disconnect(ascolta)
	verifica(salti.size() >= 2, "l'origine si è spostata alla partenza e in volo (%d volte)" % salti.size())
	verifica(peggio <= Mondo.SCATTO_ORIGINE + 200.0, "l'aereo resta vicino allo zero della scena (%.0f m)" % peggio)
	vicino(distacco, 0.0, 0.01, "posizione in scena = posizione vera meno origine")
	uguale(s.viste.size(), 2, "l'aereo abbattuto e tolto dalla partita sparisce dalla scena")
	verifica(s.regia.camera.global_position.distance_to(s.viste[1].global_position) < 40.0, "la camera è rimasta con l'aereo dopo lo spostamento")
	nota("origine spostata %d volte, distanza massima dallo zero %.0f m" % [salti.size(), peggio])
	Mondo.metti_origine(Vector3.ZERO)


func prova_replay_identico() -> void:
	var p: PartitaFinta = _vola(300)
	var fine: Vector3 = p.giocatore.pos
	var r: Registrazione = Sessione.registrazione
	uguale(r.passi(), 300, "un comando registrato per passo")
	var q: PartitaFinta = PartitaFinta.new()
	verifica(Sessione.rivedi(q, {}, r), "il replay parte")
	for i: int in 320:
		Sessione.un_passo()
	uguale(q.passo_n, 300, "il replay si ferma alla fine della registrazione")
	verifica(q.giocatore.pos == fine, "stessa posizione finale, bit per bit (%s, %s)" % [q.giocatore.pos, fine])
	r.regole = Partita.VERSIONE_REGOLE + 1
	verifica(not Sessione.rivedi(PartitaFinta.new(), {}, r), "un replay di altre regole viene rifiutato")


func prova_registrazione_conserva_i_comandi() -> void:
	var r: Registrazione = Registrazione.new()
	var dati: ComandiVolo = ComandiVolo.new()
	for passo: int in 12:
		ComandiFinti.new().leggi(dati, passo)
		dati.imbardata = -1.0 + passo * 0.17
		dati.emergenza = passo % 2 == 0
		dati.carrello = passo > 6
		r.aggiungi(dati)
		var letti: ComandiVolo = ComandiVolo.new()
		r.leggi(passo, letti)
		for campo: Dictionary in dati.get_property_list():
			if campo["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				verifica(dati.get(campo["name"]) == letti.get(campo["name"]), "%s al passo %d: %s, riletto %s" % [campo["name"], passo, dati.get(campo["name"]), letti.get(campo["name"])])


func prova_profili_grafici() -> void:
	for nome: String in ["ultra", "high", "medium", "low", "mobile"]:
		var p: ProfiloGrafico = load("res://profili/%s.tres" % nome) as ProfiloGrafico
		verifica(p != null and p.nome == StringName(nome), "profilo %s" % nome)
		verifica(p != null and p.renderer in [&"forward_plus", &"mobile"], "renderer del profilo %s" % nome)


func prova_impostazioni() -> void:
	var cambi: Array[StringName] = []
	var ascolta: Callable = func(_g: StringName, c: StringName) -> void: cambi.append(c)
	Impostazioni.cambiata.connect(ascolta)
	Impostazioni.scrivi("audio/musica", 0.25)
	Impostazioni.scrivi("audio/musica", 0.25)
	Impostazioni.cambiata.disconnect(ascolta)
	uguale(Impostazioni.leggi("audio/musica"), 0.25, "valore riletto")
	uguale(cambi.size(), 1, "un avviso solo se il valore cambia davvero")
	Impostazioni.scrivi("audio/musica", Impostazioni.PARTENZA["audio/musica"])
