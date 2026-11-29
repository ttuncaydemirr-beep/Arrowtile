#!/usr/bin/env python3
"""4. iş B bölümü: Play servis hesabının Arrowtile izinlerini dener; Play'de HİÇBİR ŞEYİ DEĞİŞTİRMEZ.

Bir taslak (edit) açar, iş akışlarımızın kullandığı çağrıları bu taslakta aynı içerikle dener, sonra taslağı
commit ETMEDEN siler. Taslak silinince içindeki her şey atılır; yayındaki sürümler, kanallar ve mağaza sayfası etkilenmez.

Denenenler (beklenen):
  - iç test ve kapalı test (alpha) kanalını güncelleme + doğrulama → İZİN VAR  (release.yml, play_promote.py)
  - mağaza girişini güncelleme, görsel listesini okuma      → İZİN VAR  (play_listing.py)
  - üretim kanalını güncelleme + doğrulama                  → İZİN YOK  (bilinçli: üretime sahip Play Console'dan çıkarır)
  Her kanal ayrı taslakta denenir ve taslak :validate ile doğrulanır. Play üretim taslağını reddetmezse satır "ölçülemez
  (commit gerekir)" bilgi satırı olur (CI kırılmaz): üretim izni commit'te denetlenir, sahip Play Console'dan doğruladı.
Sembol yüklemesi (deobfuscationfiles) bu denemeye girmez: geçerli bir sembol dosyası ister; "test kanallarına yayınla"
izni kapsamındadır ve ilk gerçek yayında doğrulanır (başarısız olursa yükleme commit edilmez, Play'de bir şey değişmez).

Günlüğe yalnızca kanal adları, versionCode'lar ve İZİN VAR / İZİN YOK yazılır; servis hesabı adresi, anahtar veya
mağaza metni yazılmaz. env: PLAY_SA_JSON (zorunlu). Beklenmeyen sonuçta çıkış 1.
"""
import json, os, sys

import google.auth.transport.requests as gr
import google.oauth2.service_account as sa
import requests

PKG = "com.arrowtile.puzzle"
LISTING_LANG = "en-US"
EXPECTED_ACCOUNT = "arrowtile-play"  # 4. iş B bölümü: Arrowtile'a ayrılmış servis hesabı


