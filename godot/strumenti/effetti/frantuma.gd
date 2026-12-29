extends SceneTree
## Spacca i modelli VERI degli aerei in pezzi e li salva in effetti/rottami/maglie/. Non costruisce niente: prende i triangoli dei
## .glb e decide a quale pezzo appartiene ciascuno (celle di Voronoi con seme fisso sui baricentri, separate per parte, così un'ala
## resta un'ala). Da rifare quando cambia un modello:
##   godot --headless --path godot -s res://strumenti/effetti/frantuma.gd [-- a6m f6f]
## La maglia è nel riferimento del modello (metri, prua verso -Z) e porta:
##   CUSTOM0  perno del pezzo (xyz) e numero del pezzo (w)
##   CUSTOM1  per ciascuno dei tre lati del triangolo: 16·(pezzo che sta di là + 1) + 4 + metri da quel lato (0 = nessun taglio);
##            raggio del pezzo (w). Sapendo chi sta di là, lo strappo si vede solo dove il vicino manca davvero.
##   meta     nomi, perni, raggi, modello (l'impronta del .glb: la controlla prove/effetti/prova_rottami.gd)
## I triangoli con un lato lungo si suddividono (stessa superficie, stesse UV): il taglio non lascia punte di un metro.

const USCITA: String = "res://effetti/rottami/maglie/"
const SEME: int = 1942
const LEGGERI: int = 13000                ## triangoli della versione da telefono, prima della suddivisione: con 5000 il F6F, perso un pezzo, cambiava riflessi
const LATO: float = 0.55                  ## lato massimo di un triangolo in metri: versione piena e da telefono
const LATO_LEGGERO: float = 1.3
## i nodi del modello che fanno un pezzo da soli: «+x» e «-x» = la metà destra e la sinistra
const DA_SOLI: Dictionary[String, String] = {"Alettone_sx": "alettone_sx", "Alettone_dx": "alettone_dx", "Timone": "timone", "Timone_2": "timone",
	"Equilibratore": "equilibratore", "Elica": "elica", "Elica_2": "elica"}
const DENTRO: Array[String] = ["Corpo", "Flap_sx", "Flap_dx", "Freno_sx", "Freno_dx"]      ## questi si dividono con la ricetta; il resto (vetro, carrello) resta fuori

