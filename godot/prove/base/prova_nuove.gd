extends Prova
## Le missioni che lo studio scrive col tasto «Nuova», una per obiettivo (laboratorio/nuova.mjs, esemplari `nuova_<obiettivo>.json`: la prova
## del laboratorio pretende che siano quelli di oggi). Qui il gioco vero le apre, le vola e controlla che si possano vincere e perdere.

const PASSI_AL_SECONDO: int = 60


func _apri(obiettivo: String) -> Battaglia:
	var testo: String = FileAccess.get_file_as_string("res://prove/base/nuova_%s.json" % obiettivo)
	var m: Dictionary = Bozza.leggi(testo)
	verifica(not m.is_empty(), "%s: la missione non si apre" % obiettivo)
	Bozza.apri(Bozza.testi(testo))
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


## vola fino a `secondi` di missione o finché è decisa; con `fatto` si ferma quando torna vero
func _vola(b: Battaglia, comandi: ComandiVolo, secondi: float, fatto: Callable = Callable()) -> void:
	for i: int in roundi(secondi * PASSI_AL_SECONDO):
		b.passo(comandi)
		b.eventi.clear()
		b.passo_n += 1
		if b.storia.esito != &"" or (fatto.is_valid() and fatto.call()):
			return


## una partita fatta tutta nella Regia (`partita_regia.json`): portata in un altro posto, con una nave nemica e un secondo obiettivo
## che serve per vincere. Le parole del secondo obiettivo sono quelle scritte lì
func prova_una_partita_con_due_obiettivi_si_vince_solo_con_tutti_e_due() -> void:
	var testo: String = FileAccess.get_file_as_string("res://prove/base/partita_regia.json")
	for prima_la_nave: bool in [false, true]:
		var m: Dictionary = Bozza.leggi(testo)
		verifica(not m.is_empty(), "la partita della Regia non si apre")
		Bozza.apri(Bozza.testi(testo), m)
		var b: Battaglia = Battaglia.new()
		b.prepara(m, 3)
		var motore: Dictionary = DatiAerei.leggi_json(Regole.FILE)["motore"]
		verifica(motore.keys().all(func(k: String) -> bool: return b.regole[k] == motore[k]), "non gioca col motore di tutti")
		uguale((m["obiettivi"] as Array).size(), 2, "gli obiettivi")
		uguale(Campagna.testo(StringName(m["obiettivi"][1]["testo"]), &"it"), "Affonda la nave nemica.", "le parole dell'obiettivo aggiunto")
		_aperta(b, "partita della Regia")
		if prima_la_nave:
			b.colpisci(StringName(m["navi"][0]["id"]), b.giocatore.id)
			b.colpisci(StringName(m["navi"][0]["id"]), b.giocatore.id)
		else:
			_nemici_giu(b)
		_vola(b, ComandiVolo.new(), 12.0)
		uguale(b.storia.esito, &"", "è vinta con un obiettivo solo")
		_nemici_giu(b)
		for volta: int in 3:
			if b.in_piedi(StringName(m["navi"][0]["id"])):
				b.colpisci(StringName(m["navi"][0]["id"]), b.giocatore.id)
		_vola(b, ComandiVolo.new(), 30.0)
		uguale(b.storia.esito, &"vittoria", "riusciti tutti e due non è vinta")
		Bozza.chiudi()
	var senza: Dictionary = JSON.parse_string(testo)
	(senza["testi"] as Dictionary).erase((senza["missione"]["obiettivi"] as Array)[1]["testo"])
	uguale(Bozza.leggi(JSON.stringify(senza)), {}, "un obiettivo aggiunto senza le sue parole si apre")


func _nemici_giu(b: Battaglia) -> void:
	for a: Aereo in b.aerei:
		if a.squadra != b.giocatore.squadra:
			a.vivo = false


## dopo cinque secondi a mani ferme la missione è ancora da decidere
func _aperta(b: Battaglia, obiettivo: String) -> void:
	_vola(b, ComandiVolo.new(), 5.0)
	verifica(b.giocatore.vivo and b.storia.esito == &"", "%s: si decide da sola nei primi secondi (%s)" % [obiettivo, b.storia.esito])


