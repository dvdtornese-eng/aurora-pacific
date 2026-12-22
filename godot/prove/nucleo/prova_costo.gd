extends Prova
## Quanto costa un passo di battaglia con 12, 27, 40 e 80 aerei: decide se il nucleo resta in GDScript (limite scelto in
## G1-ARCHITETTURA: 4 ms per passo con 40 aerei su un iPhone, dove non è ancora stato misurato).
## Qui non c'è missione né scena: gli stessi pezzi della Battaglia, nello stesso ordine, col giocatore che vola da solo.

const DT: float = 1.0 / 60.0
const RISCALDO: int = 720    ## passi non misurati: il tempo di arrivare addosso
const VOCI: Array[String] = ["squadre", "decisioni", "separazione", "volo", "balistica", "danni", "urti", "sparo"]

var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


func _misura(quanti: int, passi: int, fisici: int) -> PackedFloat64Array:
	var aerei: Array[Aereo] = []
	var squadre: Array[Squadriglia] = []
	var caso: Caso = Caso.new(1942)
	var eventi: Eventi = Eventi.new()
	var bal: Balistica = Balistica.new(_armi)
	var mondo: MondoSim = MondoSim.new()
	var coord: Coordinatore = Coordinatore.new()
	var sit: Situazione = Situazione.new()
	var piloti: Dictionary[int, Autopilota] = {}
	bal.letalita = 0.05    # nessuno cade: si misura sempre lo stesso numero di aerei
	for i: int in quanti:
		var a: Aereo = Aereo.new()
		var mio: bool = i % 8 < 4
		a.id = i + 1
		a.squadra = Mezzo.USA if mio else Mezzo.GIAPPONE
		a.tipo = &"f4u" if mio else &"a6m"
		var g: int = i / 4
		a.metti(Vector3(600.0 * (g / 2) + 40.0 * (i % 4), 1500.0, 700.0 if mio else -700.0), Vector3(0.0, 0.0, -1.0 if mio else 1.0), 100.0)
		Danni.prepara(a, _sagome, _armi)
		if i == 0:
			a.giocatore = true
			var v: VoloArcade = VoloArcade.new()
			v.inizia(a)
			v.muri = false
			a.modello = v
		else:
			a.pilota = PilotaIA.new(a, ProfiliIA.Esperienza.VETERANO, 7)
			if i <= fisici:
				a.modello = VoloFisico.new(SchedeVolo.scheda(a.tipo))
				piloti[a.id] = Autopilota.new()
			else:
				a.modello = VoloLontano.new()
		aerei.append(a)
		if i % 4 == 0:
			squadre.append(Squadriglia.new(i + 1, 0.7))
		squadre.back().aggiungi(a)
	for s: Squadriglia in squadre:
		s.disponi(&"finger_four", true)
		s.ordina(Squadriglia.Ordine.ATTACK, aerei)
	sit.aerei = aerei
	sit.mondo = mondo
	var somma: PackedFloat64Array = PackedFloat64Array()
	somma.resize(VOCI.size() + 2)
	var colpi: int = 0
	var sparano: int = 0
	var manovre: Dictionary[StringName, int] = {}
	for n: int in range(-RISCALDO, passi):
		if n == 0:
			somma.fill(0.0)
			colpi = 0
		var t: int = Time.get_ticks_usec()
		var da: int = t
		aerei[0].comandi.rollio = 0.6 if posmod(n, 240) < 120 else -0.6
		aerei[0].comandi.fuoco = posmod(n, 240) < 60
		coord.aggiorna(squadre, aerei, DT)
		t = _segna(somma, 0, t)
		for a: Aereo in aerei:
			if a.pilota != null:
				(a.pilota as PilotaIA).decidi(a, sit, DT)
		t = _segna(somma, 1, t)
		coord.anticollisione(squadre, aerei)
		t = _segna(somma, 2, t)
		for a: Aereo in aerei:
			if piloti.has(a.id):
				piloti[a.id].comanda(a, DT)
			(a.modello as ModelloVolo).passo(a, DT, mondo)
		t = _segna(somma, 3, t)
		bal.passo(DT, aerei, mondo, eventi, caso)
		t = _segna(somma, 4, t)
		for a: Aereo in aerei:
			(a.danni as Danni).passo(a, DT, eventi, caso, mondo)
		t = _segna(somma, 5, t)
		Danni.collisioni(aerei, DT, eventi)
		t = _segna(somma, 6, t)
		for a: Aereo in aerei:
			_armi.spara(a, bal, eventi, DT, caso)
			_armi.difesa(a, aerei, bal, eventi, DT, caso)
		t = _segna(somma, 7, t)
		eventi.svuota()
		coord.eventi.clear()
		if n >= 0 and n % 60 == 0:
			for a: Aereo in aerei:
				sparano += 1 if a.intento.fuoco else 0
				manovre[a.intento.nota] = manovre.get(a.intento.nota, 0) + 1
		colpi += bal.quanti
		var tutto: float = float(Time.get_ticks_usec() - da)
		somma[VOCI.size()] += tutto
		somma[VOCI.size() + 1] = maxf(somma[VOCI.size() + 1], tutto)
	var testo: String = ""
	for k: int in VOCI.size():
		testo += "%s %.2f, " % [VOCI[k], somma[k] / passi / 1000.0]
	var vivi: int = 0
	for a: Aereo in aerei:
		vivi += 1 if a.vivo else 0
	nota("%d aerei (%d col volo fisico): %.2f ms per passo, massimo %.1f · %s%d colpi in volo, vivi alla fine %d" % [quanti, fisici,
			somma[VOCI.size()] / passi / 1000.0, somma[VOCI.size() + 1] / 1000.0, testo, colpi / passi, vivi])
	nota("   sparano %d su %d, manovre %s" % [sparano, quanti * passi / 60, manovre])
	return somma


func _segna(somma: PackedFloat64Array, k: int, t: int) -> int:
	var ora: int = Time.get_ticks_usec()
	somma[k] += ora - t
	return ora


func prova_costo_di_un_passo() -> void:
	for q: int in [12, 27, 40, 80]:
		var s: PackedFloat64Array = _misura(q, 600, 0)
		verifica(s[VOCI.size()] / 600.0 < 250.0 * q, "%d aerei: sotto 0,25 ms per aereo e per passo anche su una macchina lenta" % q)
	_misura(27, 600, 8)
	_misura(40, 600, 8)
