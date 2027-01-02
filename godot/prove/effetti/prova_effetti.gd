extends Prova
## Gli effetti del combattimento, senza scheda grafica: si controllano i numeri scritti nei disegni e le regole delle ricette.
## Com'è bello lo dicono le foto (strumenti/effetti/scatta.sh); qui si ferma ciò che si romperebbe senza accorgersene.

const POSTO: Vector3 = Vector3(9000.0, 500.0, -7000.0)
const TETTO_TELEFONO_MB: float = 12.0
const TETTO_COMPUTER_MB: float = 38.0

var _palco: Node3D
var _viste: Dictionary[int, VistaMezzo] = {}


func _effetti(profilo: String = "mobile") -> Effetti:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	_viste.clear()
	_palco = Node3D.new()
	_palco.position = -Mondo.origine
	radice.add_child(_palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	var camera := Camera3D.new()
	radice.add_child(camera)
	e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	e.imposta_camera(camera)
	e.metti_viste(_viste)
	return e


func _aereo(id: int, tipo: StringName = &"a6m") -> Aereo:
	var a := Aereo.new()
	a.id = id
	a.tipo = tipo
	a.metti(POSTO, Vector3(0.0, 0.0, -110.0), 110.0)
	var v := VistaAereo.new()
	_palco.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	_viste[id] = v
	return a


func _evento(tipo: Evento.Tipo, chi: int = -1, forza: float = 1.0, nome: StringName = &"") -> Evento:
	var e := Evento.new(tipo, POSTO + Vector3(1.0, 0.0, 0.5))
	e.chi = chi
	e.da = 2
	e.forza = forza
	e.nome = nome
	e.verso = Vector3(0.0, 0.0, -1.0)
	e.vel = Vector3(0.0, 0.0, -110.0)
	return e


func _passa(e: Effetti, secondi: float) -> void:
	for i: int in roundi(secondi * 60.0):
		Mondo.tempo += 1.0 / 60.0
		for v: VistaMezzo in _viste.values():
			v.mezzo.pos += v.mezzo.vel / 60.0
			v.passo_fatto()
			v.disegna(1.0, 1.0 / 60.0)
		e.fotogramma(1.0 / 60.0)


func prova_ogni_evento_si_vede_senza_errori() -> void:
	for profilo: String in ["mobile", "high"]:
		var e: Effetti = _effetti(profilo)
		_aereo(1)
		_aereo(2, &"f6f")
		for t: int in Evento.Tipo.values():
			for chi: int in [1, 77, -1]:                   # un aereo in scena, uno già tolto, nessuno
				for forza: float in [0.0, 0.4, 3.0]:
					for nome: StringName in [&"", &"m2_50", &"nero", &"mare", &"aereo"]:
						e.evento(_evento(t as Evento.Tipo, chi, forza, nome))
			_passa(e, 0.05)
		verifica(e.scoppi.vivi() > 0, "%s: qualcosa si vede" % profilo)
		verifica(e.scoppi.vivi() <= (Scoppi.POSTI_TELEFONO if profilo == "mobile" else Scoppi.POSTI_PC), "%s: il numero di scoppi ha un tetto" % profilo)
		e.svuota()
		uguale(e.scoppi.vivi(), 0, "%s: svuota toglie gli scoppi" % profilo)
		uguale(e.traccianti.in_volo(), 0, "%s: svuota toglie i traccianti" % profilo)
		uguale(e.aerei.quanti(), 0, "%s: svuota spegne gli aerei" % profilo)
		_passa(e, 0.05)
		e.queue_free()


## Davide, 16/12: quando le ruote toccano si vede il fumo delle gomme; in mare no
func prova_le_gomme_fumano_al_tocco() -> void:
	var e: Effetti = _effetti()
	_aereo(1, &"f6f")
	e.scoppi._camera.global_position = Mondo.in_scena(POSTO + Vector3(0.0, 0.0, 40.0))
	e.evento(_evento(Evento.Tipo.TOCCO, 1, 2.0, &"mare"))
	uguale(e.scoppi._colpetto_n, 0, "in mare le gomme non fumano")
	e.evento(_evento(Evento.Tipo.TOCCO, 1, 2.0, &"cv"))
	uguale(e.scoppi._colpetto_n, 4, "due sbuffi per ruota, non di più")


## 22/12: un aereo che esplode esce subito dalla simulazione; l'evento arriva quando la sua vista non c'è già più
func prova_aereo_gia_tolto_esplode_da_aereo() -> void:
	var e: Effetti = _effetti()
	e.evento(_evento(Evento.Tipo.ESPLOSIONE, 5, 1.0, &"aereo"))
	uguale(e.scoppi._posti[0].nome, &"aereo", "è lo scoppio di un aereo, non di un deposito")


## visto nelle foto: quando il fumo diventa fuoco la scia di prima si chiudeva di colpo e restava un vuoto
func prova_il_fuoco_comincia_dentro_il_fumo() -> void:
	var fx: Effetti = _effetti()
	_aereo(7)
	fx.evento(_evento(Evento.Tipo.FUMO, 7, 1.0, &"nero"))
	_passa(fx, 1.0)
	fx.evento(_evento(Evento.Tipo.INCENDIO, 7, 1.0, &"serbatoio"))
	_passa(fx, 0.04)
	var s: EffettiAerei.Stato = fx.aerei._stati[7]
	uguale(s.stile, &"brucia", "la scia nuova è il fuoco")
	uguale(s.prima, &"fumo_scuro", "quella di prima esce ancora un attimo: le due punte si accavallano")
	_passa(fx, 0.1)
	uguale(s.prima, &"", "poi resta solo il fuoco")
	fx.queue_free()


## 22/12: un serbatoio bucato lascia una riga bianca, e smette quando il carburante finisce o l'aereo cade
func prova_la_riga_bianca_del_carburante() -> void:
	var fx: Effetti = _effetti()
	_aereo(7)
	fx.evento(_evento(Evento.Tipo.PERDITA, 7, 0.2))
	_passa(fx, 1.0)
	verifica(fx.aerei._perdite.has(7) and fx.nastri._scie.has((7 * 8 + 3) * 16 + fx.nastri._indice[&"carburante"]), "la riga esce dall'ala")
	fx.evento(_evento(Evento.Tipo.PERDITA, 7, 0.0))
	verifica(not fx.aerei._perdite.has(7), "finito il carburante non esce più niente")
	fx.evento(_evento(Evento.Tipo.PERDITA, 7, 0.5))
	fx.evento(_evento(Evento.Tipo.ABBATTUTO, 7, 1.0))
	verifica(not fx.aerei._perdite.has(7), "chi cade lascia il fumo, non la riga")
	fx.queue_free()


## 22/12, visto nella ripresa finale: la scena disegna un attimo dopo la simulazione, e la riga bianca usciva metri davanti al muso
func prova_la_riga_bianca_esce_dall_ala_anche_a_pochi_fotogrammi() -> void:
	var fx: Effetti = _effetti()
	var a: Aereo = _aereo(7)
	var v: VistaMezzo = _viste[7]
	var e: Evento = _evento(Evento.Tipo.PERDITA, 7, 0.5)
	var ala: Vector3 = Vector3(2.0, 0.0, 0.0)
	e.pos = a.pos + a.assetto * ala
	v.global_position -= a.assetto * Vector3(0.0, 0.0, -10.0)       # dieci metri indietro: 400 km/h a dieci fotogrammi al secondo
	fx.evento(e)
	var q: Vector4 = fx.aerei._perdite[7]
	verifica(Vector3(q.x, q.y, q.z).distance_to(SulModello.punto(v, ala)) < 0.05, "esce da %s, il serbatoio è in %s" % [q, ala])
	fx.queue_free()


## visto nella missione vera: la fiamma del serbatoio e i colpi a segno stavano due metri davanti al muso
func prova_colpi_e_fiamme_cadono_sul_modello() -> void:
	var fx: Effetti = _effetti()
	var sagome: Sagome = Sagome.new()
	for tipo: StringName in [&"a6m", &"f6f"]:
		var a: Aereo = _aereo(7, tipo)
		var v: VistaMezzo = _viste[7]
		var s: Sagome.Sagoma = sagome.di(tipo)
		var scatola: AABB = AABB(v.scheda.centro - v.scheda.misure * 0.5, v.scheda.misure).grow(0.45)
		for i: int in s.quante:
			var e: Evento = _evento(Evento.Tipo.COLPO_AEREO, 7)
			e.pos = a.pos + a.assetto * s.centro(i)
			verifica(scatola.has_point(fx._locale(e)), "%s, parte %d (%s): il colpo cade sul modello, non davanti" % [tipo, i, s.parte[i]])
		for nome: StringName in [&"serbatoio", &"motore"]:
			var fuoco: Evento = _evento(Evento.Tipo.INCENDIO, 7, 1.0, nome)
			fuoco.pos = a.pos + a.assetto * s.centro(s.trova(Sagome.Parte.SERBATOIO if nome == &"serbatoio" else Sagome.Parte.MOTORE))
			fx.aerei.svuota()
			fx.evento(fuoco)
			var da: Vector3 = fx.aerei._stati[7].da
			verifica(scatola.has_point(da) and da.z > v.scheda.centro.z - v.scheda.misure.z * 0.5 + 0.8, "%s: la fiamma del %s nasce dietro il muso (%s)" % [tipo, nome, da])
	fx.queue_free()


## conta le proteste per un materiale già tolto. L'ascolto di tutte le prove (AscoltoErrori) le lascia passare: qui sono la cosa da guardare
class MaterialiPersi:
	extends Logger
	var quanti: int = 0

	func _log_error(_f: String, _file: String, _riga: int, codice: String, _perche: String, _avvisa: bool, _genere: int, _tracce: Array[ScriptBacktrace]) -> void:
		quanti += int(codice.contains("\"material\" is null"))


## finito il volo o chiuso il gioco, gli effetti se ne vanno prima degli aerei: chi è stato colpito deve aver già ripreso la sua vernice
func prova_finito_il_volo_gli_aerei_colpiti_riprendono_la_vernice() -> void:
	var fx: Effetti = _effetti()
	var a: Aereo = _aereo(7)
	var maglie: Array[Node] = _viste[7].find_children("*", "MeshInstance3D", true, false)
	var prima: Array = maglie.map(func(m: MeshInstance3D) -> Material: return m.get_active_material(0) if m.mesh != null else null)
	var e: Evento = _evento(Evento.Tipo.COLPO_AEREO, 7)
	var s: Sagome.Sagoma = Sagome.new().di(&"a6m")
	for i: int in s.quante:
		e.pos = a.pos + a.assetto * s.centro(i)
		fx.evento(e)
	var cambiate: int = 0
	for i: int in maglie.size():
		cambiate += int(prima[i] != null and (maglie[i] as MeshInstance3D).get_active_material(0) != prima[i])
	verifica(fx.danni.quanti() == 1 and cambiate > 0, "l'aereo colpito ha la vernice coi buchi (%d parti)" % cambiate)
	var ascolto := MaterialiPersi.new()
	OS.add_logger(ascolto)
	radice.remove_child(fx)
	var diverse: int = 0
	for i: int in maglie.size():
		diverse += int(prima[i] != null and (maglie[i] as MeshInstance3D).get_active_material(0) != prima[i])
	uguale(diverse, 0, "via gli effetti, ogni parte ha di nuovo la sua vernice")
	fx.free()
	radice.remove_child(_palco)
	_palco.free()
	OS.remove_logger(ascolto)
	_viste.clear()
	uguale(ascolto.quanti, 0, "nessun aereo resta con una vernice che non c'è più")


## Davide, 23/12: la contraerea fa tremare lo schermo, di più se colpisce, poco e solo da vicino se sfiora; la mira non si tocca
## Davide, 25/12: «ogni nave ne fa partire tipo 4-5 max in base a quanto sono grandi», e meno fitti anche le postazioni a terra.
## Il nucleo spara quanto vuole: in cielo se ne disegnano al più questi per tiratore
func prova_pochi_colpi_in_cielo_per_nave() -> void:
	for caso: Array in [[&"portaerei", 5], [&"incrociatore", 4], [&"cacciatorpediniere", 3], [&"trasporto", 2], [&"", 1]]:
		var fx: Effetti = _effetti()
		var nave := Nave.new()
		nave.id = 700
		nave.classe = caso[0]
		var arma := Batteria.new()
		arma.id = 900
		arma.a_bordo = nave if caso[0] != &"" else null     # senza classe: una postazione a terra
		fx._batterie = [arma] as Array[Batteria]
		var insieme: int = 0
		for i: int in 600:                                    # dieci secondi, quattro colpi traccianti a ogni passo
			Mondo.tempo += 1.0 / 60.0
			for c: int in 4:
				var colpo: Evento = _evento(Evento.Tipo.SPARO, arma.id, 1.0, &"tipo96")
				colpo.pos = POSTO + Vector3(float(c) * 3.0, 0.0, 0.0)
				colpo.verso = Vector3.UP
				fx.evento(colpo)
			insieme = maxi(insieme, fx.traccianti.in_volo())
		var chi: String = String(caso[0]) if caso[0] != &"" else "postazione a terra"
		var partiti: int = fx.traccianti._numero
		verifica(insieme <= int(caso[1]), "%s: al più %d colpi insieme (%d)" % [chi, caso[1], insieme])
		verifica(insieme >= int(caso[1]) - 1 and partiti >= int(caso[1]) * 7 and partiti <= int(caso[1]) * 11,
			"%s: e continua a sparare (%d in dieci secondi)" % [chi, partiti])
		fx.queue_free()
		_palco.queue_free()


func prova_la_contraerea_fa_tremare_lo_schermo() -> void:
	# Davide, 24/12: «la vibrazione è eccessiva, quasi da impedire di giocare»: a colpo pieno al massimo 3 punti sui 390 di un iPhone di lato
	var regia: GDScript = load("res://regia/regia.gd")
	verifica(regia.COLPO_SCHERMO * 390.0 <= 3.0 and regia.COLPO_SCHERMO * 390.0 >= 1.0, "si sente ma non disturba la mira (%.1f punti)" % (regia.COLPO_SCHERMO * 390.0))
	verifica(regia.COLPO_DURA <= 0.35, "e finisce subito")
	verifica(Effetti.tremito(5.0, 26.0) > 0.85 and Effetti.tremito(25.0, 26.0) >= 0.75, "colpito: tremito pieno")
	verifica(Effetti.tremito(40.0, 26.0) < 0.6 and Effetti.tremito(40.0, 26.0) > Effetti.tremito(70.0, 26.0), "sfiorato: meno, e sempre meno con la distanza")
	uguale(Effetti.tremito(200.0, 26.0), 0.0, "lontano: niente")
	# Davide, 23/12: sotto le armi di una nave lo schermo trema, di più da vicino; se sparano altrove no
	var lui := Vector3(0.0, 100.0, -400.0)
	var vicino_: float = Effetti.sotto_tiro(Vector3.ZERO, lui.normalized(), lui)
	var lontano: float = Effetti.sotto_tiro(Vector3.ZERO, lui.normalized(), lui * 2.0)
	verifica(vicino_ >= 0.7 and lontano > 0.45 and vicino_ > lontano, "sotto tiro a 400 m più che a 800 (%.2f e %.2f)" % [vicino_, lontano])
	uguale(Effetti.sotto_tiro(Vector3.ZERO, Vector3.RIGHT, lui), 0.0, "le canne puntate altrove: niente")
	uguale(Effetti.sotto_tiro(Vector3.ZERO, lui.normalized(), lui * 4.0), 0.0, "da oltre un chilometro: niente")
	# la batteria di una nave non ha un modello suo: il lampo si vede lo stesso, nel posto dell'evento
	var fx: Effetti = _effetti()
	var colpo: Evento = _evento(Evento.Tipo.SPARO, 900, 1.0, &"tipo96")
	colpo.pos = POSTO
	colpo.verso = Vector3.UP
	fx.evento(colpo)
	uguale(fx.traccianti._vampa_n, 1, "un lampo anche senza modello")
	uguale(fx.traccianti._sbuffo_n, 0, "e nessuno sbuffo di fumo: di navi e terra ne sparano a decine")
	# una 12,7 di bordo puntata su di lui: tracciante delle armi di bordo, teso
	var f4f: Aereo = _aereo(1, &"f4f")
	fx.aerei.giocatore = 1
	var lungo: Evento = _evento(Evento.Tipo.SPARO, 901, 1.0, &"m2_50")
	lungo.pos = f4f.pos + Vector3(0.0, -200.0, 3000.0)
	lungo.verso = (f4f.pos - lungo.pos).normalized()
	fx.evento(lungo)
	var n: int = (fx.traccianti._prossimo - 1 + Traccianti.COLPI) % Traccianti.COLPI
	uguale(fx.traccianti._k[n], 0.0, "teso: senza resistenza, come nel nucleo")
	# Davide, 24/12: «meno permanenti in cielo»: il tracciante dura quanto quello dell'arma, senza vita allungata
	verifica(fx.traccianti._vita[n] <= 3.0 and fx.traccianti._fine[n] - fx.traccianti._nato[n] <= 3.0, "sparisce presto (%.1f s)" % fx.traccianti._vita[n])
	# (senza schermo il disegno non tiene i numeri: si guarda ciò che resta nello script)
	vicino(fx.traccianti._vampa_fino[0], Mondo.tempo + Traccianti.DURATA_VAMPA_NAVE, 0.001, "dura abbastanza da vederlo")
	verifica(fx.traccianti._accese.is_empty(), "e resta sul ponte, non segue nessun muso")
	verifica((load("res://effetti/traccianti/traccianti.gdshader") as Shader).code.contains("gr = max(gr, length(p) * px1 * 1.3);"), "da lontano resta grande qualche punto")
	fx.queue_free()
	var e: Effetti = _effetti()
	var a: Aereo = _aereo(1, &"f4f")
	e.aerei.giocatore = 1
	var scena := ScenaVolo.new()
	scena.regia = (load("res://regia/regia.tscn") as PackedScene).instantiate() as Regia
	radice.add_child(scena.regia)
	scena.regia.inquadra(_viste[1])
	e._scena = scena
	for i: int in 90:                                     # la camera da dietro si mette al suo posto
		scena.regia.aggiorna(1.0 / 30.0)
	var ferma: Transform3D = scena.regia.camera.global_transform
	var scoppio: Evento = _evento(Evento.Tipo.SCOPPIO_FLAK, -1, 26.0)
	scoppio.pos = a.pos + Vector3(8.0, 0.0, 0.0)
	e.evento(scoppio)
	var massimo: float = 0.0
	for i: int in 6:
		scena.regia.aggiorna(1.0 / 30.0)
		massimo = maxf(massimo, ferma.basis.z.angle_to(scena.regia.camera.global_transform.basis.z))
	var punti: float = massimo / (2.0 * tan(deg_to_rad(scena.regia.camera.fov) * 0.5)) * 390.0
	verifica(punti > 0.8 and punti < 2.2, "su un iPhone coricato si muove di %.1f punti: si sente, leggero (Davide 24/12 e 25/12)" % punti)
	for i: int in 90:                                     # anche il brontolio dello scoppio, più lento, si spegne
		scena.regia.aggiorna(1.0 / 30.0)
	verifica(ferma.basis.z.angle_to(scena.regia.camera.global_transform.basis.z) < 0.001, "e dopo tre secondi è di nuovo fermo")
	ferma = scena.regia.camera.global_transform
	var centrato: Evento = _evento(Evento.Tipo.COLPO_AEREO, 1, 0.1, &"m2_50")      # un proiettile da terra o da una nave
	centrato.da = 99
	e.evento(centrato)
	massimo = 0.0
	for i: int in 6:
		scena.regia.aggiorna(1.0 / 30.0)
		massimo = maxf(massimo, ferma.basis.z.angle_to(scena.regia.camera.global_transform.basis.z))
	punti = massimo / (2.0 * tan(deg_to_rad(scena.regia.camera.fov) * 0.5)) * 390.0
	verifica(punti > 1.0 and punti < 2.2, "colpito dalla contraerea si muove di %.1f punti: si capisce e non disturba la mira" % punti)
	e._scena = null
	scena.regia.free()
	scena.free()


## Davide, 23/12 («effetti da Call of Duty»): sulla nave la palla di fuoco è grossa e il fumo resta una colonna attaccata al punto colpito,
## non una palla che vola via. E nessun effetto chiede più particelle di quante ne tiene un posto: quelle in più sparirebbero in silenzio
func prova_la_bomba_sulla_nave_fa_colonna() -> void:
	var strati: Array = RicetteScoppi.TUTTE[&"bomba_nave"]["strati"]
	verifica(float(strati[0]["ritardo"][1]) >= 7.0 and strati[0].get("a_passo", false), "il fumo continua a nascere alla base per almeno 7 secondi")
	var palla: Dictionary = strati.filter(func(x: Dictionary) -> bool: return x.has("emissione") and x["disegno"] is String and int(x["n"]) <= 2)[0]
	verifica(float(palla["r0"][0]) >= 22.0, "la palla di fuoco non torna piccola")
	# 28/12: dopo tre secondi la palla spariva e restava un mucchietto di fumo alla base. Prima che finisca c'è già il fumo che ne prende il posto
	var resta: Array = strati.filter(func(x: Dictionary) -> bool: return not x.has("emissione") and float(x.get("alzata", 0.0)) >= 15.0)
	verifica(resta.size() == 1 and float(resta[0]["ritardo"][1]) + float(resta[0]["compare"]) * float(resta[0]["vita"][1]) <= float(palla["vita"][0]) and float(resta[0]["r0"][0]) * 2.0 + float(resta[0]["posto"]) >= float(palla["r1"][0]),
		"quando la palla di fuoco si spegne il suo fumo c'è già, largo quasi quanto lei")
	for nome: StringName in RicetteScoppi.TUTTE:
		var quante: int = 0
		for x: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			quante += int(x["n"])
		verifica(quante <= Scoppi.PARTICELLE or (RicetteScoppi.TUTTE[nome]["strati"] as Array).any(func(x: Dictionary) -> bool: return x.get("ripete", false)), "%s: %d particelle su %d" % [nome, quante, Scoppi.PARTICELLE])


## Davide, 16/12 e 23/12: «acqua senza cubetti», «niente nuvolette in fila». Lo spruzzo di un proiettile parte dalla colonna già a punte (i primi
## disegni sono un blocchetto bianco) e il fumo di un incendio nasce abbastanza fitto e grosso da essere una colonna sola
func prova_niente_cubetti_e_niente_palline_in_fila() -> void:
	var spruzzo: Dictionary = RicetteScoppi.COLPETTI[&"mare"]["strati"][0]
	verifica(float(spruzzo["primo"]) * 35.0 >= 12.0, "lo spruzzo parte dal disegno %.0f" % (float(spruzzo["primo"]) * 35.0))
	var fumo: Dictionary = RicetteScoppi.TUTTE[&"incendio"]["strati"][0]
	var passo: float = float(fumo["ritardo"][1]) / float(fumo["n"]) * float(fumo["vel"][1])        # metri saliti fra uno sbuffo e il seguente
	verifica(passo < float(fumo["r0"][0]) * 0.7, "uno sbuffo ogni %.1f m, largo almeno %.1f: si toccano" % [passo, float(fumo["r0"][0]) * 2.0])


## 28/12, richiesta sull'acqua realistica: con la luce del fumo le colonne erano sagome bianche a mezzogiorno e color sabbia all'alba, e le fiamme
## sull'acqua una fila di quadratini. L'aspetto lo controlla `vede` in inquadrature.json nel browser; qui che nessuna ricetta torni indietro
func prova_acqua_e_fiamme_hanno_il_loro_disegno() -> void:
	for nome: StringName in [&"tuffo", &"bomba_mare", &"siluro", &"ribolle"]:
		for x: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			var chiaro: bool = (x["tinta"] as Color).get_luminance() > 0.5
			verifica(bool(x.get("acqua", false)) == chiaro, "%s: ogni strato chiaro è acqua, quelli scuri sono fumo" % nome)
			if x.get("forma", "") == "asse" and nome != &"ribolle":
				verifica(float(x["sparisce"]) <= 0.75, "%s: la colonna si scioglie prima della fine del filmato (se no resta una tenda coi lati dritti)" % nome)
	verifica(bool(RicetteScoppi.COLPETTI[&"mare"]["strati"][0].get("acqua", false)), "anche lo spruzzo di un proiettile è acqua")
	var fiamme: int = 0
	for nome: StringName in [&"incendio", &"fuoco_mare", &"rogo", &"fila", &"nafta"]:
		for x: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			if x.get("forma", "") == "asse":
				fiamme += 1
				verifica(x.get("ripete", false) and float(x.get("contatto", 0.0)) > 0.0, "%s: la fiamma è quella a lingue" % nome)
	verifica(fiamme == 5, "%d ricette di fiamma" % fiamme)


## 23/12, G3: niente scatti in volo. Le maglie dei colpi di tutti gli aerei della partita (anche delle ondate che aspettano) si fanno
## all'inizio, e nessuno shader degli effetti è preso al volo: liberato alla chiusura della scena, il programma si rifarebbe in battaglia
func prova_niente_si_prepara_in_volo() -> void:
	var presi_al_volo: PackedStringArray = []
	for via: String in _sorgenti("res://effetti"):
		if via.contains("/trailer/"):
			continue
		for riga: String in FileAccess.get_file_as_string(via).split("\n"):
			if riga.contains(".gdshader\"") and riga.contains("load(") and not riga.contains("preload("):
				presi_al_volo.append("%s: %s" % [via.get_file(), riga.strip_edges()])
	verifica(presi_al_volo.is_empty(), "shader presi con load(): %s" % [presi_al_volo])
	var partita: Battaglia = Battaglia.new()
	partita.prepara(Modi.missione(&"atollo", {"seme": 7}), 7)
	var vie: PackedStringArray = Effetti.maglie_di(partita, true)
	verifica(vie.size() >= 6, "battaglia aperta: %d modelli di aereo preparati prima del volo" % vie.size())
	DanniVisibili.prepara_maglie(vie)
	for g: GruppoMissione in partita.elenco:
		for a: Aereo in g.membri:
			var s: SchedaMezzo = SchedaMezzo.di(a.tipo)
			var via: String = Rottami.via_maglia(s.id, true, ResourceLoader.exists) if s != null else ""
			verifica(via == "" or not ResourceLoader.exists(via) or DanniVisibili.pronta(via), "%s: il %s non è pronto" % [g.nome, a.tipo])
	DanniVisibili.prepara_maglie([])


func _sorgenti(cartella: String) -> PackedStringArray:
	var r: PackedStringArray = []
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd"):
			r.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		r.append_array(_sorgenti(cartella.path_join(d)))
	return r


## 23/12, G3 (30 fotogrammi su iPhone): anche quando succede tutto insieme gli effetti hanno un tetto. Dodici aerei che bruciano e
## perdono pezzi e tre ondate di ogni evento: sul telefono restano entro le chiamate di disegno e le particelle scritte qui
const TETTO_CHIAMATE: int = 45
const TETTO_PEZZI: int = 3500


func prova_il_peggio_sta_nel_tetto() -> void:
	var e: Effetti = _effetti("web")
	for id: int in range(1, 13):
		_aereo(id, &"f6f" if id % 2 == 0 else &"a6m")
	var chiamate: int = 0
	var pezzi: int = 0
	for ondata: int in 3:
		for t: int in Evento.Tipo.values():
			for chi: int in [1, 2, 3, -1]:
				e.evento(_evento(t as Evento.Tipo, chi, 1.0, [&"m2_50", &"mare", &"aereo"][ondata]))
		for id: int in range(1, 13):
			e.evento(_evento(Evento.Tipo.INCENDIO, id, 1.0, &"motore"))
		for i: int in 12:
			_passa(e, 0.1)
			var conto: Vector2i = _conta_disegni(e)
			chiamate = maxi(chiamate, conto.x)
			pezzi = maxi(pezzi, conto.y)
	nota("il peggio: %d chiamate di disegno, %d pezzi" % [chiamate, pezzi])
	verifica(chiamate > 5 and chiamate <= TETTO_CHIAMATE, "%d chiamate di disegno (tetto %d)" % [chiamate, TETTO_CHIAMATE])
	verifica(pezzi > 100 and pezzi <= TETTO_PEZZI, "%d particelle e tratti (tetto %d)" % [pezzi, TETTO_PEZZI])


# quanti disegni accesi ci sono sotto un nodo, e quante copie disegnano in tutto
func _conta_disegni(n: Node) -> Vector2i:
	var r: Vector2i = Vector2i.ZERO
	if n is Node3D and not (n as Node3D).visible:
		return r
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var m: MultiMesh = (n as MultiMeshInstance3D).multimesh
		var quanti: int = m.instance_count if m.visible_instance_count < 0 else m.visible_instance_count
		if quanti > 0:
			r += Vector2i(1, quanti)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null and (n as MeshInstance3D).mesh.get_surface_count() > 0:
		r += Vector2i(1, 1)
	for figlio: Node in n.get_children():
		r += _conta_disegni(figlio)
	return r


## 22/12: il fumo di un bimotore usciva sempre dal primo motore, anche se era l'altro a essere colpito
func prova_il_fumo_esce_dal_motore_colpito() -> void:
	var fx: Effetti = _effetti()
	var a: Aereo = _aereo(7, &"g4m")
	var v: VistaMezzo = _viste[7]
	for lato: float in [-1.0, 1.0]:
		for tipo: Evento.Tipo in [Evento.Tipo.FUMO, Evento.Tipo.INCENDIO]:
			var e: Evento = _evento(tipo, 7, 1.0, &"nero" if tipo == Evento.Tipo.FUMO else &"motore")
			e.pos = a.pos + a.assetto * (Vector3(lato * 3.3, -0.4, -2.5) - SulModello.scarto(v))
			fx.aerei.svuota()
			fx.evento(e)
			verifica(fx.aerei._stati[7].da.x * lato > 2.0, "g4m, motore %s: esce da lì (%s)" % ["sinistro" if lato < 0.0 else "destro", fx.aerei._stati[7].da])
		var olio: Evento = _evento(Evento.Tipo.FUMO, 7, 0.5, &"olio")
		olio.pos = a.pos + a.assetto * (Vector3(lato * 3.3, -0.4, -2.5) - SulModello.scarto(v))
		fx.danni.svuota()
		fx.evento(olio)
		var macchie: Array = fx.danni._feriti[7].colpi
		verifica(macchie.size() == 1 and (macchie[0]["p"] as Vector3).x * lato > 2.0, "g4m: l'olio sporca la gondola di quel motore (%s)" % [macchie])
	fx.aerei.svuota()
	_aereo(8, &"a6m")
	fx.evento(_evento(Evento.Tipo.FUMO, 8, 1.0, &"nero"))
	vicino(fx.aerei._stati[8].da.x, 0.0, 1e-4, "un motore solo: sempre dal muso")
	fx.queue_free()


## la riga di luce deve arrivare dove arriva il colpo della simulazione
func prova_traccianti_volano_come_i_colpi_veri() -> void:
	for quota: float in [100.0, 4000.0]:
		var k: float = 0.00058 * MondoSim.densita_relativa(quota)
		var p: Vector3 = Vector3(0.0, quota, 0.0)
		var v: Vector3 = Vector3(100.0, 20.0, -940.0)
		var v0: Vector3 = v
		var peggio: float = 0.0
		for i: int in 90:                                   # come Balistica.passo
			var dopo: Vector3 = v + Vector3(0.0, -Traccianti.G / 60.0, 0.0)
			dopo /= 1.0 + k * dopo.length() / 60.0
			p += (v + dopo) / 120.0
			v = dopo
			peggio = maxf(peggio, p.distance_to(Traccianti.lungo_volo(Vector3(0.0, quota, 0.0), v0, k, (i + 1) / 60.0)))
		verifica(peggio < 4.0, "a %d m il tracciante resta entro 4 m dal colpo per un secondo e mezzo (%.2f m)" % [quota, peggio])
		nota("scarto fra tracciante e colpo a %d m: %.2f m" % [quota, peggio])


func prova_il_colpo_a_segno_ferma_il_suo_tracciante() -> void:
	var e: Effetti = _effetti()
	var a: int = e.traccianti.spara(POSTO, Vector3(0.0, 0.0, -900.0), 2.0, &"usa_50", 2)
	var b: int = e.traccianti.spara(POSTO + Vector3(30.0, 0.0, 0.0), Vector3(0.0, 0.0, -900.0), 2.0, &"usa_50", 2)
	var c: int = e.traccianti.spara(POSTO, Vector3(0.0, 0.0, -900.0), 2.0, &"giappone_77", 3)
	Mondo.tempo += 0.3
	uguale(e.traccianti.a_segno(2, POSTO + Vector3(0.4, -0.3, -260.0)), a, "si ferma quello di chi ha sparato, sulla sua strada")
	uguale(e.traccianti.in_volo(), 2, "gli altri due continuano")
	uguale(e.traccianti.a_segno(2, POSTO + Vector3(200.0, 0.0, -260.0)), -1, "un colpo lontano da ogni riga non era un tracciante")
	verifica(b != a and c != a, "ogni colpo ha il suo numero")


## Davide, 23/12: «l'aereo spara molto velocemente, non riesco a capire che sta succedendo». La simulazione dà 20 colpi al secondo
## alle sei .50 di un caccia, a destra e a sinistra a turno: se ne vedono 12, come nel vecchio gioco, ciascuno con la sua vampa e
## sfalsati fra loro (tavola di Davide, 24/12)
## Davide, 24/12: sparano insieme tutte le mitragliatrici vere, ognuna dalla sua canna, al più dieci raffiche al secondo
## di navi e terra: la contraerea e le granate dei cannoni di bordo
func _di_bordo(t: Dictionary) -> bool:
	var nome: String = String(t["nome"])
	return nome.begins_with("contraerea") or nome == "granata"


func prova_gli_spari_si_contano() -> void:
	var e: Effetti = _effetti()
	var a: Aereo = _aereo(1, &"f6f")
	a.danni = Danni.prepara(a, Sagome.new(), Armi.new())
	e.aerei.giocatore = 1
	var bocche: PackedVector3Array = (a.danni as Danni).armamento.gruppi[0].bocche
	uguale(bocche.size(), 6, "l'Hellcat ha sei canne sulle ali")
	var nati: Array[float] = []          # quando nasce ogni colpo disegnato
	var da: Array[float] = []            # e da che canna (scostamento di lato)
	for i: int in 40:                      # due secondi di grilletto, il nucleo spara una canna per volta
		var colpo: Evento = _evento(Evento.Tipo.SPARO, 1, 0.4, &"m2_50")
		colpo.pos = a.pos + a.assetto * bocche[i % bocche.size()]
		var prima: int = e.traccianti._numero
		e.evento(colpo)
		for k: int in range(prima, e.traccianti._numero):
			nati.append(float(e.traccianti._nato[k % Traccianti.COLPI]))
			da.append(snappedf((a.assetto.inverse() * (e.traccianti._da[k % Traccianti.COLPI] - a.pos)).x, 0.1))
		_passa(e, 0.05)
	verifica(nati.size() >= 6 * 19 and nati.size() <= 6 * 21, "%d colpi in due secondi: sei canne per dieci raffiche al secondo" % nati.size())
	var lati: Array[float] = []
	for x: float in da.slice(0, 6):
		if not lati.has(x):
			lati.append(x)
	uguale(lati.size(), 6, "ogni colpo della raffica esce dalla sua canna %s" % [lati])
	var prima_raffica: Array = nati.slice(0, 6)
	verifica(prima_raffica.max() - prima_raffica.min() <= 0.05 and prima_raffica.max() - prima_raffica.min() > 0.01, "un filo sfalsati, non tutti insieme")
	uguale(e.traccianti._vampa_n, nati.size(), "una vampa per canna")
	for arma: StringName in Effetti.COLPI_VISTI:
		verifica(Effetti.COLPI_VISTI[arma] <= 10.0, "%s: l'occhio li conta" % arma)
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	verifica(codice.contains("return da + vel * s;") and not codice.contains("t * t"), "dritta: nessuna caduta disegnata")
	for t: Dictionary in Traccianti.TIPI:
		# la granata di bordo si segue da chilometri: 90 m sono pochi punti, e da vicino li ferma CORTA_BORDO
		var massimo: float = 90.0 if t["nome"] == &"granata" else (20.0 if _di_bordo(t) else 8.0)
		verifica(float(t["lungo"]) <= massimo, "%s: un puntino, non una riga (%.0f m)" % [t["nome"], t["lungo"]])


## Davide, 24/12: «allontanandosi dall'aereo non c'è prospettiva» e «più sottili». La riga si stringe con la distanza, e dove è più sottile
## di un punto si fa trasparente; vicino non passa mai il suo tetto. Una sola larghezza per riga: niente coni
func prova_il_colpo_ha_la_prospettiva() -> void:
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	verifica(codice.contains("float vera = misura[tipo].x / (length(t + h) * 0.5 * px1);"), "la larghezza dipende dalla distanza, la stessa per tutta la riga")
	verifica(codice.contains("float mezza = clamp(vera, minima, max(minima, PX_MAX * VIEWPORT_SIZE.y));"), "col suo tetto vicino alla camera")
	for tipo: int in Traccianti.DI_BORDO_AEREI:
		var vicino_: Vector2 = Traccianti.aspetto(tipo, 25.0, 780.0, 60.0)
		var medio: Vector2 = Traccianti.aspetto(tipo, 120.0, 780.0, 60.0)
		var lontano: Vector2 = Traccianti.aspetto(tipo, 450.0, 780.0, 60.0)
		var nome: StringName = Traccianti.TIPI[tipo]["nome"]
		verifica(vicino_.x <= 780.0 * Traccianti.PX_MAX + 1e-4 and vicino_.x >= medio.x and medio.x >= lontano.x, "%s: si stringe allontanandosi (%.1f, %.1f, %.1f)" % [nome, vicino_.x, medio.x, lontano.x])
		verifica(lontano.y < 0.6 and lontano.y < vicino_.y, "%s: e sbiadisce (%.2f, %.2f)" % [nome, vicino_.y, lontano.y])
	# 25/12, vicino a una corazzata: i suoi colpi accanto alla camera erano raggi lunghi mezzo schermo. Si guarda anche la scena `nave-passa`
	verifica(Traccianti.aspetto(Traccianti.DI_BORDO_AEREI, 3.0, 780.0, 60.0).x <= 1.0, "quelli di navi e terra restano un filo anche a tre metri")
	# 25/12 22:07: «sembrano aghi, poco poco più spessi ma proprio poco». Larghezza intera in punti su un iPhone di lato
	var filo: float = 2.0 * Traccianti.aspetto(Traccianti.DI_BORDO_AEREI, 400.0, 585.0, 60.0).x
	verifica(filo >= 1.5 and filo <= 2.0, "né aghi né bastoni (%.2f punti)" % filo)
	verifica(Traccianti.CORTA_BORDO <= 0.1 and codice.contains("t = mix(h, t, q * h.z / mix(t.z, h.z, q));"), "e non sono mai più lunghi di un decimo di schermo")
	verifica(Traccianti.aspetto(Traccianti.DI_BORDO_AEREI, 3000.0, 780.0, 60.0).y >= Traccianti.PIENA_BORDO - 1e-4, "la contraerea lontana si vede ancora")


## Davide, 24/12 (12:52): «non sul tracciante, sulla luce, ma sulla scia del sibilo del proiettile», «più fumo e movimento d'aria che flash», via
## «le linee gialle». Annulla il giallo chiaro del mattino: di un colpo si vede il fumo che lascia, la luce è bianca e piccola
func prova_lo_sparo_e_aria_e_fumo_non_una_linea_gialla() -> void:
	# il minimo al buio dei lampi di navi e terra è più alto (Davide, 29/12: «un po' più i lampi»): guardato alle 5:24 e alle 21:30, è 1/3 della luce piena
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	verifica(not codice.contains("GIALLO"), "nessun giallo nello shader dei colpi")
	for nome: String in ["LUCE_PUNTA", "LUCE_CODA"]:
		var c: PackedFloat64Array = codice.get_slice("const vec3 %s = vec3(" % nome, 1).get_slice(")", 0).split_floats(",")
		verifica(c.size() == 3 and c[0] >= 0.95 and c[1] >= 0.85 and c[2] >= 0.65, "%s è un bianco caldo, non giallo %s" % [nome, c])
	uguale(codice.count("texture(foglio"), 1, "dal foglio si prende solo lo sbuffo di fumo")
	verifica(codice.contains("c * a * clamp(tinta.r * 1.5, tinta.g, 0.8)") and codice.contains("c * a * clamp(tinta.r * 2.0, 0.32, 1.0)")
			and codice.contains("c * a * clamp(tinta.r * 2.0, 0.14, 1.0)"),
			"proiettile e vampa seguono la luce dell'ora: all'alba, com'è a Midway, non sono mattoncini bianchi")
	verifica(codice.contains("classe < 0.5 && VERTEX.z < 0.5") and codice.contains("if (classe > 2.5) {"), "ogni colpo ha la sua scia")
	var piena: float = codice.get_slice("const float SCIA_PIENA = ", 1).to_float()
	verifica(piena >= 0.45 and piena <= 0.6, "si vede, ma il bersaglio si legge attraverso (%.2f)" % piena)
	var rete: PackedVector3Array = _effetti().traccianti._mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	uguale(rete.size(), (Traccianti.TRATTI + 1) * 2 + 6, "nel disegno c'è la striscia della scia")
	for t: Dictionary in Traccianti.TIPI:
		var di_bordo: bool = _di_bordo(t)
		if di_bordo:      # Davide, 25/12: «quelli delle navi molto più sottili e semplici, senza fumi»
			uguale(float(t["scia"]), 0.0, "%s: niente scia di fumo" % t["nome"])
		else:
			verifica(float(t["scia"]) >= float(t["raggio"]) * 4.0, "%s: conta il fumo, non la luce" % t["nome"])
		verifica(float(t["raggio"]) <= 0.06, "%s: sottile (%.3f m)" % [t["nome"], t["raggio"]])
		verifica(float(t["vampa"]) <= (0.8 if di_bordo else 0.35), "%s: vampa delicata (%.2f m)" % [t["nome"], t["vampa"]])
		if not di_bordo:                  # con gli scarti del seme
			var tutto: float = float(t["brucia"]) * 1.2 + float(t["resta"]) * 1.15
			verifica(tutto <= 1.6 and float(t["resta"]) >= 0.5, "%s: la scia si scioglie presto (%.2f s in tutto)" % [t["nome"], tutto])


## il colpo si disegna con la stessa resistenza dell'aria del nucleo, se no la riga di luce resta indietro rispetto a dove colpisce
func prova_la_resistenza_disegnata_e_quella_dei_dati() -> void:
	var arma: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/armi/m2_50.json"))
	var vista: ArmiViste.Vista = ArmiViste.new().di(&"m2_50", Mezzo.USA)
	var nucleo: Armi.Arma = Armi.new().arma(&"m2_50")
	vicino(vista.resistenza, float(arma["resistenza"]) / ArmiViste.volo_colpi("gittata"), 1e-9, "gli altri aerei: l'arma con la gittata più lunga")
	vicino(vista.resistenza_tesa, float(arma["resistenza"]) / ArmiViste.volo_colpi("gittata") * ArmiViste.volo_colpi("resistenza"), 1e-9, "chi gioca: arma per volo_colpi")
	vicino(vista.resistenza, nucleo.resistenza, 1e-9, "come il nucleo")
	vicino(vista.resistenza_tesa, nucleo.resistenza_tesa, 1e-9, "come il nucleo, colpi di chi gioca")


## Davide, 22/12: «rimangono come degli aghi che poi volano nel cielo all'infinito». Un colpo di mitragliatrice vive 2,2 secondi, la sua luce no
func prova_i_traccianti_si_spengono() -> void:
	var e: Effetti = _effetti()
	var durate: Array[float] = []
	for i: int in 40:
		var id: int = e.traccianti.spara(POSTO, Vector3(0.0, 0.0, -900.0), 2.2, &"usa_50", 2)
		durate.append(e.traccianti._vita[id % Traccianti.COLPI] / Traccianti.LENTO)      # secondi veri, da guardare
	verifica(durate.min() > 0.3 and durate.max() <= 0.601, "un .50 si disegna per poco più di mezzo secondo (da %.2f a %.2f)" % [durate.min(), durate.max()])
	verifica(durate.max() - durate.min() > 0.1, "e non si spengono tutti insieme")
	Mondo.tempo += 1.3
	uguale(e.traccianti.in_volo(), 0, "dopo un secondo e tre decimi nel cielo non ne resta nessuno")
	uguale(String(Traccianti.TIPI[Traccianti.DI_BORDO_AEREI]["nome"]).get_slice("_", 0), "contraerea", "le armi degli aerei stanno davanti, poi la contraerea")
	for t: Dictionary in Traccianti.TIPI:
		var di_bordo: bool = _di_bordo(t)
		verifica(float(t["brucia"]) / Traccianti.LENTO <= (2.5 if di_bordo else 1.0), "%s si spegne presto" % t["nome"])
	# lo shader fa gli stessi conti di traccianti.gd: il numero scritto due volte deve essere lo stesso
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	for n: Array in [["LENTO", Traccianti.LENTO], ["PX_MIN", Traccianti.PX_MIN], ["PX_MAX", Traccianti.PX_MAX], ["PIENA_BORDO", Traccianti.PIENA_BORDO], ["FINE_BORDO", Traccianti.FINE_BORDO], ["CORTA_BORDO", Traccianti.CORTA_BORDO], ["PX_QUOTA", Traccianti.PX_QUOTA]]:
		vicino(codice.get_slice("const float %s = " % n[0], 1).to_float(), n[1], 1e-6, "%s è uguale nello shader" % n[0])


## Davide, 22/12: «sembra che i colpi li trapassano senza fare nessun effetto». A 300 metri, su un iPhone di lato, il lampo dev'essere largo
## almeno sei punti dei 390 dello schermo; addosso al giocatore non deve coprirgli la vista
func prova_un_centro_si_vede_da_lontano() -> void:
	var e: Effetti = _effetti()
	_aereo(1, &"a6m")
	# il numero scritto due volte dev'essere lo stesso
	var codice: String = (load("res://effetti/scoppi/particelle.gdshader") as Shader).code
	vicino(codice.get_slice("const float SI_VEDE_FINO_A = ", 1).to_float(), Scoppi.SI_VEDE_FINO_A, 1e-6, "SI_VEDE_FINO_A è uguale nello shader")
	for caso: Array in [[60.0, 2, 2], [300.0, 2, 2], [600.0, 2, 2], [300.0, 9, 2], [14.0, 9, 1]]:
		e.svuota()
		e.aerei.giocatore = caso[2]
		e.scoppi._camera.global_position = Mondo.in_scena(POSTO + Vector3(0.0, 0.0, caso[0]))
		var colpo: Evento = _evento(Evento.Tipo.COLPO_AEREO, 1, 0.4, &"ala")
		colpo.da = caso[1]
		e.evento(colpo)
		var lampo: float = 0.0
		for i: int in e.scoppi._colpetto_n:               # la 16 dice il disegno, la 2 il raggio alla nascita
			if (int(e.scoppi._dati[i * Scoppi.NUMERI + 16]) & 63) in RicetteScoppi.LAMPO:
				lampo = maxf(lampo, e.scoppi._dati[i * Scoppi.NUMERI + 2] * _cresce(e, i, caso[0]))
		var punti: float = 2.0 * lampo / float(caso[0]) * 195.0 / tan(deg_to_rad(30.0))
		var chi: String = "preso dal giocatore" if caso[2] == 1 else ("del giocatore" if caso[1] == 2 else "di un altro")
		nota("un colpo %s a %d m: lampo largo %.0f punti su 390" % [chi, caso[0], punti])
		if caso[2] == 1:
			verifica(punti > 0.0 and punti < 60.0, "un colpo preso si vede e non copre lo schermo (%.0f punti)" % punti)
		elif caso[1] == 2:
			verifica(punti >= (4.0 if caso[0] > 300.0 else 6.0), "a %d m un centro del giocatore si vede (%.0f punti)" % [caso[0], punti])


## l'origine mobile salta ogni chilometro: i numeri scritti sono coordinate vere e non si toccano, si spostano solo le scatole.
## Che l'immagine resti identica lo controlla la foto doppia: strumenti/effetti/scatta.sh --scatto
func prova_il_salto_dell_origine() -> void:
	var e: Effetti = _effetti()
	e.lancia(&"aereo", POSTO)
	vicino(e.scoppi._dati[3], 100.0, 1.5, "nelle particelle c'è l'ora vera di nascita")
	verifica(Vector3(e.scoppi._dati[0], e.scoppi._dati[4], e.scoppi._dati[8]).distance_to(POSTO) < 30.0, "e la posizione vera, non quella di scena")
	for salto: Vector3 in [Vector3.ZERO, Vector3(1024.0, 0.0, -1024.0), Vector3(-5000.0, 0.0, 3000.0)]:
		Mondo.metti_origine(POSTO + salto)
		vicino(e.scoppi._posti[0].nodo.custom_aabb.get_center().distance_to(Mondo.in_scena(POSTO)), 0.0, 0.01, "la scatola segue la scena")


## il replay deve rivedere lo stesso scoppio
func prova_lo_stesso_scoppio_e_identico() -> void:
	var e: Effetti = _effetti()
	e.lancia(&"bomba_nave", POSTO)
	var uno: PackedFloat32Array = e.scoppi._dati.duplicate()
	verifica(uno[2] > 0.0, "le particelle sono scritte")
	e.svuota()
	e.lancia(&"bomba_nave", POSTO)
	verifica(e.scoppi._dati == uno, "stessa posizione e stessa ora, stesse particelle")


## Davide, 22/12: meno fumo. Quello di chi cade davanti si attraversa volando: chi riempirebbe lo schermo si dirada, la fiamma no.
## Quanto si vede davvero lo contano le foto (inquadrature «attraversa» e «fuoco-vicino», --giudica)
func prova_il_fumo_che_si_attraversa_si_dirada() -> void:
	var e: Effetti = _effetti()
	var m: ShaderMaterial = e.scoppi._materiali[&"_aerei"]
	var foglio: PackedVector4Array = m.get_shader_parameter(&"foglio")
	for s: int in 3:
		verifica(foglio[s].z >= 0.8, "fumo %d degli aerei: si dirada da vicino (%.2f)" % [s, foglio[s].z])
	uguale(foglio[3].z, 0.0, "la fiamma attaccata all'aereo resta piena")
	for nome: StringName in RicetteScoppi.TUTTE:
		for strato: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			verifica(not (strato.has("dirada") and strato.get("forma", "") == "scintilla"), "%s: nelle scintille quel posto è l'esposizione" % nome)


## visto nel video del 22/12: nel filmato della contraerea i disegni dal secondo al nono sono una stella a punte. Lampo, poi subito lo sbuffo tondo
func prova_la_contraerea_non_nasce_a_stella() -> void:
	for ricetta: Dictionary in [RicetteScoppi.TUTTE[&"flak"], RicetteScoppi.LUNGHE[&"sbarramento"]]:
		for strato: Dictionary in ricetta["strati"]:
			if str(strato["disegno"]) == "a":
				verifica(float(strato.get("primo", 0.0)) <= -0.28, "salta la parte a punte (parte da %.2f)" % strato.get("primo", 0.0))
	var codice: String = (load("res://effetti/scoppi/particelle.gdshader") as Shader).code
	verifica(codice.contains("altro[s].x < 0.0 && t < LAMPO_S"), "e prima fa il lampo")


## visto nello stesso video: spento il fuoco (disegno 20 del filmato) la palla restava una zolla nera coi bordi netti. Lì deve già sfumare nel fumo
func prova_la_palla_di_fuoco_spenta_sfuma() -> void:
	for strato: Dictionary in RicetteScoppi.TUTTE[&"aereo"]["strati"]:
		if str(strato["disegno"]) == "a":
			var f: float = pow(20.0 / 35.0, float(strato["tempo"]))
			var resta: float = 1.0 - smoothstep(float(strato["sparisce"]), 1.0, f)
			verifica(resta < 0.8, "spenta, copre ancora %.2f" % resta)
			verifica(Color(strato["tinta"]).get_luminance() > 0.26, "e la fuliggine non è nera")


## Davide, 23/12: «il fumo dei proiettili mi piace ma fallo meno evidente, così si vede dove va il colpo e come colpisce»
func prova_il_fumo_degli_spari_non_copre_il_bersaglio() -> void:
	var codice: String = (load("res://effetti/traccianti/traccianti.gdshader") as Shader).code
	verifica(codice.contains("float forte = tipo >= 3 ? 0.7 : 0.55;") and codice.contains("cosa.z = forte * (1.0 - f) * (1.0 - f)"), "lo sbuffo alla canna è leggero")
	for strato: Dictionary in RicetteScoppi.COLPETTI[&"granata"]["strati"] + RicetteScoppi.COLPETTI[&"strappo"]["strati"]:
		if str(strato["disegno"]) == "b":
			verifica(float(strato["opacita"]) <= 0.45, "il fumo di un colpo a segno lascia vedere l'aereo (%.2f)" % strato["opacita"])


## Davide, 16/12: niente puntini né nuvolette in fila. Gli sbuffi dietro un aereo compaiono solo quando si toccano fra loro
func prova_il_fumo_degli_aerei_non_e_a_palline() -> void:
	var strati: Array = RicetteScoppi.AEREI["strati"]
	for s: int in 3:
		var r: Dictionary = strati[s]
		for velocita: float in [60.0, 110.0, 160.0]:
			var fra_loro: float = maxf(EffettiAerei.PASSO, velocita / EffettiAerei.RITMO)
			# quando lo sbuffo è visibile a un quarto (smoothstep = 0,25 a circa un terzo della comparsa)
			var f: float = float(r["compare"]) * 0.326
			var raggio: float = lerpf(r["r0"][0], r["r1"][0], pow(f, r["cresce"])) * 0.7
			verifica(raggio * 2.0 > fra_loro * 0.55, "strato %d a %d m/s: sbuffi larghi %.1f m ogni %.1f m" % [s, velocita, raggio * 2.0, fra_loro])
	var e: Effetti = _effetti()
	_aereo(1)
	e.evento(_evento(Evento.Tipo.FUMO, 1, 0.8, &"nero"))
	_passa(e, 1.0)
	uguale(e.nastri.vive(), 1, "il fumo che esce è un nastro continuo")
	e.evento(_evento(Evento.Tipo.INCENDIO, 1, 1.0, &"serbatoio"))
	_passa(e, 0.2)
	uguale(e.nastri.vive(), 1, "quando prende fuoco la scia di prima si chiude dopo un attimo")


## il primo disegno del fumo è una palla tonda, e un fumo chiaro a luce radente diventa cartone arancio: chi scoppia in aria comincia a
## fumo già sfrangiato e finisce in fuliggine
func prova_gli_scoppi_in_aria_finiscono_in_fuliggine() -> void:
	for nome: StringName in [&"aereo", &"flak"]:
		for strato: Dictionary in RicetteScoppi.TUTTE[nome]["strati"]:
			if not strato["disegno"] is String:
				continue
			var tinta: Color = strato["tinta"]
			verifica(tinta.v < 0.30, "%s: fumo troppo chiaro, %.2f" % [nome, tinta.v])
			if strato["disegno"] == "b":
				verifica(float(strato.get("primo", 0.0)) >= 0.25, "%s: il fumo comincia da una palla tonda" % nome)


func prova_schiuma_e_terra_bruciata_restano_e_finiscono() -> void:
	var fx: Effetti = _effetti()
	fx.lancia(&"bomba_mare", Vector3(POSTO.x, 0.0, POSTO.z))
	fx.lancia(&"bomba_terra", Vector3(POSTO.x, 3.0, POSTO.z))
	uguale(fx.chiazze.quante(), 2, "una chiazza sul mare e una per terra")
	Mondo.tempo += 60.0
	uguale(fx.chiazze.quante(), 1, "la schiuma è svanita, la terra è ancora bruciata")
	for i: int in 200:
		fx.lancia(&"bomba_mare", Vector3(POSTO.x + i * 40.0, 0.0, POSTO.z))
	uguale(fx.chiazze.quante(), Chiazze.MARE_TELEFONO + 1, "le chiazze hanno un tetto")
	fx.svuota()
	uguale(fx.chiazze.quante(), 0, "svuota pulisce mare e terra")
	fx.queue_free()


func prova_gli_incendi_si_accendono_e_si_spengono() -> void:
	var e: Effetti = _effetti()
	e.evento(_evento(Evento.Tipo.INCENDIO, 900, 1.0, &"grande"))
	e.evento(_evento(Evento.Tipo.INCENDIO, 900, 1.0, &"grande"))
	_passa(e, 1.0)
	uguale(e.scoppi.vivi(), 1, "lo stesso incendio non si accende due volte")
	uguale(e.terra.colonne.quanti(), 1, "e ha una colonna sola")
	e.evento(_evento(Evento.Tipo.INCENDIO, 900, 0.0, &"grande"))
	verifica(e.scoppi._posti[0].libero_da < INF, "spento: il fumo finisce la sua vita e il posto torna libero")
	Mondo.tempo += 400.0
	_passa(e, 0.1)
	uguale(e.scoppi.vivi() + e.terra.colonne.quanti(), 0, "dopo un po' non c'è più niente")


## tetti decisi il 22/12: tutti i disegni degli effetti sotto 12 MB sul telefono e 38 sul computer (compressi, un byte per punto, con i
## livelli). Il computer era a 66 su un tetto di 700 per tutto il gioco
func prova_i_disegni_pesano_poco() -> void:
	for caso: Array in [["telefono", ["_telefono", "_moto_telefono"], TETTO_TELEFONO_MB], ["computer", ["", "_moto"], TETTO_COMPUTER_MB]]:
		var peso: float = 0.0
		for nome: String in RicetteScoppi.FOGLI:
			for coda: String in caso[1]:
				var via: String = Scoppi.VIA_FOGLI + nome + coda + ".webp"
				verifica(ResourceLoader.exists(via), "%s: c'è la copia per il %s" % [nome, caso[0]])
				var t: Resource = load(via)
				var a: TextureLayered = t as TextureLayered
				if a != null:
					peso += a.get_width() * a.get_height() * a.get_layers() * 4.0 / 3.0
				else:
					peso += _peso_piana(t as Texture2D)
		peso += _peso_piana(load(Scoppi.VIA_FOGLI + "minuti.webp") as Texture2D)
		verifica(peso / 1048576.0 < float(caso[2]), "disegni degli effetti sul %s: %.1f MB, tetto %.0f" % [caso[0], peso / 1048576.0, caso[2]])
		nota("disegni degli effetti sul %s: %.1f MB" % [caso[0], peso / 1048576.0])


func _peso_piana(t: Texture2D) -> float:
	return t.get_width() * t.get_height() * 4.0 / 3.0


func prova_le_ricette_stanno_nei_posti() -> void:
	for nome: StringName in RicetteScoppi.TUTTE:
		var r: Dictionary = RicetteScoppi.TUTTE[nome]
		var quante: int = 0
		var lunga: float = 0.0
		for s: Dictionary in r["strati"]:
			quante += int(s["n"])
			lunga = maxf(lunga, float(s["vita"][1]) * 0.93 + (float(s["ritardo"][1]) if s.has("ritardo") else 0.0))
		verifica(quante <= Scoppi.PARTICELLE, "%s: %d particelle, posto per %d" % [nome, quante, Scoppi.PARTICELLE])
		if float(r["durata"]) > 0.0:
			verifica(float(r["durata"]) >= lunga * 0.9, "%s: il posto si libera (%.1f s) solo quando il fumo è svanito (%.1f s)" % [nome, r["durata"], lunga])


## l'app per iPhone e iPad non contiene i fogli interi, qualunque profilo si scelga
func prova_fogli_con_una_misura_sola() -> void:
	var tutte: Callable = func(_v: String) -> bool: return true
	var solo_piccole: Callable = func(v: String) -> bool: return v.ends_with("_telefono.webp")
	verifica(Scoppi.via_foglio("fumo", true, tutte).ends_with("fumo_telefono.webp"), "telefono: la copia piccola")
	verifica(Scoppi.via_foglio("fumo", false, tutte).ends_with("fumo.webp"), "computer: il foglio intero")
	verifica(Scoppi.via_foglio("fumo", false, solo_piccole).ends_with("fumo_telefono.webp"), "iPad a dettagli alti: la copia piccola, che è l'unica")


## epilessia fotosensibile: mai più di tre lampi grandi in un secondo addosso a chi guarda, quante che siano le bombe
func prova_mai_piu_di_tre_lampi_al_secondo() -> void:
	var occhio := Camera3D.new()
	radice.add_child(occhio)
	occhio.global_position = Mondo.in_scena(POSTO)
	var luci := LuciLampo.new()
	radice.add_child(luci)
	luci.imposta_profilo(load("res://profili/ultra.tres") as ProfiloGrafico)
	luci.camera = occhio
	var prima: float = Mondo.tempo
	var accesi: PackedFloat64Array = []
	for i: int in 60:                                 # tre secondi, venti scoppi al secondo
		Mondo.tempo = prima + i * 0.05
		luci.accendi(POSTO + Vector3(40.0, 0.0, 0.0), Color.WHITE, 8.0, 300.0, 0.03)
		if luci.accesi_ora() > 0:
			accesi.append(Mondo.tempo)
	verifica(accesi.size() >= 8, "gli altri si vedono: %d in tre secondi" % accesi.size())
	for i: int in accesi.size() - 3:
		verifica(accesi[i + 3] - accesi[i] > 0.99, "quattro lampi in %.2f s" % (accesi[i + 3] - accesi[i]))
	luci.svuota()
	for i: int in 4:
		luci.accendi(POSTO + Vector3(5000.0 + i, 0.0, 0.0), Color.WHITE, 8.0, 300.0, 1.0)
	uguale(luci.accesi_ora(), mini(4, (load("res://profili/ultra.tres") as ProfiloGrafico).luci_lampo_max), "quelli lontani non illuminano chi guarda e non si contano")
	Mondo.tempo = prima
	luci.queue_free()
	occhio.queue_free()


# quanto particelle.gdshader ingrandisce la particella i vista da `metri`
func _cresce(e: Effetti, i: int, metri: float) -> float:
	return clampf(metri / Scoppi.SI_VEDE_FINO_A, 1.0, e.scoppi._dati[i * Scoppi.NUMERI + 18])


## 22/12, ripresa di un abbattimento: i colpi ingranditi per essere visti da 300 metri restavano grandi quando la camera ci passava accanto, e i
## pezzetti sembravano fogli di carta larghi mezza coda. Da vicino un pezzetto è un pezzetto, e ha la vernice del suo aereo
func prova_da_vicino_i_pezzetti_sono_piccoli_e_dipinti() -> void:
	for tipo: StringName in [&"g4m", &"f6f"]:
		for quale: StringName in [&"strappo", &"granata"]:
			var e: Effetti = _effetti()
			_aereo(1, tipo)
			e.aerei.giocatore = 2
			e.scoppi._camera.global_position = Mondo.in_scena(POSTO + Vector3(0.0, 0.0, 300.0))
			e.scoppi.colpetto(quale, POSTO, 1.0, Vector3.UP, Vector3.ZERO, -1.0e6, Effetti.PIU_GRANDE.x, e._pelle(1))
			var pezzi: int = 0
			for i: int in e.scoppi._colpetto_n:
				var o: int = i * Scoppi.NUMERI
				if not (int(e.scoppi._dati[o + 16]) & 63) in RicetteScoppi.SCHEGGE:
					continue
				pezzi += 1
				var largo: float = e.scoppi._dati[o + 6] * _cresce(e, i, 12.0) * 0.4          # nel disegno il pezzo più grande è un quinto della cella
				verifica(largo < 0.55, "%s: da vicino un pezzetto è largo %.2f m" % [tipo, largo])
				verifica(e.scoppi._dati[o + 13] < 0.45, "%s: non è bianco come la carta (%.2f)" % [tipo, e.scoppi._dati[o + 13]])
			verifica(pezzi > 0, "%s: qualche pezzetto salta" % tipo)


## Davide, 22/12: «mi piace molto l'esperienza di sparo … però meno fumi, meno cose». Una raffica buona sono venti centri al secondo: a ognuno il
## suo lampo, ma fumo e pezzetti solo ogni tanto, se no l'aereo inseguito sparisce
func prova_una_raffica_a_segno_non_copre_il_bersaglio() -> void:
	for forza: float in [0.4, 0.5]:
		var e: Effetti = _effetti()
		_aereo(1, &"a6m")
		e.aerei.giocatore = 2
		e.scoppi._camera.global_position = Mondo.in_scena(POSTO + Vector3(0.0, 0.0, 110.0))
		for i: int in 20:
			var colpo: Evento = _evento(Evento.Tipo.COLPO_AEREO, 1, forza, &"ala")
			colpo.da = 2
			e.evento(colpo)
			_passa(e, 0.05)
		# un lampo e le scintille a colpo: il resto è ciò che si vede ogni tanto
		var comune: int = 0
		for s: Dictionary in RicetteScoppi.COLPETTI[&"lamiera"]["strati"]:
			comune += int(s["n"])
		verifica(comune <= 8, "un colpo comune resta leggero (%d particelle)" % comune)
		var resto: int = e.scoppi._colpetto_n - 20 * comune
		nota("venti centri in un secondo, forza %.1f: %d particelle, di cui %d di fumo, pezzetti e granate" % [forza, e.scoppi._colpetto_n, resto])
		verifica(resto > 0, "ogni tanto si vede la lamiera strapparsi")
		verifica(resto <= 24, "ma non a ogni colpo (%d particelle in più)" % resto)
	for s: Dictionary in RicetteScoppi.COLPETTI[&"lamiera"]["strati"]:
		var d: Variant = s["disegno"]
		verifica(not (d is String or (d is Array and d == RicetteScoppi.SCHEGGE)), "il colpo comune non fa né fumo né pezzetti")


## l'acqua che si alza è bianca, in Battaglia aperta e ovunque; solo a Samar, dove la radio lo racconta, ogni nave giapponese ha il colore suo
func prova_le_granate_giapponesi_colorano_l_acqua() -> void:
	var e: Effetti = _effetti()
	var visti: Array[Color] = []
	var bianchi: int = 0
	for id: int in [10, 11, 12]:
		var n := Nave.new()
		n.id = id
		n.squadra = Mezzo.USA if id == 12 else Mezzo.GIAPPONE
		var v := VistaMezzo.new()
		radice.add_child(v)
		v.mezzo = n
		_viste[id] = v
		e.granate_colorate = false
		bianchi += int(e.colore_granata(id) == Color.WHITE)
		e.granate_colorate = true
		visti.append(e.colore_granata(id))
	uguale(bianchi, 3, "senza la richiesta della missione l'acqua è sempre bianca")
	var chiedono: Array[String] = []
	for cartella: String in ["res://dati/campagna/missioni", "res://modi"]:
		for f: String in DirAccess.get_files_at(cartella):
			if FileAccess.get_file_as_string(cartella.path_join(f)).contains("granate_colorate"):
				chiedono.append(f)
	uguale(chiedono, ["op9-m4.json"] as Array[String], "la chiede solo Samar")
	uguale(visti[2], Color.WHITE, "le granate americane alzano acqua bianca")
	uguale(e.colore_granata(-1), Color.WHITE, "e anche le bombe")
	verifica(visti[0] != visti[1] and visti[0] != Color.WHITE, "due navi, due colori")
	e.scoppi.lancia(&"bomba_mare", POSTO)
	var bianca: Vector3 = Vector3(e.scoppi._dati[12], e.scoppi._dati[13], e.scoppi._dati[14])
	e.scoppi.lancia(&"bomba_mare", POSTO, 1.0, Vector3.UP, Vector3.ZERO, 0.0, 0.0, visti[0])
	var tinta: Vector3 = Vector3(e.scoppi._dati[12], e.scoppi._dati[13], e.scoppi._dati[14])
	verifica(tinta.is_equal_approx(bianca * Vector3(visti[0].r, visti[0].g, visti[0].b)), "l'acqua prende il colore della nave")


## Davide, 24/12 (12:52): «l'esplosione, il rumore che fa piacere… deve tutto stimolare». Chi cadeva prendeva fuoco e basta: ora il motore scoppia
func prova_chi_cade_scoppia() -> void:
	for caso: Array in [[Danni.Stato.CADUTA_FUMO, 1], [Danni.Stato.VITE, 1], [Danni.Stato.ESPLOSO, 0], [Danni.Stato.SCHIANTATO, 0]]:
		var e: Effetti = _effetti()
		var a: Aereo = _aereo(1)
		a.danni = Danni.new()
		(a.danni as Danni).stato = caso[0]
		a.vivo = false                       # la battaglia lo segna perduto anche mentre sta ancora cadendo
		e.aerei.giocatore = 2
		e.evento(_evento(Evento.Tipo.ABBATTUTO, 1))
		var quante: int = e.scoppi._posti.filter(func(p: Scoppi.Posto) -> bool: return p.nome == &"vampata").size()
		uguale(quante, caso[1], "stato %d: vampata" % caso[0])
		e.queue_free()
	# la ripresa dell'abbattimento ci sta accanto: fuoco e fumo si diradano, se no lo schermo diventa tutto arancio
	for strato: Dictionary in RicetteScoppi.TUTTE[&"vampata"]["strati"]:
		if str(strato["disegno"]) in ["a", "b"]:
			verifica(float(strato.get("dirada", 0.0)) >= 0.7, "da vicino si dirada")
			verifica(float(strato["r1"][1]) <= 6.0, "ed è grande quanto l'aereo: cresce solo con la distanza")
	verifica(float(RicetteScoppi.TUTTE[&"vampata"].get("cresce", 1.0)) >= 3.0, "da trecento metri su un telefono non è un puntino")


## 25/12, vicino a una portaerei: la contraerea occupava tutti i posti e la bomba appena scoppiata spariva
func prova_la_contraerea_non_ruba_il_posto_a_uno_scoppio() -> void:
	var e: Effetti = _effetti()
	e.scoppi._camera.global_position = Mondo.in_scena(POSTO)
	var bomba: int = e.scoppi.lancia(&"bomba_mare", POSTO + Vector3(1500.0, 0.0, 0.0))
	for i: int in 60:
		e.scoppi.lancia(&"flak", POSTO + Vector3(0.0, 0.0, -200.0 - i))
	verifica(e.scoppi.acceso(bomba), "la bomba di un attimo fa si vede ancora")
	verifica(float(RicetteScoppi.TUTTE[&"flak"]["strati"][0].get("dirada", 0.0)) > 0.0, "e lo sbuffo che si attraversa si dirada")


## 25/12: le righe bianche accanto alla camera erano il vapore delle ali e la benzina degli aerei vicini. Si sciolgono a ogni età
func prova_vapore_e_benzina_non_coprono_la_vista() -> void:
	var codice: String = (load("res://effetti/nastri/nastri.gdshader") as Shader).code
	verifica(codice.contains("smoothstep(CHIARO_VICINO.x, CHIARO_VICINO.y, r / d * abs(PROJECTION_MATRIX[1][1]))"), "si guarda quanto sono larghi sullo schermo")
	for stile: Dictionary in Nastri.STILI:
		var chiaro: bool = (stile["da"] as Color).srgb_to_linear().r > 0.8
		uguale(chiaro, stile["nome"] in [&"condensa", &"alta_quota", &"carburante"], "%s: filo chiaro" % stile["nome"])


func prova_i_colpi_degli_altri_si_riconoscono() -> void:
	var e: Effetti = _effetti()
	e.traccianti.giocatore = 2
	verifica(e.traccianti.classe_di(2) < 0.1, "i suoi hanno la scia intera, quella approvata")
	verifica(e.traccianti.classe_di(5) > 0.1, "quelli degli altri no: accanto alla camera erano raggi")
