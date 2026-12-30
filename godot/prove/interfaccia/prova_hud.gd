extends Prova
## L'HUD di volo: disposizione nei cinque formati e nelle lingue lunghe, segni sui bersagli, campi che il nucleo può non
## avere, partite che cambiano o finiscono, replay, costo di un fotogramma.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Pezzo := preload("res://interfaccia/hud/pezzo.gd")

## le frasi di radio più lunghe nelle lingue provate
const RADIO: Array[String] = [
	"Bomb run, Leader: stay low and level, tap BOMB as the target passes under you.",
	"Sakura Leader, you're on reserve fuel. Land at the base or on the carrier to refuel.",
]


## un aereo di un nucleo che dice anche salute, munizioni e carico
class Ricco extends Aereo:
	func _init() -> void:
		super()
		salute = 0.6
		munizioni = 0.2
		carico_rimasto = 2


## tutto acceso: bassi, gregari, carico, salute, munizioni
class Piena extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		quota_partenza = 150.0
		super.prepara(dati, s)
		var r: Ricco = Ricco.new()
		r.id = giocatore.id
		r.tipo = giocatore.tipo
		r.squadra = giocatore.squadra
		r.giocatore = true
		r.modello = VoloFisico.new()   # col volo realistico ci sono anche manetta e flap
		r.metti(giocatore.pos, Vector3(0, 0, -1), 120.0)
		aerei[0] = r
		giocatore = r


class Folla extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		for i: int in 36:
			zeri.append(Vector3((i % 9) * 170.0 - 700.0, (i % 5) * 45.0 - 90.0, (i % 7) * 380.0 - 700.0))
		zeri = zeri.slice(4)
		super.prepara(dati, s)


func _radio(frase: String) -> void:
	var e: Evento = Evento.new(Evento.Tipo.RADIO)
	e.nome = StringName(frase)
	Sessione.evento.emit(e)


## accende ogni elemento dell'HUD insieme: danni, allarme, radio
func _accendi(b: Banco) -> void:
	var io: Aereo = b.partita.giocatore
	io.menomazioni.portanza_dx = 0.4
	io.pos.y = 40.0
	io.vel.y = -30.0
	for frase: String in RADIO:
		b.ui.evento(_frase(frase))
	b.passi()


func _frase(frase: String) -> Evento:
	var e: Evento = Evento.new(Evento.Tipo.RADIO)
	e.nome = StringName(frase)
	return e


static func _rettangolo(b: Banco, c: Control) -> Rect2:
	return Rect2(c.position / b.hud.k, c.size / b.hud.k)


static func _si_toccano(a: Pezzo, ra: Rect2, b: Pezzo, rb: Rect2) -> bool:
	if a.tondo and b.tondo:
		return ra.get_center().distance_to(rb.get_center()) < (ra.size.x + rb.size.x) / 2.0 - 0.5
	if a.tondo or b.tondo:
		var cerchio: Rect2 = ra if a.tondo else rb
		var retto: Rect2 = rb if a.tondo else ra
		var vicino_a: Vector2 = cerchio.get_center().clamp(retto.position, retto.end)
		return vicino_a.distance_to(cerchio.get_center()) < cerchio.size.x / 2.0 - 0.5
	return ra.grow(-0.5).intersects(rb)


## che cosa non va nella disposizione: fuori dall'area sicura, sovrapposti, piccoli da toccare, scritte che non stanno
func _difetti(b: Banco, formato: String) -> PackedStringArray:
	var f: Array = Banco.FORMATI[formato]
	var punti: Vector2 = Vector2(f[0] as Vector2i)
	var m: Array = f[1]
	var sicura: Rect2 = Rect2(m[3], m[0], punti.x - m[1] - m[3], punti.y - m[0] - m[2])
	var male: PackedStringArray = PackedStringArray()
	var tutti: Array[Pezzo] = b.hud.elementi()
	for i: int in tutti.size():
		var a: Pezzo = tutti[i]
		var r: Rect2 = _rettangolo(b, a)
		if not sicura.grow(0.5).encloses(r):
			male.append("%s esce dall'area sicura: %s in %s" % [a.name, r, sicura])
		if a.tocco and (r.size.x < TemaUI.TOCCO_MINIMO - 0.1 or r.size.y < TemaUI.TOCCO_MINIMO - 0.1):
			male.append("%s è piccolo da toccare: %s" % [a.name, r.size])
		for t: String in a.testi_stretti():
			male.append("%s: %s" % [a.name, t])
		for j: int in range(i + 1, tutti.size()):
			var attaccati: bool = a in b.strumento() and tutti[j] in b.strumento()      # la ghiera di uno entra sotto quella dell'altra
			if _si_toccano(a, r.grow(-7.0) if attaccati else r, tutti[j], _rettangolo(b, tutti[j])):
				male.append("%s sopra %s" % [a.name, tutti[j].name])
	return male


