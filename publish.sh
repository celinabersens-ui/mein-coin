#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SITE_DIR="${SITE_DIR:-$SCRIPT_DIR}"

green='\033[0;32m'
yellow='\033[0;33m'
red='\033[0;31m'
reset='\033[0m'

info()  { printf "${green}✓ %s${reset}\n" "$*"; }
warn()  { printf "${yellow}! %s${reset}\n" "$*"; }
fail()  { printf "${red}Fehler: %s${reset}\n" "$*" >&2; exit 1; }

require() {
  command -v "$1" >/dev/null 2>&1 || fail "'$1' wurde nicht gefunden."
}

check_site() {
  [[ -f "$SITE_DIR/index.html" ]] || fail "Keine index.html in: $SITE_DIR"
}

serve_site() {
  check_site
  require python3

  local port="${1:-8080}"
  info "Lokaler Server startet."
  printf "Öffne im Browser: http://localhost:%s\n" "$port"
  printf "Beenden mit Strg+C.\n\n"

  cd "$SITE_DIR"
  python3 -m http.server "$port"
}

configure_git_identity() {
  local login user_id

  if ! git config user.name >/dev/null 2>&1; then
    login="$(gh api user --jq '.login')"
    git config user.name "$login"
  fi

  if ! git config user.email >/dev/null 2>&1; then
    login="$(gh api user --jq '.login')"
    user_id="$(gh api user --jq '.id')"
    git config user.email "${user_id}+${login}@users.noreply.github.com"
  fi
}

deploy_github_pages() {
  check_site
  require git
  require gh

  local repo="${1:-memecoin-site}"
  local full_repo payload page_url

  if ! gh auth status >/dev/null 2>&1; then
    warn "GitHub-Anmeldung wird geöffnet."
    gh auth login --web --git-protocol https
  fi

  cd "$SITE_DIR"
  touch .nojekyll

  if [[ ! -d .git ]]; then
    git init
  fi

  git branch -M main
  configure_git_identity

  git add -A
  if ! git diff --cached --quiet; then
    git commit -m "Deploy meme coin website"
  else
    info "Keine neuen Dateiänderungen."
  fi

  if ! git remote get-url origin >/dev/null 2>&1; then
    if gh repo view "$repo" >/dev/null 2>&1; then
      full_repo="$(gh repo view "$repo" --json nameWithOwner --jq '.nameWithOwner')"
      git remote add origin "https://github.com/${full_repo}.git"
      git push -u origin main
    else
      gh repo create "$repo" \
        --public \
        --source=. \
        --remote=origin \
        --push \
        --description "Official meme coin website"
    fi
  else
    git push -u origin main
  fi

  full_repo="$(gh repo view --json nameWithOwner --jq '.nameWithOwner')"
  payload='{"build_type":"legacy","source":{"branch":"main","path":"/"}}'

  if gh api "repos/${full_repo}/pages" >/dev/null 2>&1; then
    printf '%s' "$payload" | gh api \
      --method PUT \
      -H "Accept: application/vnd.github+json" \
      "repos/${full_repo}/pages" \
      --input - >/dev/null
  else
    printf '%s' "$payload" | gh api \
      --method POST \
      -H "Accept: application/vnd.github+json" \
      "repos/${full_repo}/pages" \
      --input - >/dev/null
  fi

  # Nach dem erstmaligen Aktivieren einen Build anstoßen.
  gh api --method POST "repos/${full_repo}/pages/builds" >/dev/null 2>&1 || true

  page_url="$(gh api "repos/${full_repo}/pages" --jq '.html_url' 2>/dev/null || true)"
  if [[ -z "$page_url" || "$page_url" == "null" ]]; then
    page_url="https://${full_repo%%/*}.github.io/${full_repo##*/}/"
  fi

  info "Dateien wurden zu GitHub hochgeladen."
  printf "\nÖffentliche Webseite:\n%s\n\n" "$page_url"
  warn "Beim ersten Start kann die Veröffentlichung einige Minuten dauern."
}

show_help() {
  cat <<'EOF'
Meme-Coin-Webseite starten oder veröffentlichen

Lokale Vorschau:
  ./publish.sh serve
  ./publish.sh serve 3000

Kostenlos über GitHub Pages veröffentlichen:
  ./publish.sh deploy
  ./publish.sh deploy mein-coin

Voraussetzungen für die Veröffentlichung:
  - Git
  - GitHub CLI: gh
  - Ein GitHub-Konto

Bei späteren Änderungen denselben Deploy-Befehl erneut ausführen:
  ./publish.sh deploy mein-coin
EOF
}

command="${1:-help}"
case "$command" in
  serve)
    serve_site "${2:-8080}"
    ;;
  deploy)
    deploy_github_pages "${2:-memecoin-site}"
    ;;
  help|-h|--help)
    show_help
    ;;
  *)
    fail "Unbekannter Befehl '$command'. Nutze: ./publish.sh help"
    ;;
esac
