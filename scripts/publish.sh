#!/usr/bin/env bash
# Waygate release publisher: CurseForge / Wago.
# By default performs checks, then publishes to both services.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/package.sh

usage() {
cat <<'HELP'
Uso: bash scripts/publish.sh [--check | --preflight] [--only curseforge|wago]
  --check       Construye y verifica el ZIP y el changelog sin red ni credenciales.
  --preflight   Verifica credenciales, proyectos y versiones disponibles; no publica.
  --only        Limita la verificación o publicación a un servicio.
  Sin opciones  Publica en CurseForge y Wago tras todas las comprobaciones.
Variables: CF_API_KEY, CF_PROJECT_ID, WAGO_API_KEY, WAGO_PROJECT_ID.
Configura las variables en un .env local (excluido de Git) o en tu entorno.
HELP
}
mode=publish
target=both
while (( $# )); do
    case "$1" in
        --check|--preflight)
            [[ "$mode" == publish ]] || fail "Choose one check mode"
            mode=$1 ;;
        --only)
            [[ "$target" == both && ( "${2:-}" == curseforge || "${2:-}" == wago ) ]] ||
                fail "Use --only curseforge or --only wago"
            target=$2; shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 1 ;;
    esac
    shift
done
if [[ "$mode" != --check && -f .env ]]; then
    # .env is a trusted local shell file; do not commit it.
    source ./.env
fi
CF_API_BASE=${CF_API_BASE:-https://wow.curseforge.com}
WAGO_API_BASE=${WAGO_API_BASE:-https://addons.wago.io}
RELEASE_TYPE=${RELEASE_TYPE:-beta}
case "$RELEASE_TYPE" in release|beta|alpha) ;; *) fail "Invalid RELEASE_TYPE" ;; esac
for cmd in bash python3 zip; do command -v "$cmd" >/dev/null || fail "Missing tool: $cmd"; done
load_package
# Use first listed interface version, as with the other addons. Override
# with WOW_VERSION if publishing a supported version other than the first.
patch=$(python3 - "$WOW_PATCH_INTERFACE" <<'PY'
import sys
n=sys.argv[1]
print("%d.%d.%d" % (int(n[:2]),int(n[2:4]),int(n[4:])))
PY
)
patch=${WOW_VERSION:-$patch}
[[ "$patch" =~ ^[0-9]+[.][0-9]+[.][0-9]+$ ]] || fail "Invalid WOW_VERSION"
notes=$(python3 - "$VERSION" <<'PY'
import re,sys
from pathlib import Path
p=Path("CHANGELOG.md")
if not p.exists(): raise SystemExit("Missing CHANGELOG.md")
sections=re.split(r"(?m)(?=^## )",p.read_text(encoding="utf-8-sig"))
heading="## "+sys.argv[1]
matches=[s.strip() for s in sections if s.strip().split("\n",1)[0].strip()==heading]
if len(matches)!=1 or not matches[0].partition("\n")[2].strip():
    raise SystemExit("CHANGELOG.md must start with a non-empty '## "+sys.argv[1]+"' release section")
print(matches[0])
PY
)
bash scripts/build.sh
archive="releases/$ADDON_NAME-$VERSION.zip"
python3 - "$archive" "$ADDON_NAME" "$SOURCE_DIR" "${FILES[@]}" <<'PY'
import sys,hashlib,zipfile
from pathlib import Path
archive,addon,source,*files=sys.argv[1:]
expected={addon+"/"+p:Path(source)/p for p in files}
with zipfile.ZipFile(archive) as z:
    names=[n for n in z.namelist() if not n.endswith("/")]
    if len(names)!=len(set(names)) or set(names)!=set(expected):
        raise SystemExit("ZIP contains unexpected or missing files")
    for p,src in expected.items():
        if z.read(p)!=src.read_bytes():
            raise SystemExit("ZIP content differs: "+p)
print("ZIP verified:",len(expected),"files; SHA256",hashlib.sha256(Path(archive).read_bytes()).hexdigest())
PY
printf '\n%s\n\n' "$notes"
if [[ "$mode" == --check ]]; then
    echo "Offline checks passed; no requests or uploads."
    exit 0
