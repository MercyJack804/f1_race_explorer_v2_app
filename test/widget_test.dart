import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:f1_race_explorer/race_data.dart';
import 'package:f1_race_explorer/race_state.dart';

http.Response calendarResponse(int season) {
  return http.Response(jsonEncode({
    'MRData': {
      'RaceTable': {
        'Races': [
          {
            'season': '$season',
            'round': '1',
            'raceName': 'Test Grand Prix',
            'date': '$season-03-01',
            'Circuit': {
              'circuitName': 'Test circuit',
              'Location': {'locality': 'Test city', 'country': 'Test country'},
            },
          },
        ],
      },
    },
  }), 200);
}

void main() {
  test('uses the cache until the calendar is explicitly refreshed', () async {
    var calls = 0;
    final repository = RaceRepository(MockClient((request) async {
      calls++;
      expect(request.url.path, '/ergast/f1/2025/races/');
      return calendarResponse(2025);
    }));
    addTearDown(repository.close);

    expect((await repository.calendar(2025)).single.season, 2025);
    await repository.calendar(2025);
    expect(calls, 1);
    await repository.calendar(2025, refresh: true);
    expect(calls, 2);
  });

  test('an older response cannot replace the newly selected season', () async {
    final first = Completer<http.Response>();
    final second = Completer<http.Response>();
    final state = RaceState(RaceRepository(MockClient((request) {
      return request.url.path.contains('/2025/') ? first.future : second.future;
    })));
    addTearDown(state.dispose);

    final older = state.load(2025);
    final newer = state.load(2024);
    second.complete(calendarResponse(2024));
    await newer;
    first.complete(calendarResponse(2025));
    await older;

    expect(state.season, 2024);
    expect(state.races.single.season, 2024);
    expect(state.loading, false);
  });

  test('parses and caches standings separately for drivers and teams', () async {
    var calls = 0;
    final repository = RaceRepository(MockClient((request) async {
      calls++;
      final isDriver = request.url.path.endsWith('/driverstandings/');
      return http.Response(jsonEncode({
        'MRData': {
          'StandingsTable': {
            'StandingsLists': [
              {
                if (isDriver)
                  'DriverStandings': [
                    {
                      'position': '1', 'points': '102', 'wins': '3',
                      'Driver': {'givenName': 'Alex', 'familyName': 'Morgan'},
                    },
                  ]
                else
                  'ConstructorStandings': [
                    {
                      'position': '1', 'points': '168', 'wins': '3',
                      'Constructor': {'name': 'Apex Racing'},
                    },
                  ],
              },
            ],
          },
        },
      }), 200);
    }));
    addTearDown(repository.close);

    final drivers = await repository.standings(2025, Championship.drivers);
    final teams = await repository.standings(2025, Championship.teams);
    expect(drivers.single.name, 'Alex Morgan');
    expect(teams.single.points, 168);
    await repository.standings(2025, Championship.drivers);
    expect(calls, 2);
  });

  test('grid gain is unavailable for a grid of zero or an unclassified result', () {
    final json = <String, dynamic>{
      'Driver': {'driverId': 'test', 'givenName': 'Test', 'familyName': 'Driver'},
      'Constructor': {'name': 'Test Team'},
      'grid': '5',
      'position': '3',
      'positionText': '3',
      'points': '15',
      'status': 'Finished',
    };
    expect(RaceResult.fromJson(json).placesGained, 2);
    expect(RaceResult.fromJson({...json, 'grid': '0'}).placesGained, isNull);
    expect(RaceResult.fromJson({
      ...json, 'positionText': 'R', 'status': 'Retired',
    }).placesGained, isNull);
  });
}
