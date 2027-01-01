class_name Regia
extends Node3D
## La camera del gioco, una sola. Chi vuole un'inquadratura la chiede qui; nessun altro sposta la camera.
##   cambia_vista()  guarda_dietro(sì)  guarda(angoli)  scuoti(forza, pos)  proietta(filmato)  salta()
##   guarda_bersaglio(sì)  torna_al_volo()   la vista sul bersaglio e quella sul punto dove cade la bomba
## Regole di Davide che valgono qui: l'aereo si vede intero; in virata l'orizzonte resta dritto; in volo la camera è ferma e trema
## appena, e solo per scoppi e colpi presi; da dietro a tremare è il mondo, l'aereo non si sposta di un pixel.
## Uno stesso modello in ogni partita: l'orizzonte si inclina con la virata fino a 15 gradi, la camera trema appena
## mentre si spara e il campo si stringe su un nemico lì davanti, con gli stessi numeri ovunque. Se vale lo dicono le regole della
## partita (`regole.sensazioni`), mai il nome della modalità.

signal vista_cambiata(v: Vista)
signal filmato_finito

const VistaBomba := preload("res://regia/vista_bomba.gd")
const VistaBersaglio := preload("res://regia/vista_bersaglio.gd")

enum Vista { INSEGUI, CABINA, DORSO, ALA, MUSO, CODA, PASSAGGIO, INDIETRO, LIBERA }

const GIRO: Array[Vista] = [Vista.INSEGUI, Vista.CABINA, Vista.DORSO, Vista.ALA, Vista.MUSO, Vista.CODA, Vista.PASSAGGIO]
const FOV: Dictionary[Vista, float] = {
	Vista.INSEGUI: 80.0, Vista.CABINA: 62.0, Vista.DORSO: 66.0, Vista.ALA: 70.0, Vista.MUSO: 70.0, Vista.CODA: 62.0,
	Vista.PASSAGGIO: 60.0, Vista.INDIETRO: 62.0, Vista.LIBERA: 50.0,
}
## da dietro il campo lo sceglie chi gioca (Impostazioni «volo/grandangolo», Davide 24/12), fra questi due e mai stretto; col telefono
## in piedi ce n'è di più. `CAMPO_MISURA` è quello a cui si misura quanto è grande il proprio aereo: allargando, la camera gli si avvicina
## Davide, 25/12: «aumenta leggermente il grandangolo», in millimetri. Contati sull'altezza del quadro di una pellicola 24x36
## (12 / tan(campo / 2)): 80 gradi = 14,3 mm, erano 76 = 15,4; il cursore va da 15,4 a 12,9
const GRANDANGOLO_MIN: float = 76.0
const GRANDANGOLO_MAX: float = 86.0
const IN_PIEDI_IN_PIU: float = 6.0
const CAMPO_MISURA: float = 60.0
## La vista vicina, dove il duello nuovo è acceso (`vicina`): il campo di base è stretto, chi gioca lo può solo allargare («volo/vista»,
## gradi a schermo largo) fino al massimo, nel duello si stringe ancora. x = schermo largo, y = telefono in piedi
const VISTA_MIN: Vector2 = Vector2(56.0, 72.0)
const VISTA_MAX: Vector2 = Vector2(86.0, 92.0)
const VISTA_DUELLO: Vector2 = Vector2(44.0, 60.0)
## di quanto le camere attaccate all'aereo guardano in basso, rad
const GIU: Dictionary[Vista, float] = { Vista.CABINA: 0.09, Vista.DORSO: 0.07, Vista.ALA: 0.03, Vista.MUSO: 0.05, Vista.CODA: 0.07 }
const PUNTO: Dictionary[Vista, StringName] = { Vista.CABINA: &"occhi", Vista.DORSO: &"dorso", Vista.ALA: &"ala", Vista.MUSO: &"muso", Vista.CODA: &"coda" }
const VICINO_ATTACCATA: float = 0.05
## alla torretta e al traguardo di puntamento: col telefono in piedi il campo è più largo, se no di lato non si vede niente
const FOV_TORRETTA: float = 58.0
const FOV_TORRETTA_IN_PIEDI: float = 76.0
const FOV_TRAGUARDO: float = 46.0
const FOV_TRAGUARDO_IN_PIEDI: float = 62.0
const VICINO: float = 0.5
const SOPRA_SUOLO: float = 2.0
## scossa: frazione dell'altezza dello schermo al massimo (Davide: «deve essere leggera»), quanto dura, quanto è morbida
const SCOSSA_SCHERMO: float = 0.006
const SCOSSA_CALA: float = 1.2
const SCOSSA_ATTACCO: float = 8.0
## la contraerea (Davide, 23/12: «devo vibrare un po' lo schermo»; 24/12: «eccessiva, quasi da impedire di giocare: leggera, per far capire che
## sta succedendo»): un tremito secco a parte, piccolo e breve. La mira non si sposta: gira solo la camera, attorno all'aereo
const COLPO_SCHERMO: float = 0.004           ## frazione dell'altezza dello schermo a colpo pieno (390 punti di iPhone: 1,6)
const COLPO_OGNI: float = 1.2                 ## s: Davide, 25/12, «ancora troppa vibrazione»: una scossetta ogni tanto, mai un tremito continuo
const COLPO_DURA: float = 0.3                ## secondi
## decollo e atterraggio: la camera scende, restando dritta dietro, così si vedono le ruote che toccano, il fumo e la coda. In volo, e
## appena si spara, torna quella di sempre
const TERRA_SU: float = 0.55                  ## quanta parte dell'altezza di sempre
const TERRA_ENTRA: float = 1.1                ## 1/s
const TERRA_BASSO: float = 35.0               ## m sul suolo o sul mare: sotto, col carrello fuori, si sta atterrando
const TERRA_PIANO: float = 72.0               ## m/s
## le figure acrobatiche: nel tonneau l'orizzonte resta fermo e gira l'aereo; negli altri rovesciamenti la camera arriva un poco dopo.
## Numeri di Acrobazie, scritti qui perché la regia non nomina il nucleo della battaglia (prova_attesa)
const FIGURA_BOTTE: int = 4
const FIGURA_SEGUE: float = 3.5               ## 1/s, durante la figura
const FIGURA_TORNA: float = 6.0               ## 1/s, dopo
## la velocità si vede: gradi di campo in più a tutto TURBO e in meno col FRENO, e metri in più o in meno mentre accelera o frena
const CAMPO_VELOCE: float = 5.0
const CAMPO_LENTO: float = -1.5
const CAMPO_FIGURA: float = 3.0
const CAMPO_ARRIVA: float = 2.0               ## 1/s
const SPINTA_M: float = 0.09                  ## m di distanza per m/s²
const SPINTA_MAX: float = 1.6                 ## m