func prova_disposizione_nei_formati_e_nelle_lingue() -> void:
	Impostazioni.scrivi("accesso/sottotitoli", true)      # il caso più pieno
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		for formato: String in Banco.FORMATI:
			var b: Banco = Banco.new(radice, formato, Piena.new())
			for lingua: String in ["en", "de", "ja", "it", "fr", "es", "pt"]:
				Traduzioni.imposta(lingua)
				b.hud.radio.zitta()
				_accendi(b)
				await fotogrammi(1)   # disegna davvero: un errore in un _draw si vede solo così
				# senza tocco restano i fissi e la spia del carico
				var attesi: int = 16 if Banco.FORMATI[formato][2] == 1 else 12     # con la guida («che cosa fare adesso»), la barra della salute e, col dito, il tasto del bersaglio
				uguale(b.hud.elementi().size(), attesi, "%s %s: elementi accesi" % [formato, lingua])
				for giro: String in ["", " ingranditi"]:
					for d: String in _difetti(b, formato):
						verifica(false, "%s %s %s%s: %s" % [formato, lingua, lato, giro, d])
					b.hud.ingrandisci()
					b.passi(20)
				verifica(not b.hud.grande, "due tocchi e si torna com'era")
			b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")
	Traduzioni.imposta("it")


## la Battaglia aperta ha la carta più larga, nodi e piedi e due spie in più: niente si tocca, in nessuna lingua (Davide, 29/12)
func prova_disposizione_nella_battaglia_aperta() -> void:
	HudVolo.aperta_prova = 1
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		for formato: String in Banco.FORMATI:
			var b: Banco = Banco.new(radice, formato, Piena.new())
			for lingua: String in ["en", "de", "ja", "it", "fr", "es", "pt"]:
				Traduzioni.imposta(lingua)
				b.hud.radio.zitta()
				_accendi(b)
				await fotogrammi(1)
				var difetti: PackedStringArray = _difetti(b, formato)
				verifica(difetti.is_empty(), "%s %s %s: %s" % [formato, lingua, lato, "; ".join(difetti)])
			b.smonta()
	HudVolo.aperta_prova = -1
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")
	Traduzioni.imposta("it")


## i pezzi dell'aereo del giocatore (ali, fusoliera, coda, deriva) dove li mette la camera da dietro, in punti dello schermo
static func _aereo_sullo_schermo(b: Banco, tipo: StringName, vel: float) -> Array[Rect2]:
	var scheda: SchedaMezzo = SchedaMezzo.di(tipo)
	var schermo: Vector2 = b.hud.size
	var fov: float = Regia.campo_di(Regia.Vista.INSEGUI, schermo)
	var quanto: float = Inquadratura.quanto_a(Inquadratura.per_velocita(scheda.misure, Regia.CAMPO_MISURA, schermo / b.hud.k, scheda.centro), vel)
	var punti: PackedVector3Array = Inquadratura.sagoma(scheda.misure, scheda.centro)
	var pezzi: Array[Rect2] = []
	var vicino_: float = Regia.campo_vicino(schermo, Regia.VISTA_MIN.x)     # la camera di prima e la vista vicina: nessun tasto su nessuna
	for camera: Array in [[fov, Vector2.ONE * Inquadratura.arretra(Regia.CAMPO_MISURA, fov)],
			[vicino_, Inquadratura.stretta(Regia.CAMPO_MISURA, fov, vicino_)]]:
		var mezzo_campo: float = tan(deg_to_rad(float(camera[0])) * 0.5)
		var scala: Vector2 = camera[1]
		for i: int in range(0, punti.size(), 8):
			var r: Rect2 = Inquadratura.proietta(punti.slice(i, i + 8), Inquadratura.distanza(vel) * quanto * scala.x,
					Inquadratura.SOPRA * quanto * scala.y, mezzo_campo, schermo.x / schermo.y)
			pezzi.append(Rect2(r.position * schermo / b.hud.k, r.size * schermo / b.hud.k))
	return pezzi


