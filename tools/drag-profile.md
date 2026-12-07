# Drag profiling

Build with `./build.sh`, then run `tools/profile-drag.sh`. An optional argument names
another release `.app` for comparison. The tool creates a fresh store and JSON
report under `/tmp`, launches the test window in the foreground, keeps the display awake, and rejects runs with no display
callbacks. It never uses the personal board store.

The fixture has an 80-card varied-height lane with labels, priorities and due
chips in a 1500×900 pt window. By default it records idle, three six-second rounds
of sweep/down/up dragging, and settled idle. It preserves the live insertion gap
and card animations. Reported intervals are **main-run-loop display-link
callbacks, not actual presented frames**. CPU percentages use one core as 100%.

Optional environment variables (test builds only):

| Variable | Default | Purpose |
| --- | --- | --- |
| `APP_DRAG_PROFILE_PHASES` | `sweep,down,up` | Select one or more phases. |
| `APP_DRAG_PROFILE_ROUNDS` | `3` | One to three rounds. |
| `APP_DRAG_PROFILE_SECONDS` | `6` | Six to thirty seconds per phase, including idle. |
| `APP_DRAG_PROFILE_CARD_STYLE` | `solid` | Use `solid` or `glass`. |
| `APP_DRAG_PROFILE_NATIVE_SCROLL` | `1` | Set `0` to exercise the SwiftUI scroll-position fallback. |
| `APP_DRAG_PROFILE_RASTER_CARDS` | `1` | Set `0` to disable card compositing. Glass surfaces and editing always retain native rendering. |
| `APP_DRAG_PROFILE_COMPOSITE_GLASS` | `1` | Set `0` to disable compositing of text/chips inside glass cards independently. |

For example, a sustained downward edge drag:

```sh
APP_DRAG_PROFILE_PHASES=down APP_DRAG_PROFILE_ROUNDS=1 \
APP_DRAG_PROFILE_SECONDS=12 tools/profile-drag.sh
```

Alternate frozen baseline and candidate executables on fresh stores. Match
window focus/visibility, workload, release optimization and display refresh rate.
Inspect `inactive_callbacks`, `occluded_callbacks`, and `native_scroll_calls`;
do not compare hidden or differently focused runs as equivalent. Avoid concurrent
builds or sampling during timing runs. Keep raw intervals and report repeat-run
ranges, including slow runs. An elapsed-time workload can realize more cards when
scrolling becomes faster, so it is not a fixed-distance benchmark.

The method timers report synchronous work only. In particular, target publication
does not include the deferred SwiftUI graph/layout/rendering work it triggers.
Use a separate CPU sample and presentation/GPU trace for attribution; lower callback
intervals alone do not establish GPU utilization or guaranteed 60/120 Hz delivery.