## per modello, in metri: dove finisce il motore, dove comincia l'ala, dove comincia la coda, quanto sono larghi i suoi piani, quanto
## è alta la deriva; poi i semi delle celle [nome, parte, dove]. Bimotori: «gondola» = [x, mezza larghezza, dove finisce il motore].
## Due derive: ognuna va col suo mezzo piano di coda, e così il suo timone («nodi»); il pezzo «timone» resta vuoto. Il taglio a metà ala cade dove la sagoma dei colpi la divide
const RICETTE: Dictionary[String, Dictionary] = {
	"a6m": {"motore_z": -1.3, "ala_x": 0.72, "ala_z": 2.5, "coda_z": 4.25, "stab_x": 0.32, "deriva_y": 0.22, "semi": [
		["motore_sx", "motore", Vector3(-0.35, 0.1, -1.8)], ["motore_dx", "motore", Vector3(0.35, 0.1, -1.8)],
		["muso", "fusoliera", Vector3(0.0, 0.2, -0.6)], ["abitacolo", "fusoliera", Vector3(0.0, 0.7, 1.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.45, 0.7)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 3.1)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.3, 5.4)], ["deriva", "deriva", Vector3(0.0, 0.8, 5.8)],
		["piano_sx", "piano_sx", Vector3(-1.2, -0.2, 5.3)], ["piano_dx", "piano_dx", Vector3(1.2, -0.2, 5.3)],
		["radice_sx", "ala_sx", Vector3(-2.0, -0.3, 0.3)], ["ala_sx", "ala_sx", Vector3(-4.3, -0.2, 0.2)], ["punta_sx", "ala_sx", Vector3(-5.5, -0.1, 0.1)],
		["radice_dx", "ala_dx", Vector3(2.0, -0.3, 0.3)], ["ala_dx", "ala_dx", Vector3(4.3, -0.2, 0.2)], ["punta_dx", "ala_dx", Vector3(5.5, -0.1, 0.1)]]},
	"f6f": {"motore_z": -1.65, "ala_x": 0.95, "ala_z": 2.6, "coda_z": 4.85, "stab_x": 0.36, "deriva_y": 0.55, "semi": [
		["motore_sx", "motore", Vector3(-0.5, 0.1, -2.1)], ["motore_dx", "motore", Vector3(0.5, 0.1, -2.1)],
		["muso", "fusoliera", Vector3(0.0, 0.4, -0.9)], ["abitacolo", "fusoliera", Vector3(0.0, 0.9, 1.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.6, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 3.5)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.1, 5.9)], ["deriva", "deriva", Vector3(0.0, 1.2, 6.2)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.1, 5.9)], ["piano_dx", "piano_dx", Vector3(1.3, 0.1, 5.9)],
		["radice_sx", "ala_sx", Vector3(-2.2, -0.4, 0.2)], ["ala_sx", "ala_sx", Vector3(-4.8, -0.2, 0.2)], ["punta_sx", "ala_sx", Vector3(-6.0, -0.1, 0.2)],
		["radice_dx", "ala_dx", Vector3(2.2, -0.4, 0.2)], ["ala_dx", "ala_dx", Vector3(4.8, -0.2, 0.2)], ["punta_dx", "ala_dx", Vector3(6.0, -0.1, 0.2)]]},
	"b5n": {"motore_z": -1.4, "ala_x": 0.8, "ala_z": 2.4, "coda_z": 5.1, "stab_x": 0.3, "deriva_y": 0.32, "semi": [
		["motore_sx", "motore", Vector3(-0.4, -0.17, -2.0)], ["motore_dx", "motore", Vector3(0.4, -0.17, -2.0)],
		["muso", "fusoliera", Vector3(0.0, 0.0, -0.8)], ["abitacolo", "fusoliera", Vector3(0.0, 0.6, 0.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.75, 0.9)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 3.7)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 6.2)], ["deriva", "deriva", Vector3(0.0, 0.9, 6.3)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.1, 6.1)], ["piano_dx", "piano_dx", Vector3(1.3, 0.1, 6.1)],
		["radice_sx", "ala_sx", Vector3(-2.5, -0.2, 0.5)], ["ala_sx", "ala_sx", Vector3(-5.6, 0.1, 0.4)], ["punta_sx", "ala_sx", Vector3(-7.1, 0.2, 0.3)],
		["radice_dx", "ala_dx", Vector3(2.5, -0.2, 0.5)], ["ala_dx", "ala_dx", Vector3(5.6, 0.1, 0.4)], ["punta_dx", "ala_dx", Vector3(7.1, 0.2, 0.3)]]},
	"sbd": {"motore_z": -1.1, "ala_x": 0.8, "ala_z": 2.6, "coda_z": 4.7, "stab_x": 0.3, "deriva_y": 0.45, "semi": [
		["motore_sx", "motore", Vector3(-0.4, 0.0, -2.0)], ["motore_dx", "motore", Vector3(0.4, 0.0, -2.0)],
		["muso", "fusoliera", Vector3(0.0, 0.2, -0.6)], ["abitacolo", "fusoliera", Vector3(0.0, 1.0, 1.2)],
		["ventre", "fusoliera", Vector3(0.0, -0.5, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 3.5)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 5.7)], ["deriva", "deriva", Vector3(0.0, 1.1, 6.0)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.3, 5.8)], ["piano_dx", "piano_dx", Vector3(1.3, 0.3, 5.8)],
		["radice_sx", "ala_sx", Vector3(-1.9, -0.5, 0.5)], ["ala_sx", "ala_sx", Vector3(-4.7, -0.2, 0.3)], ["punta_sx", "ala_sx", Vector3(-5.9, 0.0, 0.3)],
		["radice_dx", "ala_dx", Vector3(1.9, -0.5, 0.5)], ["ala_dx", "ala_dx", Vector3(4.7, -0.2, 0.3)], ["punta_dx", "ala_dx", Vector3(5.9, 0.0, 0.3)]]},
	"tbf": {"motore_z": -1.95, "ala_x": 1.0, "ala_z": 2.9, "coda_z": 5.7, "stab_x": 0.35, "deriva_y": 0.6, "semi": [
		["motore_sx", "motore", Vector3(-0.5, 0.0, -2.9)], ["motore_dx", "motore", Vector3(0.5, 0.0, -2.9)],
		["muso", "fusoliera", Vector3(0.0, 0.3, -1.2)], ["abitacolo", "fusoliera", Vector3(0.0, 1.1, 0.8)],
		["ventre", "fusoliera", Vector3(0.0, -0.8, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 4.2)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.4, 7.0)], ["deriva", "deriva", Vector3(0.0, 1.5, 7.1)],
		["piano_sx", "piano_sx", Vector3(-1.6, 0.9, 7.1)], ["piano_dx", "piano_dx", Vector3(1.6, 0.9, 7.1)],
		["radice_sx", "ala_sx", Vector3(-2.6, -0.2, 0.5)], ["ala_sx", "ala_sx", Vector3(-6.2, 0.1, 0.2)], ["punta_sx", "ala_sx", Vector3(-7.7, 0.2, 0.1)],
		["radice_dx", "ala_dx", Vector3(2.6, -0.2, 0.5)], ["ala_dx", "ala_dx", Vector3(6.2, 0.1, 0.2)], ["punta_dx", "ala_dx", Vector3(7.7, 0.2, 0.1)]]},
	"f4f": {"motore_z": -1.3, "ala_x": 0.8, "ala_z": 1.9, "coda_z": 4.6, "stab_x": 0.35, "deriva_y": 0.75, "semi": [
		["motore_sx", "motore", Vector3(-0.4, 0.05, -1.8)], ["motore_dx", "motore", Vector3(0.4, 0.05, -1.8)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.7)], ["abitacolo", "fusoliera", Vector3(0.0, 0.9, 0.7)],
		["ventre", "fusoliera", Vector3(0.0, -0.45, 0.7)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.2, 3.0)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.2, 5.3)], ["deriva", "deriva", Vector3(0.0, 1.35, 5.5)],
		["piano_sx", "piano_sx", Vector3(-1.2, 0.6, 5.4)], ["piano_dx", "piano_dx", Vector3(1.2, 0.6, 5.4)],
		["radice_sx", "ala_sx", Vector3(-1.7, 0.1, 0.3)], ["ala_sx", "ala_sx", Vector3(-3.8, 0.15, 0.3)], ["punta_sx", "ala_sx", Vector3(-5.2, 0.2, 0.2)],
		["radice_dx", "ala_dx", Vector3(1.7, 0.1, 0.3)], ["ala_dx", "ala_dx", Vector3(3.8, 0.15, 0.3)], ["punta_dx", "ala_dx", Vector3(5.2, 0.2, 0.2)]]},
	"d3a": {"leggeri": 11000, "motore_z": -1.2, "ala_x": 0.75, "ala_z": 2.1, "coda_z": 5.0, "stab_x": 0.3, "deriva_y": 0.35, "semi": [
		["motore_sx", "motore", Vector3(-0.4, 0.0, -1.8)], ["motore_dx", "motore", Vector3(0.4, 0.0, -1.8)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.7)], ["abitacolo", "fusoliera", Vector3(0.0, 0.7, 1.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.45, 0.7)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 3.6)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 5.9)], ["deriva", "deriva", Vector3(0.0, 1.1, 6.2)],
		["piano_sx", "piano_sx", Vector3(-1.2, 0.05, 6.1)], ["piano_dx", "piano_dx", Vector3(1.2, 0.05, 6.1)],
		["radice_sx", "ala_sx", Vector3(-2.0, -0.5, 0.4)], ["ala_sx", "ala_sx", Vector3(-4.6, -0.2, 0.4)], ["punta_sx", "ala_sx", Vector3(-6.4, 0.0, 0.4)],
		["radice_dx", "ala_dx", Vector3(2.0, -0.5, 0.4)], ["ala_dx", "ala_dx", Vector3(4.6, -0.2, 0.4)], ["punta_dx", "ala_dx", Vector3(6.4, 0.0, 0.4)]]},
	"tbd": {"leggeri": 5000, "motore_z": -1.6, "ala_x": 0.9, "ala_z": 2.6, "coda_z": 5.0, "stab_x": 0.35, "deriva_y": 0.5, "semi": [
		["motore_sx", "motore", Vector3(-0.45, -0.2, -2.3)], ["motore_dx", "motore", Vector3(0.45, -0.2, -2.3)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -1.0)], ["abitacolo", "fusoliera", Vector3(0.0, 0.6, 0.6)],
		["ventre", "fusoliera", Vector3(0.0, -0.8, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 3.7)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 5.6)], ["deriva", "deriva", Vector3(0.0, 1.3, 6.0)],
		["piano_sx", "piano_sx", Vector3(-1.4, 0.3, 6.0)], ["piano_dx", "piano_dx", Vector3(1.4, 0.3, 6.0)],
		["radice_sx", "ala_sx", Vector3(-2.2, -0.7, 0.6)], ["ala_sx", "ala_sx", Vector3(-4.9, -0.4, 0.4)], ["punta_sx", "ala_sx", Vector3(-6.7, -0.3, 0.3)],
		["radice_dx", "ala_dx", Vector3(2.2, -0.7, 0.6)], ["ala_dx", "ala_dx", Vector3(4.9, -0.4, 0.4)], ["punta_dx", "ala_dx", Vector3(6.7, -0.3, 0.3)]]},
	"f4u": {"leggeri": 12000, "motore_z": -1.3, "ala_x": 0.78, "ala_z": 2.1, "coda_z": 4.9, "stab_x": 0.33, "deriva_y": 0.72, "semi": [
		["motore_sx", "motore", Vector3(-0.45, 0.0, -2.0)], ["motore_dx", "motore", Vector3(0.45, 0.0, -2.0)],
		["muso", "fusoliera", Vector3(0.0, 0.3, -0.5)], ["abitacolo", "fusoliera", Vector3(0.0, 0.8, 1.7)],
		["ventre", "fusoliera", Vector3(0.0, -0.4, 0.9)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.2, 3.7)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.3, 5.9)], ["deriva", "deriva", Vector3(0.0, 1.5, 5.8)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.5, 6.0)], ["piano_dx", "piano_dx", Vector3(1.3, 0.5, 6.0)],
		["radice_sx", "ala_sx", Vector3(-1.9, -0.6, 0.4)], ["ala_sx", "ala_sx", Vector3(-4.5, -0.3, 0.2)], ["punta_sx", "ala_sx", Vector3(-5.7, 0.0, 0.1)],
		["radice_dx", "ala_dx", Vector3(1.9, -0.6, 0.4)], ["ala_dx", "ala_dx", Vector3(4.5, -0.3, 0.2)], ["punta_dx", "ala_dx", Vector3(5.7, 0.0, 0.1)]]},
	"t28": {"motore_z": -1.75, "ala_x": 0.85, "ala_z": 2.0, "coda_z": 4.3, "stab_x": 0.3, "deriva_y": 0.55, "semi": [
		["motore_sx", "motore", Vector3(-0.45, 0.0, -2.3)], ["motore_dx", "motore", Vector3(0.45, 0.0, -2.3)],
		["muso", "fusoliera", Vector3(0.0, 0.3, -1.2)], ["abitacolo", "fusoliera", Vector3(0.0, 1.0, 0.5)],
		["ventre", "fusoliera", Vector3(0.0, -0.55, 0.3)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.3, 2.8)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 5.2)], ["deriva", "deriva", Vector3(0.0, 1.4, 5.8)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.3, 5.4)], ["piano_dx", "piano_dx", Vector3(1.3, 0.3, 5.4)],
		["radice_sx", "ala_sx", Vector3(-1.9, -0.3, 0.4)], ["ala_sx", "ala_sx", Vector3(-4.3, -0.05, 0.4)], ["punta_sx", "ala_sx", Vector3(-5.8, 0.15, 0.35)],
		["radice_dx", "ala_dx", Vector3(1.9, -0.3, 0.4)], ["ala_dx", "ala_dx", Vector3(4.3, -0.05, 0.4)], ["punta_dx", "ala_dx", Vector3(5.8, 0.15, 0.35)]]},
	"j7w": {"leggeri": 12000, "motore_z": 0.7, "ala_x": 0.75, "ala_z": -2.2, "coda_z": 2.0, "stab_x": 0.42, "canard_z": -4.2, "deriva_y": 9.0,
		"nodi": {"Timone": "ala_dx", "Timone_2": "ala_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-0.35, 0.0, 1.4)], ["motore_dx", "motore", Vector3(0.35, 0.0, 1.4)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -4.4)], ["abitacolo", "fusoliera", Vector3(0.0, 0.4, -1.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.7, -0.9)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.2, 0.2)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 2.3)], ["deriva", "deriva", Vector3(0.0, 1.0, 2.0)],      # al centro non c'è deriva: pezzo vuoto
		["piano_sx", "piano_sx", Vector3(-1.2, -0.17, -5.0)], ["piano_dx", "piano_dx", Vector3(1.2, -0.17, -5.0)],
		["radice_sx", "ala_sx", Vector3(-1.5, -0.6, 0.2)], ["ala_sx", "ala_sx", Vector3(-3.8, -0.55, 0.7)], ["punta_sx", "ala_sx", Vector3(-5.2, -0.45, 1.2)],
		["radice_dx", "ala_dx", Vector3(1.5, -0.6, 0.2)], ["ala_dx", "ala_dx", Vector3(3.8, -0.55, 0.7)], ["punta_dx", "ala_dx", Vector3(5.2, -0.45, 1.2)]]},
	"j2m": {"leggeri": 12000, "motore_z": -0.75, "ala_x": 0.85, "ala_z": 2.4, "coda_z": 4.3, "stab_x": 0.3, "deriva_y": 0.5, "semi": [
		["motore_sx", "motore", Vector3(-0.4, -0.2, -1.5)], ["motore_dx", "motore", Vector3(0.4, -0.2, -1.5)],
		["muso", "fusoliera", Vector3(0.0, 0.0, -0.1)], ["abitacolo", "fusoliera", Vector3(0.0, 0.7, 1.7)],
		["ventre", "fusoliera", Vector3(0.0, -0.6, 1.0)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.05, 3.4)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 5.3)], ["deriva", "deriva", Vector3(0.0, 1.1, 5.7)],
		["piano_sx", "piano_sx", Vector3(-1.2, 0.24, 5.3)], ["piano_dx", "piano_dx", Vector3(1.2, 0.24, 5.3)],
		["radice_sx", "ala_sx", Vector3(-1.7, -0.4, 0.5)], ["ala_sx", "ala_sx", Vector3(-3.6, -0.1, 0.4)], ["punta_sx", "ala_sx", Vector3(-4.8, 0.08, 0.4)],
		["radice_dx", "ala_dx", Vector3(1.7, -0.4, 0.5)], ["ala_dx", "ala_dx", Vector3(3.6, -0.1, 0.4)], ["punta_dx", "ala_dx", Vector3(4.8, 0.08, 0.4)]]},
	"b25": {"motore_z": -99.0, "gondola": [2.87, 0.95, -0.85], "ala_x": 0.85, "ala_z": 3.3, "coda_z": 6.5, "stab_x": 0.6, "deriva_y": 0.35,
		"nodi": {"Timone": "piano_dx", "Timone_2": "piano_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-2.87, 0.0, -1.8)], ["motore_dx", "motore", Vector3(2.87, 0.0, -1.8)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -5.2)], ["abitacolo", "fusoliera", Vector3(0.0, 0.7, -2.8)],
		["ventre", "fusoliera", Vector3(0.0, -0.5, 0.4)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.2, 3.9)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 7.6)], ["deriva", "deriva", Vector3(0.0, 0.6, 7.8)],
		["piano_sx", "piano_sx", Vector3(-2.2, 0.8, 8.0)], ["piano_dx", "piano_dx", Vector3(2.2, 0.8, 8.0)],
		["radice_sx", "ala_sx", Vector3(-2.8, 0.2, 0.5)], ["ala_sx", "ala_sx", Vector3(-6.9, 0.5, 0.3)], ["punta_sx", "ala_sx", Vector3(-9.4, 0.5, 0.2)],
		["radice_dx", "ala_dx", Vector3(2.8, 0.2, 0.5)], ["ala_dx", "ala_dx", Vector3(6.9, 0.5, 0.3)], ["punta_dx", "ala_dx", Vector3(9.4, 0.5, 0.2)]]},	# due travi al posto della coda: fino al bordo d'uscita ognuna va con la radice della sua ala, dietro col suo piano; «deriva» e «tronco» sono il piano in mezzo
	# quattro motori: quelli esterni e le loro eliche vanno con la radice dell'ala
	"pb4y": {"leggeri": 7500, "lato": 0.8, "motore_z": -99.0, "gondola": [3.38, 0.95, -1.0], "ala_x": 1.35, "ala_z": 3.2, "coda_z": 8.4, "stab_x": 0.8, "deriva_y": 0.55,
		"nodi": {"Timone": "piano_dx", "Timone_2": "piano_sx", "Elica_3": "radice_dx", "Elica_4": "radice_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-3.38, 0.4, -2.1)], ["motore_dx", "motore", Vector3(3.38, 0.4, -2.1)],
		["muso", "fusoliera", Vector3(0.0, -0.4, -6.6)], ["abitacolo", "fusoliera", Vector3(0.0, 0.5, -3.5)],
		["ventre", "fusoliera", Vector3(0.0, -0.9, 0.6)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.2, 5.3)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.3, 10.6)], ["deriva", "deriva", Vector3(0.0, 0.8, 10.8)],
		["piano_sx", "piano_sx", Vector3(-2.6, 0.85, 10.8)], ["piano_dx", "piano_dx", Vector3(2.6, 0.85, 10.8)],
		["radice_sx", "ala_sx", Vector3(-5.2, 0.7, 0.6)], ["ala_sx", "ala_sx", Vector3(-12.2, 1.05, 0.5)], ["punta_sx", "ala_sx", Vector3(-15.4, 1.2, 0.5)],
		["radice_dx", "ala_dx", Vector3(5.2, 0.7, 0.6)], ["ala_dx", "ala_dx", Vector3(12.2, 1.05, 0.5)], ["punta_dx", "ala_dx", Vector3(15.4, 1.2, 0.5)]]},
	"b29": {"leggeri": 6500, "lato": 1.15, "motore_z": -99.0, "gondola": [4.27, 1.15, -1.0], "ala_x": 1.55, "ala_z": 3.4, "coda_z": 11.0, "stab_x": 0.6, "deriva_y": 1.75,
		"nodi": {"Elica_3": "radice_dx", "Elica_4": "radice_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-4.27, 0.1, -2.8)], ["motore_dx", "motore", Vector3(4.27, 0.1, -2.8)],
		["muso", "fusoliera", Vector3(0.0, -0.2, -8.6)], ["abitacolo", "fusoliera", Vector3(0.0, 0.3, -5.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.4, 0.6)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 7.4)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.4, 14.6)], ["deriva", "deriva", Vector3(0.0, 4.0, 16.0)],
		["piano_sx", "piano_sx", Vector3(-3.4, 1.15, 16.4)], ["piano_dx", "piano_dx", Vector3(3.4, 1.15, 16.4)],
		["radice_sx", "ala_sx", Vector3(-7.0, 0.4, 0.4)], ["ala_sx", "ala_sx", Vector3(-15.0, 1.0, 0.9)], ["punta_sx", "ala_sx", Vector3(-19.6, 1.35, 1.2)],
		["radice_dx", "ala_dx", Vector3(7.0, 0.4, 0.4)], ["ala_dx", "ala_dx", Vector3(15.0, 1.0, 0.9)], ["punta_dx", "ala_dx", Vector3(19.6, 1.35, 1.2)]]},
	"b17": {"leggeri": 6500, "lato": 1.1, "motore_z": -99.0, "gondola": [3.0, 0.8, -2.4], "ala_x": 1.2, "ala_z": 4.2, "coda_z": 9.4, "stab_x": 0.6, "deriva_y": -0.55,
		"nodi": {"Elica_3": "radice_dx", "Elica_4": "radice_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-3.0, 0.05, -3.4)], ["motore_dx", "motore", Vector3(3.0, 0.05, -3.4)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -5.6)], ["abitacolo", "fusoliera", Vector3(0.0, 0.9, -3.0)],
		["ventre", "fusoliera", Vector3(0.0, -1.0, 1.0)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.8, 6.5)],
		["tronco_di_coda", "coda", Vector3(0.0, -1.4, 11.5)], ["deriva", "deriva", Vector3(0.0, 1.2, 12.4)],
		["piano_sx", "piano_sx", Vector3(-3.3, -1.1, 11.7)], ["piano_dx", "piano_dx", Vector3(3.3, -1.1, 11.7)],
		["radice_sx", "ala_sx", Vector3(-5.2, 0.05, 0.8)], ["ala_sx", "ala_sx", Vector3(-10.2, 0.4, 0.8)], ["punta_sx", "ala_sx", Vector3(-14.2, 0.7, 1.0)],
		["radice_dx", "ala_dx", Vector3(5.2, 0.05, 0.8)], ["ala_dx", "ala_dx", Vector3(10.2, 0.4, 0.8)], ["punta_dx", "ala_dx", Vector3(14.2, 0.7, 1.0)]]},
	"p38": {"motore_z": -99.0, "gondola": [2.43, 0.85, -0.5], "ala_x": 0.6, "ala_z": 2.1, "coda_z": 2.4, "stab_x": 0.9, "deriva_y": 9.0,
		"nodi": {"Timone": "piano_dx", "Timone_2": "piano_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-2.43, -0.2, -1.4)], ["motore_dx", "motore", Vector3(2.43, -0.2, -1.4)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -2.5)], ["abitacolo", "fusoliera", Vector3(0.0, 0.6, -0.2)],
		["ventre", "fusoliera", Vector3(0.0, -0.8, 0.0)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 1.5)],
		["tronco_di_coda", "coda", Vector3(-0.5, -0.35, 6.5)], ["deriva", "coda", Vector3(0.5, -0.35, 6.5)],
		["piano_sx", "piano_sx", Vector3(-2.43, -0.2, 5.2)], ["piano_dx", "piano_dx", Vector3(2.43, -0.2, 5.2)],
		["radice_sx", "ala_sx", Vector3(-2.6, 0.1, 0.5)], ["ala_sx", "ala_sx", Vector3(-5.5, 0.3, 0.3)], ["punta_sx", "ala_sx", Vector3(-7.3, 0.4, 0.3)],
		["radice_dx", "ala_dx", Vector3(2.6, 0.1, 0.5)], ["ala_dx", "ala_dx", Vector3(5.5, 0.3, 0.3)], ["punta_dx", "ala_dx", Vector3(7.3, 0.4, 0.3)]]},
	"g4m": {"leggeri": 8600, "motore_z": -99.0, "gondola": [2.94, 0.95, -1.9], "ala_x": 1.25, "ala_z": 3.0, "coda_z": 8.8, "stab_x": 0.95, "deriva_y": 1.15, "semi": [
		["motore_sx", "motore", Vector3(-2.94, -0.25, -2.7)], ["motore_dx", "motore", Vector3(2.94, -0.25, -2.7)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -5.0)], ["abitacolo", "fusoliera", Vector3(0.0, 0.9, -2.2)],
		["ventre", "fusoliera", Vector3(0.0, -1.1, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 5.5)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.3, 11.0)], ["deriva", "deriva", Vector3(0.0, 2.2, 11.2)],
		["piano_sx", "piano_sx", Vector3(-2.5, 0.92, 11.0)], ["piano_dx", "piano_dx", Vector3(2.5, 0.92, 11.0)],
		["radice_sx", "ala_sx", Vector3(-3.3, 0.2, 1.0)], ["ala_sx", "ala_sx", Vector3(-8.0, 0.55, 0.6)], ["punta_sx", "ala_sx", Vector3(-11.4, 0.8, 0.5)],
		["radice_dx", "ala_dx", Vector3(3.3, 0.2, 1.0)], ["ala_dx", "ala_dx", Vector3(8.0, 0.55, 0.6)], ["punta_dx", "ala_dx", Vector3(11.4, 0.8, 0.5)]]},
	"p51": {"leggeri": 10000, "motore_z": -1.3, "ala_x": 0.6, "ala_z": 1.95, "coda_z": 4.2, "stab_x": 0.2, "deriva_y": 0.42, "semi": [
		["motore_sx", "motore", Vector3(-0.3, 0.0, -2.0)], ["motore_dx", "motore", Vector3(0.3, 0.0, -2.0)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.7)], ["abitacolo", "fusoliera", Vector3(0.0, 0.5, 0.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.7, 1.5)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 3.0)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 5.0)], ["deriva", "deriva", Vector3(0.0, 1.1, 5.3)],
		["piano_sx", "piano_sx", Vector3(-1.1, 0.3, 5.0)], ["piano_dx", "piano_dx", Vector3(1.1, 0.3, 5.0)],
		["radice_sx", "ala_sx", Vector3(-1.6, -0.6, 0.4)], ["ala_sx", "ala_sx", Vector3(-3.7, -0.4, 0.4)], ["punta_sx", "ala_sx", Vector3(-5.1, -0.2, 0.4)],
		["radice_dx", "ala_dx", Vector3(1.6, -0.6, 0.4)], ["ala_dx", "ala_dx", Vector3(3.7, -0.4, 0.4)], ["punta_dx", "ala_dx", Vector3(5.1, -0.2, 0.4)]]},
	"c47": {"leggeri": 11000, "motore_z": -99.0, "gondola": [2.8, 1.0, -1.45], "ala_x": 1.45, "ala_z": 3.2, "coda_z": 9.0, "stab_x": 0.6, "deriva_y": 1.0, "semi": [
		["motore_sx", "motore", Vector3(-2.8, -1.0, -2.6)], ["motore_dx", "motore", Vector3(2.8, -1.0, -2.6)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -4.3)], ["abitacolo", "fusoliera", Vector3(0.0, 0.8, -2.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.8, 1.2)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.2, 5.8)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 10.8)], ["deriva", "deriva", Vector3(0.0, 2.4, 11.7)],
		["piano_sx", "piano_sx", Vector3(-2.3, 0.0, 12.0)], ["piano_dx", "piano_dx", Vector3(2.3, 0.0, 12.0)],
		["radice_sx", "ala_sx", Vector3(-3.6, -1.0, 0.9)], ["ala_sx", "ala_sx", Vector3(-9.0, -0.6, 0.9)], ["punta_sx", "ala_sx", Vector3(-13.3, -0.2, 1.2)],
		["radice_dx", "ala_dx", Vector3(3.6, -1.0, 0.9)], ["ala_dx", "ala_dx", Vector3(9.0, -0.6, 0.9)], ["punta_dx", "ala_dx", Vector3(13.3, -0.2, 1.2)]]},
	"g3m": {"leggeri": 9500, "motore_z": -99.0, "gondola": [2.92, 0.85, -1.21], "ala_x": 0.72, "ala_z": 3.79, "coda_z": 7.99, "stab_x": 0.6, "deriva_y": 0.2,
		"nodi": {"Timone": "piano_dx", "Timone_2": "piano_sx"}, "semi": [
		["motore_sx", "motore", Vector3(-2.92, -0.1, -1.8)], ["motore_dx", "motore", Vector3(2.92, -0.1, -1.8)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -3.9)], ["abitacolo", "fusoliera", Vector3(0.0, 0.5, -1.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.6, 1.5)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 5.3)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.1, 9.5)], ["deriva", "deriva", Vector3(0.0, 0.4, 9.5)],
		["piano_sx", "piano_sx", Vector3(-2.2, 0.25, 9.7)], ["piano_dx", "piano_dx", Vector3(2.2, 0.25, 9.7)],
		["radice_sx", "ala_sx", Vector3(-3.9, 0.1, 1.1)], ["ala_sx", "ala_sx", Vector3(-9.0, 0.65, 0.6)], ["punta_sx", "ala_sx", Vector3(-11.6, 0.95, 0.3)],
		["radice_dx", "ala_dx", Vector3(3.9, 0.1, 1.1)], ["ala_dx", "ala_dx", Vector3(9.0, 0.65, 0.6)], ["punta_dx", "ala_dx", Vector3(11.6, 0.95, 0.3)]]},
	"ki21": {"leggeri": 10000, "motore_z": -99.0, "gondola": [2.65, 0.9, -1.59], "ala_x": 0.84, "ala_z": 4.01, "coda_z": 7.41, "stab_x": 0.5, "deriva_y": 0.3, "semi": [
		["motore_sx", "motore", Vector3(-2.65, -0.8, -2.4)], ["motore_dx", "motore", Vector3(2.65, -0.8, -2.4)],
		["muso", "fusoliera", Vector3(0.0, -0.5, -4.2)], ["abitacolo", "fusoliera", Vector3(0.0, 0.3, -1.5)],
		["ventre", "fusoliera", Vector3(0.0, -1.2, 1.0)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.5, 4.8)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.5, 9.0)], ["deriva", "deriva", Vector3(0.0, 1.2, 9.3)],
		["piano_sx", "piano_sx", Vector3(-1.9, -0.25, 9.4)], ["piano_dx", "piano_dx", Vector3(1.9, -0.25, 9.4)],
		["radice_sx", "ala_sx", Vector3(-3.6, -0.6, 0.9)], ["ala_sx", "ala_sx", Vector3(-8.2, 0.0, 0.7)], ["punta_sx", "ala_sx", Vector3(-10.4, 0.25, 0.5)],
		["radice_dx", "ala_dx", Vector3(3.6, -0.6, 0.9)], ["ala_dx", "ala_dx", Vector3(8.2, 0.0, 0.7)], ["punta_dx", "ala_dx", Vector3(10.4, 0.25, 0.5)]]},
	"p40": {"leggeri": 12000, "motore_z": -0.85, "ala_x": 0.6, "ala_z": 2.4, "coda_z": 4.35, "stab_x": 0.25, "deriva_y": 0.4, "semi": [
		["motore_sx", "motore", Vector3(-0.35, -0.4, -1.7)], ["motore_dx", "motore", Vector3(0.35, -0.4, -1.7)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -0.2)], ["abitacolo", "fusoliera", Vector3(0.0, 0.4, 1.0)],
		["ventre", "fusoliera", Vector3(0.0, -0.7, 1.1)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 3.1)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 5.2)], ["deriva", "deriva", Vector3(0.0, 1.0, 5.4)],
		["piano_sx", "piano_sx", Vector3(-1.1, 0.4, 5.3)], ["piano_dx", "piano_dx", Vector3(1.1, 0.4, 5.3)],
		["radice_sx", "ala_sx", Vector3(-1.6, -0.6, 0.7)], ["ala_sx", "ala_sx", Vector3(-3.8, -0.4, 0.6)], ["punta_sx", "ala_sx", Vector3(-5.2, -0.2, 0.5)],
		["radice_dx", "ala_dx", Vector3(1.6, -0.6, 0.7)], ["ala_dx", "ala_dx", Vector3(3.8, -0.4, 0.6)], ["punta_dx", "ala_dx", Vector3(5.2, -0.2, 0.5)]]},
	"ki43": {"leggeri": 12000, "motore_z": -1.05, "ala_x": 0.6, "ala_z": 1.95, "coda_z": 4.75, "stab_x": 0.2, "deriva_y": 0.35, "semi": [
		["motore_sx", "motore", Vector3(-0.35, 0.0, -1.5)], ["motore_dx", "motore", Vector3(0.35, 0.0, -1.5)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.5)], ["abitacolo", "fusoliera", Vector3(0.0, 0.6, 0.8)],
		["ventre", "fusoliera", Vector3(0.0, -0.4, 0.6)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 3.2)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 5.5)], ["deriva", "deriva", Vector3(0.0, 0.9, 5.7)],
		["piano_sx", "piano_sx", Vector3(-1.1, 0.1, 5.7)], ["piano_dx", "piano_dx", Vector3(1.1, 0.1, 5.7)],
		["radice_sx", "ala_sx", Vector3(-1.6, -0.4, 0.4)], ["ala_sx", "ala_sx", Vector3(-3.6, -0.15, 0.4)], ["punta_sx", "ala_sx", Vector3(-4.9, 0.05, 0.4)],
		["radice_dx", "ala_dx", Vector3(1.6, -0.4, 0.4)], ["ala_dx", "ala_dx", Vector3(3.6, -0.15, 0.4)], ["punta_dx", "ala_dx", Vector3(4.9, 0.05, 0.4)]]},
	"p47": {"leggeri": 12000, "motore_z": -1.3, "ala_x": 0.75, "ala_z": 2.2, "coda_z": 4.8, "stab_x": 0.25, "deriva_y": 0.55, "semi": [
		["motore_sx", "motore", Vector3(-0.4, -0.16, -2.1)], ["motore_dx", "motore", Vector3(0.4, -0.16, -2.1)],
		["muso", "fusoliera", Vector3(0.0, -0.1, -0.5)], ["abitacolo", "fusoliera", Vector3(0.0, 0.7, 1.2)],
		["ventre", "fusoliera", Vector3(0.0, -0.8, 0.9)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.0, 3.4)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.1, 5.7)], ["deriva", "deriva", Vector3(0.0, 1.3, 6.0)],
		["piano_sx", "piano_sx", Vector3(-1.4, 0.35, 6.0)], ["piano_dx", "piano_dx", Vector3(1.4, 0.35, 6.0)],
		["radice_sx", "ala_sx", Vector3(-1.8, -0.4, 0.6)], ["ala_sx", "ala_sx", Vector3(-4.0, -0.2, 0.4)], ["punta_sx", "ala_sx", Vector3(-5.6, -0.05, 0.3)],
		["radice_dx", "ala_dx", Vector3(1.8, -0.4, 0.6)], ["ala_dx", "ala_dx", Vector3(4.0, -0.2, 0.4)], ["punta_dx", "ala_dx", Vector3(5.6, -0.05, 0.3)]]},
	"pby": {"leggeri": 9500, "motore_z": -99.0, "gondola": [2.1, 0.85, -1.0], "ala_x": 1.62, "ala_z": 3.3, "coda_z": 8.4, "stab_x": 0.4, "deriva_y": 0.3, "semi": [
		["motore_sx", "motore", Vector3(-2.1, 1.4, -1.9)], ["motore_dx", "motore", Vector3(2.1, 1.4, -1.9)],
		["muso", "fusoliera", Vector3(0.0, -0.9, -4.2)], ["abitacolo", "fusoliera", Vector3(0.0, 1.0, 0.6)],
		["ventre", "fusoliera", Vector3(0.0, -1.1, 0.4)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.6, 5.0)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 10.2)], ["deriva", "deriva", Vector3(0.0, 2.2, 11.3)],
		["piano_sx", "piano_sx", Vector3(-2.4, 1.45, 11.4)], ["piano_dx", "piano_dx", Vector3(2.4, 1.45, 11.4)],
		["radice_sx", "ala_sx", Vector3(-4.4, 1.2, 0.8)], ["ala_sx", "ala_sx", Vector3(-9.2, 1.4, 0.8)], ["punta_sx", "ala_sx", Vector3(-14.0, 1.5, 0.8)],
		["radice_dx", "ala_dx", Vector3(4.4, 1.2, 0.8)], ["ala_dx", "ala_dx", Vector3(9.2, 1.4, 0.8)], ["punta_dx", "ala_dx", Vector3(14.0, 1.5, 0.8)]]},
	"b6n": {"leggeri": 12000, "motore_z": -1.4, "ala_x": 0.8, "ala_z": 2.4, "coda_z": 5.3, "stab_x": 0.35, "deriva_y": 0.3, "semi": [
		["motore_sx", "motore", Vector3(-0.45, 0.1, -2.2)], ["motore_dx", "motore", Vector3(0.45, 0.1, -2.2)],
		["muso", "fusoliera", Vector3(0.0, 0.2, -0.8)], ["abitacolo", "fusoliera", Vector3(0.0, 0.8, 0.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.5, 0.9)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 3.8)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.3, 6.2)], ["deriva", "deriva", Vector3(0.0, 0.9, 6.6)],
		["piano_sx", "piano_sx", Vector3(-1.4, -0.1, 6.6)], ["piano_dx", "piano_dx", Vector3(1.4, -0.1, 6.6)],
		["radice_sx", "ala_sx", Vector3(-2.4, -0.25, 0.6)], ["ala_sx", "ala_sx", Vector3(-5.3, 0.05, 0.5)], ["punta_sx", "ala_sx", Vector3(-6.9, 0.25, 0.4)],
		["radice_dx", "ala_dx", Vector3(2.4, -0.25, 0.6)], ["ala_dx", "ala_dx", Vector3(5.3, 0.05, 0.5)], ["punta_dx", "ala_dx", Vector3(6.9, 0.25, 0.4)]]},
	"d4y": {"leggeri": 12000, "motore_z": -1.0, "ala_x": 0.56, "ala_z": 2.0, "coda_z": 4.6, "stab_x": 0.3, "deriva_y": 0.55, "semi": [
		["motore_sx", "motore", Vector3(-0.3, 0.0, -1.8)], ["motore_dx", "motore", Vector3(0.3, 0.0, -1.8)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.5)], ["abitacolo", "fusoliera", Vector3(0.0, 0.8, 0.9)],
		["ventre", "fusoliera", Vector3(0.0, -0.5, 0.8)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, 0.1, 3.4)],
		["tronco_di_coda", "coda", Vector3(0.0, 0.0, 5.7)], ["deriva", "deriva", Vector3(0.0, 1.1, 6.0)],
		["piano_sx", "piano_sx", Vector3(-1.3, 0.3, 5.9)], ["piano_dx", "piano_dx", Vector3(1.3, 0.3, 5.9)],
		["radice_sx", "ala_sx", Vector3(-1.8, -0.2, 0.4)], ["ala_sx", "ala_sx", Vector3(-4.1, -0.05, 0.3)], ["punta_sx", "ala_sx", Vector3(-5.3, 0.02, 0.2)],
		["radice_dx", "ala_dx", Vector3(1.8, -0.2, 0.4)], ["ala_dx", "ala_dx", Vector3(4.1, -0.05, 0.3)], ["punta_dx", "ala_dx", Vector3(5.3, 0.02, 0.2)]]},
	"a5m": {"leggeri": 12000, "motore_z": -0.75, "ala_x": 0.5, "ala_z": 1.7, "coda_z": 3.95, "stab_x": 0.25, "deriva_y": 0.3, "semi": [
		["motore_sx", "motore", Vector3(-0.35, 0.0, -1.2)], ["motore_dx", "motore", Vector3(0.35, 0.0, -1.2)],
		["muso", "fusoliera", Vector3(0.0, 0.1, -0.3)], ["abitacolo", "fusoliera", Vector3(0.0, 0.5, 0.8)],
		["ventre", "fusoliera", Vector3(0.0, -0.5, 0.6)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 2.8)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.2, 4.7)], ["deriva", "deriva", Vector3(0.0, 0.7, 5.0)],
		["piano_sx", "piano_sx", Vector3(-1.0, -0.2, 5.0)], ["piano_dx", "piano_dx", Vector3(1.0, -0.2, 5.0)],
		["radice_sx", "ala_sx", Vector3(-1.6, -0.45, 0.3)], ["ala_sx", "ala_sx", Vector3(-3.8, -0.15, 0.2)], ["punta_sx", "ala_sx", Vector3(-5.0, 0.05, 0.2)],
		["radice_dx", "ala_dx", Vector3(1.6, -0.45, 0.3)], ["ala_dx", "ala_dx", Vector3(3.8, -0.15, 0.2)], ["punta_dx", "ala_dx", Vector3(5.0, 0.05, 0.2)]]},
	"b26": {"leggeri": 11000, "motore_z": -99.0, "gondola": [3.35, 0.85, -1.2], "ala_x": 1.1, "ala_z": 3.0, "coda_z": 6.3, "stab_x": 0.8, "deriva_y": 1.15, "semi": [
		["motore_sx", "motore", Vector3(-3.35, 0.25, -2.2)], ["motore_dx", "motore", Vector3(3.35, 0.25, -2.2)],
		["muso", "fusoliera", Vector3(0.0, -0.2, -5.4)], ["abitacolo", "fusoliera", Vector3(0.0, 0.6, -3.2)],
		["ventre", "fusoliera", Vector3(0.0, -0.9, 0.4)], ["fusoliera_dietro", "fusoliera", Vector3(0.0, -0.1, 4.3)],
		["tronco_di_coda", "coda", Vector3(0.0, -0.1, 8.0)], ["deriva", "deriva", Vector3(0.0, 2.2, 8.0)],
		["piano_sx", "piano_sx", Vector3(-2.4, 0.95, 8.6)], ["piano_dx", "piano_dx", Vector3(2.4, 0.95, 8.6)],
		["radice_sx", "ala_sx", Vector3(-3.4, 0.1, 1.0)], ["ala_sx", "ala_sx", Vector3(-7.0, 0.45, 0.6)], ["punta_sx", "ala_sx", Vector3(-9.3, 0.55, 0.7)],
		["radice_dx", "ala_dx", Vector3(3.4, 0.1, 1.0)], ["ala_dx", "ala_dx", Vector3(7.0, 0.45, 0.6)], ["punta_dx", "ala_dx", Vector3(9.3, 0.55, 0.7)]]},
}


