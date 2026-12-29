extends Prova
## Le file di aerei parcheggiati portano le insegne nel modello: su un campo americano non ci vanno gli Zero, né i P-36 su uno giapponese.
## Vale per tutte le missioni e per la Battaglia aperta. Un modello nuovo va scritto qui, con la sua nazione.

const NAZIONE: Dictionary = {
	"aerei_parcheggiati": "giappone",        # fila di Zero
	"bimotore_parcheggiato": "giappone",     # G4M
	"caccia_parcheggiati": "usa",            # fila di P-36
	"parcheggiati_f4f": "usa", "parcheggiati_sbd": "usa", "parcheggiati_tbf": "usa", "parcheggiati_pby": "usa", "parcheggiati_c47": "usa",
	"parcheggiato_f4f": "usa", "parcheggiato_sbd": "usa", "parcheggiato_tbf": "usa", "parcheggiato_c47": "usa",
	"parcheggiato_pby": "usa", "parcheggiati_a6m": "giappone", "parcheggiati_b5n": "giappone",
}


## ogni voce che ha un «tipo» di aerei parcheggiati, dovunque stia nel file
func _file_di_aerei(dato: Variant, trovate: Array) -> void:
	if dato is Dictionary:
		if dato.has("id") and str(dato.get("tipo", "")).contains("parcheggiat"):    # le colonne di fumo non hanno id né parte
			trovate.append(dato)
		for v: Variant in (dato as Dictionary).values():
			_file_di_aerei(v, trovate)
	elif dato is Array:
		for v: Variant in dato:
			_file_di_aerei(v, trovate)


## la Regia li mette e il gioco li riapre: chi li disegna e chi legge le scene salvate conoscono gli stessi
func prova_le_file_sulle_piazzole_si_possono_salvare() -> void:
	for tipo: StringName in VistaParcheggio.TIPI:
		verifica(String(tipo) in Bozza.SENZA_SCHEDA, "%s: una scena salvata che ne ha uno non si aprirebbe" % tipo)


func prova_gli_aerei_a_terra_hanno_le_insegne_di_chi_tiene_il_campo() -> void:
	var viste: int = 0
	for cartella: String in ["res://dati/campagna/missioni", "res://dati/modi"]:
		for nome: String in DirAccess.get_files_at(cartella):
			if not nome.ends_with(".json"):
				continue
			var trovate: Array = []
			_file_di_aerei(JSON.parse_string(FileAccess.get_file_as_string(cartella + "/" + nome)), trovate)
			for v: Dictionary in trovate:
				viste += 1
				uguale(str(v.get("parte", "")), str(NAZIONE.get(str(v["tipo"]), "modello non in elenco")),
					"%s, %s (%s)" % [nome, v.get("id", "?"), v["tipo"]])
	verifica(viste >= 40, "file di aerei guardate: %d" % viste)
