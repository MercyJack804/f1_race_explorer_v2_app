import 'package:material_ui/material_ui.dart';

import 'favorite_drivers.dart';
import 'race_data.dart';
import 'theme.dart';

class StandingsScreen extends StatefulWidget {
  const StandingsScreen({
    super.key,
    required this.year,
    required this.demo,
    required this.repository,
  });

  final int year;
  final bool demo;
  final RaceRepository repository;

  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> {
  Championship _category = Championship.drivers;
  late Future<List<Standing>> _standings;

  @override
  void initState() {
    super.initState();
    _standings = _load();
  }

  Future<List<Standing>> _load() {
    if (!widget.demo) {
      return widget.repository.standings(widget.year, _category);
    }
    return Future.value(_category == Championship.drivers
        ? const [
            Standing(1, 'Alex Morgan', 102, 3, driverId: 'demo:morgan'),
            Standing(2, 'Sam Chen', 84, 2, driverId: 'demo:chen'),
            Standing(3, 'Jordan Shah', 68, 1, driverId: 'demo:shah'),
          ]
        : const [
            Standing(1, 'Apex Racing', 168, 3),
            Standing(2, 'Vector GP', 147, 2),
            Standing(3, 'Summit Motorsport', 121, 1),
          ]);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          widget.demo ? 'Sample standings' : '${widget.year} standings',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(
          widget.demo ? 'Fictional data' : 'Final championship classification',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        SegmentedButton<Championship>(
          segments: const [
            ButtonSegment(value: Championship.drivers, label: Text('Drivers')),
            ButtonSegment(value: Championship.teams, label: Text('Teams')),
          ],
          selected: {_category},
          onSelectionChanged: (selection) => setState(() {
            _category = selection.single;
            _standings = _load();
          }),
        ),
        const SizedBox(height: 18),
        FutureBuilder<List<Standing>>(
          future: _standings,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingPanel();
            }
            if (snapshot.hasError) {
              final error = snapshot.error;
              return MessagePanel(
                message: error is RaceApiException
                    ? error.message
                    : 'The standings could not be read.',
                onRetry: () => setState(() => _standings = _load()),
              );
            }
            final rows = snapshot.requireData;
            if (rows.isEmpty) {
              return const MessagePanel(message: 'No standings available.');
            }
            return Column(children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    padding: 12,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 36,
                          child: Text(
                            row.position.toString().padLeft(2, '0'),
                            style: const TextStyle(
                              color: accent, fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row.name, style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              )),
                              const SizedBox(height: 4),
                              Text('${row.wins} wins · ${row.points} pts',
                                style: const TextStyle(color: muted)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (row.driverId?.isNotEmpty ?? false)
                          FavoriteStar(id: row.driverId!, name: row.name),
                      ],
                    ),
                  ),
                ),
            ]);
          },
        ),
      ],
    );
  }
}
