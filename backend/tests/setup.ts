import { loadTestEnv } from './helpers/env';

// Se ejecuta en cada worker antes de importar la app (env.ts lee process.env al cargarse).
loadTestEnv();
