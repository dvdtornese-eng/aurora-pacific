extends SceneTree
## Prova numerica della scossa (effetti/scossa/scossa.gd): niente scena, niente grafica. Esce con codice 0 se tutte le
## regole reggono, con 1 se ne cade almeno una, e dice quale.
## Si esegue da riga di comando, dalla copia del progetto:
##   godot --headless --path /tmp/fx-scossa --script prove/scossa.gd

const FOTOGRAMMA: float = 1.0 / 60.0
## Tolleranza per «è identità»: 1e-4 su spostamento e angoli.
const TOLLERANZA_IDENTITA: float = 1e-4
## Tolleranza per i confronti sui massimi, in radianti e metri.
const TOLLERANZA_MASSIMI: float = 1e-6
## Il massimo che una cosa può fare fra due fotogrammi a 60 Hz (gradi).
const SCATTO_MASSIMO_GRADI: float = 0.9

var _errori: PackedStringArray = PackedStringArray()
var _controlli: int = 0


func _initialize() -> void:
	_prova_massimi()
	_prova_quiete()
	_prova_calo_lineare()
	_prova_ritardo_suono()
	_prova_distanza_ed_energia()
	_prova_coda_scoppi()
	_prova_colpo()
	_prova_sparo_e_frequenza()
	_prova_ripetibile()
	_prova_scatti()
	_prova_riduci_movimento()
	_prova_intensita_zero()

	if _errori.is_empty():
		print("OK: tutte le regole della scossa reggono (%d controlli)." % _controlli)
		quit(0)
	else:
		for e: String in _errori:
			printerr("FALLITO: " + e)
		printerr("PROVA NON SUPERATA: %d controlli falliti su %d." % [_errori.size(), _controlli])
		quit(1)


func _verifica(condizione: bool, messaggio: String) -> void:
	_controlli += 1
	if not condizione:
		_errori.append(messaggio)


## Il tempo del fotogramma k: contato a numeri interi, così non si accumula errore.
func _t(k: int) -> float:
	return float(k) * FOTOGRAMMA


func _angoli(s: ScossaCamera) -> Vector3:
	return s.spostamento.basis.get_euler(EULER_ORDER_YXZ)


func _spostamento_m(s: ScossaCamera) -> Vector3:
	return s.spostamento.origin


## Massimi attesi, scritti qui dalla regola (gradi e metri), indipendenti dal codice della scossa.
func _attesi(vista: StringName, mirino: bool) -> Array:
	var ang: Vector3 = Vector3(1.6, 1.6, 2.2)
	var pos: float = 0.35
	if vista == &"cabina":
		ang = Vector3(0.8, 0.8, 1.1)
		pos = 0.03
	if mirino:
		ang = ang * 0.25
		pos = pos * 0.25
	return [Vector3(deg_to_rad(ang.x), deg_to_rad(ang.y), deg_to_rad(ang.z)), pos]


# ---------------------------------------------------------------- regola: i massimi non si superano mai

