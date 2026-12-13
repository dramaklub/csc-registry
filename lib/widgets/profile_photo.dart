import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../clinic_client.dart';
import 'clinic_feedback.dart';
import 'clinic_theme.dart';

class ProfilePhoto extends StatefulWidget {
  const ProfilePhoto({
    super.key,
    required this.initials,
    required this.url,
    required this.editable,
  });
  final String initials;
  final String? url;
  final bool editable;

  @override
  State<ProfilePhoto> createState() => _ProfilePhotoState();
}

class _ProfilePhotoState extends State<ProfilePhoto> {
  String? saved;
  Uint8List? preview;
  bool busy = false;

  Future<void> pick() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 88,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        if (mounted) showClinicToast(context, 'Choose a photo under 5 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => preview = bytes);
      final result = await db.functions.invoke(
        'profile-photo',
        body: bytes,
        headers: {'Content-Type': 'application/octet-stream'},
      );
      if (!mounted) return;
      saved = result.data['photo_url'] as String;
      showClinicToast(
        context,
        'Profile photo updated.',
        kind: ToastKind.success,
      );
    } on FunctionException catch (error) {
      final details = error.details;
      if (mounted) {
        showClinicToast(
          context,
          details is Map && details['error'] is String
              ? details['error']
              : 'Photo upload unavailable. Please retry.',
        );
      }
    } catch (_) {
      if (mounted) {
        showClinicToast(
          context,
          'Could not upload your photo. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          preview = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final url = saved ?? widget.url;
    final ImageProvider? image = preview != null
        ? MemoryImage(preview!)
        : url == null
        ? null
        : NetworkImage(url);
    return Stack(
      alignment: Alignment.center,
      children: [
        CircleAvatar(
          radius: 78,
          backgroundColor: c.accent,
          foregroundImage: image,
          onForegroundImageError: image == null ? null : (_, _) {},
          child: Text(
            widget.initials,
            style: TextStyle(
              color: c.onAccent,
              fontSize: 36,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (preview != null)
          const CircularProgressIndicator(
            semanticsLabel: 'Uploading profile photo',
          ),
        if (widget.editable)
          Positioned(
            right: 0,
            bottom: 0,
            child: IconButton.filledTonal(
              tooltip: 'Change profile photo',
              onPressed: busy ? null : pick,
              icon: const Icon(Icons.photo_camera_outlined),
            ),
          ),
      ],
    );
  }
}
