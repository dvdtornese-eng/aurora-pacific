extends Prova
## Ciò che brucia a terra e in porto (effetti/terra.gd, effetti/colonne/): da lontano guida la colonna, da vicino c'è il fuoco vero,
## e sul telefono dodici incendi costano quanto uno.

const POSTO: Vector3 = Vector3(9000.0, 0.0, -7000.0)

var _palco: Node3D
var _viste: Dictionary[int, VistaMezzo] = {}
var _camera: Camera3D


func _effetti(profilo: String = "mobile") -> Effetti:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 1000.0
	_viste.clear()
	_palco = Node3D.new()
	_palco.position = -Mondo.origine
	radice.add_child(_palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	_camera = Camera3D.new()
	radice.add_child(_camera)
	e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	e.imposta_camera(_camera)
	e.metti_viste(_viste)
	_guarda_da(e, 1000.0)
	return e


func _guarda_da(e: Effetti, metri: float) -> void:
	_camera.position = Vector3(0.0, 200.0, metri)
	_passa(e, 0.1)


func _passa(e: Effetti, secondi: float) -> void:
	for i: int in maxi(1, roundi(secondi * 20.0)):
		Mondo.tempo += 0.05
		e.fotogramma(0.05)


func _a_terra(m: Mezzo, id: int, tipo: StringName, dove: Vector3) -> void:
	m.id = id
	m.tipo = tipo
	m.pos = POSTO + dove
	var v := VistaTerra.new()
	_palco.add_child(v)
	v.prepara(m, load("res://profili/mobile.tres") as ProfiloGrafico)
	_viste[id] = v


func _bersaglio(id: int, tipo: StringName, brucia: StringName, in_piedi: bool, dove: Vector3 = Vector3.ZERO) -> Installazione:
	var x := Installazione.new()
	x.brucia = brucia
	x.vivo = in_piedi
	_a_terra(x, id, tipo, dove)
	return x


func _disegni(nodo: Node) -> int:
	var n: int = 0
	for f: Node in nodo.find_children("*", "MultiMeshInstance3D", true, false):
		n += int((f as MultiMeshInstance3D).visible and (f as MultiMeshInstance3D).multimesh.visible_instance_count != 0)
	return n


func prova_dodici_colonne_in_una_chiamata() -> void:
	for profilo: String in ["mobile", "high"]:
		var e: Effetti = _effetti(profilo)
		for i: int in EffettiTerra.COLONNE:
			_bersaglio(50 + i, &"hangar_caccia", &"nero", false, Vector3(i * 400.0, 0.0, -20000.0))
		_passa(e, 0.1)
		uguale(e.terra.colonne.quanti(), EffettiTerra.COLONNE, "%s: ogni incendio ha la sua colonna" % profilo)
		uguale(e.terra.vicini(), 0, "%s: a venti chilometri niente fuochi piccoli" % profilo)
		uguale(_disegni(e.scoppi), 1, "%s: da lontano, un disegno solo per tutte" % profilo)
		# una di troppo: lascia il posto la più lontana, non l'ultima arrivata
		_bersaglio(90, &"hangar_caccia", &"nero", false, Vector3(0.0, 0.0, -300.0))
		_passa(e, 0.1)
		verifica(e.terra.colonne.acceso(90), "%s: l'incendio più vicino ha sempre la colonna" % profilo)
		uguale(e.terra.colonne.quanti(), EffettiTerra.COLONNE, "%s: il tetto delle colonne tiene" % profilo)


## la colonna di una nave in fiamme le va dietro tutta intera: resta la stessa forma, solo più in là
func prova_la_colonna_segue_la_nave() -> void:
	var e: Effetti = _effetti()
	var c: Colonne = e.terra.colonne
	c.accendi(7, POSTO, EffettiTerra.COLONNA_NAVE, EffettiTerra.GIA_DA)
	var prima: PackedFloat32Array = c._accesi[7].righe.duplicate()
	c.sposta(7, POSTO + Vector3(Colonne.SEGUE * 0.5, 0.0, 0.0))
	verifica(c._accesi[7].righe == prima, "un passo piccolo non riscrive niente")
	c.sposta(7, POSTO + Vector3(40.0, 0.0, -25.0))
	var fuori: int = 0
	for i: int in c._righe:
		var o: int = i * Scoppi.NUMERI
		fuori += int(absf(c._accesi[7].righe[o] - prima[o] - 40.0) > 0.1 or absf(c._accesi[7].righe[o + 8] - prima[o + 8] + 25.0) > 0.1
			or c._accesi[7].righe[o + 4] != prima[o + 4])
	uguale(fuori, 0, "ogni sbuffo si è spostato quanto la nave")
	c.spegni(7)
	c.sposta(7, POSTO)
	verifica(not c.acceso(7), "spenta, resta dov'è e si dirada")
	e.queue_free()


## una colonna è una massa sola: a qualunque grandezza ogni sbuffo tocca il successivo, quando si vedono
func prova_le_colonne_non_si_spezzano() -> void:
	var e: Effetti = _effetti()
	var strati: Array = RicetteScoppi.LUNGHE[&"colonna"]["strati"]
	var grandezze: Dictionary[float, bool] = {}
	for come: StringName in EffettiTerra.COME:
		if EffettiTerra.COME[come].x > 0.0:
			grandezze[EffettiTerra.COME[come].x] = true
			for tipo: StringName in EffettiTerra.FUOCHI:
				grandezze[EffettiTerra.COME[come].x * float(EffettiTerra.FUOCHI[tipo][2])] = true
	for scala: float in grandezze:
		var righe: PackedFloat32Array = e.scoppi.righe(&"colonna", POSTO, scala, EffettiTerra.GIA_DA)
		for s: int in 2:
			var r: Dictionary = strati[s]
			var primo: int = 0 if s == 0 else int(strati[0]["n"])
			var sbuffi: Array[Vector4] = []                       # dove, raggio
			for i: int in int(r["n"]):
				var o: int = (primo + i) * Scoppi.NUMERI
				var vita: float = righe[o + 10]
				var t: float = fposmod(Mondo.tempo - righe[o + 3], vita)
				if t > vita * 0.08 and t < vita * 0.75:           # dopo si sta sciogliendo apposta
					var k: float = r["attrito"]
					var arrivo: Vector3 = Vector3(Mondo.vento.x, 0.0, Mondo.vento.y) * float(r["vento"]) + Vector3(0.0, float(r["spinta"]) / k, 0.0)
					var parte: Vector3 = Vector3(righe[o + 1], righe[o + 5], righe[o + 9])
					var dove: Vector3 = Vector3(righe[o], righe[o + 4], righe[o + 8]) + arrivo * t + (parte - arrivo) * ((1.0 - exp(-k * t)) / k)
					sbuffi.append(Vector4(dove.x, dove.y, dove.z, lerpf(righe[o + 2], righe[o + 6], pow(t / vita, r["cresce"]))))
			sbuffi.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.y < b.y)
			var peggio: float = 0.0
			for i: int in sbuffi.size() - 1:
				var a: Vector4 = sbuffi[i]
				var b: Vector4 = sbuffi[i + 1]
				peggio = maxf(peggio, Vector3(a.x - b.x, a.y - b.y, a.z - b.z).length() / (0.5 * (a.w + b.w)))
			verifica(peggio < 1.35, "colonna ×%.2f, strato %d: il salto più largo è %.2f raggi" % [scala, s, peggio])