func _prova_massimi() -> void:
	var casi: Array = [[&"esterna", false], [&"cabina", false], [&"esterna", true], [&"cabina", true]]
	for caso: Array in casi:
		var vista: StringName = caso[0]
		var mirino: bool = caso[1]
		var s := ScossaCamera.new()
		s.vista = vista
		s.mirino = mirino
		var mx: Vector3 = Vector3.ZERO
		var mp: float = 0.0
		var attesi: Array = _attesi(vista, mirino)
		var lim: Vector3 = attesi[0]
		var lim_pos: float = attesi[1]
		s.aggiorna(0.0, 0.0)
		# venti scoppi insieme, vicinissimi e forti: la coda ne tiene 8, il trauma deve restare entro 1
		for i: int in 20:
			s.scoppio(0.0, 5.0)
		# e in più quattro colpi pieni da direzioni diverse, sparo e tremolio al massimo: la somma va contro i limiti
		s.colpito(Vector3(0, 1, 0), 1.0)
		s.colpito(Vector3(1, 0, 0), 1.0)
		s.colpito(Vector3(-1, 1, 1), 1.0)
		s.colpito(Vector3(1, -1, 0), 1.0)
		for k: int in range(1, 301):
			if k < 240:
				s.sparo(1.0)
				s.buffet(1.0)
			s.aggiorna(_t(k), FOTOGRAMMA)
			var e: Vector3 = _angoli(s)
			var p: Vector3 = _spostamento_m(s)
			mx = Vector3(maxf(mx.x, absf(e.x)), maxf(mx.y, absf(e.y)), maxf(mx.z, absf(e.z)))
			mp = maxf(mp, p.length())
			_verifica(absf(e.x) <= lim.x + TOLLERANZA_MASSIMI, "[%s mirino=%s] beccheggio %.5f rad sopra il massimo %.5f" % [vista, mirino, absf(e.x), lim.x])
			_verifica(absf(e.y) <= lim.y + TOLLERANZA_MASSIMI, "[%s mirino=%s] imbardata %.5f rad sopra il massimo %.5f" % [vista, mirino, absf(e.y), lim.y])
			_verifica(absf(e.z) <= lim.z + TOLLERANZA_MASSIMI, "[%s mirino=%s] rollio %.5f rad sopra il massimo %.5f" % [vista, mirino, absf(e.z), lim.z])
			_verifica(p.length() <= lim_pos + TOLLERANZA_MASSIMI, "[%s mirino=%s] spostamento %.5f m sopra il massimo %.5f" % [vista, mirino, p.length(), lim_pos])
			_verifica(s.trauma <= 1.0 + TOLLERANZA_MASSIMI, "[%s mirino=%s] trauma %.4f sopra 1" % [vista, mirino, s.trauma])
		# non deve essere banale: su almeno un asse la scossa arriva ad almeno un decimo del massimo
		var frazione: float = maxf(mx.x / lim.x, maxf(mx.y / lim.y, mx.z / lim.z))
		_verifica(frazione > 0.1, "[%s mirino=%s] la scossa non supera un decimo del massimo: prova vuota (%.3f)" % [vista, mirino, frazione])
		print("massimi [%s mirino=%s]: beccheggio %.3f°, imbardata %.3f°, rollio %.3f°, spostamento %.4f m" % [
			vista, mirino, rad_to_deg(mx.x), rad_to_deg(mx.y), rad_to_deg(mx.z), mp])


# ---------------------------------------------------------------- regola: dopo 3 s senza eventi è identità

func _prova_quiete() -> void:
	var s := ScossaCamera.new()
	s.scoppio(0.0, 1.0)
	s.sparo(1.0)
	s.buffet(1.0)
	s.colpito(Vector3(1, 0.5, 0), 1.0)
	s.aggiorna(0.0, 0.0)
	# un solo giro di eventi, poi silenzio: dopo 3 secondi deve tornare identità
	for k: int in range(1, 60 * 4 + 1):
		if k < 60:
			s.sparo(1.0)
			s.buffet(1.0)
		s.aggiorna(_t(k), FOTOGRAMMA)
	var e: Vector3 = _angoli(s)
	var p: Vector3 = _spostamento_m(s)
	_verifica(p.length() < TOLLERANZA_IDENTITA and absf(e.x) < TOLLERANZA_IDENTITA and absf(e.y) < TOLLERANZA_IDENTITA and absf(e.z) < TOLLERANZA_IDENTITA,
			"dopo 3 s senza eventi lo spostamento non è identità: spostamento %s, angoli %s" % [str(p), str(e)])
	_verifica(s.trauma == 0.0, "dopo 3 s senza eventi il trauma non è zero: %f" % s.trauma)


# ---------------------------------------------------------------- regola: il trauma cala in modo lineare

