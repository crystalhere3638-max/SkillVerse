import 'package:cloud_firestore/cloud_firestore.dart';

class Story {
  final String id;
  final String authorId;
  final String authorName;
  final String mediaUrl;
  final bool isVideo;
  final DateTime createdAt;

  const Story({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.mediaUrl,
    required this.isVideo,
    required this.createdAt,
  });
}

class FirestoreStoryService {
  final FirebaseFirestore _db;
  FirestoreStoryService({FirebaseFirestore? firestore}) : _db = firestore ?? FirebaseFirestore.instance;

  Future<void> addStory({
    required String authorId,
    required String authorName,
    required String mediaUrl,
    required bool isVideo,
  }) async {
    await _db.collection('stories').add({
      'authorId': authorId,
      'authorName': authorName,
      'mediaUrl': mediaUrl,
      'isVideo': isVideo,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Story>> watchRecent() {
    final cutoff = Timestamp.fromDate(DateTime.now().subtract(const Duration(hours: 24)));
    return _db
        .collection('stories')
        .where('createdAt', isGreaterThan: cutoff)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      final result = <Story>[];
      for (final doc in snap.docs) {
        final d = doc.data();
        final url = d['mediaUrl'];
        if (url is! String || url.isEmpty) continue;
        final ts = d['createdAt'];
        result.add(Story(
          id: doc.id,
          authorId: (d['authorId'] as String?) ?? '',
          authorName: (d['authorName'] as String?) ?? 'Learner',
          mediaUrl: url,
          isVideo: (d['isVideo'] as bool?) ?? false,
          createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
        ));
      }
      return result;
    });
  }
    Future<void> deleteStory(String id) async {
    await _db.collection('stories').doc(id).delete();
    }
}