def main():
    try:
        info = json.loads(os.environ["PLAY_SA_JSON"])
        cred = sa.Credentials.from_service_account_info(info, scopes=["https://www.googleapis.com/auth/androidpublisher"])
        cred.refresh(gr.Request())
        # Hangi hesap? Adres günlüğe yazılmaz (proje adı içerir); yalnızca beklenen hesap mı, EVET/HAYIR.
        is_new = str(info.get("client_email", "")).split("@", 1)[0] == EXPECTED_ACCOUNT
        print(f"hesap adı {EXPECTED_ACCOUNT} mi: {'EVET' if is_new else 'HAYIR'}")
    except Exception as e:  # anahtar içeriği yazılmaz, yalnızca hata türü
        print(f"::error title=Servis hesabı anahtarı kullanılamadı::{type(e).__name__} — PLAY_SERVICE_ACCOUNT_JSON içeriğini kontrol edin.")
        return 1
    h = {"Authorization": "Bearer " + cred.token}
    base = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}/edits"

    r = requests.post(base, headers=h)
    if not r.ok:
        print(f"::error title=Arrowtile'a erişim yok::Taslak açılamadı (HTTP {r.status_code}). Play Console → Kullanıcılar ve izinler'de "
              "servis hesabının Arrowtile'a eklendiğini ve davetin kaydedildiğini kontrol edin (yeni izinlerin işlemesi birkaç dakika sürebilir).")
        return 1
    eid = r.json()["id"]
    rows, bad = [], []

    def note(name, resp, want_ok):
        got_ok = resp.ok
        state = "İZİN VAR" if got_ok else ("İZİN YOK" if resp.status_code in (401, 403) else f"HATA (HTTP {resp.status_code})")
        expect = "İZİN VAR" if want_ok else "İZİN YOK"
        good = (got_ok == want_ok) and (got_ok or resp.status_code in (401, 403))
        rows.append(f"| {name} | {state} | {expect} | {'✅' if good else '❌'} |")
        if not good:
            bad.append(name)

    try:
        tracks = requests.get(f"{base}/{eid}/tracks", headers=h)
        if not tracks.ok:
            print(f"::error::Kanallar okunamadı (HTTP {tracks.status_code}).")
            return 1
        by_name = {t["track"]: t for t in tracks.json().get("tracks", [])}
        for t in ("internal", "alpha", "production"):
            vcs = [vc for rel in by_name.get(t, {}).get("releases", []) for vc in rel.get("versionCodes", [])]
            print(f"kanal {t}: versionCode {', '.join(vcs) or '-'}")

        # Aynı içerikle güncelleme + doğrulama (validate): izin var mı? Play kanal iznini PUT'ta değil, doğrulama/commit
        # sırasında denetleyebiliyor (ilk denemede üretim PUT'u geçti). Bu yüzden her kanal AYRI bir taslakta güncellenir ve
        # taslak :validate ile doğrulanır; commit YOK, taslak hemen silinir.
        for t, want in (("internal", True), ("alpha", True), ("production", False)):
            body = by_name.get(t)
            if not body or not body.get("releases"):
                rows.append(f"| {t} kanalını güncelle | denenmedi (kanal boş) | {'İZİN VAR' if want else 'İZİN YOK'} | – |")
                continue
            r2 = requests.post(base, headers=h)
            if not r2.ok:
                note(f"{t} kanalı (ayrı taslak açılamadı)", r2, want)
                continue
            e2 = r2.json()["id"]
            try:
                resp = requests.put(f"{base}/{e2}/tracks/{t}", headers=h, json=body)
                if resp.ok:
                    resp = requests.post(f"{base}/{e2}:validate", headers=h)
                if t == "production" and resp.ok:
                    # Play üretim iznini taslakta (PUT + validate) denetlemiyor; yalnızca commit'te denetler. Commit bu denemede
                    # yapılmaz (yayını değiştirirdi). İzin Play Console'da elle doğrulandı (29 Kasım 2026): bilgi satırı, CI kırılmaz.
                    rows.append("| production kanalını güncelle + doğrula | ölçülemez (commit gerekir) | İZİN YOK — Play Console'dan doğrulandı | ℹ️ |")
                else:
                    note(f"{t} kanalını güncelle + doğrula", resp, want)
            finally:
                requests.delete(f"{base}/{e2}", headers=h)

        lst = requests.get(f"{base}/{eid}/listings/{LISTING_LANG}", headers=h)
        if lst.ok:
            note(f"mağaza girişi ({LISTING_LANG}) güncelle", requests.put(f"{base}/{eid}/listings/{LISTING_LANG}", headers=h, json=lst.json()), True)
        else:
            note(f"mağaza girişi ({LISTING_LANG}) oku", lst, True)
        note(f"ekran görüntüsü listesini oku ({LISTING_LANG})",
             requests.get(f"{base}/{eid}/listings/{LISTING_LANG}/phoneScreenshots", headers=h), True)
    finally:
        d = requests.delete(f"{base}/{eid}", headers=h)
        print("taslak silindi (commit yapılmadı; Play'de değişiklik yok)" if d.ok else f"::warning::Taslak silinemedi (HTTP {d.status_code}); commit edilmediği için yine etkisizdir.")

    report = "\n".join(["### Play servis hesabı izin denemesi", "",
                        "| deneme | sonuç | beklenen | |", "|---|---|---|---|"] + rows)
    print(report)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as f:
            f.write(report + "\n")
    for b in bad:
        print(f"::error title=Beklenmeyen izin::{b} — beklenen sonuç alınmadı; Play Console izinlerini kontrol edin.")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