## la superficie che si sta tagliando: vertici e, per ogni triangolo, il nodo del modello da cui viene
class Pelle:
	extends RefCounted
	var pos: PackedVector3Array = []
	var norm: PackedVector3Array = []
	var tang: PackedFloat32Array = []
	var uv: PackedVector2Array = []
	var indici: PackedInt32Array = []
	var nodo: PackedInt32Array = []       ## per triangolo


var _rumore: FastNoiseLite = FastNoiseLite.new()
var _nodi: PackedStringArray = []


func _init() -> void:
	_rumore.seed = SEME
	_rumore.frequency = 1.0
	_rumore.fractal_octaves = 3
	DirAccess.make_dir_recursive_absolute(USCITA)
	var scelti: PackedStringArray = OS.get_cmdline_user_args()
	for id: String in RICETTE:
		if scelti.is_empty() or scelti.has(id):
			var lato: float = RICETTE[id].get("lato", LATO)          # i quadrimotori sono il doppio dei caccia: pezzi più grandi, non più pezzi
			_salva(id, _suddividi(_leggi(id, false), lato), "")
			_salva(id, _suddividi(_leggi(id, true), LATO_LEGGERO * lato / LATO), "_telefono")
	quit()


## tutte le parti del modello in una pelle sola, coi punti nel riferimento dell'aereo
func _leggi(id: String, leggera: bool) -> Pelle:
	var scena: Node = (load(via(id)) as PackedScene).instantiate()
	var tutti: int = 0
	var parti: Array[MeshInstance3D] = []
	for n: Node in scena.find_children("*", "MeshInstance3D", true, false):
		var nome: String = n.name
		if DA_SOLI.has(nome) or nome in DENTRO or nome.begins_with("Canne_") or nome.ends_with("_ferro") or (nome.begins_with("Vano") and nome != "Vano_fondo"):   # torrette e portelli del vano: pelle anche loro
			parti.append(n as MeshInstance3D)
			tutti += (n as MeshInstance3D).mesh.surface_get_array_index_len(0) / 3
	_nodi.clear()
	var p: Pelle = Pelle.new()
	for mi: MeshInstance3D in parti:
		var t: Transform3D = _posa(mi, scena)
		var giro: Basis = t.basis.orthonormalized()
		var a: Array = mi.mesh.surface_get_arrays(0)
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if leggera:
			ind = _riduci(a, ind.size() / 3 * int(RICETTE[id].get("leggeri", LEGGERI)) / tutti)
		var base: int = p.pos.size()
		var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for i: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			p.pos.append(t * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
			p.norm.append((giro * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			p.uv.append(a[Mesh.ARRAY_TEX_UV][i])
			var v: Vector3 = giro * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])
			p.tang.append_array([v.x, v.y, v.z, tg[i * 4 + 3]])
		for i: int in ind:
			p.indici.append(base + i)
		for f: int in ind.size() / 3:
			p.nodo.append(_nodi.size())
		_nodi.append(mi.name)
	scena.free()
	return p


static func via(id: String) -> String:
	return "res://mezzi/aerei/%s/%s.glb" % [id, id]


static func _posa(n: Node3D, radice: Node) -> Transform3D:
	var t: Transform3D = n.transform
	var p: Node = n.get_parent()
	while p != radice:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## il livello di dettaglio di Godot (meshoptimizer) più vicino ai triangoli voluti, senza scendere sotto
func _riduci(a: Array, voluti: int) -> PackedInt32Array:
	var im: ImporterMesh = ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(180.0, 180.0, [])
	var meglio: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i: int in im.get_surface_lod_count(0):
		var ind: PackedInt32Array = im.get_surface_lod_indices(0, i)
		if ind.size() / 3 >= voluti * 0.8 and ind.size() < meglio.size():
			meglio = ind
	return _senza_minuterie(a[Mesh.ARRAY_VERTEX], meglio, voluti) if meglio.size() / 3 > voluti * 1.5 else meglio


## un aereo fatto di centinaia di pezzetti (centine della cabina, strumenti, viti del motore) non scende: ogni pezzetto tiene i suoi triangoli.
## Nei rottami sul telefono non si vedono: via i pezzi staccati più piccoli, cominciando dai minimi, finché si arriva al numero voluto. Mai uno più lungo di mezzo metro
static func _senza_minuterie(punti: PackedVector3Array, ind: PackedInt32Array, voluti: int) -> PackedInt32Array:
	var primo: Dictionary[Vector3i, int] = {}
	var capo: PackedInt32Array = []
	for i: int in punti.size():
		capo.append(primo.get_or_add(Vector3i((punti[i] * 5000.0).round()), i))
	var trova: Callable = func(i: int) -> int:
		while capo[i] != i:
			capo[i] = capo[capo[i]]
			i = capo[i]
		return i
	for f: int in ind.size() / 3:
		var r: int = trova.call(ind[f * 3])
		capo[trova.call(ind[f * 3 + 1])] = r
		capo[trova.call(ind[f * 3 + 2])] = r
	var quanti: Dictionary[int, int] = {}
	var scatole: Dictionary[int, AABB] = {}
	for f: int in ind.size() / 3:
		var r: int = trova.call(ind[f * 3])
		quanti[r] = quanti.get(r, 0) + 1
		for c: int in 3:
			scatole[r] = scatole.get(r, AABB(punti[ind[f * 3 + c]], Vector3.ZERO)).expand(punti[ind[f * 3 + c]])
	var pezzi: Array[int] = quanti.keys()
	pezzi.sort_custom(func(x: int, y: int) -> bool: return scatole[x].get_longest_axis_size() < scatole[y].get_longest_axis_size())
	var restano: int = ind.size() / 3
	var via_questi: Dictionary[int, bool] = {}
	for r: int in pezzi:
		if restano <= voluti or scatole[r].get_longest_axis_size() > 0.5:
			break
		via_questi[r] = true
		restano -= quanti[r]
	var fuori: PackedInt32Array = []
	for f: int in ind.size() / 3:
		if not via_questi.has(trova.call(ind[f * 3])):
			fuori.append_array(ind.slice(f * 3, f * 3 + 3))
	return fuori


## divide a metà gli spigoli più lunghi di `lato`: la stessa scelta per i due triangoli che li condividono, quindi niente fessure
func _suddividi(p: Pelle, lato: float) -> Pelle:
	for giro: int in 6:
		var medi: Dictionary[Vector2i, int] = {}
		var nuovi: PackedInt32Array = []
		var nodi: PackedInt32Array = []
		for f: int in p.indici.size() / 3:
			var v: Array[int] = [p.indici[f * 3], p.indici[f * 3 + 1], p.indici[f * 3 + 2]]
			var m: Array[int] = [-1, -1, -1]      # il punto di mezzo dello spigolo c -> c+1
			var quanti: int = 0
			for c: int in 3:
				var q: int = v[c]
				var r: int = v[(c + 1) % 3]
				if p.pos[q].distance_to(p.pos[r]) > lato:
					m[c] = _mezzo(p, medi, q, r)
					quanti += 1
			var prima: int = nuovi.size()
			if quanti == 0:
				nuovi.append_array(v)
			elif quanti == 3:
				nuovi.append_array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]])
			else:
				# si gira il triangolo in modo che il primo spigolo diviso sia 0 (e l'eventuale secondo 1)
				var s: int = 0
				while not (m[s] >= 0 and (quanti == 1 or m[(s + 1) % 3] >= 0)):
					s += 1
				var x: int = v[s]
				var y: int = v[(s + 1) % 3]
				var z: int = v[(s + 2) % 3]
				var d: int = m[s]
				var e: int = m[(s + 1) % 3]
				nuovi.append_array([x, d, z, d, y, z] if quanti == 1 else [d, y, e, x, d, e, x, e, z])
			for k: int in (nuovi.size() - prima) / 3:
				nodi.append(p.nodo[f])
		p.indici = nuovi
		p.nodo = nodi
		if medi.is_empty():
			break
	return p


