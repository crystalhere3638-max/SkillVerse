import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/video_post_model.dart';
import '../../../providers/post_provider.dart';
import '../../../providers/video_provider.dart';
import '../videos/videos_feed_screen.dart';
import '../../widgets/post_card.dart';

class ProfileTabs extends StatefulWidget {
  final String uid;
  const ProfileTabs({super.key, required this.uid});

  @override
  State<ProfileTabs> createState() => _ProfileTabsState();
}

class _ProfileTabsState extends State<ProfileTabs> {
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<VideoProvider>().init();
    });
  }
  Widget _tabButton(String label, int index) {
    final selected = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? Colors.greenAccent : AppColors.divider,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white54,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(String text) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Text(text, style: const TextStyle(color: Colors.white54)),
      ),
    );
  }

  Widget _reelCard(VideoPost v) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.play_circle_fill, color: Colors.greenAccent, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.caption.isEmpty ? '(no caption)' : v.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  '${v.category}  •  ${v.views} views  •  ${v.likes} likes',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  String _thumbUrl(String url) {
    if (!url.contains('/video/upload/')) return '';
    final noQuery = url.split('?').first;
    final dot = noQuery.lastIndexOf('.');
    final base = dot > noQuery.lastIndexOf('/') ? noQuery.substring(0, dot) : noQuery;
    return '${base.replaceFirst('/video/upload/', '/video/upload/so_0,w_300,h_500,c_fill/')}.jpg';
  }

  Widget _reelTile(VideoPost v) {
    final thumb = _thumbUrl(v.videoUrl);
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: AppColors.surfaceElevated),
        if (thumb.isNotEmpty)
          Image.network(thumb, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox()),
        Positioned(
          left: 6,
          bottom: 6,
          child: Row(
            children: [
              const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 16),
              Text('${v.views}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _reelGrid(List<VideoPost> list) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 2),
      itemCount: list.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        childAspectRatio: 0.62,
      ),
            itemBuilder: (_, i) => GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => VideosFeedScreen(initialVideoId: list[i].id),
          ),
        ),
        child: _reelTile(list[i]),
      ),
    );
  }
  List<Widget> _postsTab(PostProvider posts) {
    final list = posts.postsByAuthorId(widget.uid);
    if (list.isEmpty) return [_empty('No posts yet')];
    return [for (final p in list) PostCard(post: p)];
  }

  List<Widget> _reelsTab(VideoProvider videos) {
    final list = videos.videosByAuthorId(widget.uid);
    if (list.isEmpty) return [_empty('No reels yet')];
        return [_reelGrid(list)];
  }

  List<Widget> _savedTab(PostProvider posts, VideoProvider videos) {
    final savedPosts = posts.savedPosts;
    final savedVideos = videos.savedVideos;
    if (savedPosts.isEmpty && savedVideos.isEmpty) {
      return [_empty('Nothing saved yet')];
    }
    return [
      for (final p in savedPosts) PostCard(post: p),
      for (final v in savedVideos) _reelCard(v),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final posts = context.watch<PostProvider>();
    final videos = context.watch<VideoProvider>();

    List<Widget> content;
    if (_tab == 0) {
      content = _postsTab(posts);
    } else if (_tab == 1) {
      content = _reelsTab(videos);
    } else {
      content = _savedTab(posts, videos);
    }

    return Column(
      children: [
        Row(
          children: [
            _tabButton('Posts', 0),
            _tabButton('Reels', 1),
            _tabButton('Saved', 2),
          ],
        ),
        ...content,
      ],
    );
  }
}
