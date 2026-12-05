# Play sürüm notları

`release.yml` (Release AAB), "release_notes_*" girdileri boşsa bu klasördeki dosyaları Play'e "Yenilikler" olarak gönderir.
Her yüklemeden önce metinleri yeni sürüme göre güncelleyin (en çok **500 karakter**, düz metin):

| Dosya | Play dili |
|---|---|
| `tr.txt` | tr-TR |
| `en.txt` | en-US |
| `de.txt` | de-DE |
| `ar.txt` | ar |
| `es.txt` | es-419 ve es-ES (aynı metin) |
| `pt.txt` | pt-BR |
| `ru.txt` | ru-RU |
| `id.txt` | id |

1.3.0'dan itibaren 8 dil (es/pt/ru/id dosyalarını `release.yml` 1.3.0 ile okumaya başlar).

Ayrıntı: docs/25-play-otomatik-yukleme.md
