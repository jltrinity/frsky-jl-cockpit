# FrSky X20 / ETHOS - Hybrid JL Cockpit

FrSky transmitter cockpit widget for visualizing telemetry data.

Tested on a FrSky X20 running ETHOS 1.6.6.

## Preview

Default values:

![Default widget preview](images/preview-1.jpg)

Example setup:

![Example widget preview](images/preview-2.jpg)

## Layout

- Left and right side columns: two stacked panels per side, with two generic telemetry blocks per panel.
- Center panel: three configurable analog gauges on the top row and three configurable value blocks on the bottom row.
- Bottom strip: four switch indicators.

## Installation and Setup

1. Copy `scripts/jl-cockpit` to the transmitter storage.
2. Restart the X20.
3. Add the cockpit widget to a full-screen widget page.

## Widget Settings

Configure the generic side telemetry sources:

- `LT1 Source` and `LT2 Source` for the left-top panel
- `LB1 Source` and `LB2 Source` for the left-bottom panel
- `RT1 Source` and `RT2 Source` for the right-top panel
- `RB1 Source` and `RB2 Source` for the right-bottom panel

Each side panel has an optional panel title, and each telemetry block has an optional block title. If a block title is empty, the widget uses the selected telemetry source name.

Side panel title fields use the same position names: `Panel title LT`, `Panel title LB`, `Panel title RT`, and `Panel title RB`.

Configure the center panel:

- `Center title`
- `Gauge 1 source`, `Gauge 1 title`, `Gauge 1 min`, `Gauge 1 max`
- `Gauge 2 source`, `Gauge 2 title`, `Gauge 2 min`, `Gauge 2 max`
- `Gauge 3 source`, `Gauge 3 title`, `Gauge 3 min`, `Gauge 3 max`
- `Center value 1 source`, `Center value 1 title`
- `Center value 2 source`, `Center value 2 title`
- `Center value 3 source`, `Center value 3 title`

If `Center title` is empty, the center panel falls back to `center-title`. If a center gauge or center value title is empty, the widget uses the selected telemetry source name. If no source name is available, it falls back to `Gauge 1`, `Gauge 2`, `Gauge 3`, or `Center value 1` through `Center value 3`.

Configure the lower switch strip:

- `Switch 1` through `Switch 4`
- `Switch text 1` through `Switch text 4`, if your ETHOS version supports text fields

## Notes

- The script folder is named `jl-cockpit` to avoid detection issues with long names.
- Switches interpret normalized values: `100` = up, `0` = center, `-100` = down.
- To avoid `Max instructions count reached`, `wakeup()` spreads sensor reads across small batches.
- Side telemetry blocks are generic and do not add fixed units such as `dB` or `%`.
- Center gauge ranges are configured from the widget settings. Empty range fields default to `0-100`.
- Sensor names can vary depending on the receiver, ESC, and ETHOS version. Discover all sensors first, then select each source from the widget settings.
