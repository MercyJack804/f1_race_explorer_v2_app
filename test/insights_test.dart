import 'dart:ui' show Size;

import 'package:f1_race_explorer/favorite_drivers.dart';
import 'package:f1_race_explorer/main.dart';
import 'package:f1_race_explorer/race_data.dart';
import 'package:f1_race_explorer/race_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  test('gains, losses, ties and no eligible winner', () {
    RaceResult result(String? grid, String finish) => RaceResult.fromJson({
      'Driver': {'driverId': 'test', 'givenName': 'A', 'familyName': 'B'},
      'Constructor': {'name': 'Team'},
      'grid': grid,
      'position': '5',
      'positionText': finish,
      'points': '0',
      'status': 'Finished',
    });
    expect(result('12', '5').placesGained, 7);
    expect(result('2', '5').placesGained, -3);
    expect(result('5', '5').placesGained, 0);
    expect(result(null, '5').startLabel, 'Unknown grid');
    expect(result('0', '5').startLabel, 'Pit lane / unlisted');
    expect(
      biggestGainers([
        result('12', 'R'),
        result('5', '5'),
        result('0', '5'),
        result(null, '5'),
        result('2', '5'),
      ]),
      isEmpty,
    );
    expect(biggestGainers(sampleResults), [
      sampleResults.first,
      sampleResults.last,
    ]);
  });

  test('favorites restore, survive failed writes and can be removed', () async {
    List<String>? saved;
    bool fail = false;
    FavoriteDrivers open() => FavoriteDrivers(
      read: () async => saved,
      write: (ids) async {
        if (fail) throw StateError('unavailable');
        saved = ids;
      },
    );
    final first = open();
    await first.update('driver');
    first.dispose();
    final second = open();
    await second.update();
    expect(second.contains('driver'), isTrue);
    fail = true;
    expect(await second.update('driver'), isFalse);
    expect(second.contains('driver'), isTrue);
    fail = false;
    await second.update('driver');
    expect(saved, isEmpty);
    second.dispose();
  });

  testWidgets('demo favorite follows the driver from results to standings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final repository = RaceRepository(
      MockClient((_) async => throw StateError('offline')),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => RaceState(repository)..showDemo(),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                FavoriteDrivers(read: () async => [], write: (_) async {})
                  ..update(),
          ),
        ],
        child: const RaceExplorer(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(sampleRace.name));
    await tester.pumpAndSettle();
    expect(find.text('Race Insights'), findsOneWidget);
    final star = find.byTooltip('Add Alex Morgan to favorites');
    await tester.ensureVisible(star);
    await tester.pumpAndSettle();
    await tester.tap(star);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Standings'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove Alex Morgan from favorites'), findsOneWidget);
  });
}