const RIPOSO_RIPRESE: float = 40.0           ## secondi fra una ripresa di abbattimento e l'altra: di più stanca
const LONTANO_RIPRESE: float = 1500.0

var vista: Vista = Vista.INSEGUI
var soggetto: VistaMezzo
var viste: Dictionary[int, VistaMezzo] = {}  ## tutti i mezzi in scena: è lo stesso dizionario di ScenaVolo
var filmato: Filmato                         ## in corso, o null
## dove guarda il pilota o la camera libera: x = a destra, y = in alto, rad. Lo scrivono i comandi
var sguardo: Vector2 = Vector2.ZERO
var libera_distanza: float = 25.0
var bomba: VistaBomba = VistaBomba.new()                  ## la camera sul punto in cui cade la bomba
var bersaglio: VistaBersaglio = VistaBersaglio.new()      ## la camera sul nemico, finché si tiene il tasto
var _era_presso: bool = false

var _indietro: bool = false
var _mira_posto: Vector3 = Vector3.ZERO      ## lo sguardo alla torretta o al traguardo, liscio
var _posto_vestito: int = 0                   ## il posto attorno a cui l'aereo è vestito da dentro (0 = nessuno)
var _centro_posto: Vector3                    ## l'occhio di quel posto quando ci si è seduti, assi dell'aereo
var _su: Vector3 = Vector3.UP                ## il «sopra» del volo, liscio
var _voluta: Vector3                         ## dove dovrebbe stare la camera da dietro
var _pos: Vector3
var _pronta: bool = false
var _k: float = 1.0
var _terra: float = 0.0                       ## 0..1, quanto si è nell'inquadratura di decollo e atterraggio
var _piega: float = 0.0                       ## rad, inclinazione della camera nel duello
var _raffica: float = 0.0                     ## 0..1, quanto si sta sparando: per il tremolio del duello
var _stretto: float = 0.0                     ## 0..1, quanto il campo è quello del duello
var _tiene: float = 0.0                       ## s per cui lo resta ancora
var _allontana: PackedFloat32Array           ## _k a ogni velocità, per lo schermo e il soggetto di _k_per
var _k_per: Vector3 = Vector3.ZERO
var _figura: int = 0                          ## la figura acrobatica in corso
var _raddrizza: bool = false                  ## la camera sta ancora tornando dritta dopo una figura
var _campo_in_piu: float = 0.0                ## gradi, per la velocità e le figure
var _spinta: float = 0.0                      ## m, per l'accelerazione
var _vel_prima: float = -1.0
var _passaggio: Vector3 = Vector3.INF
var _scossa: float = 0.0
var _scossa_mira: float = 0.0
var _colpo: float = 0.0                      ## quanto resta del tremito secco, 0..1
var _ultimo_colpo: float = -INF
var _tempo: float = 0.0
var _ultima_ripresa: float = -INF
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()   ## solo per l'occhio: non tocca la simulazione

@onready var camera: Camera3D = $Camera


func _ready() -> void:
	_caso.seed = 1942
	Mondo.origine_spostata.connect(_origine_spostata)


func _origine_spostata(salto: Vector3) -> void:
	_pos -= salto
	_voluta -= salto
	_passaggio -= salto


func inquadra(v: VistaMezzo) -> void:
	_soggettiva(false)
	bomba.chiudi()
	if not is_instance_valid(soggetto) or v.mezzo != soggetto.mezzo:
		bersaglio.azzera()
	soggetto = v
	if vista == Vista.CABINA and not ha_cabina(v):
		vista = Vista.INSEGUI
		vista_cambiata.emit(vista)
	_su = v.mezzo.sopra()
	_pronta = false
	_passaggio = Vector3.INF


func metti_vista(v: Vista) -> void:
	if v == vista or (v == Vista.CABINA and soggetto != null and not ha_cabina(soggetto)):
		return
	vista = v
	_pronta = false
	_passaggio = Vector3.INF
	sguardo = Vector2.ZERO
	vista_cambiata.emit(v)


func cambia_vista() -> void:
	var i: int = (GIRO.find(vista) + 1) % GIRO.size()
	if GIRO[i] == Vista.CABINA and soggetto != null and not ha_cabina(soggetto):
		i = (i + 1) % GIRO.size()
	metti_vista(GIRO[i])


