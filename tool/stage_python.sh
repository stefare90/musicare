#!/bin/bash
# Stages the flat Python app (every engine + the shared plugin_runtime package + the
# contract/SDK packages + the unified main.py) from the musicare_plugin_sdk repository and
# packages it into the Flutter assets that serious_python runs on the device.
#
# Staging only: it does not build the app. Use ./tool/build.sh [debug|release].
#
# Usage: ./tool/stage_python.sh [Android | Linux]

set -e

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT_DIR=$(dirname "$SCRIPT_DIR")
cd "$ROOT_DIR"

PLATFORM=${1:-Android}
case "$PLATFORM" in
  Android | Linux) ;;
  *)
    echo "❌ Error: unsupported platform '$PLATFORM' (expected Android or Linux)."
    echo "   Usage: ./tool/stage_python.sh [Android | Linux]"
    exit 1
    ;;
esac

echo "=================================================="
echo "1. Resolving the plugin platform repository"
echo "=================================================="

# The staging sources live in the musicare_plugin_sdk repository (the pubspec git
# dependency). Prefer the workspace checkout, then fall back to the pub-cache clone.
PLATFORM_DIR=""
for CANDIDATE in "$ROOT_DIR/../musicare_plugin_sdk" "$ROOT_DIR/../../musicare_plugin_sdk"; do
  if [ -f "$CANDIDATE/python/runtime/main.py" ]; then
    PLATFORM_DIR=$(realpath "$CANDIDATE")
    break
  fi
done

if [ -z "$PLATFORM_DIR" ]; then
  PUB_CACHE_DIR=$(find "$HOME/.pub-cache/git" -maxdepth 1 -type d \
    -name "musicare_plugin_sdk-*" 2>/dev/null | head -n 1)
  if [ -n "$PUB_CACHE_DIR" ] && [ -f "$PUB_CACHE_DIR/python/runtime/main.py" ]; then
    PLATFORM_DIR="$PUB_CACHE_DIR"
  fi
fi

if [ -z "$PLATFORM_DIR" ]; then
  echo "❌ Error: could not locate the 'musicare_plugin_sdk' repository."
  echo "Expected it at ../musicare_plugin_sdk (workspace) or in ~/.pub-cache/git/"
  exit 1
fi

echo "Found plugin platform at: $PLATFORM_DIR"

echo "=================================================="
echo "2. Staging the SeriousPython host runtime ($PLATFORM)"
echo "=================================================="
STAGING_SOURCES=(
  python/runtime/main.py
  python/runtime/plugin_runtime
  python/runtime/audio/audio_engine.py
  python/runtime/metadata/metadata_engine.py
  python/runtime/lyrics/lyrics_engine.py
  python/sdk/musicare_plugin_contract
  python/sdk/musicare_plugin_auth
  python/sdk/musicare_plugin_http
  python/sdk/musicare_audio_plugin_sdk
  python/sdk/musicare_metadata_plugin_sdk
  python/sdk/musicare_lyrics_plugin_sdk
)
for SOURCE in "${STAGING_SOURCES[@]}"; do
  if [ ! -e "$PLATFORM_DIR/$SOURCE" ]; then
    echo "❌ Error: staging source missing: $PLATFORM_DIR/$SOURCE"
    exit 1
  fi
done

rm -rf build/python-app build/site-packages build/host_staging
mkdir -p build/python-app build/site-packages build/host_staging

cp "$PLATFORM_DIR/python/runtime/main.py" build/host_staging/main.py
cp -r "$PLATFORM_DIR/python/runtime/plugin_runtime" build/host_staging/plugin_runtime
cp "$PLATFORM_DIR/python/runtime/audio/audio_engine.py" \
  build/host_staging/audio_engine.py
cp "$PLATFORM_DIR/python/runtime/metadata/metadata_engine.py" \
  build/host_staging/metadata_engine.py
cp "$PLATFORM_DIR/python/runtime/lyrics/lyrics_engine.py" \
  build/host_staging/lyrics_engine.py
# The domain SDKs import the shared packages at module level: copy them first.
cp -r "$PLATFORM_DIR/python/sdk/musicare_plugin_contract" \
  build/host_staging/
cp -r "$PLATFORM_DIR/python/sdk/musicare_plugin_auth" \
  build/host_staging/
cp -r "$PLATFORM_DIR/python/sdk/musicare_plugin_http" \
  build/host_staging/
cp -r "$PLATFORM_DIR/python/sdk/musicare_audio_plugin_sdk" \
  build/host_staging/
