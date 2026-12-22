extends "res://prove/nucleo/base_battaglia.gd"
## La partita vera: volo libero, bersagli e bombe, contraerea, compiti, vocabolario degli inneschi, stesso seme = stessa partita,
## memoria che si libera. Le missioni intere stanno in prova_missioni_giocate.gd.

func prova_volo_libero_stesso_seme_stessa_partita() -> void:
	var esiti: Array[int] = []
	for giro: int in 2:
		var b: Battaglia = _apri({}, 7)
		var chi: PilotaFinto = PilotaFinto.new()
		var spari: int = _quanti(_vola(b, 70.0, chi), Evento.Tipo.SPARO)
		esiti.append(_impronta(b))
		if giro == 0:
			verifica(spari > 50, "si combatte: %d colpi" % spari)
	uguale(esiti[0], esiti[1], "stesso seme e stessi comandi, stessa partita")
	var altra: Battaglia = _apri({}, 8)
	_vola(altra, 70.0, PilotaFinto.new())
	verifica(_impronta(altra) != esiti[0], "un altro seme è un'altra partita")


func prova_la_memoria_si_libera() -> void:
	var b: Battaglia = _apri({}, 3)
	_vola(b, 20.0, PilotaFinto.new())
	var spie: Array[WeakRef] = [weakref(b)]
	for a: Aereo in b.aerei:
		spie.append(weakref(a))
		spie.append(weakref(a.pilota))
	b = null
	var rimasti: int = 0
	for s: WeakRef in spie:
		rimasti += 1 if s.get_ref() != null else 0
	uguale(rimasti, 0, "oggetti rimasti in memoria dopo una partita")


func prova_bombe_in_quota_e_in_picchiata_colpiscono() -> void:
	var bersagli: Array = [
		{"id": "deposito", "tipo": "deposito_carburante", "parte": "usa", "pos": [0, -9000], "rotta": 0, "raggio_m": 45, "bombe_per_cadere": 2, "brucia": "nero"},
		{"id": "comando", "tipo": "posto_comando", "parte": "usa", "pos": [3000, -9000], "rotta": 0, "raggio_m": 40, "bombe_per_cadere": 2, "brucia": "piccolo"},
	]
	var alti: Dictionary = _gruppo("alti", "b5n", "giappone", 3, [0, 3600, 3000], 0, {"tipo": "bombarda", "bersagli": ["deposito"], "aerei_per_bersaglio": 3, "separa_a_m": 6000,
		"errore_m": 15, "uscita": "casa"}, {"ruolo": "bombardiere", "carico": "bomba_800", "velocita": 72, "formazione": "chutai"})
	var picchiatori: Dictionary = _gruppo("giu", "d3a", "giappone", 3, [3000, 3900, 1000], 0, {"tipo": "picchiata", "bersagli": ["comando"], "aerei_per_bersaglio": 3, "separa_a_m": 4000,
		"sgancio_quota_m": 500, "intervallo_s": 4, "errore_m": 12, "uscita": "casa"}, {"ruolo": "bombardiere", "carico": "bomba_250", "velocita": 82, "formazione": "shotai"})
	var b: Battaglia = _apri(_missione([alti, picchiatori], {"bersagli": bersagli, "punti": {"casa": [0, 3000, 15000]}}))
	var minima: float = INF
	var scoppi: int = 0
	var a_segno: int = 0
	var sganci: int = 0
	for s: int in 260:
		for e: Evento in _vola(b, 1.0):
			if e.tipo == Evento.Tipo.SGANCIO:
				sganci += 1
			if e.tipo == Evento.Tipo.SCOPPIO_BOMBA:
				scoppi += 1
				a_segno += 1 if e.chi >= 0 else 0
		for a: Aereo in b.in_scena(&"giu"):
			minima = minf(minima, a.pos.y)
	uguale(sganci, 6, "sganci")
	uguale(scoppi, 6, "scoppi")
	nota("%d bombe su 6 a segno; quota minima dei picchiatori %.0f m" % [a_segno, minima])
	verifica(a_segno >= 4, "le bombe arrivano: %d su 6" % a_segno)
	verifica(not b.in_piedi(&"deposito") and not b.in_piedi(&"comando"), "i due bersagli cadono")
	verifica(minima > 20.0 and minima < 450.0, "i picchiatori si richiamano: minima %.0f m" % minima)
	uguale(b.vivi(&"giu") + b.vivi(&"alti"), 6, "nessuno si schianta da solo")
	uguale(b.attivi(&"giu") + b.attivi(&"alti"), 0, "il compito è finito per tutti")


