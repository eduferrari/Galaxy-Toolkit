#!/usr/bin/env bash
# Galaxy Toolkit – Report module
# Generates HTML, TXT, and JSON reports of device state and actions.

# ─── Report output path ──────────────────────────────────────
REPORT_DIR=""
REPORT_PREFIX=""

# ─── Initialize ──────────────────────────────────────────────

_report_init() {
    REPORT_DIR="${PROJECT_ROOT}/${DIR_REPORTS}"
    mkdir -p "$REPORT_DIR"
    REPORT_PREFIX="${DEVICE_MODEL}_$(date '+%Y%m%d_%H%M%S')"
}

# ─── JSON report ─────────────────────────────────────────────

_report_json() {
    local output="${REPORT_DIR}/${REPORT_PREFIX}.json"
    log_info "Generating JSON report..."

    cat > "$output" << JSONEOF
{
  "generated": "$(date -Iseconds)",
  "tool_version": "$(cat "${PROJECT_ROOT}/VERSION" 2>/dev/null || echo "unknown")",
  "device": {
    "model": "${DEVICE_MODEL}",
    "brand": "${DEVICE_BRAND}",
    "market_name": "${DEVICE_MARKET_NAME}",
    "serial": "${DEVICE_SERIAL}",
    "android": "${DEVICE_ANDROID}",
    "sdk": "${DEVICE_SDK}",
    "oneui": "${DEVICE_ONEUI:-null}",
    "security_patch": "${DEVICE_SECURITY_PATCH}",
    "build": "${DEVICE_BUILD_NUMBER}",
    "cpu_abi": "${DEVICE_CPU_ABI}",
    "screen": "${DEVICE_SCREEN_RESOLUTION}",
    "density": "${DEVICE_SCREEN_DENSITY}"
  },
  "battery": {
    "level": "${DEVICE_BATTERY_LEVEL}",
    "health": "${DEVICE_BATTERY_HEALTH}",
    "temperature": "${DEVICE_BATTERY_TEMP}"
  },
  "storage": {
    "total": "${DEVICE_STORAGE_TOTAL}",
    "used": "${DEVICE_STORAGE_USED}",
    "free": "${DEVICE_STORAGE_FREE}"
  },
  "memory": {
    "total": "${DEVICE_RAM_TOTAL}",
    "available": "${DEVICE_RAM_AVAILABLE}"
  },
  "analysis": {
    "health_score": ${ANALYZE_SCORE:-0},
    "bloatware_count": ${ANALYZE_BLOAT_COUNT:-0},
    "disabled_packages": ${ANALYZE_DISABLED_COUNT:-0},
    "running_services": ${ANALYZE_RUNNING_SERVICES:-0},
    "ram_usage_pct": ${ANALYZE_RAM_USAGE_PCT:-0},
    "storage_usage_pct": ${ANALYZE_STORAGE_USAGE_PCT:-0}
  },
  "debloat": {
    "removed": ${DEBLOAT_REMOVED:-0},
    "failed": ${DEBLOAT_FAILED:-0}
  },
  "optimize": {
    "applied": ${OPTIMIZE_APPLIED:-0},
    "skipped": ${OPTIMIZE_SKIPPED:-0}
  }
}
JSONEOF

    log_info "JSON report: ${output}"
    echo "$output"
}

# ─── TXT report ──────────────────────────────────────────────

