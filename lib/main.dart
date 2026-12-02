import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'race_data.dart';
import 'race_state.dart';
import 'standings_screen.dart';
import 'theme.dart';

void main() {
  Get.put<RaceRepository>(RaceRepository(http.Client()));
  runApp(
    ChangeNotifierProvider(
      create: (_) => RaceState(Get.find<RaceRepository>())..load(2025),
      child: const RaceExplorer(),
    ),
  );
}

class RaceExplorer extends StatelessWidget {
  const RaceExplorer({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'F1 Race Explorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          primary: accent,
          surface: surface,
        ),
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarThemeData(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: const InputDecorationThemeData(
          border: OutlineInputBorder(),
        ),
      ),
      home: const ExplorerHome(),
      routes: {
        '/race': (context) {
          final args = ModalRoute.of(context)!.settings.arguments as RaceRoute;
          return RaceScreen(race: args.race, demo: args.demo);
        },
      },
    );
  }
}

class RaceRoute {
  const RaceRoute(this.race, this.demo);
  final Race race;
  final bool demo;
}

class ExplorerHome extends StatefulWidget {
  const ExplorerHome({super.key});

  @override
  State<ExplorerHome> createState() => _ExplorerHomeState();
}

class _ExplorerHomeState extends State<ExplorerHome> {
  int _tab = 0;
  bool _openedStandings = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RaceState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('F1 Race Explorer',
          style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          TextButton.icon(
            onPressed: () {
              if (state.demo) {
                state.load(state.season);
              } else {
                state.showDemo();
              }
            },
            icon: Icon(state.demo ? Icons.cloud_outlined : Icons.play_circle_outline),
            label: Text(state.demo ? 'Use API' : 'Try demo'),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _tab,
          children: [
            const CalendarScreen(),
            if (_openedStandings)
              StandingsScreen(
                key: ValueKey((state.season, state.demo)),
                year: state.season,
                demo: state.demo,
                repository: state.repository,
              )
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() {
          _tab = value;
          if (value == 1) _openedStandings = true;
        }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined),
            label: 'Calendar'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined),
            label: 'Standings'),
        ],
      ),
    );
  }
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RaceState>();
    final activeQuery = state.demo ? '' : _query;
    final visibleRaces = state.races.where((race) {
      return '${race.name} ${race.location} ${race.circuit}'
          .toLowerCase().contains(activeQuery);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        SeasonHero(
          year: state.season,
          demo: state.demo,
          raceCount: state.races.length,
        ),
        const SizedBox(height: 20),
        if (!state.demo)
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: state.season,
                  decoration: const InputDecoration(labelText: 'Season'),
                  items: [
                    for (final year in [2025, 2024, 2023])
                      DropdownMenuItem(value: year, child: Text('$year')),
                  ],
                  onChanged: (year) {
                    if (year != null) state.load(year);
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Refresh calendar',
                onPressed: state.loading ? null : () =>
                    state.load(state.season, refresh: true),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        if (!state.demo) const SizedBox(height: 14),
        if (!state.demo) TextField(
          controller: _search,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Find a race or circuit',
          ),
          onChanged: (value) => setState(() {
            _query = value.trim().toLowerCase();
          }),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: Text('Race calendar',
              style: Theme.of(context).textTheme.titleLarge)),
            if (state.races.isNotEmpty)
              Text('${visibleRaces.length} races',
                style: const TextStyle(color: muted)),
          ],
        ),
        const SizedBox(height: 12),
        if (state.loading)
          const LoadingPanel()
        else if (state.error case final message?)
          MessagePanel(
            message: message,
            onRetry: () => state.load(state.season, refresh: true),
          )
        else if (visibleRaces.isEmpty)
          MessagePanel(message: state.races.isEmpty
              ? 'No races found for this season.'
              : 'No races match your search.')
        else
          for (final race in visibleRaces)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              color: surface,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6,
                ),
                leading: CircleAvatar(
                  backgroundColor: background,
                  foregroundColor: accent,
                  child: Text(race.round.toString().padLeft(2, '0')),
                ),
                title: Text(race.name, style: const TextStyle(
                  fontWeight: FontWeight.w600,
                )),
                subtitle: Text('${race.location} · ${race.date}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pushNamed('/race',
                  arguments: RaceRoute(race, state.demo),
                ),
              ),
            ),
      ],
    );
  }
}