static func _pulsanti_sull_aereo(b: Banco, tipo: StringName) -> PackedStringArray:
	var male: PackedStringArray = PackedStringArray()
	for vel: float in [0.0, 45.0, 60.0, 82.0]:
		for pezzo: Rect2 in _aereo_sullo_schermo(b, tipo, vel):
			for nome: StringName in b.hud.pulsanti:
				var p: Pezzo = b.hud.pulsanti[nome]
				var r: Rect2 = _rettangolo(b, p)
				if p.visible and r.get_center().distance_to(r.get_center().clamp(pezzo.position, pezzo.end)) < r.size.x / 2.0:
					male.append("%s sopra %s a %d m/s" % [nome, tipo, vel])
	return male


## al decollo su iPhone di lato il tasto dei flap stava sulla punta dell'ala: nessun tasto sopra l'aereo, con nessun aereo e formato
func prova_nessun_pulsante_sull_aereo() -> void:
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		for formato: String in Banco.FORMATI:
			var b: Banco = Banco.new(radice, formato, Piena.new())
			_accendi(b)
			for tipo: StringName in [&"f4u", &"f6f", &"sbd", &"tbf", &"a6m"]:      # quelli che la campagna fa pilotare
				uguale(_pulsanti_sull_aereo(b, tipo), PackedStringArray(), "%s %s" % [formato, lato])
			if formato == "iphone-di-lato" and lato == "destra":
				# guasto voluto: dove stava prima
				b.hud._posto(b.hud.pulsanti[&"turbo"], Rect2(505, 235, 54, 54))
				verifica(not _pulsanti_sull_aereo(b, &"f6f").is_empty(), "il tasto sull'ala si vede")
			b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")


## sul telefono nella Battaglia aperta si spara da sé: FIRE sparisce e BOOST prende il suo angolo, senza accavallarsi e senza coprire l'aereo
func prova_senza_fire_boost_prende_l_angolo() -> void:
	HudVolo.aperta_prova = 1
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		for formato: String in ["iphone-di-lato", "iphone-in-piedi"]:
			var b: Banco = Banco.new(radice, formato, Piena.new())
			_accendi(b)
			var angolo: Vector2 = _rettangolo(b, b.hud.pulsanti[&"fuoco"]).end
			b.hud._senza_fuoco = true
			b.hud.disponi()
			b.hud.pulsanti[&"fuoco"].visible = false
			var turbo: Rect2 = _rettangolo(b, b.hud.pulsanti[&"turbo"])
			vicino(turbo.end.y, angolo.y, 0.5, "%s %s: BOOST scende dove stava FIRE" % [formato, lato])
			uguale(_difetti(b, formato), PackedStringArray(), "%s %s" % [formato, lato])
			uguale(_pulsanti_sull_aereo(b, &"f6f"), PackedStringArray(), "%s %s sull'aereo" % [formato, lato])
			b.smonta()
	HudVolo.aperta_prova = -1
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")


## sui grandi aerei il tasto del posto spinge in su quello del bersaglio: non deve finire sotto i quadranti
func prova_col_posto_il_bersaglio_resta_libero() -> void:
	for aperta: int in [0, 1]:
		HudVolo.aperta_prova = aperta
		for lato: String in ["destra", "sinistra"]:
			Impostazioni.scrivi("comandi/disposizione_tocco", lato)
			for formato: String in Banco.FORMATI:
				if Banco.FORMATI[formato][2] != 1:
					continue
				for senza_fuoco: bool in [false, true]:
					var b: Banco = Banco.new(radice, formato, Piena.new())
					for giro: String in ["", " ingranditi"]:
						_accendi(b)
						b.hud._senza_fuoco = senza_fuoco
						_col_posto(b)
						b.hud.pulsanti[&"fuoco"].visible = not senza_fuoco
						var male: PackedStringArray = PackedStringArray()
						for d: String in _difetti(b, formato):
							if d.contains("Bersaglio") or d.contains("Posto"):
								male.append(d)
						for tipo: StringName in [&"f6f", &"b25", &"b29"]:
							for d: String in _pulsanti_sull_aereo(b, tipo):
								# nella campagna il posto con la carta grande sta dov'è sempre stato
								if d.begins_with("bersaglio") or (aperta == 1 and d.begins_with("posto")):
									male.append(d)
						uguale(male, PackedStringArray(), "%s %s aperta=%d senza_fuoco=%s%s" % [formato, lato, aperta, senza_fuoco, giro])
						b.hud.ingrandisci()
						b.passi(20)
					b.smonta()
	HudVolo.aperta_prova = -1
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")


