#!/usr/bin/env bash
set -euo pipefail

ROOT_WIN="E:/Program Files/Steam/steamapps/common/GarrysMod"
BUILD_DIR=".build"

# ----------
# Utilities
# ----------
log() {
  local header="${1:-INFO}"
  local message="${2:-}"
  local color=""
  local reset=""

  if [[ -t 1 ]]; then
    case "$header" in
      ERROR) color=$'\033[31m' ;;
      INFO) color=$'\033[32m' ;;
    esac

    if [[ -n "$color" ]]; then
      reset=$'\033[0m'
    fi
  fi

  printf "%s%s%s %s\n" "$color" "$header" "$reset" "$message"
}

to_unix_path() {
  local p="$1"
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -u "$p"
  else
    printf '%s\n' "$p"
  fi
}

sanitize_name() {
  local input="$1"
  local lower
  lower="$(printf '%s' "$input" | tr '[:upper:]' '[:lower:]')"
  lower="$(printf '%s' "$lower" | sed -E 's/[[:space:]-]+/_/g; s/[^a-z0-9_]//g')"
  printf '%s\n' "$lower"
}

resolve_target() {
  local arg="${1:-}"
  local lower
  lower="$(printf '%s' "$arg" | tr '[:upper:]' '[:lower:]')"

  case "$lower" in
    1|cheat-map|cheat_map) echo "cheat-map" ;;
    2|dark-mode|dark_mode) echo "dark-mode" ;;
    3|destructible-doors|destructible_doors) echo "destructible-doors";;
    4|particle-loader|particle_loader) echo "particle-loader" ;;
    5|private-reserve|private_reserve) echo "private-reserve" ;;
    6|sc-killfeed|sc_killfeed) echo "sc-killfeed" ;;
    7|sc-tools|sc_tools) echo "sc-tools" ;;
    8|sc-turrets|sc_turrets) echo "sc-turrets" ;;
    9|sc-weapons|sc_weapons) echo "sc-weapons" ;;
    10|subtitle-framework|subtitle_framework) echo "subtitle-framework" ;;
    *) echo "" ;;
  esac
}

show_target_prompt() {
  {
    echo "What do you want to build?"
    echo "[1] Cheat Map"
    echo "[2] Dark Mode"
    echo "[3] Destructible Doors"
    echo "[4] Particle Loader"
    echo "[5] Private Reserve"
    echo "[6] SC Killfeed"
    echo "[7] SC Tools"
    echo "[8] SC Turrets"
    echo "[9] SC Weapons"
    echo "[10] Subtitle Framework"
  } >&2
  read -r -p "Choice: " choice_arg post_arg >&2 || true
  local target
  target="$(resolve_target "$choice_arg")"
  echo "${target}:${post_arg:-}"
}

show_post_build_prompt() {
  {
    echo
    echo "Build finished. What do you want to do next?"
    echo "[1] Copy to default destination"
    echo "[2] Copy to custom destination"
    echo "[3] Do not copy"
  } >&2
  read -r -p "Choice: " post_choice >&2
  echo "$post_choice"
}

copy_recursive() {
  local src="$1"
  local dst="$2"

  if [[ ! -d "$src" ]]; then
    log "ERROR" "Source directory does not exist: $src"
    return 1
  fi

  mkdir -p "$dst"
  cp -rf "$src"/* "$dst"/
  log "INFO" "Copied contents of '$src' to '$dst'"
}

copy_artifact() {
  local src_file="$1"
  local dst_dir="$2"

  mkdir -p "$dst_dir"
  cp -f "$src_file" "$dst_dir"/
  log "INFO" "Copied '$src_file' to '$dst_dir'"
}

build_gma() {
  local addon_dir="$1"
  local lower
  lower="$(sanitize_name "$addon_dir")"

  mkdir -p "$BUILD_DIR"

  local out_gma="$BUILD_DIR/$lower.gma"
  # Keep gmad log output on stderr so command substitution captures only the artifact path.
  "$GMAD" create -folder "$addon_dir" -out "$out_gma" >&2
  echo "$out_gma"
}

# ----------
# Main
# ----------
ROOT="$(to_unix_path "$ROOT_WIN")"
ADDONS="$ROOT/garrysmod/addons"
ADDONS_TEST="$ADDONS/test"
ADDONS_PRIVATE="$ADDONS/private"

if [[ ! -d "$ROOT" ]]; then
  log "ERROR" "GMod is not installed. (missing: $ROOT)"
  exit 1
fi

GMAD_64="$ROOT/bin/win64/gmad.exe"
GMAD_32="$ROOT/bin/gmad.exe"

if [[ -f "$GMAD_64" ]]; then
  GMAD="$GMAD_64"
  log "INFO" "Using 64bit gmad.exe"
elif [[ -f "$GMAD_32" ]]; then
  GMAD="$GMAD_32"
  log "INFO" "Using 32bit gmad.exe"
else
  log "ERROR" "gmad.exe not found."
  exit 1
fi

arg1="${1:-}"
arg2="${2:-}"
auto_post_choice=""

if [[ -z "$arg1" ]]; then
  prompt_res="$(show_target_prompt)"
  target="${prompt_res%%:*}"
  auto_post_choice="${prompt_res#*:}"
else
  target="$(resolve_target "$arg1")"
  auto_post_choice="$arg2"
fi

if [[ -z "$target" ]]; then
  log "ERROR" "Invalid choice or argument."
  exit 1
fi

log "INFO" "target: $target"

artifact_path=""
default_copy_dst=""
source_copy_dir=""
copy_mode=""

case "$target" in
  dark-mode)
    source_copy_dir="dark-mode"
    default_copy_dst="$ADDONS/DarkMode"
    copy_mode="directory"
    ;;
  *)
    artifact_path="$(build_gma "$target")"
    default_copy_dst="$ADDONS_TEST"
    copy_mode="file"
    ;;
esac

if [[ -n "$auto_post_choice" ]]; then
  post_choice="$auto_post_choice"
else
  post_choice="$(show_post_build_prompt)"
fi

case "$post_choice" in
  1)
    if [[ "$copy_mode" == "directory" ]]; then
      copy_recursive "$source_copy_dir" "$default_copy_dst"
    else
      copy_artifact "$artifact_path" "$default_copy_dst"
    fi
    ;;
  2)
    read -r -p "Enter custom destination path: " custom_dst
    if [[ -z "$custom_dst" ]]; then
      log "ERROR" "Destination path is empty."
      exit 1
    fi

    custom_dst="$(to_unix_path "$custom_dst")"
    if [[ "$copy_mode" == "directory" ]]; then
      copy_recursive "$source_copy_dir" "$custom_dst"
    else
      copy_artifact "$artifact_path" "$custom_dst"
    fi
    ;;
  3)
    if [[ "$copy_mode" == "directory" ]]; then
      log "INFO" "Skipped copy for '$source_copy_dir'."
    else
      log "INFO" "Skipped copy. Built artifact remains at '$artifact_path'."
    fi
    ;;
  *)
    log "ERROR" "Invalid post-build choice."
    exit 1
    ;;
esac

read -r -n 1 -s -p "Press any key to continue..."
echo