## la visuale dal posto di guida esiste solo se il modello ha un abitacolo vero (nella scheda c'è «occhi»): con il tettuccio dipinto su
## un modello pieno, da dentro si vedrebbe attraverso l'aereo
static func ha_cabina(v: VistaMezzo) -> bool:
	return v.scheda == null or v.scheda.categoria != &"aereo" or v.scheda.punti.has(&"occhi")


## dagli occhi del pilota la sua testa non si vede: se no nuca e colletto passano davanti alla camera
func _soggettiva(si: bool, attorno: Vector3 = Vector3.INF) -> void:
	if is_instance_valid(soggetto) and soggetto is VistaAereo:
		(soggetto as VistaAereo).abitacolo(si, attorno)
		var p: PilotaInCabina = (soggetto as VistaAereo).pilota()
		if p != null:
			p.in_soggettiva = si


## finché si tiene premuto si guarda la propria coda
func guarda_dietro(si: bool) -> void:
	_indietro = si


## finché è vero si guarda il nemico agganciato (o il più vicino)
func guarda_bersaglio(si: bool) -> void:
	if Sessione.partita == null or filmato != null:
		return
	if si and _al_posto() != null:
		return                      # dalla torretta si guarda già dove si spara
	bersaglio.premi(si, Sessione.partita)
	if bersaglio.aperta:
		bomba.chiudi()


## via dalle viste della bomba e del bersaglio: si torna a quella di sempre
func torna_al_volo() -> void:
	if bomba.attiva:
		bomba.chiudi()
		_pronta = false
	bersaglio.chiudi()


## uno scoppio, un colpo preso. forza 0..1 a bruciapelo; pos in coordinate vere (INF = addosso), raggio = dove non si sente più
func scuoti(forza: float, pos: Vector3 = Vector3.INF, raggio: float = 400.0) -> void:
	var vicino: float = 1.0
	if pos != Vector3.INF:
		vicino = clampf(1.0 - Mondo.in_scena(pos).distance_to(camera.global_position) / raggio, 0.0, 1.0)
	_scossa_mira = minf(1.0, _scossa_mira + forza * vicino * vicino)


## un colpo di contraerea: forza 0..1. Con decine di canne puntate le chiamate arrivano a ogni fotogramma: passa una scossa ogni COLPO_OGNI
func colpo_secco(forza: float) -> void:
	if forza <= 0.0 or _tempo - _ultimo_colpo < COLPO_OGNI:
		return
	_ultimo_colpo = _tempo
	_colpo = clampf(forza, 0.0, 1.0)


## ciò che succede nella partita, come a tutti gli altri. Qui conta solo chi viene abbattuto dal giocatore
func evento(e: Evento) -> void:
	_bombe(e)
	# le ruote che toccano il proprio aereo: un colpo, più forte se si è venuti giù di brutto
	if e.tipo == Evento.Tipo.TOCCO and soggetto != null and soggetto.mezzo != null and e.chi == soggetto.mezzo.id and e.nome != &"mancato":
		colpo_secco(clampf(0.35 + e.forza * 0.2, 0.35, 1.0))
	if e.tipo != Evento.Tipo.ABBATTUTO or soggetto == null or e.da != soggetto.mezzo.id or not viste.has(e.chi):
		return
	if bomba.attiva or bersaglio.aperta:
		return                      # chi sta guardando altrove non viene portato da un'altra parte
	if filmato != null or _tempo - _ultima_ripresa < RIPOSO_RIPRESE or not Impostazioni.leggi("gioco/riprese"):
		return
	var preda: Vector3 = viste[e.chi].global_position
	if preda.distance_to(soggetto.global_position) > LONTANO_RIPRESE:
		return
	_ultima_ripresa = _tempo
	# dal lato opposto a chi spara: si vede il colpito davanti e il giocatore che arriva
	var lato: float = -signf((soggetto.global_position - preda).dot(viste[e.chi].global_basis.x))
	proietta(Filmato.abbattimento(e.chi, lato if lato != 0.0 else 1.0))


## le bombe di chi gioca: allo sgancio la camera va sul punto in cui cadranno
func _bombe(e: Evento) -> void:
	var p: Partita = Sessione.partita
	if p == null or p.giocatore == null or soggetto == null or soggetto.mezzo != p.giocatore or Sessione.in_ripresa():
		return
	if e.tipo == Evento.Tipo.SGANCIO and e.chi == p.giocatore.id and e.nome == &"bomba" and filmato == null:
		bersaglio.chiudi()
		bomba.sganciata(p, p.giocatore)
	elif e.tipo == Evento.Tipo.SCOPPIO_BOMBA and e.da == p.giocatore.id:
		bomba.scoppio(e.pos)


func proietta(f: Filmato) -> void:
	if filmato != null:
		filmato.finisci()
	filmato = f
	f.inizia(self)


## il giocatore tocca lo schermo: si torna subito al gioco
func salta() -> void:
	torna_al_volo()
	if filmato != null:
		_chiudi_filmato()


func _chiudi_filmato(arrivato: bool = false) -> void:
	filmato.finisci()
	filmato = null
	_pronta = _pronta and arrivato
	filmato_finito.emit()


## dopo che i mezzi sono stati disegnati, prima di mare e cielo. Tutto in coordinate di scena
func aggiorna(delta: float) -> void:
	_tempo += delta
	if filmato != null:
		_soggettiva(false)
		_raffica = 0.0
		if filmato.aggiorna(delta, camera):
			_trema(delta, Vector3.INF)
			return
		_chiudi_filmato(filmato.arriva_al_gioco())
	if soggetto == null or not is_instance_valid(soggetto):
		return
	_trema(delta, camera_di_gioco(delta))