cp -r "$PLATFORM_DIR/python/sdk/musicare_metadata_plugin_sdk" \
  build/host_staging/
cp -r "$PLATFORM_DIR/python/sdk/musicare_lyrics_plugin_sdk" \
  build/host_staging/

export SERIOUS_PYTHON_SITE_PACKAGES="$ROOT_DIR/build/site-packages"
export SERIOUS_PYTHON_APP="$ROOT_DIR/build/python-app"

# `--requirements` values go straight to `pip install`, so `-r <file>` is how a
# requirements file is passed (the `=` form keeps the leading dash unambiguous).
dart run serious_python:main package build/host_staging \
  -p "$PLATFORM" \
  --requirements=-r \
  --requirements="$PLATFORM_DIR/python/runtime/metadata/requirements.txt" \
  --compile-packages \
  --cleanup-packages

# serious_python packaging is silent on failure: `dart run serious_python:main
# package` swallows the missing SERIOUS_PYTHON_APP exception and exits 0
# (<pub-cache>/serious_python-4.7.0/bin/package_command.dart), and the Gradle
# packageApp task returns early when the variable is null or blank
# (serious_python_android-4.7.0/android/build.gradle.kts). Verify the artifacts,
# not the exit code, otherwise an APK without the Python runtime looks valid.
STAGING_ERRORS=()

MAIN_FILES=(main.py audio_engine.py metadata_engine.py lyrics_engine.py)
for FILE in "${MAIN_FILES[@]}"; do
  if [ ! -s "build/python-app/$FILE" ]; then
    STAGING_ERRORS+=("build/python-app/$FILE is missing or empty")
  fi
done

SDK_DIRS=(musicare_audio_plugin_sdk musicare_metadata_plugin_sdk musicare_lyrics_plugin_sdk musicare_plugin_contract musicare_plugin_auth musicare_plugin_http)
for SDK in "${SDK_DIRS[@]}"; do
  if [ ! -d "build/python-app/$SDK" ] \
    || [ -z "$(ls -A "build/python-app/$SDK" 2>/dev/null)" ]; then
    STAGING_ERRORS+=("build/python-app/$SDK/ is missing or empty")
  fi
done

RUNTIME_FILES=(plugin_runtime/__init__.py plugin_runtime/auth.py plugin_runtime/loader.py plugin_runtime/http.py)
for FILE in "${RUNTIME_FILES[@]}"; do
  if [ ! -s "build/python-app/$FILE" ]; then
    STAGING_ERRORS+=("build/python-app/$FILE is missing or empty")
  fi
done

if [ "$PLATFORM" = "Android" ]; then
  for ABI in arm64-v8a armeabi-v7a x86_64; do
    if [ ! -d "build/site-packages/$ABI/flask" ] \
      || [ -z "$(ls -A "build/site-packages/$ABI/flask" 2>/dev/null)" ]; then
      STAGING_ERRORS+=("build/site-packages/$ABI/flask/ is missing or empty")
    fi
  done
else
  # The Linux packaging installs the dependencies flat (no ABI split).
  if [ ! -d "build/site-packages/flask" ] \
    || [ -z "$(ls -A "build/site-packages/flask" 2>/dev/null)" ]; then
    STAGING_ERRORS+=("build/site-packages/flask/ is missing or empty")
  fi
fi

if [ ${#STAGING_ERRORS[@]} -gt 0 ]; then
  echo "=================================================="
  echo "❌ Error: SeriousPython staging is incomplete for $PLATFORM"
  echo "=================================================="
  for STAGING_ERROR in "${STAGING_ERRORS[@]}"; do
    echo "   - $STAGING_ERROR"
  done
  echo ""
  echo "The packaging command reported success, but it produces nothing when"
  echo "SERIOUS_PYTHON_APP is unset: the serious_python CLI swallows it (exit 0)"
  echo "and the Gradle task skips it. Without those artifacts the build contains"
  echo "no Python runtime at all (no app.zip/sitepackages.zip)."
  echo ""
  echo "Re-run the staging from the project root (it exports both variables):"
  echo "   ./tool/stage_python.sh $PLATFORM"
  exit 1
fi

echo "=================================================="
echo "✅ SeriousPython Host Runtime staged successfully for $PLATFORM!"
echo "=================================================="
echo ""
echo "Artifacts: build/python-app, build/site-packages"
echo "Build the app with: ./tool/build.sh [debug|release]"
