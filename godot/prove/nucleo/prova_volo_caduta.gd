extends Prova
## Gli aerei perduti cadono in modo credibile: ogni danno la sua caduta, fino allo schianto che segna Danni.

const DT: float = 1.0 / 60.0

var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


class Caduta extends RefCounted:
	var secondi: float = 0.0
	var velocita: float = 0.0        ## all'impatto
	var discesa: float = 0.0         ## m/s medi in verticale nell'ultima metà
	var giri_rollio: float = 0.0
	var giri_prua: float = 0.0
	var bancata: float = 0.0         ## all'impatto
	var muso_giu: float = 0.0        ## seno dell'angolo del muso sotto l'orizzonte, all'impatto
	var lontano: float = 0.0         ## m percorsi in orizzontale
	var primo_secondo: float = 0.0   ## m di quota persi nel primo secondo
	var salto_max: float = 0.0       ## massima rotazione in un passo, rad
	var impronta: int = 0


func _cade(tipo: StringName, stato: Danni.Stato, id: int = 5, quota: float = 1000.0, prima: Danni.Stato = Danni.Stato.VOLA) -> Caduta:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = tipo
	a.metti(Vector3(0.0, quota, 0.0), Vector3(0.0, 0.0, -1.0), 95.0)
	var d: Danni = Danni.prepara(a, _sagome, _armi)
	d.stato = stato if prima == Danni.Stato.VOLA else prima
	a.vivo = false
	var m: VoloCaduta = VoloCaduta.new()
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(3)
	var mondo: MondoSim = MondoSim.new()
	var c: Caduta = Caduta.new()
	var meta: Vector2 = Vector2.ZERO
	var n: int = 0
	while d.presente() and n < 60 * 120:
		n += 1
		if prima != Danni.Stato.VOLA and n == 180:
			d.stato = stato
		var q0: Quaternion = a.assetto
		var p0: Vector3 = a.pos
		m.passo(a, DT, mondo)
		c.salto_max = maxf(c.salto_max, 2.0 * (q0.inverse() * a.assetto).get_axis().length() * absf((q0.inverse() * a.assetto).get_angle()) * 0.5)
		var giro: Vector3 = a.assetto * a.omega
		c.giri_rollio += absf(a.omega.z) * DT / TAU
		c.giri_prua += absf(giro.y) * DT / TAU
		if n == 60:
			c.primo_secondo = quota - a.pos.y
		if meta == Vector2.ZERO and a.pos.y < quota * 0.5:
			meta = Vector2(n * DT, a.pos.y)
		if not a.pos.is_finite() or not a.assetto.is_finite():
			break
		c.velocita = a.vel.length()
		c.bancata = a.bancata
		c.muso_giu = -a.avanti().y
		c.lontano += Vector2(a.pos.x - p0.x, a.pos.z - p0.z).length()
		d.passo(a, DT, eventi, caso, mondo)
	c.secondi = n * DT
	c.discesa = meta.y / maxf(c.secondi - meta.x, 0.01)
	c.impronta = Numeri.impronta(PackedFloat64Array([a.pos.x, a.pos.z, a.vel.y, a.assetto.x, a.assetto.w, float(n)]))
	verifica(d.stato == Danni.Stato.SCHIANTATO, "%s: finisce in mare (stato %d dopo %.0f s)" % [tipo, d.stato, c.secondi])
	uguale(eventi.conta(Eventi.Tipo.SPLASH), 1, "un solo tuffo")
	verifica(c.salto_max < 0.2, "%s: nessuno scatto nell'assetto (%.2f rad in un passo)" % [tipo, c.salto_max])
	verifica(c.primo_secondo < 8.0, "%s: all'inizio non precipita di colpo (%.1f m nel primo secondo)" % [tipo, c.primo_secondo])
	return c


func _racconta(nome: String, c: Caduta) -> void:
	nota("%s: %.0f s da 1000 m, %.0f m più in là, impatto a %.0f m/s, muso giù %.0f°, bancata %.0f°, %.1f giri di rollio, %.1f di prua" % [
			nome, c.secondi, c.lontano, c.velocita, rad_to_deg(asin(clampf(c.muso_giu, -1.0, 1.0))), rad_to_deg(c.bancata), c.giri_rollio, c.giri_prua])


