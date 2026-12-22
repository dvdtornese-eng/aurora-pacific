extends Prova
## Volo a forze e momenti: i dati storici (o di riserva) confrontati con quello che l'aereo fa davvero in simulazione.

const DT: float = 1.0 / 60.0
const CACCIA: Array[String] = ["a6m", "f4u", "f6f", "p51", "p38", "p47"]


func _nuovo(tipo: String, quota: float, v: float, aiuti: AiutiVolo = null) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(tipo)
	a.modello = VoloFisico.new(SchedeVolo.scheda(a.tipo), aiuti if aiuti != null else AiutiVolo.pilota_ia())
	a.metti(Vector3(0.0, quota, 0.0), Vector3.FORWARD, v)
	a.comandi.manetta = 1.0
	return a


func _passo(a: Aereo, mondo: MondoSim) -> void:
	(a.modello as VoloFisico).passo(a, DT, mondo)


## ali piatte e quota tenuta, a mano (stick), senza toccare la manetta
func _livellato(a: Aereo, quota: float) -> void:
	var m: VoloFisico = a.modello as VoloFisico
	var vy: float = clampf((quota - a.pos.y) * 0.3, -8.0, 8.0)
	var n: float = 1.0 + (vy - a.vel.y) * 0.08
	var n0: float = m.n_centro
	a.comandi.beccheggio = clampf((n - n0) / maxf(m.n_su - n0, 0.2), 0.0, 1.0) if n >= n0 else -clampf((n0 - n) / maxf(n0 - m.n_giu, 0.2), 0.0, 1.0)
	a.comandi.rollio = clampf((-a.bancata * 2.0 + a.omega.z * 0.3) / maxf(m.rollio_massimo, 0.3), -1.0, 1.0)


func _velocita_massima(tipo: String, quota: float, da: float) -> float:
	var a: Aereo = _nuovo(tipo, quota, da * 0.95)
	var mondo: MondoSim = MondoSim.new()
	a.comandi.emergenza = true
	var prima: float = 0.0
	for i: int in 60 * 150:
		_livellato(a, quota)
		_passo(a, mondo)
		if i % 600 == 0:
			if i > 1800 and absf(a.tas - prima) < 0.15:
				break
			prima = a.tas
	return a.tas


## si sale tenendo una velocità (con la barra) e si legge l'energia guadagnata al secondo
func _sali(a: Aereo, v: float) -> void:
	var vy: float = clampf(a.vel.y + (a.tas - v) * 0.5, -10.0, a.tas * 0.5)
	_livellato(a, a.pos.y + vy / 0.3)


func _salita(tipo: String) -> float:
	var s: SchedeVolo.Scheda = SchedeVolo.scheda(StringName(tipo))
	var mondo: MondoSim = MondoSim.new()
	var meglio: float = -100.0
	var v: float = s.stallo_v * 1.35
	while v < s.vmax_sl * 0.7:
		var a: Aereo = _nuovo(tipo, 100.0, v)
		a.comandi.emergenza = true
		for i: int in 60 * 15:
			_sali(a, v)
			_passo(a, mondo)
		var e0: float = a.energia()
		var h0: float = a.pos.y
		for i: int in 60 * 8:
			_sali(a, v)
			_passo(a, mondo)
		# riportata al livello del mare: la quota raggiunta toglie un po' di densità
		var quota: float = (h0 + a.pos.y) * 0.5
		meglio = maxf(meglio, (a.energia() - e0) / 8.0 / MondoSim.densita_relativa(quota))
		v += 6.0
	return meglio


## velocità a cui il flusso si stacca rallentando in volo livellato, motore al minimo
func _stallo(tipo: String) -> float:
	var s: SchedeVolo.Scheda = SchedeVolo.scheda(StringName(tipo))
	var p: AiutiVolo = AiutiVolo.pilota_ia()
	p.anti_stallo = 0.0
	var a: Aereo = _nuovo(tipo, 50.0, s.stallo_v * 1.35, p)
	var mondo: MondoSim = MondoSim.new()
	a.comandi.manetta = 0.0
	var m: VoloFisico = a.modello as VoloFisico
	# si rallenta piano: finché c'è margine si tiene la quota
	for i: int in 60 * 90:
		_livellato(a, 50.0)
		_passo(a, mondo)
		if a.alfa >= m.alfa_critica - 0.004:
			return a.tas * sqrt(MondoSim.densita_relativa(a.pos.y))
	return 0.0


