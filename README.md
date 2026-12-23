# Milestones

<p align="center">
  <img src="docs/icon.png" width="128" alt="Milestones app icon">
</p>

A native macOS menu bar app that keeps a live count of the time since a date that matters.

Built for tracking time since quitting smoking, and useful for any start date.

## Download

- [Download the latest release](https://github.com/nlivingstone/milestones/releases/latest/download/Milestones.dmg)
- [View all releases](https://github.com/nlivingstone/milestones/releases)

## Screenshots

<p align="center">
  <img src="docs/screenshots/panel.png" width="332" alt="Menu bar panel showing elapsed time for Smoke-free and HRT">
</p>

<p align="center">
  <img src="docs/screenshots/settings.png" width="720" alt="Settings window listing tracked milestones">
</p>

<p align="center">
  <img src="docs/screenshots/settings-milestone.png" width="720" alt="Milestone editor with name, date, time, and icon">
</p>

<p align="center">
  <img src="docs/screenshots/settings-general.png" width="720" alt="General settings for launch at login, menu bar display, and notifications">
</p>

<p align="center">
  <img src="docs/screenshots/widget-small.png" width="170" alt="Small Milestone widget">
  <img src="docs/screenshots/widget-medium.png" width="360" alt="Medium Milestone widget">
</p>

<p align="center">
  <img src="docs/screenshots/widget-all-large.png" width="360" alt="Large All Milestones widget">
  <img src="docs/screenshots/widget-detail.png" width="360" alt="Large Milestone Detail widget">
</p>

## Features

- Menu bar can show the app icon until hover, or keep a chosen milestone visible
- Track multiple milestones, each with its own name, start date, and icon
- Native panel with days, calendar breakdown, and upcoming milestones
- System Settings-style preferences for milestones and application options such as launch at login
- Imports a start date from an existing TimeSince config on first launch
- Calendar milestones such as 100 days, 6 months, and 1 year
- Cigarette icon for smoke-free milestones
- Desktop widgets for the selected milestone, all milestones, and a detailed view
- Notifications when a tracked milestone is reached

## Widgets

Launch the app once, then right-click the desktop or open the widget gallery and add:

- **Milestone** — small or medium view of the milestone selected in the menu bar
- **All Milestones** — medium or large list of every tracked date
- **Milestone Detail** — large view with the day count, breakdown, and next milestone

Widgets refresh when you change a milestone in the app, and again on their own timeline.

## Build

Requires the Swift toolchain from Xcode Command Line Tools.

```bash
make build
open dist/Milestones.app
```

To package a disk image:

```bash
make dmg
open dist/Milestones.dmg
```

## Test

```bash
make test
```

## CI

GitHub Actions builds the app on `macos-26` for every push and pull request. The workflow runs the tests, builds `Milestones.app`, and uploads `Milestones.dmg`.

## Release

From a clean `main` branch:

```bash
make release
```

That bumps the build number, tags the current version, and pushes the tag. GitHub Actions then builds the DMG and publishes `Milestones.dmg` plus `Milestones-<version>.dmg` on the Releases page.

To release a specific version:

```bash
make release VERSION=1.0.1
```
