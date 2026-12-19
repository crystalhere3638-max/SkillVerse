import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_compress/video_compress.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/services/firestore_story_service.dart';
import '../../../data/services/storage_upload_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/user_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_snackbar.dart';
import '../auth/login_screen.dart';

class AddStoryScreen extends StatefulWidget {
  const AddStoryScreen({super.key});

  @override
  State<AddStoryScreen> createState() => _AddStoryScreenState();
}

class _AddStoryScreenState extends State<AddStoryScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  double _progress = 0;

  Future<void> _post({required bool video}) async {
    if (_busy) return;
    final auth = context.read<AuthProvider>();
    if (auth.isGuest) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final XFile? picked = video
        ? await _picker.pickVideo(source: ImageSource.gallery)
        : await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() {
      _busy = true;
      _progress = 0;
    });
    try {
      final upload = StorageUploadService();
      var file = File(picked.path);
      if (video) {
        try {
          final info = await VideoCompress.compressVideo(
            picked.path,
            quality: VideoQuality.Res1280x720Quality,
            deleteOrigin: false,
          );
          if (info?.path != null) file = File(info!.path!);
        } catch (_) {}
      } else {
        file = await upload.compressImage(file);
      }
      final url = await upload.uploadFile(
        file: file,
        storagePath: 'stories/$uid',
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      final name = context.read<UserProvider>().profile?.username ?? auth.user?.username ?? 'Learner';
      await FirestoreStoryService().addStory(authorId: uid, authorName: name, mediaUrl: url, isVideo: video);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Story upload failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
    @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        title: const Text('Add Story', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            AppButton(
              label: 'Photo story',
              onPressed: _busy ? null : () => _post(video: false),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: 'Video story',
              onPressed: _busy ? null : () => _post(video: true),
            ),
            const SizedBox(height: 24),
            if (_busy) ...[
              LinearProgressIndicator(
                value: _progress,
                minHeight: 8,
                backgroundColor: AppColors.surface,
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
              const SizedBox(height: 8),
              Text('Uploading... ${(_progress * 100).round()}%',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          ],
        ),
      ),
    );
  }
}
