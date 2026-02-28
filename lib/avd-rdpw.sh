list_rdpw_candidates() {
  local tmp
  tmp="$(mktemp)"
  trap 'rm -f "$tmp"' RETURN

  local found_any=0
  local dir

  for dir in "$HOME/avd" "$HOME/Downloads"; do
    [[ -d "$dir" ]] || continue
    while IFS= read -r -d '' f; do
      found_any=1

      local epoch ts tenant
      epoch="$(stat -c %Y "$f" 2>/dev/null || echo 0)"
      ts="$(date -d "@$epoch" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "$epoch")"

      tenant="$(grep -m1 '^aadtenantid:s:' "$f" | cut -d: -f3- | tr -d '\r' || true)"
      [[ -n "$tenant" ]] || tenant="UNKNOWN"

      printf '%s\t%s\t%s\t%s\n' "$tenant" "$epoch" "$ts" "$f" >> "$tmp"
    done < <(find "$dir" -maxdepth 1 -type f -name '*.rdpw' -print0 2>/dev/null)
  done

  if [[ "$found_any" -eq 0 || ! -s "$tmp" ]]; then
    echo "No *.rdpw files found in:"
    echo "  - $HOME/avd"
    echo "  - $HOME/Downloads"
    return 1
  fi

  sort -t $'\t' -k1,1 -k2,2nr "$tmp" | awk -F'\t' '
    BEGIN {
      green = "\033[1;32m";
      amber = "\033[1;33m";
      reset = "\033[0m";
      prev = "";
      print "RDPW candidates (grouped by tenantId; newest per tenant is green):\n";
      print "Search paths:";
      print "  - ~/avd";
      print "  - ~/Downloads\n";
    }
    {
      tenant=$1; ts=$3; path=$4;

      if (tenant != prev) {
        if (NR > 1) print "";
        print "TenantId: " tenant;
        print "timestamp\t\tpath\t\ttenantId";
        first_in_group = 1;
        prev = tenant;
      }

      color = (first_in_group ? green : amber);
      printf "%s%s\t%s\t%s%s\n", color, ts, path, tenant, reset;

      first_in_group = 0;
    }
  '
}

pick_newest_rdpw() {
  local dir="$1"
  [[ -d "$dir" ]] || return 1

  local newest
  newest="$(
    find "$dir" -maxdepth 1 -type f -name '*.rdpw' -printf '%T@ %p\0' 2>/dev/null \
      | sort -zr -n \
      | head -z -n 1 \
      | tr -d '\0' \
      | cut -d' ' -f2-
  )"

  [[ -n "${newest:-}" ]] || return 1
  printf '%s' "$newest"
}

resolve_rdpw() {
  RDPW="${RDPW_ARG:-${RDPW:-}}"
  if [[ -z "$RDPW" ]]; then
    RDPW="$(pick_newest_rdpw "$HOME/avd" || true)"
  fi
  if [[ -z "$RDPW" ]]; then
    RDPW="$(pick_newest_rdpw "$HOME/Downloads" || true)"
  fi
}

require_rdpw() {
  if [[ -z "$RDPW" ]]; then
    echo "ERROR: No .rdpw file found." >&2
    echo "  - Pass one as an argument, or" >&2
    echo "  - Set RDPW=/path/to/file.rdpw, or" >&2
    echo "  - Put a .rdpw in ~/avd (preferred) or ~/Downloads" >&2
    exit 1
  fi

  if [[ ! -f "$RDPW" ]]; then
    echo "ERROR: RDPW not found: $RDPW" >&2
    exit 1
  fi
}

derive_avd_tenant() {
  local guid_re='^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$'
  local tenant_from_file

  tenant_from_file="$(grep -m1 '^aadtenantid:s:' "$RDPW" | cut -d: -f3- | tr -d '\r' || true)"

  if [[ ! "$AVD_TENANT" =~ $guid_re ]]; then
    AVD_TENANT="$tenant_from_file"
  fi

  if [[ ! "$AVD_TENANT" =~ $guid_re ]]; then
    echo "ERROR: Could not determine AVD_TENANT." >&2
    echo "       Found: '${AVD_TENANT}'" >&2
    echo "       Expected a line like: aadtenantid:s:<guid> inside $RDPW" >&2
    exit 1
  fi
}