static func _mezzo(p: Pelle, medi: Dictionary[Vector2i, int], q: int, r: int) -> int:
	var k: Vector2i = Vector2i(mini(q, r), maxi(q, r))
	if not medi.has(k):
		medi[k] = p.pos.size()
		p.pos.append((p.pos[q] + p.pos[r]) * 0.5)
		var n: Vector3 = p.norm[q] + p.norm[r]
		p.norm.append(n.normalized() if n.length_squared() > 0.01 else p.norm[q])
		p.uv.append((p.uv[q] + p.uv[r]) * 0.5)
		var t: Vector3 = Vector3(p.tang[q * 4] + p.tang[r * 4], p.tang[q * 4 + 1] + p.tang[r * 4 + 1], p.tang[q * 4 + 2] + p.tang[r * 4 + 2]).normalized()
		p.tang.append_array([t.x, t.y, t.z, p.tang[q * 4 + 3]])
	return medi[k]


## tre numeri fra -1 e 1 che cambiano piano nello spazio: rendono frastagliato ogni confine
func _tremo(c: Vector3, passo: float) -> Vector3:
	return Vector3(_rumore.get_noise_3dv(c * passo), _rumore.get_noise_3dv(c * passo + Vector3(31.0, 0.0, 0.0)), _rumore.get_noise_3dv(c * passo + Vector3(0.0, 57.0, 0.0)))