func _prova_calo_lineare() -> void:
	var s := ScossaCamera.new()
	s.scoppio(0.0, 1.0)
	s.aggiorna(0.0, 0.0)
	s.scoppio(0.0, 1.0)
	# il trauma entra a 8 al secondo: in 0,2 s è pieno, poi cala di 1,4 al secondo
	s.aggiorna(0.2, 0.2)
	_verifica(absf(s.trauma - 0.72) < 1e-5, "il trauma non entra a 8 al secondo e cala di 1,4 (atteso 0,72 dopo 0,2 s, letto %f)" % s.trauma)
	s.aggiorna(0.45, 0.25)
	_verifica(absf(s.trauma - 0.37) < 1e-5, "il trauma non cala in modo lineare (atteso 0,37, letto %f)" % s.trauma)


# ---------------------------------------------------------------- regola: il suono arriva dopo distanza / 340

func _prova_ritardo_suono() -> void:
	var s := ScossaCamera.new()
	s.aggiorna(0.0, 0.0)
	s.scoppio(170.0, 1.0)  # il suono arriva dopo 0,5 s esatti
	var prima_dell_arrivo: bool = true
	for k: int in range(0, 30):
		s.aggiorna(_t(k), FOTOGRAMMA)
		if s.trauma > 0.0:
			prima_dell_arrivo = false
	_verifica(prima_dell_arrivo, "il trauma di uno scoppio a 170 m è entrato prima dei 0,5 s del suono")
	s.aggiorna(_t(30), FOTOGRAMMA)
	_verifica(s.trauma > 0.0, "a 0,5 s, quando arriva il suono di uno scoppio a 170 m, il trauma è ancora zero")


# ---------------------------------------------------------------- regola: il trauma cala con la distanza e con l'energia

func _prova_distanza_ed_energia() -> void:
	var lontano := ScossaCamera.new()
	lontano.aggiorna(0.0, 0.0)
	lontano.scoppio(401.0, 1.0)  # oltre 400 m·energia: non si sente
	var sentito: bool = false
	for k: int in range(1, 60 * 3 + 1):
		lontano.aggiorna(_t(k), FOTOGRAMMA)
		if lontano.trauma > 0.0:
			sentito = true
	_verifica(not sentito, "uno scoppio a 401 m con energia 1 si sente ancora (oltre il raggio di 400 m)")

	var forte := ScossaCamera.new()
	forte.aggiorna(0.0, 0.0)
	forte.scoppio(500.0, 2.0)  # energia 2: il raggio arriva a 800 m, dentro
	var arrivato: float = 0.0
	for k: int in range(1, 60 * 3 + 1):
		forte.aggiorna(_t(k), FOTOGRAMMA)
		arrivato = maxf(arrivato, forte.trauma)
	_verifica(arrivato > 0.0, "uno scoppio a 500 m con energia 2 non si sente: l'energia non allarga il raggio")


# ---------------------------------------------------------------- regola: la coda ha posti fissi (8)

func _prova_coda_scoppi() -> void:
	var s := ScossaCamera.new()
	s.aggiorna(0.0, 0.0)
	for i: int in 100:
		s.scoppio(100.0 + float(i), 1.0)
	var quando: PackedFloat64Array = s.get("_scoppi_quando")
	_verifica(quando.size() == ScossaCamera.CODA_SCOPPI, "la coda degli scoppi non ha posti fissi: %d invece di %d" % [quando.size(), ScossaCamera.CODA_SCOPPI])


# ---------------------------------------------------------------- regola: il colpo spinge nella sua direzione e rientra

