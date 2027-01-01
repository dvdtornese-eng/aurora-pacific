class_name Nitido
extends RefCounted
## L'aereo di chi gioca visto da dietro, nel browser: il 3D è a 0,75 e le sue mappe risultano una misura più molli (30/12, contro una
## foto a pixel pieni). La vernice le legge un gradino più fitte (`nitido` in vernice.gdshader), senza un pixel in più da disegnare.
## Il materiale è uno per tipo di mezzo: lo si scrive a ogni partita, anche a 0, così non resta da quella di prima.

const ATOLLO: float = 0.5
const VERNICE: Shader = preload("res://mezzi/materiali/vernice.gdshader")


## per ora solo la Battaglia aperta, solo il browser e non sul telefono: le altre passano dopo il sì di chi dirige (docs/art-direction/VERTICAL-SLICE.md)
static func quanto(missione: Dictionary, profilo: ProfiloGrafico) -> float:
	return ATOLLO if profilo.nome == &"web" and not Schermo.e_telefono() and str(missione.get("id", "")) == "atollo" else 0.0


static func metti(vista: Node, valore: float) -> void:
	for n: Node in vista.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		for i: int in (m.mesh.get_surface_count() if m.mesh != null else 0):
			var mat: ShaderMaterial = m.get_active_material(i) as ShaderMaterial
			if mat != null and mat.shader == VERNICE:
				mat.set_shader_parameter(&"nitido", valore)
