#!/usr/bin/env bash
# =============================================================================
# Script: setup.sh
#
# Purpose:
#   Turns a repository created from the Blueprint.Angular template into a
#   ready-to-use project in one go. Removes itself when finished.
#
# Steps:
#   - Keeps the library with its demo app (--type library), or only the app (--type app)
#   - Replaces the template name, package name, repository URL, and description
#   - Renames the Angular projects
#   - Adds the npm scope of the repository owner to .npmrc
#   - Updates author and license year
#   - Enables the GitHub workflows (renames *.yml.disabled to *.yml)
#   - Removes the blueprint section from README.md
#   - Installs the dependencies and formats the result
#   - Optionally creates the GitHub environment and restricts the default
#     GitHub Actions token to read-only via the GitHub CLI (gh)
#   - Deletes this script
#
# Usage:
#   ./setup.sh                      # interactive, defaults from git remote and folder name
#   ./setup.sh --name My.Project --description "My project" --yes
#   ./setup.sh --name My.App --type app --yes
#   ./setup.sh --help
#
#   Execute the script, do not source it ("source setup.sh" / ". setup.sh"):
#   sourcing runs it in your current shell, where "exit" closes the terminal.
# =============================================================================

# Refuse to run when sourced: "exit" and "set -e" would kill the calling shell.
if [ "${BASH_SOURCE[0]}" != "$0" ]; then
  printf '\033[1;31merror:\033[0m Do not source setup.sh. Run it instead: ./setup.sh %s\n' "$*" >&2
  return 1
fi

set -euo pipefail

# ------------------------------------------------------------
# Template values (replaced in the new repository)
# ------------------------------------------------------------
TEMPLATE_NAME="Blueprint.Angular"
TEMPLATE_OWNER="Neskatin"
TEMPLATE_SLUG="${TEMPLATE_OWNER}/${TEMPLATE_NAME}"
TEMPLATE_URL="https://github.com/${TEMPLATE_SLUG}"
TEMPLATE_DESCRIPTION="Blueprint/Boilerplate for Angular projects."
TEMPLATE_SCOPE="@neskatin"
TEMPLATE_AUTHOR="Alexander Wissmann"
TEMPLATE_LIB="blueprint-lib"
TEMPLATE_LIB_CLASS="BlueprintLib"
TEMPLATE_APP="blueprint-app"
TEMPLATE_APP_CLASS="BlueprintApp"

SCRIPT_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
ROOT_DIR="$(dirname "$SCRIPT_PATH")"
cd "$ROOT_DIR"

# ------------------------------------------------------------
# Helpers
# ------------------------------------------------------------
info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: ./setup.sh [options]

Options:
  -n, --name NAME              Project name (default: repository or folder name)
  -t, --type library|app       library: npm package with a demo app (default)
                               app: application only, nothing is published to npm
  -p, --package NAME           Name of the Angular project and npm package without scope
                               (default: project name in kebab-case, My.Project -> my-project)
  -s, --scope SCOPE            npm scope of the package (default: @<repository owner>)
  -u, --url URL                Repository URL (default: git remote origin)
  -d, --description TEXT       Short project description
  -a, --author TEXT            Author (default: ${TEMPLATE_AUTHOR})
  -e, --environment NAME       GitHub environment for publishing/tagging (default: project name)
      --github / --no-github   Configure the GitHub repository with gh (default: ask, yes)
      --no-install             Do not install dependencies and format the result
      --keep-script            Do not delete setup.sh at the end
  -y, --yes                    Do not ask; use options and defaults
  -h, --help                   Show this help
EOF
}

# Replace a literal string in the given files (no regex, safe for any characters).
replace_literal() {
  local from="$1" to="$2"
  shift 2
  [ "$#" -gt 0 ] || return 0
  FROM="$from" TO="$to" perl -pi -e 's/\Q$ENV{FROM}\E/$ENV{TO}/g' "$@"
}

# All text files of the repository (except .git and this script) containing a literal string.
files_containing() {
  grep -rlIF --exclude-dir={.git,node_modules,dist,coverage,.angular} --exclude="$(basename "$SCRIPT_PATH")" -- "$1" . || true
}

replace_everywhere() {
  local from="$1" to="$2" files=()
  [ "$from" != "$to" ] || return 0
  mapfile -t files < <(files_containing "$from")
  replace_literal "$from" "$to" "${files[@]}"
}

