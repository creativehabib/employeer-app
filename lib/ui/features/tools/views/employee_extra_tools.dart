import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/data/services/bd_payscale_data.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';

/// Opens Festival Bonus (Eid x2) & Boishakhi Allowance (20%) breakdown sheet.
void openFestivalBonusSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  final b = ServiceCalculator.calculateAnnualBonuses(viewModel.profile);
  final primary = Theme.of(context).colorScheme.primary;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            lang.tr(
              'Festival Bonus & Boishakhi Tracker',
              'উৎসব বোনাস ও বৈশাখী ভাতা ট্র্যাকার',
            ),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _kvTile(
            lang.tr('Current Effective Basic', 'বর্তমান কার্যকর মূল বেতন'),
            BnFormatters.taka(b.currentBasic, isBn: bn),
          ),
          _kvTile(
            lang.tr('Eid-ul-Fitr / Festival 1 (100%)', 'ঈদুল ফিতর / উৎসব বোনাস-১ (১০০%)'),
            BnFormatters.taka(b.eidBonusEach, isBn: bn),
          ),
          _kvTile(
            lang.tr('Eid-ul-Adha / Festival 2 (100%)', 'ঈদুল আজহা / উৎসব বোনাস-২ (১০০%)'),
            BnFormatters.taka(b.eidBonusEach, isBn: bn),
          ),
          _kvTile(
            lang.tr('Boishakhi Allowance (20%)', 'বাংলা নববর্ষ / বৈশাখী ভাতা (২০%)'),
            BnFormatters.taka(b.boishakhiAllowance, isBn: bn),
          ),
          const Divider(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      lang.tr('Annual Total Bonuses', 'বাৎসরিক মোট বোনাস'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      BnFormatters.taka(b.annualBonusTotal, isBn: bn),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      lang.tr('Jul 2027 Projected Total', 'জুলাই ২০২৭ পরবর্তী বাৎসরিক বোনাস'),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    Text(
                      BnFormatters.taka(b.jul2027BonusTotal, isBn: bn),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Opens Service History Timeline (Career Ledger) + e-TIN / Bank EFT Card.
void openCareerAndTinSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  final profile = viewModel.profile;
  final savedTin = viewModel.getServiceMeta('tin_eft');
  final tinCtrl = TextEditingController(text: savedTin['tin'] as String? ?? '');
  final bankCtrl = TextEditingController(text: savedTin['bank'] as String? ?? '');
  final acctCtrl = TextEditingController(text: savedTin['account'] as String? ?? '');
  final ddoCtrl = TextEditingController(text: savedTin['ddo'] as String? ?? '');

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (context, setModalState) {
        final primary = Theme.of(context).colorScheme.primary;
        final autoMilestones = ServiceCalculator.buildCareerMilestones(
          profile,
          isBn: bn,
        );
        final customEvents = viewModel.getServiceMetaList('career');

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  lang.tr(
                    'Career Timeline & e-TIN / EFT Info',
                    'সার্ভিস হিস্ট্রি ও e-TIN / ব্যাংক EFT',
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          lang.tr('e-TIN & Bank EFT Details', 'e-TIN ও বেতন ব্যাংক EFT তথ্য'),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: tinCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr('e-TIN Number', 'e-TIN নম্বর'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: ddoCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr('DDO / Office Code', 'অফিস/DDO কোড'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: bankCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr('Bank & Branch', 'ব্যাংক ও শাখা'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: acctCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr('Account No.', 'অ্যাকাউন্ট নম্বর'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.save_outlined),
                          label: Text(lang.tr('Save TIN & EFT Info', 'TIN ও ব্যাংক তথ্য সেভ করুন')),
                          onPressed: () async {
                            await viewModel.saveServiceMeta('tin_eft', {
                              'tin': tinCtrl.text.trim(),
                              'ddo': ddoCtrl.text.trim(),
                              'bank': bankCtrl.text.trim(),
                              'account': acctCtrl.text.trim(),
                            });
                            if (!sheetCtx.mounted) return;
                            ScaffoldMessenger.of(sheetCtx).showSnackBar(
                              SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text(
                                  lang.tr('TIN & EFT saved', 'TIN ও ব্যাংক তথ্য সংরক্ষিত হয়েছে'),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      lang.tr('Career Milestones', 'চাকরি জীবনের মাইলফলক'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(lang.tr('Add Event', 'নতুন ধাপ যোগ')),
                      onPressed: () async {
                        final titleCtrl = TextEditingController();
                        final detailCtrl = TextEditingController();
                        var eventDate = DateTime.now();
                        final added = await showDialog<Map<String, dynamic>>(
                          context: context,
                          builder: (dCtx) => StatefulBuilder(
                            builder: (dCtx, setD) => AlertDialog(
                              title: Text(lang.tr('Add Career Event', 'প্রমোশন / ধাপ যোগ')),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: titleCtrl,
                                    decoration: InputDecoration(
                                      labelText: lang.tr('Event (e.g. Promotion)', 'ধাপ (যেমন: পদোন্নতি)'),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: detailCtrl,
                                    decoration: InputDecoration(
                                      labelText: lang.tr('Details / Order No.', 'বিবরণ / আদেশ নম্বর'),
                                    ),
                                  ),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(lang.tr('Date', 'তারিখ')),
                                    subtitle: Text(BnFormatters.date(eventDate, isBn: bn)),
                                    trailing: const Icon(Icons.calendar_today_outlined),
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: dCtx,
                                        initialDate: eventDate,
                                        firstDate: DateTime(1975),
                                        lastDate: DateTime(2060),
                                      );
                                      if (picked != null) {
                                        setD(() => eventDate = picked);
                                      }
                                    },
                                  ),
                                ],
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx),
                                  child: Text(lang.tr('Cancel', 'বাতিল')),
                                ),
                                FilledButton(
                                  onPressed: () {
                                    if (titleCtrl.text.trim().isEmpty) return;
                                    Navigator.pop(dCtx, {
                                      'id': 'evt_${DateTime.now().millisecondsSinceEpoch}',
                                      'title': titleCtrl.text.trim(),
                                      'detail': detailCtrl.text.trim(),
                                      'date': eventDate.toIso8601String(),
                                    });
                                  },
                                  child: Text(lang.tr('Save', 'সংরক্ষণ')),
                                ),
                              ],
                            ),
                          ),
                        );
                        if (added != null) {
                          await viewModel.saveServiceMetaList(
                            'career',
                            [...customEvents, added],
                          );
                          setModalState(() {});
                        }
                      },
                    ),
                  ],
                ),
                for (final ev in customEvents)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.star_rounded, color: AppTheme.accentGold),
                    title: Text(ev['title'] as String? ?? ''),
                    subtitle: Text(
                      '${BnFormatters.date(DateTime.tryParse(ev['date'] as String? ?? '') ?? DateTime.now(), isBn: bn)} • ${ev['detail'] ?? ''}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () async {
                        await viewModel.saveServiceMetaList(
                          'career',
                          customEvents.where((e) => e['id'] != ev['id']).toList(),
                        );
                        setModalState(() {});
                      },
                    ),
                  ),
                for (final m in autoMilestones)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.timeline_rounded, color: primary, size: 20),
                    title: Text(
                      m.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${BnFormatters.date(m.date, isBn: bn)} • ${m.detail}',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Opens Holiday Calendar with BD Govt holidays PLUS user-editable Institution /
/// Autonomous / National University custom holidays (`add` / `edit` / `delete`).
void openGovtHolidaySheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  var selectedYear = DateTime.now().year >= 2027 ? 2027 : 2026;
  var scopeFilter = 'all'; // 'all' | 'govt' | 'org'

  Future<void> showHolidayForm({
    required BuildContext ctx,
    required StateSetter setModalState,
    Map<String, dynamic>? existing,
  }) async {
    final titleCtrl = TextEditingController(
      text: existing?['title'] as String? ?? '',
    );
    final daysCtrl = TextEditingController(
      text: '${existing?['days'] ?? 1}',
    );
    var pickedDate = existing?['date'] != null
        ? (DateTime.tryParse(existing!['date'] as String) ??
            DateTime(selectedYear, 10, 21))
        : DateTime(selectedYear, 10, 21);
    var category = existing?['category'] as String? ?? 'Institution';

    final saved = await showDialog<Map<String, dynamic>>(
      context: ctx,
      builder: (dCtx) => StatefulBuilder(
        builder: (dCtx, setD) => AlertDialog(
          title: Text(
            existing == null
                ? lang.tr('Add Institution Holiday', 'প্রতিষ্ঠানের ছুটি যোগ করুন')
                : lang.tr('Edit Institution Holiday', 'ছুটি সম্পাদনা করুন'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: lang.tr(
                      'Holiday Title (e.g. Foundation Day)',
                      'ছুটির নাম (যেমন: বিশ্ববিদ্যালয় প্রতিষ্ঠা দিবস)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: category,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: lang.tr('Category', 'ধরন'),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Institution',
                            child: Text(lang.tr('Institution', 'প্রতিষ্ঠান')),
                          ),
                          DropdownMenuItem(
                            value: 'Academic',
                            child: Text(lang.tr('Academic / Vacation', 'অবকাশ / একাডেমিক')),
                          ),
                          DropdownMenuItem(
                            value: 'Executive',
                            child: Text(lang.tr('Executive / Syndicate', 'নির্বাহী / সিন্ডিকেট')),
                          ),
                          DropdownMenuItem(
                            value: 'Optional',
                            child: Text(lang.tr('Optional', 'ঐচ্ছিক')),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setD(() => category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: daysCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: lang.tr('Days', 'দিন'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(lang.tr('Start Date', 'তারিখ')),
                  subtitle: Text(BnFormatters.date(pickedDate, isBn: bn)),
                  onTap: () async {
                    final res = await showDatePicker(
                      context: dCtx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2025),
                      lastDate: DateTime(2032),
                    );
                    if (res != null) setD(() => pickedDate = res);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dCtx),
              child: Text(lang.tr('Cancel', 'বাতিল')),
            ),
            FilledButton(
              onPressed: () {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final days = (int.tryParse(daysCtrl.text.trim()) ?? 1).clamp(1, 90);
                Navigator.pop(dCtx, {
                  'id': existing?['id'] ??
                      'orgh_${DateTime.now().millisecondsSinceEpoch}',
                  'title': title,
                  'category': category,
                  'days': days,
                  'date': pickedDate.toIso8601String(),
                });
              },
              child: Text(lang.tr('Save', 'সংরক্ষণ')),
            ),
          ],
        ),
      ),
    );

    if (saved != null) {
      final list = viewModel.getServiceMetaList('org_holidays');
      final updated = existing == null
          ? [...list, saved]
          : list.map((e) => e['id'] == saved['id'] ? saved : e).toList();
      await viewModel.saveServiceMetaList('org_holidays', updated);
      setModalState(() {
        if (pickedDate.year == 2026 || pickedDate.year == 2027) {
          selectedYear = pickedDate.year;
        }
      });
    }
  }

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setModalState) {
        final primary = Theme.of(context).colorScheme.primary;
        final orgName = viewModel.profile.organizationName.trim();
        final orgLabel = orgName.isEmpty
            ? lang.tr('Institution', 'প্রতিষ্ঠান')
            : orgName;
        final customOrgList = viewModel.getServiceMetaList('org_holidays');

        final merged = <({
          String? id,
          DateTime date,
          String title,
          String category,
          int days,
          bool isCustom,
          Map<String, dynamic>? raw,
        })>[];

        if (scopeFilter == 'all' || scopeFilter == 'govt') {
          for (final h in BdPayScaleData.govtHolidays) {
            if (h.date.year != selectedYear) continue;
            merged.add((
              id: null,
              date: h.date,
              title: bn ? h.titleBn : h.titleEn,
              category: h.category,
              days: 1,
              isCustom: false,
              raw: null,
            ));
          }
        }

        if (scopeFilter == 'all' || scopeFilter == 'org') {
          for (final m in customOrgList) {
            final d = DateTime.tryParse(m['date'] as String? ?? '');
            if (d == null || d.year != selectedYear) continue;
            merged.add((
              id: m['id'] as String?,
              date: d,
              title: m['title'] as String? ?? '',
              category: m['category'] as String? ?? 'Institution',
              days: (m['days'] as num?)?.toInt() ?? 1,
              isCustom: true,
              raw: m,
            ));
          }
        }

        merged.sort((a, b) => a.date.compareTo(b.date));

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      lang.tr(
                        'Holiday Calendar (Govt & Institution)',
                        'ছুটির ক্যালেন্ডার (সরকারি ও নিজ প্রতিষ্ঠান)',
                      ),
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 2026, label: Text('2026')),
                      ButtonSegment(value: 2027, label: Text('2027')),
                    ],
                    selected: {selectedYear},
                    onSelectionChanged: (s) =>
                        setModalState(() => selectedYear = s.first),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text(lang.tr('All Holidays', 'সব ছুটি')),
                      selected: scopeFilter == 'all',
                      onSelected: (_) => setModalState(() => scopeFilter = 'all'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(lang.tr('BD Govt', 'সরকারি')),
                      selected: scopeFilter == 'govt',
                      onSelected: (_) => setModalState(() => scopeFilter = 'govt'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(orgLabel),
                      selected: scopeFilter == 'org',
                      onSelected: (_) => setModalState(() => scopeFilter = 'org'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(lang.tr('Add Holiday', 'ছুটি যোগ করুন')),
                    onPressed: () => showHolidayForm(
                      ctx: context,
                      setModalState: setModalState,
                    ),
                  ),
                  if (customOrgList.isEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.school_outlined, size: 16),
                      label: Text(
                        lang.tr(
                          'Load Sample University Calendar',
                          'নমুনা স্বায়ত্তশাসিত/বিশ্ববিদ্যালয় ছুটি যোগ',
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () async {
                        final samples = [
                          {
                            'id': 'nu_1',
                            'title': bn
                                ? 'জাতীয় বিশ্ববিদ্যালয় প্রতিষ্ঠা দিবস'
                                : 'National University Foundation Day',
                            'category': 'Institution',
                            'days': 1,
                            'date': DateTime(selectedYear, 10, 21)
                                .toIso8601String(),
                          },
                          {
                            'id': 'nu_2',
                            'title': bn
                                ? 'গ্রীষ্মকালীন অবকাশ (প্রতিষ্ঠান)'
                                : 'Summer Academic Vacation',
                            'category': 'Academic',
                            'days': 7,
                            'date': DateTime(selectedYear, 6, 14)
                                .toIso8601String(),
                          },
                          {
                            'id': 'nu_3',
                            'title': bn
                                ? 'শীতকালীন অবকাশ (প্রতিষ্ঠান)'
                                : 'Winter Academic Vacation',
                            'category': 'Academic',
                            'days': 10,
                            'date': DateTime(selectedYear, 12, 20)
                                .toIso8601String(),
                          },
                        ];
                        await viewModel.saveServiceMetaList(
                          'org_holidays',
                          samples,
                        );
                        setModalState(() => scopeFilter = 'org');
                      },
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: merged.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          lang.tr(
                            'No holidays in this filter yet. Tap "Add Holiday" to create your institution calendar.',
                            'এই ফিল্টারে কোনো ছুটি নেই। "ছুটি যোগ করুন" চেপে আপনার প্রতিষ্ঠানের ছুটি যুক্ত করুন।',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: merged.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final h = merged[idx];
                          final isLongWeekend =
                              h.date.weekday == DateTime.thursday ||
                              h.date.weekday == DateTime.sunday;
                          final tileColor =
                              h.isCustom ? AppTheme.accentGold : primary;
                          final daysNote = h.days > 1
                              ? ' • ${BnFormatters.number(h.days, isBn: bn)} ${lang.tr('days', 'দিন')}'
                              : '';

                          return ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  tileColor.withValues(alpha: 0.14),
                              child: Text(
                                BnFormatters.number(h.date.day, isBn: bn),
                                style: TextStyle(
                                  color: tileColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text(
                              h.title,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${BnFormatters.date(h.date, isBn: bn)} • ${h.category}$daysNote',
                            ),
                            trailing: h.isCustom
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: lang.tr('Edit', 'সম্পাদনা'),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () => showHolidayForm(
                                          ctx: context,
                                          setModalState: setModalState,
                                          existing: h.raw,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: lang.tr('Delete', 'মুছুন'),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () async {
                                          final updated = customOrgList
                                              .where((e) => e['id'] != h.id)
                                              .toList();
                                          await viewModel.saveServiceMetaList(
                                            'org_holidays',
                                            updated,
                                          );
                                          setModalState(() {});
                                        },
                                      ),
                                    ],
                                  )
                                : (isLongWeekend
                                    ? Chip(
                                        backgroundColor: AppTheme.accentGold
                                            .withValues(alpha: 0.18),
                                        label: Text(
                                          lang.tr('3-Day', 'টানা ৩ দিন'),
                                          style:
                                              const TextStyle(fontSize: 11),
                                        ),
                                      )
                                    : null),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Opens Tour TA/DA Calculator with PDF export.
void openTaDaCalculatorSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  final profile = viewModel.profile;
  final distCtrl = TextEditingController(text: '250');
  final daysCtrl = TextEditingController(text: '3');
  final hotelCtrl = TextEditingController(text: '4000');
  var isCityCorp = true;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (context, setModalState) {
        final dist = double.tryParse(distCtrl.text.trim()) ?? 0;
        final days = int.tryParse(daysCtrl.text.trim()) ?? 1;
        final hotel = double.tryParse(hotelCtrl.text.trim()) ?? 0;
        final res = ServiceCalculator.calculateTaDa(
          payGrade: profile.payGrade,
          distanceKm: dist,
          haltDays: days,
          isCityCorp: isCityCorp,
          hotelExpense: hotel,
        );
        final primary = Theme.of(context).colorScheme.primary;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  lang.tr('TA/DA Tour Bill Calculator', 'টিএ/ডিএ ও ভ্রমণ বিল ক্যালকুলেটর'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: distCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr('Distance (km)', 'দূরত্ব (কিমি)'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: daysCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(() {}),
                        decoration: InputDecoration(
                          labelText: lang.tr('Tour Days', 'ভ্রমণ দিন'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hotelCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    labelText: lang.tr('Hotel Stay Expense (৳)', 'আবাসন/হোটেল খরচ (৳)'),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isCityCorp,
                  title: Text(lang.tr('City Corporation / Expensive City (+25% DA)', 'সিটি কর্পোরেশন এলাকা (+২৫% ডিএ)')),
                  onChanged: (v) => setModalState(() => isCityCorp = v),
                ),
                Card(
                  color: primary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _kvRow(lang.tr('Daily Allowance Rate', 'দৈনিক ভাতা হার'), BnFormatters.taka(res.dailyAllowanceRate, isBn: bn)),
                        _kvRow(lang.tr('Total DA', 'মোট দৈনিক ভাতা'), BnFormatters.taka(res.totalDailyAllowance, isBn: bn)),
                        _kvRow(lang.tr('Travel Mileage (TA)', 'ভ্রমণ ভাতা (TA)'), BnFormatters.taka(res.travelAllowance, isBn: bn)),
                        _kvRow(lang.tr('Admissible Hotel Claim', 'প্রাপ্য আবাসন ভাতা'), BnFormatters.taka(res.hotelClaim, isBn: bn)),
                        const Divider(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr('Total Claimable TA/DA', 'সর্বমোট দাবিযোগ্য বিল'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              BnFormatters.taka(res.totalClaim, isBn: bn),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: Text(lang.tr('Download TA/DA Bill (PDF)', 'TA/DA বিল (PDF) ডাউনলোড')),
                  onPressed: () async {
                    final bytes = await PayslipPdfService.buildTaDaBillPdf(
                      profile: profile,
                      distanceKm: dist,
                      haltDays: days,
                      isCityCorp: isCityCorp,
                      daRate: res.dailyAllowanceRate,
                      totalDa: res.totalDailyAllowance,
                      travelTa: res.travelAllowance,
                      hotelClaim: res.hotelClaim,
                      totalClaim: res.totalClaim,
                    );
                    await Printing.sharePdf(
                      bytes: bytes,
                      filename: 'tada_tour_bill.pdf',
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Opens Service Document Vault backed by LocalStorage & native gallery picker.
void openDocumentVaultSheet({
  required BuildContext context,
  required EmployeeViewModel viewModel,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (context, setModalState) {
        final docs = viewModel.getServiceMetaList('docs');
        final primary = Theme.of(context).colorScheme.primary;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      lang.tr('Service Document Vault', 'সার্ভিস ডকুমেন্ট ভল্ট'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                    label: Text(lang.tr('Add Doc', 'যোগ করুন')),
                    onPressed: () async {
                      final b64 = await AppUpdateService.pickProfileImageBase64();
                      if (b64 == null || !context.mounted) return;
                      final titleCtrl = TextEditingController();
                      final category = ValueNotifier<String>('Appointment Letter');
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: Text(lang.tr('Save Document', 'ডকুমেন্ট সংরক্ষণ')),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: titleCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr('Document Title', 'ডকুমেন্টের নাম'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              ValueListenableBuilder<String>(
                                valueListenable: category,
                                builder: (_, val, _) => DropdownButtonFormField<String>(
                                  initialValue: val,
                                  items: const [
                                    DropdownMenuItem(value: 'Appointment Letter', child: Text('Appointment Letter / নিয়োগপত্র')),
                                    DropdownMenuItem(value: 'NID / Passport', child: Text('NID / Passport')),
                                    DropdownMenuItem(value: 'TIN Certificate', child: Text('TIN / Tax Cert')),
                                    DropdownMenuItem(value: 'Service Book', child: Text('Service Book / সার্ভিস বই')),
                                    DropdownMenuItem(value: 'Other', child: Text('Other / অন্যান্য')),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) category.value = v;
                                  },
                                ),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx, false),
                              child: Text(lang.tr('Cancel', 'বাতিল')),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dCtx, true),
                              child: Text(lang.tr('Save', 'সংরক্ষণ')),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true) {
                        await viewModel.saveServiceMetaList('docs', [
                          {
                            'id': 'doc_${DateTime.now().millisecondsSinceEpoch}',
                            'title': titleCtrl.text.trim().isEmpty
                                ? category.value
                                : titleCtrl.text.trim(),
                            'category': category.value,
                            'imageBase64': b64,
                            'addedAt': DateTime.now().toIso8601String(),
                          },
                          ...docs,
                        ]);
                        setModalState(() {});
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (docs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    lang.tr(
                      'No documents saved yet. Tap "Add Doc" to store NID, TIN, Appointment Letter, or Service Book scans.',
                      'কোনো ডকুমেন্ট সংরক্ষণ করা নেই। নিয়োগপত্র, NID, TIN বা সার্ভিস বইয়ের ছবি জমা রাখতে "যোগ করুন" চাপুন।',
                    ),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final d = docs[i];
                      final rawB64 = d['imageBase64'] as String? ?? '';
                      return ListTile(
                        leading: Icon(Icons.folder_shared_rounded, color: primary),
                        title: Text(d['title'] as String? ?? 'Document'),
                        subtitle: Text(
                          '${d['category'] ?? ''} • ${BnFormatters.date(DateTime.tryParse(d['addedAt'] as String? ?? '') ?? DateTime.now(), isBn: bn)}',
                        ),
                        onTap: rawB64.isEmpty
                            ? null
                            : () {
                                final bytes = base64Decode(rawB64);
                                showDialog<void>(
                                  context: context,
                                  builder: (pCtx) => Dialog(
                                    child: InteractiveViewer(
                                      child: Image.memory(bytes),
                                    ),
                                  ),
                                );
                              },
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            await viewModel.saveServiceMetaList(
                              'docs',
                              docs.where((x) => x['id'] != d['id']).toList(),
                            );
                            setModalState(() {});
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

Widget _kvTile(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5))),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

Widget _kvRow(String label, String value) => _kvTile(label, value);

/// Opens full lifetime & remaining Recreation Leave (শ্রান্তি বিনোদন ছুটি)
/// schedule up to PRL start date with exact dates for each 3-year cycle.
void openRecreationScheduleSheet({
  required BuildContext context,
  required EmployeeProfile profile,
  required LanguageController lang,
}) {
  final bn = lang.isBn;
  final schedule = ServiceCalculator.calculateUpcomingRecreationCycles(profile);
  final ret = ServiceCalculator.calculateRetirement(profile);
  final primary = Theme.of(context).colorScheme.primary;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            lang.tr(
              'Remaining Recreation Leave Schedule',
              'বাকি শ্রান্তি বিনোদন ছুটির পূর্ণাঙ্গ তালিকা',
            ),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            '${lang.tr('PRL Cutoff', 'পিআরএল শুরু')}: ${BnFormatters.date(ret.prlStartDate, isBn: bn)} • '
            '${lang.tr('Remaining', 'অবশিষ্ট')}: ${BnFormatters.number(schedule.remainingCount, isBn: bn)} ${lang.tr('cycles', 'টি')}',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: primary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      BnFormatters.number(schedule.remainingCount, isBn: bn),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    Text(
                      lang.tr('Remaining', 'ভবিষ্যতে পাবেন'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      BnFormatters.number(schedule.completedCount, isBn: bn),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      lang.tr('Completed', 'সম্পন্ন চক্র'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (schedule.cycles.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                lang.tr(
                  'No remaining 3-year recreation leave cycles before PRL date.',
                  'পিআরএল শুরুর আগে আর কোনো ৩ বছরের শ্রান্তি বিনোদন চক্র বাকি নেই।',
                ),
                textAlign: TextAlign.center,
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: schedule.cycles.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final c = schedule.cycles[i];
                  final chipColor = c.isCompleted
                      ? Colors.grey
                      : (c.isNext ? primary : AppTheme.accentGold);
                  final statusText = c.isCompleted
                      ? lang.tr('Completed', 'সম্পন্ন')
                      : (c.isNext
                          ? lang.tr('Next Due', 'পরবর্তী')
                          : lang.tr('Upcoming', 'আসন্ন'));
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: chipColor.withValues(alpha: 0.14),
                      child: Text(
                        BnFormatters.number(c.cycleNumber, isBn: bn),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: chipColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(
                      BnFormatters.date(c.eligibleDate, isBn: bn),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        decoration:
                            c.isCompleted ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(
                      c.isCompleted
                          ? lang.tr('3-Year cycle elapsed', '৩ বছর মেয়াদ পূর্ণ হয়েছে')
                          : '${lang.tr('In', 'বাকি')} ${BnFormatters.number(c.daysRemaining, isBn: bn)} ${lang.tr('days', 'দিন')}',
                    ),
                    trailing: Chip(
                      backgroundColor: chipColor.withValues(alpha: 0.14),
                      label: Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: chipColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );
}
