// Aurora Squadron: Pacific 1942 — il lettore dei modelli .glb, con il decodificatore meshopt (16/12, caricamento più veloce).
// La compilazione (strumenti/plugin-meshopt.mjs) comprime la geometria dei modelli: file più piccoli da scaricare, stessi
// triangoli. Qui ogni GLTFLoader nasce con il decodificatore; i file non compressi (in prova, `npm run dev`) si leggono uguale.
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/addons/libs/meshopt_decoder.module.js';

export const nuovoLoader = () => new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
