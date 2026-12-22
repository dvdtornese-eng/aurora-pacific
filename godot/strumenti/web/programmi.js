// Per ogni materiale Godot 4.8 (renderer Compatibility) prepara subito quattro programmi della scheda grafica con le opzioni di
// partenza, e poi al momento di disegnare ne prepara un quinto con le opzioni vere. I primi quattro qui non si usano MAI: le opzioni di
// partenza non dicono niente della luce precalcolata, mentre chi disegna sceglie sempre una fra DISABLE_LIGHTMAP, USE_LIGHTMAP e
// USE_LIGHTMAP_CAPTURE (_initialize_version in shader_gles3.cpp, _render_list_template in rasterizer_scene_gles3.cpp).
// Erano 104 programmi su 186, due terzi di tutto il testo da compilare: qui diventano programmi vuoti, pronti in un attimo.
// Va caricato prima del motore. prova-web.mjs controlla che nessun programma vuoto venga mai usato per disegnare.
// Se si cambia versione di Godot: rileggere quelle due funzioni.
(function () {
	'use strict';
	const VUOTO = '#version 300 es\nprecision highp float;\nvoid main() {}\n';
	const DI_PARTENZA = ['DISABLE_REFLECTION_PROBE', 'USE_RADIANCE_MAP', 'BASE_PASS', 'APPLY_TONEMAPPING'];
	const DI_CHI_DISEGNA = ['DISABLE_LIGHTMAP', 'USE_LIGHTMAP', 'USE_LIGHTMAP_CAPTURE'];
	const tipo = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
	if (!tipo) return;
	const scrivi = tipo.shaderSource;
	tipo.shaderSource = function (pezzo, testo) {
		const testa = testo.slice(0, 4000);      // le opzioni stanno in cima, il resto sono più di centomila caratteri
		const ha = (opzione) => testa.includes('#define ' + opzione + '\n');
		return scrivi.call(this, pezzo, DI_PARTENZA.every(ha) && !DI_CHI_DISEGNA.some(ha) ? VUOTO : testo);
	};
})();
