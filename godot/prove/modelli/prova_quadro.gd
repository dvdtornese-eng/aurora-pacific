extends Prova
## Di un mezzo si muove solo ciò che si può vedere (avvio/quadro.gd): sul telefono, con trenta aerei in aria, eliche e superfici di
## chi è alle spalle o a chilometri erano lavoro buttato a ogni fotogramma. Il rischio opposto è un aereo in vista con l'elica ferma.

var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


func _vista(id: int, dove: Vector3) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = &"f6f"
	a.metti(dove, Vector3(0.0, 0.0, -80.0), 85.0)
	a.danni = Danni.prepara(a, _sagome, _armi)
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	return v


func _elica(v: VistaAereo) -> Basis:
	return (v.find_children("Elica*", "Node3D", true, false)[0] as Node3D).basis


func prova_si_muove_solo_cio_che_si_vede() -> void:
	var camera: Camera3D = Camera3D.new()
	radice.add_child(camera)                                  # guarda verso -Z
	var io: VistaAereo = _vista(1, Vector3(0.0, 0.0, 900.0))  # chi gioca resta animato anche se la camera guarda altrove
	var vicino: VistaAereo = _vista(2, Vector3(20.0, 0.0, -200.0))
	var mezzo: VistaAereo = _vista(3, Vector3(0.0, 50.0, -1200.0))
	var dietro: VistaAereo = _vista(4, Vector3(0.0, 0.0, 200.0))
	var lontanissimo: VistaAereo = _vista(5, Vector3(0.0, 0.0, -4000.0))
	var fianco: VistaAereo = _vista(6, Vector3(600.0, 0.0, -100.0))
	Quadro.scegli([io, vicino, mezzo, dietro, lontanissimo, fianco], io.mezzo, camera)
	verifica(io.animata and io.minuta, "chi gioca sempre")
	verifica(vicino.animata and vicino.minuta, "davanti e vicino: tutto")
	verifica(mezzo.animata and not mezzo.minuta, "a 1200 m: le eliche sì, alettoni e pilota no")
	verifica(not dietro.animata, "alle spalle: niente")
	verifica(not lontanissimo.animata, "a 4 km: niente")
	verifica(not fianco.animata, "fuori dal quadro di lato: niente")
	for v: VistaAereo in [vicino, dietro]:
		var prima: Basis = _elica(v)
		(v.mezzo as Aereo).giri = 0.3
		v.disegna(1.0, 0.031)
		verifica(_elica(v).is_equal_approx(prima) == (v == dietro), "l'elica gira solo se si vede (%d)" % v.mezzo.id)
	# la posizione segue comunque, anche di chi non si vede: la usano mirino, segni e suoni
	dietro.mezzo.pos += Vector3(10.0, 0.0, 0.0)
	dietro.passo_fatto()
	dietro.disegna(1.0, 0.016)
	vicino(dietro.position.x, dietro.mezzo.pos.x, 0.01, "la posizione si aggiorna sempre")
