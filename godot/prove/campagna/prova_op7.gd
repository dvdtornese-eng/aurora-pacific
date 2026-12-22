extends "res://prove/nucleo/base_giocate.gd"
## Operazione 7, dalle Gilbert a Truk: ogni missione giocata col suo copione (prove/campagna/piloti/op7-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")


## chi scende a guardare contro la luce trova la fila e salva l'Independence; chi vola dritto no (7 su 8 e 0 su 8 il 22/12)
func prova_ombre_nel_tramonto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m1")
	verifica(b.storia.scattati.has(&"visti"), "la fila è stata trovata contro la luce")
	verifica(b.storia.scattati.has(&"dal_buio"), "sono arrivati anche quelli dal lato buio")


## chi mitraglia il cacciatorpediniere e poi copre l'idrovolante salva il pilota; chi vola dritto no (14 su 16 e 0 su 8 il 22/12)
func prova_grandine_su_truk() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m4")
	verifica(b.storia.scattati.has(&"vira"), "il cacciatorpediniere ha virato sotto le mitragliatrici")
	vicino(angle_difference(b.per_nave[&"fumizuki"].rotta, deg_to_rad(60.0)), 0.0, 0.1, "e si allontana sulla rotta nuova")
	verifica(b.per_nave[&"kingfisher"].nodi < 1.0, "l'idrovolante si è fermato accanto al pilota")


## chi spara per primo e brucia i caccia col motore acceso lascia dormire il campo; chi vola dritto no (14 su 16 e 0 su 8 il 22/12)
func prova_alba_su_roi() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m3")
	verifica(b.storia.scattati.has(&"rullano"), "due Zero decollano comunque")
	verifica(b.storia.scattati.has(&"motore"), "il capo resta senza motore")
	verifica(b.vivi(&"capo") == 1, "e il capo arriva in fondo")


## chi arriva addosso agli Hellcat in tempo fa decollare i compagni, e i compagni salvi coprono i prossimi; chi vola dritto li perde tutti
func prova_sveglia_a_truk() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-g2")
	verifica(b.storia.scattati.has(&"rotti_1"), "la prima coppia molla")
	verifica(b.storia.scattati.has(&"ci_pensano"), "i compagni salvi si occupano del Cinque")
	var in_volo: int = 0
	for i: int in range(1, 6):
		in_volo += b.vivi(StringName("parte_%d" % i))
	verifica(in_volo >= 3, "almeno tre compagni in volo: %d" % in_volo)


## chi aspetta al buio che la nave giri, e la prende di fianco, vince; chi vola dritto no (8 su 8 e 0 su 8 il 22/12)
func prova_aerosiluranti_nella_notte() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-g1")
	verifica(b.storia.scattati.has(&"larga"), "l'incrociatore ha virato verso gli altri e mostra il fianco")
	verifica(b.storia.scattati.has(&"lancio_buono"), "il siluro è partito dal fianco")
	verifica(not b.storia.scattati.has(&"nei_fari"), "volando bassi i fari non trovano nessuno")


## chi guarda prima di sganciare mette a segno due bombe e lascia stare l'isolotto, che arriva quando le bombe ci sono ancora; chi vola dritto non colpisce niente (8 su 8 e 0 su 3 il 22/12)
func prova_bombe_al_buio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-s2")
	verifica(b.storia.scattati.has(&"due"), "due bombe a segno sulle navi")
	verifica(b.storia.scattati.has(&"e_un_isolotto"), "l'eco ferma si è rivelata sabbia, con la bomba ancora appesa")
	verifica(b.in_piedi(&"isolotto") and not b.storia.scattati.has(&"sabbia"), "e nessuna bomba è finita sull'isolotto")
	verifica(not b.storia.scattati.has(&"b_colpita") or b.storia.scattati[&"e_un_isolotto"] < b.storia.scattati[&"b_colpita"], "l'isolotto viene prima della seconda nave")
	verifica(b.storia.scattati.has(&"via_d"), "l'ultima bomba è per la petroliera")