func _prova_colpo() -> void:
	var s := ScossaCamera.new()
	s.aggiorna(0.0, 0.0)
	s.colpito(Vector3(0, 1, 0), 1.0)
	var picco: float = 0.0
	var picco_nella_direzione: bool = true
	var dopo_25_centesimi: float = 0.0
	for k: int in range(1, 60 * 1 + 1):
		s.aggiorna(_t(k), FOTOGRAMMA)
		var p: Vector3 = _spostamento_m(s)
		if p.length() > picco:
			picco = p.length()
		if p.length() > 0.0 and p.dot(Vector3(0, 1, 0)) <= 0.0:
			picco_nella_direzione = false
		if k == 15:  # 15 fotogrammi a 60 Hz = 0,25 s
			dopo_25_centesimi = p.length()
	_verifica(picco > 0.05, "il colpo non spinge la camera: picco %.4f m" % picco)
	_verifica(picco_nella_direzione, "il colpo spinge la camera fuori dalla sua direzione")
	_verifica(dopo_25_centesimi < 0.02 * picco, "il colpo non rientra in 0,25 s: resta %.4f m su un picco di %.4f m" % [dopo_25_centesimi, picco])


# ---------------------------------------------------------------- regola: lo sparo vibra a circa 14 Hz e non si somma

func _prova_sparo_e_frequenza() -> void:
	var s := ScossaCamera.new()
	s.aggiorna(0.0, 0.0)
	var cambi: int = 0
	var precedente: float = 0.0
	# sparo continuo per 10 s: il livello non deve superare 1
	for k: int in range(1, 60 * 10 + 1):
		s.sparo(1.0)
		s.aggiorna(_t(k), FOTOGRAMMA)
		var livello: float = s.get("_sparo_livello")
		_verifica(livello <= 1.0 + TOLLERANZA_MASSIMI, "il livello dello sparo supera 1: %f" % livello)
		# conta i cambi di segno del beccheggio nel secondo centrale (a regime)
		if k > 60 * 5 and k <= 60 * 6:
			var b: float = _angoli(s).x
			if precedente != 0.0 and signf(b) != signf(precedente) and b != 0.0:
				cambi += 1
			precedente = b
	# 14 Hz = 28 cambi di segno al secondo: con un margine largo
	_verifica(cambi >= 20 and cambi <= 36, "lo sparo non vibra a circa 14 Hz: %d cambi di segno al secondo (attesi circa 28)" % cambi)
	print("sparo: %d cambi di segno del beccheggio nel secondo a regime (circa 28 per 14 Hz)" % cambi)


# ---------------------------------------------------------------- regola: stesso tempo e stessi eventi = stessa scossa

func _sequenza(s: ScossaCamera, fotogrammi: int) -> PackedFloat64Array:
	var dati := PackedFloat64Array()
	s.aggiorna(0.0, 0.0)
	for k: int in range(1, fotogrammi + 1):
		var t: float = _t(k)
		if k == 60:
			s.scoppio(120.0, 1.0)
		if k == 120:
			s.colpito(Vector3(1, 0.5, 0), 0.8)
		if k >= 180 and k < 300:
			s.sparo(0.9)
		if k >= 240 and k < 360:
			s.buffet(0.7)
		if k == 330:
			s.scoppio(0.0, 1.0)
		s.aggiorna(t, FOTOGRAMMA)
		var e: Vector3 = _angoli(s)
		var p: Vector3 = _spostamento_m(s)
		dati.append_array([e.x, e.y, e.z, p.x, p.y, p.z])
	return dati


func _prova_ripetibile() -> void:
	var a: PackedFloat64Array = _sequenza(ScossaCamera.new(), 600)
	var b: PackedFloat64Array = _sequenza(ScossaCamera.new(), 600)
	_verifica(a == b, "due giri uguali danno risultati diversi: la scossa non è deterministica")
	_verifica(a.size() == 3600, "la sequenza non ha tutti i valori attesi")


# ---------------------------------------------------------------- regola: niente scatti (meno di 0,9° per fotogramma)