## guasti voluti: il controllo della disposizione deve accorgersene
func prova_il_controllo_vede_i_guasti() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato", Piena.new())
	_accendi(b)
	uguale(_difetti(b, "iphone-di-lato").size(), 0, "di partenza è a posto")
	var turbo: Control = b.hud.pulsanti[&"turbo"]
	var dove: Vector2 = turbo.position
	turbo.position = b.hud.pulsanti[&"fuoco"].position
	verifica(str(_difetti(b, "iphone-di-lato")).contains("sopra"), "non vede due pulsanti sovrapposti")
	turbo.position = Vector2.ZERO
	verifica(str(_difetti(b, "iphone-di-lato")).contains("area sicura"), "non vede un pulsante fuori dall'area sicura")
	turbo.position = dove
	turbo.size = Vector2(30, 30) * b.hud.k
	verifica(str(_difetti(b, "iphone-di-lato")).contains("piccolo"), "non vede un bersaglio piccolo")
	turbo.size = Vector2(72, 72) * b.hud.k
	b.hud.pulsanti[&"turbo"].metti_testo("Progress in this mission will be lost.")
	verifica(str(_difetti(b, "iphone-di-lato")).contains("non sta"), "non vede una scritta che non ci sta")
	b.smonta()


func _segno(b: Banco, specie: int, id: int) -> RefCounted:
	for i: int in b.hud.segni.quanti:
		var s: RefCounted = b.hud.segni.segni[i]
		if s.specie == specie and s.id == id:
			return s
	return null


func _segni_di(b: Banco, id: int) -> int:
	var n: int = 0
	for i: int in b.hud.segni.quanti:
		n += 1 if b.hud.segni.segni[i].id == id else 0
	return n


func prova_segni_sui_bersagli() -> void:
	var b: Banco = Banco.new(radice)
	b.passi(5)
	await fotogrammi(2)
	var davanti: int = 4     # il primo Zero della partita finta, a 420 m davanti
	var dietro: int = 7      # quello alle spalle
	var riquadro: RefCounted = _segno(b, Segni.Specie.RIQUADRO, davanti)
	verifica(riquadro != null and riquadro.scritta, "lo Zero davanti ha riquadro, distanza e quota")
	if riquadro != null:
		uguale(riquadro.colore, TemaUI.nemico(), "rosso il nemico")
		vicino(riquadro.dist, 425.0, 40.0, "distanza")
		var atteso: Vector2 = b.camera.unproject_position(Mondo.in_scena(b.partita.aerei[3].pos)) / b.hud.k
		verifica(riquadro.p.distance_to(atteso) < 1.0, "il segno sta dov'è il nemico")
	verifica(_segno(b, Segni.Specie.ANTICIPO, davanti) != null, "punto d'anticipo sul nemico principale")
	verifica(_segno(b, Segni.Specie.MIRA, -1) != null, "collimatore")
	var freccia: RefCounted = _segno(b, Segni.Specie.FRECCIA, dietro)
	verifica(freccia != null, "freccia per il nemico alle spalle")
	if freccia != null:
		var r: Rect2 = Rect2(freccia.p - Vector2(12, 12), Vector2(24, 24))
		verifica(b.hud.area.encloses(r), "la freccia sta nell'area sicura")
		for e: Pezzo in b.hud.elementi():
			if e != b.hud.radio and e != b.hud.spia:
				verifica(not _rettangolo(b, e).intersects(r), "freccia sopra %s" % e.name)
	for i: int in b.hud.segni.quanti:
		var s: RefCounted = b.hud.segni.segni[i]
		if s.id == 2 or s.id == 3:
			uguale(s.specie, Segni.Specie.AMICO, "i gregari hanno il segno amico")
			uguale(s.colore, TemaUI.amico(), "e il colore amico")
	uguale(_segni_di(b, 100), 0, "la nave a 5 km, che nessun obiettivo chiede, non si segna")
	Impostazioni.scrivi("accesso/colori", "daltonici")
	b.passi()
	riquadro = _segno(b, Segni.Specie.RIQUADRO, davanti)
	verifica(riquadro != null and riquadro.colore == TemaUI.NEMICO_DALTONICI, "colori per daltonici")
	Impostazioni.scrivi("accesso/colori", "normali")
	# abbattuto o tolto dalla partita: non resta niente
	await fotogrammi(2)
	verifica(b.hud.segni._scritte.has(davanti), "le scritte del nemico sono in memoria finché c'è")
	b.partita.aerei[3].vivo = false
	b.passi()
	uguale(_segni_di(b, davanti), 0, "abbattuto: nessun segno")
	verifica(not b.hud.segni._scritte.has(davanti), "abbattuto: dimenticato")
	b.partita.aerei.remove_at(6)
	b.passi()
	uguale(_segni_di(b, dietro), 0, "tolto dalla partita: nessun segno")
	b.smonta()