func prova_contraerea() -> void:
	var batterie: Array = [
		{"id": "b1", "arma": "flak_76", "parte": "giappone", "pos": [0, -4000], "portata_m": 6000, "efficacia": 0.5},
		{"id": "b2", "arma": "mitragliere_25", "parte": "giappone", "pos": [300, -4000], "portata_m": 2000, "efficacia": 0.5},
	]
	var m: Dictionary = _missione([], {"contraerea": batterie, "inneschi": [
		{"id": "fuoco", "se": {"tipo": "tempo", "secondi": 5}, "allora": [{"tipo": "contraerea", "stato": "fuoco"}]},
		{"id": "tace", "se": {"tipo": "tempo", "secondi": 40}, "allora": [{"tipo": "contraerea", "stato": "tace", "elenco": ["b1", "b2"]}]}]})
	m["giocatore"]["pos"] = [0, 1200, 0]
	var b: Battaglia = _apri(m)
	uguale(_quanti(_vola(b, 4.9), Evento.Tipo.SPARO), 0, "tace finché un innesco non la accende")
	var e: Array[Evento] = _vola(b, 35.0)
	verifica(_quanti(e, Evento.Tipo.SCOPPIO_FLAK) >= 12, "scoppi in cielo: %d" % _quanti(e, Evento.Tipo.SCOPPIO_FLAK))
	verifica(_quanti(e, Evento.Tipo.SPARO, &"tipo99_2") > 40, "le mitragliere tirano: %d" % _quanti(e, Evento.Tipo.SPARO, &"tipo99_2"))
	verifica(b.giocatore.vivo and b.giocatore.salute < 1.0, "fa male ma non subito: salute %.2f" % b.giocatore.salute)
	_vola(b, 14.0)
	uguale(_quanti(_vola(b, 5.0), Evento.Tipo.SPARO), 0, "e poi tace")