_report_txt() {
    local output="${REPORT_DIR}/${REPORT_PREFIX}.txt"
    log_info "Generating TXT report..."

    cat > "$output" << TXTEOF
════════════════════════════════════════════════
 Samsung Galaxy Toolkit – Report
 Generated: $(date '+%Y-%m-%d %H:%M:%S')
 Version: $(cat "${PROJECT_ROOT}/VERSION" 2>/dev/null || echo "unknown")
════════════════════════════════════════════════

DEVICE
  Model........${DEVICE_MODEL}
  Brand........${DEVICE_BRAND}
  Name.........${DEVICE_MARKET_NAME:-N/A}
  Serial.......${DEVICE_SERIAL:-N/A}

SOFTWARE
  Android......${DEVICE_ANDROID} (SDK ${DEVICE_SDK})
  One UI.......${DEVICE_ONEUI:-N/A}
  Security.....${DEVICE_SECURITY_PATCH:-N/A}
  Build........${DEVICE_BUILD_NUMBER:-N/A}

BATTERY
  Level........${DEVICE_BATTERY_LEVEL:-N/A}%
  Health.......${DEVICE_BATTERY_HEALTH}
  Temp.........${DEVICE_BATTERY_TEMP}

STORAGE
  Total........${DEVICE_STORAGE_TOTAL}
  Used.........${DEVICE_STORAGE_USED}
  Free.........${DEVICE_STORAGE_FREE}

MEMORY
  Total........${DEVICE_RAM_TOTAL}
  Available....${DEVICE_RAM_AVAILABLE}

ANALYSIS
  Score........${ANALYZE_SCORE:-0}/100
  Bloatware....${ANALYZE_BLOAT_COUNT:-0} packages
  Services.....${ANALYZE_RUNNING_SERVICES:-0} running
  RAM Usage....${ANALYZE_RAM_USAGE_PCT:-0}%
  Storage......${ANALYZE_STORAGE_USAGE_PCT:-0}%

ACTIONS
  Debloat......${DEBLOAT_REMOVED:-0} removed, ${DEBLOAT_FAILED:-0} failed
  Optimize.....${OPTIMIZE_APPLIED:-0} applied, ${OPTIMIZE_SKIPPED:-0} skipped

════════════════════════════════════════════════
TXTEOF

    log_info "TXT report: ${output}"
    echo "$output"
}

# ─── HTML report ─────────────────────────────────────────────

