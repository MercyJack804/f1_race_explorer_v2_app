# F1 Race Explorer

Browse historical Formula 1 seasons, open a race to see its podium and finishing
order, and compare two drivers by starting grid, classified finish, places
gained, and points. The standings tab shows driver and team championship tables
for the selected historical season. Calendar search filters by race, location,
or circuit without a new API call.

This is an independent portfolio project. Historical results come from
[Jolpica F1](https://github.com/jolpica/jolpica-f1).
The built-in offline sample uses fictional drivers and teams.

## Run on a Mac

Use the Flutter SDK already configured in VS Code, plus an iOS runtime in Xcode.
This source bundle leaves platform files to your installed Flutter SDK. Create a
new project so you can keep your existing Hello Flutter project as a reference.

Unzip the archive, open Terminal in its `f1_race_explorer_portfolio` folder, and run:

```sh
flutter create --platforms=ios --project-name f1_race_explorer ../f1_race_explorer_v2_app
cp lib/*.dart ../f1_race_explorer_v2_app/lib/
cp test/race_explorer_test.dart ../f1_race_explorer_v2_app/test/widget_test.dart
cp README.md ../f1_race_explorer_v2_app/
cd ../f1_race_explorer_v2_app
flutter pub add material_ui http provider get
dart format lib test
flutter analyze
flutter test
```

Open the generated `f1_race_explorer_v2_app` folder in VS Code. Select the booted
iPhone in the device picker and choose **Run → Start Debugging**. Alternatively,
run `flutter devices` and pass the simulator's ID to `flutter run -d DEVICE_ID`.

## Two-minute demo

1. Keep the default 2025 season, open the Monaco Grand Prix, and show the podium.
2. Choose **Compare** and select two drivers. Explain the grid-to-finish
   calculation and point out the direction of each bar. The table shows the exact
   value. The chart axis represents up to 20 positions on either side.
3. Go back, open **Standings**, and toggle **Drivers / Teams**. Change seasons
   from the calendar and show the updated rankings.
4. Use **Try demo** on the calendar for an offline rehearsal. It includes one
   sample race, driver comparisons, and both sample standings tables.

## Code map

| File | Responsibility |
| --- | --- |
| `lib/main.dart` | Material UI, GetX named routes, calendar, results and comparison |
| `lib/race_data.dart` | Typed models, HTTP and JSON parsing, in-memory cache and sample data |
| `lib/standings_screen.dart` | Driver and team rankings with loading, empty, and retry states |
| `lib/theme.dart` | Palette, calendar header, position-change visualization, feedback components |
| `lib/race_state.dart` | Provider calendar state, season loading and stale-response guard |
| `test/widget_test.dart` | Calendar-cache, racing response and classification tests in the generated app |

The calendar flow is **screen → ChangeNotifier → repository → HTTP API**.
Provider rebuilds the calendar when the notifier publishes the result. GetX
handles navigation. The race page has a local results future and comparison
selections. The repository caches calendar responses by season and race results by
season/round for the current session. Standings are cached by season and category.

## Interview talking points

- **Why give Provider and GetX different jobs?** The calendar has one state
  owner. GetX is used only to navigate to a race with typed route arguments.
- **What if someone switches seasons while the first request is in flight?**
  Each load has a request number. Only the current request can publish state.
- **How is position gain computed?** A driver starting third and finishing first
  gains two places. The app shows a dash for a grid value of zero or a result
  without a numeric classification.
- **How did you test it?** The included tests simulate responses to check
  caching, out-of-order loading, standings parsing, and position gain edge cases. Run them before
  demoing and describe the checks you personally completed.

## Prepare the GitHub repository

Publish the generated project directory after `flutter analyze`, `flutter test`
and the simulator demo succeed. Add a screenshot of the calendar and comparison
view, and commit the generated app's `pubspec.lock`. The public API needs no
credentials for this app. The historical season picker covers 2023–2025.
