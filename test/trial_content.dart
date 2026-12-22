import 'dart:io';

import 'package:azkary/data/content/content_repository.dart';
import 'package:flutter/services.dart';

import '../tool/convert_content.dart' as converter;

/// المحتوى كأن كل نص جديد معتمد، في مجلد مؤقت
/// The content as if every new text were approved, in a temporary folder
Future<ContentRepository> loadTrialContent() async {
  final dir = Directory.systemTemp.createTempSync('azkary_trial').path;
  converter.main(['--approve-all', dir]);
  return ContentRepository.load(_FolderBundle(dir));
}

class _FolderBundle extends CachingAssetBundle {
  _FolderBundle(this._dir);

  final String _dir;

  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(
      File('$_dir/${key.split('/').last}').readAsBytesSync());
}