func prova_campi_che_il_nucleo_puo_non_avere() -> void:
	var b: Banco = Banco.new(radice)
	b.passi()
	uguale(b.hud.vita.salute, 1.0, "un aereo intero ha la barra piena")
	verifica(b.hud.vita.visible, "la barra di chi gioca si vede sempre")
	uguale(b.hud.contatori.munizioni, -1.0, "colpi senza limite: niente barra delle munizioni")
	verifica(not b.hud.pulsanti[&"sgancio"].visible, "senza carico, niente sgancio")
	verifica(not b.hud.danni.visible, "intero: niente sagoma dei danni")
	b.partita.giocatore.menomazioni.spinta = 0.5
	b.passi()
	verifica(b.hud.danni.visible, "danneggiato: compare la sagoma")
	b.smonta()
	b = Banco.new(radice, "iphone-di-lato", Piena.new())
	b.passi()
	await fotogrammi(2)
	vicino(b.hud.vita.salute, 0.6, 0.001, "salute")
	vicino(b.hud.contatori.munizioni, 0.2, 0.001, "munizioni")
	verifica(b.hud.pulsanti[&"sgancio"].visible and b.hud.pulsanti[&"sgancio"].restano == 2, "nel volo libero il tasto mostra quante ne dice il nucleo")
	b.smonta()


func prova_allarmi_e_radio() -> void:
	Impostazioni.scrivi("accesso/sottotitoli", true)
	var b: Banco = Banco.new(radice)
	b.passi()
	uguale(b.hud.spia.allarme, "", "in quota nessun allarme")
	b.partita.giocatore.stallo = 0.8
	b.passi()
	uguale(b.hud.spia.allarme, "STALL", "stallo")
	b.partita.giocatore.stallo = 0.0
	var guasti: Danni = Danni.new()
	guasti.fuoco = 0.3
	b.partita.giocatore.danni = guasti
	b.passi()
	uguale(b.hud.spia.allarme, "FIRE", "l'aereo brucia: la fiamma con le frecce in giù")
	verifica(b.hud.spia.visible, "e si vede")
	guasti.fuoco = 0.0
	b.passi()
	uguale(b.hud.spia.allarme, "", "spenta la fiamma, spenta la spia")
	b.partita.giocatore.pos.y = 40.0
	b.partita.giocatore.vel.y = -30.0
	b.passi()
	uguale(b.hud.spia.allarme, "PULL UP", "quota bassa in picchiata")
	b.partita.giocatore.comandi.carrello = true   # col dito lo decide l'aereo, e i comandi lo seguono
	b.passi()
	uguale(b.hud.spia.allarme, "PULL UP", "col carrello giù ma a picco si avvisa lo stesso: è uno schianto")
	b.partita.giocatore.vel.y = -8.0
	b.passi()
	uguale(b.hud.spia.allarme, "", "col carrello giù e una discesa dolce si sta atterrando: niente allarme")
	b.partita.giocatore.comandi.carrello = false
	_radio("chiave_interna")
	verifica(not b.hud.radio.visible, "una chiave senza testo non si mostra")
	_radio(RADIO[0])
	b.ui.evento(_frase(RADIO[0]))
	verifica(b.hud.radio.visible and b.hud.radio.messaggi.size() == 1, "il messaggio radio compare")
	for i: int in 9 * 60:
		b.ui.fotogramma(1.0 / 60.0)
	verifica(not b.hud.radio.visible, "e dopo un po' sparisce")
	b.smonta()