func prova_ogni_danno_la_sua_caduta() -> void:
	var fumo: Caduta = _cade(&"a6m", Danni.Stato.CADUTA_FUMO)
	var spirale: Caduta = _cade(&"a6m", Danni.Stato.SPIRALE)
	var vite: Caduta = _cade(&"a6m", Danni.Stato.VITE)
	var pezzi: Caduta = _cade(&"a6m", Danni.Stato.SMEMBRATO)
	_racconta("in fumo", fumo)
	_racconta("in spirale", spirale)
	_racconta("in vite", vite)
	_racconta("senza un'ala", pezzi)
	verifica(fumo.secondi > pezzi.secondi, "chi ha solo il motore fermo resta in aria più di chi ha perso un'ala")
	verifica(fumo.secondi > 18.0 and fumo.secondi < 60.0, "in fumo: una discesa che si vede ma finisce")
	verifica(fumo.muso_giu > 0.1 and fumo.muso_giu < 0.95, "in fumo: muso giù, non a piombo")
	verifica(spirale.velocita > 110.0 and spirale.giri_prua > 0.4, "in spirale: accelera e gira")
	verifica(vite.giri_prua > 3.0 and vite.velocita < 80.0, "in vite: molti giri, discesa lenta")
	verifica(vite.muso_giu > 0.6 and vite.muso_giu < 0.95, "in vite: muso circa 55° sotto l'orizzonte")
	verifica(pezzi.giri_rollio > 4.0, "senza un'ala: rolla di continuo")
	verifica(pezzi.secondi < 20.0, "senza un'ala: va giù in fretta")


func prova_cambia_caduta_senza_scatti() -> void:
	# prima in fumo, dopo tre secondi si stacca un'ala
	var c: Caduta = _cade(&"g4m", Danni.Stato.SMEMBRATO, 9, 1500.0, Danni.Stato.CADUTA_FUMO)
	verifica(c.giri_rollio > 3.0, "l'ala persa a metà caduta si vede (%.1f giri)" % c.giri_rollio)


func prova_uguali_a_parita_di_dati_e_diverse_fra_aerei() -> void:
	uguale(_cade(&"d3a", Danni.Stato.SPIRALE, 4).impronta, _cade(&"d3a", Danni.Stato.SPIRALE, 4).impronta, "stesso aereo, stessa caduta")
	verifica(_cade(&"d3a", Danni.Stato.SPIRALE, 4).impronta != _cade(&"d3a", Danni.Stato.SPIRALE, 6).impronta, "due aerei non cadono in copia")


func prova_tutti_i_tipi_da_ogni_assetto() -> void:
	var caso: Caso = Caso.new(11)
	var mondo: MondoSim = MondoSim.new()
	for tipo: StringName in DatiAerei.tipi():
		for stato: Danni.Stato in [Danni.Stato.CADUTA_FUMO, Danni.Stato.SPIRALE, Danni.Stato.VITE, Danni.Stato.SMEMBRATO]:
			var a: Aereo = Aereo.new()
			a.id = caso.stato % 90
			a.tipo = tipo
			a.metti(Vector3(0.0, 2500.0, 0.0), Vector3(caso.tra(-1.0, 1.0), caso.tra(-3.0, 3.0), 0.3), caso.tra(20.0, 170.0))
			var d: Danni = Danni.prepara(a, _sagome, _armi)
			d.stato = stato
			var m: VoloCaduta = VoloCaduta.new()
			for i: int in 60 * 15:
				m.passo(a, DT, mondo)
			verifica(a.pos.is_finite() and a.assetto.is_finite() and absf(a.assetto.length() - 1.0) < 0.001 and a.vel.length() < 260.0 and a.vel.y < 0.0,
					"%s stato %d: dopo 15 s scende, numeri sani (v %.0f)" % [tipo, stato, a.vel.length()])
