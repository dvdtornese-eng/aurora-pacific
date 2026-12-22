extends "res://prove/nucleo/base_giocate.gd"
## Operazione 6, le Salomone e Rabaul: ogni missione giocata col suo copione (prove/campagna/piloti/op6-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


## chi disturba i bimotori prima delle navi e poi li lascia salva il porto senza prendersi il fuoco amico; chi vola dritto no
func prova_il_cielo_di_rabaul() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op6-g2")
	verifica(b.storia.scattati.has(&"storti_a"), "la prima coppia, colpita, sgancia larga")
	verifica(not b.storia.scattati.has(&"erano_i_nostri"), "chi lascia la preda in tempo non si prende il fuoco delle navi")
	verifica(b.vivi(&"vecchio") == 1 and b.vivi(&"tre") == 1, "i due compagni ci sono ancora per l'ultima battuta")