func _parte(r: Dictionary, c: Vector3) -> String:
	var q: Vector3 = c + _tremo(c, 0.9) * 0.3
	if r.has("canard_z"):                 # J7W: motore dietro (da «motore_z» in poi), piani di quota davanti, derive sulle ali
		if absf(q.x) > float(r["ala_x"]) and q.z > float(r["ala_z"]):
			return "ala_sx" if c.x < 0.0 else "ala_dx"
		if absf(q.x) > float(r["stab_x"]) and q.z < float(r["canard_z"]):
			return "piano_sx" if c.x < 0.0 else "piano_dx"
		if q.z > float(r["coda_z"]):
			return "coda"
		return "motore" if q.z > float(r["motore_z"]) else "fusoliera"
	if q.z < float(r["motore_z"]):
		return "motore"
	if r.has("gondola") and absf(absf(q.x) - float(r["gondola"][0])) < float(r["gondola"][1]) and q.z < float(r["gondola"][2]):
		return "motore"
	if q.z < float(r["ala_z"]) and absf(q.x) > float(r["ala_x"]):
		return "ala_sx" if c.x < 0.0 else "ala_dx"
	if q.z > float(r["coda_z"]):
		if absf(q.x) > float(r["stab_x"]):
			return "piano_sx" if c.x < 0.0 else "piano_dx"
		return "deriva" if q.y > float(r["deriva_y"]) else "coda"
	return "fusoliera"