func prova_abbattendo_tutti_si_vince_in_cielo_in_scorta_e_in_difesa() -> void:
	for obiettivo: String in ["abbatti", "scorta", "nave", "campo"]:
		var b: Battaglia = _apri(obiettivo)
		_aperta(b, obiettivo)
		_nemici_giu(b)
		_vola(b, ComandiVolo.new(), 30.0)
		uguale(b.storia.esito, &"vittoria", "%s: abbattuti i nemici la missione non è vinta" % obiettivo)
		Bozza.chiudi()


func prova_chi_non_difende_perde_la_nave_e_l_aeroporto() -> void:
	for obiettivo: String in ["nave", "campo"]:
		var b: Battaglia = _apri(obiettivo)
		# senza il gregario: nessuno ferma chi attacca
		for a: Aereo in b.aerei:
			if a != b.giocatore and a.squadra == b.giocatore.squadra:
				a.vivo = false
		_vola(b, ComandiVolo.new(), 240.0)
		uguale(b.storia.esito, &"sconfitta", "%s: senza difesa non si perde" % obiettivo)
		# si è perso per ciò che si doveva difendere, non perché chi stava a guardare è caduto
		var caduti: int = 0
		for nome: String in (["nostra"] if obiettivo == "nave" else ["bersaglio_1", "bersaglio_2", "bersaglio_3"]):
			caduti += int(not b.in_piedi(StringName(nome)))
		verifica(caduti >= (1 if obiettivo == "nave" else 2), "%s: chi attacca non colpisce (%d a terra)" % [obiettivo, caduti])
		Bozza.chiudi()


## una bomba non basta (tiro.json «bombe_per_affondare»), e quella sprecata torna: la missione si può sempre vincere
func prova_la_nave_si_affonda_e_la_bomba_sprecata_torna() -> void:
	var b: Battaglia = _apri("affonda")
	_aperta(b, "affonda")
	_nemici_giu(b)
	var comandi: ComandiVolo = ComandiVolo.new()
	comandi.sgancio = true
	_vola(b, comandi, 1.0)
	comandi.sgancio = false
	uguale(b.giocatore.carico_rimasto, 0, "la bomba non è partita")
	var dopo: float = b.regole["ricarica_s"]
	_vola(b, comandi, dopo - 3.0)
	uguale(b.giocatore.carico_rimasto, 0, "la bomba è tornata troppo presto")
	_vola(b, comandi, 6.0)
	uguale(b.giocatore.carico_rimasto, 1, "la bomba sprecata non torna")
	uguale(b.storia.esito, &"", "si perde per una bomba sprecata")
	b.colpisci(&"bersaglio", b.giocatore.id)
	verifica(b.in_piedi(&"bersaglio"), "una bomba sola affonda la nave")
	b.colpisci(&"bersaglio", b.giocatore.id)
	_vola(b, ComandiVolo.new(), 30.0)
	uguale(b.storia.esito, &"vittoria", "affondata la nave la missione non è vinta")
	Bozza.chiudi()


func prova_distrutto_tutto_a_terra_si_vince() -> void:
	var b: Battaglia = _apri("terra")
	_aperta(b, "terra")
	_nemici_giu(b)
	for n: int in range(1, 5):
		var nome: StringName = StringName("bersaglio_%d" % n)
		for volta: int in 3:
			if b.in_piedi(nome):
				b.colpisci(nome, b.giocatore.id)
	_vola(b, ComandiVolo.new(), 30.0)
	uguale(b.storia.esito, &"vittoria", "distrutti i bersagli la missione non è vinta")
	Bozza.chiudi()


## come si gioca dal telefono: chi tiene il dito fermo si fa portare giù dal secondo pilota
func prova_col_dito_ci_si_posa_sulla_pista_e_sul_ponte() -> void:
	for obiettivo: String in ["atterra", "ponte"]:
		var b: Battaglia = _apri(obiettivo)
		var comandi: ComandiVolo = ComandiVolo.new()
		comandi.automatico = true
		comandi.manetta = b.giocatore.comandi.manetta
		_aperta(b, obiettivo)
		_vola(b, comandi, 240.0)
		uguale(b.storia.esito, &"vittoria", "%s: a mani ferme non ci si posa (vivo %s, a terra %s, quota %d)" % [obiettivo,
			b.giocatore.vivo, b.giocatore.a_terra, roundi(b.giocatore.pos.y)])
		Bozza.chiudi()
