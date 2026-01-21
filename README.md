# sysmon-macos

Lightweight macOS menu bar system monitor. Pure C with minimal Objective-C for UI.

## Preview

![sysmon-macos menu bar](assets/preview.png)

```
CPU 12% | RAM 36.0G | SSD 456G | ↓58 KB/s ↑20 KB/s
```

## Features

- CPU usage
- RAM usage
- SSD usage
- Network ingress/egress (MB/s)

## Build

```bash
make
```

## Run

```bash
./sysmon-macos
```

The stats appear in your menu bar. Right-click to quit.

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

Binary size: ~54KB