fi
command -v curl >/dev/null || fail "Missing curl"
if [[ "$target" != wago ]]; then
    : "${CF_API_KEY:?Missing CF_API_KEY}" "${CF_PROJECT_ID:?Missing CF_PROJECT_ID}"
    [[ "$CF_PROJECT_ID" =~ ^[0-9]+$ ]] || fail "Invalid CF_PROJECT_ID"
fi
if [[ "$target" != curseforge ]]; then
    : "${WAGO_API_KEY:?Missing WAGO_API_KEY}" "${WAGO_PROJECT_ID:?Missing WAGO_PROJECT_ID}"
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/waygate-publish.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

request() {
    local service=$1 url=$2 header=$3 payload=${4:-} status
    local args=()
    if [[ -z "$payload" ]]; then
        args=(--retry 2 --retry-delay 2 --max-time 45)
    else
        # POSTs are not retried automatically: they might already have succeeded.
        args=(--form-string "metadata=$payload" -F "file=@$archive" --max-time 180)
        echo "Uploading Waygate to $service..."
    fi
    if ! status=$(printf '%s\n' "$header" | curl -q -fsS -H @- -H "Accept: application/json" \
        --connect-timeout 8 "${args[@]}" -o "$tmp/response" -w '%{http_code}' "$url"); then
        fail "$service request failed. Check the service before retrying."
    fi
    case "$status" in 200|201) ;; *) fail "$service HTTP $status" ;; esac
}
metadata() {
    python3 - "$tmp/response" "$1" "$patch" "Waygate $VERSION" "$RELEASE_TYPE" "$notes" <<'PY'
import json,sys
path,service,patch,label,channel,notes=sys.argv[1:]
try: data=json.load(open(path,encoding="utf-8"))
except Exception as exc: raise SystemExit("Invalid catalog response from "+service+": "+str(exc))
if service=="CurseForge":
    if not isinstance(data,list): raise SystemExit("Unexpected CurseForge versions format")
    ids={int(v["id"]) for v in data if isinstance(v,dict) and v.get("name")==patch and str(v.get("id","")).isdigit()}
    if len(ids)!=1: raise SystemExit("CurseForge version not uniquely found: "+patch)
    meta={"displayName":label,"changelog":notes,"changelogType":"markdown",
          "gameVersions":list(ids),"releaseType":channel}
else:
    patches=data.get("patches",{}).get("retail",[]) if isinstance(data,dict) else []
    if patch not in patches: raise SystemExit("Wago does not support WoW Retail "+patch)
    meta={"label":label,"changelog":notes,"supported_retail_patches":[patch],
          "stability":"stable" if channel=="release" else channel}
print(json.dumps(meta))
PY
}
# Resolve ALL selected targets before the first POST.
if [[ "$target" != wago ]]; then
    request CurseForge "$CF_API_BASE/api/game/versions" "X-Api-Token: $CF_API_KEY"
    cf_payload=$(metadata CurseForge)
fi
if [[ "$target" != curseforge ]]; then
    request Wago "$WAGO_API_BASE/api/data/game" ""
    wago_payload=$(metadata Wago)
fi
if [[ "$mode" == --preflight ]]; then
    echo "Preflight passed for $target, version $VERSION, WoW $patch. Nothing uploaded."
    exit 0
fi
if [[ "$target" != wago ]]; then
    request CurseForge "$CF_API_BASE/api/projects/$CF_PROJECT_ID/upload-file" \
        "X-Api-Token: $CF_API_KEY" "$cf_payload"
    echo "CurseForge response received; verify the new release in your dashboard."
fi
if [[ "$target" != curseforge ]]; then
    [[ "$target" != both ]] || echo "CurseForge upload finished; if Wago fails retry only --only wago after checking."
    request Wago "$WAGO_API_BASE/api/projects/$WAGO_PROJECT_ID/version" \
        "Authorization: Bearer $WAGO_API_KEY" "$wago_payload"
    echo "Wago response received; verify the new release in your dashboard."
fi
