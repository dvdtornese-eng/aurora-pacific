extends "res://prove/nucleo/base_battaglia.gd"
## Il mirino e la battaglia vera dicono la stessa cosa: chi sta nella presa (`Battaglia.presa`), a cui vanno i colpi, è il bersaglio
## dell'HUD e accende il cerchio. Col dito lo sparo parte da sé, e il tasto FUOCO si accende.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const DRITTO: Dictionary = {"tipo": "rotta", "punti": [[0, 3000, -30000]]}


## l'HUD di un banco qualunque, che guarda questa battaglia da dietro l'aereo di chi gioca
func _guarda(banco: Banco, b: Battaglia) -> RefCounted:
	Mondo.metti_origine(b.giocatore.pos)
	banco.camera.global_position = Mondo.in_scena(b.giocatore.pos) + Vector3(0.0, 3.0, 14.0)
	banco.hud.segni.aggiorna(b, banco.camera, null, banco.hud.area, 1.0 / 60.0)
	for i: int in banco.hud.segni.quanti:
		if banco.hud.segni.segni[i].specie == Segni.Specie.MIRA:
			return banco.hud.segni.segni[i]
	return null


func prova_il_bersaglio_e_chi_sta_nella_presa() -> void:
	for formato: String in ["iphone-di-lato", "mac"]:
		var banco: Banco = Banco.new(radice, formato)
		var b: Battaglia = _apri(_missione([_gruppo("davanti", "a6m", "giappone", 1, [4, 3000, -420], 0, DRITTO),
				_gruppo("di_lato", "a6m", "giappone", 1, [90, 3000, -230], 0, DRITTO)]))
		var c: ComandiVolo = ComandiVolo.new()
		c.automatico = formato != "mac"
		c.fuoco_automatico = c.automatico
		var sparato: bool = false
		for i: int in 30:
			b.passo(c)
			b.passo_n += 1
			sparato = sparato or b.giocatore.comandi.fuoco
		verifica(b.presa.chi >= 0, formato + ": uno è nella presa")
		var mira: RefCounted = _guarda(banco, b)
		uguale(banco.hud.segni.bersaglio, b.presa.chi, formato + ": il bersaglio è lui")
		verifica(mira != null and mira.acceso, formato + ": il cerchio è acceso")
		uguale(sparato, c.fuoco_automatico, formato + ": spara da solo solo col dito")
		# se ne vanno alle spalle: niente presa, il cerchio si spegne
		for a: Aereo in b.aerei:
			if a.squadra != b.giocatore.squadra:
				a.pos.z += 3000.0
		b.passo(c)
		b.passo_n += 1
		mira = _guarda(banco, b)
		uguale(b.presa.chi, -1, formato + ": alle spalle nessuno nella presa")
		verifica(mira == null or not mira.acceso, formato + ": il cerchio è spento")
		banco.smonta()