func prova_prestazioni_contro_i_dati() -> void:
	nota("tipo | vmax mare dato→misurato (m/s) | vmax quota | salita (m/s) | stallo (m/s) | CLmax, rendimento in salita")
	for tipo: String in SchedeVolo.tipi():
		var s: SchedeVolo.Scheda = SchedeVolo.scheda(StringName(tipo))
		var v0: float = _velocita_massima(tipo, 30.0, s.vmax_sl)
		var v1: float = _velocita_massima(tipo, s.quota_vmax, s.vmax_q)
		var sal: float = _salita(tipo)
		var st: float = _stallo(tipo)
		var stor: int = 0
		for f: String in s.fonti_usate:
			stor += 1
		nota("%s | %.1f→%.1f | %.1f@%d→%.1f | %.1f→%.1f | %.1f→%.1f | %.2f, %.2f | %d voci da storici" % [tipo, s.vmax_sl, v0, s.vmax_q, int(s.quota_vmax), v1, s.salita, sal, s.stallo_v, st, s.cl_max, s.rendimento_salita, stor])
		vicino(v0, s.vmax_sl, s.vmax_sl * 0.06, tipo + " velocità massima al mare")
		vicino(v1, s.vmax_q, s.vmax_q * 0.06, tipo + " velocità massima in quota")
		vicino(sal, s.salita, s.salita * 0.12, tipo + " salita iniziale")
		vicino(st, s.stallo_v, s.stallo_v * 0.08, tipo + " stallo livellato")
		if tipo == "p51":
			_confronto_jsbsim(v0, sal, st)



## solo un confronto da leggere: il modello di JSBSim non è una fonte (la sua licenza vieta l'uso commerciale)
func _confronto_jsbsim(v0: float, sal: float, st: float) -> void:
	if not FileAccess.file_exists("res://prove/nucleo/oro/jsbsim-p51d.json"):
		return
	var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://prove/nucleo/oro/jsbsim-p51d.json"))
	if not letto is Dictionary:
		return
	var d: Dictionary = letto
	var v_mare: Array = d.get("velocita_massima_67inhg", [])
	var salita: Dictionary = d.get("salita_iniziale_67inhg", {})
	var stallo: Dictionary = d.get("stallo_pulito_1g", {})
	if v_mare.is_empty() or not salita.has("migliore") or not stallo.has("cas_kmh"):
		return
	var prima: Dictionary = v_mare[0]
	var meglio: Dictionary = salita["migliore"]
	nota("  confronto P-51D con JSBSim (67 inHg, altra massa: %s kg): vmax mare %.0f contro %.0f m/s, salita %.1f contro %.1f, stallo %.0f contro %.0f" % [d.get("massa_kg", "?"), float(prima["tas_kmh"]) / 3.6, v0, float(meglio["salita_ms"]), sal, float(stallo["cas_kmh"]) / 3.6, st])


## ---------------- manovra ----------------

## virata sostenuta: si tiene la bancata e la quota a tutto motore finché la velocità si assesta; si tiene la migliore
func _virata_sostenuta(tipo: String) -> Vector2:
	var mondo: MondoSim = MondoSim.new()
	var meglio: float = 0.0
	var v_meglio: float = 0.0
	var gradi: float = 45.0
	while gradi <= 79.0:
		var a: Aereo = _nuovo(tipo, 500.0, SchedeVolo.scheda(StringName(tipo)).vmax_sl * 0.6)
		var m: VoloFisico = a.modello as VoloFisico
		a.comandi.emergenza = true
		var giro: float = 0.0
		var prima: Vector3 = Vector3.FORWARD
		var y0: float = 0.0
		for i: int in 60 * 50:
			var n: float = 1.0 / Numeri.coseno(gradi * Numeri.GRADI) + clampf((500.0 - a.pos.y) * 0.3 - a.vel.y, -15.0, 15.0) * 0.08
			var n0: float = m.n_centro
			a.comandi.beccheggio = clampf((n - n0) / maxf(m.n_su - n0, 0.2), 0.0, 1.0) if n >= n0 else -clampf((n0 - n) / maxf(n0 - m.n_giu, 0.2), 0.0, 1.0)
			a.comandi.rollio = clampf(((gradi * Numeri.GRADI - a.bancata) * 3.0 + a.omega.z * 0.3) / maxf(m.rollio_massimo, 0.3), -1.0, 1.0)
			_passo(a, mondo)
			var h: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
			if i == 60 * 35:
				prima = h
				y0 = a.pos.y
			elif i > 60 * 35:
				giro += Numeri.arcotan2(prima.cross(h).length(), prima.dot(h))
				prima = h
		# vale solo se la quota ha tenuto
		if absf(a.pos.y - y0) < 40.0 and giro / 15.0 > meglio:
			meglio = giro / 15.0
			v_meglio = a.tas
		gradi += 2.0
	return Vector2(Numeri.DUE_PI / maxf(meglio, 0.001), v_meglio)


