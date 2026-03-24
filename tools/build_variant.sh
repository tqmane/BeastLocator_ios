#!/bin/sh

set -eu

variant="${1:-}"
action="${2:-prepare}"
configuration="${3:-release}"
xtool_bin="${4:-xtool}"

if [ -z "$variant" ]; then
    echo "usage: $0 <trollstore|sideload> [prepare|build] [configuration] [xtool-bin]" >&2
    exit 1
fi

case "$variant" in
    trollstore|sideload)
        ;;
    *)
        echo "unsupported variant: $variant" >&2
        exit 1
        ;;
esac

case "$action" in
    prepare|build)
        ;;
    *)
        echo "unsupported action: $action" >&2
        exit 1
        ;;
esac

ROOT_DIR="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
STAGE_DIR="$ROOT_DIR/.build/variants/$variant/workspace"
OUTPUT_DIR="$ROOT_DIR/xtool"
STAGE_OUTPUT_DIR="$STAGE_DIR/xtool"

copy_workspace() {
    mkdir -p "$STAGE_DIR"
    rsync -a --delete \
        "$ROOT_DIR/Package.swift" \
        "$ROOT_DIR/Sources" \
        "$ROOT_DIR/Config" \
        "$STAGE_DIR/"
}

set_plist_string() {
    plist_path="$1"
    key="$2"
    value="$3"
    plutil -replace "$key" -string "$value" "$plist_path"
}

set_plist_bool() {
    plist_path="$1"
    key="$2"
    value="$3"
    plutil -replace "$key" -bool "$value" "$plist_path"
}

write_empty_entitlements() {
    entitlements_path="$1"
    cat > "$entitlements_path" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict/>
</plist>
EOF
}

write_app_group_entitlements() {
    entitlements_path="$1"
    app_group_id="$2"
    cat > "$entitlements_path" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>$app_group_id</string>
    </array>
</dict>
</plist>
EOF
}

write_xtool_config() {
    config_path="$1"
    case "$variant" in
        trollstore)
            cat > "$config_path" <<'EOF'
version: 1
bundleID: jp.linkserver.beastlocatorios
product: BeastLocator
infoPath: Config/App-Info.plist
entitlementsPath: Config/App.entitlements
iconPath: Config/AppIcon.png
extensions:
  - product: BeastLocatorWidget
    bundleID: jp.linkserver.beastlocatorios.widget
    infoPath: Config/BeastLocatorWidget-Info.plist
    entitlementsPath: Config/BeastLocatorWidget.entitlements
EOF
            ;;
        sideload)
            cat > "$config_path" <<'EOF'
version: 1
bundleID: jp.linkserver.beastlocatorios
product: BeastLocator
infoPath: Config/App-Info.plist
entitlementsPath: Config/App.entitlements
iconPath: Config/AppIcon.png
EOF
            ;;
    esac
}

prepare_variant() {
    copy_workspace

    app_info_path="$STAGE_DIR/Config/App-Info.plist"
    app_entitlements_path="$STAGE_DIR/Config/App.entitlements"
    widget_info_path="$STAGE_DIR/Config/BeastLocatorWidget-Info.plist"
    widget_entitlements_path="$STAGE_DIR/Config/BeastLocatorWidget.entitlements"
    app_group_id="group.jp.linkserver.beastlocatorios"

    case "$variant" in
        trollstore)
            set_plist_string "$app_info_path" BeastLocatorAppGroupID "$app_group_id"
            set_plist_bool "$app_info_path" BeastLocatorSupportsWidgets YES
            set_plist_bool "$app_info_path" NSSupportsLiveActivities YES
            set_plist_string "$widget_info_path" BeastLocatorAppGroupID "$app_group_id"
            set_plist_bool "$widget_info_path" NSSupportsLiveActivities YES
            write_app_group_entitlements "$app_entitlements_path" "$app_group_id"
            write_app_group_entitlements "$widget_entitlements_path" "$app_group_id"
            ;;
        sideload)
            set_plist_string "$app_info_path" BeastLocatorAppGroupID ""
            set_plist_bool "$app_info_path" BeastLocatorSupportsWidgets NO
            set_plist_bool "$app_info_path" NSSupportsLiveActivities NO
            write_empty_entitlements "$app_entitlements_path"
            rm -f "$widget_info_path" "$widget_entitlements_path"
            ;;
    esac

    write_xtool_config "$STAGE_DIR/xtool.yml"
    mkdir -p "$OUTPUT_DIR"
}

build_variant() {
    prepare_variant
    mkdir -p "$STAGE_OUTPUT_DIR"
    (
        cd "$STAGE_DIR"
        "$xtool_bin" dev build --ipa --configuration "$configuration"
    )

    ipa_path="$STAGE_OUTPUT_DIR/BeastLocator.ipa"
    if [ ! -f "$ipa_path" ]; then
        echo "build succeeded but IPA was not found at $ipa_path" >&2
        exit 1
    fi

    cp "$ipa_path" "$OUTPUT_DIR/BeastLocator-$variant.ipa"
    echo "created $OUTPUT_DIR/BeastLocator-$variant.ipa"
}

case "$action" in
    prepare)
        prepare_variant
        echo "prepared $STAGE_DIR"
        ;;
    build)
        build_variant
        ;;
esac