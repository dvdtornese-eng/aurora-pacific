extends "res://prove/nucleo/base_giocate.gd"
## Operazione 6, le Salomone e Rabaul: ogni missione giocata col suo copione (prove/campagna/piloti/op6-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


## chi disturba i bimotori prima delle navi e poi li lascia salva il porto senza prendersi il fuoco amico; chi vola dritto no
func prova_il_cielo_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g2")
	verifica(b.storia.scattati.has(&"storti_a"), "la prima coppia, colpita, sgancia larga")
	verifica(not b.storia.scattati.has(&"erano_i_nostri"), "chi lascia la preda in tempo non si prende il fuoco delle navi")
	verifica(b.vivi(&"vecchio") == 1 and b.vivi(&"tre") == 1, "i due compagni ci sono ancora per l'ultima battuta")


## non serve essere addosso a ogni ondata (col pollice finto si perdeva una volta su due il 22/12): chi si è fatto sentire trova le altre meno
## precise. Ma chi gira sopra la città e guarda perde l'incrociatore
func prova_a_rabaul_chi_guarda_e_basta_perde() -> void:
	var vinte: int = 0
	for seme: int in [2, 3]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op6-g2").duplicate(true), seme)
		var chi: PilotaMissione = PilotaMissione.per(&"op6-g2", seme) as PilotaMissione
		chi._copione = [{"fai": "vai", "dove": "citta", "quota": 1200}]
		while not b.finita and b.secondi() < 400.0:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
		vinte += int(b.esito == &"vittoria")
		verifica(not b.storia.scattati.has(&"nervosi_c"), "nessuno ha disturbato le ondate: cadono precise")
	uguale(vinte, 0, "chi guarda e basta non salva il porto")


## a pelo d'acqua dietro al capo, poi gli Zero lontani dalla sezione d'attacco; chi vola dritto perde il capo e non torna a casa con nessuno
func prova_diciotto_aprile() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m2")
	verifica(not b.storia.scattati.has(&"troppo_alto") and not b.storia.scattati.has(&"perso_il_capo"), "si segue il capo sotto i sessanta metri")
	verifica(b.storia.scattati.get("avvistati", 999.0) < 65.0, "gli Zero si vedono entro un minuto")
	verifica(b.storia.scattati.has(&"liberi"), "colpiti, gli Zero mollano la sezione d'attacco")
	verifica(b.vivi(&"betty_a") == 0 and b.vivi(&"betty_b") == 0, "i due bombardieri cadono")
	verifica(b.vivi(&"attacco") + b.vivi(&"quattro") >= 3, "tornano almeno tre dei quattro")


## tre tempi: i picchiatori dal sole, gli Zero sulla spiaggia, gli altri sei dal mare; Quattro finisce in acqua ma non muore
func prova_ombrello_su_torokina() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-s2")
	verifica(b.vivi(&"val") <= 2, "i picchiatori non passano quasi mai")
	verifica(b.storia.scattati.has(&"spiaggia") and b.storia.scattati.has(&"spiaggia_libera"), "gli Zero mitragliano la spiaggia, poi se ne vanno")
	verifica(b.storia.scattati.has(&"mollano") and b.vivi(&"quattro") == 1, "tre bombardieri gettano le bombe, e Quattro scende sull'acqua vivo")


## picchia sul fumo bianco giusto; quando ne nasce uno addosso a Talpa si tiene la bomba, e aspetta l'ultimo. Chi vola dritto perde gli Avenger
func prova_le_batterie_di_bibilo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-s1")
	verifica(b.storia.scattati.has(&"sono_io") and b.storia.scattati.has(&"terzo_bianco"), "il fumo falso, poi quello vero")
	verifica(not b.storia.scattati.has(&"nostra_linea") and not b.storia.scattati.has(&"erano_nostri"), "nessuna bomba sui nostri")
	uguale(b.vivi(&"avenger"), 6, "gli Avenger passano tutti")