## virata a strappo: bancata a 80° e barra tutta indietro; ritorna gradi/s medi nel secondo migliore
func _virata_istantanea(tipo: String, v: float) -> float:
	var mondo: MondoSim = MondoSim.new()
	var p: AiutiVolo = AiutiVolo.pilota_ia()
	var a: Aereo = _nuovo(tipo, 1000.0, v, p)
	var m: VoloFisico = a.modello as VoloFisico
	var meglio: float = 0.0
	var vie: PackedVector3Array = PackedVector3Array()
	for i: int in 60 * 4:
		a.comandi.rollio = clampf((80.0 * Numeri.GRADI - a.bancata) * 4.0 / maxf(m.rollio_massimo, 0.3), -1.0, 1.0)
		a.comandi.beccheggio = 1.0 if a.bancata > 1.0 else 0.0
		_passo(a, mondo)
		vie.append(a.vel.normalized())
		if i >= 60:
			meglio = maxf(meglio, Numeri.arcotan2(vie[i - 60].cross(vie[i]).length(), vie[i - 60].dot(vie[i])))
	return meglio / Numeri.GRADI


func _rollio(tipo: String, ias_kmh: float) -> float:
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _nuovo(tipo, 100.0, ias_kmh / 3.6, AiutiVolo.realistica())
	a.comandi.manetta = 0.7
	a.comandi.rollio = 1.0
	for i: int in 90:
		_passo(a, mondo)
	return -a.omega.z / Numeri.GRADI


func prova_virata_fra_tipi() -> void:
	var tempo: Dictionary = {}
	var strappo: Dictionary = {}
	for tipo: String in CACCIA:
		var sost: Vector2 = _virata_sostenuta(tipo)
		var ist: float = _virata_istantanea(tipo, 80.0)
		tempo[tipo] = sost.x
		strappo[tipo] = ist
		var raggio: float = 80.0 / (ist * Numeri.GRADI)
		nota("%s: giro sostenuto %.1f s a %.0f m/s; a strappo da 80 m/s %.1f°/s (raggio %.0f m)" % [tipo, sost.x, sost.y, ist, raggio])
		verifica(sost.x > 12.0 and sost.x < 40.0, "%s: giro sostenuto non plausibile %.1f s" % [tipo, sost.x])
	for altro: String in ["f4u", "f6f", "p51", "p38", "p47"]:
		verifica(float(tempo["a6m"]) < float(tempo[altro]) - 1.0, "lo Zero deve virare più stretto di " + altro)
		verifica(float(strappo["a6m"]) > float(strappo[altro]), "lo Zero a strappo deve battere " + altro)
	verifica(float(tempo["f6f"]) < float(tempo["p47"]), "l'Hellcat vira più stretto del Thunderbolt")


func prova_rollio() -> void:
	var r: Dictionary = {}
	for tipo: String in CACCIA:
		var lento: float = _rollio(tipo, 280.0)
		var svelto: float = _rollio(tipo, 450.0)
		r[tipo + "l"] = lento
		r[tipo + "s"] = svelto
		var s: SchedeVolo.Scheda = SchedeVolo.scheda(StringName(tipo))
		nota("%s: rollio %.0f°/s a 280 km/h (curva %.0f), %.0f°/s a 450 (curva %.0f)" % [tipo, lento, s.rollio_massimo(280.0) / Numeri.GRADI, svelto, s.rollio_massimo(450.0) / Numeri.GRADI])
		vicino(lento, s.rollio_massimo(280.0) / Numeri.GRADI, s.rollio_massimo(280.0) / Numeri.GRADI * 0.15, tipo + " rollio a 280")
		vicino(svelto, s.rollio_massimo(450.0) / Numeri.GRADI, s.rollio_massimo(450.0) / Numeri.GRADI * 0.15, tipo + " rollio a 450")
	verifica(float(r["a6ml"]) > float(r["f6fl"]) and float(r["a6ml"]) > float(r["f4ul"]), "piano, lo Zero rolla più svelto degli americani")
	verifica(float(r["a6ms"]) < float(r["a6ml"]) * 0.65, "oltre 370 km/h gli alettoni dello Zero si induriscono")
	verifica(float(r["a6ms"]) < float(r["f4us"]) * 0.6, "a 450 il Corsair rolla molto più dello Zero")


