usage() {
  cat <<'USAGE'
Usage:
  avd.sh [--help] [--list] [--print-config|--dry-run]
         [--log-level <error|warn|debug>] [RDPW_FILE]

Environment:
  AVD_UPN   (recommended) UPN like: first.m.last.mil@army.mil
  AVD_USER  Alternative to AVD_UPN: .\AzureAD\first.m.last.mil@army.mil
  AVD_TENANT Optional tenant GUID. If missing/invalid, derived from the .rdpw.
  AVD_LOG_LEVEL Optional. One of: error, warn, debug. Default: warn
  MAX_REDIRECTS Optional. Default: 3
  RDPW Optional path if not passing as arg.

Examples:
  AVD_UPN="first.m.last.mil@army.mil" ./avd.sh "$HOME/avd/Army Desktop.rdpw"
  AVD_USER=".\AzureAD\first.m.last.mil@army.mil" ./avd.sh --print-config
  AVD_LOG_LEVEL=debug ./avd.sh
  ./avd.sh --log-level error
  MAX_REDIRECTS=5 AVD_UPN="first.m.last.mil@army.mil" ./avd.sh --dry-run
  ./avd.sh --list

Notes:
  --print-config / --dry-run prints derived values and exits 0 (no connection attempt).
  --list prints discovered *.rdpw files in ~/avd and ~/Downloads and exits.
USAGE
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --list)
        LIST_ONLY=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      --print-config|--dry-run)
        PRINT_CONFIG=1
        shift
        ;;
      --log-level)
        if [[ $# -lt 2 ]]; then
          echo "ERROR: --log-level requires a value: error, warn, or debug" >&2
          usage >&2
          exit 2
        fi
        LOG_LEVEL_ARG="$2"
        shift 2
        ;;
      --)
        shift
        break
        ;;
      -*)
        echo "ERROR: Unknown option: $1" >&2
        usage >&2
        exit 2
        ;;
      *)
        RDPW_ARG="$1"
        shift
        ;;
    esac
  done
}

load_env_defaults() {
  AVD_UPN="${AVD_UPN:-}"
  AVD_USER="${AVD_USER:-}"
  AVD_TENANT="${AVD_TENANT:-}"
  AVD_LOG_LEVEL="${AVD_LOG_LEVEL:-warn}"
  MAX_REDIRECTS="${MAX_REDIRECTS:-3}"
}

resolve_log_level() {
  local candidate

  candidate="$AVD_LOG_LEVEL"
  if [[ -n "$LOG_LEVEL_ARG" ]]; then
    candidate="$LOG_LEVEL_ARG"
  fi

  candidate="${candidate,,}"

  case "$candidate" in
    error)
      LOG_LEVEL="error"
      FREERDP_LOG_LEVEL="ERROR"
      ;;
    warn)
      LOG_LEVEL="warn"
      FREERDP_LOG_LEVEL="WARN"
      ;;
    debug)
      LOG_LEVEL="debug"
      FREERDP_LOG_LEVEL="INFO"
      ;;
    *)
      echo "ERROR: Invalid log level: ${candidate:-<empty>}" >&2
      echo "       Valid values: error, warn, debug" >&2
      if [[ -n "$LOG_LEVEL_ARG" ]]; then
        usage >&2
        exit 2
      fi
      exit 1
      ;;
  esac
}

derive_avd_user() {
  if [[ -n "$AVD_USER" ]]; then
    return
  fi

  if [[ -z "$AVD_UPN" ]]; then
    echo "ERROR: Set AVD_UPN (first.m.last.mil@army.mil) or AVD_USER (.\\AzureAD\\first.m.last.mil@army.mil)" >&2
    exit 1
  fi

  AVD_USER=".\AzureAD\\${AVD_UPN}"
}

print_config() {
  echo "Derived configuration:"
  echo "  RDPW        : $RDPW"
  echo "  AVD_USER    : $AVD_USER"
  echo "  AVD_TENANT  : $AVD_TENANT"
  echo "  LOG_LEVEL   : $LOG_LEVEL"
  echo "  RDP_LOG_LEVEL: $FREERDP_LOG_LEVEL"
  echo "  MAX_REDIRECTS: $MAX_REDIRECTS"
  echo
  echo "FreeRDP command (for reference):"
  echo "  sdl-freerdp3 \"$RDPW\" \\"
  echo "    /gateway:type:arm \\"
  echo "    /sec:aad \\"
  echo "    /u:\"$AVD_USER\" \\"
  echo "    /smartcard \\"
  echo "    /azure:tenantid:$AVD_TENANT,use-tenantid:on,ad:login.microsoftonline.us,avd-scope:https://www.wvd.azure.us/.default,avd-access:https://login.microsoftonline.com/common/oauth2/nativeclient \\"
  echo "    /timeout:600000 \\"
  echo "    /log-level:$FREERDP_LOG_LEVEL"
}
