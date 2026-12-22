class_name SchedeVolo
extends RefCounted
## Le schede di volo. Legge da dati/aerei/<id>.json la parte «volo» (coefficienti di maneggio e valori di riserva) e, dove
## ci sono, i dati della parte «storico», che vincono. Dai dati si ricavano tre numeri che rendono i dati veri per
## costruzione: il CL massimo dallo stallo, la potenza utile dalle due velocità massime, il rendimento a bassa
## velocità dalla salita. Il resto (curve di rollio, frequenze, durezze) è scritto nel json con la sua nota.

const RHO0: float = 1.225


class Scheda extends RefCounted:
	var tipo: StringName = &""
	var massa: float = 4000.0
	var massa_stallo: float = 4000.0
	var superficie: float = 25.0
	var apertura: float = 12.0
	var potenza_emergenza: float = 1200000.0   ## W nominali all'albero, tutti i motori
	var quota_militare: float = 0.9            ## militare / emergenza
	var vmax_sl: float = 140.0
	var vmax_q: float = 170.0
	var quota_vmax: float = 6000.0
	var salita: float = 15.0
	var stallo_v: float = 40.0
	var cd0: float = 0.022
	var k_indotta: float = 0.06
	var cla: float = 4.5
	var alfa0: float = -0.035
	var cl_max: float = 1.5
	var delta_cl_flap: float = 0.45
	var cd_flap: float = 0.07
	var cd_carrello: float = 0.025             ## con le ruote fuori; zero se sono fisse (già dentro cd0)
	var carrello_s: float = 10.0               ## secondi per uscire o rientrare; 0 = ruote fisse
	var cd_freno: float = 0.02
	var picchiata_freni: float = 0.0           ## m/s a cui si ferma una picchiata di 70° coi freni aperti; 0 = non ne ha
	var cd_freni_picchiata: float = 0.0
	var mach_critico: float = 0.72
	var v_duro: float = 170.0                  ## velocità indicata oltre cui l'equilibratore si indurisce, m/s
	var inerzia_rollio: float = 10000.0
	var wn_beccheggio: float = 3.0
	var wn_imbardata: float = 2.2
	var beta_max: float = 0.2
	var coppia: float = 0.1
	var v_crociera: float = 82.0
	var q_crociera: float = 4100.0
	var spinta_statica: float = 18000.0
	var rollio_kmh: PackedFloat64Array = PackedFloat64Array()
	var rollio_gradi: PackedFloat64Array = PackedFloat64Array()
	var fonti_usate: PackedStringArray = PackedStringArray()  ## voci prese dai dati storici
	# ricavati
	var potenza_sl: float = 1000000.0          ## potenza utile al livello del mare, W
	var potenza_q: float = 900000.0            ## potenza utile a quota_vmax, W
	var sigma_q: float = 0.54
	var rendimento_salita: float = 0.8
	var v_salita: float = 70.0

	func potenza_utile(quota: float, sigma: float) -> float:
		if quota <= quota_vmax:
			return lerpf(potenza_sl, potenza_q, clampf(quota / quota_vmax, 0.0, 1.0))
		return potenza_q * sigma / sigma_q

	## limite a bassa velocità: l'elica rende meno andando piano
	func rendimento(v: float) -> float:
		return lerpf(rendimento_salita, 1.0, clampf((v - v_salita) / maxf(vmax_sl - v_salita, 1.0), 0.0, 1.0))

	## rad/s con alettoni a fondo alla velocità indicata (km/h)
	func rollio_massimo(kmh: float) -> float:
		var n: int = rollio_kmh.size()
		if n == 0:
			return 1.0
		if kmh <= rollio_kmh[0]:
			return rollio_gradi[0] * clampf(kmh / rollio_kmh[0], 0.25, 1.0) * Numeri.GRADI
		for i: int in range(1, n):
			if kmh <= rollio_kmh[i]:
				var t: float = (kmh - rollio_kmh[i - 1]) / (rollio_kmh[i] - rollio_kmh[i - 1])
				return lerpf(rollio_gradi[i - 1], rollio_gradi[i], t) * Numeri.GRADI
		return rollio_gradi[n - 1] * clampf(rollio_kmh[n - 1] / kmh, 0.5, 1.0) * Numeri.GRADI

	## resistenza in volo livellato a 1 g, N
	func resistenza_livellata(v: float, quota: float) -> float:
		var sigma: float = MondoSim.densita_relativa(quota)
		var qs: float = 0.5 * SchedeVolo.RHO0 * sigma * v * v * superficie
		var cl: float = massa * Numeri.G / qs
		var mach: float = v / (340.3 * sqrt(1.0 - 2.25577e-5 * quota))
		var oltre: float = maxf(0.0, mach - mach_critico)
		return qs * (cd0 + k_indotta * cl * cl + 6.0 * oltre * oltre + 0.08 * oltre)

	## salita migliore a livello del mare con la potenza d'emergenza, m/s
	func salita_migliore() -> float:
		var meglio: float = -1000.0
		var v: float = stallo_v * 1.25
		while v < vmax_sl * 0.8:
			var spinta: float = minf(potenza_sl * rendimento(v) / v, spinta_statica)
			meglio = maxf(meglio, (spinta - resistenza_livellata(v, 0.0)) * v / (massa * Numeri.G))
			v += 1.0
		return meglio

	func ricava() -> void:
		cl_max = 2.0 * massa_stallo * Numeri.G / (SchedeVolo.RHO0 * superficie * stallo_v * stallo_v)
		var ar: float = apertura * apertura / superficie
		cla = Numeri.DUE_PI * ar / (ar + 2.6)
		k_indotta = 1.0 / (Numeri.PIG * 0.8 * ar)
		q_crociera = 0.5 * SchedeVolo.RHO0 * v_crociera * v_crociera
		spinta_statica = potenza_emergenza * 0.012
		sigma_q = MondoSim.densita_relativa(quota_vmax)
		v_salita = stallo_v * 1.8
		potenza_sl = resistenza_livellata(vmax_sl, 0.0) * vmax_sl
		potenza_q = resistenza_livellata(vmax_q, quota_vmax) * vmax_q
		var basso: float = 0.3
		var alto: float = 1.6
		for i: int in 30:
			rendimento_salita = 0.5 * (basso + alto)
			if salita_migliore() > salita:
				alto = rendimento_salita
			else:
				basso = rendimento_salita