func prova_picchiata_e_velocita() -> void:
	var fine: Dictionary = {}
	for tipo: String in CACCIA:
		var mondo: MondoSim = MondoSim.new()
		var a: Aereo = _nuovo(tipo, 4000.0, 120.0, AiutiVolo.realistica())
		a.metti(Vector3(0.0, 4000.0, 0.0), Vector3(0.0, -1.0, -1.0), 120.0)
		a.comandi.emergenza = true
		var p: AiutiVolo = AiutiVolo.pilota_ia()
		(a.modello as VoloFisico).aiuti = p
		for i: int in 60 * 12:
			_passo(a, mondo)
		fine[tipo] = a.tas
		nota("%s: 12 s di picchiata a 45° da 120 m/s: %.0f m/s" % [tipo, a.tas])
	for veloce: String in ["f4u", "p47"]:
		verifica(float(fine[veloce]) > float(fine["a6m"]) + 10.0, veloce + " deve staccare lo Zero in picchiata")


func prova_virata_a_fondo_consuma_energia() -> void:
	for tipo: String in ["a6m", "f6f", "p51"]:
		var mondo: MondoSim = MondoSim.new()
		var dritto: Aereo = _nuovo(tipo, 1000.0, 120.0)
		var stretto: Aereo = _nuovo(tipo, 1000.0, 120.0)
		var m: VoloFisico = stretto.modello as VoloFisico
		var e0: float = dritto.energia()
		for i: int in 60 * 8:
			_livellato(dritto, 1000.0)
			_passo(dritto, mondo)
			stretto.comandi.rollio = clampf((75.0 * Numeri.GRADI - stretto.bancata) * 4.0 / maxf(m.rollio_massimo, 0.3), -1.0, 1.0)
			stretto.comandi.beccheggio = 1.0 if stretto.bancata > 1.0 else 0.0
			_passo(stretto, mondo)
		nota("%s: in 8 s energia dritto %+.0f m, in virata a fondo %+.0f m (velocità %.0f m/s)" % [tipo, dritto.energia() - e0, stretto.energia() - e0, stretto.tas])
		verifica(stretto.energia() - e0 < -100.0, tipo + ": la virata a fondo deve costare energia")
		verifica(stretto.tas < 100.0, tipo + ": la virata a fondo deve far perdere velocità")


## ---------------- ali colpite e stallo ----------------

func prova_ala_al_40_per_cento() -> void:
	for tipo: String in ["f6f", "a6m"]:
		var mondo: MondoSim = MondoSim.new()
		var libero: Aereo = _nuovo(tipo, 1500.0, 100.0, AiutiVolo.realistica())
		libero.comandi.manetta = 0.8
		libero.menomazioni.portanza_sx = 0.4
		for i: int in 60:
			_passo(libero, mondo)
		nota("%s senza aiuti, mani ferme, dopo 1 s: bancata %.0f°" % [tipo, libero.bancata / Numeri.GRADI])
		verifica(libero.bancata < -20.0 * Numeri.GRADI, tipo + ": con l'ala sinistra al 40% l'aereo deve rollare a sinistra")
		for profilo: AiutiVolo in [AiutiVolo.arcade(), AiutiVolo.personalizzata({"assistenza": 1.0, "anti_stallo": 1.0, "coordinazione": 1.0})]:
			var a: Aereo = _nuovo(tipo, 1500.0, 100.0, profilo)
			a.menomazioni.portanza_sx = 0.4
			var m: VoloFisico = a.modello as VoloFisico
			var peggio: float = 0.0
			var barra: float = 0.0
			for i: int in 60 * 8:
				# il giocatore: stick contro la bancata (con la virata assistita lo stick chiede già la bancata)
				a.comandi.rollio = clampf(-a.bancata * 2.0, -1.0, 1.0) if profilo.assist_virata < 0.5 else 0.0
				_passo(a, mondo)
				if i > 180:
					peggio = maxf(peggio, absf(a.bancata))
					barra = maxf(barra, absf(m.sup_rollio))
			nota("%s con aiuti (assist_virata %d): bancata massima %.1f°, alettone usato %.2f, quota %.0f" % [tipo, int(profilo.assist_virata), peggio / Numeri.GRADI, barra, a.pos.y])
			verifica(peggio < 15.0 * Numeri.GRADI, tipo + ": con gli aiuti le ali si tengono")
			verifica(barra > 0.05, tipo + ": tenere l'ala colpita deve costare alettone")


