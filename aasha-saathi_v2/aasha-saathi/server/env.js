// Tiny .env loader (no dependency). Real environment variables win over .env.
const fs = require('fs'), path = require('path');
try {
  for (const l of fs.readFileSync(path.join(__dirname, '..', '.env'), 'utf8').split(/\r?\n/)) {
    const m = l.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/); if (m && !(m[1] in process.env) && m[2] && !/^your_/.test(m[2])) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
} catch {}
