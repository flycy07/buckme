{{flutter_js}}
{{flutter_build_config}}

// Nessun service worker: questa build viene servita come anteprima/web app
// sempre aggiornata, senza copie in cache della versione precedente.
_flutter.loader.load({
  serviceWorkerSettings: null,
});
