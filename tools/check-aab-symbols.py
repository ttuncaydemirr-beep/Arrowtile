#!/usr/bin/env python3
"""1.2.4: AAB içindeki yerel (native) kütüphanelerin hata ayıklama sembollerini denetler (Play "native debug symbols" uyarısı).

Kullanım: python3 tools/check-aab-symbols.py <app-release.aab> [--extract KLASÖR]

--extract: sembol dosyalarını KLASÖR/<abi>/<kütüphane>.so.sym olarak çıkarır (Play "native-debug-symbols.zip" düzeni).
  1.2.5: Play, AAB içindeki sembolleri kullanmasına rağmen sürüm oluştururken "hata ayıklama sembolleri yüklemediniz"
  uyarısı veriyor (1.2.4 / 16). release.yml bu klasörü yükleme aracının `debugSymbols` girdisiyle ayrıca yükler
  (Play API: edits.deobfuscationfiles, tür nativeCode).

Her ABI için base/lib/<abi>/*.so dosyalarını ve BUNDLE-METADATA/com.android.tools.build.debugsymbols/<abi>/*.so.sym|.dbg
dosyalarını eşleştirir. Play Console sembolleri AAB'nin içinden kendisi alır; ayrı yükleme gerekmez.
  - libflutter.so (motor) ve libapp.so (oyun kodu) sembolü YOKSA hata (çıkış 1).
  - Başka kütüphanelerin (eklentilerin hazır derlenmiş .so dosyaları) sembolü yoksa yalnızca uyarı: bunlar kütüphaneyle
    sembolsüz gelir, bizim derlememiz üretemez.
GitHub Actions'ta özet $GITHUB_STEP_SUMMARY dosyasına da yazılır.
"""
import os
import struct
import sys
import zipfile

LIB = 'base/lib/'
META = 'BUNDLE-METADATA/com.android.tools.build.debugsymbols/'
REQUIRED = ('libflutter.so', 'libapp.so')


def elf_sections(data):
    """ELF bölüm adları (ör. .symtab, .debug_info). Okunamazsa boş küme."""
    try:
        if data[:4] != b'\x7fELF':
            return set()
        is64 = data[4] == 2
        end = '<' if data[5] == 1 else '>'
        if is64:
            shoff, = struct.unpack_from(end + 'Q', data, 0x28)
            shentsize, shnum, shstrndx = struct.unpack_from(end + 'HHH', data, 0x3A)
        else:
            shoff, = struct.unpack_from(end + 'I', data, 0x20)
            shentsize, shnum, shstrndx = struct.unpack_from(end + 'HHH', data, 0x2E)
        def sh(i):
            o = shoff + i * shentsize
            if is64:
                name, _t, _f, _a, off, size = struct.unpack_from(end + 'IIQQQQ', data, o)
            else:
                name, _t, _f, _a, off, size = struct.unpack_from(end + 'IIIIII', data, o)
            return name, off, size
        _n, stroff, strsize = sh(shstrndx)
        strtab = data[stroff:stroff + strsize]
        out = set()
        for i in range(shnum):
            n, _o, size = sh(i)
            nm = strtab[n:strtab.index(b'\0', n)].decode('ascii', 'replace')
            if size:
                out.add(nm)
        return out
    except Exception:
        return set()


def kb(n):
    return f'{n / 1024:.0f} KB' if n >= 1024 else f'{n} B'


def extract(path, out):
    """BUNDLE-METADATA sembollerini out/<abi>/<lib>.so.sym olarak yazar; yazılan dosya sayısını döndürür."""
    n = 0
    with zipfile.ZipFile(path) as z:
        for name in z.namelist():
            if name.startswith(META) and (name.endswith('.so.sym') or name.endswith('.so.dbg')):
                rel = name[len(META):]
                if '/' not in rel or '..' in rel.split('/'):
                    continue
                dest = os.path.join(out, *rel.split('/'))
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                with open(dest, 'wb') as f:
                    f.write(z.read(name))
                n += 1
    return n


