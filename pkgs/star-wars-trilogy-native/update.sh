#!/usr/bin/env nix-shell
#!nix-shell -i bash -p curl jq gnugrep gawk coreutils
set -euo pipefail

dir=pkgs/star-wars-trilogy-native
rev=$(grep -oP 'rev = "\K[0-9a-f]{40}' "$dir/default.nix")
raw="https://raw.githubusercontent.com/snicolast/StarWarsTrilogyNative/$rev"

sri() {
  nix --extra-experimental-features nix-command hash convert --hash-algo sha256 --to sri "$1"
}

deps_txt=$(curl -fsSL "$raw/third_party/deps.txt")
cmakelists=$(curl -fsSL "$raw/CMakeLists.txt")

json='{}'
while read -r name file url hash _; do
  case "$name" in '' | '#'* | SDL3) continue ;; esac
  json=$(jq --arg n "$name" --arg f "$file" --arg u "$url" --arg h "$(sri "$hash")" \
    '.[$n] = { file: $f, urls: [ $u ], hash: $h }' <<<"$json")
done <<<"$deps_txt"

mapfile -t ft_urls < <(awk '/set\(FREETYPE_URL/ { on = 1; next } on { for (i = 1; i <= NF; i++) if ($i ~ /^https:/) { u = $i; sub(/\)$/, "", u); print u } } on && /\)/ { exit }' <<<"$cmakelists")
ft_hash=$(awk '/FetchContent_Declare\(freetype/ { on = 1 } on && /URL_HASH/ { sub(/.*SHA256=/, ""); print; exit }' <<<"$cmakelists")
if [ "${#ft_urls[@]}" -eq 0 ] || [ -z "$ft_hash" ]; then
  echo "could not find FreeType in CMakeLists.txt at $rev" >&2
  exit 1
fi
json=$(jq --arg f "$(basename "${ft_urls[0]}")" --arg h "$(sri "$ft_hash")" \
  '.FreeType = { file: $f, urls: $ARGS.positional, hash: $h }' --args "${ft_urls[@]}" <<<"$json")

jq --sort-keys . <<<"$json" >"$dir/deps.json"
