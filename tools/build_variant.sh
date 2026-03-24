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
BUNDLE_ID="jp.linkserver.beastlocatorios"
WIDGET_BUNDLE_ID="$BUNDLE_ID.widget"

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

write_variant_config() {
    config_path="$1"
    app_info_path="$2"
    bundle_id="$3"
    python3 - "$config_path" "$app_info_path" "$bundle_id" "$variant" <<'PY'
import json
import plistlib
import sys
from pathlib import Path

config_path, app_info_path, bundle_id, variant = sys.argv[1:5]
with open(app_info_path, "rb") as fp:
    info = plistlib.load(fp)

def string_value(key, default=""):
    value = info.get(key, default)
    if isinstance(value, str):
        value = value.strip()
    return value or default

def bool_value(key, default=False):
    return bool(info.get(key, default))

def optional_string_value(key):
    value = info.get(key)
    if not isinstance(value, str):
        return None
    trimmed = value.strip()
    return trimmed or None

def string_array_value(key):
    values = info.get(key, [])
    if not isinstance(values, list):
        return []
    return [str(value).strip() for value in values if str(value).strip()]

def swift_string(value):
    return json.dumps(value, ensure_ascii=False)

def swift_optional_string(value):
    if value is None:
        return "nil"
    return swift_string(value)

def swift_bool(value):
    return "true" if value else "false"

def swift_array(values):
    return "[" + ", ".join(swift_string(value) for value in values) + "]"

display_name = string_value("CFBundleDisplayName", "BeastLocator")
bundle_name = string_value("CFBundleName", display_name)

content = f"""import Foundation

public enum AppVariantConfig {{
    public static let variant = {swift_string(variant)}
    public static let bundleIdentifier = {swift_string(bundle_id)}
    public static let displayName = {swift_string(display_name)}
    public static let bundleName = {swift_string(bundle_name)}
    public static let shortVersion = {swift_string(string_value("CFBundleShortVersionString"))}
    public static let buildNumber = {swift_string(string_value("CFBundleVersion"))}
    public static let versionLabel = {swift_string(string_value("BeastLocatorVersionLabel"))}
    public static let revisionID = {swift_string(string_value("BeastLocatorRevisionID"))}
    public static let appGroupID: String? = {swift_optional_string(optional_string_value("BeastLocatorAppGroupID"))}
    public static let supportsWidgets = {swift_bool(bool_value("BeastLocatorSupportsWidgets"))}
    public static let supportsLiveActivities = {swift_bool(bool_value("NSSupportsLiveActivities"))}
    public static let locationWhenInUseUsageDescription = {swift_string(string_value("NSLocationWhenInUseUsageDescription"))}
    public static let locationAlwaysAndWhenInUseUsageDescription = {swift_string(string_value("NSLocationAlwaysAndWhenInUseUsageDescription"))}
    public static let locationAlwaysUsageDescription = {swift_string(string_value("NSLocationAlwaysUsageDescription"))}
    public static let motionUsageDescription = {swift_string(string_value("NSMotionUsageDescription"))}
    public static let backgroundModes = {swift_array(string_array_value("UIBackgroundModes"))}
    public static let supportedInterfaceOrientations = {swift_array(string_array_value("UISupportedInterfaceOrientations"))}
}}
"""

Path(config_path).write_text(content, encoding="utf-8")
PY
}

write_xtool_config() {
    config_path="$1"
    case "$variant" in
        trollstore)
            cat > "$config_path" <<EOF
version: 1
bundleID: $BUNDLE_ID
product: BeastLocator
infoPath: Config/App-Info.plist
entitlementsPath: Config/App.entitlements
iconPath: Config/AppIcon.png
extensions:
  - product: BeastLocatorWidget
    bundleID: $WIDGET_BUNDLE_ID
    infoPath: Config/BeastLocatorWidget-Info.plist
    entitlementsPath: Config/BeastLocatorWidget.entitlements
EOF
            ;;
        sideload)
            cat > "$config_path" <<EOF
version: 1
bundleID: $BUNDLE_ID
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
    variant_config_path="$STAGE_DIR/Sources/BeastLocatorShared/AppVariantConfig.swift"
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

    write_variant_config "$variant_config_path" "$app_info_path" "$BUNDLE_ID"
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
