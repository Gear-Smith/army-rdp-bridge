#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(
  cd -- "$(dirname -- "${BASH_SOURCE[0]}")" >/dev/null 2>&1
  pwd
)"

PRINT_CONFIG=0
LIST_ONLY=0
LOG_LEVEL_ARG=""
LOG_LEVEL=""
FREERDP_LOG_LEVEL=""
RDPW_ARG=""
RDPW="${RDPW:-}"

# shellcheck source=lib/avd-common.sh
source "$SCRIPT_DIR/lib/avd-common.sh"
# shellcheck source=lib/avd-rdpw.sh
source "$SCRIPT_DIR/lib/avd-rdpw.sh"
# shellcheck source=lib/avd-runtime.sh
source "$SCRIPT_DIR/lib/avd-runtime.sh"

main() {
  parse_args "$@"

  if [[ "$LIST_ONLY" -eq 1 ]]; then
    list_rdpw_candidates
    exit 0
  fi

  resolve_rdpw
  require_rdpw
  load_env_defaults
  resolve_log_level
  derive_avd_user
  derive_avd_tenant

  if [[ "$PRINT_CONFIG" -eq 1 ]]; then
    print_config
    exit 0
  fi

  require_runtime_dependencies
  run_connection
}

main "$@"
