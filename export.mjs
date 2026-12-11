/**
 * export.mjs
 * Serves standee.html via local HTTP so Google Fonts load correctly,
 * then captures PNG and PDF using Microsoft Edge headless.
 */

import http from 'http';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { spawn, execSync } from 'child_process';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = 9753;
const EDGE = 'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe';

// ---- 1. Local HTTP server (serves any file in the project dir) ----
const server = http.createServer((req, res) => {
  const safePath = path.join(__dirname, decodeURIComponent(req.url.split('?')[0]));
  if (!safePath.startsWith(__dirname)) { res.writeHead(403); res.end(); return; }
  fs.readFile(safePath, (err, data) => {
    if (err) { res.writeHead(404); res.end(); return; }
    const ext = path.extname(safePath).toLowerCase();
    const mime = { '.html':'text/html', '.css':'text/css', '.js':'application/javascript',
                   '.png':'image/png', '.webp':'image/webp', '.jpg':'image/jpeg',
                   '.woff2':'font/woff2', '.woff':'font/woff' }[ext] || 'application/octet-stream';
    res.writeHead(200, { 'Content-Type': mime });
    res.end(data);
  });
});

server.listen(PORT, '127.0.0.1', async () => {
  const url = `http://127.0.0.1:${PORT}/standee.html`;
  console.log(`🌐 Server running → ${url}`);

  // 600mm × 1600mm at 300 DPI → 7087 × 18898 px
  // Viewport at 96dpi screen: 2268 × 6047, scale = 300/96 ≈ 3.125
  const W = Math.round(600  * 96 / 25.4);   // 2268  (viewport width)
  const H = Math.round(1600 * 96 / 25.4);   // 6047  (viewport height)
  const DPI = 300;
  const SCALE = DPI / 96;                    // 3.125 → output 7087×18898px
  const PW = Math.round(600  * DPI / 25.4); // 7087
  const PH = Math.round(1600 * DPI / 25.4); // 18898

  // ---- 2. PNG screenshot ----
  console.log(`🖼️  Exporting PNG (${PW}×${PH}px @ ${DPI}dpi = 60×160 cm)...`);
  await runEdge([
    '--headless', '--no-sandbox', '--disable-gpu',
    `--window-size=${W},${H}`,
    `--force-device-scale-factor=${SCALE}`,
    `--screenshot=${path.join(__dirname, 'standee_export.png')}`,
    url,
  ]);
  console.log(`✅ PNG saved → standee_export.png`);

  // ---- 3. PDF (print) — 60cm × 160cm = 23.622in × 62.992in ----
  console.log(`📄 Exporting PDF (600mm × 1600mm)...`);
  await runEdge([
    '--headless', '--no-sandbox', '--disable-gpu',
    '--virtual-time-budget=5000',
    '--print-to-pdf-no-header',
    '--no-margins',
    '--paper-width=23.622',    // 600mm in inches
    '--paper-height=62.992',   // 1600mm in inches
    `--print-to-pdf=${path.join(__dirname, 'standee_export.pdf')}`,
    url,
  ]);
  console.log(`✅ PDF saved → standee_export.pdf (600mm × 1600mm)`);

  server.close();
  console.log('🎉 Done!');
});

function runEdge(args) {
  return new Promise((resolve, reject) => {
    const proc = spawn(EDGE, args, { stdio: 'pipe' });
    let out = '';
    proc.stdout.on('data', d => out += d);
    proc.stderr.on('data', d => out += d);
    proc.on('close', code => {
      console.log(out.trim());
      resolve();
    });
    proc.on('error', reject);
  });
}
