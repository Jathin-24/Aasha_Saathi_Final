// Zero-dependency server: static files + API proxy. Keys never reach the browser.
require('./env');
const http = require('http'), fs = require('fs'), path = require('path'), G = require('./gnani');
const PUB = path.join(__dirname, '..', 'public'), E = process.env;
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.svg': 'image/svg+xml', '.mp3': 'audio/mpeg', '.wav': 'audio/wav' };
const body = req => new Promise(r => { const c = []; req.on('data', d => c.push(d)); req.on('end', () => r(Buffer.concat(c))); });
const send = (res, code, obj) => { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(obj)); };
const fallbackLLM = async (text, lang) => { // free alternatives if no Gnani key
  const groq = !!E.GROQ_API_KEY; if (!groq && !E.OPENROUTER_API_KEY) throw Object.assign(new Error('key-missing'), { code: 'key-missing' });
  const r = await fetch(groq ? 'https://api.groq.com/openai/v1/chat/completions' : 'https://openrouter.ai/api/v1/chat/completions', { method: 'POST', signal: AbortSignal.timeout(8000),
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + (E.GROQ_API_KEY || E.OPENROUTER_API_KEY) },
    body: JSON.stringify({ model: groq ? 'llama-3.1-8b-instant' : 'meta-llama/llama-3.3-70b-instruct:free', max_tokens: 120, messages: [{ role: 'system', content: `You are Aasha, a warm companion for an elderly Indian person. Reply in ${lang}, max 2 short sentences. No diagnoses.` }, { role: 'user', content: text }] }) });
  return (await r.json()).choices?.[0]?.message?.content || '';
};
async function music(q, res) { // YouTube Data API v3 (free quota) -> embeddable video id
  if (!E.YOUTUBE_API_KEY) return send(res, 501, { error: 'key-missing' });
  const u = 'https://www.googleapis.com/youtube/v3/search?part=snippet&type=video&videoEmbeddable=true&maxResults=1&q=' + encodeURIComponent(q) + '&key=' + E.YOUTUBE_API_KEY;
  const j = await (await fetch(u, { signal: AbortSignal.timeout(5000) })).json(); const it = j.items?.[0];
  if (!it) return send(res, 404, { error: 'not-found' });
  send(res, 200, { videoId: it.id.videoId, title: it.snippet.title });
}
http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x'), p = url.pathname;
  try {
    if (p === '/api/health') return send(res, 200, { ok: true, gnani: G.enabled(), llm: G.enabled() || !!(E.GROQ_API_KEY || E.OPENROUTER_API_KEY), youtube: !!E.YOUTUBE_API_KEY });
    if (p === '/api/stt' && req.method === 'POST') { try { return send(res, 200, await G.stt(await body(req), url.searchParams.get('langs') || undefined)); } catch (e) { return send(res, e.code === 'key-missing' ? 501 : 502, { error: e.message }); } }
    if (p === '/api/tts' && req.method === 'POST') {
      const { text, lang, role } = JSON.parse((await body(req)).toString() || '{}');
      try { const r = await G.tts(text, lang, role); res.writeHead(200, { 'Content-Type': 'audio/mpeg', 'X-Cached': r.cached ? '1' : '0' }); return res.end(r.buf); }
      catch (e) { return send(res, e.code === 'key-missing' ? 501 : 502, { error: e.message }); }
    }
    if (p === '/api/chat' && req.method === 'POST') {
      const { text, lang } = JSON.parse((await body(req)).toString() || '{}');
      try { return send(res, 200, { reply: G.enabled() ? await G.llm(text, lang) : await fallbackLLM(text, lang) }); } catch (e) { return send(res, e.code === 'key-missing' ? 501 : 502, { error: e.message }); }
    }
    if (p === '/api/music') return await music(url.searchParams.get('q') || '', res);
    const f = path.normalize(path.join(PUB, p === '/' ? 'index.html' : p));
    if (!f.startsWith(PUB) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); return res.end('Not found'); }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream', 'Cache-Control': p.includes('/cache/') ? 'no-cache' : 'no-store' });
    fs.createReadStream(f).pipe(res);
  } catch (e) { send(res, 500, { error: String(e.message || e) }); }
}).listen(E.PORT || 3000, () => console.log('Aasha Saathi on :' + (E.PORT || 3000) + ' | gnani=' + G.enabled() + ' youtube=' + !!E.YOUTUBE_API_KEY));