## mette la camera dove la vuole la vista scelta. Restituisce il punto attorno a cui può tremare (INF = trema tutta)
func camera_di_gioco(delta: float) -> Vector3:
	return _sopra_le_viste(delta, _camera_scelta(delta))


func _camera_scelta(delta: float) -> Vector3:
	var t: Transform3D = soggetto.global_transform.orthonormalized()
	_su = _sopra_del_volo(t, delta)
	var posti: Object = _al_posto()
	if posti != null:
		_piega = 0.0
		_raffica = 0.0
		_alla_postazione(t, posti, delta)
		return Vector3.INF
	_mira_posto = Vector3.ZERO
	if _posto_vestito != 0 and is_instance_valid(soggetto) and soggetto is VistaAereo:
		(soggetto as VistaAereo).arma_in_mano("")
	_posto_vestito = 0
	var v: Vista = Vista.INDIETRO if _indietro else vista
	_soggettiva(v == Vista.CABINA)
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	if v == Vista.INSEGUI and vicina(Sessione.partita):
		camera.fov = campo_vicino(schermo, Impostazioni.leggi("volo/vista"))
	else:
		camera.fov = campo_di(v, schermo, Impostazioni.leggi("volo/grandangolo"))
	camera.near = VICINO_ATTACCATA if PUNTO.has(v) else VICINO
	if v == Vista.INSEGUI:
		camera.fov = minf(_campo_nel_duello(camera.fov, delta) + _sente_la_velocita(delta), VISTA_MAX.y)
	if v != Vista.INSEGUI:
		_piega = 0.0
		_raffica = 0.0
	var centro: Vector3 = Vector3.INF
	match v:
		Vista.INSEGUI:
			_da_dietro(t, delta)
			centro = t.origin
		Vista.INDIETRO:
			_guarda_coda(t)
			centro = t.origin
		Vista.PASSAGGIO:
			_dal_punto(t, delta)
		Vista.LIBERA:
			_libera(t)
		_:
			_attaccata(t, v)
	return centro


## la vista sulla bomba e quella sul bersaglio stanno sopra quella scelta: entrano girando attorno all'aereo
func _sopra_le_viste(delta: float, centro: Vector3) -> Vector3:
	var p: Partita = Sessione.partita
	if p == null or p.giocatore == null or soggetto.mezzo != p.giocatore or vista == Vista.LIBERA:
		return centro
	bersaglio.avanza(p, delta)
	var in_piedi: bool = get_viewport().get_visible_rect().size.aspect() < 1.0
	var apertura: float = soggetto.misure().x
	var aereo: Vector3 = soggetto.global_position
	if bomba.attiva and not bomba.avanza(p, delta):
		bomba.chiudi()
		_pronta = false
		if _era_presso:
			return _camera_scelta(0.0)          # si torna dal punto con uno stacco, non volando per due chilometri
	if bomba.attiva:
		var b: Array = bomba.inquadratura(aereo, apertura, in_piedi, delta)
		_soggettiva(false)
		camera.near = VICINO
		var presso: bool = bomba.vicina
		_era_presso = presso
		_metti_vista_sopra(b[0], b[1], aereo, 1.0 if presso else 1.0 - exp(-9.0 * bomba.da_quanto()))
		return Vector3.INF if presso else aereo
	_era_presso = false
	if bersaglio.quanto > 0.0 and viste.has(bersaglio.chi):
		var v: Array = bersaglio.inquadratura(aereo, apertura, viste[bersaglio.chi].global_position)
		_soggettiva(false)
		camera.near = VICINO
		_metti_vista_sopra(v[0], v[1], aereo, smoothstep(0.0, 1.0, bersaglio.quanto))
		return aereo
	return centro


## Finché un aereo nemico è lì davanti, il campo si stringe e il nemico si vede più grande; il proprio aereo resta grande uguale,
## perché la camera arretra. Quando entra ed esce sta in dati/volo/duello.json, parte «lente»; quanto stringe, nella vista vicina,
## in `VISTA_DUELLO`.
func _campo_nel_duello(campo: float, delta: float) -> float:
	var p: Partita = Sessione.partita
	if not sensazioni(p) or p.giocatore == null or not p.get(&"duello") is Dictionary:
		_stretto = 0.0
		_tiene = 0.0
		return campo
	var n: Dictionary = (p.get(&"duello") as Dictionary)["lente"]
	var vede: bool = p.giocatore.vivo and soggetto.mezzo == p.giocatore and not Sessione.in_ripresa()
	if vede and nemico_davanti(p.giocatore, p.aerei, _stretto > 0.0, n):
		_tiene = float(n["tiene_s"])
	else:
		_tiene = maxf(0.0, _tiene - delta)
	_stretto = move_toward(_stretto, 1.0 if _tiene > 0.0 else 0.0, delta * (1.6 if _tiene > 0.0 else 0.8))
	var i: int = 1 if get_viewport().get_visible_rect().size.aspect() < 1.0 else 0
	var fino: float = VISTA_DUELLO[i] if vicina(p) else float(n["campo_in_piedi" if i == 1 else "campo"])
	return lerpf(campo, minf(campo, fino), smoothstep(0.0, 1.0, _stretto))


## c'è un aereo nemico in volo lì davanti? `dentro`: il duello è già cominciato, si lascia andare più tardi
static func nemico_davanti(io: Aereo, aerei: Array[Aereo], dentro: bool, n: Dictionary) -> bool:
	var fino: float = n["esce_m" if dentro else "entra_m"]
	var stretto: float = n["esce_cos" if dentro else "entra_cos"]
	for a: Aereo in aerei:
		var r: Vector3 = a.pos - io.pos
		if a.vivo and not a.a_terra and a.squadra != io.squadra and r.length() < fino and r.dot(io.avanti()) > stretto * r.length():
			return true
	return false


