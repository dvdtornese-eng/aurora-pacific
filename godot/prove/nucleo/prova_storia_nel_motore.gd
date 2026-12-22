extends "res://prove/nucleo/base_battaglia.gd"
## I difetti usciti giocando nel motore vero gli stessi copioni della prova a secco (prove/campagna/gioca_vero): qui restano fermi.


func _nave(id: String, tipo: String, classe: String, parte: String, pos: Array, rotta: float, nodi: float) -> Dictionary:
	return {"id": id, "tipo": tipo, "classe": classe, "parte": parte, "pos": pos, "rotta": rotta, "nodi": nodi, "compito": {"tipo": "naviga", "schiva_m": 0}}


## op1-s2: la portaerei colpita dalla storia era persa, ma la condizione che conta i colpi non lo sapeva e la missione non finiva mai
func prova_cio_che_fa_la_storia_conta_per_la_storia() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 9000], 90, 20)], "inneschi": [
		{"id": "scoppi", "se": {"tipo": "tempo", "secondi": 1}, "allora": [{"tipo": "colpisci", "bersaglio": "cv", "colpi": 3}]},
		{"id": "contati", "se": {"tipo": "evento", "evento": "NAVE_COLPITA", "chi": "cv", "almeno": 3}, "allora": [{"tipo": "fase", "id": "contati"}]}]}))
	uguale(_quanti(_vola(b, 3.0), Evento.Tipo.FASE, &"contati"), 1, "tre colpi della storia sono tre colpi")


## op2-s2: sparare a un ricognitore amico non costava la stella finché non cadeva. Il formato dice che «evento» conta gli spari su amici, ma la
## storia i colpi sugli aerei non li sentiva. Di quelli che nessuna condizione aspetta più non si tiene niente: in una mischia sono centinaia
func prova_i_colpi_su_un_aereo_si_contano() -> void:
	var conta: Callable = func(chi: String, n: int) -> Dictionary: return {"tipo": "evento", "evento": "COLPO_AEREO", "chi": chi, "da": "giocatore", "almeno": n}
	var b: Battaglia = _apri(_missione([_gruppo("amico", "sbd", "usa", 1, [0, 3000, -4000], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000]], "poi": "avanti"})], {"inneschi": [
		{"id": "uno", "se": conta.call("amico", 1), "allora": []}, {"id": "tre", "se": conta.call("amico", 3), "allora": []},
		{"id": "nessuno", "se": conta.call("giocatore", 1), "allora": []}]}))
	for i: int in 40:
		if i in [6, 20]:
			verifica(b.storia.scattati.has("uno") == (i == 20) and not b.storia.scattati.has("tre"), "prima dei colpi niente, al primo il primo")
		if i > 6 and i < 12 or i > 20:
			var e: Evento = b.evento(Evento.Tipo.COLPO_AEREO, Vector3.ZERO, b.primo_di(&"amico").id, b.giocatore.id if i < 8 or i > 20 else -1)
			b.storia.ascolta(e, b)
		_vola(b, 0.1)
	verifica(b.storia.scattati.has("tre") and not b.storia.scattati.has("nessuno"), "al terzo il secondo; un colpo su un altro non conta")
	uguale(b.storia.successi.size(), 3, "e poi non se ne tiene più nota")


## op1-s2: il bombardiere che punta il ponte restava a girare in tondo, poi finiva in mare
func prova_segui_una_nave() -> void:
	# di spalle, e poi (op1-m4) già accanto alla nave e di fianco: le girava intorno per sempre senza mai puntarla
	for via: Array in [["di spalle", [-3500, 700, 6000], 250], ["di fianco", [1500, 900, 9000], 0]]:
		_arriva_sul_ponte(via[0], via[1], via[2])


func _arriva_sul_ponte(come: String, da: Array, rotta: float) -> void:
	var g: Dictionary = _gruppo("nell", "g3m", "giappone", 1, da, rotta, {"tipo": "segui", "capo": "cv", "scarto": [0, 0, 12]}, {"ruolo": "bombardiere", "formazione": "colonna"})
	var b: Battaglia = _apri(_missione([g], {"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 9000], 90, 25)]}))
	var vicini: float = INF
	for i: int in 280:
		_vola(b, 0.5)
		if b.attivi(&"nell") == 0:
			break
		var a: Aereo = b.primo_di(&"nell")
		if a.pos.y > 4.0:
			vicini = minf(vicini, (a.pos - b.luogo(&"cv")).length())
	verifica(vicini < 150.0, "arriva sul ponte partendo %s (%.0f m)" % [come, vicini])


## op4-s2: la stessa condizione a tempo scritta in due inneschi si contava due volte, e tre secondi ne duravano uno e mezzo
func prova_una_condizione_scritta_due_volte_conta_una_volta() -> void:
	var vista: Dictionary = {"tipo": "osservato", "cosa": "cv", "entro_m": 20000, "secondi": 4}
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 9000], 0, 0)],
		"inneschi": [{"id": "uno", "se": vista, "allora": []}, {"id": "due", "se": vista.duplicate(true), "allora": []}]}))
	b.giocatore.pos = b.luogo(&"cv") + Vector3(0.0, 300.0, 6000.0)
	b.giocatore.assetto = Quaternion.IDENTITY
	b.giocatore.vel = Vector3(0.0, 0.0, -110.0)
	_vola(b, 3.0)
	verifica(not b.storia.scattati.has("uno"), "a tre secondi non è ancora scattata")
	_vola(b, 3.0)
	vicino(b.storia.scattati.get("uno", 0.0), 4.0, 0.6, "scatta a quattro")


