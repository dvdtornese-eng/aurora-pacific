extends Prova
## Davide, 24/12: «le navi nemiche o i nemici da terra si devono attivare per tempo a distanze predefinite e devono essere coerenti». Ogni
## nave e arma a terra nemica si vede sparare quando chi gioca è a tiro (3,6 km le armi leggere, 5,5 km i pezzi grossi), in ogni missione;
## chi è oltre tace. È il fuoco che si vede: chi fa danno resta quello deciso dalla missione.


func _partita(id: StringName = &"op3-s1") -> Battaglia:
	var m: Dictionary = Campagna.missione(id).duplicate(true)
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


func _nemiche(b: Battaglia) -> Array[Batteria]:
	var r: Array[Batteria] = []
	for x: Batteria in b.batterie:
		if x.squadra != b.giocatore.squadra:
			r.append(x)
	return r


## quante volte si vede sparare in tre secondi, con chi gioca a `metri` da `dove`
func _spari(b: Battaglia, dove: Vector3, metri: float) -> int:
	var prima: int = b.fuoco_bordo.sparati
	for i: int in int(3.0 / Partita.DT):
		b.giocatore.pos = dove + Vector3(metri, 300.0, 0.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
	return b.fuoco_bordo.sparati - prima


func prova_si_vede_sparare_alla_sua_distanza_anche_se_la_missione_tace() -> void:
	uguale([Batteria.LEGGERE_M, Batteria.PESANTI_M], [3600.0, 5500.0], "le due distanze, uguali in tutte le missioni")
	var b: Battaglia = _partita()
	var nemiche: Array[Batteria] = _nemiche(b)
	verifica(not nemiche.is_empty(), "la missione ha pezzi nemici")
	for x: Batteria in nemiche:
		x.accesa = false
		verifica(FuocoDiBordo.apre(b, x), "%s: si vede sparare anche se non è ancora accesa" % x.nome)
	var nave: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and (nave == null or n.pos.x > nave.pos.x):
			nave = n
	uguale(_spari(b, nave.pos, 60000.0), 0, "da lontano non spara nessuno")
	verifica(_spari(b, nave.pos, 1500.0) > 0, "a tiro spara")
	verifica(nemiche.all(func(x: Batteria) -> bool: return not x.accesa), "e nessun pezzo che fa danno si è acceso da solo")


func prova_il_cessato_allarme_e_la_sorpresa() -> void:
	var b: Battaglia = _partita()
	var x: Batteria = _nemiche(b)[0]
	x.accesa = false
	x.fermata = true
	verifica(not FuocoDiBordo.apre(b, x), "zittita dalla missione: tace")
	x.fermata = false
	b.sorpresa = true
	verifica(not FuocoDiBordo.apre(b, x), "di sorpresa: il nemico non lo sa ancora")
	b.sorpresa = false
	verifica(FuocoDiBordo.apre(b, x), "dato l'allarme, a tiro spara")
	for nome: StringName in [&"op1-g1", &"op1-g2"]:
		verifica(_partita(nome).sorpresa, "%s è un attacco a sorpresa" % nome)


## le navi senza pezzi di missione non aspettano più: aprono appena lui è a portata, e tacciono oltre
func prova_ogni_nave_nemica_a_tiro_spara() -> void:
	var b: Battaglia = _partita()
	for k: int in range(b.batterie.size() - 1, -1, -1):
		if b.batterie[k].a_bordo != null:
			b.batterie.remove_at(k)
	var nave: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and (nave == null or n.pos.x > nave.pos.x):
			nave = n
	for caso_: Array in [[60000.0, false], [1500.0, true]]:
		var prima: int = b.fuoco_bordo.sparati
		for i: int in int(3.0 / Partita.DT):
			b.giocatore.pos = nave.pos + Vector3(caso_[0], 250.0, 0.0)
			b.eventi.clear()
			b.fuoco_bordo.passo(Partita.DT, b)
			b.passo_n += 1
		verifica((b.fuoco_bordo.sparati > prima) == caso_[1], "a %d m: %s" % [caso_[0], "spara" if caso_[1] else "tace"])