# Escape a value for use inside a JSON string.
json_escape() {
  VALUE="$1" node -p 'JSON.stringify(process.env.VALUE).slice(1, -1)'
}

# Rename a file or directory, keeping the git index in sync if it is tracked.
rename_file() {
  if [ -n "$(git ls-files -- "$1" 2>/dev/null)" ]; then
    git mv "$1" "$2"
  else
    mv "$1" "$2"
  fi
}

# Read a value interactively with a default.
ask() {
  local var="$1" question="$2" default="$3" answer
  if [ "$ASSUME_YES" = true ] || [ ! -t 0 ]; then
    printf -v "$var" '%s' "$default"
    return
  fi
  read -r -p "$question [${default}]: " answer
  printf -v "$var" '%s' "${answer:-$default}"
}

ask_yes_no() {
  local question="$1" default="$2" answer
  if [ "$ASSUME_YES" = true ] || [ ! -t 0 ]; then
    [ "$default" = y ]
    return
  fi
  read -r -p "$question [$([ "$default" = y ] && echo Y/n || echo y/N)]: " answer
  answer="${answer:-$default}"
  [[ "$answer" =~ ^[Yy] ]]
}

# My.Project | MyProject | my_project -> my-project
to_kebab() {
  perl -pe 's/([a-z0-9])([A-Z])/$1-$2/g; s/([A-Z]+)([A-Z][a-z])/$1-$2/g; s/[._]+/-/g; s/-+/-/g; $_ = lc' <<<"$1"
}

# my-project -> MyProject
to_pascal() {
  perl -pe 's/(^|-)([a-z0-9])/\U$2/g' <<<"$1"
}

# Handle "<name>:start" ... "<name>:end" sections:
#   strip_section block <name> <files>    removes the sections
#   strip_section markers <name> <files>  removes only the marker lines
strip_section() {
  local mode="$1" name="$2"
  shift 2
  if [ "$mode" = block ]; then
    SECTION="$name" perl -0777 -pi -e 's/^[^\n]*\Q$ENV{SECTION}\E:start\b.*?\Q$ENV{SECTION}\E:end\b[^\n]*\n//gms' "$@"
  else
    SECTION="$name" perl -ni -e 'print unless /\Q$ENV{SECTION}\E:(start|end)\b/' "$@"
  fi
}

# https://github.com/owner/repo(.git) | git@github.com:owner/repo(.git) -> https://github.com/owner/repo
normalize_url() {
  local url="$1"
  url="${url%.git}"
  url="${url%/}"
  if [[ "$url" =~ ^git@([^:]+):(.+)$ ]]; then
    url="https://${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
  elif [[ "$url" =~ ^ssh://git@([^/]+)/(.+)$ ]]; then
    url="https://${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
  fi
  # Strip credentials (https://user@github.com/...)
  url="$(sed -E 's|^(https?://)[^@/]+@|\1|' <<<"$url")"
  printf '%s' "$url"
}

# ------------------------------------------------------------
# Arguments
# ------------------------------------------------------------
NAME="" TYPE="" PACKAGE="" SCOPE="" URL="" DESCRIPTION="" AUTHOR="" ENVIRONMENT=""
CONFIGURE_GITHUB="" INSTALL=true KEEP_SCRIPT=false ASSUME_YES=false

while [ "$#" -gt 0 ]; do
  case "$1" in
    -n | --name) NAME="${2:?missing value for $1}"; shift 2 ;;
    -u | --url) URL="${2:?missing value for $1}"; shift 2 ;;
    -d | --description) DESCRIPTION="${2:?missing value for $1}"; shift 2 ;;
    -t | --type) TYPE="${2:?missing value for $1}"; shift 2 ;;
    -p | --package) PACKAGE="${2:?missing value for $1}"; shift 2 ;;
    -s | --scope) SCOPE="${2:?missing value for $1}"; shift 2 ;;
    -a | --author) AUTHOR="${2:?missing value for $1}"; shift 2 ;;
    -e | --environment) ENVIRONMENT="${2:?missing value for $1}"; shift 2 ;;
    --github) CONFIGURE_GITHUB=true; shift ;;
    --no-github) CONFIGURE_GITHUB=false; shift ;;
    --no-install) INSTALL=false; shift ;;
    --keep-script) KEEP_SCRIPT=true; shift ;;
    -y | --yes) ASSUME_YES=true; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage >&2; die "Unknown option: $1" ;;
  esac
