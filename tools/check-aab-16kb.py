#!/usr/bin/env python3
"""Denetim 2026-11 madde 1: AAB içindeki 64 bit yerel kütüphanelerin 16 KB bellek sayfası uyumu.

Kullanım: python3 tools/check-aab-16kb.py <app-release.aab>

Google Play, 1 Şubat 2027'den itibaren (hedef API 35+ güncellemelerde) 64 bit kütüphanelerin 16 KB sayfa boyutunu
desteklemesini ister: her yüklenebilir ELF bölümünün (PT_LOAD) hizalaması (p_align) en az 16384 bayt olmalı.
32 bit kütüphaneler (armeabi-v7a, x86) bu kurala girmez; tabloda yalnızca bilgi olarak gösterilir.
Play Console 1.2.4 (16) için "16 KB'ı destekler" dedi; bu denetim ileride bir kütüphane güncellemesinin uyumu bozmasını yakalar.
Bir 64 bit kütüphane uyumsuzsa hata (çıkış 1). Özet $GITHUB_STEP_SUMMARY dosyasına da yazılır.
"""
import os
import struct
import sys
import zipfile

LIB = 'base/lib/'
ABI64 = ('arm64-v8a', 'x86_64')
PAGE = 16384
PT_LOAD = 1


def load_aligns(data):
    """PT_LOAD bölümlerinin p_align değerleri; ELF değilse ya da okunamazsa None."""
    try:
        if data[:4] != b'\x7fELF':
            return None
        is64 = data[4] == 2
        end = '<' if data[5] == 1 else '>'
        if is64:
            phoff, = struct.unpack_from(end + 'Q', data, 0x20)
            phentsize, phnum = struct.unpack_from(end + 'HH', data, 0x36)
        else:
            phoff, = struct.unpack_from(end + 'I', data, 0x1C)
            phentsize, phnum = struct.unpack_from(end + 'HH', data, 0x2A)
        out = []
        for i in range(phnum):
            o = phoff + i * phentsize
            p_type, = struct.unpack_from(end + 'I', data, o)
            if p_type != PT_LOAD:
                continue
            if is64:
                align, = struct.unpack_from(end + 'Q', data, o + 48)
            else:
                align, = struct.unpack_from(end + 'I', data, o + 28)
            out.append(align)
        return out
    except Exception:
        return None


def main(path):
    rows, errors = [], []
    with zipfile.ZipFile(path) as z:
        for n in sorted(z.namelist()):
            if not (n.startswith(LIB) and n.endswith('.so')):
                continue
            abi, so = n[len(LIB):].split('/', 1)
            aligns = load_aligns(z.read(n))
            if aligns is None or not aligns:
                ok, shown = False, 'okunamadı'
            else:
                ok, shown = min(aligns) >= PAGE, ', '.join(sorted({hex(a) for a in aligns}))
            required = abi in ABI64
            state = 'uyumlu' if ok else ('UYUMSUZ' if required else 'uyumsuz (32 bit, kural dışı)')
            rows.append(f'| {abi} | {so} | {shown} | {state} |')
            if required and not ok:
                errors.append(f'{abi}/{so} ({shown})')
    report = '\n'.join(['### AAB 16 KB bellek sayfası uyumu', '', '| ABI | kütüphane | PT_LOAD hizalaması | durum |',
                        '|---|---|---|---|'] + (rows or ['| - | (yerel kütüphane yok) | - | - |']))
    print(report)
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with open(summary, 'a', encoding='utf-8') as f:
            f.write(report + '\n')
    for e in errors:
        print(f'::error title=16 KB uyumsuz::{e} — hizalama 16384 bayttan küçük; Play 1 Şubat 2027 sonrası bu paketi kabul etmez.')
    return 1 if errors else 0


if __name__ == '__main__':
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
