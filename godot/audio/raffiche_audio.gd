class_name RafficheAudio
extends RefCounted
## Le armi automatiche: non un suono per colpo, ma un anello alla cadenza giusta per ogni (tiratore, arma), acceso
## finché arrivano SPARO e chiuso dalla sua coda. Sopra, il sibilo dell'aria tagliata dai proiettili (Davide, 24/12): quello dei propri colpi
## che se ne vanno, e quello dei colpi altrui che passano vicino a chi ascolta.

class Raffica:
	var chi: int
	var mia: bool
	var strato: StratoAudio
	var coda: SchedaSuono
	var primo: float
	var ultimo: float
	var tono: float
	var pos: Vector3
	var verso: Vector3

var tab: TabellaSuoni
var pool: PoolVoci
var velocita_suono: float = 343.0
var tenuta: float = 0.16
var in_corso: Dictionary[String, Raffica] = {}


func _init(t: TabellaSuoni, p: PoolVoci) -> void:
	tab = t
	pool = p
	tenuta = t.grezza.get("armi", {}).get("tenuta", tenuta)


## quale arma suona: dal nome, altrimenti dalla squadra di chi spara
func arma(nome: StringName, squadra: int) -> StringName:
	var d: Dictionary = tab.grezza.get("armi", {})
	for r: Array in d.get("riconosci", []):
		if String(nome).to_lower().contains(r[0]):
			return StringName(r[1])
	var per: Array = d["per_squadra"]
	return StringName(per[clampi(squadra, 0, per.size() - 1)])


func sparo(e: Evento, mia: bool, squadra: int, ora: float) -> void:
	var tipo: StringName = arma(e.nome, squadra)
	var chiave: String = "%d:%s" % [e.chi, tipo]
	var r: Raffica = in_corso.get(chiave)
	if r == null:
		r = Raffica.new()
		r.chi = e.chi
		r.mia = mia
		var nome: String = ("mia_" if mia else "") + tipo
		r.strato = StratoAudio.new(tab.scheda(StringName(nome)), not mia)
		r.coda = tab.scheda(StringName(nome + "_coda"))
		r.primo = ora
		r.tono = 1.0 if mia else 1.0 + fmod(e.chi * 0.013, 0.05) - 0.025
		in_corso[chiave] = r
		r.pos = e.pos
		if mia:
			r.strato.regola(pool, 1.0)
	r.ultimo = ora
	r.pos = e.pos
	r.verso = e.verso


func aggiorna(ora: float, ascolto: Vector3, partita: Partita) -> void:
	for chiave: String in in_corso.keys():
		var r: Raffica = in_corso[chiave]
		var m: Mezzo = partita.mezzo(r.chi) if partita != null else null
		if m != null:
			r.pos = m.pos
		var ritardo: float = 0.0 if r.mia else r.pos.distance_to(ascolto) / velocita_suono
		if ora > r.ultimo + tenuta + ritardo:
			var suonava: bool = r.strato.suona()
			r.strato.ferma(pool)
			if suonava:
				pool.avvia(r.coda, r.coda.db, r.tono, not r.mia, r.pos)
			in_corso.erase(chiave)
		elif ora >= r.primo + ritardo:
			r.strato.regola(pool, 1.0, r.tono, r.pos)
			_sibila(r, ascolto)


func _sibila(r: Raffica, ascolto: Vector3) -> void:
	var d: Dictionary = tab.grezza.get("armi", {}).get("sibilo", {})
	if d.is_empty() or not (r.mia or passa_vicino(r.pos, r.verso, ascolto, d["passa_entro_m"], d["da_meno_di_m"])):
		return
	var s: SchedaSuono = tab.scheda(StringName(d["mio" if r.mia else "vicino"]))
	pool.avvia(s, s.db, 1.0)      # quanto spesso lo dice la scheda («pausa»): un soffio ogni tanto, i colpi restano staccati


## un colpo partito da `da` verso `verso` passa a meno di `entro` metri da chi ascolta, e chi spara non è troppo lontano
static func passa_vicino(da: Vector3, verso: Vector3, ascolto: Vector3, entro: float, lontano: float) -> bool:
	var a: Vector3 = ascolto - da
	if verso.length_squared() < 0.5 or a.length() > lontano:
		return false
	var lungo: float = a.dot(verso.normalized())
	return lungo > 0.0 and (a - verso.normalized() * lungo).length() < entro


## chi gioca sta sparando adesso
func sparo_io() -> bool:
	for r: Raffica in in_corso.values():
		if r.mia:
			return true
	return false


func ferma() -> void:
	for r: Raffica in in_corso.values():
		r.strato.ferma(pool)
	in_corso.clear()
