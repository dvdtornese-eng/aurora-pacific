extends Prova
## Nel tonneau l'orizzonte resta fermo mentre l'aereo gira; finita la figura la camera torna a seguire il suo «sopra».


class RegiaFinta extends Regia:
	var io: Aereo
	func _il_suo_in_volo() -> Aereo:
		return io


func prova_orizzonte_nel_tonneau() -> void:
	var prima: Partita = Sessione.partita
	var b: Battaglia = Battaglia.new()
	b.regole["acrobazie"] = true
	Sessione.partita = b
	var r: RegiaFinta = RegiaFinta.new()
	r.io = Aereo.new()
	var m: VoloArcade = VoloArcade.new()
	r.io.modello = m
	r.vista = Regia.Vista.INSEGUI
	r._su = Vector3.UP
	m.manovra = Regia.FIGURA_BOTTE
	for i: int in 60:
		var vero: Vector3 = Vector3.UP.rotated(Vector3.FORWARD, TAU * i / 60.0)
		r._su = r._sopra_nella_figura(Vector3.FORWARD, vero, 1.0 / 60.0)
	verifica(r._su.dot(Vector3.UP) > 0.999, "nel tonneau l'orizzonte resta fermo")
	m.manovra = 0
	var storto: Vector3 = Vector3.UP.rotated(Vector3.FORWARD, 1.0)
	for i: int in 90:
		r._su = r._sopra_nella_figura(Vector3.FORWARD, storto, 1.0 / 60.0)
	verifica(r._su.dot(storto) > 0.999, "dopo la figura la camera torna la sua")
	b.regole["acrobazie"] = false
	m.manovra = Regia.FIGURA_BOTTE
	verifica(r._sopra_nella_figura(Vector3.FORWARD, -storto, 1.0 / 60.0).is_equal_approx(-storto), "senza la regola la camera è quella di sempre")
	Sessione.partita = prima
	r.free()
