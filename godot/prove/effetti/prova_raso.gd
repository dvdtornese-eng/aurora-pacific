extends Prova
## Polvere e acqua sotto un aereo che corre o vola raso (Effetti._raso)


func prova_piu_basso_e_veloce_piu_ne_alza() -> void:
	verifica(Effetti.smuove(2.0, 90.0) > Effetti.smuove(10.0, 90.0) and Effetti.smuove(10.0, 90.0) > Effetti.smuove(18.0, 90.0), "più basso, più forte")
	verifica(Effetti.smuove(2.0, 80.0) > Effetti.smuove(2.0, 30.0), "più veloce, più forte")
	uguale(Effetti.smuove(0.0, 5.0), 0.0, "quasi fermo niente")
	uguale(Effetti.smuove(40.0, 120.0), 0.0, "a 40 metri niente")


func prova_acqua_terra_e_ponte() -> void:
	uguale(_passa(8.0, false), [true, true], "raso sull'acqua: nebbiolina e striscia mossa")
	uguale(_passa(60.0, false), [false, false], "a 60 metri niente")
	uguale(_passa(24.0, true), [false, false], "sul ponte di una portaerei niente")
	uguale(_passa(8.0, false, 3.0), [true, false], "su una pista: polvere, e nessuna striscia d'acqua")


# un secondo di volo a quella quota: [ha alzato qualcosa, ha mosso l'acqua]
func _passa(quota: float, portaerei: bool, terra: float = 0.0) -> Array:
	Mondo.scorre = false
	Mondo.metti_origine(Vector3.ZERO)
	Mondo.tempo = 100.0
	var fx: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(fx)
	var camera := Camera3D.new()
	radice.add_child(camera)
	fx.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	fx.imposta_camera(camera)
	var suolo := Suolo.new()
	suolo.alto = terra
	fx._isole = suolo
	var v := VistaAereo.new()
	var a := Aereo.new()
	a.id = 1
	a.tipo = &"f6f"
	a.vel = Vector3(0.0, 0.0, -90.0)
	v.mezzo = a
	radice.add_child(v)
	fx.viste[1] = v
	fx.aerei.giocatore = 1
	if portaerei:
		var n := Nave.new()
		n.id = 2
		n.classe = &"portaerei"
		var w := VistaMezzo.new()
		w.mezzo = n
		radice.add_child(w)
		fx.viste[2] = w
	var mossa: bool = false
	for i: int in 60:
		a.pos = Vector3(0.0, quota, 45.0 - 1.5 * i)
		v.global_position = Mondo.in_scena(a.pos)
		fx._raso()
		mossa = mossa or fx.scie.quante() > 0
		Mondo.tempo += 1.0 / 60.0
	var alza: bool = fx.scoppi._colpetto_n > 0
	verifica(fx.scoppi._colpetto_n <= 60, "poche particelle: %d in un secondo" % fx.scoppi._colpetto_n)
	for x: Node in [fx, camera, suolo] + fx.viste.values():
		x.queue_free()
	return [alza, mossa]


class Suolo:
	extends Node3D
	var alto: float = 0.0

	func quota(_x: float, _z: float) -> float:
		return alto
