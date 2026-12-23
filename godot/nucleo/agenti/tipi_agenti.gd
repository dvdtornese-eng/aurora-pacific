class_name TipiAgenti
extends RefCounted
## Che mezzo è un agente, quando la voce della missione non lo dice. Sta da solo: lo legge anche chi prepara i pacchetti, che non deve
## tirarsi dietro la simulazione.

const DI_CASA: Dictionary[String, Array] = {"carro": ["chi_ha", "sherman"], "jeep": ["ha_go", "jeep"], "contraerea": ["mitragliere_25", "mitragliere_127"],
		"sbarco": ["mezzo_da_sbarco", "mezzo_da_sbarco"]}         # il Daihatsu giapponese manca: fa le sue veci l'Higgins
## carri, jeep e mezzi da sbarco: non hanno una scena loro, li disegna effetti/agenti/ coi modelli leggeri
const DA_SBARCO: StringName = &"mezzo_da_sbarco"
const LEGGERI: Array[StringName] = [&"sherman", &"ha_go", &"chi_ha", &"jeep", DA_SBARCO]


## per gli aerei il tipo è obbligatorio
static func di(v: Dictionary) -> StringName:
	if v.has("tipo"):
		return StringName(v["tipo"])
	return StringName(DI_CASA[v["cosa"]][1 if v["parte"] == "usa" else 0])


static func in_aria(v: Dictionary) -> bool:
	return v["cosa"] == "caccia" or v["cosa"] == "bombardiere"
