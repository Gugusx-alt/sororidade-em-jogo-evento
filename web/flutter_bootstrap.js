{{flutter_js}}
{{flutter_build_config}}

// Carrega o app sem o service worker do Flutter (que está obsoleto).
// O service worker guardava o site no navegador e fazia a versão antiga
// continuar aparecendo depois de um deploy novo. Aqui ele é removido de quem
// já tinha aberto o site, junto com o cache, e o app é carregado direto.
(async () => {
  try {
    if ('serviceWorker' in navigator) {
      const registros = await navigator.serviceWorker.getRegistrations();
      await Promise.all(registros.map((r) => r.unregister()));
      if (window.caches) {
        const chaves = await caches.keys();
        await Promise.all(chaves.map((k) => caches.delete(k)));
      }
      // Recarrega uma vez para a página sair do controle do service worker antigo.
      if (navigator.serviceWorker.controller && !sessionStorage.getItem('sw-removido')) {
        sessionStorage.setItem('sw-removido', '1');
        location.reload();
        return;
      }
    }
  } catch (e) {
    console.warn('Não foi possível limpar o service worker antigo:', e);
  }
  _flutter.loader.load();
})();
