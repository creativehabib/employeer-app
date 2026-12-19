import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/bd_location_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';

/// Cascading Bangladesh Division → District → Upazila selector.
/// Divisions and all 64 districts work instantly offline; upazilas are fetched
/// dynamically from the public BD API and cached locally.
class LocationSelectorField extends StatefulWidget {
  const LocationSelectorField({
    super.key,
    required this.division,
    required this.district,
    required this.upazila,
    required this.lang,
    required this.onChanged,
  });

  final String division;
  final String district;
  final String upazila;
  final LanguageController lang;
  final void Function({
    required String division,
    required String district,
    required String upazila,
  })
  onChanged;

  @override
  State<LocationSelectorField> createState() => _LocationSelectorFieldState();
}

class _LocationSelectorFieldState extends State<LocationSelectorField> {
  List<String> _upazilas = const [];
  bool _loadingUpazilas = false;

  @override
  void initState() {
    super.initState();
    _loadUpazilasIfNeeded();
  }

  @override
  void didUpdateWidget(covariant LocationSelectorField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.district != widget.district) {
      _loadUpazilasIfNeeded();
    }
  }

  Future<void> _loadUpazilasIfNeeded() async {
    final dist = BdLocationService.districtByIdOrName(widget.district);
    if (dist == null) {
      if (mounted) setState(() => _upazilas = const []);
      return;
    }
    if (mounted) setState(() => _loadingUpazilas = true);
    final list = await BdLocationService.fetchUpazilas(dist);
    if (!mounted) return;
    setState(() {
      _upazilas = list;
      _loadingUpazilas = false;
    });
  }

  Future<void> _pickDivision() async {
    final bn = widget.lang.isBn;
    final current = BdLocationService.divisionById(widget.division);
    final chosen = await showModalBottomSheet<BdDivision>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              widget.lang.tr('Select Division', 'বিভাগ নির্বাচন করুন'),
              style: Theme.of(
                ctx,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          for (final div in BdLocationService.divisions)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              selected: current?.id == div.id,
              selectedTileColor: ctx.tokens.softTint,
              title: Text(
                div.label(bn),
                style: TextStyle(
                  fontWeight: current?.id == div.id
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
              subtitle: Text(bn ? div.nameEn : div.nameBn),
              trailing: current?.id == div.id
                  ? Icon(Icons.check_circle_rounded, color: ctx.tokens.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(div),
            ),
        ],
      ),
    );
    if (chosen != null) {
      widget.onChanged(division: chosen.id, district: '', upazila: '');
    }
  }

  Future<void> _pickDistrict() async {
    final bn = widget.lang.isBn;
    final div = BdLocationService.divisionById(widget.division);
    final baseList = BdLocationService.districtsForDivision(div?.id);
    final current = BdLocationService.districtByIdOrName(widget.district);

    final chosen = await showModalBottomSheet<BdDistrict>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DistrictPickerSheet(
        districts: baseList,
        selectedId: current?.id,
        lang: widget.lang,
        bn: bn,
      ),
    );

    if (chosen != null) {
      widget.onChanged(
        division: chosen.divisionId,
        district: chosen.id,
        upazila: '',
      );
    }
  }

  Future<void> _pickUpazila() async {
    final lang = widget.lang;
    final dist = BdLocationService.districtByIdOrName(widget.district);
    if (dist == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            lang.tr(
              'Please select a district first.',
              'অনুগ্রহ করে আগে জেলা নির্বাচন করুন।',
            ),
          ),
        ),
      );
      return;
    }

    if (_upazilas.isEmpty && !_loadingUpazilas) {
      await _loadUpazilasIfNeeded();
      if (!mounted) return;
    }

    if (_upazilas.isNotEmpty) {
      final chosen = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.62,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          expand: false,
          builder: (ctx, scrollCtrl) => ListView.builder(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            itemCount: _upazilas.length + 1,
            itemBuilder: (ctx, idx) {
              if (idx == 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                  child: Text(
                    lang.tr(
                      'Select Upazila / Thana',
                      'উপজেলা / থানা নির্বাচন করুন',
                    ),
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                );
              }
              final name = _upazilas[idx - 1];
              final active = widget.upazila == name;
              return ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                selected: active,
                selectedTileColor: ctx.tokens.softTint,
                title: Text(
                  name,
                  style: TextStyle(
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                trailing: active
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: ctx.tokens.primary,
                      )
                    : null,
                onTap: () => Navigator.of(ctx).pop(name),
              );
            },
          ),
        ),
      );
      if (chosen != null) {
        widget.onChanged(
          division: dist.divisionId,
          district: dist.id,
          upazila: chosen,
        );
      }
      return;
    }

    // Fallback dialog if offline and no cached upazila list is available yet
    final manual = await showDialog<String>(
      context: context,
      builder: (_) =>
          _ManualUpazilaDialog(initialValue: widget.upazila, lang: lang),
    );
    if (manual != null) {
      widget.onChanged(
        division: dist.divisionId,
        district: dist.id,
        upazila: manual,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    final bn = lang.isBn;
    final tokens = context.tokens;
    final div = BdLocationService.divisionById(widget.division);
    final dist = BdLocationService.districtByIdOrName(widget.district);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _PickerTile(
                label: lang.tr('Division', 'বিভাগ'),
                value: div?.label(bn) ?? lang.tr('Select', 'নির্বাচন'),
                icon: Icons.map_outlined,
                hasValue: div != null,
                onTap: _pickDivision,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PickerTile(
                label: lang.tr('District', 'জেলা'),
                value: dist?.label(bn) ?? lang.tr('Select', 'নির্বাচন'),
                icon: Icons.location_city_outlined,
                hasValue: dist != null,
                onTap: _pickDistrict,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _PickerTile(
          label: lang.tr('Upazila / Thana', 'উপজেলা / থানা'),
          value: widget.upazila.isNotEmpty
              ? widget.upazila
              : (_loadingUpazilas
                    ? lang.tr('Loading...', 'লোড হচ্ছে...')
                    : lang.tr('Select or enter', 'নির্বাচন বা লিখুন')),
          icon: Icons.place_outlined,
          hasValue: widget.upazila.isNotEmpty,
          onTap: _pickUpazila,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(Icons.mosque_outlined, size: 14, color: tokens.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                lang.tr(
                  'Prayer Times auto-syncs with your selected district.',
                  'নামাজের সময়সূচী স্বয়ংক্রিয়ভাবে নির্বাচিত জেলা অনুযায়ী দেখাবে।',
                ),
                style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.hasValue,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool hasValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasValue
                ? tokens.primary.withValues(alpha: 0.45)
                : tokens.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: hasValue ? tokens.primary : tokens.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                      color: hasValue
                          ? tokens.textPrimary
                          : tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DistrictPickerSheet extends StatefulWidget {
  const _DistrictPickerSheet({
    required this.districts,
    required this.selectedId,
    required this.lang,
    required this.bn,
  });

  final List<BdDistrict> districts;
  final String? selectedId;
  final LanguageController lang;
  final bool bn;

  @override
  State<_DistrictPickerSheet> createState() => _DistrictPickerSheetState();
}

class _DistrictPickerSheetState extends State<_DistrictPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.districts
        : widget.districts
              .where(
                (d) =>
                    d.nameEn.toLowerCase().contains(q) || d.nameBn.contains(q),
              )
              .toList();
    return DraggableScrollableSheet(
      initialChildSize: 0.68,
      minChildSize: 0.45,
      maxChildSize: 0.88,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.lang.tr('Select District', 'জেলা নির্বাচন করুন'),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    hintText: widget.lang.tr(
                      'Search district...',
                      'জেলা খুঁজুন...',
                    ),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 2),
              itemBuilder: (ctx, idx) {
                final d = filtered[idx];
                final active = widget.selectedId == d.id;
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: active,
                  selectedTileColor: ctx.tokens.softTint,
                  title: Text(
                    d.label(widget.bn),
                    style: TextStyle(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(widget.bn ? d.nameEn : d.nameBn),
                  trailing: active
                      ? Icon(
                          Icons.check_circle_rounded,
                          color: ctx.tokens.primary,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(d),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualUpazilaDialog extends StatefulWidget {
  const _ManualUpazilaDialog({required this.initialValue, required this.lang});

  final String initialValue;
  final LanguageController lang;

  @override
  State<_ManualUpazilaDialog> createState() => _ManualUpazilaDialogState();
}

class _ManualUpazilaDialogState extends State<_ManualUpazilaDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.lang;
    return AlertDialog(
      title: Text(lang.tr('Enter Upazila / Thana', 'উপজেলা / থানা লিখুন')),
      content: TextField(
        controller: _ctrl,
        decoration: InputDecoration(
          labelText: lang.tr('Upazila / Thana', 'উপজেলা / থানা'),
          hintText: lang.tr('e.g. Mirpur / Sadar', 'যেমন: সদর / মিরপুর'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(lang.tr('Cancel', 'বাতিল')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text.trim()),
          child: Text(lang.tr('Save', 'সংরক্ষণ')),
        ),
      ],
    );
  }
}
