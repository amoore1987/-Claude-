#!/usr/bin/env bash
# Checks that this machine has what the Jen Jenivive site repo needs.
# Run from anywhere: bash scripts/check-setup.sh
# Read-only: installs and changes nothing.

cd "$(dirname "$0")/.." || exit 1

missing=0
optional=0

ok()   { printf '  OK       %s\n' "$1"; }
bad()  { printf '  MISSING  %s\n           fix: %s\n' "$1" "$2"; missing=$((missing + 1)); }
warn() { printf '  OPTIONAL %s\n           fix: %s\n' "$1" "$2"; optional=$((optional + 1)); }

echo "Required"

if command -v git >/dev/null 2>&1; then
  ok "git ($(git --version | awk '{print $3}'))"
else
  bad "git" "xcode-select --install"
fi

if command -v python3 >/dev/null 2>&1 && python3 -c 'import sys; sys.exit(sys.version_info < (3, 8))' 2>/dev/null; then
  ok "python3 ($(python3 -c 'import platform; print(platform.python_version())'))"
  have_python=1
else
  bad "python3 3.8 or newer (serves the site locally)" "xcode-select --install, or brew install python"
  have_python=0
fi

for f in index.html css/style.css js/main.js js/books-data.js build/inline_artifact.py; do
  if [ -s "$f" ]; then ok "$f"; else bad "$f" "git pull, or re-clone the repo"; fi
done

covers=$(find assets/covers -name '*.webp' 2>/dev/null | wc -l | tr -d ' ')
if [ "$covers" -ge 150 ]; then
  ok "product covers ($covers images)"
else
  bad "product covers (found $covers, expected about 154)" "git pull, or re-clone the repo"
fi

fonts=$(find assets/fonts -name '*.woff2' 2>/dev/null | wc -l | tr -d ' ')
if [ "$fonts" -ge 1 ]; then
  ok "fonts ($fonts files)"
else
  bad "fonts in assets/fonts" "git pull, or re-clone the repo"
fi

echo
echo "Optional"

if [ "$have_python" = 1 ] && python3 -c 'import PIL' 2>/dev/null; then
  ok "Pillow ($(python3 -c 'import PIL; print(PIL.__version__)'))"
else
  warn "Pillow (only for rebuilding dist/jenjenivive.html)" "python3 -m pip install --user Pillow"
fi

if [ "$have_python" = 1 ]; then
  if python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 8000))' 2>/dev/null; then
    ok "port 8000 is free"
  else
    warn "port 8000 is in use" "serve on another port: python3 -m http.server 8080"
  fi
fi

if command -v claude >/dev/null 2>&1; then
  ok "Claude Code CLI"
else
  warn "Claude Code CLI (only for running Claude in a terminal here)" "see https://code.claude.com/docs"
fi

if [ "$(uname)" = "Darwin" ]; then
  if [ -d "/Applications/Claude.app" ] || [ -d "$HOME/Applications/Claude.app" ]; then
    ok "Claude desktop app"
  else
    warn "Claude desktop app (needed for Remote Control from cloud sessions)" "install it from claude.ai/download"
  fi
fi

echo
if [ "$missing" -eq 0 ]; then
  echo "All set. $optional optional item(s) flagged."
  echo "Start the site with: python3 -m http.server 8000"
else
  echo "$missing required item(s) missing, $optional optional item(s) flagged."
  exit 1
fi
