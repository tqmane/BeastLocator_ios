#!/bin/sh

set -eu

ROOT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT="$ROOT_DIR/BeastLocator.xcodeproj"
BUILD_ROOT="${BUILD_ROOT:-$ROOT_DIR/build}"
OUTPUT_DIR="${OUTPUT_DIR:-$BUILD_ROOT/ipa}"

usage() {
    cat <<'EOF'
Usage: ./build_ipa.sh [all|trollstore|nonjailbreak]

Builds unsigned-device Release apps with Xcode, applies an ad-hoc signature,
and packages installable/re-signable IPA files in build/ipa.

Variants:
  all             Build both variants (default)
  trollstore      Build the TrollStore variant with Widget/App Group
  nonjailbreak    Build the non-jailbreak variant without Widget/App Group
EOF
}

require_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "error: required command not found: $1" >&2
        exit 1
    fi
}

sign_app() {
    variant=$1
    app_path=$2

    if [ "$variant" = "trollstore" ]; then
        widget_path="$app_path/PlugIns/BeastLocatorWidget.appex"
        if [ ! -d "$widget_path" ]; then
            echo "error: TrollStore build does not contain BeastLocatorWidget.appex" >&2
            exit 1
        fi

        codesign --force --sign - --timestamp=none \
            --entitlements "$ROOT_DIR/Config/BeastLocatorWidget.entitlements" \
            "$widget_path"
        codesign --force --sign - --timestamp=none \
            --entitlements "$ROOT_DIR/Config/App.entitlements" \
            "$app_path"
    else
        if [ -d "$app_path/PlugIns" ]; then
            echo "error: non-jailbreak build unexpectedly contains an extension" >&2
            exit 1
        fi
        codesign --force --sign - --timestamp=none "$app_path"
    fi
}

build_variant() {
    variant=$1

    case "$variant" in
        trollstore)
            scheme="TrollStore"
            configuration="Release-TrollStore"
            output_name="BeastLocator-TrollStore.ipa"
            ;;
        nonjailbreak)
            scheme="NonJailbreak"
            configuration="Release-NonJailbreak"
            output_name="BeastLocator-NonJailbreak.ipa"
            ;;
        *)
            echo "error: unsupported variant: $variant" >&2
            exit 2
            ;;
    esac

    derived_data="$BUILD_ROOT/DerivedData-$variant"
    products_dir="$derived_data/Build/Products/$configuration-iphoneos"
    app_path="$products_dir/BeastLocator.app"
    ipa_path="$OUTPUT_DIR/$output_name"
    payload_dir="$BUILD_ROOT/Payload-$variant"

    echo "==> Building $output_name"
    rm -rf "$derived_data" "$payload_dir" "$ipa_path"
    mkdir -p "$OUTPUT_DIR"

    xcodebuild \
        -project "$PROJECT" \
        -scheme "$scheme" \
        -configuration "$configuration" \
        -destination 'generic/platform=iOS' \
        -derivedDataPath "$derived_data" \
        CODE_SIGNING_ALLOWED=NO \
        COMPILER_INDEX_STORE_ENABLE=NO \
        ARCHS=arm64 \
        build

    if [ ! -f "$app_path/BeastLocator" ]; then
        echo "error: built app executable was not found: $app_path/BeastLocator" >&2
        exit 1
    fi

    sign_app "$variant" "$app_path"
    codesign --verify --deep --strict "$app_path"

    mkdir -p "$payload_dir/Payload"
    ditto "$app_path" "$payload_dir/Payload/BeastLocator.app"
    (
        cd "$payload_dir"
        ditto -c -k --sequesterRsrc --keepParent Payload "$ipa_path"
    )
    rm -rf "$payload_dir"

    echo "==> Created $ipa_path"
}

require_command xcodebuild
require_command codesign
require_command ditto

case "${1:-all}" in
    all)
        build_variant trollstore
        build_variant nonjailbreak
        ;;
    trollstore|nonjailbreak)
        build_variant "$1"
        ;;
    -h|--help|help)
        usage
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac
