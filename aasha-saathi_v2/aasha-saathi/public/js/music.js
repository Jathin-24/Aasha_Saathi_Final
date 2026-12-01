// Voice-triggered music: embeds YouTube in-app when a YouTube Data API key is set, otherwise opens YouTube / YouTube Music / Spotify.
const ANDROID = /Android/i.test(navigator.userAgent);
const web = { youtube: q => `https://www.youtube.com/results?search_query=${q}`, ytmusic: q => `https://music.youtube.com/search?q=${q}`, spotify: q => `https://open.spotify.com/search/${q}` };
const pkg = { youtube: 'com.google.android.youtube', ytmusic: 'com.google.android.apps.youtube.music', spotify: 'com.spotify.music' };
export function appUrl(app, query) {
  const q = encodeURIComponent(query);
  if (!ANDROID) return web[app](q);
  if (app === 'spotify') return `intent://search/${q}#Intent;scheme=spotify;package=${pkg.spotify};S.browser_fallback_url=${encodeURIComponent(web.spotify(q))};end`;
  const u = new URL(web[app](q)); return `intent://${u.host}${u.pathname}${u.search}#Intent;scheme=https;package=${pkg[app]};S.browser_fallback_url=${encodeURIComponent(web[app](q))};end`;
}
export async function playMusic(query, app, hasKey, el) {
  stopMusic(el);
  if (hasKey && app !== 'spotify') {
    try {
      const r = await fetch('/api/music?q=' + encodeURIComponent(query)); if (r.ok) {
        const { videoId, title } = await r.json();
        el.innerHTML = `<iframe width="100%" height="200" src="https://www.youtube.com/embed/${videoId}?autoplay=1&playsinline=1" allow="autoplay; encrypted-media" allowfullscreen></iframe><div class="ptitle">${title.replace(/</g, '&lt;')}</div>`;
        return { mode: 'embed', title };
      }
    } catch {}
  }
  const url = appUrl(app, query);
  el.innerHTML = `<a class="playbtn" href="${url}" target="_blank" rel="noopener">▶ ${{ youtube: 'YouTube', ytmusic: 'YouTube Music', spotify: 'Spotify' }[app]}: ${query.replace(/</g, '&lt;')}</a>`;
  try { window.open(url, '_blank'); } catch {} // may be blocked outside a user gesture; the big button is the fallback
  return { mode: 'link', url };
}
export function stopMusic(el) { el.innerHTML = ''; }
