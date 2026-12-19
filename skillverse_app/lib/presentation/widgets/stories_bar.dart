import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/services/firestore_story_service.dart';
import '../screens/stories/add_story_screen.dart';
import '../screens/stories/story_viewer_screen.dart';

class StoriesBar extends StatelessWidget {
  const StoriesBar({super.key});

  void _openAdd(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddStoryScreen()));
  }

  void _openViewer(BuildContext context, List<Story> newestFirst) {
    final ordered = newestFirst.reversed.toList();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => StoryViewerScreen(stories: ordered)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return SizedBox(
      height: 96,
      child: StreamBuilder<List<Story>>(
        stream: FirestoreStoryService().watchRecent(),
        builder: (context, snap) {
          final all = snap.data ?? const <Story>[];
          final byAuthor = <String, List<Story>>{};
          for (final s in all) {
            byAuthor.putIfAbsent(s.authorId, () => []).add(s);
          }
          final mine = myUid == null ? null : byAuthor[myUid];
          final others = byAuthor.keys.where((id) => id != myUid).toList();
          return ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _Bubble(
                label: 'Your story',
                uid: myUid,
                hasStory: mine != null,
                onTap: () => mine != null ? _openViewer(context, mine) : _openAdd(context),
                onPlus: () => _openAdd(context),
              ),
              for (final id in others)
                _Bubble(
                  label: byAuthor[id]!.first.authorName,
                  uid: id,
                  hasStory: true,
                  onTap: () => _openViewer(context, byAuthor[id]!),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String label;
  final String? uid;
  final bool hasStory;
  final VoidCallback onTap;
  final VoidCallback? onPlus;
  const _Bubble({
    required this.label,
    required this.uid,
    required this.hasStory,
    required this.onTap,
    this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 68,
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: hasStory ? AppColors.primary : AppColors.divider, width: 2),
                    ),
                    child: SizedBox(
                      width: 53,
                      height: 53,
                      child: ClipOval(child: _Avatar(uid: uid, initialFrom: label)),
                    ),
                  ),
                  if (onPlus != null)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: GestureDetector(
                        onTap: onPlus,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.add, size: 14, color: Colors.black),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  final String? uid;
  final String initialFrom;
  const _Avatar({required this.uid, required this.initialFrom});

  @override
  Widget build(BuildContext context) {
    final initial = Container(
      color: AppColors.primary,
      alignment: Alignment.center,
      child: Text(
        initialFrom.isNotEmpty ? initialFrom[0].toUpperCase() : '?',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.black),
      ),
    );
    if (uid == null || uid!.isEmpty) return initial;
    return StreamBuilder(
      stream: FirebaseFirestore.instance.collection('publicProfiles').doc(uid).snapshots(),
      builder: (context, snap) {
        final pub = snap.data?.data()?['photoUrl'];
        if (pub is String && pub.isNotEmpty) {
          return Image.network(
            pub,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => initial,
          );
        }
        return initial;
      },
    );
  }
}