## sull'isolotto il mirino di caduta non si accende: finché il radarista dice di guardare non c'è un ordine di sganciare, e il mirino rosso
## sopra la sabbia invitava a buttarci una bomba (col pollice finto 2 volte su 8, 22/12)
func prova_il_mirino_aspetta_sull_isolotto() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op7-s2").duplicate(true)
	b.prepara(dati, 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op7-s2", 1)
	var segni: Obiettivi = Obiettivi.new()
	var guardati: int = 0
	var invitati: int = 0
	while not b.finita and b.secondi() < 200.0 and not b.storia.scattati.has(&"oltre_isolotto"):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if b.passo_n % 60 != 0:
			continue
		segni.aggiorna(b)
		if b.storia.scattati.has(&"passato") and not b.storia.scattati.has(&"oltre_isolotto"):
			guardati += 1
			invitati += int(not segni.trattieni(b, dati))
	verifica(guardati >= 3, "l'isolotto è stato cercato (%d controlli)" % guardati)
	uguale(invitati, 0, "mentre si guarda il mirino di caduta resta spento")


## chi va a guardare da vicino trova la fila dalle fiammelle, difende la Enterprise e toglie l'intruso di dosso all'Avenger senza colpire il compagno;
## chi vola dritto lascia partire tre siluri insieme (8 su 8 e 0 su 8 il 22/12)
func prova_caccia_nel_buio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m2")
	verifica(b.storia.scattati.get(&"visti", 999.0) < 60.0, "le fiammelle si trovano entro un minuto")
	verifica(b.storia.scattati.has(&"vista_d"), "e si trovano anche gli altri quattro")
	verifica(not b.storia.scattati.has(&"troppi_siluri"), "al massimo due sono arrivati a lanciare")
	verifica(b.storia.scattati.has(&"due_motori") and b.storia.scattati.has(&"salvo"), "l'intruso è stato riconosciuto e abbattuto")
	verifica(not b.storia.scattati.has(&"colpo_amico") and b.vivi(&"quattro") == 1, "il compagno con la radio rotta è salvo e nessuno gli ha sparato")
	verifica(b.vivi(&"capo") == 1, "e l'Avenger torna a casa")


## chi gira attorno all'isola tenendola a sinistra fa le quattro foto, e può tornare per la quinta; chi le vola addosso non ne fa nessuna,
## e chi le gira attorno tenendola a destra nemmeno, perché la macchina guarda dal finestrino di sinistra (8 su 8 e 0 su 3 il 22/12)
func prova_la_foto_di_kwajalein() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-s1")
	for k: int in range(1, 5):
		verifica(b.storia.scattati.has(StringName("foto_%d" % k)), "foto %d fatta" % k)
	verifica(b.storia.scattati.has(&"dal_mare") and b.storia.scattati.has(&"coda_su"), "gli Zero arrivano a più riprese")
	verifica(b.storia.scattati.has(&"foto_vicina"), "e la foto da vicino")
	verifica(_quante_foto([[&"mira_1", 220.0]]) == 0, "chi vola addosso all'isola non fotografa niente")
	verifica(_quante_foto([[&"f4", 75.0], [&"f3", 100.0], [&"f2", 125.0], [&"f1", 150.0], [&"f4", 220.0]]) == 0, "con l'isola a destra il finestrino guarda il mare")


## `giro`: dove andare e fino a che secondo
func _quante_foto(giro: Array) -> int:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op7-s1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op7-s1", 1)
	while not b.finita and b.secondi() < float(giro[-1][1]):
		var tratto: Array = giro.filter(func(t: Array) -> bool: return b.secondi() < float(t[1]))[0]
		chi._copione = [{"fai": "vai", "dove": String(tratto[0]), "quota": 450.0}]
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return range(1, 5).filter(func(k: int) -> bool: return b.storia.scattati.has(StringName("foto_%d" % k))).size()


## chi è già salvo vola accanto al giocatore: segnato, la mano gli gira dietro invece di andare dove serve (col pollice finto 0 vinte su 2
## il 22/12, poi 6 su 6). Fra una coppia e l'altra il segno è la pista, e la coppia dopo aspetta che chi gioca sia tornato
func prova_a_truk_non_si_segna_chi_e_salvo() -> void:
	var b: Battaglia = Battaglia.new()
	var dati: Dictionary = Campagna.missione(&"op7-g2").duplicate(true)
	b.prepara(dati, 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op7-g2", 1)
	chi.bravura = 0.6
	var segni: Obiettivi = Obiettivi.new()
	var salvi_segnati: int = 0
	var senza_pista: int = 0
	while not b.finita and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if b.passo_n % 60 != 0 or b.storia.esito != &"":
			continue
		segni.aggiorna(b)
		var ora: PackedInt32Array = segni.segnati(b, dati, false)
		for i: int in range(1, 6):
			if b.storia.scattati.has(StringName("su_%d" % i)):
				for m: Mezzo in b.mezzi_di(StringName("parte_%d" % i)):
					salvi_segnati += int(ora.has(m.id))
		if b.storia.scattati.has(&"deciso_1") and not b.storia.scattati.has(&"lancia_2"):
			senza_pista += int(segni.luoghi(b, dati, false).is_empty())
	uguale(salvi_segnati, 0, "chi è già in volo non resta segnato")
	uguale(senza_pista, 0, "fra una coppia e l'altra è segnata la pista")