def main(path):
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        info = {i.filename: i for i in z.infolist()}
        # 1.2.4 tanı: sembol dosyası boyutu ve içeriği (.symtab/.debug_*); kütüphanede sembol tablosu var mı
        detail = {}
        for n in names:
            if (n.startswith(LIB) and n.endswith('.so')) or (n.startswith(META) and (n.endswith('.sym') or n.endswith('.dbg'))):
                data = z.read(n)
                secs = elf_sections(data)
                detail[n] = (info[n].file_size, '.symtab' in secs, any(x.startswith('.debug_') for x in secs))
    libs = {}
    for n in names:
        if n.startswith(LIB) and n.endswith('.so'):
            abi, so = n[len(LIB):].split('/', 1)
            libs.setdefault(abi, set()).add(so)
    syms = {}
    for n in names:
        if n.startswith(META) and (n.endswith('.so.sym') or n.endswith('.so.dbg')):
            abi, f = n[len(META):].split('/', 1)
            syms.setdefault(abi, set()).add(f.rsplit('.', 1)[0])
    lines = ['### AAB native debug sembolleri', '',
             '| ABI | kütüphane | sembol | .so boyutu | .so içinde .symtab | sembol dosyası | dosyada .symtab | dosyada .debug |',
             '|---|---|---|---|---|---|---|---|']
    errors, warns = [], []
    for abi in sorted(libs):
        for so in sorted(libs[abi]):
            ok = so in syms.get(abi, set())
            lsz, lsym, _ = detail.get(f'{LIB}{abi}/{so}', (0, False, False))
            sf = next((f'{META}{abi}/{so}{e}' for e in ('.sym', '.dbg') if f'{META}{abi}/{so}{e}' in detail), None)
            ssz, ssym, sdbg = detail.get(sf, (0, False, False)) if sf else (0, False, False)
            yn = lambda b: 'evet' if b else 'hayır'
            lines.append(f'| {abi} | {so} | {"var" if ok else "YOK"} | {kb(lsz)} | {yn(lsym)} | '
                         f'{(sf.rsplit("/", 1)[1] + " " + kb(ssz)) if sf else "-"} | {yn(ssym)} | {yn(sdbg)} |')
            if not ok:
                (errors if so in REQUIRED else warns).append(f'{abi}/{so}')
    if not libs:
        lines.append('| - | (yerel kütüphane yok) | - | - | - | - | - | - |')
    meta = sorted(n for n in names if n.startswith('BUNDLE-METADATA/'))
    lines += ['', 'BUNDLE-METADATA içeriği:'] + [f'- {n} ({kb(info[n].file_size)})' for n in meta]
    report = '\n'.join(lines)
    print(report)
    summary = os.environ.get('GITHUB_STEP_SUMMARY')
    if summary:
        with open(summary, 'a', encoding='utf-8') as f:
            f.write(report + '\n')
    for w in warns:
        print(f'::warning title=Sembolsüz yerel kütüphane::{w} için AAB içinde hata ayıklama sembolü yok (hazır derlenmiş eklenti kütüphanesi olabilir).')
    for e in errors:
        print(f'::error title=Sembol eksik::{e} için AAB içinde hata ayıklama sembolü yok.')
    return 1 if errors else 0


if __name__ == '__main__':
    args = sys.argv[1:]
    out = None
    if len(args) == 3 and args[1] == '--extract':
        out = args[2]
        args = args[:1]
    if len(args) != 1:
        print(__doc__)
        sys.exit(2)
    rc = main(args[0])
    if out is not None:
        count = extract(args[0], out)
        print(f'{count} sembol dosyası çıkarıldı: {out}')
        if rc == 0 and count == 0:
            print('::error title=Sembol çıkarılamadı::AAB içinde çıkarılacak sembol dosyası yok.')
            rc = 1
    sys.exit(rc)