done

# ------------------------------------------------------------
# Preconditions
# ------------------------------------------------------------
command -v perl >/dev/null || die "perl is required."
command -v node >/dev/null || die "node is required (see .nvmrc)."
[ -d "projects/${TEMPLATE_LIB}" ] || die "projects/${TEMPLATE_LIB} not found. Was setup already run?"
if [ "$INSTALL" = true ]; then
  command -v pnpm >/dev/null || die "pnpm is required. Run 'corepack enable', or use --no-install."
fi

# ------------------------------------------------------------
# Collect values
# ------------------------------------------------------------
DEFAULT_URL=""
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  DEFAULT_URL="$(git remote get-url origin 2>/dev/null || true)"
fi
DEFAULT_URL="$(normalize_url "${DEFAULT_URL}")"

if [ -z "$NAME" ]; then
  DEFAULT_NAME="$(basename "$ROOT_DIR")"
  if [ -n "$DEFAULT_URL" ]; then
    DEFAULT_NAME="$(basename "$DEFAULT_URL")"
  fi
  ask NAME "Project name" "$DEFAULT_NAME"
fi
[[ "$NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || die "Invalid project name '$NAME' (letters, digits, '.', '_', '-')."
[ "$NAME" != "$TEMPLATE_NAME" ] || die "Project name must differ from the template name '$TEMPLATE_NAME'."

[ -n "$URL" ] || ask URL "Repository URL" "${DEFAULT_URL:-https://github.com/${TEMPLATE_OWNER}/${NAME}}"
URL="$(normalize_url "$URL")"
[[ "$URL" =~ ^https://github\.com/([^/]+)/([^/]+)$ ]] || die "Repository URL must look like https://github.com/<owner>/<repo>: '$URL'"
OWNER="${BASH_REMATCH[1]}"
SLUG="${OWNER}/${BASH_REMATCH[2]}"
[ "$SLUG" != "$TEMPLATE_SLUG" ] || die "This is the template repository itself. Create a new repository from the template first."

[ -n "$TYPE" ] || ask TYPE "Type (library or app)" "library"
[[ "$TYPE" =~ ^(library|app)$ ]] || die "Invalid type '$TYPE' (library or app)."

[ -n "$PACKAGE" ] || ask PACKAGE "Angular project / package name (without scope)" "$(to_kebab "$NAME")"
[[ "$PACKAGE" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]] || die "Invalid package name '$PACKAGE' (kebab-case, e.g. my-project)."

if [ "$TYPE" = library ]; then
  # GitHub Packages requires the owner of the repository as scope
  [ -n "$SCOPE" ] || ask SCOPE "npm scope" "@${OWNER,,}"
  SCOPE="@${SCOPE#@}"
  [[ "$SCOPE" =~ ^@[a-z0-9][a-z0-9-]*$ ]] || die "Invalid npm scope '$SCOPE' (lowercase, e.g. @my-owner)."
  APP="${PACKAGE}-demo"
else
  SCOPE="@${OWNER,,}"
  APP="$PACKAGE"
fi

[ -n "$DESCRIPTION" ] || ask DESCRIPTION "Description" "$NAME"
[ -n "$AUTHOR" ] || ask AUTHOR "Author" "$TEMPLATE_AUTHOR"
[ -n "$ENVIRONMENT" ] || ask ENVIRONMENT "GitHub environment (publish/tag)" "$NAME"

if [ -z "$CONFIGURE_GITHUB" ]; then
  if ask_yes_no "Configure GitHub repository ${SLUG} with gh (environment, read-only Actions token)?" y; then
    CONFIGURE_GITHUB=true
  else
    CONFIGURE_GITHUB=false
  fi
fi

cat <<EOF

  Project name:     $NAME
  Type:             $TYPE
  Angular projects: $([ "$TYPE" = library ] && echo "$PACKAGE, $APP" || echo "$APP")
  npm package:      $([ "$TYPE" = library ] && echo "$SCOPE/$PACKAGE" || echo "none")
  Repository:       $URL
  Description:      $DESCRIPTION
  Author:           $AUTHOR
  Environment:      $ENVIRONMENT
  Configure GitHub: $CONFIGURE_GITHUB

EOF
ask_yes_no "Apply?" y || die "Aborted. Nothing was changed."

if [ "$TYPE" = library ] && [ "$SCOPE" != "@${OWNER,,}" ]; then
  warn "Scope ${SCOPE} differs from the owner ${OWNER}. Publishing needs the repository secret PACKAGES_TOKEN (classic PAT with write:packages for ${SCOPE#@})."
fi

# ------------------------------------------------------------
# 1. Enable workflows (<name>.yml.disabled -> <name>.yml)
# ------------------------------------------------------------
info "Enabling GitHub workflows"
for wf in .github/workflows/*.yml.disabled; do
  [ -e "$wf" ] || continue
  rename_file "$wf" "${wf%.disabled}"
done
# Drop the template-only Renovate block that covers the disabled files
perl -0pi -e 's|[ \t]*// blueprint:start.*?// blueprint:end\n\n?||s' renovate.json5

# ------------------------------------------------------------
# 2. Project type and blueprint sections
# ------------------------------------------------------------
info "Applying project type: ${TYPE}"
SECTION_FILES=(README.md AGENTS.md .github/workflows/deployment.yml "projects/${TEMPLATE_APP}/src/app/app.ts" "projects/${TEMPLATE_APP}/src/app/app.html")
strip_section block blueprint README.md
if [ "$TYPE" = library ]; then
  strip_section markers library "${SECTION_FILES[@]}"
  strip_section block app "${SECTION_FILES[@]}"
else
  strip_section block library "${SECTION_FILES[@]}"
  strip_section markers app "${SECTION_FILES[@]}"
  if [ -n "$(git ls-files -- "projects/${TEMPLATE_LIB}" 2>/dev/null)" ]; then
    git rm -r -q -f -- "projects/${TEMPLATE_LIB}"
  fi
  rm -rf -- "projects/${TEMPLATE_LIB:?}"
  # Remove the library from angular.json and all TypeScript configurations
  LIB="$TEMPLATE_LIB" node --input-type=module <<'JS'
import { readFileSync, writeFileSync } from 'node:fs';
const { LIB } = process.env;
const workspace = JSON.parse(readFileSync('angular.json', 'utf8'));
delete workspace.projects[LIB];
writeFileSync('angular.json', `${JSON.stringify(workspace, null, 2)}\n`);
JS
  perl -0777 -pi -e 's|^\s*// Libraries resolve[^\n]*\n\s*"paths": \{[^}]*\},?\n||m; s|^\s*\{ "path": "\./projects/blueprint-lib/[^\n]*\n||mg' tsconfig.json
  perl -ni -e 'print unless m{── blueprint-lib/}' README.md
  # Publish the application as a zip artifact instead of an npm package
  replace_literal "{\"mode\": \"npm\", \"outputPath\": \"dist/${TEMPLATE_LIB}\"}" \
    "{\"mode\": \"zip\", \"outputPath\": \"dist/${TEMPLATE_APP}\"}" .github/workflows/*.yml
  replace_literal "needs: [version, publish_npm]" "needs: [version, build]" .github/workflows/deployment.yml
  replace_literal "npm package publishing to GitHub Packages" "Application build as zip artifact" .github/workflows/deployment.yml
  replace_literal "Builds and uploads the npm packages." "Builds and uploads the application." .github/workflows/deployment.yml
fi

# ------------------------------------------------------------
# 3. Rename the Angular projects
# ------------------------------------------------------------
info "Renaming the Angular projects"
if [ "$TYPE" = library ]; then
  for file in "projects/${TEMPLATE_LIB}/src/lib/${TEMPLATE_LIB}"*; do
    rename_file "$file" "projects/${TEMPLATE_LIB}/src/lib/${PACKAGE}${file##*/"${TEMPLATE_LIB}"}"
  done
  rename_file "projects/${TEMPLATE_LIB}" "projects/${PACKAGE}"
fi
rename_file "projects/${TEMPLATE_APP}" "projects/${APP}"

# ------------------------------------------------------------
# 4. Replace template values (most specific first)
# ------------------------------------------------------------
info "Replacing template values"
replace_everywhere ".yml.disabled" ".yml"
replace_everywhere "$TEMPLATE_URL" "$URL"
mapfile -t MANIFESTS < <(find package.json projects -name package.json -not -path '*/node_modules/*')
replace_literal "$TEMPLATE_DESCRIPTION" "$(json_escape "$DESCRIPTION")" "${MANIFESTS[@]}"
replace_everywhere "$TEMPLATE_DESCRIPTION" "$DESCRIPTION"
replace_everywhere "${TEMPLATE_SCOPE}/${TEMPLATE_LIB}" "${SCOPE}/${PACKAGE}"
replace_everywhere "$TEMPLATE_SCOPE" "$SCOPE"
replace_everywhere "$TEMPLATE_LIB" "$PACKAGE"
replace_everywhere "$TEMPLATE_LIB_CLASS" "$(to_pascal "$PACKAGE")"
replace_everywhere "$TEMPLATE_APP" "$APP"
replace_everywhere "$TEMPLATE_APP_CLASS" "$(to_pascal "$APP")"
replace_literal '"name": "blueprint-angular"' "\"name\": \"${PACKAGE}\"" package.json
replace_literal "environment: ${TEMPLATE_NAME}" "environment: ${ENVIRONMENT}" .github/workflows/*.yml
replace_literal "Environment \`${TEMPLATE_NAME}\`" "Environment \`${ENVIRONMENT}\`" README.md
replace_everywhere "$TEMPLATE_NAME" "$NAME"
# A scope that is already listed would now appear twice
perl -ni -e 'print unless /:registry=/ && $seen{$_}++' .npmrc

# ------------------------------------------------------------
# 5. Author and license
# ------------------------------------------------------------
info "Updating author and LICENSE"
VALUE="$(json_escape "$AUTHOR")" perl -pi -e 's/"author": "[^"]*"/"author": "$ENV{VALUE}"/' "${MANIFESTS[@]}"
VALUE="$(date +%Y) $AUTHOR" perl -pi -e 's/^Copyright \(c\) .*$/Copyright (c) $ENV{VALUE}/' LICENSE

if [ "$INSTALL" = true ]; then
  info "Installing dependencies and formatting"
  if pnpm install --frozen-lockfile && pnpm run format; then
    :
  else
    warn "Install or format failed. Run 'pnpm install && pnpm run format' yourself."
  fi
fi

# ------------------------------------------------------------
# 6. GitHub repository settings (optional)
# ------------------------------------------------------------
if [ "$CONFIGURE_GITHUB" = true ]; then
  if ! command -v gh >/dev/null; then
    warn "GitHub CLI (gh) not found. Skipping repository configuration."
  elif ! gh auth status >/dev/null 2>&1; then
    warn "GitHub CLI is not authenticated (gh auth login). Skipping repository configuration."
  else
    info "Creating GitHub environment '${ENVIRONMENT}' in ${SLUG}"
    ENV_PATH="$(jq -rn --arg e "$ENVIRONMENT" '$e | @uri' 2>/dev/null || printf '%s' "$ENVIRONMENT")"
    gh api -X PUT "repos/${SLUG}/environments/${ENV_PATH}" --silent ||
      warn "Could not create environment '${ENVIRONMENT}'."

    info "Restricting the default GitHub Actions token (read-only, no PR approvals)"
    gh api -X PUT "repos/${SLUG}/actions/permissions/workflow" \
      -f default_workflow_permissions=read \
      -F can_approve_pull_request_reviews=false --silent ||
      warn "Could not update the Actions workflow permissions."
  fi
fi

# ------------------------------------------------------------
# 7. Remove this script
# ------------------------------------------------------------
if [ "$KEEP_SCRIPT" = true ]; then
  info "Keeping setup.sh (--keep-script)"
else
  info "Removing setup.sh"
  if git ls-files --error-unmatch "$(basename "$SCRIPT_PATH")" >/dev/null 2>&1; then
    git rm -q -f -- "$SCRIPT_PATH"
  else
    rm -f -- "$SCRIPT_PATH"
  fi
fi

cat <<EOF

Done. ${NAME} is ready.

Next steps:
  - Review the changes: git status && git diff
  - Run all checks: make check
  - Commit and push: git add -A && git commit -m "Initialize ${NAME} from ${TEMPLATE_NAME}" && git push -u origin HEAD
  - Install the Mend Renovate GitHub App (https://github.com/apps/renovate) for ${SLUG}
  - Add the Renovate secret GITHUB_PACKAGES_TOKEN (PAT with read:packages) at https://developer.mend.io
  - Protect 'main' and require the "PR Validation" checks
EOF