## a quale pezzo va ogni triangolo; riempie `nomi`
func _assegna(id: String, p: Pelle, centri: PackedVector3Array, nomi: PackedStringArray) -> PackedInt32Array:
	var ricetta: Dictionary = RICETTE[id]
	var semi: Array = ricetta["semi"]
	for s: Array in semi:
		nomi.append(s[0])
	nomi.append_array(["alettone_sx", "alettone_dx", "timone", "equilibratore_sx", "equilibratore_dx", "elica"])
	var di_chi: PackedInt32Array = []
	for f: int in centri.size():
		var nodo: String = _nodi[p.nodo[f]]
		var suo_di_ricetta: String = (ricetta.get("nodi", {}) as Dictionary).get(nodo, "")
		if DA_SOLI.has(nodo) or suo_di_ricetta != "":
			var suo: String = suo_di_ricetta if suo_di_ricetta != "" else DA_SOLI[nodo]
			if suo == "equilibratore":
				suo += "_sx" if centri[f].x < 0.0 else "_dx"
			di_chi.append(nomi.find(suo))
			continue
		var parte: String = _parte(ricetta, centri[f])
		var j: Vector3 = _tremo(centri[f] + Vector3(0.0, 0.0, 77.0), 1.4) * 0.55
		var meglio: int = -1
		var vicino: float = INF
		for s: int in semi.size():
			if semi[s][1] != parte:
				continue
			var v: Vector3 = centri[f] + j - (semi[s][2] as Vector3)
			if parte.begins_with("ala"):
				v.z *= 0.35     # la corda resta intera: i pezzi d'ala si riconoscono
			if v.length_squared() < vicino:
				vicino = v.length_squared()
				meglio = s
		di_chi.append(meglio)
	return di_chi