func prova_inneschi_e_condizioni() -> void:
	var amici: Dictionary = _gruppo("rosso", "f4f", "usa", 2, [0, 3000, -200], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000]], "poi": "gira"}, {"formazione": "sezione"})
	var riserva: Dictionary = _gruppo("riserva", "a6m", "giappone", 3, [0, 3000, -4000], 180, {"tipo": "attacca", "gruppi": ["rosso"], "stile": "duello"}, {"in_attesa": true})
	var m: Dictionary = _missione([amici, riserva], {
		"inneschi": [
			{"id": "uno", "se": {"tipo": "tempo", "secondi": 2}, "allora": [{"tipo": "fase", "id": "lotta"}, {"tipo": "radio", "da": "rosso", "battuta": "x.prova"}]},
			{"id": "due", "se": {"tipo": "dopo", "innesco": "uno", "secondi": 3}, "allora": [{"tipo": "entra", "gruppo": "riserva"}, {"tipo": "proteggi", "gruppo": "rosso", "secondi": 40, "salute_minima": 0.4}]},
			{"id": "tre", "se": {"tipo": "tempo", "secondi": 60}, "allora": [{"tipo": "abbatti", "gruppo": "riserva", "quanti": 1, "paracadute": true}]},
			{"id": "eco", "se": {"tipo": "tempo", "secondi": 1}, "allora": [{"tipo": "strumenti", "spegni": ["radio"]}], "ripete_ogni_s": 2, "volte": 3},
		],
		"obiettivi": [{"id": "resta", "genere": "principale", "testo": "x.resta", "quando": {"tipo": "fase", "id": "lotta"},
			"riesce": {"tipo": "tutte", "di": [{"tipo": "tempo", "secondi": 50}, {"tipo": "vivi", "gruppo": "rosso", "almeno": 1}]}, "fallisce": {"tipo": "vivi", "gruppo": "rosso", "al_massimo": 0}}],
	})
	m["esito"]["vittoria"] = {"se": {"tipo": "obiettivo", "id": "resta", "stato": "riuscito"}, "attesa_s": 14}
	var b: Battaglia = _apri(m)
	uguale(b.aerei.size(), 3, "la riserva non è ancora in volo")
	var e: Array[Evento] = _vola(b, 4.0)
	uguale(_quanti(e, Evento.Tipo.FASE, &"lotta"), 1, "la fase comincia una volta")
	uguale(_quanti(e, Evento.Tipo.RADIO, &"x.prova"), 1, "la radio parla una volta")
	uguale(_quanti(e, Evento.Tipo.OBIETTIVO), 1, "l'obiettivo si apre")
	e.append_array(_vola(b, 2.0))
	uguale(b.aerei.size(), 6, "la riserva entra 3 s dopo")
	e.append_array(_vola(b, 38.0))
	uguale(b.vivi(&"rosso"), 2, "chi è protetto non cade")
	verifica(b.salute(&"rosso") >= 0.3, "salute dei protetti %.2f" % b.salute(&"rosso"))
	e.append_array(_vola(b, 18.0))
	uguale(_quanti(e, Evento.Tipo.STRUMENTO), 3, "un innesco che si ripete tre volte")
	verifica(b.esito == &"" and b.storia.esito == &"vittoria", "vinta, ma si vola ancora qualche secondo")
	e = _vola(b, 8.0)
	verifica(_quanti(e, Evento.Tipo.PARACADUTE) >= 1, "chi è abbattuto dalla storia si lancia")
	uguale(_quanti(e, Evento.Tipo.FINE, &"vittoria"), 1, "un solo FINE")
	verifica(b.finita and b.esito == &"vittoria", "partita finita: %s" % b.esito)


## nessuna condizione e nessuna azione delle missioni scritte resta senza qualcuno che la sappia leggere
func prova_il_motore_legge_tutte_le_missioni_giocabili() -> void:
	for id: StringName in AmbienteMissione.giocabili():
		var b: Battaglia = _apri(Campagna.missione(id))
		for i: Dictionary in b.storia.dati["inneschi"]:
			b.storia.vera(i["se"], b)
			for a: Dictionary in i["allora"]:
				if a["tipo"] != "abbatti" and a["tipo"] != "entra":
					b.storia._azione(a, 0, b)
		for o: Dictionary in b.storia.dati["obiettivi"]:
			for k: String in ["quando", "riesce", "fallisce"]:
				if o.has(k):
					b.storia.vera(o[k], b)
		for s: Dictionary in b.storia.dati["stelle"]:
			b.storia.vera(s["se"], b)
		b = _apri(Campagna.missione(id))
		_vola(b, 20.0)
		verifica(b.giocatore.vivo and b.vivi(&"giocatore") == 1, "%s parte" % id)


## fuori dall'area la radio richiama ogni 20 secondi; dopo un minuto la battaglia è abbandonata, se non era già decisa
func prova_chi_se_ne_va_ha_abbandonato() -> void:
	var m: Dictionary = _missione([], {"area": {"centro": [0, 0], "raggio_m": 2000, "tetto_m": 6500, "richiamo": "op3-m1.radio.torna"}})
	var b: Battaglia = _apri(m)
	var e: Array[Evento] = _vola(b, 55.0)
	verifica(not b.finita and Compiti.piano(b.giocatore.pos, Vector3.ZERO) > 2000.0, "fuori da mezzo minuto: si può ancora tornare")
	verifica(_quanti(e, Evento.Tipo.RADIO, &"op3-m1.radio.torna") >= 1, "e la radio lo richiama")
	b.giocatore.pos = Vector3(0.0, 3000.0, 0.0)
	_vola(b, 55.0)
	verifica(not b.finita, "chi rientra ricomincia da capo")
	_vola(b, 40.0)
	uguale([b.finita, b.esito], [true, &"abbandono"], "dopo un minuto fuori")
	b = _apri(m)
	b.storia.esito = &"vittoria"
	_vola(b, 100.0)
	uguale(b.storia.esito, &"vittoria", "a battaglia vinta si va dove si vuole")


