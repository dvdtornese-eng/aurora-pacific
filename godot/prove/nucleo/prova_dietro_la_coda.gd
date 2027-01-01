extends "res://prove/nucleo/base_battaglia.gd"
## Con un pollice solo non si può tenere BOOST e sparare: senza BOOST né freno il motore si regola su chi si ha davanti al muso.
## Il difetto (22/12): un Wildcat in crociera va a 69 m/s, i bombardieri delle missioni a 85-110; appena si lasciava BOOST per
## sparare il nemico scappava, e si restava minuti a 700 m senza poterlo colpire.


## un aereo davanti al giocatore che va dritto a quella velocità; quanto è lontano dopo `secondi`, e la velocità del giocatore.
## Senza un compito suo lo si tiene dritto a mano: se no il pilota si accorge di chi ha in coda e vira, e si misurerebbe quello.
func _insegui(parte: String, davanti: float, velocita: float, secondi: float, comandi: ComandiVolo = ComandiVolo.new(), rotta: float = 0.0, compito: Dictionary = {}) -> Array:
	var va: Dictionary = compito if not compito.is_empty() else {"tipo": "rotta", "punti": [[0, 3000, -30000]]}
	var b: Battaglia = _apri(_missione([_gruppo("lepre", "b5n" if parte == "giappone" else "sbd", parte, 1, [0, 3000, -davanti], rotta, va, {"velocita": velocita, "ruolo": "bombardiere"})]))
	var a: Aereo = b.primo_di(&"lepre")
	var da: Vector3 = a.pos
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(comandi)
		b.passo_n += 1
		if compito.is_empty():
			a.metti(da + Vector3(0, 0, -velocita * b.passo_n / 60.0), Vector3(0, 0, -1), velocita)
	return [a.pos.distance_to(b.giocatore.pos), b.giocatore.vel.length(), a.vel.length()]


func prova_si_resta_a_tiro_senza_boost() -> void:
	var r: Array = _insegui("giappone", 300.0, 95.0, 20.0)
	nota("dopo 20 s dietro a un bombardiere che va a %.0f m/s: a %.0f m, a %.0f m/s" % [r[2], r[0], r[1]])
	verifica(r[0] < 420.0, "il bombardiere non scappa mentre si spara")
	r = _insegui("giappone", 120.0, 70.0, 20.0)
	verifica(r[1] > 65.0, "e chi è più veloce lo resta: il motore non frena da solo (%.0f m/s)" % r[1])
	# op7-m1: un idrovolante di notte a 50 m/s, più piano della crociera più bassa: lo si tamponava da dietro
	r = _insegui("giappone", 200.0, 50.0, 25.0)
	nota("dopo 25 s dietro a uno lento, %.0f m/s: a %.0f m, a %.0f m/s" % [r[2], r[0], r[1]])
	verifica(r[0] > 70.0, "nemmeno a chi va piano (%.0f m)" % r[0])


func prova_boost_e_freno_restano_del_giocatore() -> void:
	var c: ComandiVolo = ComandiVolo.new()
	c.emergenza = true
	var col_boost: Array = _insegui("giappone", 1000.0, 95.0, 12.0, c)
	var senza: Array = _insegui("giappone", 1000.0, 95.0, 12.0)
	verifica(col_boost[1] > senza[1] + 1.0, "BOOST corre ancora di più (%.0f contro %.0f m/s)" % [col_boost[1], senza[1]])
	c = ComandiVolo.new()
	c.freno = true
	verifica(_insegui("giappone", 300.0, 95.0, 12.0, c)[1] < 60.0, "il freno frena")


func prova_chi_non_c_entra_non_conta() -> void:
	var solo: float = _insegui("giappone", 9000.0, 95.0, 3.0)[1]
	uguale(roundi(_insegui("giappone", 1200.0, 95.0, 3.0, ComandiVolo.new(), 180.0, {"tipo": "rotta", "punti": [[0, 3000, 30000]]})[1]), roundi(solo), "chi viene incontro non si insegue")
	solo = _insegui("giappone", 9000.0, 95.0, 12.0)[1]
	var gregario: Array = _insegui("usa", 60.0, 95.0, 12.0, ComandiVolo.new(), 0.0, {"tipo": "segui", "capo": "giocatore"})
	uguale(roundi(gregario[1]), roundi(solo), "il gregario segue noi: non ci si rincorre a vicenda")
	var capo: Array = _insegui("usa", 200.0, 85.0, 25.0)
	verifica(absf(capo[0] - 140.0) < 90.0, "dietro al capo si resta in formazione (%.0f m)" % capo[0])