static func _spigolo(a: Vector3, b: Vector3) -> Array[Vector3i]:
	var u: Vector3i = Vector3i((a * 2000.0).round())
	var v: Vector3i = Vector3i((b * 2000.0).round())
	if v < u:
		return [v, u]
	return [u, v]


func _salva(id: String, p: Pelle, fine: String) -> void:
	var centri: PackedVector3Array = []
	var aree: PackedFloat32Array = []
	for f: int in p.indici.size() / 3:
		var x: Vector3 = p.pos[p.indici[f * 3]]
		var y: Vector3 = p.pos[p.indici[f * 3 + 1]]
		var z: Vector3 = p.pos[p.indici[f * 3 + 2]]
		centri.append((x + y + z) / 3.0)
		aree.append((y - x).cross(z - x).length() * 0.5 + 1.0e-6)
	var nomi: PackedStringArray = []
	var di_chi: PackedInt32Array = _assegna(id, p, centri, nomi)

	# perno (baricentro pesato con le aree) e raggio di ogni pezzo
	var perni: PackedVector3Array = []
	var pesi: PackedFloat32Array = []
	var raggi: PackedFloat32Array = []
	perni.resize(nomi.size())
	pesi.resize(nomi.size())
	raggi.resize(nomi.size())
	for f: int in di_chi.size():
		perni[di_chi[f]] += centri[f] * aree[f]
		pesi[di_chi[f]] += aree[f]
	for s: int in nomi.size():
		perni[s] /= maxf(pesi[s], 1.0e-6)
	for f: int in di_chi.size():
		raggi[di_chi[f]] = maxf(raggi[di_chi[f]], centri[f].distance_to(perni[di_chi[f]]))

	# chi sta di qua e di là da ogni spigolo
	var spigoli: Dictionary = {}
	for f: int in di_chi.size():
		for c: int in 3:
			var chiave: Array[Vector3i] = _spigolo(p.pos[p.indici[f * 3 + c]], p.pos[p.indici[f * 3 + (c + 1) % 3]])
			if not spigoli.has(chiave):
				spigoli[chiave] = PackedInt32Array()
			if not (spigoli[chiave] as PackedInt32Array).has(di_chi[f]):
				spigoli[chiave].append(di_chi[f])

	# la maglia unica: i vertici di confine si sdoppiano (uno per pezzo, e per triangolo dove c'è il taglio)
	var m: ArrayMesh = _maglia(p, di_chi, spigoli, perni, raggi)
	m.set_meta("nomi", nomi)
	m.set_meta("perni", perni)
	m.set_meta("raggi", raggi)
	m.set_meta("modello", FileAccess.get_sha256(via(id)))
	var dove: String = USCITA + id + fine + ".res"
	var esito: int = ResourceSaver.save(m, dove, ResourceSaver.FLAG_COMPRESS)
	var conta: PackedStringArray = []
	for s: int in nomi.size():
		conta.append("%s %d" % [nomi[s], di_chi.count(s)])
	print("%s: %d triangoli, %d vertici, %d KB, esito %d\n   %s" % [dove, m.surface_get_array_index_len(0) / 3, m.surface_get_array_len(0),
		FileAccess.get_file_as_bytes(dove).size() / 1024, esito, ", ".join(conta)])


