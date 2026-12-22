class_name VoloLibero
extends RefCounted
## Il volo senza missione (dogfight): una missione breve scritta con lo stesso vocabolario, così la gioca lo stesso motore.
## Chi la chiede può dire: aereo, livrea, mappa, nemico, quanti.

static func dati(chiesti: Dictionary) -> Dictionary:
	var quanti: int = clampi(int(chiesti.get("quanti", 4)), 1, 8)
	var ambiente: Dictionary = chiesti.get("ambiente", {"mappa": chiesti.get("mappa", "midway"), "ora": 9.5, "livello": 0.2, "foschia": 0.15, "vento": [0, 0, 0]})
	return {
		"id": "", "formato": 1, "difficolta": chiesti.get("difficolta", "medio"), "ambiente": ambiente,
		"area": {"centro": [0, 0], "raggio_m": 12000, "tetto_m": 6000},
		"regole": {"attaccanti_sul_giocatore_max": 2},
		"punti": {},
		"giocatore": {"tipo": chiesti.get("aereo", "f6f"), "livrea": chiesti.get("livrea", ""), "parte": "usa", "ruolo": "caccia", "pos": [2500, 1400, 6500], "rotta": 340, "velocita": 95},
		"gruppi": [
			{"id": "gregario", "tipo": chiesti.get("aereo", "f6f"), "parte": "usa", "ruolo": "caccia", "quanti": 1, "formazione": "sezione", "esperienza": "normale",
				"accanto": {"a": "giocatore", "scarto": [-60, 45, 6]}, "compito": {"tipo": "segui", "capo": "giocatore"}},
			{"id": "nemici", "tipo": chiesti.get("nemico", "a6m"), "parte": "giappone", "ruolo": "caccia", "quanti": quanti, "formazione": "shotai", "esperienza": "normale",
				"pos": [800, 1700, 1500], "rotta": 165, "velocita": 88, "compito": {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}},
		],
		"obiettivi": [{"id": "vinci", "genere": "principale", "testo": "",
			"riesce": {"tipo": "vivi", "gruppo": "nemici", "al_massimo": 0}, "fallisce": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "vinci", "stato": "riuscito"}, "attesa_s": 6},
			"sconfitta": {"se": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}, "attesa_s": 6}},
		"inneschi": [],
	}