func prova_partita_che_cambia_finisce_e_replay() -> void:
	var b: Banco = Banco.new(radice)
	b.dito(0, Vector2(150, 200), true)
	b.ui.evento(_frase(RADIO[0]))
	b.passi(30)
	var registrata: Registrazione = Sessione.registrazione
	# un'altra partita con l'HUD acceso
	Sessione.inizia(Banco.FintaVolo.new(), {}, 2, ComandiGiocatore.new())
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.hud.visible and b.hud.radio.messaggi.is_empty(), "partita nuova: radio pulita")
	verifica(b.hud.comandi == Sessione.sorgente and not b.hud.stick.visible, "partita nuova: comandi nuovi, niente stick rimasto")
	# finisce
	Sessione.partita.finita = true
	b.ui.fotogramma(1.0 / 60.0)
	verifica(not b.hud.pulsanti[&"fuoco"].visible and b.hud.segni.quanti == 0, "partita finita: niente pulsanti né segni")
	b.ui.apri_pausa()
	verifica(b.ui.pausa == null, "a partita finita non si va in pausa")
	Sessione.chiudi()
	b.ui.fotogramma(1.0 / 60.0)
	verifica(not b.hud.visible, "senza partita l'HUD non si vede")
	b.dito(0, Vector2(150, 200), false)
	# replay: nessuno comanda
	verifica(Sessione.rivedi(Banco.FintaVolo.new(), {}, registrata), "il replay parte")
	Mondo.metti_origine(Sessione.partita.giocatore.pos)
	for i: int in 10:
		Sessione.un_passo()
		b.ui.fotogramma(1.0 / 60.0)
	b.dito(1, Vector2(150, 200), true)
	b.ui.evento(_frase(RADIO[0]))
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.hud.visible and b.hud.kmh.visible, "replay: strumenti accesi")
	verifica(not b.hud.pulsanti[&"fuoco"].visible and not b.hud.leva.visible and not b.hud.stick.visible, "replay: nessun comando a schermo")
	b.smonta()


func prova_costo_con_quaranta_mezzi() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato", Folla.new())
	uguale(b.partita.aerei.size() + b.partita.navi.size(), 40, "quaranta mezzi")
	var somma: int = 0
	var peggiore: int = 0
	for i: int in 300:
		Sessione.un_passo()
		b.inquadra()
		var t: int = Time.get_ticks_usec()
		b.ui.fotogramma(1.0 / 60.0)
		t = Time.get_ticks_usec() - t
		somma += t
		peggiore = maxi(peggiore, t)
	nota("fotogramma dell'HUD con 40 mezzi: media %.2f ms, peggiore %.2f ms (senza il disegno; %d segni)" % [somma / 300000.0,
			peggiore / 1000.0, b.hud.segni.quanti])
	verifica(somma / 300 < 8000, "un fotogramma dell'HUD costa troppo")
	b.smonta()


## sul telefono gli obiettivi si ricontano dieci volte al secondo, non a ogni fotogramma: devono arrivare lo stesso, e restare
func prova_sul_telefono_gli_obiettivi_arrivano_lo_stesso() -> void:
	var b: Banco = Banco.new(radice)
	b.passi(5)
	b.ui.fotogramma(1.0 / 60.0)
	var atteso: Array = b.hud.obiettivi.quadro(b.partita, b.hud._dati, false)
	b.hud.ogni_obiettivi = 6
	b.hud._quadro = []
	for i: int in 8:
		b.ui.fotogramma(1.0 / 60.0)
	verifica(not atteso.is_empty(), "la partita finta ha un obiettivo")
	uguale(b.hud._quadro, atteso, "il quadro degli obiettivi è quello di sempre")
	b.smonta()