## op1-m2: chi è già tornato a casa vivo doveva parlare e taceva; tace solo chi è caduto
func prova_parla_chi_e_uscito_vivo() -> void:
	var va: Dictionary = {"tipo": "rotta", "punti": [[0, 3000, 11600]], "poi": "esci"}
	var radio: Array = [{"tipo": "radio", "da": "rosso", "battuta": "x.casa"}]
	var m: Dictionary = _missione([_gruppo("rosso", "f4f", "usa", 1, [0, 3000, 11000], 180, va, {"formazione": "colonna"})],
		{"inneschi": [{"id": "casa", "se": {"tipo": "tempo", "secondi": 60}, "allora": radio}]})
	var b: Battaglia = _apri(m)
	var e: Array[Evento] = _vola(b, 62.0)
	verifica(b.in_scena(&"rosso").is_empty() and b.vivi(&"rosso") == 1, "è uscito di scena, vivo")
	uguale(_quanti(e, Evento.Tipo.RADIO, &"x.casa"), 1, "e la sua voce si sente")
	b = _apri(m)
	b.primo_di(&"rosso").vivo = false
	uguale(_quanti(_vola(b, 62.0), Evento.Tipo.RADIO, &"x.casa"), 0, "chi è caduto no")


## la bomba del giocatore lasciata quasi giusta colpisce, come quella dei compagni; una sbagliata resta sbagliata
func prova_aiuto_alla_bomba() -> void:
	for caso_: Array in [["medio", 24.0, 1], ["medio", 70.0, 0], ["difficile", 40.0, 0]]:
		var m: Dictionary = _missione([], {"navi": [_nave("x", "kongomaru", "trasporto", "giappone", [0, 0, 6000], 0, 0)]})
		m["difficolta"] = caso_[0]
		var b: Battaglia = _apri(m)
		var n: Nave = b.per_nave[&"x"]
		var io: Aereo = b.giocatore
		io.vel = Vector3(0.0, 0.0, 80.0)
		io.pos = Vector3(n.pos.x + float(caso_[1]), 600.0, n.pos.z - 80.0 * Ordigno.tempo_di_caduta(600.0, 0.0))
		b._carichi[io.id] = [&"bomba_500"]
		io.carico_rimasto = 1
		b._molla(io, &"giocatore", null, b._aiuta_la_bomba())
		uguale(_quanti(_vola(b, 14.0), Evento.Tipo.NAVE_COLPITA), caso_[2], "%s, %.0f m di lato" % [caso_[0], caso_[1]])


## op1-m4: chi doveva sbagliare di 900 metri metteva tre bombe sulla nave, perché la correzione del puntatore si mangiava l'errore
func prova_chi_mira_male_sbaglia() -> void:
	for caso_: Array in [[40, 0, 60], [900, 300, 900]]:
		var compito: Dictionary = {"tipo": "bombarda", "bersagli": ["cv"], "aerei_per_bersaglio": 1, "separa_a_m": 0, "errore_m": caso_[0], "uscita": "via"}
		var lontano: float = 0.0
		var quante: int = 0
		for seme: int in range(1, 9):
			var b: Battaglia = _apri(_missione([_gruppo("uno", "g4m", "giappone", 1, [0, 3000, -4500], 180, compito, {"velocita": 87, "carico": "bombe_250_250"})],
				{"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 0], 180, 0)], "punti": {"via": [0, 3000, 9000]}}), seme)
			for e: Evento in _vola(b, 58.0):
				if e.tipo == Evento.Tipo.SCOPPIO_BOMBA:
					lontano += Compiti.piano(e.pos, b.luogo(&"cv"))
					quante += 1
		uguale(quante, 16, "tutte le bombe arrivano giù")
		lontano /= maxf(quante, 1.0)
		verifica(lontano > float(caso_[1]) and lontano < float(caso_[2]), "errore %d m: in media cadono a %.0f m dalla nave" % [caso_[0], lontano])


## op1-s2, op1-m4: un aereo che toccava il mare restava vivo, fermo sull'acqua, e la missione aspettava lui per sempre
func prova_chi_tocca_il_mare_cade() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("basso", "b5n", "giappone", 1, [0, 0.5, 5000], 180, {"tipo": "rotta", "punti": [[0, 300, 9000]], "poi": "avanti"}, {"velocita": 80})]))
	var e: Array[Evento] = _vola(b, 1.0)
	uguale(b.vivi(&"basso"), 0, "non è più vivo")
	uguale(_quanti(e, Evento.Tipo.SCHIANTO_MARE), 1, "e lo schianto si vede")