_report_html() {
    local output="${REPORT_DIR}/${REPORT_PREFIX}.html"
    log_info "Generating HTML report..."

    local score_color="#22c55e"
    if [[ ${ANALYZE_SCORE:-0} -lt 50 ]]; then
        score_color="#ef4444"
    elif [[ ${ANALYZE_SCORE:-0} -lt 75 ]]; then
        score_color="#f59e0b"
    fi

    cat > "$output" << HTMLEOF
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Galaxy Toolkit Report – ${DEVICE_MODEL}</title>
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body { font-family: -apple-system, 'Segoe UI', Roboto, sans-serif; background: #0f172a; color: #e2e8f0; padding: 2rem; }
  .container { max-width: 800px; margin: 0 auto; }
  h1 { color: #38bdf8; margin-bottom: 0.25rem; }
  .subtitle { color: #94a3b8; margin-bottom: 2rem; }
  .card { background: #1e293b; border-radius: 12px; padding: 1.5rem; margin-bottom: 1.5rem; }
  .card h2 { color: #38bdf8; font-size: 1rem; text-transform: uppercase; letter-spacing: 0.05em; margin-bottom: 1rem; border-bottom: 1px solid #334155; padding-bottom: 0.5rem; }
  .grid { display: grid; grid-template-columns: 1fr 1fr; gap: 0.5rem; }
  .field { display: flex; justify-content: space-between; padding: 0.35rem 0; }
  .label { color: #94a3b8; }
  .value { color: #f1f5f9; font-weight: 500; }
  .score { font-size: 3rem; font-weight: 700; text-align: center; padding: 1rem; }
  .footer { text-align: center; color: #64748b; margin-top: 2rem; font-size: 0.85rem; }
</style>
</head>
<body>
<div class="container">
  <h1>Samsung Galaxy Toolkit</h1>
  <p class="subtitle">${DEVICE_DISPLAY_NAME} – $(date '+%Y-%m-%d %H:%M')</p>

  <div class="card">
    <h2>Health Score</h2>
    <div class="score" style="color: ${score_color}">${ANALYZE_SCORE:-0}/100</div>
  </div>

  <div class="card">
    <h2>Device</h2>
    <div class="grid">
      <div class="field"><span class="label">Model</span><span class="value">${DEVICE_MODEL}</span></div>
      <div class="field"><span class="label">Brand</span><span class="value">${DEVICE_BRAND}</span></div>
      <div class="field"><span class="label">Android</span><span class="value">${DEVICE_ANDROID} (SDK ${DEVICE_SDK})</span></div>
      <div class="field"><span class="label">One UI</span><span class="value">${DEVICE_ONEUI:-N/A}</span></div>
      <div class="field"><span class="label">Security</span><span class="value">${DEVICE_SECURITY_PATCH:-N/A}</span></div>
      <div class="field"><span class="label">CPU</span><span class="value">${DEVICE_CPU_ABI:-N/A}</span></div>
      <div class="field"><span class="label">Screen</span><span class="value">${DEVICE_SCREEN_RESOLUTION} (${DEVICE_SCREEN_DENSITY}dpi)</span></div>
    </div>
  </div>

  <div class="card">
    <h2>Battery</h2>
    <div class="grid">
      <div class="field"><span class="label">Level</span><span class="value">${DEVICE_BATTERY_LEVEL:-N/A}%</span></div>
      <div class="field"><span class="label">Health</span><span class="value">${DEVICE_BATTERY_HEALTH}</span></div>
      <div class="field"><span class="label">Temperature</span><span class="value">${DEVICE_BATTERY_TEMP}</span></div>
    </div>
  </div>

  <div class="card">
    <h2>Storage & Memory</h2>
    <div class="grid">
      <div class="field"><span class="label">Storage</span><span class="value">${DEVICE_STORAGE_USED} / ${DEVICE_STORAGE_TOTAL}</span></div>
      <div class="field"><span class="label">Free</span><span class="value">${DEVICE_STORAGE_FREE}</span></div>
      <div class="field"><span class="label">RAM</span><span class="value">${DEVICE_RAM_TOTAL}</span></div>
      <div class="field"><span class="label">RAM Free</span><span class="value">${DEVICE_RAM_AVAILABLE}</span></div>
    </div>
  </div>

  <div class="card">
    <h2>Analysis</h2>
    <div class="grid">
      <div class="field"><span class="label">Bloatware</span><span class="value">${ANALYZE_BLOAT_COUNT:-0} packages</span></div>
      <div class="field"><span class="label">Services</span><span class="value">${ANALYZE_RUNNING_SERVICES:-0} running</span></div>
      <div class="field"><span class="label">RAM Usage</span><span class="value">${ANALYZE_RAM_USAGE_PCT:-0}%</span></div>
      <div class="field"><span class="label">Storage Usage</span><span class="value">${ANALYZE_STORAGE_USAGE_PCT:-0}%</span></div>
    </div>
  </div>

  <div class="card">
    <h2>Actions Taken</h2>
    <div class="grid">
      <div class="field"><span class="label">Debloat</span><span class="value">${DEBLOAT_REMOVED:-0} removed</span></div>
      <div class="field"><span class="label">Optimize</span><span class="value">${OPTIMIZE_APPLIED:-0} applied</span></div>
    </div>
  </div>

  <p class="footer">Galaxy Toolkit v$(cat "${PROJECT_ROOT}/VERSION" 2>/dev/null) · github.com/eduferrari/Galaxy-Toolkit</p>
</div>
</body>
</html>
HTMLEOF

    log_info "HTML report: ${output}"
    echo "$output"
}

# ─── Public API ───────────────────────────────────────────────

# Generate all report formats.
report_generate() {
    echo
    log_info "Generating reports..."
    echo -e "  ${CLR_BOLD}Generating Reports${CLR_RESET}\n"

    _report_init

    local json_path txt_path html_path

    json_path="$(_report_json)"
    txt_path="$(_report_txt)"
    html_path="$(_report_html)"

    echo
    echo -e "  ${CLR_BOLD}Reports saved:${CLR_RESET}\n"
    print_ok "JSON: ${json_path}"
    print_ok "TXT:  ${txt_path}"
    print_ok "HTML: ${html_path}"

    echo
    echo -e "  ${CLR_GRAY}Open the HTML report in a browser for the best view.${CLR_RESET}"

    log_info "Reports generated: ${REPORT_PREFIX}"
    return 0
}
