{{flutter_js}}
{{flutter_build_config}}
{
  const bar = document.querySelector('#bar i'), note = document.getElementById('note');
  const at = percent => { bar.style.width = percent + '%'; };
  const failed = error => {
    console.error(error);
    note.textContent = 'เปิดเกมไม่ได้ ลองโหลดหน้านี้ใหม่';
  };
  addEventListener('flutter-first-frame', () => document.getElementById('start').remove());

  at(15);
  _flutter.loader.load({
    config: {canvasKitBaseUrl: 'canvaskit/'},
    onEntrypointLoaded: async initializer => {
      try {
        at(50);
        const app = await initializer.initializeEngine();
        at(90);
        note.textContent = 'กำลังโหลดเกมที่เซฟไว้';
        await app.runApp();
      } catch (error) {
        failed(error);
      }
    },
  }).catch(failed);
}
