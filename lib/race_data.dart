import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class Race {
  const Race({
    required this.season,
    required this.round,
    required this.name,
    required this.circuit,
    required this.location,
    required this.date,
  });

  factory Race.fromJson(Json json) {
    final circuit = json['Circuit'] as Json;
    final location = circuit['Location'] as Json;
    return Race(
      season: int.parse(json['season'] as String),
      round: int.parse(json['round'] as String),
      name: json['raceName'] as String,
      circuit: circuit['circuitName'] as String,
      location: "${location['locality']}, ${location['country']}",
      date: json['date'] as String,
    );
  }

  final int season;
  final int round;
  final String name;
  final String circuit;
  final String location;
  final String date;

  String get key => '$season/$round';
}

class RaceResult {
  const RaceResult({
    required this.driverId,
    required this.driver,
    required this.team,
    required this.grid,
    this.unlistedGrid = false,
    required this.position,
    required this.positionText,
    required this.points,
    required this.status,
  });

  factory RaceResult.fromJson(Json json) {
    final driver = json['Driver'] as Json;
    final constructor = json['Constructor'] as Json;
    final rawGrid = int.tryParse('${json['grid']}');
    return RaceResult(
      driverId: driver['driverId'] as String,
      driver: "${driver['givenName']} ${driver['familyName']}",
      team: constructor['name'] as String,
      unlistedGrid: rawGrid == 0,
      grid: rawGrid != null && rawGrid > 0 ? rawGrid : null,
      position: int.tryParse('${json['position']}'),
      positionText: json['positionText'] as String,
      points: '${json['points']}',
      status: json['status'] as String,
    );
  }

  final String driverId;
  final String driver;
  final String team;
  final int? grid;
  final bool unlistedGrid;

  String get startLabel => grid != null && grid! > 0
      ? 'P$grid'
      : unlistedGrid ? 'Pit lane / unlisted' : 'Unknown grid';
  final int? position;
  final String positionText;
  final String points;
  final String status;

  String get finishLabel => int.tryParse(positionText) != null
      ? 'P$positionText'
      : status;

  int? get placesGained {
    final start = grid;
    final finish = position;
    if (start == null || start <= 0 || finish == null || finish <= 0 ||
        int.tryParse(positionText) != finish) {
      return null;
    }
    return start - finish;
  }
}

List<RaceResult> biggestGainers(List<RaceResult> results) {
  final leaders = <RaceResult>[];
  var best = 0;
  for (final result in results) {
    final gain = result.placesGained;
    if (gain == null || gain <= 0 || gain < best) continue;
    if (gain > best) {
      best = gain;
      leaders.clear();
    }
    leaders.add(result);
  }
  return leaders;
}

enum Championship {
  drivers('driverstandings', 'DriverStandings'),
  teams('constructorstandings', 'ConstructorStandings');

  const Championship(this.endpoint, this.jsonKey);
  final String endpoint;
  final String jsonKey;
}

class Standing {
  const Standing(this.position, this.name, this.points, this.wins, {this.driverId});
  final String? driverId;

  factory Standing.fromJson(Json json, Championship category) {
    final String name;
    String? driverId;
    if (category == Championship.drivers) {
      final driver = json['Driver'] as Json;
      driverId = driver['driverId'] as String?;
      name = "${driver['givenName']} ${driver['familyName']}";
    } else {
      name = (json['Constructor'] as Json)['name'] as String;
    }
    return Standing(
      int.parse('${json['position']}'),
      name,
      num.parse('${json['points']}'),
      int.parse('${json['wins']}'),
      driverId: driverId,
    );
  }

  final int position;
  final String name;
  final num points;
  final int wins;
}

class RaceApiException implements Exception {
  const RaceApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class RaceRepository {
  RaceRepository(this._client);

  final http.Client _client;
  final Map<int, List<Race>> _calendars = {};
  final Map<String, List<RaceResult>> _results = {};

  Future<List<Race>> calendar(int season, {bool refresh = false}) async {
    final cached = _calendars[season];
    if (!refresh && cached != null) return cached;
    final races = (await _fetch('$season/races/')).map(Race.fromJson).toList()
      ..sort((a, b) => a.round.compareTo(b.round));
    return _calendars[season] = List.unmodifiable(races);
  }

  Future<List<RaceResult>> results(Race race, {bool refresh = false}) async {
    final cached = _results[race.key];
    if (!refresh && cached != null) return cached;
    final races = await _fetch('${race.key}/results/');
    if (races.isEmpty) return const [];
    final entries = (races.first['Results'] as List).cast<Json>();
    return _results[race.key] =
        List.unmodifiable(entries.map(RaceResult.fromJson));
  }

  final Map<(int, Championship), List<Standing>> _standings = {};

  Future<List<Standing>> standings(int year, Championship category) async {
    final key = (year, category);
    final cached = _standings[key];
    if (cached != null) return cached;
    final data = await _request('$year/${category.endpoint}/');
    final table = data['StandingsTable'] as Json;
    final lists = (table['StandingsLists'] as List).cast<Json>();
    if (lists.isEmpty) return const [];
    final entries = (lists.first[category.jsonKey] as List).cast<Json>();
    return _standings[key] = List.unmodifiable(
      entries.map((entry) => Standing.fromJson(entry, category)),
    );
  }

  Future<List<Json>> _fetch(String path) async {
    final data = await _request(path);
    final table = data['RaceTable'] as Json;
    return (table['Races'] as List).cast<Json>();
  }

  Future<Json> _request(String path) async {
    final url = Uri.https('api.jolpi.ca', '/ergast/f1/$path', {'limit': '100'});
    late final http.Response response;
    try {
      response = await _client
          .get(url, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      throw const RaceApiException('The request timed out. Try again.');
    } on http.ClientException {
      throw const RaceApiException('Could not connect. Check your connection.');
    }
    if (response.statusCode == 429) {
      throw const RaceApiException('The race API is busy. Wait a moment.');
    }
    if (response.statusCode != 200) {
      throw RaceApiException('Race data is unavailable (${response.statusCode}).');
    }
    try {
      final root = jsonDecode(response.body) as Json;
      return root['MRData'] as Json;
    } on FormatException {
      throw const RaceApiException('The API returned an unreadable response.');
    } on TypeError {
      throw const RaceApiException('The API returned an unexpected response.');
    }
  }

  void close() => _client.close();
}

// Fictional data for an interview rehearsal without a network connection.
const sampleRace = Race(
  season: 2025,
  round: 1,
  name: 'Harbour Grand Prix',
  circuit: 'Harbour Circuit',
  location: 'Sample race',
  date: '2025-05-25',
);

const sampleResults = [
  RaceResult(driverId: 'demo:morgan', driver: 'Alex Morgan', team: 'Apex Racing',
      grid: 3, position: 1, positionText: '1', points: '25', status: 'Finished'),
  RaceResult(driverId: 'demo:chen', driver: 'Sam Chen', team: 'Vector GP',
      grid: 1, position: 2, positionText: '2', points: '18', status: 'Finished'),
  RaceResult(driverId: 'demo:shah', driver: 'Jordan Shah', team: 'Summit Motorsport',
      grid: 5, position: 3, positionText: '3', points: '15', status: 'Finished'),
];
