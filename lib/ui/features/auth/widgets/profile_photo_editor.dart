import 'dart:convert';
import 'package:flutter/material.dart';

import 'package:employeer_app/data/services/app_update_service.dart';
import 'package:employeer_app/ui/core/app_strings.dart';
import 'package:employeer_app/ui/core/app_theme.dart';
import 'package:employeer_app/ui/core/widgets/profile_avatar.dart';
import 'package:employeer_app/ui/core/widgets/profile_image_crop_dialog.dart';
import 'package:employeer_app/ui/core/widgets/shared_ui.dart';

class ProfilePhotoEditor extends StatelessWidget {
  const ProfilePhotoEditor({
    super.key,
    required this.fullName,
    required this.designation,
    required this.organization,
    required this.photoBase64,
    required this.lang,
    required this.onPhotoChanged,
  });

  final String fullName;
  final String designation;
  final String organization;
  final String? photoBase64;
  final LanguageController lang;
  final ValueChanged<String?> onPhotoChanged;

  bool get _hasPhoto => photoBase64 != null && photoBase64!.isNotEmpty;

  Future<void> _pickAndCrop(BuildContext context) async {
    final picked = await AppUpdateService.pickProfileImageBase64();
    if (picked == null || !context.mounted) return;
    final bytes = base64Decode(picked);
    final cropped = await showProfileImageCropDialog(
      context,
      imageBytes: bytes,
      lang: lang,
    );
    if (cropped != null) {
      onPhotoChanged(cropped);
    }
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final confirmed = await ConfirmationBottomSheet.show(
      context: context,
      title: lang.tr('Remove Profile Photo?', 'প্রোফাইল ছবি মুছে ফেলবেন?'),
      message: lang.tr(
        'Your dashboard avatar will fall back to your initials until you upload a new photo.',
        'নতুন ছবি যোগ না করা পর্যন্ত ড্যাশবোর্ডে আপনার নামের আদ্যক্ষর দেখানো হবে।',
      ),
      confirmLabel: lang.tr('Remove Photo', 'ছবি মুছুন'),
      cancelLabel: lang.tr('Keep Photo', 'রাখুন'),
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed) {
      onPhotoChanged(null);
    }
  }

  Future<void> _openActionSheet(BuildContext context) async {
    final tokens = context.tokens;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              lang.tr('Profile Photo Options', 'প্রোফাইল ছবি অপশন'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: CircleAvatar(
                backgroundColor: tokens.softTint,
                child: Icon(Icons.photo_camera_outlined, color: tokens.primary),
              ),
              title: Text(
                _hasPhoto
                    ? lang.tr('Replace & Crop Photo', 'নতুন ছবি বাছাই ও ক্রপ')
                    : lang.tr('Choose & Crop Photo', 'ছবি বাছাই ও ক্রপ'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                lang.tr(
                  'Pick an image from your gallery and adjust square crop',
                  'গ্যালারি থেকে ছবি বাছাই করে সুন্দরভাবে ক্রপ করুন',
                ),
              ),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                _pickAndCrop(context);
              },
            ),
            if (_hasPhoto) ...[
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: CircleAvatar(
                  backgroundColor: tokens.errorSoft,
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: tokens.error,
                  ),
                ),
                title: Text(
                  lang.tr('Remove Current Photo', 'বর্তমান ছবি মুছুন'),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: tokens.error,
                  ),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  _confirmRemove(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final displayName = fullName.trim().isEmpty
        ? lang.tr('Employee Profile', 'কর্মচারী প্রোফাইল')
        : fullName.trim();
    final meta = [
      if (designation.trim().isNotEmpty) designation.trim(),
      if (organization.trim().isNotEmpty) organization.trim(),
    ].join(' • ');

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => _openActionSheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tokens.primary.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                  child: ProfileAvatar(
                    fullName: displayName,
                    photoBase64: photoBase64,
                    radius: 34,
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: tokens.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.surface, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => _pickAndCrop(context),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined, size: 16),
                      label: Text(
                        _hasPhoto
                            ? lang.tr('Replace Photo', 'ছবি পরিবর্তন')
                            : lang.tr('Choose & Crop', 'ছবি বাছাই ও ক্রপ'),
                      ),
                    ),
                    if (_hasPhoto)
                      TextButton(
                        onPressed: () => _confirmRemove(context),
                        style: TextButton.styleFrom(
                          foregroundColor: tokens.error,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                        ),
                        child: Text(lang.tr('Remove', 'মুছুন')),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
