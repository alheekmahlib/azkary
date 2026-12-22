import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../data/content/arabic_text.dart';
import '../../data/content/content_repository.dart';
import '../../data/content/content_search.dart';

class LibraryController extends GetxController {
  LibraryController(this.content) : _search = ContentSearch(content);

  final ContentRepository content;
  final ContentSearch _search;
  final TextEditingController field = TextEditingController();
  final FocusNode focus = FocusNode();

  final RxString query = ''.obs;
  final RxList<SearchHit> hits = <SearchHit>[].obs;
  final RxnString openGroup = RxnString();

  bool get isTooShort =>
      ArabicText.normalize(query.value).replaceAll(' ', '').length <
      ContentSearch.minLength;

  @override
  void onClose() {
    field.dispose();
    focus.dispose();
    super.onClose();
  }

  void search(String value) {
    query.value = value.trim();
    hits.value = _search.search(value);
  }

  void clear() {
    field.clear();
    search('');
  }

  void toggleGroup(String id) =>
      openGroup.value = openGroup.value == id ? null : id;
}
