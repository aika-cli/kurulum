#!/bin/sh
# AIKA kapalı beta kurulumu (Linux ve macOS). Davet kodunu sorar, son sürümü indirir,
# SHA-256 özetini denetler, `aika kur` ile kurar ve kodu `aika login` ile kaydeder.
# Kullanım: curl -fsSL https://raw.githubusercontent.com/aika-cli/kurulum/main/kur.sh | sh
set -u
repo=aika-cli/aika
api=https://api.github.com

case "$(uname -s)/$(uname -m)" in
    Linux/x86_64 | Linux/amd64) asset=aika-linux-x86_64 ;;
    Darwin/arm64 | Darwin/aarch64) asset=aika-macos-aarch64 ;;
    *)
        echo "AIKA bu sistemde çalışmıyor ($(uname -s) $(uname -m)): Linux x86_64 ya da Apple çipli Mac gerekir."
        exit 1
        ;;
esac
command -v curl >/dev/null 2>&1 || { echo "curl bulunamadı; önce curl'ü kurun."; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
    digest() { sha256sum "$1" | cut -d' ' -f1; }
else
    digest() { shasum -a 256 "$1" | cut -d' ' -f1; }
fi

echo
echo "AIKA kapalı beta kurulumu"
# The script itself arrives on standard input, so the code is read from the terminal.
if ! [ -r /dev/tty ]; then
    echo "Terminal bulunamadı; kurulumu bir terminalde çalıştırın."
    exit 1
fi
printf "Davet kodunu yapıştırıp Enter'a basın (ekranda görünmez): "
stty -echo </dev/tty 2>/dev/null
IFS= read -r code </dev/tty
stty echo </dev/tty 2>/dev/null
echo
code=$(printf '%s' "$code" | tr -d ' \t\r\n')
if [ -z "$code" ]; then
    echo "Davet kodu girilmedi; hiçbir şey yapılmadı."
    exit 1
fi

folder=$(mktemp -d 2>/dev/null || mktemp -d -t aika-kurulum)
trap 'rm -rf "$folder"' EXIT INT TERM
auth="Authorization: Bearer $code"

status=$(curl -sS -o "$folder/release.json" -w '%{http_code}' -H "$auth" \
    -H 'Accept: application/vnd.github+json' -H 'User-Agent: aika-kurulum' \
    "$api/repos/$repo/releases/latest") || status=000
case "$status" in
    200) ;;
    401) echo "Davet kodu kabul edilmedi: yanlış kopyalanmış ya da süresi dolmuş olabilir. Kodu veren kişiden yenisini isteyin."; exit 1 ;;
    403 | 404) echo "Bu davet koduyla AIKA görülemiyor. Kodu veren kişiden yenisini isteyin."; exit 1 ;;
    *) echo "GitHub'a ulaşılamadı (HTTP $status); internet bağlantısını kontrol edip yeniden deneyin."; exit 1 ;;
esac

# The API address of an asset by its name: in each asset "url" comes before "name".
asset_url() {
    tr ',' '\n' <"$folder/release.json" | awk -v want="$1" '
        /"url": *"https:\/\/api\.github\.com\/repos\/[^"]*\/releases\/assets\/[0-9]+"/ {
            match($0, /https:[^"]*/); last = substr($0, RSTART, RLENGTH)
        }
        $0 ~ "\"name\": *\"" want "\"" { if (last != "") { print last; exit } }
    '
}
program_url=$(asset_url "$asset")
digest_url=$(asset_url "$asset.sha256")
release_name=$(tr ',' '\n' <"$folder/release.json" | sed -n 's/^ *"name": *"\(AIKA[^"]*\)".*/\1/p' | head -n 1)
if [ -z "$program_url" ] || [ -z "$digest_url" ]; then
    echo "Son sürümde (${release_name:-?}) bu sistemin programı ($asset) yok."
    exit 1
fi

file="$folder/aika"
echo "${release_name:-AIKA} indiriliyor…"
get() {
    curl -fsSL -H "$auth" -H 'Accept: application/octet-stream' -H 'User-Agent: aika-kurulum' -o "$2" "$1"
}
if ! get "$program_url" "$file" || ! get "$digest_url" "$file.sha256"; then
    echo "İndirme yarıda kaldı; yeniden deneyin."
    exit 1
fi
expected=$(cut -d' ' -f1 <"$file.sha256" | tr 'A-F' 'a-f')
if [ "$(digest "$file")" != "$expected" ]; then
    echo "İndirilen program özetiyle tutmuyor; kurulmadı. Yeniden deneyin."
    exit 1
fi
chmod +x "$file"
if ! "$file" kur </dev/tty; then
    echo "Kurulum tamamlanmadı; yukarıdaki iletiye bakın."
    exit 1
fi
if ! printf '%s\n' "$code" | "$file" login; then
    echo "AIKA kuruldu ama davet kodu kaydedilemedi; yeni bir terminalde aika giriş yazıp kodu yeniden girin."
    exit 1
fi
echo
echo "Hazır. Yeni bir terminal açın, projenizin klasörüne gidin ve aika yazın."
