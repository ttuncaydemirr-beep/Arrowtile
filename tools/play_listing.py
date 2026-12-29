#!/usr/bin/env python3
"""Play mağaza girişi GÖRSELLERİNİ ve (1.3.0) METİNLERİNİ (başlık, kısa ve uzun açıklama) Google Play Developer API ile yükler.

Her dil (tr-TR, en-US, de-DE, ar; 1.3.0: es-419, es-ES, pt-BR, ru-RU, id) için: edit oluştur -> phoneScreenshots deleteall +
7 görsel yükle, featureGraphic deleteall + 1 görsel yükle -> edit commit.
Kaynak: store/screenshots/<klasör>/01..07-*.png (1080x1920) ve store/feature-graphic-<klasör>.png (1024x500).
1.3.0: metinler docs/07-magaza-metinleri.md'den okunur (her dilin "## ... (<Play dili>)" bölümü: **Başlık (..):**, **Kısa açıklama (..):**
ve ``` içindeki uzun açıklama); listings.patch ile YALNIZ bu üç alan değişir (video vb. korunur), görsellerle AYNI edit'te.
Sınırlar: başlık <= 30, kısa <= 80, uzun <= 4000 karakter; boş alan hata. es-419 ve es-ES aynı metni ve aynı klasörü (es) kullanır.
HOLD=true iken Play "incelemeye gönderme" seçeneğini kabul etmezse edit commit EDİLMEZ (otomatik incelemeye düşmesin diye) ve iş hata verir. 1.3.0: yeni dillerde (es/pt/ru/id) öne çıkan görsel henüz yoksa uyarı verilir ve o dilde
featureGraphic'e dokunulmaz (Play varsayılan dilinkini gösterir); tr/en/de/ar'da zorunlu.

env: PLAY_SA_JSON  (dry-run dışında zorunlu), DRY_RUN (varsayılan "true": yalnızca doğrular ve listeler, API'yi ÇAĞIRMAZ),
     HOLD (true = otomatik incelemeye gönderme isteği; Play izin vermezse yok sayılır, play_promote.py ile aynı kural).
Doğrulama: PNG başlığı (saf Python), boyut, <= 8 MB, alfa kanalı yok (Play 24 bit PNG ister), adet (7 + 1).
Servis hesabının Play Console'da ilgili uygulama için "Mağaza girişini yönet" (Manage store presence) izni olmalı.
"""
import glob, json, os, re, struct, sys

PKG = "com.arrowtile.puzzle"
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
STORE = os.path.join(ROOT, "store")
LANGS = [("tr-TR", "tr"), ("en-US", "en"), ("de-DE", "de"), ("ar", "ar"),  # (Play dili, dosya klasörü/eki)
         ("es-419", "es"), ("es-ES", "es"), ("pt-BR", "pt"), ("ru-RU", "ru"), ("id", "id")]  # 1.3.0
FEATURE_REQUIRED = {"tr", "en", "de", "ar"}  # öne çıkan görsel zorunlu klasörler (yeni dillerde yoksa dokunulmaz)
SHOT_SIZE, FEATURE_SIZE, MAX_BYTES, N_SHOTS = (1080, 1920), (1024, 500), 8 * 1024 * 1024, 7
TEXTS_MD = os.path.join(ROOT, "docs", "07-magaza-metinleri.md")
LIMITS = {"title": 30, "shortDescription": 80, "fullDescription": 4000}


def parse_texts(path=TEXTS_MD):
    """{play_dili: {'title','shortDescription','fullDescription'}} — docs/07'deki "## Ad (kod[ + kod])" bölümlerinden."""
    with open(path, encoding="utf-8") as f:
        md = f.read()
    out = {}
    for sec in re.split(r"(?m)^## ", md)[1:]:
        head, _, body = sec.partition("\n")
        m = re.search(r"\(([^)]*)\)\s*$", head.strip())
        if not m:
            continue
        codes = [c.strip() for c in m.group(1).split("+")]
        t = re.search(r"(?m)^\*\*Başlık[^*]*:\*\*\s*(.+?)\s*$", body)
        k = re.search(r"(?m)^\*\*Kısa açıklama[^*]*:\*\*\s*(.+?)\s*$", body)
        u = re.search(r"\*\*Uzun açıklama[^*]*:\*\*\s*\n+```[^\n]*\n(.*?)\n```", body, re.S)
        if not (t and k and u):
            continue
        texts = {"title": t.group(1), "shortDescription": k.group(1), "fullDescription": u.group(1).strip()}
        for c in codes:
            out[c] = texts
    return out


