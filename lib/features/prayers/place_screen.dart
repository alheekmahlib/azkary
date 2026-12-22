import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../data/geo/city_repository.dart';
import 'device_location.dart';
import 'prayer_controller.dart';

/// اختيار المدينة بالبحث أو من موقع الجهاز، ثم العودة
/// Chooses the city by search or device location, then goes back
class PlaceScreen extends StatefulWidget {
  const PlaceScreen({super.key});

  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState extends State<PlaceScreen> {
  final PrayerController _prayers = PrayerController.instance;
  final TextEditingController _field = TextEditingController();

  CityRepository? _cities;
  List<City> _results = const [];
  LocationFailure? _failure;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    unawaited(_prayers.cities().then((cities) {
      if (!mounted) return;
      _cities = cities;
      _search();
    }));
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _search() =>
      setState(() => _results = _cities?.search(_field.text) ?? const []);

  Future<void> _choose(City city) async {
    final navigator = Navigator.of(context);
    await _prayers.setPlace(city.toPlace());
    navigator.pop();
  }

  Future<void> _locate() async {
    final navigator = Navigator.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _failure = null;
    });
    try {
      await _prayers.useDeviceLocation();
      if (mounted) navigator.pop();
    } on LocationException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final query = _field.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text('yourCity'.tr)),
      body: ContentWidth(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Gaps.xl, Gaps.m, Gaps.xl, 0),
              sliver: SliverList.list(children: [
                TextField(
                  controller: _field,
                  onChanged: (_) => _search(),
                  textInputAction: TextInputAction.search,
                  style: context.texts.bodyLarge,
                  cursorColor: colors.accent,
                  decoration:
                      fieldDecoration(context, hint: 'searchCity'.tr).copyWith(
                    prefixIcon: Icon(Icons.search, color: colors.muted),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'clearSearch'.tr,
                            onPressed: () {
                              _field.clear();
                              _search();
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                if (query.isEmpty) ...[
                  const SizedBox(height: Gaps.l),
                  if (_prayers.location.isSupported) _locateButton(),
                  if (_failure case final failure?) _failureView(failure),
                  const SizedBox(height: Gaps.m),
                  Text('cityPrivacy'.tr, style: context.texts.bodySmall),
                ] else if (_cities != null &&
                    query.length > 1 &&
                    _results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: Gaps.xl),
                    child: Text('cityNotFound'.trParams({'query': query})),
                  ),
              ]),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(Gaps.xl, Gaps.s, Gaps.xl,
                  Gaps.xl + MediaQuery.viewPaddingOf(context).bottom),
              sliver: SliverList.builder(
                itemCount: _results.length,
                itemBuilder: (_, i) {
                  final city = _results[i];
                  final country = city.country.title;
                  return ListRow(
                    minHeight: 64,
                    title: Text(city.toPlace().title),
                    subtitle: country.isEmpty
                        ? null
                        : Text(country, style: context.texts.bodySmall),
                    onTap: () => _choose(city),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _locateButton() => OutlineButton(
        label: (_locating ? 'locating' : 'useMyLocation').tr,
        onPressed: _locating ? null : _locate,
      );

  Widget _failureView(LocationFailure failure) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.only(top: Gaps.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('location_${failure.name}'.tr),
              if (failure == LocationFailure.blocked ||
                  failure == LocationFailure.off)
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => _prayers.location.openSettings(failure),
                  child: Text('openDeviceSettings'.tr),
                ),
            ],
          ),
        ),
      );
}