func prova_urto_col_mare() -> void:
	var m: Dictionary = _missione([])
	m["giocatore"]["pos"] = [0, 60, 0]
	var b: Battaglia = _apri(m)
	var c: ComandiVolo = ComandiVolo.new()
	c.beccheggio = -1.0
	var e: Array[Evento] = []
	for i: int in 600:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		e.append_array(b.eventi)
	uguale(_quanti(e, Evento.Tipo.SCHIANTO_MARE), 1, "uno schianto solo")
	uguale(_quanti(e, Evento.Tipo.FINE, &"sconfitta"), 1, "e la partita finisce")
	verifica(b.aerei.has(b.giocatore), "l'aereo del giocatore resta per la camera")
	vicino(b.giocatore.pos.y, 0.0, 3.0, "fermo sull'acqua")


## il punto di ripresa: la copia va avanti identica all'originale, e l'originale non se ne accorge
func prova_istantanea_identica() -> void:
	var b: Battaglia = _apri(Campagna.missione(&"op3-m1"), 5)
	var chi: PilotaFinto = PilotaFinto.new()
	_vola(b, 75.0, chi)
	var t0: int = Time.get_ticks_usec()
	var c: Battaglia = b.istantanea() as Battaglia
	nota("ritratto di %d aerei e %d colpi in %.1f ms" % [b.aerei.size(), b.colpi.quanti, (Time.get_ticks_usec() - t0) * 0.001])
	uguale(_impronta(c), _impronta(b), "appena fatta è uguale")
	verifica(c.giocatore != b.giocatore and c.gruppi[&"kate"].membri[0] != b.gruppi[&"kate"].membri[0], "non condivide gli aerei")
	uguale(c.gruppi[&"giocatore"].membri[0] == c.giocatore, true, "i legami restano dentro la copia")
	_vola(b, 25.0)
	var fine: int = _impronta(b)
	_vola(c, 25.0)
	uguale(_impronta(c), fine, "stessi comandi, stesso seguito")
	uguale(c.storia.scattati, b.storia.scattati, "anche la storia")


## il carrello si muove col tempo del suo aereo: fino ad allora non è né fuori né dentro (op1-s1: le ruote giù fermano la contraerea amica)
func prova_condizioni_carrello_e_a_terra() -> void:
	var b: Battaglia = _apri(_missione([], {"punti": {"pista": [0, 0, 0]}}))
	var giu: Dictionary = {"tipo": "carrello", "chi": "giocatore", "giu": true}
	var su: Dictionary = {"tipo": "carrello", "chi": "giocatore", "giu": false}
	verifica(b.storia.vera(su, b) and not b.storia.vera(giu, b), "si parte con le ruote dentro")
	var c: ComandiVolo = ComandiVolo.new()
	c.carrello = true
	for i: int in int(b.giocatore.secondi_carrello * 60.0) - 60:
		b.passo(c)
	verifica(not b.storia.vera(giu, b), "un secondo prima si sta ancora muovendo")
	for i: int in 90:
		b.passo(c)
	verifica(b.storia.vera(giu, b) and not b.storia.vera(su, b), "poi è fuori e bloccato (%.3f, vivo %s)" % [b.giocatore.carrello, b.giocatore.vivo])
	c.carrello = false
	b.passo(c)
	verifica(not b.storia.vera(giu, b), "appena rientra non è più bloccato")
	var fermo: Dictionary = {"tipo": "a_terra", "chi": "giocatore", "dove": "pista"}
	var io: Aereo = b.giocatore
	verifica(not b.storia.vera(fermo, b), "in volo non è a terra")
	io.a_terra = true
	io.vel = Vector3.ZERO
	io.pos = Vector3(120.0, 0.0, -80.0)
	verifica(b.storia.vera(fermo, b), "fermo sulla pista")
	io.pos.x = 900.0
	verifica(not b.storia.vera(fermo, b), "fermo altrove non conta")
