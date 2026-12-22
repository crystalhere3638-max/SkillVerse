import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/utils/time_ago.dart';
import '../../../data/services/firestore_story_service.dart';

class StoryViewerScreen extends StatefulWidget {
  final List<Story> stories;
  final int initialIndex;
  const StoryViewerScreen({super.key, required this.stories, this.initialIndex = 0});

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  VideoPlayerController? _vc;
  int _index = 0;
  bool _loading = true;
  bool _failed = false;
  bool _held = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _anim = AnimationController(vsync: this);
    _anim.addStatusListener((s) {
      if (s == AnimationStatus.completed) _next();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _anim.dispose();
    _vc?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final idx = _index;
    final old = _vc;
    setState(() {
      _vc = null;
      _loading = true;
      _failed = false;
    });
    _anim.stop();
    _anim.value = 0;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    final story = widget.stories[idx];
    if (story.isVideo) {
      final c = VideoPlayerController.networkUrl(Uri.parse(story.mediaUrl));
      try {
        await c.initialize();
        await c.setLooping(false);
        if (!mounted || idx != _index) {
          c.dispose();
          return;
        }
        _vc = c;
        final d = c.value.duration;
        _anim.duration = d.inMilliseconds < 500 ? const Duration(seconds: 5) : d;
        setState(() => _loading = false);
        if (!_held) {
          c.play();
          _anim.forward();
        }
      } catch (_) {
        c.dispose();
        if (mounted && idx == _index) {
          setState(() {
            _loading = false;
            _failed = true;
          });
        }
      }
    } else {
      try {
        await precacheImage(NetworkImage(story.mediaUrl), context);
      } catch (_) {}
      if (!mounted || idx != _index) return;
      _anim.duration = const Duration(seconds: 5);
      setState(() => _loading = false);
      if (!_held) _anim.forward();
    }
  }

  void _next() {
    if (_index < widget.stories.length - 1) {
      _index++;
      _load();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _prev() {
    if (_index > 0) _index--;
    _load();
  }

  void _hold(bool on) {
    _held = on;
    if (on) {
      _anim.stop();
      _vc?.pause();
    } else if (!_loading && !_failed) {
      _vc?.play();
      _anim.forward();
    }
  }
    Widget _media(Story story) {
    if (_failed) {
      return const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 44));
    }
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Colors.white54, strokeWidth: 2.5));
    }
    if (story.isVideo) {
      final c = _vc;
      if (c == null) return const SizedBox.shrink();
      return Center(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)));
    }
    return Center(
      child: Image.network(
        story.mediaUrl,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 44),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final w = MediaQuery.of(context).size.width;
          if (d.globalPosition.dx < w / 3) {
            _prev();
          } else {
            _next();
          }
        },
        onLongPressStart: (_) => _hold(true),
        onLongPressEnd: (_) => _hold(false),
                child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(child: _media(story)),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 150,
              child: IgnorePointer(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black54, Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _anim,
                      builder: (_, __) => Row(
                        children: [
                          for (var i = 0; i < widget.stories.length; i++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 2),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: LinearProgressIndicator(
                                    value: i < _index ? 1 : (i == _index ? _anim.value : 0),
                                    minHeight: 3,
                                    backgroundColor: Colors.white24,
                                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              '${story.authorName} · ${timeAgo(story.createdAt)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
