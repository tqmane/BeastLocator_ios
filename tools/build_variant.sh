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
BASE_BUNDLE_ID="jp.linkserver.beastlocatorios"
SIDELOAD_BUNDLE_ID="$BASE_BUNDLE_ID.sideload"
BASE_DISPLAY_NAME="BeastLocator"
SIDELOAD_DISPLAY_NAME="BeastLocator SL"
APP_GROUP_ID="group.jp.linkserver.beastlocatorios"

copy_workspace() {
    rm -rf "$STAGE_DIR"
    mkdir -p "$STAGE_DIR"
    rsync -a --delete \
        --exclude '.build' \
        --exclude '.git' \
        --exclude 'xtool' \
        --exclude 'tools' \
        --exclude 'Makefile' \
        --exclude 'README.md' \
        --exclude '.gitignore' \
        "$ROOT_DIR/" "$STAGE_DIR/"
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

remove_plist_key() {
    plist_path="$1"
    key="$2"
    plutil -remove "$key" "$plist_path" >/dev/null 2>&1 || true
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

write_sideload_package_swift() {
    package_path="$1"
    cat > "$package_path" <<'EOF'
// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "BeastLocator",
    defaultLocalization: "ja",
    platforms: [
        .iOS("16.4"),
    ],
    products: [
        .library(
            name: "BeastLocator",
            targets: ["BeastLocator"]
        ),
    ],
    targets: [
        .target(
            name: "BeastLocatorShared"
        ),
        .target(
            name: "BeastLocator",
            dependencies: ["BeastLocatorShared"],
            resources: [.process("Resources")]
        ),
    ]
)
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
    bundle_id="$2"
    widget_bundle_id="$3"
    case "$variant" in
        trollstore)
            cat > "$config_path" <<EOF
version: 1
bundleID: $bundle_id
product: BeastLocator
infoPath: Config/App-Info.plist
entitlementsPath: Config/App.entitlements
iconPath: Config/AppIcon.png
extensions:
  - product: BeastLocatorWidget
    bundleID: $widget_bundle_id
    infoPath: Config/BeastLocatorWidget-Info.plist
    entitlementsPath: Config/BeastLocatorWidget.entitlements
EOF
            ;;
        sideload)
            cat > "$config_path" <<EOF
version: 1
bundleID: $bundle_id
product: BeastLocator
infoPath: Config/App-Info.plist
entitlementsPath: Config/App.entitlements
iconPath: Config/AppIcon.png
EOF
            ;;
    esac
}