func prova_stallo_e_rimessa() -> void:
	for tipo: String in ["a6m", "f4u", "p51", "tbf"]:
		var mondo: MondoSim = MondoSim.new()
		var a: Aereo = _nuovo(tipo, 2000.0, 85.0, AiutiVolo.realistica())
		a.comandi.manetta = 0.2
		a.comandi.beccheggio = 1.0
		var massimo: float = 0.0
		var rollata: float = 0.0
		for i: int in 60 * 14:
			a.comandi.imbardata = 0.4 if i > 300 else 0.0
			_passo(a, mondo)
			massimo = maxf(massimo, a.stallo)
			if a.stallo > 0.5:
				rollata = maxf(rollata, absf(a.bancata))
		var y0: float = a.pos.y
		a.comandi.beccheggio = -0.2
		a.comandi.imbardata = 0.0
		a.comandi.manetta = 1.0
		var tempo: float = -1.0
		for i: int in 60 * 10:
			_passo(a, mondo)
			if tempo < 0.0 and a.stallo < 0.05 and a.tas > SchedeVolo.scheda(StringName(tipo)).stallo_v * 1.15:
				tempo = float(i) / 60.0
		nota("%s: stallo %.2f, bancata in stallo fino a %.0f°, rimesso in %.1f s perdendo %.0f m" % [tipo, massimo, rollata / Numeri.GRADI, tempo, y0 - a.pos.y])
		verifica(massimo > 0.8, tipo + ": barra tutta indietro senza aiuti deve stallare")
		verifica(tempo >= 0.0 and tempo < 6.0, tipo + ": lasciando la barra si rimette")
		var protetto: Aereo = _nuovo(tipo, 2000.0, 85.0, AiutiVolo.arcade())
		protetto.comandi.manetta = 0.2
		protetto.comandi.beccheggio = 1.0
		var peggio: float = 0.0
		for i: int in 60 * 14:
			_passo(protetto, mondo)
			peggio = maxf(peggio, protetto.stallo)
		verifica(peggio < 0.2, "%s: con anti stallo il flusso resta attaccato (%.2f)" % [tipo, peggio])


## ---------------- aiuti ----------------

func prova_arcade_e_pollice_solo() -> void:
	var mondo: MondoSim = MondoSim.new()
	for tipo: String in ["f4u", "f6f", "p51", "b25"]:
		var a: Aereo = _nuovo(tipo, 1200.0, 90.0, AiutiVolo.arcade())
		# manetta di crociera: la velocità di oggi è intorno agli 82 m/s
		a.comandi.manetta = 0.4
		for i: int in 120:
			_passo(a, mondo)
		# stick fermo: la direzione resta
		var via: Vector3 = a.vel.normalized()
		for i: int in 600:
			_passo(a, mondo)
		var deriva: float = Numeri.arcotan2(via.cross(a.vel.normalized()).length(), via.dot(a.vel.normalized())) / Numeri.GRADI
		verifica(deriva < 5.0, "%s: a stick fermo la direzione resta (%.1f°)" % [tipo, deriva])
		# un pollice: tutto a destra
		a.comandi.rollio = 1.0
		var y0: float = a.pos.y
		var giro: float = 0.0
		var reazione: float = -1.0
		var h0: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
		var h: Vector3 = h0
		for i: int in 60 * 6:
			_passo(a, mondo)
			var h1: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
			giro += Numeri.arcotan2(-h.cross(h1).y, h.dot(h1)) * -1.0
			h = h1
			if reazione < 0.0 and Numeri.arcotan2(h0.cross(h).length(), h0.dot(h)) > 3.0 * Numeri.GRADI:
				reazione = float(i) / 60.0
		var ritmo: float = absf(giro) / 6.0 / Numeri.GRADI
		nota("%s ARCADE, stick a destra: %.0f°/s medi in 6 s (oggi 69°/s), primi 3° dopo %.2f s, quota %+.0f m, bancata %.0f°, v %.0f m/s, deriva a mani ferme %.1f°" % [tipo, ritmo, reazione, a.pos.y - y0, a.bancata / Numeri.GRADI, a.tas, deriva])
		verifica(a.bancata > 0.6, tipo + ": stick a destra inclina a destra")
		verifica(absf(a.pos.y - y0) < 120.0, tipo + ": la virata assistita non fa cadere")
		verifica(ritmo > (40.0 if tipo != "b25" else 18.0), "%s: virata troppo pigra (%.0f°/s)" % [tipo, ritmo])
		verifica(reazione > 0.0 and reazione < (0.7 if tipo != "b25" else 1.4), "%s: risposta lenta (%.2f s)" % [tipo, reazione])
		# lasciato lo stick, le ali tornano piatte
		a.comandi.rollio = 0.0
		for i: int in 180:
			_passo(a, mondo)
		verifica(absf(a.bancata) < 5.0 * Numeri.GRADI, tipo + ": lasciato lo stick le ali tornano piatte")


