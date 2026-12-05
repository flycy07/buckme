// Bundles server/worker.js (with @freebuff/auth) into the single file the
// site deploys: site/worker.js.
import { build } from 'esbuild';

await build({
  entryPoints: ['worker.js'],
  bundle: true,
  format: 'esm',
  target: 'es2022',
  outfile: '../site/worker.js',
  platform: 'neutral',
  mainFields: ['module', 'main'],
  conditions: ['workerd', 'worker', 'browser'],
  logLevel: 'info',
});