def check_texts(lang, texts):
    errs = []
    if not texts:
        return [f"{lang}: docs/07-magaza-metinleri.md içinde bu dilin metni (başlık/kısa/uzun) bulunamadı"]
    for key, lim in LIMITS.items():
        v = texts.get(key, "")
        if not v.strip():
            errs.append(f"{lang}: {key} boş")
        elif len(v) > lim:
            errs.append(f"{lang}: {key} {len(v)} karakter > {lim}")
    return errs


def png_info(path):
    """(genişlik, yükseklik, renk_tipi) — yalnızca PNG başlığını okur; PNG değilse ValueError."""
    with open(path, "rb") as f:
        head = f.read(33)
    if head[:8] != b"\x89PNG\r\n\x1a\n" or head[12:16] != b"IHDR":
        raise ValueError("PNG değil")
    w, h = struct.unpack(">II", head[16:24])
    return w, h, head[25]


def check(path, size):
    errs = []
    try:
        w, h, ct = png_info(path)
    except (ValueError, OSError) as e:
        return [f"{path}: {e}"]
    if (w, h) != size:
        errs.append(f"{path}: boyut {w}x{h}, beklenen {size[0]}x{size[1]}")
    if ct in (4, 6):
        errs.append(f"{path}: alfa kanalı var (Play 24 bit PNG ister)")
    n = os.path.getsize(path)
    if n > MAX_BYTES:
        errs.append(f"{path}: {n / 1048576:.1f} MB > 8 MB")
    return errs


def collect():
    """{play_dili: {'shots': [yollar], 'feature': yol}} ve hata listesi."""
    plan, errs, warns = {}, [], []
    all_texts = parse_texts()
    for lang, d in LANGS:
        shots = sorted(glob.glob(os.path.join(STORE, "screenshots", d, "0[1-7]-*.png")))
        feat = os.path.join(STORE, f"feature-graphic-{d}.png")
        if len(shots) != N_SHOTS:
            errs.append(f"{lang}: {len(shots)} ekran görüntüsü bulundu, beklenen {N_SHOTS}")
        if not os.path.isfile(feat):
            if d in FEATURE_REQUIRED:
                errs.append(f"{lang}: {feat} yok")
            else:
                warns.append(f"{lang}: {os.path.relpath(feat, ROOT)} yok; bu dilde öne çıkan görsele dokunulmayacak (Play varsayılan dilinkini gösterir)")
                feat = None
        for s in shots:
            errs += check(s, SHOT_SIZE)
        if feat and os.path.isfile(feat):
            errs += check(feat, FEATURE_SIZE)
        texts = all_texts.get(lang)
        errs += check_texts(lang, texts)
        plan[lang] = {"shots": shots, "feature": feat, "texts": texts}
    return plan, errs, warns


