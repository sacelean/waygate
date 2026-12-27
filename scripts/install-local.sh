#!/usr/bin/env bash
# Local development installer; compatible with macOS Bash 3.2.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/package.sh
action=${1:-menu}
(( $# <= 1 )) || fail "Usage: $0 [install|symlink|copy|location|uninstall|help]"
if [[ "$action" == menu ]]; then
    printf '%s\n' 'Waygate' '1) Instalar o actualizar' '2) Desinstalar' '3) Mostrar ubicación' '4) Recordatorio /reload' '5) Salir'
    read -r -p 'Elige una opción (1-5): ' choice || exit 1
    case "$choice" in
        1) action=install ;; 2) action=uninstall ;; 3) action=location ;;
        4) echo 'Escribe /reload en WoW.'; exit 0 ;;
        5) exit 0 ;; *) fail "Opción desconocida" ;;
    esac
fi
case "$action" in
    help|-h|--help)
        echo "Usage: $0 [install|symlink|copy|location|uninstall|help]"
        echo "WOW_RETAIL=/path/to/World of Warcraft/_retail_/Interface/AddOns"
        exit 0 ;;
    install|symlink|copy|location|uninstall) ;;
    *) fail "Unknown command: $action" ;;
esac

find_addons() {
    local candidate base
    if [[ -n "${WOW_RETAIL:-}" ]]; then
        candidate=$WOW_RETAIL
    else
        candidate=''
        case "$OSTYPE" in
            darwin*) bases=("/Applications" "$HOME/Applications" "$HOME/Library/Application Support") ;;
            msys*|cygwin*|win32*) bases=("${PROGRAMFILES:-/c/Program Files}" "/c/Program Files (x86)") ;;
            *) bases=("$HOME/.wine/drive_c/Program Files" "$HOME/.wine/drive_c/Program Files (x86)") ;;
        esac
        for base in "${bases[@]}"; do
            for candidate in "$base/World of Warcraft/_retail_/Interface/"{AddOns,Addons}; do
                [[ ! -d "$candidate" ]] || break 2
            done
        done
        if [[ ! -d "$candidate" ]]; then
            read -r -p 'Ruta a Interface/AddOns de WoW Retail: ' candidate || fail "No AddOns folder"
        fi
    fi
    [[ -d "$candidate" ]] || fail "Missing AddOns folder: $candidate"
    addons=$(cd -P -- "$candidate" && pwd -P)
    case "$addons" in */AddOns|*/Addons) ;; *) fail "Not an AddOns directory: $addons" ;; esac
    target="$addons/$ADDON_NAME"
    [[ "$target" != "$SOURCE_DIR" && "$SOURCE_DIR" != "$target/"* ]] || fail "Unsafe install destination"
}

check_target() {
    [[ -L "$target" || ! -e "$target" ]] && return 0
    [[ -d "$target" && ! -L "$target/Waygate.toc" && -f "$target/Waygate.toc" ]] ||
        fail "Refusing to overwrite an unrecognized folder: $target"
    [[ "$target" != "$SOURCE_DIR" && ! -d "$target/.git" ]] || fail "Refusing to replace development checkout"
}

load_package
find_addons
if [[ "$action" == location ]]; then echo "$target"; exit 0; fi
check_target
if [[ "$action" == uninstall ]]; then
    if [[ ! -e "$target" && ! -L "$target" ]]; then echo "Waygate no está instalado."; exit 0; fi
    read -r -p "¿Desinstalar $target? [s/N] " answer || exit 1
    case "$answer" in [sSyY]) ;; *) echo "Cancelado"; exit 0 ;; esac
    if [[ -L "$target" ]]; then unlink "$target"; else rm -rf -- "$target"; fi
    echo "Waygate desinstalado"
    exit 0
fi
if [[ "$action" == install ]]; then
    read -r -p '¿Enlace de desarrollo (s) o copia (n)? ' answer || exit 1
    case "$answer" in [sSyY]) action=symlink ;; [nN]) action=copy ;; *) fail "Cancelado" ;; esac
fi

stage=$(mktemp -d "$addons/.Waygate.XXXXXXXX")
installed=no
cleanup() {
    if [[ "$installed" != yes && ( -e "$stage/previous" || -L "$stage/previous" ) ]]; then
        if [[ -e "$target" || -L "$target" ]] || ! mv "$stage/previous" "$target"; then
            echo "Original preserved at $stage/previous" >&2
            return
        fi
    fi
    rm -rf -- "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
if [[ "$action" == symlink ]]; then
    # In a root-layout checkout the source is the repository root.
    ln -s "$SOURCE_DIR" "$stage/new"
else
    copy_package "$stage/new"
fi
check_target
if [[ -e "$target" || -L "$target" ]]; then mv "$target" "$stage/previous"; fi
mv "$stage/new" "$target"
installed=yes
echo "Installed $ADDON_NAME $VERSION at $target ($action). Run /reload in WoW."
