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


func prova_la_nave_si_affonda_e_con_la_bomba_sprecata_si_perde() -> void:
	var b: Battaglia = _apri("affonda")
	_aperta(b, "affonda")
	_nemici_giu(b)
	b.colpisci(&"bersaglio", b.giocatore.id)
	_vola(b, ComandiVolo.new(), 30.0)
	uguale(b.storia.esito, &"vittoria", "affondata la nave la missione non è vinta")
	Bozza.chiudi()
	b = _apri("affonda")
	_aperta(b, "affonda")
	_nemici_giu(b)
	var comandi: ComandiVolo = ComandiVolo.new()
	comandi.sgancio = true
	_vola(b, comandi, 2.0)
	comandi.sgancio = false
	_vola(b, comandi, 60.0)
	uguale(b.storia.esito, &"sconfitta", "sganciata l'unica bomba a vuoto la missione resta aperta per sempre")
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