## dalla camera di adesso (k = 0) a quella voluta (k = 1), girando attorno all'aereo dalla parte più corta
func _metti_vista_sopra(voluta: Transform3D, campo: float, aereo: Vector3, k: float) -> void:
	if k < 1.0:
		var qui: Transform3D = camera.global_transform.orthonormalized()
		var a: Vector3 = qui.basis.get_euler()
		var b: Vector3 = voluta.basis.get_euler()
		var giro: Basis = Basis.from_euler(Vector3(lerp_angle(a.x, b.x, k), lerp_angle(a.y, b.y, k), lerp_angle(a.z, b.z, k)))
		var da: Vector3 = qui.basis.inverse() * (qui.origin - aereo)
		var fino: Vector3 = voluta.basis.inverse() * (voluta.origin - aereo)
		voluta = Transform3D(giro, aereo + giro * da.lerp(fino, k))
		campo = lerpf(camera.fov, campo, k)
	var o: Vector3 = voluta.origin
	o.y = maxf(o.y, _suolo(o) + SOPRA_SUOLO)
	camera.global_transform = Transform3D(voluta.basis, o)
	camera.fov = campo


func _sopra_del_volo(t: Transform3D, delta: float) -> Vector3:
	var a: Quaternion = soggetto.assetto_volo()
	if a.length_squared() > 0.5:
		return _sopra_nella_figura(-t.basis.z, a * Vector3.UP, delta)
	return Inquadratura.sopra_del_volo(_su, -t.basis.z, t.basis.y, delta)


## nelle figure il «sopra» della camera si porta avanti lungo la rotta invece di rotolare con l'aereo, poi torna il suo
func _sopra_nella_figura(avanti: Vector3, vero: Vector3, delta: float) -> Vector3:
	var io: Aereo = _il_suo_in_volo()
	var n: Variant = io.modello.get(&"manovra") if io != null and acrobazie(Sessione.partita) and io.modello != null else 0
	_figura = int(n) if n != null and int(n) >= FIGURA_BOTTE else 0
	if _figura == 0 and not _raddrizza or vista != Vista.INSEGUI or delta <= 0.0:
		_raddrizza = false
		return vero
	var su: Vector3 = _su - avanti * _su.dot(avanti)
	if su.length_squared() < 1e-4:
		return vero
	su = su.normalized()
	var manca: float = su.signed_angle_to(vero, avanti)
	_raddrizza = _figura != 0 or absf(manca) > 0.02
	if _figura == FIGURA_BOTTE or not _raddrizza:
		return su if _raddrizza else vero
	return su.rotated(avanti, manca * (1.0 - exp(-(FIGURA_SEGUE if _figura != 0 else FIGURA_TORNA) * delta))).normalized()


static func acrobazie(p: Partita) -> bool:
	var r: Variant = p.get(&"regole") if p != null else null
	return r is Dictionary and bool((r as Dictionary).get("acrobazie", false))


## gradi di campo in più o in meno: il TURBO allarga, il FRENO stringe di un filo, una figura allarga. E quanto l'aereo scappa avanti
func _sente_la_velocita(delta: float) -> float:
	var io: Aereo = _il_suo_in_volo()
	if io == null or not acrobazie(Sessione.partita) or io.a_terra:
		_campo_in_piu = 0.0
		_spinta = 0.0
		_vel_prima = -1.0
		return 0.0
	var v: float = io.tas
	if _vel_prima >= 0.0 and delta > 0.0:
		_spinta += (clampf((v - _vel_prima) / delta * SPINTA_M, -SPINTA_MAX, SPINTA_MAX) - _spinta) * (1.0 - exp(-3.0 * delta))
	_vel_prima = v
	var c: float = Inquadratura.CROCIERA
	var vuole: float = clampf((v - c) / 40.0, 0.0, 1.0) * CAMPO_VELOCE + clampf((c - v) / 30.0, 0.0, 1.0) * CAMPO_LENTO
	vuole += CAMPO_FIGURA if _figura != 0 else 0.0
	_campo_in_piu += (vuole - _campo_in_piu) * (1.0 - exp(-CAMPO_ARRIVA * delta))
	return _campo_in_piu


## il campo di una vista su uno schermo di questa forma; `scelto` è il grandangolo di chi gioca e vale solo da dietro
static func campo_di(v: Vista, schermo: Vector2, scelto: float = FOV[Vista.INSEGUI]) -> float:
	if v != Vista.INSEGUI:
		return FOV[v]
	return clampf(scelto, GRANDANGOLO_MIN, GRANDANGOLO_MAX) + (IN_PIEDI_IN_PIU if schermo.x < schermo.y else 0.0)


## la vista vicina vale dove il duello nuovo è acceso (regole.json, «duello_vivo»); altrove la camera resta quella di `campo_di`
static func vicina(p: Partita) -> bool:
	var r: Variant = p.get(&"regole") if p != null else null
	return r is Dictionary and bool((r as Dictionary).get("duello_vivo", false))


## il campo della vista vicina: `scelto` è quello di chi gioca a schermo largo; in piedi va in proporzione fra i suoi due estremi
static func campo_vicino(schermo: Vector2, scelto: float) -> float:
	var i: int = 1 if schermo.x < schermo.y else 0
	return lerpf(VISTA_MIN[i], VISTA_MAX[i], clampf(inverse_lerp(VISTA_MIN.x, VISTA_MAX.x, scelto), 0.0, 1.0))


