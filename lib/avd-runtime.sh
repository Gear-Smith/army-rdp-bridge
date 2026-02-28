require_runtime_dependencies() {
  command -v expect >/dev/null 2>&1 || { echo "ERROR: expect not installed (sudo pacman -S expect)" >&2; exit 1; }
  command -v sdl-freerdp3 >/dev/null 2>&1 || { echo "ERROR: sdl-freerdp3 not found (sudo pacman -S freerdp)" >&2; exit 1; }
  [[ -f "$SCRIPT_DIR/scripts/avd-auth.expect" ]] || {
    echo "ERROR: scripts/avd-auth.expect not found." >&2
    echo "       Keep the repo tree together or copy avd.sh, lib/, and scripts/ as one install tree." >&2
    exit 1
  }
}

run_connection() {
  export RDPW AVD_USER AVD_TENANT FREERDP_LOG_LEVEL MAX_REDIRECTS
  expect -f "$SCRIPT_DIR/scripts/avd-auth.expect"
}
