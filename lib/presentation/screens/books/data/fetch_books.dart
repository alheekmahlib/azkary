part of '../books.dart';

Future<List<Class>> fetchClasses() async {
  String jsonString = await rootBundle.loadString('assets/content/tib.json');
  final jsonResult = jsonDecode(jsonString);
  return (jsonResult['chapters'] as List)
      .map((i) => Class.fromJson(i as Map<String, dynamic>))
      .toList();
}
