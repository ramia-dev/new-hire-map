#!/usr/bin/env bash
# new-hire-map: repo vitals
# Prints hard facts about a git repo so the map is grounded in data, not guesses.
# Usage: bash vitals.sh [path-to-repo]
# Needs: bash, git, awk, sort, wc. Works on Linux and macOS. Read-only.

REPO="${1:-.}"
# Print paths with spaces/unicode as-is instead of quoted.
git() { command git -c core.quotepath=off "$@"; }
cd "$REPO" 2>/dev/null || { echo "error: cannot cd into $REPO" >&2; exit 1; }
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "error: $REPO is not a git repository (vitals needs git history)" >&2
  exit 1
fi
cd "$(git rev-parse --show-toplevel)" || exit 1

WINDOW="12 months ago"
RECENT="90 days ago"

# Paths that are noise for "where does the work happen" questions.
NOISE='(^|/)(node_modules|vendor|third_party|dist|build|out|target|\.next|coverage|__snapshots__|testdata)/|\.pb\.go$|_pb2\.py$|(\.lock|-lock\.json|\.min\.(js|css)|\.map|\.snap|\.svg|\.png|\.jpe?g|\.gif|\.ico|\.pdf|\.woff2?|\.ttf)$|(^|/)(go\.sum|Cargo\.lock|poetry\.lock|Pipfile\.lock|composer\.lock|Gemfile\.lock|pnpm-lock\.yaml|yarn\.lock|package-lock\.json)$|(^|/)(CHANGELOG|CHANGES|HISTORY|History|NEWS)(\.(md|rst|txt))?$'
SRC_EXT='\.(js|jsx|ts|tsx|mjs|cjs|py|go|rs|java|kt|kts|scala|rb|php|cs|fs|c|h|cc|cpp|hpp|m|mm|swift|dart|ex|exs|erl|clj|lua|sh|sql|vue|svelte|zig|hs|ml|r|jl)$'

BOTS='\[bot\]|^dependabot|^renovate|github-actions|^greenkeeper|^snyk|^allcontributors|^semantic-release'

section() { printf '\n## %s\n' "$1"; }

# Commit counts per human author (bots removed, .mailmap respected). $1 = --since value or empty.
authors() {
  if [ -n "${1:-}" ]; then git log --no-merges --since="$1" --format='%aN' HEAD 2>/dev/null
  else git log --no-merges --format='%aN' HEAD 2>/dev/null; fi \
    | grep -Eiv "$BOTS" | sort | uniq -c | sort -rn
}

# Files changed by human commits. $1 = --since value or empty.
changed_files() {
  if [ -n "${1:-}" ]; then git log --no-merges --since="$1" --name-only --format='@@%aN' HEAD 2>/dev/null
  else git log --no-merges --name-only --format='@@%aN' HEAD 2>/dev/null; fi \
    | BOTS="$BOTS" awk 'BEGIN{b=tolower(ENVIRON["BOTS"])} /^@@/ { skip = (tolower(substr($0,3)) ~ b); next } NF && !skip'
}

ALL_FILES="$(git ls-files)"
SRC_FILES="$(printf '%s\n' "$ALL_FILES" | grep -Ev "$NOISE" | grep -Ei "$SRC_EXT")"

