dir="$FIRSTMATE_DIR"
parent=$(dirname "$dir")

if [ ! -e "$dir" ]; then
  mkdir -p "$parent"
  tmp=$(mktemp -d "$parent/.firstmate.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 1' HUP INT TERM

  git clone https://github.com/kunchenguid/firstmate "$tmp/firstmate"
  cp -rL --no-preserve=mode "$FIRSTMATE_SEED/." "$tmp/firstmate/"
  mv -T "$tmp/firstmate" "$dir"

  rm -rf "$tmp"
  trap - EXIT HUP INT TERM
elif [ ! -e "$dir/.git" ]; then
  echo "fm: $dir exists but is not a git checkout" >&2
  exit 1
fi

cd "$dir"
exec claude "$@"
