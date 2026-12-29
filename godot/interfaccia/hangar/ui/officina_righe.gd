class_name OfficinaRighe
extends RefCounted
## Le righe dell'officina nell'hangar, per l'aereo che si sta guardando: punti, acquisto, potenziamenti, munizioni, pilota,
## scritte, emblema, fascia e casco. I conti sono di RegoleOfficina, la scrittura di Archivio: qui solo ciò che si vede.
## `rifai` rifà il pannello, `vesti` ridisegna l'aereo (a ogni scelta).

const NOMI_VOCE: Dictionary[String, String] = {"mun": "Guns", "bombe": "Bombs", "razzi": "Rockets", "serbatoio": "Fuel tank", "motore": "Engine", "corazza": "Armour"}
const SPIEGA_VOCE: Dictionary[String, String] = {"mun": "Stronger rounds that set more fires.", "bombe": "Bigger bomb blast.", "razzi": "Bigger rocket blast.",
	"serbatoio": "Longer flight, slower leaks.", "motore": "More speed.", "corazza": "Less damage taken."}
const NOMI_NASTRO: Dictionary[String, String] = {"std": "Standard", "traccianti": "All tracers", "senza": "No tracers", "api": "Incendiary"}
const SPIEGA_NASTRO: Dictionary[String, String] = {"std": "A tracer every few rounds.", "traccianti": "Every round leaves a trail: easier to aim, a little weaker.",
	"senza": "No trails: a little more damage.", "api": "Armour piercing incendiary: more fire, a little weaker."}
const NOMI_PILOTA: Dictionary[String, String] = {"tu": "You", "tiratore": "Marksman", "bombardiere": "Bomb aimer", "duro": "Veteran"}
const SPIEGA_PILOTA: Dictionary[String, String] = {"tu": "No special skill.", "tiratore": "More damage with the guns.", "bombardiere": "Bigger bomb and rocket blasts.", "duro": "Takes less damage."}
const NOMI_EMBLEMA: Dictionary[String, String] = {"": "None", "fulmine": "Lightning", "onda": "Wave", "asso": "Ace of spades", "quadrifoglio": "Clover", "ancora": "Anchor", "squalo": "Shark"}
const NOMI_FASCIA: Dictionary[String, String] = {"": "No band", "bianca": "White", "gialla": "Yellow", "rossa": "Red", "blu": "Blue", "verde": "Green", "nera": "Black"}
const NOMI_CASCO: Dictionary[String, String] = {"cuoio": "Leather", "khaki": "Khaki", "bianco": "White helmet", "nero": "Black helmet", "rosso": "Red helmet", "blu": "Blue helmet"}


