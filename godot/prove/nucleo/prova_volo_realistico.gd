extends Prova
## Il volo «Realistico» che si sceglie nel menu, nelle missioni vere: ogni aereo con la sua scheda, e nessuno cade nel filmato.

const FILMATO: float = 15.0      ## s
const PARTENZE: Array[StringName] = [&"op1-m1", &"op7-g2", &"op1-s2", &"op2-m4", &"op3-m2", &"op7-m1", &"op10-m4"]   ## una per aereo, più le due a pelo di terra e di mare


func _apri(quale: StringName, volo: Dictionary) -> Battaglia:
	var d: Dictionary = Campagna.missione(quale).duplicate(true)
	d["volo"] = volo
	var b: Battaglia = Battaglia.new()
	b.prepara(d, 1)
	return b


## prima chi sceglieva «Realistico» guidava sempre un Corsair, anche col P-40 e col Dauntless
func prova_ogni_aereo_vola_con_la_sua_scheda() -> void:
	for quale: StringName in PARTENZE:
		var b: Battaglia = _apri(quale, {"profilo": "realistica"})
		var mia: SchedeVolo.Scheda = SchedeVolo.scheda(b.giocatore.tipo)
		var usata: SchedeVolo.Scheda = (b.giocatore.modello as VoloFisico).scheda
		verifica(usata == mia, "%s: il %s vola con la scheda sua" % [quale, b.giocatore.tipo])
		var poi: Partita = b.istantanea()
		vicino((poi.giocatore.modello as VoloFisico).scheda.massa, mia.massa, 0.001, "%s: anche ripreso da metà" % quale)


## durante il filmato chi gioca non può toccare i comandi: l'aereo deve tenersi su da solo
func prova_nel_filmato_resta_in_volo() -> void:
	var profili: Array[Dictionary] = [{"profilo": "realistica"}, {"profilo": "personalizzata", "aiuti": {"assistenza": 1.0, "assist_virata": 1.0}},
		{"profilo": "personalizzata", "aiuti": {"assistenza": 0.5, "assist_virata": 0.5}}]
	for quale: StringName in PARTENZE:
		for volo: Dictionary in (profili if quale == &"op1-m1" else profili.slice(0, 1)):
			var b: Battaglia = _apri(quale, volo)
			var g: Aereo = b.giocatore
			var da: float = g.pos.y
			var storto: float = 0.0
			while b.secondi() < FILMATO:
				b.eventi.clear()
				var c: ComandiVolo = ComandiVolo.new()
				b.tieni_dritto(c)
				b.passo(c)
				b.passo_n += 1
				storto = maxf(storto, absf(g.bancata))
			verifica(g.vivo and g.pos.y > da - 10.0 and storto < 0.2, "%s %s: vivo %s, da %.0f a %.0f m, inclinato al più %.2f" % [quale, volo["profilo"], g.vivo, da, g.pos.y, storto])


## op2-m1 salta a 32 m sul mare, coi comandi fermi finché lo schermo è nero
func prova_dopo_un_salto_basso_non_affonda() -> void:
	var d: Dictionary = Campagna.missione(&"op1-s2").duplicate(true)
	d["volo"] = {"profilo": "realistica"}
	d["inneschi"] = [{"id": "via", "se": {"tipo": "tempo", "secondi": 1}, "allora": [{"tipo": "salto", "scritta": "x.scritta", "pos": [-9000, 32, -9000], "rotta": 90, "velocita": 98}]}]
	var b: Battaglia = Battaglia.new()
	b.prepara(d, 1)
	var basso: float = INF
	while b.secondi() < 14.0:
		b.eventi.clear()
		var c: ComandiVolo = ComandiVolo.new()
		b.tieni_dritto(c)
		b.passo(c)
		b.passo_n += 1
		basso = minf(basso, b.giocatore.pos.y)
	nota("punto più basso %.2f m" % basso)
	verifica(b.giocatore.vivo and b.giocatore.pos.x < -7500.0 and basso > 31.0, "vivo %s, mai sotto %.1f m, a %s" % [b.giocatore.vivo, basso, b.giocatore.pos])
