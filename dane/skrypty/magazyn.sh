#!/usr/bin/env bash
# Synchronizacja danych Parquet z magazynem Cloudflare R2 (API S3, narzędzie rclone).
# W magazynie są tylko aktualne dane Comext w Parquet i spis sum MD5 (ok. 2,8 GB, w darmowym limicie R2 10 GB).
# Surowe pliki 7z i zbiory pochodne (przetworzone/szeregi, wyjscie/) tam nie trafiają: odtwarza się je skryptami.
#
# Użycie:
#   bash dane/skrypty/magazyn.sh pobierz-spis   tylko spis (SPIS_comext.csv), przed 03_comext.R w GitHub Actions
#   bash dane/skrypty/magazyn.sh pobierz        wszystkie dane Parquet, np. na nowym komputerze przed 05–08
#   bash dane/skrypty/magazyn.sh wyslij         dane Parquet i spis do magazynu (zmienione okresy są nadpisywane)
#
# Zmienne środowiskowe (w GitHub Actions jako sekrety repozytorium):
#   MAGAZYN_ENDPOINT   https://<id konta>.r2.cloudflarestorage.com
#   MAGAZYN_KLUCZ_ID   identyfikator klucza API S3
#   MAGAZYN_KLUCZ      klucz API S3
#   MAGAZYN_KOSZYK     nazwa koszyka (bucket)
set -euo pipefail

DANE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${MAGAZYN_ENDPOINT:?Brak MAGAZYN_ENDPOINT}" "${MAGAZYN_KLUCZ_ID:?Brak MAGAZYN_KLUCZ_ID}"
: "${MAGAZYN_KLUCZ:?Brak MAGAZYN_KLUCZ}" "${MAGAZYN_KOSZYK:?Brak MAGAZYN_KOSZYK}"

export RCLONE_CONFIG_MAGAZYN_TYPE=s3
export RCLONE_CONFIG_MAGAZYN_PROVIDER=Cloudflare
export RCLONE_CONFIG_MAGAZYN_ACCESS_KEY_ID="$MAGAZYN_KLUCZ_ID"
export RCLONE_CONFIG_MAGAZYN_SECRET_ACCESS_KEY="$MAGAZYN_KLUCZ"
export RCLONE_CONFIG_MAGAZYN_ENDPOINT="$MAGAZYN_ENDPOINT"
export RCLONE_CONFIG_MAGAZYN_NO_CHECK_BUCKET=true
CEL="magazyn:$MAGAZYN_KOSZYK/przetworzone"
LOKALNIE="$DANE/przetworzone"
OPCJE=(--transfers 8 --checkers 16 --stats 1m --stats-one-line)
FILTR=(--filter "- *.tmp" --filter "+ /SPIS_comext.csv" --filter "+ /comext_pl/**" --filter "+ /comext_ue/**"
       --filter "+ /slowniki/**" --filter "- **")

case "${1:-}" in
  pobierz-spis) rclone copy "$CEL" "$LOKALNIE" "${OPCJE[@]}" --include "/SPIS_comext.csv" ;;
  pobierz)      rclone copy "$CEL" "$LOKALNIE" "${OPCJE[@]}" "${FILTR[@]}" ;;
  wyslij)       rclone copy "$LOKALNIE" "$CEL" "${OPCJE[@]}" "${FILTR[@]}" ;;
  *) echo "Użycie: $0 pobierz-spis | pobierz | wyslij" >&2; exit 2 ;;
esac