## ---------------- tenuta e costo ----------------

func prova_comandi_a_caso_per_cinque_minuti() -> void:
	var caso: Caso = Caso.new(7)
	var mondo: MondoSim = MondoSim.new()
	var tipi_tutti: PackedStringArray = SchedeVolo.tipi()
	var rotti: int = 0
	var passi: int = 0
	# 5 minuti simulati per ciascuno dei due profili
	for profilo: int in 2:
		var a: Aereo = null
		for i: int in 60 * 300:
			if i % (60 * 25) == 0:
				var tipo: String = tipi_tutti[(i / 1500 + profilo * 5) % tipi_tutti.size()]
				a = _nuovo(tipo, 1500.0, 90.0, AiutiVolo.arcade() if profilo == 0 else AiutiVolo.realistica())
			if i % 30 == 0:
				var c: ComandiVolo = a.comandi
				c.rollio = caso.tra(-1.0, 1.0)
				c.beccheggio = caso.tra(-1.0, 1.0)
				c.imbardata = caso.tra(-1.0, 1.0)
				c.manetta = caso.numero()
				c.emergenza = caso.numero() > 0.7
				c.freno = caso.numero() > 0.9
				c.flap = 1.0 if caso.numero() > 0.85 else 0.0
				c.carrello = caso.numero() > 0.9
				if caso.numero() > 0.97:
					a.menomazioni.portanza_sx = caso.numero()
					a.menomazioni.portanza_dx = caso.numero()
					a.menomazioni.spinta = caso.numero()
					a.menomazioni.resistenza = caso.tra(1.0, 2.0)
					a.menomazioni.pilota = 1.0 if caso.numero() > 0.2 else 0.0
			_passo(a, mondo)
			passi += 1
			if not (a.pos.is_finite() and a.vel.is_finite() and a.omega.is_finite() and a.assetto.is_finite()) or absf(a.assetto.length() - 1.0) > 1e-4 or a.vel.length() > 351.0 or a.pos.y < -0.01:
				rotti += 1
	nota("%d passi, %d fuori dai limiti" % [passi, rotti])
	verifica(rotti == 0, "numeri non validi con comandi a caso")


func prova_stesso_risultato_due_volte() -> void:
	var impronte: Array[int] = []
	for volta: int in 2:
		var caso: Caso = Caso.new(99)
		var mondo: MondoSim = MondoSim.new()
		var a: Aereo = _nuovo("f4u", 1500.0, 100.0, AiutiVolo.arcade())
		var stato: PackedFloat64Array = PackedFloat64Array()
		for i: int in 3000:
			if i % 45 == 0:
				a.comandi.rollio = caso.tra(-1.0, 1.0)
				a.comandi.beccheggio = caso.tra(-1.0, 1.0)
			_passo(a, mondo)
			if i % 100 == 0:
				stato.append_array(PackedFloat64Array([a.pos.x, a.pos.y, a.pos.z, a.vel.x, a.vel.y, a.vel.z, a.assetto.w]))
		impronte.append(Numeri.impronta(stato))
	verifica(impronte[0] == impronte[1], "stessi comandi, stesso volo")


func prova_costo() -> void:
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _nuovo("f6f", 2000.0, 100.0, AiutiVolo.arcade())
	a.comandi.rollio = 0.4
	var t0: int = Time.get_ticks_usec()
	for i: int in 20000:
		_passo(a, mondo)
	var us: float = float(Time.get_ticks_usec() - t0) / 20000.0
	nota("VoloFisico.passo con aiuti: %.1f µs per passo (qui, senza finestra; sul telefono [DA VERIFICARE])" % us)
	verifica(us < 120.0, "passo troppo caro")