func prova_righe_dichiarate_e_vere() -> void:
	var e: Effetti = _effetti()
	for nome: StringName in RicetteScoppi.LUNGHE:
		var quante: int = 0
		for s: Dictionary in RicetteScoppi.LUNGHE[nome]["strati"]:
			quante += int(s["n"])
		uguale(quante, int(RicetteScoppi.LUNGHE[nome]["righe"]), "%s: le righe dichiarate" % nome)
		uguale(e.scoppi.righe(nome, POSTO, 1.0, 0.0).size(), quante * Scoppi.NUMERI, "%s: e quelle scritte" % nome)


## il fumogeno dei mortai segna un punto: solo fumo bianco, che comincia da niente quando la storia lo accende; niente fuoco, niente scoppio
func prova_il_fumogeno_segna_e_non_brucia() -> void:
	for profilo: String in ["mobile", "high"]:
		var e: Effetti = _effetti(profilo)
		var x: Installazione = _bersaglio(70, &"fumogeno", &"bianco", true)
		_passa(e, 0.2)
		uguale(e.terra.fumogeni.quanti(), 0, "%s: finché nessuno lo spara non c'è fumo" % profilo)
		x.vivo = false
		var scoppio := Evento.new()
		scoppio.tipo = Evento.Tipo.ESPLOSIONE
		scoppio.chi = 70
		verifica(e.terra.salta(scoppio), "%s: si apre senza palla di fuoco" % profilo)
		_passa(e, 0.2)
		verifica(e.terra.fumogeni.acceso(70), "%s: il fumo bianco c'è" % profilo)
		uguale(e.terra.colonne.quanti(), 0, "%s: e non è la colonna nera di un incendio" % profilo)
		uguale(e.terra.vicini(), 0, "%s: sotto non c'è fuoco" % profilo)
		var righe: PackedFloat32Array = e.scoppi.righe(&"fumogeno", POSTO, 1.0, 0.0)
		var nate: int = 0
		for i: int in righe.size() / Scoppi.NUMERI:
			nate += int(righe[i * Scoppi.NUMERI + 3] <= Mondo.tempo + 0.01)
		verifica(nate <= 4, "%s: quello appena nato si riconosce, è ancora piccolo (%d sbuffi)" % [profilo, nate])


