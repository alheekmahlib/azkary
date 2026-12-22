import 'package:get_storage/get_storage.dart';

import '../models/wird.dart';

/// الأوراد التي ركّبها المستخدم / Awrad the user built
class WirdRepository {
  WirdRepository([GetStorage? box]) : _box = box ?? GetStorage();

  static const String _storageKey = 'awrad';
  static const String _lastIdKey = 'awrad_last_id';

  final GetStorage _box;

  List<Wird> read() => [
        for (final json in _box.read<List<dynamic>>(_storageKey) ?? const [])
          Wird.fromJson((json as Map).cast<String, dynamic>()),
      ];

  Wird? find(String id) => read().where((w) => w.id == id).firstOrNull;

  /// رقم لا يتكرر ولو حُذف الورد، فلا يرث الجديد تقدّم المحذوف
  /// Never reused, so a new wird cannot inherit a deleted one's progress
  Future<String> newId() async {
    final next = (_box.read<int>(_lastIdKey) ?? 0) + 1;
    await _box.write(_lastIdKey, next);
    return '${Wird.customPrefix}$next';
  }

  Future<void> save(Wird wird) {
    final all = read();
    final index = all.indexWhere((w) => w.id == wird.id);
    index < 0 ? all.add(wird) : all[index] = wird;
    return _write(all);
  }

  Future<void> delete(String id) =>
      _write(read().where((w) => w.id != id).toList());

  Future<void> _write(List<Wird> awrad) =>
      _box.write(_storageKey, [for (final w in awrad) w.toJson()]);
}
