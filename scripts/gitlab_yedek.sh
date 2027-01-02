#!/usr/bin/env bash
# arrowtile kaynak kodunun GitLab'daki gizli yedegi.
# Derleme ciktisi, otomatik paket guncelleme ve deneme dallari kopyalanmaz.
# CIKAR listesindeki anahtar/ayar dosyalari kopyanin butun gecmisinden cikarilir; GitHub'daki asil depoya dokunulmaz.
# Hicbir zaman --force ya da silme yapmaz: GitHub'da gecmis bozulursa yedek ezilmez, is hata verir.
# Kullanim: gitlab_yedek.sh <kaynak-adres> <yedek-adres>
set -euo pipefail
SRC="$1"; DST="$2"
HARIC='^refs/heads/(dependabot/|shots/|storeshots$|crashcheck$)'
YASAK='\.(jks|keystore|enc|p12|pfx|pem|pepk|key|gpg|pgp|asc|tar|tgz|gz|zip|7z|rar|b64|base64)$|(^|/)key\.properties$|service.?account|google-services\.json$|(^|/)\.env'
CIKAR=()
W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
git init -q --bare "$W/kaynak"; cd "$W/kaynak"

git ls-remote --heads --tags --refs "$SRC" | awk '{print $2}' | grep -vE "$HARIC" > ../refler
grep -qx 'refs/heads/main' ../refler || { echo "HATA: ana dal bulunamadi"; exit 1; }
sed 's#.*#+&:&#' ../refler | git fetch -q --no-tags --stdin "$SRC"
echo "Kopyalanacak dal ve etiket: $(wc -l < ../refler)"

if [ "${#CIKAR[@]}" -gt 0 ]; then
  printf '%s\n' "${CIKAR[@]}" > ../cikar
  git ls-tree -r refs/heads/main | awk -F'\t' 'NR==FNR{c[$0]=1;next} !($2 in c)' ../cikar - > ../asil
  git filter-repo --quiet --force --preserve-commit-hashes --invert-paths --paths-from-file ../cikar
  git ls-tree -r refs/heads/main | cmp - ../asil || { echo "HATA: ana dal, cikarilan dosyalar disinda da degisti"; exit 1; }
  echo "Anahtar dosyalari kopyadan cikarildi; ana dalin geri kalani birebir ayni"
fi

git log --all -m --format= --name-only | sort -u > ../adlar
if grep -niE "$YASAK" ../adlar; then echo "HATA: anahtar benzeri dosya var, yedek durduruldu"; exit 1; fi
echo "Gecmiste $(wc -l < ../adlar) dosya adi tarandi, anahtar benzeri dosya yok"

git push -q "$DST" refs/heads/main:refs/heads/main
sed 's#.*#&:&#' ../refler | xargs git push -q "$DST"
echo "Gonderildi"

echo "Geri acma testi"
git clone -q --mirror "$DST" "$W/geri"
git -C "$W/geri" fsck --full --no-dangling
H=0
while read -r r; do
  [ "$(git rev-parse "$r")" = "$(git -C "$W/geri" rev-parse -q --verify "$r" || true)" ] || { echo "FARKLI: $r"; H=1; }
done < ../refler
[ "$H" = 0 ] || { echo "HATA: yedek kaynakla ayni degil"; exit 1; }
git clone -q "$W/geri" "$W/acik" -b main
echo "Ana dal acildi: $(git -C "$W/acik" ls-files | wc -l) dosya, surum $(grep -m1 '^version:' "$W/acik/flutter/arrowtile/pubspec.yaml")"
echo "Yedek boyutu: $(du -sh "$W/geri" | cut -f1)"
echo "YEDEK TAMAM"
