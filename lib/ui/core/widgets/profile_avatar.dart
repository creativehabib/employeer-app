import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.fullName,
    this.photoBase64,
    this.radius = 24,
    this.backgroundColor,
    this.foregroundColor,
    this.fallbackIcon,
  });

  final String fullName;
  final String? photoBase64;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? fallbackIcon;

  Uint8List? _decodePhoto() {
    if (photoBase64 == null || photoBase64!.isEmpty) return null;
    try {
      return base64Decode(photoBase64!);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decodePhoto();
    final primary = Theme.of(context).colorScheme.primary;
    final bg = backgroundColor ?? primary.withValues(alpha: 0.14);
    final fg = foregroundColor ?? primary;

    if (bytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        backgroundImage: MemoryImage(bytes),
      );
    }

    if (fallbackIcon != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        child: Icon(fallbackIcon, color: fg, size: radius),
      );
    }

    final initial = fullName.trim().isNotEmpty
        ? fullName.trim().characters.first.toUpperCase()
        : 'E';
    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: radius * 0.82,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }
}
