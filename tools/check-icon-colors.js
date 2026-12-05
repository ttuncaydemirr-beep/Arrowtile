// Arrowtile — uygulama simgesi renk denetimi (1.3.0). Kullanım: node tools/check-icon-colors.js
//  1) game/assets/icon.svg ve store/icon-maskot/icon-512.svg yalnızca design/colors.json "icon.colors" renklerini kullanır
//     (filtre gölgesi için #000 serbest);
//  2) sahibin kalıcı kuralı: simgede sarı/altın ve lacivert renk YOK (yan yana kullanım da bu yüzden imkânsız);
//  3) tools/android/make-icons.py'deki temalı (tek renk) simge yalnızca #000/#fff (alfa) kullanır.
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..');
const read = (p) => fs.readFileSync(path.join(ROOT, p), 'utf8');
const hexes = (s) => [...new Set((s.match(/#[0-9A-Fa-f]{6}\b/g) || []).map((h) => h.toUpperCase()))];
const allowed = new Set(Object.keys(JSON.parse(read('design/colors.json')).icon.colors).map((h) => h.toUpperCase()));
function hsl(h) {
  const [r, g, b] = [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), l = (mx + mn) / 2, d = mx - mn;
  if (!d) return { h: 0, s: 0, l };
  const s = d / (1 - Math.abs(2 * l - 1));
  let hue = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return { h: (hue * 60 + 360) % 360, s, l };
}
const isYellow = (c) => c.h >= 40 && c.h <= 70 && c.s > 0.35 && c.l > 0.25 && c.l < 0.9; // krem/neredeyse beyaz hariç
const isNavy = (c) => c.h >= 205 && c.h <= 255 && c.s > 0.25 && c.l < 0.4;
const errs = [];
for (const f of ['game/assets/icon.svg', 'store/icon-maskot/icon-512.svg']) {
  for (const h of hexes(read(f))) {
    if (h === '#000000') continue;
    if (!allowed.has(h)) errs.push(`${f}: ${h} design/colors.json "icon" grubunda yok`);
  }
}
for (const h of allowed) {
  const c = hsl(h);
  if (isYellow(c)) errs.push(`icon.colors ${h}: sarı/altın tonu (sahip kuralı: simgede sarı yok)`);
  if (isNavy(c)) errs.push(`icon.colors ${h}: lacivert tonu (sahip kuralı: simgede lacivert yok)`);
}
const py = read('tools/android/make-icons.py');
const mono = py.slice(py.indexOf('MONO = ('), py.indexOf('DENS = '));
for (const h of hexes(mono.replace(/#000\b/g, '#000000').replace(/#fff\b/g, '#FFFFFF'))) {
  if (h !== '#000000' && h !== '#FFFFFF') errs.push(`make-icons.py MONO: ${h} (temalı simge yalnızca #000/#fff kullanmalı)`);
}
if (errs.length) { console.log('HATALAR:\n- ' + errs.join('\n- ')); process.exit(1); }
console.log(`GEÇTİ: simge ${allowed.size} renk (design/colors.json "icon"); sarı/altın ve lacivert yok; temalı simge tek renk.`);