static var _cache: Dictionary = {}


## gli aerei che hanno una scheda di volo
static func tipi() -> PackedStringArray:
	var t: PackedStringArray = PackedStringArray()
	for k: StringName in DatiAerei.tipi():
		if not DatiAerei.parte(k, "volo").is_empty():
			t.append(k)
	return t


static func scheda(tipo: StringName) -> Scheda:
	var chiave: StringName = tipo
	if _cache.has(chiave):
		return _cache[chiave]
	if DatiAerei.parte(chiave, "volo").is_empty():
		push_error("SchedeVolo: tipo senza scheda: " + chiave)
		chiave = &"f4u"
	var s: Scheda = _costruisci(chiave, DatiAerei.parte(chiave, "volo"))
	_cache[chiave] = s
	return s


static func _costruisci(tipo: StringName, d: Dictionary) -> Scheda:
	var s: Scheda = Scheda.new()
	s.tipo = tipo
	var st: Dictionary = DatiAerei.parte(tipo, "storico")
	s.massa = _dato(s, d, st, "massa_combattimento_kg")
	s.superficie = _dato(s, d, st, "superficie_alare_m2")
	s.apertura = _dato(s, d, st, "apertura_m")
	s.stallo_v = _dato(s, d, st, "stallo_pulito_ms")
	s.vmax_sl = _dato(s, d, st, "vmax_livello_mare_ms")
	s.vmax_q = _dato(s, d, st, "vmax_quota_ms")
	s.quota_vmax = float(d["quota_vmax_m"])
	s.salita = _dato(s, d, st, "salita_iniziale_ms")
	s.massa_stallo = s.massa
	if s.fonti_usate.has("stallo_pulito_ms"):
		var voce: Dictionary = st["stallo_pulito_ms"]
		if voce.get("massa_kg") != null:
			s.massa_stallo = float(voce["massa_kg"])
	if s.fonti_usate.has("vmax_quota_ms"):
		var voce_q: Dictionary = st["vmax_quota_ms"]
		if voce_q.get("quota_m") != null:
			s.quota_vmax = float(voce_q["quota_m"])
	var motori: float = float(d.get("motori", 1))
	var emergenza: float = _dato(s, d, st, "potenza_emergenza_kw")
	var militare: float = _dato(s, d, st, "potenza_militare_kw")
	# i dati storici danno la potenza di un motore nei bimotori solo se lo scrive: qui si confronta con la riserva
	var riserva_em: float = float(d["potenza_emergenza_kw"])
	if motori > 1.0 and emergenza < riserva_em * 0.75:
		emergenza *= motori
		militare *= motori
	emergenza = maxf(emergenza, militare)
	s.potenza_emergenza = emergenza * 1000.0
	s.quota_militare = clampf(militare / emergenza, 0.7, 0.92)
	s.cd0 = float(d["cd0"])
	if d.get("carrello_fisso", false):
		s.carrello_s = 0.0
		s.cd_carrello = 0.0
	else:
		s.carrello_s = _dato(s, d, st, "carrello_s")
	s.mach_critico = float(d["mach_critico"])
	s.v_duro = float(d["v_duro_ms"])
	var kx: float = float(d["giratore_rollio"]) * s.apertura
	s.inerzia_rollio = s.massa * kx * kx
	s.wn_beccheggio = float(d["wn_beccheggio"])
	s.wn_imbardata = float(d["wn_imbardata"])
	s.coppia = float(d["coppia"])
	s.cd_freno = float(d.get("cd_freno", 0.02))
	s.delta_cl_flap = float(d.get("delta_cl_flap", s.delta_cl_flap))
	s.picchiata_freni = float(d.get("picchiata_freni_ms", 0.0))
	if s.picchiata_freni > 0.0:
		# la resistenza dei freni che ferma una picchiata di 70° (seno 0,94) a quella velocità, a 2000 m (densità 0,82), motore al minimo
		s.cd_freni_picchiata = s.massa * Numeri.G * 0.94 / (0.5 * RHO0 * 0.82 * s.picchiata_freni * s.picchiata_freni * s.superficie) - s.cd0
	var curva: Array = d["rollio_kmh_gradi"]
	for punto: Array in curva:
		s.rollio_kmh.append(float(punto[0]))
		s.rollio_gradi.append(float(punto[1]))
	s.ricava()
	return s


static func _dato(s: Scheda, d: Dictionary, st: Dictionary, nome: String) -> float:
	if st.has(nome):
		var voce: Dictionary = st[nome]
		if voce.get("v") != null:
			s.fonti_usate.append(nome)
			return float(voce["v"])
	return float(d[nome])
