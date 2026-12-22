#!/usr/bin/env bash
# Membuat DriverSD.exe, DriverSD-Tools.exe dan DriverSD-Adrenalin.exe dari Install-SD.ps1.
# Butuh: x86_64-w64-mingw32-gcc dan x86_64-w64-mingw32-windres (paket gcc-mingw-w64-x86-64).
# Jalankan ulang setiap kali Install-SD.ps1 diubah, karena script ditanam di dalam EXE.
set -euo pipefail
cd "$(dirname "$0")"
ROOT=..
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT

# Script harus ASCII murni: Windows PowerShell 5.1 membaca file tanpa BOM sebagai ANSI.
if LC_ALL=C grep -nP '[^\x00-\x7F]' "$ROOT/Install-SD.ps1"; then
    echo "Install-SD.ps1 berisi karakter non-ASCII" >&2; exit 1
fi

# Tanam script (dengan akhir baris CRLF) sebagai array byte.
python3 - "$ROOT/Install-SD.ps1" "$OUT/script.h" <<'PY'
import sys
data = open(sys.argv[1], 'rb').read().replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
with open(sys.argv[2], 'w') as f:
    f.write('static const unsigned char SCRIPT_PS1[] = {\n')
    for i in range(0, len(data), 16):
        f.write('  ' + ', '.join('0x%02x' % b for b in data[i:i+16]) + ',\n')
    f.write('};\n#define SCRIPT_PS1_LEN %d\n' % len(data))
PY

# Versi untuk Properties dan judul jendela: tag rilis yang diisi workflow ke $SdtTag.
# Di build lokal $SdtTag masih berupa penanda.
VERSI=$(sed -n "s/^\$SdtTag *= *'\([^']*\)'.*/\1/p" "$ROOT/Install-SD.ps1" | tr -d '\r')
if [[ $VERSI =~ ^v1\.0\.0-pre\.([0-9]{1,5})$ ]]; then
    NOMOR=${BASH_REMATCH[1]}
elif [[ $VERSI == __*__ ]]; then
    VERSI="build lokal"; NOMOR=0
else
    echo "versi di \$SdtTag tidak dikenali: '$VERSI'" >&2; exit 1
fi

bangun() { # nama-exe deskripsi [flag tambahan]
    local exe=$1 desk=$2; shift 2
    x86_64-w64-mingw32-windres -I. -DNAMA_EXE="\\\"$exe\\\"" -DDESKRIPSI="\\\"$desk\\\"" \
        -DNOMOR="$NOMOR" -DNOMOR_TEKS="\\\"$NOMOR\\\"" -DVERSI="\\\"$VERSI\\\"" \
        DriverSD.rc -O coff -o "$OUT/res.o"
    x86_64-w64-mingw32-gcc -std=c11 -O2 -s -Wall -Wextra -Werror -municode -static \
        -DVERSI="L\"$VERSI\"" -I"$OUT" "$@" DriverSD.c "$OUT/res.o" -o "$ROOT/$exe"
    echo "dibuat: $exe ($(stat -c %s "$ROOT/$exe") byte)"
}

bangun DriverSD.exe       "DriverSD - driver Steam Deck LCD + Adrenalin + Steam Deck Tools"
bangun DriverSD-Tools.exe "DriverSD - Steam Deck Tools saja" -DHANYA_TOOLS
bangun DriverSD-Adrenalin.exe "DriverSD - AMD Software Adrenalin saja" -DHANYA_ADRENALIN