## chi sgancia sul fumo sbagliato colpisce Talpa, e la missione finisce lì
func prova_chi_bombarda_il_fumo_sbagliato_perde() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op6-s1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-s1", 1) as PilotaMissione
	chi.bravura = 0.6
	var passi: Array = chi._copione.slice(0, 3)
	passi.append({"finche": "fumo_falso", "fai": "vai", "dove": "sopra_bibilo", "quota": 600})
	passi.append({"finche": "erano_nostri", "fai": "bombe", "su": "talpa"})
	passi.append({"fai": "vai", "dove": "largo", "quota": 400})
	chi._copione = passi
	while not b.finita and b.secondi() < 260.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"erano_nostri"), "la bomba cade su Talpa")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## una bomba a un incrociatore intero, l'altra a un altro; poi accanto a chi perde benzina, bassi, fino alla baia. Chi vola dritto li lascia uscire tutti
func prova_il_porto_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m3")
	verifica(b.storia.scattati.get("adesso", 999.0) < 60.0, "si scende sulle navi entro un minuto")
	verifica(b.storia.scattati.has(&"primo_colpo") and b.storia.scattati.has(&"liberi"), "un incrociatore colpito, poi gli Zero lontani dal gregario")
	verifica(not b.storia.scattati.has(&"preso"), "nessuno resta solo")
	uguale(b.vivi(&"due"), 1, "il gregario torna con gli altri")


## chi colpisce i suoi incrociatori e se ne va da solo perde il gregario, e con lui la missione
func prova_a_rabaul_chi_lascia_il_gregario_perde() -> void:
	var b: Battaglia = Battaglia.new()
	var m: Dictionary = Campagna.missione(&"op6-m3").duplicate(true)
	m["punti"]["via"] = [-5000, 1500, -4500]
	b.prepara(m, 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-m3", 1) as PilotaMissione
	chi.bravura = 0.6
	var passi: Array = chi._copione.slice(0, 3)
	passi.append({"fai": "vai", "dove": "via", "quota": 1500})
	chi._copione = passi
	while not b.finita and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"primo_colpo"), "la bomba va a segno")
	verifica(b.storia.scattati.has(&"preso"), "ma il gregario resta solo")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## in mezzo quando arrivano di fronte, poi gli Zero in coda portati davanti ai mitraglieri dei Liberator, poi sotto a fermare gli idrovolanti
func prova_il_giorno_di_san_valentino() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m1")
	verifica(b.storia.scattati.get("entrano", 999.0) < 60.0, "i primi Zero arrivano entro un minuto")
	verifica(b.storia.scattati.has(&"consegna_1") and not b.storia.scattati.has(&"soli"), "chi insegue finisce davanti ai mitraglieri")
	verifica(b.storia.scattati.has(&"liberi_b") and not b.storia.scattati.has(&"presi_b"), "gli idrovolanti non arrivano alla coda")
	uguale(b.vivi(&"liberator") + b.vivi(&"ultimo"), 9, "tornano tutti e nove, e fino in fondo restano in scena")


## chi si porta via gli Zero, lontano dai bombardieri, li lascia soli: ne cadono troppi e la missione è persa
func prova_a_buin_chi_combatte_lontano_perde() -> void:
	var b: Battaglia = Battaglia.new()
	var m: Dictionary = Campagna.missione(&"op6-m1").duplicate(true)
	m["punti"]["via"] = [12000, 1500, 9000]
	b.prepara(m, 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op6-m1", 1) as PilotaMissione
	chi._copione = [{"fai": "vai", "dove": "via", "quota": 1500}]
	while not b.finita and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(not b.storia.scattati.has(&"consegna_1"), "nessuno porta gli Zero dai mitraglieri")
	uguale(String(b.storia.esito), "sconfitta", "e la missione è persa")


## si scende accanto ai Val, il comandante non torna mai, e chi si volta contro gli ultimi tre riporta a casa Sette
func prova_operazione_i() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g1")
	verifica(b.storia.scattati.has(&"si_tuffano") and b.storia.scattati.has(&"centrata"), "i Val si tuffano e la petroliera viene colpita")
	verifica(b.storia.scattati.has(&"accanto_giu"), "ci si tuffa insieme a loro")
	uguale(b.vivi(&"comandante"), 0, "il comandante non torna mai")
	verifica(b.storia.scattati.has(&"molla_ultimi") and b.vivi(&"sette") == 1, "gli ultimi tre mollano Sette, che torna")
	var tornati: int = 0
	for g: StringName in [&"sette", &"prima", &"seconda", &"terza"]:
		tornati += b.vivi(g)
	verifica(tornati >= 6, "tornano almeno in sei")
