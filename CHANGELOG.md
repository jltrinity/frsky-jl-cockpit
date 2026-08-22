# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

### Added

- Added configurable left and right telemetry columns with generic `LT1`/`LT2`, `LB1`/`LB2`, `RT1`/`RT2`, and `RB1`/`RB2` sources.
- Added configurable titles for side panels and telemetry blocks.
- Added three configurable center gauges with source, title, minimum range, and maximum range settings.
- Added three configurable lower center value blocks with source and title settings.
- Added configurable center panel title with `center-title` fallback.
- Added default title fallbacks for switches, side telemetry blocks, center gauges, and center value blocks.
- Added `.gitignore` entries for `.agents/` and `.codex/`.

### Changed

- Renamed side telemetry configuration from `left-*`/`right-*` to positional `LT`, `LB`, `RT`, and `RB` naming.
- Replaced fixed RSSI/VFR side panels with generic telemetry panels.
- Replaced fixed lower center gauges with simple configurable value blocks.
- Made the center gauges generic instead of Neuron-specific.
- Increased the lower center value text size.
- Removed the midpoint scale label from center gauges to avoid overlapping the current value.
- Updated documentation for the current generic cockpit layout and widget settings.

### Removed

- Removed fixed `dB` and `%` units from side telemetry blocks.
- Removed fixed BEC and transmitter panels.
- Removed fixed ESC voltage/current/RPM/temperature/consumption sources from the center panel.
- Removed automatic ESC power calculation from the widget.

## 2026-08-22

### Added

- Initial FrSky X20 / ETHOS cockpit widget documentation.
- Documented testing on FrSky X20 running ETHOS 1.6.6.
