import 'package:flutter/foundation.dart';

import 'race_data.dart';

class RaceState extends ChangeNotifier {
  RaceState(this.repository);

  final RaceRepository repository;
  int season = 2025;
  bool demo = false;
  bool loading = false;
  String? error;
  List<Race> races = const [];

  int _request = 0;
  bool _disposed = false;

  Future<void> load(int year, {bool refresh = false}) async {
    final request = ++_request;
    season = year;
    demo = false;
    loading = true;
    error = null;
    races = const [];
    notifyListeners();

    try {
      final calendar = await repository.calendar(year, refresh: refresh);
      if (_disposed || request != _request) return;
      races = calendar;
    } on RaceApiException catch (exception) {
      if (_disposed || request != _request) return;
      error = exception.message;
    } on FormatException {
      if (_disposed || request != _request) return;
      error = 'The calendar data could not be read.';
    } on TypeError {
      if (_disposed || request != _request) return;
      error = 'The calendar data could not be read.';
    } finally {
      if (!_disposed && request == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  void showDemo() {
    _request++;
    demo = true;
    loading = false;
    error = null;
    races = const [sampleRace];
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    repository.close();
    super.dispose();
  }
}