echo "# Repo vitals: $(basename "$(pwd)")"
if [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
  echo "WARNING: shallow clone. History-based numbers (bus factor, hot files, owners) are partial. Run 'git fetch --unshallow' for real numbers."
fi

# ---------------------------------------------------------------- overview
section "Overview"
FIRST="$(git log --reverse --format=%as 2>/dev/null | head -1)"
LAST="$(git log -1 --format=%as 2>/dev/null)"
COMMITS="$(git rev-list --count HEAD 2>/dev/null)"
AUTHORS_ALL="$(authors | grep -c .)"
AUTHORS_YR="$(authors "$WINDOW" | grep -c .)"
N_FILES="$(printf '%s\n' "$ALL_FILES" | grep -c .)"
N_SRC="$(printf '%s\n' "$SRC_FILES" | grep -c .)"
TEST_RE='(^|/)(test|tests|__tests__|spec|specs|e2e)/|[._-](test|spec)\.[a-z]+$|(^|/)test_[^/]+\.py$|_test\.(go|py|rb|exs)$'
N_TEST="$(printf '%s\n' "$SRC_FILES" | grep -Ec "$TEST_RE")"
LOC="0"
if [ -n "$SRC_FILES" ]; then
  LOC="$(printf '%s\n' "$SRC_FILES" | tr '\n' '\0' | xargs -0 cat 2>/dev/null | wc -l | tr -d ' ')"
fi
echo "first_commit: ${FIRST:-unknown}"
echo "last_commit: ${LAST:-unknown}"
echo "default_branch_head: $(git rev-parse --abbrev-ref HEAD 2>/dev/null)"
echo "total_commits: ${COMMITS:-0}"
echo "human_contributors_all_time: $AUTHORS_ALL"
echo "human_contributors_last_12_months: $AUTHORS_YR"
echo "tracked_files: $N_FILES"
echo "source_files: $N_SRC"
echo "source_lines: $LOC"
echo "test_files: $N_TEST"

# ---------------------------------------------------------------- languages
section "Languages (source files by extension)"
printf '%s\n' "$SRC_FILES" | awk -F. 'NF>1 {print tolower($NF)}' | sort | uniq -c | sort -rn | head -8

# ---------------------------------------------------------------- bus factor
section "Bus factor"
SCOPE="last 12 months"
SHORTLOG="$(authors "$WINDOW")"
YR_COMMITS="$(printf '%s\n' "$SHORTLOG" | awk '{s+=$1} END {print s+0}')"
if [ "$YR_COMMITS" -lt 20 ]; then
  SCOPE="all time (fewer than 20 commits in the last 12 months)"
  SHORTLOG="$(authors)"
fi
echo "scope: $SCOPE, bots excluded"
printf '%s\n' "$SHORTLOG" | awk '
  { n[NR]=$1; $1=""; sub(/^ +/,""); name[NR]=$0; total+=n[NR] }
  END {
    if (total==0) { print "bus_factor: unknown (no commits)"; exit }
    acc=0; bf=0
    for (i=1;i<=NR;i++) { acc+=n[i]; bf++; if (acc*2>=total) break }
    print "bus_factor: " bf "  (people who wrote 50% of commits)"
    print "top_authors:"
    for (i=1;i<=NR && i<=5;i++) printf "  %s  %d commits (%.0f%%)\n", name[i], n[i], 100*n[i]/total
  }'

# ---------------------------------------------------------------- hot files
section "Hot files (most-changed by humans, last 12 months; CI config excluded)"
HOT="$(changed_files "$WINDOW" | grep -Ev "$NOISE" | grep -v '^\.github/' | sort | uniq -c | sort -rn)"
if [ -z "$HOT" ]; then
  echo "(no changes in the window; using all time)"
  HOT="$(changed_files | grep -Ev "$NOISE" | grep -v '^\.github/' | sort | uniq -c | sort -rn)"
fi
printf '%s\n' "$HOT" | while read -r c f; do [ -n "$f" ] && [ -e "$f" ] && echo "  $c  $f"; done | head -10

# ---------------------------------------------------------------- active areas
section "Active areas (commits touching each top-level folder, last 90 days)"
AREAS="$(git log --no-merges --since="$RECENT" --name-only --format='@@%H %aN' HEAD 2>/dev/null \
  | BOTS="$BOTS" awk 'BEGIN{b=tolower(ENVIRON["BOTS"])} /^@@/ {c=$1; skip=(tolower(substr($0,44)) ~ b); next} NF && !skip { split($0,p,"/"); top=(index($0,"/")?p[1]"/":"(root)"); k=c SUBSEP top; if(!(k in seen)){seen[k]=1; cnt[top]++} }
         END { for (t in cnt) print cnt[t], t }' | sort -rn | head -8)"
if [ -n "$AREAS" ]; then printf '%s\n' "$AREAS" | sed 's/^/  /'; else echo "  (no commits in the last 90 days)"; fi

# ---------------------------------------------------------------- big files
section "Largest source files (lines)"
if [ -n "$SRC_FILES" ]; then
  printf '%s\n' "$SRC_FILES" | grep -Ev "$TEST_RE" | tr '\n' '\0' | xargs -0 wc -l 2>/dev/null \
    | grep -v ' total$' | sort -rn | head -8
fi

# ---------------------------------------------------------------- landmines
section "Landmines (TODO / FIXME / HACK / XXX markers)"
MARKS="$(git grep -I -n -E '(^|[^A-Za-z])(TODO|FIXME|HACK|XXX)([^A-Za-z]|$)' 2>/dev/null | grep -Ev "^[^:]*($NOISE)")"
N_MARKS="$(printf '%s\n' "$MARKS" | grep -c .)"
echo "total_markers: $N_MARKS"
if [ "$N_MARKS" -gt 0 ]; then
  echo "by_type:"
  for t in FIXME HACK XXX TODO; do
    k="$(printf '%s\n' "$MARKS" | grep -c "$t")"; [ "$k" -gt 0 ] && echo "  $t: $k"
  done
  echo "worst_files:"
  printf '%s\n' "$MARKS" | cut -d: -f1 | sort | uniq -c | sort -rn | head -5 | sed 's/^/  /'
  echo "samples (worst first):"
  { printf '%s\n' "$MARKS" | grep -E 'FIXME|HACK|XXX'; printf '%s\n' "$MARKS" | grep -Ev 'FIXME|HACK|XXX'; } \
    | grep . | head -5 | cut -c1-160 | sed 's/^/  /'
fi

# ---------------------------------------------------------------- build & run surface
section "Manifests, build and CI files"
printf '%s\n' "$ALL_FILES" | grep -Ev "$NOISE" | grep -E '(^|/)(package\.json|pyproject\.toml|setup\.py|setup\.cfg|requirements[^/]*\.txt|go\.mod|Cargo\.toml|pom\.xml|build\.gradle(\.kts)?|settings\.gradle(\.kts)?|Gemfile|composer\.json|mix\.exs|[^/]+\.csproj|[^/]+\.sln|Makefile|justfile|Justfile|Taskfile\.ya?ml|Dockerfile[^/]*|docker-compose[^/]*\.ya?ml|compose\.ya?ml|\.gitlab-ci\.yml|Jenkinsfile|turbo\.json|nx\.json|pnpm-workspace\.yaml|lerna\.json|\.env\.example|\.tool-versions|\.nvmrc|\.python-version)$|^\.github/workflows/' \
  | awk -F/ '{print NF-1, $0}' | sort -n | cut -d' ' -f2- | head -25 | sed 's/^/  /'

if [ -f package.json ]; then
  section "package.json scripts"
  if command -v node >/dev/null 2>&1; then
    node -e 'const p=require("./package.json");const s=p.scripts||{};for(const k of Object.keys(s))console.log("  "+k+": "+s[k]);if(p.main)console.log("  (main: "+p.main+")");if(p.bin)console.log("  (bin: "+JSON.stringify(p.bin)+")");if(p.engines)console.log("  (engines: "+JSON.stringify(p.engines)+")")' 2>/dev/null
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import json;p=json.load(open("package.json"));[print("  %s: %s"%(k,v)) for k,v in (p.get("scripts") or {}).items()];p.get("main") and print("  (main: %s)"%p["main"])' 2>/dev/null
  else
    grep -A30 '"scripts"' package.json | head -30
  fi
fi

for mf in Makefile justfile Justfile; do
  if [ -f "$mf" ]; then
    section "$mf targets"
    grep -E '^[A-Za-z0-9][A-Za-z0-9_.-]*:([^=]|$)' "$mf" | cut -d: -f1 | sort -u | head -20 | sed 's/^/  /'
  fi
done

# ---------------------------------------------------------------- owners
section "Ownership"
CO="$(printf '%s\n' "$ALL_FILES" | grep -E '^(\.github/|docs/)?CODEOWNERS$' | head -1)"
if [ -n "$CO" ]; then
  echo "codeowners_file: $CO"
  grep -Ev '^\s*(#|$)' "$CO" | head -10 | sed 's/^/  /'
else
  echo "codeowners_file: none"
fi
echo "most_active_last_90_days:"
authors "$RECENT" | head -5 | sed 's/^/  /'

# ---------------------------------------------------------------- docs
section "Docs present"
printf '%s\n' "$ALL_FILES" | grep -Ei '^(readme|contributing|architecture|development|hacking|security|agents|claude)(\.[a-z]+)?$|^docs?/[^/]+\.(md|mdx|rst)$|^adr/|/adr/' | head -15 | sed 's/^/  /'

echo
echo "(end of vitals)"