## da lontano la colonna, da vicino il fuoco vero; tornando indietro il fuoco si toglie e il suo posto è di nuovo libero
func prova_il_fuoco_vero_solo_da_vicino() -> void:
	var e: Effetti = _effetti()
	_bersaglio(60, &"corazzata_in_porto", &"nero", false)
	_guarda_da(e, 20000.0)
	uguale(e.terra.vicini(), 0, "a 20 km solo la colonna")
	verifica(e.terra.colonne.acceso(60), "a 20 km la colonna c'è")
	_guarda_da(e, 2500.0)
	uguale(e.terra.vicini(), 1, "a 2,5 km brucia la nafta")
	_guarda_da(e, 3500.0)
	uguale(e.terra.vicini(), 1, "fra 3,2 e 3,8 km non si accende e spegne in continuazione")
	_guarda_da(e, 5000.0)
	uguale(e.terra.vicini(), 0, "oltre non serve più")
	uguale(e.scoppi.vivi(), 0, "e il posto è libero")
	verifica(e.terra.colonne.acceso(60), "la colonna resta")


## chi salta su comincia da zero; chi bruciava da prima è già tutto acceso; la fila di aerei salta pezzo per pezzo
func prova_un_bersaglio_che_cade_prende_fuoco() -> void:
	var e: Effetti = _effetti()
	var x: Installazione = _bersaglio(61, &"caccia_parcheggiati", &"medio", true)
	_passa(e, 0.5)
	uguale(e.terra.vicini(), 0, "finché è in piedi non brucia")
	x.vivo = false
	var colpo := Evento.new(Evento.Tipo.ESPLOSIONE, x.pos)
	colpo.chi = 61
	colpo.nome = &"caccia_parcheggiati"
	colpo.forza = 3.0
	e.evento(colpo)
	_passa(e, 0.1)
	uguale(e.terra.vicini(), 1, "colpito: la fila prende fuoco")
	var subito: int = e.scoppi.vivi()
	_passa(e, 1.8)
	verifica(e.scoppi.vivi() > subito, "e gli aerei saltano uno dopo l'altro (%d scoppi, poi %d)" % [subito, e.scoppi.vivi()])
	var nuova: Array = e.terra.colonne.get("_accesi")[61].righe
	var nate: int = 0
	for i: int in nuova.size() / Scoppi.NUMERI:
		nate += int(nuova[i * Scoppi.NUMERI + 3] <= Mondo.tempo)
	verifica(nate < nuova.size() / Scoppi.NUMERI / 2, "la sua colonna comincia da zero: %d sbuffi già nati" % nate)