## da dietro, con un attimo di ritardo
func _da_dietro(t: Transform3D, delta: float) -> void:
	var avanti: Vector3 = -t.basis.z
	var vel: float = soggetto.mezzo.vel.length()
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	var per: Vector3 = Vector3(schermo.x, schermo.y, soggetto.get_instance_id())
	if per != _k_per:
		_allontana = Inquadratura.per_velocita(soggetto.misure(), CAMPO_MISURA, schermo / TemaUI.punto(get_viewport()), soggetto.centro())
		_k_per = per
	_k = Inquadratura.quanto_a(_allontana, vel)
	var lontana: float = Inquadratura.distanza(vel) * _k + _spinta
	var su: float = Inquadratura.SOPRA * _k
	var io_giu: Aereo = soggetto.mezzo as Aereo
	var vuole: float = 1.0 if io_giu != null and al_suolo(io_giu, io_giu.pos.y - _suolo_vero(io_giu.pos)) else 0.0
	_terra = vuole if not _pronta else move_toward(_terra, vuole, delta * TERRA_ENTRA)      # chi comincia sul ponte è già così
	var basso: float = smoothstep(0.0, 1.0, _terra)
	su *= lerpf(1.0, TERRA_SU, basso)
	var ritardo: float = vel / Inquadratura.SEGUE
	var voluta: Vector3 = t.origin - avanti * (lontana - ritardo) + _su * su
	# la prima volta, e dopo un salto, si parte già dove si starebbe in volo dritto
	if not _pronta or voluta.distance_squared_to(_voluta) > 3600.0:
		_pos = voluta - avanti * ritardo
		_pronta = true
	else:
		_pos = Inquadratura.insegui(_pos, _voluta, voluta, Inquadratura.SEGUE, delta)
	_voluta = voluta
	_pos.y = maxf(_pos.y, _suolo(_pos) + SOPRA_SUOLO)
	# più largo il campo, un po' più vicina la camera: stessa molla e stesso angolo, il proprio aereo resta grande quasi come prima.
	# Nella vista vicina arretra di quanto il campo è stretto e non sale di più: aereo e colpi restano al loro posto sullo schermo
	var scala: Vector2 = Vector2.ONE * Inquadratura.arretra(CAMPO_MISURA, camera.fov)      # x: volte la distanza, y: volte l'altezza
	if vicina(Sessione.partita):
		scala = Inquadratura.stretta(CAMPO_MISURA, campo_di(Vista.INSEGUI, schermo), camera.fov)
	var scarto: Vector3 = _pos - t.origin
	var posto: Vector3 = t.origin + scarto * scala.x + _su * (scarto.dot(_su) * (scala.y - scala.x))
	posto.y = maxf(posto.y, _suolo(posto) + SOPRA_SUOLO)
	lontana *= scala.x
	su *= scala.y
	var giu: float = Inquadratura.giu(lontana, su, tan(deg_to_rad(camera.fov) * 0.5))
	var mira: Vector3 = t.origin + avanti * Inquadratura.MIRA - _su * (tan(giu) * (lontana + Inquadratura.MIRA) - su)
	# da sé la camera non si gira mai: solo il dito libero (o V e le frecce), che la porta attorno all'aereo, poi torna dietro
	if sguardo != Vector2.ZERO:
		var giro: Basis = Basis(_su, -sguardo.x) * Basis(avanti.cross(_su).normalized(), sguardo.y)
		posto = t.origin + giro * (posto - t.origin)
		mira = t.origin + giro * (mira - t.origin)
		posto.y = maxf(posto.y, _suolo(posto) + SOPRA_SUOLO)
	_metti(posto, mira, _su)
	_piega_e_trema(t, delta)


## il proprio aereo è sulle ruote, o ci sta arrivando o le ha appena lasciate (`alto`: m sul suolo o sul mare). Chi spara guarda la mira
static func al_suolo(a: Aereo, alto: float) -> bool:
	if not a.vivo or a.comandi.fuoco:
		return false
	if a.a_terra:          # non per nome di classe: `Rullaggio` si porterebbe dietro la battaglia prima della barra d'attesa
		return true
	return a.comandi.carrello and a.carrello > 0.5 and a.vel.length() < TERRA_PIANO and alto < TERRA_BASSO


## in virata la camera gira di poco attorno alla linea di volo, che passa per l'aereo: l'aereo e il mirino restano al loro posto
## sullo schermo, a inclinarsi è il mondo. Mentre si spara trema appena
func _piega_e_trema(t: Transform3D, delta: float) -> void:
	var io: Aereo = _il_suo_in_volo()
	var vuole: float = Inquadratura.piega(t.basis.x.y) if io != null else 0.0
	_piega += (vuole - _piega) * (1.0 - exp(-Inquadratura.PIEGA_SEGUE * delta))
	_raffica = move_toward(_raffica, 1.0 if io != null and io.comandi.fuoco else 0.0, delta / 0.1)
	if absf(_piega) < 1e-4:
		return
	var giro: Basis = Basis((-t.basis.z).normalized(), _piega)
	camera.global_position = t.origin + giro * (camera.global_position - t.origin)
	camera.global_basis = (giro * camera.global_basis).orthonormalized()


## le regole della partita dicono se ciò che si sente in volo è acceso: lo stesso per tutte, senza guardare che partita è
static func sensazioni(p: Partita) -> bool:
	var r: Variant = p.get(&"regole") if p != null else null
	return r is Dictionary and bool((r as Dictionary).get("sensazioni", false))


