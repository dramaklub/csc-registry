import 'package:flutter/material.dart';

import '../appointment_repository.dart';
import 'clinic_theme.dart';

/// Keeps the avatar lookup stable while a live room rebuilds.
class ParticipantAvatar extends StatefulWidget {
  const ParticipantAvatar({
    super.key,
    required this.name,
    this.repository,
    this.id,
    this.url,
    this.radius = 20,
  });
  final String name;
  final AppointmentRepository? repository;
  final String? id, url;
  final double radius;
  @override
  State<ParticipantAvatar> createState() => _ParticipantAvatarState();
}

class _ParticipantAvatarState extends State<ParticipantAvatar> {
  Future<String?>? lookup() {
    final id = widget.id;
    final repository = widget.repository;
    return id == null || repository == null
        ? null
        : Future.sync(() => repository.loadPhotoUrl(id));
  }

  late Future<String?>? photo = lookup();
  @override
  void didUpdateWidget(ParticipantAvatar old) {
    super.didUpdateWidget(old);
    if (widget.id != old.id || widget.repository != old.repository) {
      photo = lookup();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    key: ValueKey(widget.id),
    future: photo,
    builder: (context, snapshot) {
      final url = (widget.url ?? snapshot.data ?? '').trim();
      final initials = widget.name
          .trim()
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .take(2)
          .map((word) => word.characters.first.toUpperCase())
          .join();
      final c = ClinicColors.of(context);
      return CircleAvatar(
        radius: widget.radius,
        backgroundColor: c.isDark ? c.surfaceElevated : const Color(0xffeee7f5),
        foregroundColor: c.isDark ? c.accent : const Color(0xff594080),
        foregroundImage: url.isEmpty ? null : NetworkImage(url),
        onForegroundImageError: url.isEmpty ? null : (_, _) {},
        child: initials.isEmpty
            ? const Icon(Icons.person_outline)
            : Text(
                initials,
                style: TextStyle(
                  fontSize: widget.radius * .8,
                  fontWeight: FontWeight.w700,
                ),
              ),
      );
    },
  );
}
