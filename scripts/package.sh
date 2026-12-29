#!/usr/bin/env bash
# Shared packaging rules for Waygate. Source after cd to repository root.
readonly ADDON_NAME=Waygate
readonly SOURCE_DIR="$PWD"
readonly TOC_FILE="$SOURCE_DIR/Waygate.toc"

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }

read_toc_field() {
    awk -v key="$1:" '$1 == "##" && $2 == key { $1=""; $2=""; sub(/^[[:space:]]+/, ""); gsub(/[[:space:]\r]/, ""); print; exit }' "$TOC_FILE"
}

load_package() {
    [[ -f "$TOC_FILE" && ! -L "$TOC_FILE" ]] || fail "Missing Waygate.toc"
    VERSION=$(read_toc_field Version)
    INTERFACE=$(read_toc_field Interface)
    [[ "$VERSION" =~ ^[0-9][a-zA-Z0-9.-]*$ ]] || fail "Invalid Version"
    # Several retail interface versions may be declared, comma-separated.
    [[ "$INTERFACE" =~ ^[0-9]{6}(,[0-9]{6})*$ ]] || fail "Invalid Interface"
    WOW_PATCH_INTERFACE="${INTERFACE%%,*}"

    FILES=(Waygate.toc)
    local file
    while IFS= read -r file || [[ -n "$file" ]]; do
        file=${file%$'\r'}
        [[ "$file" =~ ^[[:space:]]*($|#) ]] && continue
        [[ "$file" =~ ^[[:alnum:]_-]+[.](lua|xml)$ && -f "$SOURCE_DIR/$file" && ! -L "$SOURCE_DIR/$file" ]] ||
            fail "Invalid or missing TOC entry: $file"
        FILES+=("$file")
    done < "$TOC_FILE"
    (( ${#FILES[@]} > 1 )) || fail "Empty TOC file list"
    [[ -s "$SOURCE_DIR/Art/WaygateIcon.tga" && ! -L "$SOURCE_DIR/Art/WaygateIcon.tga" ]] ||
        fail "Missing in-game icon: Art/WaygateIcon.tga"
    [[ -s "$SOURCE_DIR/Art/WaygateIconInactive.tga" && ! -L "$SOURCE_DIR/Art/WaygateIconInactive.tga" ]] ||
        fail "Missing inactive tab icon: Art/WaygateIconInactive.tga"
    FILES+=(Art/WaygateIcon.tga Art/WaygateIconInactive.tga)
    local pin
    for pin in WaygatePinApproximate.tga WaygatePinObserved.tga; do
        [[ -s "$SOURCE_DIR/Art/$pin" && ! -L "$SOURCE_DIR/Art/$pin" ]] ||
            fail "Missing destination marker: Art/$pin"
        FILES+=("Art/$pin")
    done
    # Runtime PNG textures are optional. Source artwork in Assets/ stays out of packages.
    local png
    for png in WaygateEmblem.png WaygateBackground.png WaygateBanner.png; do
        if [[ -f "$SOURCE_DIR/Art/$png" && ! -L "$SOURCE_DIR/Art/$png" ]]; then
            FILES+=("Art/$png")
        fi
    done
}

copy_package() {
    local dest=$1 file
    mkdir -p "$dest"
    for file in "${FILES[@]}"; do
        if [[ "$file" == */* ]]; then mkdir -p "$dest/${file%/*}"; fi
        cp -p "$SOURCE_DIR/$file" "$dest/$file"
    done
}