## l'aereo di chi gioca, vivo, inquadrato e non in un replay, in una partita con le sensazioni accese; se no null
func _il_suo_in_volo() -> Aereo:
	var p: Partita = Sessione.partita
	if not sensazioni(p) or p.giocatore == null or soggetto.mezzo != p.giocatore or Sessione.in_ripresa() or not p.giocatore.vivo:
		return null
	return p.giocatore


## quanto stringere: si va verso il campo stretto finché si spara a un nemico in coda, e un secondo oltre
## davanti e sopra il muso, lo sguardo oltre la coda
func _guarda_coda(t: Transform3D) -> void:
	var avanti: Vector3 = -t.basis.z
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	var largo: float = tan(deg_to_rad(camera.fov) * 0.5) * schermo.x / maxf(1.0, schermo.y)
	var k: float = clampf(0.75 / largo, 1.0, 1.8) * maxf(1.0, soggetto.misure().z / 10.0)
	var p: Vector3 = t.origin + avanti * 9.0 * k + _su * 2.6 * k
	p.y = maxf(p.y, _suolo(p) + SOPRA_SUOLO)
	_metti(p, t.origin - avanti * 60.0 + _su, _su)


## chi gioca è a una torretta o al traguardo del suo aereo: le sue postazioni, se no null.
## Senza nomi di classe della battaglia: la regia si legge all'apertura, la battaglia no (prova_attesa)
func _al_posto() -> Object:
	var p: Partita = Sessione.partita
	var posti: Object = p.get(&"postazioni") if p != null else null
	if posti == null or int(posti.get(&"attivo")) == 0 or soggetto.mezzo != p.giocatore:
		return null
	return posti


## dalla torretta si guarda dove puntano le canne; dal traguardo, dove cadrebbe la bomba, con la prua in cima allo schermo
func _alla_postazione(t: Transform3D, posti: Object, delta: float) -> void:
	var posto: Object = posti.call(&"posto")
	_pronta = false
	var io: Aereo = soggetto.mezzo as Aereo
	var torretta: int = posto.get(&"torretta")
	var occhio: Vector3 = t * (posto.get(&"occhi") as Vector3)
	var in_piedi: bool = get_viewport().get_visible_rect().size.aspect() < 1.0
	var dove: Vector3
	var su: Vector3 = Vector3.UP
	if torretta >= 0:
		dove = posti.call(&"direzione", io)
		camera.fov = FOV_TORRETTA_IN_PIEDI if in_piedi else FOV_TORRETTA
	else:
		var quota: float = maxf(20.0, io.pos.y - _suolo_vero(io.pos))
		dove = posti.call(&"verso_bersaglio", io, quota)
		su = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		camera.fov = FOV_TRAGUARDO_IN_PIEDI if in_piedi else FOV_TRAGUARDO
	camera.near = VICINO_ATTACCATA
	# un filo di morbidezza: la simulazione va a sessanta passi, lo schermo può andare più svelto
	_mira_posto = dove if _mira_posto == Vector3.ZERO else _mira_posto.slerp(dove, 1.0 - exp(-25.0 * delta)).normalized()
	if torretta >= 0 and soggetto is VistaAereo and io.danni != null:    # dietro le canne vere, che si vedono girare
		var armi: Object = io.danni.get(&"armamento")
		var canne: Object = (armi.get(&"torrette") as Array)[torretta]
		var dietro: Vector3 = (soggetto as VistaAereo).occhio_alle_canne(canne.get(&"nome"), _mira_posto)
		if dietro.is_finite():
			occhio = dietro
	_metti(occhio, occhio + _mira_posto * 100.0, su)
	# la cabina si veste attorno a chi spara: l'occhio di quando ci si è seduti, poi resta lì (rifarlo a ogni mira costerebbe)
	if _posto_vestito != int(posti.get(&"attivo")):
		_posto_vestito = int(posti.get(&"attivo"))
		_centro_posto = t.affine_inverse() * occhio
		if soggetto is VistaAereo and io.danni != null:
			var nome: String = String((io.danni.get(&"armamento").get(&"torrette") as Array)[torretta].get(&"nome")) if torretta >= 0 else ""
			(soggetto as VistaAereo).arma_in_mano(nome, occhio)
	_soggettiva(true, _centro_posto)


func _suolo_vero(p: Vector3) -> float:
	if Sessione.partita == null:
		return 0.0
	return maxf(0.0, Sessione.partita.mondo.quota_suolo(p.x, p.z))


## sull'aereo: cabina, dorso, ala, muso, coda
func _attaccata(t: Transform3D, v: Vista) -> void:
	var b: Basis = t.basis * Basis(Vector3.UP, -sguardo.x) * Basis(Vector3.RIGHT, sguardo.y - GIU[v])
	camera.global_transform = Transform3D(b, t * (occhio_cabina(soggetto) if v == Vista.CABINA else soggetto.punto(PUNTO[v])))


## dove si mette l'occhio in cabina: gli occhi del pilota, alzati o scostati di pochi centimetri dove cruscotto o collimatore
## coprono il centro, cioè dove vanno i colpi (cabine.json, misurato da prove/modelli/prova_bocche.gd)
static func occhio_cabina(v: VistaMezzo) -> Vector3:
	var s: Array = _cabine.get(String(v.scheda.id), [0.0, 0.0]) if v.scheda != null else [0.0, 0.0]
	return v.punto(&"occhi") + Vector3(float(s[0]), float(s[1]), 0.0)


static var _cabine: Dictionary = DatiAerei.leggi_json("res://regia/cabine.json")