def main():
    plan, errs, warns = collect()
    dry = (os.environ.get("DRY_RUN", "true").strip().lower() != "false")
    for lang, p in plan.items():
        print(f"{lang}: phoneScreenshots x{len(p['shots'])}, featureGraphic x{1 if p['feature'] else 0}")
        if p["texts"]:
            tx = p["texts"]
            print(f"    metin: başlık {len(tx['title'])}/30 «{tx['title']}», kısa {len(tx['shortDescription'])}/80,"
                  f" uzun {len(tx['fullDescription'])}/4000")
        for f in p["shots"] + ([p["feature"]] if p["feature"] else []):
            print("   ", os.path.relpath(f, ROOT), f"({os.path.getsize(f) // 1024} KB)" if os.path.isfile(f) else "(yok)")
    for w in warns:
        print("::warning::" + w)
    if errs:
        for e in errs:
            print("::error::" + e)
        sys.exit(1)
    if dry:
        print("DRY_RUN: dosyalar geçerli; API çağrılmadı, commit yapılmadı.")
        return

    import google.auth.transport.requests as gr
    import google.oauth2.service_account as sa
    import requests

    cred = sa.Credentials.from_service_account_info(
        json.loads(os.environ["PLAY_SA_JSON"]), scopes=["https://www.googleapis.com/auth/androidpublisher"])
    cred.refresh(gr.Request())
    h = {"Authorization": "Bearer " + cred.token}
    base = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}/edits"
    up = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{PKG}/edits"

    def ok(r):
        if not r.ok:
            print("::error::" + r.text)
            r.raise_for_status()
        return r

    eid = ok(requests.post(base, headers=h)).json()["id"]
    for lang, p in plan.items():
        # 1.3.0: metin — yalnız üç alan (patch), video vb. değişmez
        body = {"language": lang, **p["texts"]}
        ok(requests.patch(f"{base}/{eid}/listings/{lang}", headers=h, json=body))
        print(f"metin {lang}: başlık/kısa/uzun güncellendi")
        kinds = [("phoneScreenshots", p["shots"])] + ([("featureGraphic", [p["feature"]])] if p["feature"] else [])
        for kind, files in kinds:
            ok(requests.delete(f"{base}/{eid}/listings/{lang}/{kind}", headers=h))
            for f in files:
                with open(f, "rb") as fh:
                    r = requests.post(f"{up}/{eid}/listings/{lang}/{kind}", headers={**h, "Content-Type": "image/png"},
                                      params={"uploadType": "media"}, data=fh.read())
                ok(r)
                print(f"yüklendi {lang} {kind} {os.path.basename(f)}")
    hold = (os.environ.get("HOLD") or "").lower() == "true"
    # Play varsayılanı, süren incelemeyi İPTAL EDİP her şeyi yeniden gönderir (ör. incelemedeki sürüm). ERROR_IF_IN_REVIEW: inceleme
    # sürüyorsa hiçbir şey kaydedilmez, iş hata verir (30 Aralık 2026; Android Publisher API edits.commit).
    params = {"changesInReviewBehavior": "ERROR_IF_IN_REVIEW", **({"changesNotSentForReview": "true"} if hold else {})}
    r = requests.post(f"{base}/{eid}:commit", headers=h, params=params)
    if r.status_code == 400 and "CHANGES_ALREADY_IN_REVIEW" in r.text:
        requests.delete(f"{base}/{eid}", headers=h)
        print("::error title=İnceleme sürüyor::Play'de incelenen değişiklik var; bozulmasın diye hiçbir şey kaydedilmedi. "
              "İnceleme bitince yeniden çalıştırın.")
        sys.exit(1)
    auto = False
    if r.status_code == 400 and "must not be set" in r.text:
        # 1.3.0 (sahip kararı): mağaza metni/görselleri 1.3.0 üretim yükseltmesiyle BİRLİKTE incelemeye gidecek. Play
        # "incelemeye gönderme"yi kabul etmiyorsa commit ETME — edit atılır, Play'de hiçbir şey değişmez.
        requests.delete(f"{base}/{eid}", headers=h)
        print("::error title=İncelemeye göndermeden yüklenemedi::Play bu uygulamada değişiklikleri otomatik incelemeye gönderiyor "
              "(changesNotSentForReview kabul edilmedi). Hiçbir şey kaydedilmedi. Seçenekler: Play Console > Yayınlamaya genel bakış > "
              "Yönetilen yayınlama'yı açın ya da hold_for_review=false ile çalıştırın (değişiklikler hemen incelemeye gider).")
        sys.exit(1)
    ok(r)
    print(f"Mağaza görselleri yüklendi (edit {r.json().get('id')})"
          + ("; incelemeye otomatik gönderildi." if auto or not hold else "; incelemeye gönderilmedi (Yayın özeti → Gönder)."))


if __name__ == "__main__":
    main()