validate_variant_workspace() {
    python3 - "$variant" "$STAGE_DIR" "$BASE_BUNDLE_ID" "$SIDELOAD_BUNDLE_ID" "$BASE_DISPLAY_NAME" "$SIDELOAD_DISPLAY_NAME" <<'PY'
import plistlib
import sys
from pathlib import Path

variant, stage_dir, base_bundle_id, sideload_bundle_id, base_display_name, sideload_display_name = sys.argv[1:7]
stage = Path(stage_dir)

app_info = plistlib.load((stage / "Config" / "App-Info.plist").open("rb"))
app_entitlements = plistlib.load((stage / "Config" / "App.entitlements").open("rb"))
package_swift = (stage / "Package.swift").read_text(encoding="utf-8")
xtool_config = (stage / "xtool.yml").read_text(encoding="utf-8")
widget_source_exists = (stage / "Sources" / "BeastLocatorWidget").exists()
widget_info_exists = (stage / "Config" / "BeastLocatorWidget-Info.plist").exists()
widget_entitlements_exists = (stage / "Config" / "BeastLocatorWidget.entitlements").exists()

errors = []

def xtool_bundle_id(text):
    for line in text.splitlines():
        if line.startswith("bundleID: "):
            return line.split(": ", 1)[1].strip()
    return None

bundle_id = xtool_bundle_id(xtool_config)
display_name = app_info.get("CFBundleDisplayName")
app_group_id = app_info.get("BeastLocatorAppGroupID")
supports_widgets = bool(app_info.get("BeastLocatorSupportsWidgets", False))
supports_live_activities = bool(app_info.get("NSSupportsLiveActivities", False))
has_extensions = "extensions:" in xtool_config
mentions_widget_target = "BeastLocatorWidget" in package_swift

if variant == "trollstore":
    if bundle_id != base_bundle_id:
        errors.append(f"trollstore bundleID must be {base_bundle_id}, got {bundle_id!r}")
    if display_name != base_display_name:
        errors.append(f"trollstore display name must be {base_display_name!r}, got {display_name!r}")
    if app_group_id != "group.jp.linkserver.beastlocatorios":
        errors.append(f"trollstore app group must be preserved, got {app_group_id!r}")
    if not supports_widgets:
        errors.append("trollstore must keep BeastLocatorSupportsWidgets=true")
    if not supports_live_activities:
        errors.append("trollstore must keep NSSupportsLiveActivities=true")
    if not app_entitlements:
        errors.append("trollstore entitlements must not be empty")
    if not has_extensions:
        errors.append("trollstore xtool.yml must keep extensions")
    if not mentions_widget_target or not widget_source_exists:
        errors.append("trollstore package must keep BeastLocatorWidget target")
    if not widget_info_exists or not widget_entitlements_exists:
        errors.append("trollstore widget config files must exist")
else:
    if bundle_id != sideload_bundle_id:
        errors.append(f"sideload bundleID must be {sideload_bundle_id}, got {bundle_id!r}")
    if display_name != sideload_display_name:
        errors.append(f"sideload display name must be {sideload_display_name!r}, got {display_name!r}")
    if app_group_id not in (None, ""):
        errors.append(f"sideload app group must be removed, got {app_group_id!r}")
    if supports_widgets:
        errors.append("sideload must disable BeastLocatorSupportsWidgets")
    if supports_live_activities:
        errors.append("sideload must disable NSSupportsLiveActivities")
    if app_entitlements:
        errors.append("sideload entitlements must be empty")
    if has_extensions:
        errors.append("sideload xtool.yml must not declare extensions")
    if mentions_widget_target or widget_source_exists:
        errors.append("sideload package must not include BeastLocatorWidget target/source")
    if widget_info_exists or widget_entitlements_exists:
        errors.append("sideload widget config files must be removed")

if errors:
    raise SystemExit("\n".join(errors))
PY
}

prepare_variant() {
    copy_workspace

    app_info_path="$STAGE_DIR/Config/App-Info.plist"
    app_entitlements_path="$STAGE_DIR/Config/App.entitlements"
    widget_info_path="$STAGE_DIR/Config/BeastLocatorWidget-Info.plist"
    widget_entitlements_path="$STAGE_DIR/Config/BeastLocatorWidget.entitlements"
    variant_config_path="$STAGE_DIR/Sources/BeastLocatorShared/AppVariantConfig.swift"
    bundle_id="$BASE_BUNDLE_ID"
    widget_bundle_id="$BASE_BUNDLE_ID.widget"
    display_name="$BASE_DISPLAY_NAME"

    case "$variant" in
        trollstore)
            set_plist_string "$app_info_path" CFBundleDisplayName "$display_name"
            set_plist_string "$app_info_path" BeastLocatorAppGroupID "$APP_GROUP_ID"
            set_plist_bool "$app_info_path" BeastLocatorSupportsWidgets YES
            set_plist_bool "$app_info_path" NSSupportsLiveActivities YES
            set_plist_string "$widget_info_path" BeastLocatorAppGroupID "$APP_GROUP_ID"
            set_plist_bool "$widget_info_path" NSSupportsLiveActivities YES
            write_app_group_entitlements "$app_entitlements_path" "$APP_GROUP_ID"
            write_app_group_entitlements "$widget_entitlements_path" "$APP_GROUP_ID"
            ;;
        sideload)
            bundle_id="$SIDELOAD_BUNDLE_ID"
            display_name="$SIDELOAD_DISPLAY_NAME"
            set_plist_string "$app_info_path" CFBundleDisplayName "$display_name"
            remove_plist_key "$app_info_path" BeastLocatorAppGroupID
            set_plist_bool "$app_info_path" BeastLocatorSupportsWidgets NO
            set_plist_bool "$app_info_path" NSSupportsLiveActivities NO
            write_empty_entitlements "$app_entitlements_path"
            rm -f "$widget_info_path" "$widget_entitlements_path"
            write_sideload_package_swift "$STAGE_DIR/Package.swift"
            rm -rf "$STAGE_DIR/Sources/BeastLocatorWidget"
            ;;
    esac

    write_variant_config "$variant_config_path" "$app_info_path" "$bundle_id"
    write_xtool_config "$STAGE_DIR/xtool.yml" "$bundle_id" "$widget_bundle_id"
    validate_variant_workspace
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