func _maglia(p: Pelle, di_chi: PackedInt32Array, spigoli: Dictionary, perni: PackedVector3Array, raggi: PackedFloat32Array) -> ArrayMesh:
	var q: Pelle = Pelle.new()
	var c0: PackedFloat32Array = []
	var c1: PackedFloat32Array = []
	var fatti: Dictionary[Vector2i, int] = {}
	for f: int in di_chi.size():
		var mio: int = di_chi[f]
		var codici: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      # per vertice: i tre lati
		var sul_taglio: bool = false
		for c: int in 3:
			var x: Vector3 = p.pos[p.indici[f * 3 + c]]
			var y: Vector3 = p.pos[p.indici[f * 3 + (c + 1) % 3]]
			for altro: int in spigoli[_spigolo(x, y)]:
				if altro == mio:
					continue
				sul_taglio = true
				var z: Vector3 = p.pos[p.indici[f * 3 + (c + 2) % 3]]
				var alto: float = (z - x).cross(y - x).length() / maxf(x.distance_to(y), 1.0e-5)
				for k: int in 3:
					codici[k][c] = 16.0 * float(altro + 1) + 4.0 + (minf(alto, 8.0) if k == (c + 2) % 3 else 0.0)
				break
		for c: int in 3:
			var i: int = p.indici[f * 3 + c]
			var chiave: Vector2i = Vector2i(i, mio)
			if not sul_taglio and fatti.has(chiave):
				q.indici.append(fatti[chiave])
				continue
			if not sul_taglio:
				fatti[chiave] = q.pos.size()
			q.indici.append(q.pos.size())
			q.pos.append(p.pos[i])
			q.norm.append(p.norm[i])
			q.uv.append(p.uv[i])
			for k: int in 4:
				q.tang.append(p.tang[i * 4 + k])
			c0.append_array([perni[mio].x, perni[mio].y, perni[mio].z, float(mio)])
			c1.append_array([codici[c].x, codici[c].y, codici[c].z, raggi[mio]])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = q.pos
	a[Mesh.ARRAY_NORMAL] = q.norm
	a[Mesh.ARRAY_TANGENT] = q.tang
	a[Mesh.ARRAY_TEX_UV] = q.uv
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_INDEX] = q.indici
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {},
		(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	return m
