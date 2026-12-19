import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/data/services/payslip_pdf_service.dart';
import 'package:employeer_app/domain/models/employee_profile.dart';
import 'package:employeer_app/domain/models/leave_record.dart';
import 'package:employeer_app/domain/use_cases/service_calculator.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/bn_formatters.dart';
import 'package:employeer_app/ui/features/dashboard/view_models/employee_view_model.dart';
import 'package:employeer_app/ui/features/leaves/widgets/recreation_leave_timeline_sheet.dart';
import 'package:employeer_app/ui/features/tools/widgets/holiday_calendar_sheet.dart';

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
            lang.tr(
              'Eid-ul-Fitr / Festival 1 (100%)',
              'ঈদুল ফিতর / উৎসব বোনাস-১ (১০০%)',
            ),
            BnFormatters.taka(b.eidBonusEach, isBn: bn),
          ),
          _kvTile(
            lang.tr(
              'Eid-ul-Adha / Festival 2 (100%)',
              'ঈদুল আজহা / উৎসব বোনাস-২ (১০০%)',
            ),
            BnFormatters.taka(b.eidBonusEach, isBn: bn),
          ),
          _kvTile(
            lang.tr(
              'Boishakhi Allowance (20%)',
              'বাংলা নববর্ষ / বৈশাখী ভাতা (২০%)',
            ),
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
                      lang.tr(
                        'Jul 2027 Projected Total',
                        'জুলাই ২০২৭ পরবর্তী বাৎসরিক বোনাস',
                      ),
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
  final bankCtrl = TextEditingController(
    text: savedTin['bank'] as String? ?? '',
  );
  final acctCtrl = TextEditingController(
    text: savedTin['account'] as String? ?? '',
  );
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
                          lang.tr(
                            'e-TIN & Bank EFT Details',
                            'e-TIN ও বেতন ব্যাংক EFT তথ্য',
                          ),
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
                                  labelText: lang.tr(
                                    'e-TIN Number',
                                    'e-TIN নম্বর',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: ddoCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr(
                                    'DDO / Office Code',
                                    'অফিস/DDO কোড',
                                  ),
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
                                  labelText: lang.tr(
                                    'Bank & Branch',
                                    'ব্যাংক ও শাখা',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: acctCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr(
                                    'Account No.',
                                    'অ্যাকাউন্ট নম্বর',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            lang.tr(
                              'Save TIN & EFT Info',
                              'TIN ও ব্যাংক তথ্য সেভ করুন',
                            ),
                          ),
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
                                  lang.tr(
                                    'TIN & EFT saved',
                                    'TIN ও ব্যাংক তথ্য সংরক্ষিত হয়েছে',
                                  ),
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
                              title: Text(
                                lang.tr(
                                  'Add Career Event',
                                  'প্রমোশন / ধাপ যোগ',
                                ),
                              ),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    controller: titleCtrl,
                                    decoration: InputDecoration(
                                      labelText: lang.tr(
                                        'Event (e.g. Promotion)',
                                        'ধাপ (যেমন: পদোন্নতি)',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: detailCtrl,
                                    decoration: InputDecoration(
                                      labelText: lang.tr(
                                        'Details / Order No.',
                                        'বিবরণ / আদেশ নম্বর',
                                      ),
                                    ),
                                  ),
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(lang.tr('Date', 'তারিখ')),
                                    subtitle: Text(
                                      BnFormatters.date(eventDate, isBn: bn),
                                    ),
                                    trailing: const Icon(
                                      Icons.calendar_today_outlined,
                                    ),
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
                                      'id':
                                          'evt_${DateTime.now().millisecondsSinceEpoch}',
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
                          await viewModel.saveServiceMetaList('career', [
                            ...customEvents,
                            added,
                          ]);
                          setModalState(() {});
                        }
                      },
                    ),
                  ],
                ),
                for (final ev in customEvents)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.star_rounded,
                      color: AppTheme.accentGold,
                    ),
                    title: Text(ev['title'] as String? ?? ''),
                    subtitle: Text(
                      '${BnFormatters.date(DateTime.tryParse(ev['date'] as String? ?? '') ?? DateTime.now(), isBn: bn)} • ${ev['detail'] ?? ''}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () async {
                        await viewModel.saveServiceMetaList(
                          'career',
                          customEvents
                              .where((e) => e['id'] != ev['id'])
                              .toList(),
                        );
                        setModalState(() {});
                      },
                    ),
                  ),
                for (final m in autoMilestones)
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.timeline_rounded,
                      color: primary,
                      size: 20,
                    ),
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
  showHolidayCalendarSheet(context: context, viewModel: viewModel, lang: lang);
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
                  lang.tr(
                    'TA/DA Tour Bill Calculator',
                    'টিএ/ডিএ ও ভ্রমণ বিল ক্যালকুলেটর',
                  ),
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
                    labelText: lang.tr(
                      'Hotel Stay Expense (৳)',
                      'আবাসন/হোটেল খরচ (৳)',
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isCityCorp,
                  title: Text(
                    lang.tr(
                      'City Corporation / Expensive City (+25% DA)',
                      'সিটি কর্পোরেশন এলাকা (+২৫% ডিএ)',
                    ),
                  ),
                  onChanged: (v) => setModalState(() => isCityCorp = v),
                ),
                Card(
                  color: primary.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _kvRow(
                          lang.tr('Daily Allowance Rate', 'দৈনিক ভাতা হার'),
                          BnFormatters.taka(res.dailyAllowanceRate, isBn: bn),
                        ),
                        _kvRow(
                          lang.tr('Total DA', 'মোট দৈনিক ভাতা'),
                          BnFormatters.taka(res.totalDailyAllowance, isBn: bn),
                        ),
                        _kvRow(
                          lang.tr('Travel Mileage (TA)', 'ভ্রমণ ভাতা (TA)'),
                          BnFormatters.taka(res.travelAllowance, isBn: bn),
                        ),
                        _kvRow(
                          lang.tr(
                            'Admissible Hotel Claim',
                            'প্রাপ্য আবাসন ভাতা',
                          ),
                          BnFormatters.taka(res.hotelClaim, isBn: bn),
                        ),
                        const Divider(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              lang.tr(
                                'Total Claimable TA/DA',
                                'সর্বমোট দাবিযোগ্য বিল',
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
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
                  label: Text(
                    lang.tr(
                      'Download TA/DA Bill (PDF)',
                      'TA/DA বিল (PDF) ডাউনলোড',
                    ),
                  ),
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
                      lang.tr(
                        'Service Document Vault',
                        'সার্ভিস ডকুমেন্ট ভল্ট',
                      ),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 18,
                    ),
                    label: Text(lang.tr('Add Doc', 'যোগ করুন')),
                    onPressed: () async {
                      final b64 =
                          await AppUpdateService.pickProfileImageBase64();
                      if (b64 == null || !context.mounted) return;
                      final titleCtrl = TextEditingController();
                      final category = ValueNotifier<String>(
                        'Appointment Letter',
                      );
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          title: Text(
                            lang.tr('Save Document', 'ডকুমেন্ট সংরক্ষণ'),
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextField(
                                controller: titleCtrl,
                                decoration: InputDecoration(
                                  labelText: lang.tr(
                                    'Document Title',
                                    'ডকুমেন্টের নাম',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              ValueListenableBuilder<String>(
                                valueListenable: category,
                                builder: (_, val, _) =>
                                    DropdownButtonFormField<String>(
                                      initialValue: val,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'Appointment Letter',
                                          child: Text(
                                            'Appointment Letter / নিয়োগপত্র',
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'NID / Passport',
                                          child: Text('NID / Passport'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'TIN Certificate',
                                          child: Text('TIN / Tax Cert'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Service Book',
                                          child: Text(
                                            'Service Book / সার্ভিস বই',
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'Other',
                                          child: Text('Other / অন্যান্য'),
                                        ),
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
                            'id':
                                'doc_${DateTime.now().millisecondsSinceEpoch}',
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
                        leading: Icon(
                          Icons.folder_shared_rounded,
                          color: primary,
                        ),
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
  List<LeaveRecord> leaves = const [],
}) {
  showRecreationScheduleTimelineSheet(
    context: context,
    profile: profile,
    lang: lang,
    leaves: leaves,
  );
}