class RaceScreen extends StatefulWidget {
  const RaceScreen({super.key, required this.race, required this.demo});
  final Race race;
  final bool demo;

  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends State<RaceScreen> {
  late Future<List<RaceResult>> _results;
  bool _compare = false;

  @override
  void initState() {
    super.initState();
    _results = _load();
  }

  Future<List<RaceResult>> _load({bool refresh = false}) {
    if (widget.demo) return Future.value(sampleResults);
    return context.read<RaceState>().repository.results(widget.race,
      refresh: refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final race = widget.race;
    return Scaffold(
      appBar: AppBar(title: Text(widget.demo ? 'Sample race' : 'Race results')),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${race.season}  /  ROUND ${race.round}',
                    style: const TextStyle(color: accent, letterSpacing: 1.3),
                  ),
                  const SizedBox(height: 8),
                  Text(race.name, style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text('${race.circuit} · ${race.date}',
                    style: const TextStyle(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FutureBuilder<List<RaceResult>>(
              future: _results,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingPanel();
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return MessagePanel(
                    message: error is RaceApiException
                        ? error.message
                        : 'The race results could not be read.',
                    onRetry: () => setState(() {
                      _results = _load(refresh: true);
                    }),
                  );
                }
                final results = snapshot.requireData;
                if (results.isEmpty) {
                  return const MessagePanel(message: 'No results available for this race.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (results.length > 1)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Results')),
                            ButtonSegment(value: true, label: Text('Compare')),
                          ],
                          selected: {_compare},
                          onSelectionChanged: (value) => setState(() {
                            _compare = value.single;
                          }),
                        ),
                      ),
                    if (_compare && results.length > 1)
                      DriverComparison(results: results)
                    else
                      ResultsList(results: results),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ResultsList extends StatelessWidget {
  const ResultsList({super.key, required this.results});
  final List<RaceResult> results;

  @override
  Widget build(BuildContext context) {
    final podium = results.where((entry) =>
      const {'1', '2', '3'}.contains(entry.positionText),
    ).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (podium.isNotEmpty) ...[
          Text('Podium', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in podium)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Panel(
                      padding: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(entry.finishLabel,
                            style: const TextStyle(color: accent, fontSize: 20),
                          ),
                          const SizedBox(height: 6),
                          Text(entry.driver, maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        Text('Finishing order', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final entry in results)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: SizedBox(width: 42, child: Text(
              entry.positionText, textAlign: TextAlign.center,
              style: const TextStyle(color: accent, fontWeight: FontWeight.bold),
            )),
            title: Text(entry.driver),
            subtitle: Text('${entry.team} · ${entry.finishLabel}'),
            trailing: Text('${entry.points} pts'),
          ),
      ],
    );
  }
}

class DriverComparison extends StatefulWidget {
  const DriverComparison({super.key, required this.results});
  final List<RaceResult> results;

  @override
  State<DriverComparison> createState() => _DriverComparisonState();
}

class _DriverComparisonState extends State<DriverComparison> {
  late RaceResult _first = widget.results[0];
  late RaceResult _second = widget.results[1];

  Widget selector(String label, RaceResult selection, RaceResult excluded,
      ValueChanged<RaceResult> onChanged) {
    return DropdownButtonFormField<RaceResult>(
      initialValue: selection,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in widget.results)
          if (entry.driverId != excluded.driverId)
            DropdownMenuItem(
              value: entry,
              child: Text(entry.driver, overflow: TextOverflow.ellipsis),
            ),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }

  String gridLabel(RaceResult entry) => entry.grid?.toString() ?? '—';

  String changeLabel(RaceResult entry) {
    final change = entry.placesGained;
    if (change == null) return '—';
    return change > 0 ? '+$change' : '$change';
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Driver comparison', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          selector('Driver A', _first, _second,
            (value) => setState(() => _first = value)),
          const SizedBox(height: 12),
          selector('Driver B', _second, _first,
            (value) => setState(() => _second = value)),
          const SizedBox(height: 12),
          Table(
            columnWidths: const {0: FlexColumnWidth(1.3)},
            children: [
              metric('Metric', 'Driver A', 'Driver B'),
              metric('Starting grid', gridLabel(_first), gridLabel(_second)),
              metric('Finish', _first.finishLabel, _second.finishLabel),
              metric('Places gained', changeLabel(_first), changeLabel(_second)),
              metric('Points', _first.points, _second.points),
            ],
          ),
          const SizedBox(height: 18),
          Text('Grid to finish', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          PositionChangeBar(label: 'Driver A', gain: _first.placesGained),
          const SizedBox(height: 8),
          PositionChangeBar(label: 'Driver B', gain: _second.placesGained),
          const SizedBox(height: 12),
          const Text('Places gained = starting grid minus classified finish.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  TableRow metric(String label, String a, String b) => TableRow(
    children: [
      for (final value in [label, a, b])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          child: Text(value),
        ),
    ],
  );
}