func _prova_scatti() -> void:
	var s := ScossaCamera.new()
	s.aggiorna(0.0, 0.0)
	var peggiore: float = 0.0
	var quando_peggiore: float = 0.0
	var precedente: Quaternion = s.spostamento.basis.get_rotation_quaternion()
	for k: int in range(1, 60 * 8 + 1):
		var t: float = _t(k)
		# tutto insieme, al massimo: scoppio vicino, due colpi, sparo e tremolio pieni
		if k == 60:
			s.scoppio(0.0, 1.0)
		if k == 90:
			s.colpito(Vector3(0, 1, 0), 1.0)
			s.colpito(Vector3(1, 0, 0), 1.0)
		if k >= 60 and k < 300:
			s.sparo(1.0)
			s.buffet(1.0)
		s.aggiorna(t, FOTOGRAMMA)
		var q: Quaternion = s.spostamento.basis.get_rotation_quaternion()
		var salto: float = rad_to_deg(precedente.angle_to(q))
		if salto > peggiore:
			peggiore = salto
			quando_peggiore = t
		precedente = q
	print("scatti: salto peggiore fra due fotogrammi a 60 Hz: %.3f° (a %.3f s)" % [peggiore, quando_peggiore])
	_verifica(peggiore < SCATTO_MASSIMO_GRADI, "la scossa a scatti: %.3f° fra due fotogrammi a 60 Hz (limite 0,9°), a %.3f s" % [peggiore, quando_peggiore])
	_verifica(peggiore > 0.0, "la scossa non si muove affatto: prova vuota")


# ---------------------------------------------------------------- regola: riduci movimento lascia il 15% e niente rollio

func _prova_riduci_movimento() -> void:
	var s := ScossaCamera.new()
	s.riduci_movimento = true
	s.aggiorna(0.0, 0.0)
	var max_becch: float = 0.0
	var max_rollio: float = 0.0
	var max_pos: float = 0.0
	s.scoppio(0.0, 1.0)
	s.colpito(Vector3(0, 1, 1), 1.0)
	s.sparo(1.0)
	s.buffet(1.0)
	for k: int in range(1, 60 * 4 + 1):
		if k < 240:
			s.sparo(1.0)
			s.buffet(1.0)
		s.aggiorna(_t(k), FOTOGRAMMA)
		var e: Vector3 = _angoli(s)
		max_becch = maxf(max_becch, absf(e.x))
		max_rollio = maxf(max_rollio, absf(e.z))
		max_pos = maxf(max_pos, _spostamento_m(s).length())
	_verifica(max_rollio < 1e-9, "con riduci movimento resta rollio: %f rad" % max_rollio)
	var tetto_becch: float = deg_to_rad(1.6) * 0.15 + TOLLERANZA_MASSIMI
	_verifica(max_becch <= tetto_becch, "con riduci movimento il beccheggio supera il 15%%: %.5f rad, tetto %.5f" % [max_becch, tetto_becch])
	_verifica(max_becch > 0.0, "con riduci movimento non si muove nulla: prova vuota")
	_verifica(max_pos <= 0.35 * 0.15 + TOLLERANZA_MASSIMI, "con riduci movimento lo spostamento supera il 15%%: %.5f m" % max_pos)


# ---------------------------------------------------------------- regola: intensità 0 è identità

func _prova_intensita_zero() -> void:
	var s := ScossaCamera.new()
	s.intensita = 0.0
	s.aggiorna(0.0, 0.0)
	s.scoppio(0.0, 1.0)
	s.colpito(Vector3(1, 1, 0), 1.0)
	s.sparo(1.0)
	s.aggiorna(0.0, 0.0)
	var ok: bool = true
	for k: int in range(1, 120):
		s.aggiorna(_t(k), FOTOGRAMMA)
		var e: Vector3 = _angoli(s)
		if _spostamento_m(s).length() > TOLLERANZA_IDENTITA or absf(e.x) > TOLLERANZA_IDENTITA or absf(e.y) > TOLLERANZA_IDENTITA or absf(e.z) > TOLLERANZA_IDENTITA:
			ok = false
	_verifica(ok, "con intensità 0 la scossa non è ferma")
