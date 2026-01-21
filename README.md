# sysmon-macos

Lightweight macOS menu bar system monitor. Pure C with minimal Objective-C for UI.

## Preview

![sysmon-macos menu bar](assets/preview.png)

## Features

- **CPU** - Usage percentage with color bar
- **RAM** - Used memory in GB with color bar
- **SSD** - Used storage in GB with color bar
- **Network** - Ingress/egress rates (KB/s or MB/s)

### Color Coding

| Color  | Usage    |
|--------|----------|
| Green  | < 50%    |
| Orange | 50 - 80% |
| Red    | > 80%    |

## Build

```bash
make
```

## Run

```bash
./sysmon-macos
```

Right-click to quit.

## Install

```bash
# Copy launch agent for auto-start (edit path in plist if needed)
cp com.sysmon-macos.app.plist ~/Library/LaunchAgents/

# Enable auto-start
launchctl load ~/Library/LaunchAgents/com.sysmon-macos.app.plist
```

> **Note:** Edit the path in the plist file to match your binary location.

## Dependencies

None. Uses only macOS system frameworks (Cocoa, IOKit).

## Structure

```
sysmon-macos/
├── stats.h    # Header for monitoring functions
├── stats.c    # Pure C - CPU, RAM, disk, network stats
├── main.m     # Minimal Objective-C - menu bar UI
└── Makefile
```

Binary size: ~55KB
