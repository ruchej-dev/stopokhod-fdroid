#!/usr/bin/env bash
# Rebuilds the self-hosted F-Droid repository from a published Stopokhod GitHub release.
#
# Usage: tools/update-repo.sh <version>
#   e.g. tools/update-repo.sh 1.5.0
#
# Environment:
#   FDROID_KEYSTORE_BASE64  base64-encoded PKCS12 repository signing keystore (CI)
#   FDROID_KEYSTORE_FILE    path to an existing keystore (local alternative)
#   FDROID_KEYSTORE_PASSWORD password for the keystore and repository key
#   FDROID_KEY_ALIAS        key alias, defaults to stopokhod-repo
#   ANDROID_SDK_ROOT / ANDROID_HOME  Android SDK with build-tools (apksigner)
#   FDROID                  fdroidserver executable, defaults to fdroid
set -euo pipefail

VERSION="${1:-}"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Usage: tools/update-repo.sh <version, e.g. 1.5.0>" >&2
    exit 2
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

FDROID="${FDROID:-fdroid}"
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
if [[ ! -d "$ANDROID_SDK_ROOT" ]]; then
    echo "Android SDK not found at $ANDROID_SDK_ROOT (set ANDROID_SDK_ROOT or ANDROID_HOME)" >&2
    exit 1
fi
if ! command -v "$FDROID" >/dev/null 2>&1; then
    echo "fdroidserver not found: $FDROID (install fdroidserver or set FDROID)" >&2
    exit 1
fi
if [[ -z "${FDROID_KEYSTORE_PASSWORD:-}" ]]; then
    echo "FDROID_KEYSTORE_PASSWORD is not set" >&2
    exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

KEYSTORE="${FDROID_KEYSTORE_FILE:-}"
if [[ -z "$KEYSTORE" ]]; then
    if [[ -z "${FDROID_KEYSTORE_BASE64:-}" ]]; then
        echo "Set FDROID_KEYSTORE_BASE64 or FDROID_KEYSTORE_FILE" >&2
        exit 1
    fi
    KEYSTORE="$TMP/repo-keystore.p12"
    printf '%s' "$FDROID_KEYSTORE_BASE64" | base64 --decode > "$KEYSTORE"
fi

echo "Resolving Stopokhod $VERSION..."
curl --fail --location --silent --show-error \
    "https://raw.githubusercontent.com/ruchej-dev/stopokhod/v${VERSION}/version.properties" \
    -o "$TMP/version.properties"
FILE_VERSION="$(sed -n 's/^versionName=//p' "$TMP/version.properties")"
VERSION_CODE="$(sed -n 's/^versionCode=//p' "$TMP/version.properties")"
if [[ "$FILE_VERSION" != "$VERSION" ]]; then
    echo "Tag v${VERSION} does not match versionName=${FILE_VERSION}" >&2
    exit 1
fi
if [[ ! "$VERSION_CODE" =~ ^[0-9]+$ ]]; then
    echo "Invalid versionCode=${VERSION_CODE} in version.properties" >&2
    exit 1
fi

APK_URL="https://github.com/ruchej-dev/stopokhod/releases/download/v${VERSION}/stopokhod-${VERSION}-release.apk"
curl --fail --location --silent --show-error "$APK_URL" -o "$TMP/app.apk"
echo "Downloaded $APK_URL"

cp -a metadata "$TMP/metadata"
mkdir -p "$TMP/repo" "$TMP/archive"
if [[ -d fdroid/repo ]]; then
    cp -a fdroid/repo/. "$TMP/repo/"
fi
if [[ -d fdroid/archive ]]; then
    cp -a fdroid/archive/. "$TMP/archive/"
fi
# fdroidserver resolves repo_icon relative to the working directory and copies it into
# repo/icons/<basename>; keep the source icon next to the temporary config.
if [[ -f assets/icon.png ]]; then
    cp assets/icon.png "$TMP/icon.png"
    mkdir -p "$TMP/repo/icons"
    cp assets/icon.png "$TMP/repo/icons/icon.png"
fi

cp "$TMP/app.apk" "$TMP/repo/com.stopokhod.app_${VERSION_CODE}.apk"
sed -i -E \
    "s/^CurrentVersion: .*/CurrentVersion: ${VERSION}/; s/^CurrentVersionCode: .*/CurrentVersionCode: ${VERSION_CODE}/" \
    "$TMP/metadata/com.stopokhod.app.yml"

cat > "$TMP/config.yml" <<EOF
sdk_path: ${ANDROID_SDK_ROOT}
keystore: ${KEYSTORE}
keystorepass: ${FDROID_KEYSTORE_PASSWORD}
keypass: ${FDROID_KEYSTORE_PASSWORD}
repo_keyalias: ${FDROID_KEY_ALIAS:-stopokhod-repo}
keydname: CN=Stopokhod F-Droid Repository, OU=Stopokhod, O=Alexander Grigoryevich Vinogradov, C=RU
repo_url: https://ruchej-dev.github.io/stopokhod-fdroid/fdroid/repo
repo_name: Stopokhod
repo_description: >-
  Self-hosted F-Droid repository for Stopokhod / Стопоход: official builds
  published by the author under the Stopokhod Non-Commercial License 1.1.
archive_older: 0
repo_icon: icon.png
EOF
chmod 600 "$TMP/config.yml" "$KEYSTORE"

(cd "$TMP" && "$FDROID" update --pretty --use-date-from-apk)
rm -rf "$TMP/repo/status"

mkdir -p fdroid/repo fdroid/archive metadata
cp -a "$TMP/repo/." fdroid/repo/
cp -a "$TMP/archive/." fdroid/archive/
cp -a "$TMP/metadata/." metadata/

echo "Published Stopokhod ${VERSION} (versionCode ${VERSION_CODE}) to fdroid/repo"
