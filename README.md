# Samsung Galaxy Toolkit

A modular Bash tool for managing Samsung Galaxy devices via ADB.  
Debloat, optimize, backup, and generate reports — safely.

## Requirements

- Bash 4+
- [ADB (Android Debug Bridge)](https://developer.android.com/tools/releases/platform-tools)
- A Samsung Galaxy device with USB Debugging enabled

## Quick Start

```bash
git clone https://github.com/eduferrari/Galaxy-Toolkit.git
cd galaxy-toolkit
chmod +x galaxy-toolkit.sh
./galaxy-toolkit.sh
```

## Install globally (optional)

```bash
chmod +x install.sh
./install.sh
```

Then run from anywhere:

```bash
galaxy-toolkit
```

## Project Structure

```
galaxy-toolkit/
├── galaxy-toolkit.sh    # Entry point
├── config/              # Package lists and settings
├── modules/             # Modular source files
├── backups/             # Device backups
├── logs/                # Daily log files
├── reports/             # Generated reports
└── tmp/                 # Temporary files
```

## Roadmap

- [x] Project structure, menu, logs, ADB detection
- [ ] Full device detection
- [ ] Backup system
- [ ] Performance analysis
- [ ] Safe debloat
- [ ] Optimizations
- [ ] HTML/TXT/JSON reports
- [ ] Tests and documentation

## License

MIT
