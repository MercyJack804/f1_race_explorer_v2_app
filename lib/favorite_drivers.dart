import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

class FavoriteDrivers extends ChangeNotifier {
  FavoriteDrivers({required this.read, required this.write});

  factory FavoriteDrivers.local() {
    const key = 'f1.favoriteDrivers';
    return FavoriteDrivers(
      read: () => SharedPreferencesAsync().getStringList(key),
      write: (ids) => SharedPreferencesAsync().setStringList(key, ids),
    );
  }

  final Future<List<String>?> Function() read;
  final Future<void> Function(List<String>) write;
  Set<String>? _ids;
  bool _busy = false;
  bool _disposed = false;

  bool get busy => _busy;
  bool get ready => _ids != null;
  bool contains(String id) => _ids?.contains(id) ?? false;

  // Serialize writes and publish only after storage accepts the change.
  Future<bool> update([String? id]) async {
    if (_busy || _disposed) return false;
    _busy = true;
    notifyListeners();
    try {
      _ids ??= (await read() ?? <String>[]).toSet();
      if (id != null) {
        final next = Set<String>.of(_ids!);
        if (!next.remove(id)) next.add(id);
        await write(next.toList());
        _ids = next;
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class FavoriteStar extends StatelessWidget {
  const FavoriteStar({super.key, required this.id, required this.name});
  final String id;
  final String name;

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoriteDrivers>();
    final starred = favorites.contains(id);
    final retry = !favorites.ready && !favorites.busy;
    return IconButton(
      tooltip: retry
          ? 'Retry loading favorites'
          : starred
          ? 'Remove $name from favorites'
          : 'Add $name to favorites',
      color: starred ? accent : muted,
      icon: Icon(
        retry
            ? Icons.refresh
            : starred
            ? Icons.star
            : Icons.star_border,
      ),
      onPressed: favorites.busy
          ? null
          : () async {
              final ok = await favorites.update(retry ? null : id);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not update favorites. Try again.'),
                  ),
                );
              }
            },
    );
  }
}
