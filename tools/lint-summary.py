#!/usr/bin/env python3
"""Denetim 2026-11 madde 4: Android Lint raporunun sade özeti (CI günlüğü + iş sayfası).

Kullanım: python3 tools/lint-summary.py <lint-results-*.xml> [<birleşmiş AndroidManifest.xml>]

- Önem derecesine göre sayılar (Fatal / Error / Warning / Information), en sık 25 kural ve bulguların ayrıntısı (dosya:satır;
  100'den çok bulgu varsa yalnızca Fatal ve Error). Lint'in kendi "kritik" saydığı bulgular Fatal ve Error'dur.
- İkinci dosya verilirse birleşmiş manifestteki (uygulama + tüm kütüphaneler) izin listesi yazılır: hangi iznin
  nereden geldiğini incelemek için. Bu araç hiçbir şeyi değiştirmez ve CI'ı durdurmaz (çıkış hep 0).
"""
import collections
import os
import sys
import xml.etree.ElementTree as ET

ANDROID = '{http://schemas.android.com/apk/res/android}'


def rel(path):
    for marker in ('/flutter/arrowtile/', '/.pub-cache/', '/.gradle/caches/'):
        if marker in path:
            return marker.strip('/') .split('/')[-1] + '/' + path.split(marker, 1)[1]
    return path


def main(report, manifest=None):
    out = []
    if not os.path.isfile(report):
        out.append(f'Lint raporu bulunamadı: {report}')
    else:
        root = ET.parse(report).getroot()
        issues = root.findall('issue')
        sev = collections.Counter(i.get('severity', '?') for i in issues)
        ids = collections.Counter((i.get('id'), i.get('severity'), i.get('category', '')) for i in issues)
        out += ['### Android Lint özeti', '',
                f"Toplam bulgu: **{len(issues)}** — " + ', '.join(f'{k}: {v}' for k, v in sorted(sev.items())), '',
                '| kural | önem | kategori | adet |', '|---|---|---|---|']
        out += [f'| {i} | {s} | {c} | {n} |' for (i, s, c), n in ids.most_common(25)]
        crit = [i for i in issues if i.get('severity') in ('Fatal', 'Error')]
        # 100 bulguya kadar hepsi ayrıntılı; daha çoksa yalnızca Fatal / Error
        shown = issues if len(issues) <= 100 else crit
        title = 'Tüm bulgular' if shown is issues else 'Fatal / Error bulguları'
        out += ['', f'#### {title} ({len(shown)}; Fatal/Error: {len(crit)})', '']
        for i in shown:
            loc = i.find('location')
            where = f"{rel(loc.get('file', '?'))}:{loc.get('line', '?')}" if loc is not None else '?'
            msg = (i.get('message') or '').replace('\n', ' ')[:220]
            out.append(f"- **{i.get('id')}** ({i.get('severity')}) `{where}` — {msg}")
    if manifest:
        out += ['', '#### Birleşmiş manifestteki izinler', '']
        if os.path.isfile(manifest):
            m = ET.parse(manifest).getroot()
            perms = sorted({e.get(ANDROID + 'name') for tag in ('uses-permission', 'uses-permission-sdk-23')
                            for e in m.iter(tag)})
            out += [f'{len(perms)} izin:'] + [f'- `{p}`' for p in perms]
        else:
            out.append(f'Birleşmiş manifest bulunamadı: {manifest}')
    text = '\n'.join(out)
    print(text)
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with open(summary, 'a', encoding='utf-8') as f:
            f.write(text + '\n')
    return 0


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3):
        print(__doc__)
        sys.exit(2)
    sys.exit(main(*sys.argv[1:]))
