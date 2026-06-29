# Privra — AI Privacy Operating System for macOS

> **Your privacy, understood. Your data, protected.**

Privra is a macOS-native AI-powered privacy operating system that gives you full visibility and control over what every app on your Mac is doing — camera, microphone, location, network, files, and more.

---

## Overview

| Property | Value |
|----------|-------|
| Platform | macOS 14+ (Sonoma) |
| Language | Swift 6 |
| Framework | SwiftUI |
| Architecture | NavigationSplitView + MVVM |
| Min Deployment | macOS 14.0 |

---

## Project Structure

```
Privra/
├── README.md
├── project.yml                  # XcodeGen configuration
├── Package.swift                # Swift Package for swift build validation
├── Privra/
│   ├── PrivraApp.swift
│   ├── ContentView.swift
│   ├── Navigation/
│   │   ├── NavigationRoute.swift
│   │   └── SidebarView.swift
│   ├── Design/
│   │   └── DesignSystem.swift
│   ├── Views/
│   │   ├── Dashboard/DashboardView.swift
│   │   ├── Apps/AppsView.swift
│   │   ├── Permissions/PermissionsView.swift
│   │   ├── Timeline/TimelineView.swift
│   │   ├── Network/NetworkView.swift
│   │   ├── Files/FilesView.swift
│   │   └── Settings/SettingsView.swift
│   └── Assets.xcassets/
```

---

## Design System

### Color Palette

| Token | Hex | Usage |
|-------|-----|-------|
| `privraBackground` | `#0D1117` | App background (deep navy) |
| `privraSurface` | `#161B22` | Cards, sidebar bg |
| `privraAccent` | `#00D4AA` | Primary action, teal |
| `privraHighRisk` | `#FF3B30` | High-risk alerts (crimson) |
| `privraMediumRisk` | `#FF9500` | Medium-risk warnings (amber) |
| `privraLowRisk` | `#30D158` | Low-risk / safe (green) |

---

## Task Progress

- [x] **Task 1** — Xcode project scaffold & design system
- [ ] Task 2 — Privacy monitoring engine
- [ ] Task 3 — Dashboard with real-time risk scoring
- [ ] Task 4 — App detail & permission management
- [ ] Task 5 — Network traffic monitoring

---

## Getting Started

```bash
cd Privra
xcodegen generate
open Privra.xcodeproj
```