## op1-g2: una formazione in planata scendeva di 12 metri ogni 100 qualunque cosa dicesse la missione, e per bombardare risaliva alla quota di partenza
func prova_scende_in_planata_e_bombarda_da_basso() -> void:
	var quote: Array[float] = []
	for in_piu: Dictionary in [{}, {"discesa": 0.3}]:
		var va: Dictionary = {"tipo": "rotta", "punti": [[0, 1000, 4000]], "poi": "avanti"}
		va.merge(in_piu)
		var b: Battaglia = _apri(_missione([_gruppo("betty", "g4m", "giappone", 3, [3000, 3000, 9000], 0, va, {"ruolo": "bombardiere"})]))
		_vola(b, 50.0)
		quote.append(b.primo_di(&"betty").pos.y)
	verifica(quote[0] > 2350.0, "senza «discesa» scende piano come prima (%.0f m)" % quote[0])
	verifica(quote[1] < 2100.0, "con «discesa» scende in planata (%.0f m)" % quote[1])
	for quota: float in [0.0, 500.0]:
		var bomba: Dictionary = {"tipo": "bombarda", "bersagli": ["cv"], "aerei_per_bersaglio": 3, "separa_a_m": 2500, "errore_m": 20, "uscita": "via"}
		if quota > 0.0:
			bomba["quota_m"] = quota
		var g: Dictionary = _gruppo("betty", "g4m", "giappone", 3, [0, 800, 7000], 0, bomba, {"ruolo": "bombardiere", "carico": "bomba_250"})
		var b: Battaglia = _apri(_missione([g], {"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 0], 90, 0)], "punti": {"via": [0, 500, -9000]}}))
		var lasciate: Array[Evento] = _vola(b, 100.0).filter(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.SGANCIO)
		verifica(lasciate.size() == 3, "sganciano tutti e tre (%d)" % lasciate.size())
		for e: Evento in lasciate:
			vicino(e.pos.y, quota if quota > 0.0 else 800.0, 90.0, "a che quota sganciano")


## op4-g1: quel giorno le bombe caddero corte e non colpirono nessuna nave; con il solo errore di mira una partita su cinque ne prendeva una
func prova_le_bombe_corte_non_prendono_la_nave() -> void:
	var bomba: Dictionary = {"tipo": "bombarda", "bersagli": ["cv"], "aerei_per_bersaglio": 8, "separa_a_m": 0, "errore_m": 320, "corte_m": 700, "uscita": "via"}
	for seme: int in range(1, 7):
		var g: Dictionary = _gruppo("betty", "g4m", "giappone", 8, [0, 3000, 5000], 0, bomba, {"ruolo": "bombardiere", "carico": "bombe_250_250", "formazione": "chutai"})
		var b: Battaglia = _apri(_missione([g], {"navi": [_nave("cv", "enterprise", "portaerei", "usa", [0, 0, 0], 90, 0)], "punti": {"via": [0, 3000, -9000]}}), seme)
		var scoppi: Array[Evento] = _vola(b, 75.0).filter(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.SCOPPIO_BOMBA)
		uguale(scoppi.size(), 16, "arrivano giù tutte")
		uguale(b.per_nave[&"cv"].bombe, 0, "la nave non è toccata, seme %d" % seme)
		var media: float = 0.0
		for e: Evento in scoppi:
			media += e.pos.z / scoppi.size()
		verifica(media > 400.0 and media < 1000.0, "cadono prima, dalla parte da cui arrivano (%.0f m)" % media)


## op4-g1: un bombardiere con un motore fermo correva quanto il giocatore, e non c'era niente da aspettare
func prova_con_un_motore_solo_non_tiene_il_passo() -> void:
	for fermo: bool in [false, true]:
		var g: Dictionary = _gruppo("zoppo", "g4m", "giappone", 1, [200, 3000, 0], 0, {"tipo": "rotta", "punti": [[200, 3000, -30000]], "poi": "avanti"}, {"ruolo": "bombardiere", "velocita": 63})
		var m: Dictionary = _missione([g])
		m["giocatore"]["parte"] = "giappone"
		m["giocatore"]["tipo"] = "a6m"
		var b: Battaglia = _apri(m)
		if fermo:
			b.pianta(&"zoppo")
		_vola(b, 20.0)
		var lui: Aereo = b.primo_di(&"zoppo")
		if fermo:
			vicino(lui.vel.length(), 63.0, 4.0, "va come può, il giocatore vola a %.0f m/s" % b.giocatore.vel.length())
			vicino(lui.pos.y, 3000.0, 60.0, "e non picchia per scappare")
		else:
			verifica(lui.vel.length() > 72.0, "sano regola il passo sul giocatore (%.0f m/s)" % lui.vel.length())
