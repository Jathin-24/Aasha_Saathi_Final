// Zero-dependency server: static files + thin proxy so API keys never reach the browser.
const http = require('http'), fs = require('fs'), path = require('path');
const PUB = path.join(__dirname, '..', 'public'), E = process.env;
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.svg': 'image/svg+xml', '.mp3': 'audio/mpeg' };
const body = req => new Promise(r => { const c = []; req.on('data', d => c.push(d)); req.on('end', () => r(Buffer.concat(c))); });
const send = (res, code, obj) => { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify(obj)); };
const llmKey = () => E.GROQ_API_KEY || E.OPENROUTER_API_KEY;

async function chat(req, res) {
  if (!llmKey()) return send(res, 501, { error: 'key-missing' });
  const { text, lang } = JSON.parse((await body(req)).toString() || '{}');
  const groq = !!E.GROQ_API_KEY;
  const r = await fetch(groq ? 'https://api.groq.com/openai/v1/chat/completions' : 'https://openrouter.ai/api/v1/chat/completions', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + llmKey() },
    body: JSON.stringify({
      model: groq ? 'llama-3.1-8b-instant' : 'meta-llama/llama-3.3-70b-instruct:free', max_tokens: 120,
      messages: [{ role: 'system', content: `You are Aasha, a warm companion for an elderly Indian person. Reply in ${lang} in at most 2 short, simple sentences. Never give medical diagnoses.` }, { role: 'user', content: text }]
    })
  });
  const j = await r.json();
  send(res, 200, { reply: j.choices?.[0]?.message?.content || '' });
}

// ADAPTER: verify endpoint paths / headers / field names against Gnani's official docs before enabling.
async function gnani(kind, req, res, url) {
  if (!E.GNANI_API_KEY || !E.GNANI_BASE_URL) return send(res, 501, { error: 'key-missing' });
  const buf = await body(req);
  const r = await fetch(E.GNANI_BASE_URL.replace(/\/$/, '') + (kind === 'stt' ? '/stt' : '/tts') + url.search, {
    method: 'POST', headers: { 'X-API-KEY': E.GNANI_API_KEY, 'Content-Type': req.headers['content-type'] || 'application/octet-stream' }, body: buf
  });
  if (!r.ok) return send(res, 502, { error: 'upstream ' + r.status });
  if (kind === 'tts') { res.writeHead(200, { 'Content-Type': r.headers.get('content-type') || 'audio/wav' }); return res.end(Buffer.from(await r.arrayBuffer())); }
  const j = await r.json();
  send(res, 200, { text: j.transcript || j.text || '', confidence: j.confidence ?? 0.8 });
}

http.createServer(async (req, res) => {
  const url = new URL(req.url, 'http://x');
  try {
    if (url.pathname === '/api/health') return send(res, 200, { ok: true, gnani: !!(E.GNANI_API_KEY && E.GNANI_BASE_URL), llm: !!llmKey() });
    if (url.pathname === '/api/chat' && req.method === 'POST') return await chat(req, res);
    if (url.pathname === '/api/stt' && req.method === 'POST') return await gnani('stt', req, res, url);
    if (url.pathname === '/api/tts' && req.method === 'POST') return await gnani('tts', req, res, url);
    let f = path.normalize(path.join(PUB, url.pathname === '/' ? 'index.html' : url.pathname));
    if (!f.startsWith(PUB) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { res.writeHead(404); return res.end('Not found'); }
    res.writeHead(200, { 'Content-Type': MIME[path.extname(f)] || 'application/octet-stream' });
    fs.createReadStream(f).pipe(res);
  } catch (e) { send(res, 500, { error: String(e.message || e) }); }
}).listen(E.PORT || 3000, () => console.log('Aasha Saathi on :' + (E.PORT || 3000)));
