extends "res://prove/nucleo/base_giocate.gd"
## Operazione 7, dalle Gilbert a Truk: ogni missione giocata col suo copione (prove/campagna/piloti/op7-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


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


## chi guarda prima di sganciare mette a segno due bombe e lascia stare l'isolotto, che arriva quando le bombe ci sono ancora; chi vola dritto non colpisce niente (8 su 8 e 0 su 3 il 22/12)
func prova_bombe_al_buio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-s2")
	verifica(b.storia.scattati.has(&"due"), "due bombe a segno sulle navi")
	verifica(b.storia.scattati.has(&"e_un_isolotto"), "l'eco ferma si è rivelata sabbia, con la bomba ancora appesa")
	verifica(b.in_piedi(&"isolotto") and not b.storia.scattati.has(&"sabbia"), "e nessuna bomba è finita sull'isolotto")
	verifica(not b.storia.scattati.has(&"b_colpita") or b.storia.scattati[&"e_un_isolotto"] < b.storia.scattati[&"b_colpita"], "l'isolotto viene prima della seconda nave")
	verifica(b.storia.scattati.has(&"via_d"), "l'ultima bomba è per la petroliera")


## chi va a guardare da vicino trova la fila dalle fiammelle, difende la Enterprise e toglie l'intruso di dosso all'Avenger senza colpire il compagno;
## chi vola dritto lascia partire tutti e quattro i siluri (6 su 6 e 0 su 6 il 22/12)
func prova_caccia_nel_buio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m2")
	verifica(b.storia.scattati.get(&"visti", 999.0) < 60.0, "le fiammelle si trovano entro un minuto")
	verifica(b.storia.scattati.has(&"vista_d"), "e si trovano anche gli altri quattro")
	verifica(not b.storia.scattati.has(&"tutti_e_quattro"), "non tutti e quattro sono arrivati a lanciare")
	verifica(b.storia.scattati.has(&"due_motori") and b.storia.scattati.has(&"salvo"), "l'intruso è stato riconosciuto e abbattuto")
	verifica(not b.storia.scattati.has(&"colpo_amico") and b.vivi(&"quattro") == 1, "il compagno con la radio rotta è salvo e nessuno gli ha sparato")
	verifica(b.vivi(&"capo") == 1, "e l'Avenger torna a casa")
