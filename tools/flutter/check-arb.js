// ARB doğrulayıcı: 8 dilde (1.3.0: es/pt/ru/id eklendi) anahtar eşitliği + yer tutucu eşitliği + i18n.js ile değer eşitliği + Dart kaynağında kullanılan
// `loc.xxx` anahtarlarının ARB'de var olması (yazım hatası denetimi). Kullanım: node tools/flutter/check-arb.js
'use strict';
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..', '..'), P = path.join(ROOT, 'flutter', 'arrowtile');
const LANGS = ['tr', 'en', 'de', 'ar', 'es', 'pt', 'ru', 'id'], errs = [];
// web önizlemesi (game/js/i18n.js) yalnız bu 4 dili taşır: değer eşitliği yalnız bunlarda denetlenir
const WEB_LANGS = ['tr', 'en', 'de', 'ar'];
const arb = {}; LANGS.forEach(l => arb[l] = JSON.parse(fs.readFileSync(path.join(P, 'lib', 'l10n', `app_${l}.arb`), 'utf8')));
const msgKeys = o => Object.keys(o).filter(k => !k.startsWith('@'));
const ref = msgKeys(arb.tr).sort();
const ph = s => (String(s).match(/\{\w+\}/g) || []).sort().join(',');
for (const l of LANGS) {
  const ks = msgKeys(arb[l]).sort();
  if (arb[l]['@@locale'] !== l) errs.push(`${l}: @@locale yanlış`);
  ref.filter(k => !(k in arb[l])).forEach(k => errs.push(`${l}: eksik ${k}`));
  ks.filter(k => !(k in arb.tr)).forEach(k => errs.push(`${l}: fazla ${k}`));
  for (const k of ks) { if (!String(arb[l][k]).trim()) errs.push(`${l}.${k}: boş`); if (k in arb.tr && ph(arb[l][k]) !== ph(arb.tr[k])) errs.push(`${l}.${k}: yer tutucu uyuşmuyor`); }
}
// tr şablonundaki her yer tutucu için @meta bildirimi var mı
for (const k of ref) { const p = (arb.tr[k].match(/\{(\w+)\}/g) || []).map(x => x.slice(1, -1)); const m = arb.tr['@' + k]; for (const x of p) if (!m || !m.placeholders || !m.placeholders[x]) errs.push(`tr.${k}: @${k}.placeholders.${x} yok`); }
// i18n.js ile değer eşitliği (' -> ’ dönüşümü hariç)
const vm = require('vm'), c = { window: {} }; vm.runInNewContext(fs.readFileSync(path.join(ROOT, 'game', 'js', 'i18n.js'), 'utf8'), c);
const map = JSON.parse(fs.readFileSync(path.join(P, 'tool', 'arb_keymap.json'), 'utf8'));
// 1.4.0 Faz B: web önizlemesi karar 10–14 metinleriyle güncellenmedi (docs/31 §5). Bu 15 anahtarın kaynağı docs/31-fazb-karar-metinleri.json
// (8 dil); i18n.js yerine onunla karşılaştırılır. Faz B'nin 45 anahtarının es/pt/ru/id değerleri docs/31-fazb-ceviriler.json ile karşılaştırılır.
const DEC = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '31-fazb-karar-metinleri.json'), 'utf8'));
const FZB = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '31-fazb-ceviriler.json'), 'utf8'));
// Faz B ek metinleri (lider tablosu önerileri, 6 Aralık 2026): 8 dilde docs/31-fazb-ek-metinler.json ile karşılaştırılır
const EK = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '31-fazb-ek-metinler.json'), 'utf8'));
// 1.4.4 (docs/45): mağaza açıklamaları ve başlık yazımı; bu dosyada olan anahtar+dil için tek kaynak odur
const YZM = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '45-magaza-yazim-metinleri.json'), 'utf8'));
// 1.4.5 (docs/46): sıralama düzeltmesi metinleri; bu dosyada olan anahtar+dil için tek kaynak odur
const SRL = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '46-siralama-1-4-5-metinleri.json'), 'utf8'));
// 1.4.6 (docs/47): düzeltme metinleri
const DZL = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '47-duzeltme-1-4-6-metinleri.json'), 'utf8'));
// 1.5.0 (docs/48): Yol Göstergesi metinleri
const YOL = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '48-yol-gostergesi-metinleri.json'), 'utf8'));
const q = v => String(v).replace(/'/g, '’');
// 1.4.1 karar 17 (açık katılım sorusu): 4 anahtarın kaynağı docs/43-siralama-acik-katilim-metinleri.json (8 dil; `_` alanları atlanır).
// Otomatik katılım (karar 15, docs/39) kaldırıldı: lbAutoTitle/lbAutoText ARB'de olmamalı.
const ASK = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '43-siralama-acik-katilim-metinleri.json'), 'utf8'));
for (const k of Object.keys(ASK)) if (!k.startsWith('_') && !(k in arb.tr)) errs.push(`tr: eksik ${k} (docs/43)`);
for (const k of ['lbAutoTitle', 'lbAutoText']) for (const l of LANGS) if (k in arb[l]) errs.push(`${l}.${k}: kaldırılan otomatik katılım metni ARB'de (karar 17)`);
// 1.4.1 oyun içi gizlilik (docs/41, karar 17): privacyPGames 8 dilde 'yeni' cümleyi içermeli, 'eski' cümleyi içermemeli.
const GZ = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '41-gizlilik-1-4-1.json'), 'utf8')).app_privacyPGames;
for (const l of LANGS) {
  if (!String(arb[l].privacyPGames).includes(q(GZ[l].yeni))) errs.push(`${l}.privacyPGames: docs/41 'yeni' cümlesi yok`);
  if (String(arb[l].privacyPGames).includes(q(GZ[l].eski))) errs.push(`${l}.privacyPGames: docs/41 'eski' cümlesi hâlâ var`);
}
// 1.4.1 karar 16 (Herkes/Arkadaşlar + sıralama adı): 9 anahtarın kaynağı docs/42-siralama-arkadaslar-metinleri.json (8 dil; `_` alanları atlanır).
// Web önizlemesinde karşılığı yok; i18n.js yerine onunla karşılaştırılır.
const FRD = JSON.parse(fs.readFileSync(path.join(ROOT, 'docs', '42-siralama-arkadaslar-metinleri.json'), 'utf8'));
for (const k of Object.keys(FRD)) if (!k.startsWith('_') && !(k in arb.tr)) errs.push(`tr: eksik ${k} (docs/42)`);
for (const cam of ref) {
  const wk = map[cam];
  if (cam in FRD && !cam.startsWith('_')) { for (const l of LANGS) if (arb[l][cam] !== q(FRD[cam][l])) errs.push(`${l}.${cam}: docs/42-siralama-arkadaslar-metinleri.json ile uyuşmuyor`); continue; }
  if (cam in ASK && !cam.startsWith('_')) { for (const l of LANGS) if (arb[l][cam] !== q(ASK[cam][l])) errs.push(`${l}.${cam}: docs/43-siralama-acik-katilim-metinleri.json ile uyuşmuyor`); continue; }
  if (wk in SRL.tr) { for (const l of LANGS) if (arb[l][cam] !== q(SRL[l][wk])) errs.push(`${l}.${cam}: docs/46-siralama-1-4-5-metinleri.json ile uyuşmuyor`); continue; }
  if (wk in YOL.tr) for (const l of LANGS) if (arb[l][cam] !== q(YOL[l][wk])) errs.push(`${l}.${cam}: docs/48-yol-gostergesi-metinleri.json ile uyuşmuyor`);
  if (wk in DZL.tr) { for (const l of LANGS) if (arb[l][cam] !== q(DZL[l][wk])) errs.push(`${l}.${cam}: docs/47-duzeltme-1-4-6-metinleri.json ile uyuşmuyor`); continue; }
  const own = l => wk in YZM[l];
  for (const l of LANGS) if (own(l) && arb[l][cam] !== q(YZM[l][wk])) errs.push(`${l}.${cam}: docs/45-magaza-yazim-metinleri.json ile uyuşmuyor`);
  if (wk in EK.tr) { for (const l of LANGS) if (!own(l) && arb[l][cam] !== q(EK[l][wk])) errs.push(`${l}.${cam}: docs/31-fazb-ek-metinler.json ile uyuşmuyor`); continue; }
  if (wk in DEC.tr) { for (const l of LANGS) if (!own(l) && arb[l][cam] !== q(DEC[l][wk])) errs.push(`${l}.${cam}: docs/31-fazb-karar-metinleri.json ile uyuşmuyor`); continue; }
  for (const l of WEB_LANGS) { if (!own(l) && arb[l][cam] !== q(c.window.I18N[l][wk])) errs.push(`${l}.${cam}: i18n.js ile uyuşmuyor`); }
  if (wk in FZB.es) for (const l of ['es', 'pt', 'ru', 'id']) if (!own(l) && arb[l][cam] !== q(FZB[l][wk])) errs.push(`${l}.${cam}: docs/31-fazb-ceviriler.json ile uyuşmuyor`);
}
// kaldırılan Faz B anahtarları (lb.week_note, lb.sign_out, lb.signed_in_toast) ARB'ye girmemeli
for (const wk of DEC.kaldirilan) if (Object.values(map).includes(wk) && ref.some(cam => map[cam] === wk)) errs.push(`kaldırılan anahtar ARB'de: ${wk}`);
// Dart kaynağı
const used = new Set(), files = [];
(function walk(d) { for (const f of fs.readdirSync(d)) { const p = path.join(d, f); if (fs.statSync(p).isDirectory()) { if (!/gen$/.test(f)) walk(p); } else if (p.endsWith('.dart')) files.push(p); } })(path.join(P, 'lib'));
for (const f of files) { const s = fs.readFileSync(f, 'utf8'); for (const m of s.matchAll(/\bloc\.([A-Za-z0-9_]+)/g)) used.add(m[1] + ' @ ' + path.relative(P, f)); }
const SPECIAL = new Set(['localeName']);
for (const u of used) { const [k, where] = u.split(' @ '); if (!SPECIAL.has(k) && !(k in arb.tr)) errs.push(`Dart kullanımı ARB'de yok: loc.${k} (${where})`); }
const usedKeys = new Set([...used].map(u => u.split(' @ ')[0]));
const unused = ref.filter(k => !usedKeys.has(k));
console.log(`ARB: ${ref.length} anahtar x ${LANGS.length} dil; Dart'ta doğrudan kullanılan ${usedKeys.size}; doğrudan kullanılmayan ${unused.length} (dinamik arama: bölüm/kademe/tema adları vb.)`);
if (process.argv.includes('--unused')) console.log(unused.join(' '));
if (errs.length) { console.log('HATALAR:\n- ' + errs.join('\n- ')); process.exit(1); }
console.log('GEÇTİ: anahtar/yer tutucu eşitliği, i18n.js ile değer eşitliği, Dart kullanımı');