static func riempi(c: VBoxContainer, p: float, id: String, scheda: SchedaMezzo, rifai: Callable, vesti: Callable) -> void:
	var cv: Dictionary = Archivio.officina()
	var mio: bool = RegoleOfficina.posseduto(cv, id)
	var saldo: int = RegoleOfficina.saldo(cv)
	var fatto: Callable = func() -> void:
		vesti.call()
		rifai.call()
	c.add_child(RigheMenu.dato(Traduzioni.t("Points to spend"), str(saldo), p))
	_acquisto(c, p, cv, id, fatto)
	if mio:
		c.add_child(RigheMenu.titoletto(Traduzioni.t("UPGRADES"), p))
		for v: String in RegoleOfficina.VOCI:
			if v in ["bombe", "razzi"] and not scheda.punti.has(&"carichi"):
				continue
			_potenziamento(c, p, cv, id, v, fatto)
	var s: Dictionary = RegoleOfficina.scelta(cv, id)
	_gruppo(c, p, "AMMUNITION BELT", RegoleOfficina.catalogo()["nastri"].keys(), NOMI_NASTRO, s["nastro"], func(v: String) -> void:
		Archivio.monta(id, "nastro", v)
		fatto.call())
	c.add_child(RigheMenu.testo(Traduzioni.t(SPIEGA_NASTRO[s["nastro"]]), p))
	var pil: String = RegoleOfficina.pilota(cv)
	_gruppo(c, p, "PILOT", RegoleOfficina.catalogo()["piloti"].keys(), NOMI_PILOTA, pil, func(v: String) -> void:
		Archivio.scegli_pilota(v)
		fatto.call())
	c.add_child(RigheMenu.testo(Traduzioni.t(SPIEGA_PILOTA[pil]), p))
	_campo(c, p, "YOUR NAME", RegoleOfficina.firma(cv), RegoleOfficina.LUNGHEZZE["nome"], func(t: String) -> void: Archivio.cambia_firma(t), vesti)
	_campo(c, p, "PLANE NAME", s["nome"], RegoleOfficina.LUNGHEZZE["nome"], func(t: String) -> void: Archivio.monta(id, "nome", t), vesti)
	_campo(c, p, "DEDICATION", s["dedica"], RegoleOfficina.LUNGHEZZE["dedica"], func(t: String) -> void: Archivio.monta(id, "dedica", t), vesti)
	_campo(c, p, "NUMBER", s["numero"], RegoleOfficina.LUNGHEZZE["numero"], func(t: String) -> void: Archivio.monta(id, "numero", t), vesti)
	_emblemi(c, p, cv, s["emblema"], id, fatto)
	var fasce: Array = [""] + RegoleOfficina.catalogo()["fasce"]
	_gruppo(c, p, "TAIL BAND", fasce, NOMI_FASCIA, s["fascia"], func(v: String) -> void:
		Archivio.monta(id, "fascia", v)
		fatto.call())
	_gruppo(c, p, "HELMET", RegoleOfficina.catalogo()["caschi"], NOMI_CASCO, RegoleOfficina.casco(cv), func(v: String) -> void:
		Archivio.cambia_casco(v)
		fatto.call())
	c.add_child(RigheMenu.testo(Traduzioni.t("In the daily challenge only the looks count."), p))
	if FaseProva.TASTO_SBLOCCA:
		var acceso: bool = Impostazioni.leggi("gioco/tutto_sbloccato")
		var b: Button = RigheMenu.voce(Traduzioni.t("UNLOCK EVERYTHING (TEST)"), Traduzioni.t("On: everything is free while testing." if acceso else "Off: points and campaign count."), acceso, func() -> void:
			Impostazioni.scrivi("gioco/tutto_sbloccato", not acceso)
			fatto.call(), p)
		b.name = "Sblocca"
		c.add_child(b)


static func _acquisto(c: VBoxContainer, p: float, cv: Dictionary, id: String, fatto: Callable) -> void:
	var chiave: String = "aereo:" + id
	var perche: String = RegoleOfficina.perche_no(cv, chiave)
	if perche == "gia":
		c.add_child(RigheMenu.testo(Traduzioni.t("This aircraft is yours."), p))
		return
	var costo: int = RegoleOfficina.prezzo(chiave)
	var sotto: String = Traduzioni.t("{} points: you have {}", [costo, RegoleOfficina.saldo(cv)])
	if perche == "campagna":
		sotto = _condizione(id) + " " + Traduzioni.t("Then it costs {} points.", [costo])
	var b: Button = RigheMenu.voce(Traduzioni.t("LOCKED") if perche != "" else Traduzioni.t("BUY"), sotto, perche == "", func() -> void:
		if Archivio.compra(chiave):
			fatto.call(), p)
	b.name = "Compra"
	c.add_child(b)


static func _condizione(id: String) -> String:
	var v: Dictionary = RegoleOfficina.catalogo()["aerei"].get(id, {})
	if v.has("dopo"):
		return Traduzioni.t("First win the mission «{}».", [TestiMissione.testo("%s.titolo" % v["dopo"])])
	return Traduzioni.t("First finish operation {}.", [v.get("operazione", 0)])


