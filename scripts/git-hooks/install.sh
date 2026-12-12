#!/bin/sh
# Installs the tracked pre-push hook next to the existing local hooks.
# core.hooksPath is left alone: setting it would disable the graphify hooks.
set -e
cd "$(git rev-parse --show-toplevel)"
hook="$(git rev-parse --git-common-dir)/hooks/pre-push"
if [ -f "$hook" ] && ! grep -q "scripts/git-hooks/pre-push" "$hook"; then
  echo "A different pre-push hook already exists: $hook" >&2
  exit 1
fi
cat > "$hook" <<'HOOK'
#!/bin/sh
script="$(git rev-parse --show-toplevel)/scripts/git-hooks/pre-push"
[ -f "$script" ] || exit 0
exec sh "$script" "$@"
HOOK
chmod +x "$hook"
echo "Installed: $hook"
