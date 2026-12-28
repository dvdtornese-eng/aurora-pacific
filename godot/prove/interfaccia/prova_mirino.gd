extends Prova
## Il pallino dell'anticipo dice la verità: chi ci porta sopra il mirino e spara, prende. Si prova con i colpi del nucleo (la
## balistica vera, senza dispersione), un aereo per volta, col nemico che attraversa e mentre si vira. Fino al 22/12 il conto usava
## 870 m/s per tutti, senza aria e senza virata: a 550 m il colpo passava a 20 m dal nemico con un Wildcat e a 70 con uno Zero.

const Segni := preload("res://interfaccia/hud/segni.gd")
const PASSO: float = 1.0 / 120.0
const AEREI: Array[StringName] = [&"f4f", &"p40", &"sbd", &"f6f", &"f4u", &"p38", &"a6m"]


## di quanto passa lontano dal nemico (m) un colpo del gruppo che fa più danno, col muso puntato sul pallino
func _scarto(tipo: StringName, dist: float, gradi: float, incidenza: float) -> float:
	var armi: Armi = Armi.new()
	var io: Aereo = Aereo.new()
	io.tipo = tipo
	io.pos = Vector3(0, 2000, 0)
	io.vel = Vector3(0, 0, -120)
	io.tas = 120.0
	io.danni = Danni.new()
	(io.danni as Danni).armamento = armi.armamento(tipo)
	var nemico: Vector3 = io.pos + Vector3(0, 0, -dist)
	var vn: Vector3 = Vector3(sin(deg_to_rad(gradi)), 0, -cos(deg_to_rad(gradi))) * 110.0
	# si vira: la traiettoria resta indietro rispetto al muso di qualche grado
	io.vel = io.vel.rotated(Vector3.UP, deg_to_rad(incidenza))
	var punto: Vector3 = Segni.punto_di_tiro(io, io.pos, nemico, vn)
	io.assetto = Basis.looking_at((punto - io.pos).normalized(), Vector3.UP)
	var g: Armi.Gruppo = Segni.gruppo_che_conta(io)
	var a: Armi.Armamento = (io.danni as Danni).armamento
	a.versori(true)
	var media: Vector3 = Vector3.ZERO
	var bocca: Vector3 = Vector3.ZERO
	for i: int in g.bocche.size():
		media += a._versori[a.gruppi.find(g)][i]
		bocca += g.bocche[i] / g.bocche.size()
	var bal: Balistica = Balistica.new(armi)
	bal.lancia(io.pos + io.assetto * bocca, io.vel + io.assetto * media.normalized() * g.arma.velocita, g.arma.indice, 1, 0, false, 0.0, true)
	var meglio: float = INF
	var nessuno: Array[Aereo] = []
	for i: int in int(g.arma.vita / PASSO):
		if bal.quanti == 0:
			break
		var prima: Vector3 = bal.pos[0] - (nemico + vn * (i * PASSO))
		bal.passo(PASSO, nessuno, null, null, null)
		if bal.quanti == 0:
			break
		var dopo: Vector3 = bal.pos[0] - (nemico + vn * ((i + 1) * PASSO))
		meglio = minf(meglio, Geometry3D.get_closest_point_to_segment(Vector3.ZERO, prima, dopo).length())
	return meglio


func prova_chi_segue_il_pallino_prende() -> void:
	for tipo: StringName in AEREI:
		var riga: PackedStringArray = []
		for caso: Array in [[250.0, 0.0, 0.0], [250.0, 45.0, 5.0], [400.0, 45.0, 0.0], [400.0, 90.0, 5.0], [550.0, 60.0, 5.0]]:
			var ora: float = _scarto(tipo, caso[0], caso[1], caso[2])
			riga.append("%d m %d° %d°: %.1f" % [caso[0], caso[1], caso[2], ora])
			verifica(ora < 2.5, "%s a %d m, di %d gradi: il colpo passa a %.1f m" % [tipo, caso[0], caso[1], ora])
		nota("%s: %s" % [tipo, " · ".join(riga)])
