// Keeps the saved games of the browser version: in this browser, and with the
// player's account where Claude offers the page a place for data. Every value
// carries the time it was written, and the newest one counts.
window.gameSaves = (() => {
  const prefix = 'animal-fusion/';
  const patience = 8000; // How long the game waits for the account at the start.
  const pause = 10000; // Between two rounds of sending.

  const values = new Map(); // key -> {v: JSON text or null once removed, t: time}
  const unsent = new Set();
  let inBrowser = true;
  let shelf = null; // The player's own collection, once it has been read.
  let sending = null;
  let timer = 0;

  function keep(key) {
    try {
      localStorage.setItem(prefix + key, JSON.stringify(values.get(key)));
    } catch {
      inBrowser = false;
    }
  }

  function readBrowser() {
    try {
      for (let i = 0; i < localStorage.length; i++) {
        const name = localStorage.key(i);
        if (!name.startsWith(prefix)) continue;
        try {
          values.set(name.slice(prefix.length), JSON.parse(localStorage.getItem(name)));
        } catch {}
      }
      localStorage.setItem(prefix, '');
      localStorage.removeItem(prefix);
    } catch {
      inBrowser = false;
    }
  }

  async function openShelf() {
    const [db, user] = await Promise.all([window.claude?.use?.('db'), window.claude?.use?.('user')]);
    const id = db && user && await user.id();
    return id ? db.collection('data/users/' + id) : null;
  }

  // What the account holds, as [key, {v, t}]. An answer out of a cache may be
  // old, and sending ours over what is newer there would lose a game.
  async function read(from) {
    for (let tries = 0; ; tries++) {
      const found = await from.get();
      if (!found.metadata.fromCache) return found.docs.map(d => [d.id.replace(':', '/'), d.data()]);
      if (tries === 5) throw new Error('only an old copy of the saves');
      await new Promise(done => setTimeout(done, 1500));
    }
  }

  // Takes over what is newer in the account than in [than]; says if there was any.
  function take(found, than) {
    let news = false;
    for (const [key, value] of found) {
      if (typeof value?.t !== 'number' || value.t <= (than.get(key) ?? 0)) continue;
      values.set(key, {v: value.v, t: value.t});
      unsent.delete(key);
      keep(key);
      news = true;
    }
    return news;
  }

  const times = () => new Map([...values].map(([key, value]) => [key, value.t]));

  function send() {
    clearTimeout(timer);
    timer = 0;
    if (!shelf || sending || !unsent.size) return;
    sending = (async () => {
      while (unsent.size) {
        const [key] = unsent;
        unsent.delete(key);
        try {
          await shelf.doc(key.replace('/', ':')).set({...values.get(key)});
        } catch (error) {
          if (error?.code === 'unavailable' || error?.code === 'resource_exhausted') {
            unsent.add(key);
            break;
          }
          console.warn('Not kept in the account:', key, error);
        }
      }
    })().finally(() => {
      sending = null;
      if (unsent.size) later();
    });
  }

  function later() {
    timer ||= setTimeout(send, pause);
  }

  // Another device may have played on while this page was out of sight.
  let hiddenAt = 0;
  document.addEventListener('visibilitychange', async () => {
    if (document.hidden) {
      hiddenAt = Date.now();
      // The game writes its last changes when it hears that it is hidden.
      setTimeout(send);
    } else if (shelf && Date.now() - hiddenAt > 20000) {
      try {
        if (take(await read(shelf), times())) location.reload();
      } catch {}
    }
  });
  addEventListener('pagehide', send);

  return {
    // Resolves to JSON: {values: {key: value}, kept: whether they will last}.
    async load() {
      readBrowser();
      const start = times();
      let begun = false;
      const account = (async () => {
        const mine = await openShelf();
        if (!mine) return;
        const found = await read(mine);
        const news = take(found, start);
        // The game is already running on something older: begin again.
        if (news && begun) return location.reload();
        const there = new Map(found.map(([key, value]) => [key, value?.t ?? 0]));
        for (const [key, value] of values) if (value.t > (there.get(key) ?? 0)) unsent.add(key);
        shelf = mine;
        later();
      })().catch(error => console.warn('No saves from the account:', error));
      await Promise.race([account, new Promise(done => setTimeout(done, patience))]);
      begun = true;
      const all = {};
      for (const [key, {v}] of values) if (v !== null) all[key] = JSON.parse(v);
      return JSON.stringify({values: all, kept: inBrowser || shelf !== null});
    },

    // Writes [json] under [key], or removes it if that is null.
    set(key, json) {
      json ??= null;
      if (values.get(key)?.v === json) return;
      values.set(key, {v: json, t: Date.now()});
      keep(key);
      unsent.add(key);
      if (shelf) later();
    },
  };
})();