## il replay butta tutto e ricomincia a metà: gli incendi devono tornare senza che nessuno mandi un evento
func prova_dopo_svuota_gli_incendi_tornano() -> void:
	var e: Effetti = _effetti()
	_bersaglio(62, &"hangar_caccia", &"nero", false)
	_passa(e, 0.1)
	e.svuota()
	uguale(e.terra.colonne.quanti(), 0, "svuota toglie tutto")
	_passa(e, 0.1)
	uguale(e.terra.vicini(), 1, "e il fuoco torna")
	verifica(e.terra.colonne.acceso(62), "con la sua colonna")


func prova_i_fuochi_di_sfondo_non_sono_bersagli() -> void:
	var e: Effetti = _effetti()
	e.terra.sfondo([{ "pos": [POSTO.x, POSTO.z - 15000.0], "tipo": "corazzata_in_porto", "brucia": "nero" }, { "pos": [POSTO.x + 500.0, POSTO.z] }])
	_passa(e, 0.1)
	uguale(e.terra.colonne.quanti(), 2, "due colonne di scena")
	uguale(e.terra.vicini(), 1, "e il fuoco sotto a quella vicina")
	e.svuota()
	e.terra.sfondo([])
	_passa(e, 0.1)
	uguale(e.terra.colonne.quanti(), 0, "nella missione dopo non ci sono più")


func prova_lo_sbarramento_smette_quando_glielo_dicono() -> void:
	var e: Effetti = _effetti()
	var b := Batteria.new()
	b.a_tutti = true
	_a_terra(b, 63, &"flak_76", Vector3(0.0, 0.0, -9000.0))
	_passa(e, 0.1)
	verifica(e.terra.sbarramenti.acceso(63), "si vede da lontano, prima che tiri a noi")
	uguale(_disegni(e.scoppi), 1, "uno sbarramento, una chiamata")
	b.accesa = true
	_passa(e, 0.1)
	verifica(e.terra.sbarramenti.acceso(63), "mentre spara")
	b.accesa = false
	_passa(e, 0.1)
	verifica(not e.terra.sbarramenti.acceso(63), "ha smesso: non nasce più niente")
	uguale(_disegni(e.scoppi), 1, "ma il fumo che c'è finisce la sua vita")
	Mondo.tempo += 120.0
	_passa(e, 0.1)
	uguale(_disegni(e.scoppi), 0, "due minuti dopo il cielo è pulito")
	var muta := Batteria.new()
	_a_terra(muta, 64, &"flak_76", Vector3.ZERO)
	_passa(e, 0.1)
	verifica(not e.terra.sbarramenti.acceso(64), "una batteria qualunque non riempie il cielo")


## i nomi nei dati delle missioni devono dire qualcosa agli effetti
func prova_ogni_missione_sa_come_brucia() -> void:
	var visti: int = 0
	for f: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not f.ends_with(".json"):
			continue
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + f))
		for b: Dictionary in m.get("bersagli", []) + (m.get("ambiente", {}) as Dictionary).get("fumi", []):
			visti += 1
			verifica(EffettiTerra.COME.has(StringName(b.get("brucia", "nero"))), "%s: «%s» è un modo di bruciare" % [f, b.get("brucia", "nero")])
	verifica(visti > 10, "bersagli guardati: %d" % visti)
