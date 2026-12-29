extends "res://prove/foto/vedi.gd"


func _vai_accanto(b: Battaglia, v: PackedStringArray) -> void:
	super(b, v)
	var io: Aereo = b.giocatore
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != io.squadra and a.ruolo == &"caccia" and a.pilota != null and not a.modello is Rullaggio:
			var muso: Vector3 = io.avanti()
			a.metti(io.pos + muso.rotated(Vector3.UP, deg_to_rad(4.0)) * 450.0, muso, 100.0)
			a.assetto_volo = Quaternion(0.0, 0.0, 0.0, 0.0)
			_lui = a
			print("TMP nemico ", a.id)
			break


var _lui: Aereo = null


func _foto(nome: String) -> void:
	if _lui != null:
		var b: Battaglia = Sessione.partita
		print("TMP %s d %.0f ingaggiato %s davanti %.2f" % [nome, _lui.pos.distance_to(b.giocatore.pos), b.inseguimento.ingaggiati.has(_lui.id), (_lui.pos - b.giocatore.pos).normalized().dot(b.giocatore.avanti())])
	await super(nome)