## ferma nel mondo: aspetta l'aereo, lo segue con lo sguardo, poi si sposta più avanti
func _dal_punto(t: Transform3D, delta: float) -> void:
	var avanti: Vector3 = -t.basis.z
	var nuovo: bool = not _passaggio.is_finite()
	if nuovo or (t.origin - _passaggio).dot(avanti) > 120.0 or t.origin.distance_squared_to(_passaggio) > 422500.0:
		_passaggio = punto_di_passaggio(t.origin, avanti, soggetto.mezzo.vel.length())
		nuovo = true
	# lontano il campo si stringe, vicino si allarga: l'aereo resta grande più o meno uguale
	var d: float = maxf(1.0, t.origin.distance_to(_passaggio))
	var stretto: float = 1.3 if get_viewport().get_visible_rect().size.aspect() < 1.0 else 1.0
	var voluto: float = clampf(rad_to_deg(2.0 * atan(14.0 / d)), 18.0, 60.0) * stretto
	_k = voluto if nuovo else lerpf(_k, voluto, 1.0 - exp(-4.0 * delta))
	_k_per = Vector3.ZERO
	camera.fov = _k
	_metti(_passaggio, t.origin, Vector3.UP)


## un punto qualche secondo davanti, di lato e un po' sotto, mai dentro il suolo
func punto_di_passaggio(p: Vector3, avanti: Vector3, vel: float) -> Vector3:
	var piatto: Vector3 = Vector3(avanti.x, 0.0, avanti.z)
	piatto = piatto.normalized() if piatto.length_squared() > 1e-4 else Vector3.FORWARD
	var davanti: float = maxf(220.0, vel * 3.4)
	var lato: float = (1.0 if _caso.randf() < 0.5 else -1.0) * _caso.randf_range(18.0, 32.0)
	var q: Vector3 = p + piatto * davanti + piatto.cross(Vector3.UP) * lato
	q.y = p.y + avanti.y * davanti + (_caso.randf_range(4.0, 8.0) if _caso.randf() < 0.3 else _caso.randf_range(-12.0, -5.0))
	q.y = maxf(q.y, _suolo(q) + 3.0)
	return q


## gira attorno all'aereo: modo foto e replay
func _libera(t: Transform3D) -> void:
	var giro: Basis = Basis(Vector3.UP, -sguardo.x) * Basis(Vector3.RIGHT, clampf(sguardo.y, -1.5, 1.5))
	var p: Vector3 = t.origin + giro * Vector3(0.0, 0.0, libera_distanza)
	p.y = maxf(p.y, _suolo(p) + SOPRA_SUOLO)
	_metti(p, t.origin, Vector3.UP)


func _metti(p: Vector3, mira: Vector3, su: Vector3) -> void:
	var verso: Vector3 = mira - p
	if verso.length_squared() < 1e-6 or absf(verso.normalized().dot(su.normalized())) > 0.9995:
		camera.global_position = p
		return
	camera.global_transform = Transform3D(Basis.looking_at(verso, su), p)


func _suolo(p: Vector3) -> float:
	if Sessione.partita == null:
		return 0.0
	var q: Vector3 = Mondo.in_simulazione(p)
	return maxf(0.0, Sessione.partita.mondo.quota_suolo(q.x, q.z))


## la scossa della contraerea è una frazione del lato corto dello schermo: in piedi il telefono è alto 844 punti e tremava il doppio che coricato
static func lato_corto(schermo: Vector2) -> float:
	return minf(1.0, schermo.x / maxf(schermo.y, 1.0))


## onde lente che si smorzano. Con un centro (l'aereo) la camera gli gira attorno: lui resta fermo sullo schermo
func _trema(delta: float, centro: Vector3) -> void:
	_scossa_mira = maxf(0.0, _scossa_mira - delta * SCOSSA_CALA)
	_scossa += (_scossa_mira - _scossa) * (1.0 - exp(-SCOSSA_ATTACCO * delta))
	var secco: float = _colpo * _colpo                   # lo spegnimento è svelto all'inizio e morbido in coda
	_colpo = maxf(0.0, _colpo - delta / COLPO_DURA)
	var quanto: float = float(Impostazioni.leggi("accesso/scossa_camera"))
	if (_scossa < 1e-3 and secco <= 0.0 and _raffica <= 0.0) or quanto <= 0.0:
		return
	var apertura: float = 2.0 * tan(deg_to_rad(camera.fov) * 0.5)
	var s: float = quanto * SCOSSA_SCHERMO * _scossa * sqrt(_scossa) * apertura
	var f: float = _tempo * TAU
	var x: float = sin(f * 1.7 + 0.7) * 0.55 + sin(f * 2.9 + 1.9) * 0.3 + sin(f * 4.3) * 0.15
	var y: float = sin(f * 1.6 + 2.3) * 0.55 + sin(f * 2.7 + 0.2) * 0.3 + sin(f * 4.4 + 1.1) * 0.15
	var c: float = quanto * COLPO_SCHERMO * secco * apertura * lato_corto(camera.get_viewport().get_visible_rect().size)      # 9 e 11 colpi al secondo: si vede anche a 30 fotogrammi
	var r: float = quanto * Inquadratura.TREMOLIO_FUOCO * _raffica * apertura
	var giro: Basis = Basis.from_euler(Vector3(s * x + c * cos(f * 11.0) + r * sin(f * 8.0),
		s * 0.85 * y + c * 0.7 * sin(f * 9.0 + 1.0) + r * 0.7 * sin(f * 9.5 + 0.6), 0.0))
	var q: Basis = camera.global_basis
	if centro.is_finite():
		camera.global_position = centro + q * (giro * (q.inverse() * (camera.global_position - centro)))
	camera.global_basis = (q * giro).orthonormalized()
