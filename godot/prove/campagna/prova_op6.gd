extends "res://prove/nucleo/base_giocate.gd"
## Operazione 6, le Salomone e Rabaul: ogni missione giocata col suo copione (prove/campagna/piloti/op6-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


## chi disturba i bimotori prima delle navi e poi li lascia salva il porto senza prendersi il fuoco amico; chi vola dritto no
func prova_il_cielo_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g2")
	verifica(b.storia.scattati.has(&"storti_a"), "la prima coppia, colpita, sgancia larga")
	verifica(not b.storia.scattati.has(&"erano_i_nostri"), "chi lascia la preda in tempo non si prende il fuoco delle navi")
	verifica(b.vivi(&"vecchio") == 1 and b.vivi(&"tre") == 1, "i due compagni ci sono ancora per l'ultima battuta")


## a pelo d'acqua dietro al capo, poi gli Zero lontani dalla sezione d'attacco; chi vola dritto perde il capo e non torna a casa con nessuno
func prova_diciotto_aprile() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-m2")
	verifica(not b.storia.scattati.has(&"troppo_alto") and not b.storia.scattati.has(&"perso_il_capo"), "si segue il capo sotto i trenta metri")
	verifica(b.storia.scattati.has(&"liberi"), "colpiti, gli Zero mollano la sezione d'attacco")
	verifica(b.vivi(&"betty_a") == 0 and b.vivi(&"betty_b") == 0, "i due bombardieri cadono")
	verifica(b.vivi(&"attacco") + b.vivi(&"quattro") >= 3, "tornano almeno tre dei quattro")


## tre tempi: i picchiatori dal sole, gli Zero sulla spiaggia, gli altri sei dal mare; Quattro finisce in acqua ma non muore
func prova_ombrello_su_torokina() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-s2")
	verifica(b.vivi(&"val") <= 2, "i picchiatori non passano quasi mai")
	verifica(b.storia.scattati.has(&"spiaggia") and b.storia.scattati.has(&"spiaggia_libera"), "gli Zero mitragliano la spiaggia, poi se ne vanno")
	verifica(b.vivi(&"zero") <= 2, "chi gioca ne ferma almeno uno")
	verifica(b.storia.scattati.has(&"mollano") and b.vivi(&"quattro") == 1, "tre bombardieri gettano le bombe, e Quattro scende sull'acqua vivo")