static func _potenziamento(c: VBoxContainer, p: float, cv: Dictionary, id: String, v: String, fatto: Callable) -> void:
	var lv: int = RegoleOfficina.livello(cv, id, v)
	var titolo: String = "%s  %d/%d" % [Traduzioni.t(NOMI_VOCE[v]), lv, RegoleOfficina.LIVELLI]
	var sotto: String = Traduzioni.t(SPIEGA_VOCE[v])
	var chiave: String = "p:%s:%s:%d" % [id, v, lv + 1]
	if lv >= RegoleOfficina.LIVELLI:
		sotto += " " + Traduzioni.t("Best level reached.")
	else:
		sotto += " " + Traduzioni.t("{} points", [RegoleOfficina.prezzo(chiave)])
	var si_puo: bool = lv < RegoleOfficina.LIVELLI and RegoleOfficina.perche_no(cv, chiave) == ""
	var b: Button = RigheMenu.voce(titolo, sotto, false, func() -> void:
		if Archivio.compra(chiave):
			fatto.call(), p)
	b.name = "Pot_" + v
	b.disabled = not si_puo
	b.modulate.a = 1.0 if si_puo or lv > 0 else 0.6
	c.add_child(b)


static func _gruppo(c: VBoxContainer, p: float, titolo: String, valori: Array, nomi: Dictionary, scelto: String, azione: Callable) -> void:
	var opzioni: Array = []
	for v: String in valori:
		opzioni.append([Traduzioni.t(nomi.get(v, v)), v])
	c.add_child(RigheMenu.gruppo(Traduzioni.t(titolo), opzioni, scelto, azione, p))


## gli emblemi: quelli che costano si comprano toccandoli (se i punti bastano), poi si montano
static func _emblemi(c: VBoxContainer, p: float, cv: Dictionary, scelto: String, id: String, fatto: Callable) -> void:
	var opzioni: Array = [[Traduzioni.t("None"), ""]]
	for e: String in RegoleOfficina.catalogo()["emblemi"]:
		var nome: String = Traduzioni.t(NOMI_EMBLEMA.get(e, e))
		if not RegoleOfficina.emblema_mio(cv, e):
			nome += " · %d" % RegoleOfficina.prezzo("emblema:" + e)
		opzioni.append([nome, e])
	# quelli degli assi: compaiono solo quando li hai abbattuti
	for e: String in RegoleOfficina.catalogo()["emblemi_premio"]:
		if RegoleOfficina.emblema_mio(cv, e):
			opzioni.append([AssiNemici.nome_di(e), e])
	c.add_child(RigheMenu.gruppo(Traduzioni.t("EMBLEM"), opzioni, scelto, func(e: String) -> void:
		if e != "" and not RegoleOfficina.emblema_mio(Archivio.officina(), e):
			Archivio.compra("emblema:" + e)
		Archivio.monta(id, "emblema", e)
		fatto.call(), p))


static func _campo(c: VBoxContainer, p: float, titolo: String, valore: String, lunghezza: int, salva: Callable, vesti: Callable) -> void:
	c.add_child(RigheMenu.titoletto(Traduzioni.t(titolo), p))
	var e: LineEdit = LineEdit.new()
	e.name = "Campo_" + titolo.replace(" ", "_")
	e.text = valore
	e.max_length = lunghezza
	e.custom_minimum_size = Vector2(0.0, RigheMenu.ALTA * p)
	e.context_menu_enabled = false
	e.virtual_keyboard_enabled = true
	KitMenu.carattere(e, TemaUI.voci(), 19.0 * p)
	var scritto: Array[String] = [valore]
	var applica: Callable = func() -> void:
		if e.text != scritto[0]:
			scritto[0] = e.text
			salva.call(e.text)
			vesti.call()
	e.text_submitted.connect(func(_t: String) -> void:
		applica.call()
		e.release_focus())
	e.focus_exited.connect(applica)
	c.add_child(e)
