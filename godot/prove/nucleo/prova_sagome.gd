extends Prova
## Le sagome dei colpi stanno dove sta l'aereo che si vede: zero nel baricentro (CONTRATTI.md), ali, armi e coda ai posti del modello.

const SCARTO: float = 0.15        ## m fra il mezzo della sagoma e quello del modello
const BOCCHE: float = 0.4         ## m fra una bocca dei dati e la più vicina del modello

var _sagome: Sagome = Sagome.new()


func _ala(s: Sagome.Sagoma, x: float) -> Vector2:
	## bordo d'attacco e d'uscita a `x` metri dalla mezzeria, a destra
	var bordi: Vector2 = Vector2(INF, -INF)
	for i: int in s.quante:
		if s.lato[i] == 1 and s.parte[i] in [Sagome.Parte.ALA_RADICE, Sagome.Parte.ALA_ESTERNA, Sagome.Parte.ALETTONE] \
				and absf(x - s.a[i].x) <= s.b[i].x + 0.05:
			bordi = Vector2(minf(bordi.x, s.a[i].z - s.b[i].z), maxf(bordi.y, s.a[i].z + s.b[i].z))
	return bordi


func prova_lo_zero_e_nel_baricentro() -> void:
	for tipo: StringName in DatiAerei.tipi():
		var s: Sagome.Sagoma = _sagome.di(tipo)
		var lungo: Vector2 = s.limiti_z()
		verifica(absf(lungo.y - lungo.x - s.lunghezza) < 0.06 * s.lunghezza, "%s: sagoma lunga %.2f m, vero %.2f" % [tipo, lungo.y - lungo.x, s.lunghezza])
		# chi ha i piani di quota davanti e il motore dietro (canard) ha il baricentro nella seconda metà
		var fra: Vector2 = Vector2(0.55, 0.75) if DatiAerei.di(tipo).get("canard", false) else Vector2(0.25, 0.45)
		verifica(-lungo.x / s.lunghezza > fra.x and -lungo.x / s.lunghezza < fra.y, "%s: baricentro al %.0f%% della lunghezza" % [tipo, -100.0 * lungo.x / s.lunghezza])
		# un aereo che vola ha il baricentro nella prima metà della corda, subito dietro il bordo d'attacco
		var bordi: Vector2 = _ala(s, s.apertura * 0.22)
		var dove: float = -bordi.x / (bordi.y - bordi.x)
		verifica(dove > 0.15 and dove < 0.5, "%s: baricentro al %.0f%% della corda" % [tipo, 100.0 * dove])


func prova_la_sagoma_e_sul_modello() -> void:
	var quanti: int = 0
	for tipo: StringName in DatiAerei.tipi():
		if not FileAccess.file_exists("res://mezzi/aerei/%s/scheda.json" % tipo):
			continue
		quanti += 1
		var m: SchedaMezzo = SchedaMezzo.di(tipo)
		var lungo: Vector2 = _sagome.di(tipo).limiti_z()
		verifica(absf((lungo.x + lungo.y) * 0.5 - m.centro.z) < SCARTO, "%s: mezzo della sagoma a %.2f, del modello a %.2f" % [tipo, (lungo.x + lungo.y) * 0.5, m.centro.z])
		for g: Dictionary in DatiAerei.parte(tipo, "armamento").get("gruppi", []):
			for b: Array in g["bocche"]:
				var bocca: Vector3 = Vector3(b[0], b[1], b[2])
				var meglio: float = INF
				for i: int in m.punti.get(&"bocche", []).size():
					meglio = minf(meglio, bocca.distance_to(m.punto(&"bocche", i)))
				verifica(meglio < BOCCHE, "%s: bocca %s a %.2f m da quella del modello" % [tipo, bocca, meglio])
	verifica(quanti >= 3, "modelli confrontati: %d" % quanti)


func prova_le_due_meta_sono_uguali() -> void:
	for tipo: StringName in DatiAerei.tipi():
		var s: Sagome.Sagoma = _sagome.di(tipo)
		for i: int in s.quante:
			if s.lato[i] != -1:
				continue
			var gemella: bool = false
			for k: int in s.quante:
				gemella = gemella or (s.lato[k] == 1 and s.parte[k] == s.parte[i] and s.a[k].distance_to(s.a[i] * Vector3(-1.0, 1.0, 1.0)) < 0.01)
			verifica(gemella, "%s: %s a sinistra senza la gemella" % [tipo, Sagome.NOMI_PARTI[s.parte[i]]])


func prova_armi_e_mitraglieri_dentro_l_aereo() -> void:
	for tipo: StringName in DatiAerei.tipi():
		var s: Sagome.Sagoma = _sagome.di(tipo)
		var lungo: Vector2 = s.limiti_z()
		var armi: Dictionary = DatiAerei.parte(tipo, "armamento")
		for g: Dictionary in armi.get("gruppi", []):
			for b: Array in g["bocche"]:
				verifica(b[2] >= lungo.x and b[2] < 0.3, "%s: bocca a z %.2f, muso a %.2f" % [tipo, b[2], lungo.x])
				if absf(b[0]) > 1.2:
					var ala: float = _ala(s, absf(b[0])).x
					verifica(b[2] < ala + 0.35 and b[2] > ala - 1.0, "%s: bocca in ala a z %.2f, bordo a %.2f" % [tipo, b[2], ala])
		for t: Dictionary in armi.get("torrette", []):
			verifica(t["pos"][2] > lungo.x - 0.3 and t["pos"][2] < lungo.y + 0.5, "%s: %s a z %.2f, coda a %.2f" % [tipo, t["nome"], t["pos"][2], lungo.y])
