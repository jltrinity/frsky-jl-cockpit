# FrSky X20 / ETHOS - Tandem + Neuron Hybrid Cockpit

FrSky transmitter cockpit widget for visualizing telemetry data.

Tested on a FrSky X20 running ETHOS 1.6.6.

## Installation and Setup

1. Copy `scripts/jl-cockpit` to the transmitter storage.
2. Restart the X20.
3. Add `Neuron Relojes` to a full-screen widget page.
4. Configure the telemetry sources: RSSI and VFR for 2.4 GHz and 900 MHz; voltage, current, RPM, temperature, consumption, BEC voltage, and BEC current from the Neuron.
5. Power is always calculated as ESC voltage x ESC current.
6. Configure the transmitter sources: voltage, RTC voltage, clock/time, and RAM.
7. Configure `Switch 1` through `Switch 4` with the switches or sources you want to display in the lower panel.
8. If your ETHOS version supports it, configure `Switch text 1` through `Switch text 4` to display custom names.

## Notes

- The script folder is named `jl-cockpit` to avoid detection issues with long names.
- Only the ESC Neuron block uses analog gauges. Link, BEC, transmitter, and switch panels use the same style as `/scripts/neuron`.
- Switches interpret normalized values: `100` = up, `0` = center, `-100` = down.
- The clock/time field is converted to `HH:MM:SS` from seconds; if ETHOS provides Unix milliseconds, it is reduced automatically.
- To avoid `Max instructions count reached`, `wakeup()` spreads sensor reads across small batches.
- Link blocks store the minimum RSSI for 2.4 GHz and 900 MHz, ignoring `0` values.
- ESC gauge ranges are approximate. RPM uses `0-20000` and consumption uses `0-8000 mAh`. If your setup uses different limits, adjust them in `drawEscPanel()`.
- Sensor names can vary depending on the receiver, ESC, and ETHOS version. Discover all sensors first, then select each source from the widget settings.