## Davide, 23/12: «prevedi anche una mia barra nella schermata che mi indichi come sto». In ogni formato: dentro lo schermo, fuori
## dal mezzo, dice quanto resta, lampeggia quando lo colpiscono (anche coi danni spenti) e sotto un quarto diventa rossa
func prova_la_mia_barra_della_salute() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = Banco.new(radice, formato)
		b.passi()
		var dim: Vector2 = b.hud.size / b.hud.k
		var r: Rect2 = Rect2(b.hud.vita.position / b.hud.k, b.hud.vita.size / b.hud.k)
		verifica(b.hud.vita.visible and Rect2(Vector2.ZERO, dim).grow(0.5).encloses(r), "%s: si vede, %s" % [formato, r])
		verifica(r.size.x >= 110.0 and r.size.y >= 14.0, "%s: abbastanza grande, %s" % [formato, r])
		verifica(not r.intersects(Rect2(dim.x / 3.0, dim.y * 0.28, dim.x / 3.0, dim.y * 0.57)), "%s: non sta in mezzo allo schermo, %s" % [formato, r])
		for e: Control in b.hud.elementi():
			if e != b.hud.vita and e != b.hud.radio and e != b.hud.spia and e != b.hud.guida:
				verifica(not r.intersects(Rect2(e.position / b.hud.k, e.size / b.hud.k)), "%s: non copre %s" % [formato, e.name])
		uguale(b.hud.vita.avviso, 0.0, "%s: nessun colpo, nessun lampo" % formato)
		var io: Aereo = b.partita.giocatore
		var guasti: Danni = Danni.new()
		guasti.intoccabile = true        # come nella fase di prova: i colpi arrivano ma non fanno niente, e la barra lo dice lo stesso
		io.danni = guasti
		b.passi()
		guasti.colpi_presi += 1
		b.passi()
		verifica(b.hud.vita.avviso > 0.0, "%s: colpito, la barra lampeggia" % formato)
		b.passi(60)
		uguale(b.hud.vita.avviso, 0.0, "%s: poi si spegne" % formato)
		b.smonta()
	var p: Banco = Banco.new(radice, "iphone-di-lato", Piena.new())
	p.passi()
	for caso: Array in [[0.9, TemaUI.amico()], [0.4, TemaUI.amico()], [0.1, TemaUI.amico()]]:    # blu come gli amici, mai verde
		p.partita.giocatore.salute = caso[0]
		p.passi()
		vicino(p.hud.vita.salute, caso[0], 0.001, "salute")
		uguale(p.hud.vita.colore(), caso[1], "il colore a %s" % str(caso[0]))
	p.smonta()


## sui grandi aerei c'è il tasto del posto (pilota, torrette, traguardo): mai sopra carta e quadranti, nemmeno ingranditi, e con la sua
## scritta intera in ogni lingua. Il 23/12 su iPhone di lato copriva il quadrante della quota, e «DESSOUS» e «ZIELGERÄT» non ci stavano
## come nel gioco sui grandi aerei: il tasto del posto acceso e quello del bersaglio scostato per fargli spazio
func _col_posto(b: Banco) -> void:
	b.hud._mostra(b.hud.pulsanti[&"posto"], true)
	b.hud.disponi()                   # il bersaglio si scosta da solo quando il posto è acceso


func prova_il_tasto_del_posto_non_copre_niente() -> void:
	for lato: String in ["destra", "sinistra"]:
		Impostazioni.scrivi("comandi/disposizione_tocco", lato)
		for formato: String in Banco.FORMATI:
			if Banco.FORMATI[formato][2] != 1:
				continue
			var b: Banco = Banco.new(radice, formato, Piena.new())
			var posto: Pezzo = b.hud.pulsanti[&"posto"]
			verifica(posto.corpo >= 11, "la scritta non scende sotto gli 11 punti (%d)" % posto.corpo)
			_accendi(b)
			_col_posto(b)
			for tipo: StringName in [&"b25", &"b26", &"b29", &"pb4y", &"g4m"]:      # quelli che hanno il tasto
				for d: String in _pulsanti_sull_aereo(b, tipo):
					verifica(not d.begins_with("posto"), "%s %s: %s" % [formato, lato, d])
			for lingua: String in ["en", "de", "ja", "it", "fr", "es", "pt"]:
				Traduzioni.imposta(lingua)
				for giro: String in ["", " ingranditi"]:
					_accendi(b)
					for nome: String in ["GUNS"] + b.hud.NOMI_POSTI.values():
						_col_posto(b)
						posto.metti_testo(nome)
						for d: String in _difetti(b, formato):
							if d.contains("Posto"):
								verifica(false, "%s %s %s%s «%s»: %s" % [formato, lingua, lato, giro, nome, d])
					b.hud.ingrandisci()
					b.passi(20)
			b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")
	Traduzioni.imposta("it")
