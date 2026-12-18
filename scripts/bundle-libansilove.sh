#!/bin/sh
# Bundle libansilove and its transitive Homebrew dependencies into
# Ascension.app/Contents/Frameworks so the built app is self-contained and
# does not need Homebrew at runtime.
#
# Runs as an Xcode "Run Script" build phase after the link phase (it uses
# CODESIGNING_FOLDER_PATH). Can also be invoked standalone:
#
#   scripts/bundle-libansilove.sh /path/to/Ascension.app
#
# Idempotent: safe to run repeatedly on the same bundle.
set -eu

APP="${CODESIGNING_FOLDER_PATH:-${1:-}}"
[ -n "$APP" ] || { echo 'error: no app bundle path (set CODESIGNING_FOLDER_PATH or pass $1)' >&2; exit 1; }
[ -d "$APP" ] || { echo "error: $APP is not a bundle" >&2; exit 1; }

APP_BIN="$APP/Contents/MacOS/Ascension"
FW_DIR="$APP/Contents/Frameworks"

BREW_PREFIX="$(brew --prefix 2>/dev/null || echo /opt/homebrew)"
LIBS_ROOT="$BREW_PREFIX/opt"
SEED="$LIBS_ROOT/libansilove/lib/libansilove.1.dylib"

[ -e "$SEED" ] || { echo 'error: libansilove not found; run: brew install libansilove' >&2; exit 1; }

# Resolve a possibly-symlinked path to its real file.
resolve() {
  local f="$1" t
  while [ -L "$f" ]; do
    t="$(readlink "$f")"
    case "$t" in
      /*) f="$t" ;;
      *)  f="$(dirname "$f")/$t" ;;
    esac
  done
  printf '%s\n' "$f"
}

# Locate a Homebrew library by filename.
locate_lib() {
  find -L "$LIBS_ROOT" -maxdepth 3 -name "$1" -type f 2>/dev/null | head -1
}

# Collect the transitive closure of Homebrew dylibs: absolute
# /opt/homebrew load commands plus @rpath-referenced dependencies.
queue="$SEED"
all=""
while [ -n "$queue" ]; do
  next=""
  for f in $queue; do
    case " $all " in
      *" $f "*) continue ;;
    esac
    all="$all $f"
    for dep in $(otool -L "$f" 2>/dev/null | awk '/^[[:space:]]+\/opt\/homebrew\// {print $1}'); do
      case " $all $next " in
        *" $dep "*) ;;
        *) next="$next $dep" ;;
      esac
    done
    for rp in $(otool -L "$f" 2>/dev/null | awk '/^[[:space:]]+@rpath\// {print $1}'); do
      name="${rp#@rpath/}"
      loc="$(locate_lib "$name")"
      [ -n "$loc" ] || continue
      case " $all $next " in
        *" $loc "*) ;;
        *) next="$next $loc" ;;
      esac
    done
  done
  queue="$next"
done

mkdir -p "$FW_DIR"

# Copy real files under their referenced names.
for f in $all; do
  name="$(basename "$f")"
  real="$(resolve "$f")"
  cp "$real" "$FW_DIR/$name"
  chmod u+w "$FW_DIR/$name"
done

# Rewrite install names and cross-references inside Frameworks. Dylibs
# reference each other via @loader_path (same directory); the app binary
# reaches them through its existing @executable_path/../Frameworks rpath.
for f in $all; do
  name="$(basename "$f")"
  bin="$FW_DIR/$name"
  id="$(otool -D "$bin" 2>/dev/null | tail -1 | sed 's/^[[:space:]]*//')"
  install_name_tool -id "@rpath/$name" "$bin" 2>/dev/null
  for old in $all; do
    oname="$(basename "$old")"
    if otool -L "$bin" | grep -qF "$old"; then
      install_name_tool -change "$old" "@loader_path/$oname" "$bin" 2>/dev/null
    fi
  done
  for rp in $(otool -L "$bin" | awk '/^[[:space:]]+@rpath\// {print $1}'); do
    [ "$rp" = "$id" ] && continue
    oname="${rp#@rpath/}"
    install_name_tool -change "$rp" "@loader_path/$oname" "$bin" 2>/dev/null
  done
done

# Rewrite the app binary's references.
for old in $all; do
  oname="$(basename "$old")"
  if otool -L "$APP_BIN" | grep -qF "$old"; then
    install_name_tool -change "$old" "@rpath/$oname" "$APP_BIN" 2>/dev/null
  fi
done

count=$(echo "$all" | tr ' ' '\n' | sed '/^$/d' | wc -l | tr -d ' ')
echo "bundle-libansilove: bundled $count dylibs into Frameworks"

# install_name_tool invalidates the ad-hoc signatures of the modified code.
# With CODE_SIGN_IDENTITY empty Xcode does not run its own signing step, so
# re-sign the bundled dylibs and the app here.
for f in $all; do
  name="$(basename "$f")"
  if ! codesign --force --sign - --timestamp=none "$FW_DIR/$name" >/dev/null 2>&1; then
    echo "bundle-libansilove: codesign failed for $name" >&2
    exit 1
  fi
done

if ! codesign --force --sign - --timestamp=none "$APP" >/dev/null 2>&1; then
  echo "bundle-libansilove: codesign failed for $APP" >&2
  exit 1
fi
