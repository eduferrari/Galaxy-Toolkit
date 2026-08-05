# 🌌 Galaxy Toolkit

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Bash](https://img.shields.io/badge/Shell-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Platform-Samsung%20Galaxy-blueviolet.svg)]()

A modular Bash toolkit for managing Samsung Galaxy devices via ADB. Debloat, optimize, backup, restore, and generate detailed device reports — all from your terminal.

---

## ✨ Features

| Feature | Description |
|---------|-------------|
| **Device Detection** | Reads 20+ properties: model, Android/One UI version, battery health, storage, RAM, screen, CPU |
| **Analysis** | Health score (0–100), bloatware scan, memory/storage pressure, running services count |
| **Debloat** | Safe removal via `pm uninstall -k --user 0` — reversible, keeps app data. Full or interactive mode |
| **Optimize** | Reduce animations, limit background processes, disable AOD, trim cache, disable telemetry |
| **Backup** | Timestamped snapshots: packages, settings (system/secure/global), battery stats, device info |
| **Restore** | Re-installs previously removed packages from backup via `cmd package install-existing` |
| **Reports** | Generates HTML (dark theme), JSON, and TXT reports with device state and action summaries |

## 📋 Requirements

- **ADB** installed and in `$PATH` (or set `ADB_PATH` in `config/settings.conf`)
- **USB Debugging** enabled on the Samsung Galaxy device
- Bash 4.0+
- Linux / macOS / WSL

## 🚀 Quick Start

```bash
# Clone the repository
git clone https://github.com/eduferrari/Galaxy-Toolkit.git
cd Galaxy-Toolkit

# Make executable
chmod +x galaxy-toolkit.sh

# Connect your Samsung device via USB and run
./galaxy-toolkit.sh
```

Or use the installer:

```bash
chmod +x install.sh
./install.sh
galaxy-toolkit   # run from anywhere
```

## 📁 Project Structure

```
galaxy-toolkit/
├── galaxy-toolkit.sh          # Entry point
├── install.sh / uninstall.sh  # System-wide install/remove
├── VERSION                    # Semantic version (1.0.0)
├── config/
│   ├── colors.conf            # Terminal color definitions
│   ├── settings.conf          # ADB path, directories, defaults
│   ├── packages-common.conf   # Bloatware list (all Samsung devices)
│   └── packages-sm-x205.conf  # Model-specific bloatware (Tab A9)
├── modules/
│   ├── logger.sh              # Daily log files
│   ├── utils.sh               # Print helpers (print_ok, print_kv, etc.)
│   ├── adb.sh                 # ADB wrapper (detection, getprop, shell)
│   ├── device.sh              # Device detection (20+ properties)
│   ├── analyze.sh             # Performance analysis & health score
│   ├── backup.sh              # Backup system
│   ├── debloat.sh             # Safe package removal
│   ├── optimize.sh            # System optimizations
│   ├── restore.sh             # Package restoration
│   ├── report.sh              # HTML/TXT/JSON reports
│   └── menu.sh                # Interactive TUI menu
├── backups/                   # Timestamped backup snapshots
├── logs/                      # Daily log files
├── reports/                   # Generated reports
└── tmp/                       # Temporary files
```

## 🎮 Usage

The toolkit provides an interactive menu:

```
  ╔══════════════════════════════════════╗
  ║       Samsung Galaxy Toolkit        ║
  ╚══════════════════════════════════════╝

  [1] Device Information
  [2] Analyze Device
  [3] Backup
  [4] Debloat
  [5] Optimize
  [6] Restore
  [7] Generate Report
  [0] Exit
```

### Debloat (Safe)

All removals use `pm uninstall -k --user 0`, which:
- Removes the app **only for the current user** (not system-wide)
- **Keeps app data** on disk
- Is **fully reversible** via the Restore option or factory reset

A backup is **automatically created** before every debloat operation.

### Adding Custom Package Lists

Create a file in `config/` following the naming pattern:

```
config/packages-<model>.conf
```

Where `<model>` is the lowercase output of `adb shell getprop ro.product.model` (e.g., `sm-x205`, `sm-s928b`).

Format — one package per line, comments with `#`:

```conf
# Samsung Camera extras
com.samsung.android.cameralite
com.samsung.android.cameramcfservice
```

## 📊 Reports

Reports are saved to `reports/` in three formats:

- **HTML** — dark-themed dashboard with health score, device info grid, and action summary
- **JSON** — structured data for automation or integration
- **TXT** — plain-text aligned format for quick reference

## 🔒 Safety

- No root required — all operations use standard ADB user commands
- Automatic backup before debloat and optimization
- All changes are reversible
- Samsung brand validation with warnings for non-Samsung devices
- Strict Bash mode (`set -euo pipefail`)

## 📄 License

[MIT](LICENSE) — use it, modify it, share it.
