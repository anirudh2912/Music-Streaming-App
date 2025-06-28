import 'package:cloud_firestore/cloud_firestore.dart';

class ArtistStatsService {
  final _db = FirebaseFirestore.instance;

  /// Fetch analytics data for a given artist by their username.
  Future<Map<String, dynamic>?> getArtistAnalytics(String username) async {
    final doc = await _db.collection('artistStats').doc(username).get();
    return doc.data()?['analytics'];
  }

  /// Update a specific analytics type (listeners, saves, shares) for an artist for today.
  Future<void> updateAnalytics(String username, String type,
      {int delta = 1}) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final docRef = _db.collection('artistStats').doc(username);

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      final analytics =
          Map<String, dynamic>.from(snapshot.data()?['analytics'] ?? {});
      final list = List<Map<String, dynamic>>.from(analytics[type] ?? []);
      final idx = list.indexWhere((e) => e['date'] == today);

      if (idx >= 0) {
        print(
            'Before update: type=$type, date=$today, value=${list[idx]['count']}');
        list[idx]['count'] = (list[idx]['count'] ?? 0) + delta;
        print(
            'After update: type=$type, date=$today, value=${list[idx]['count']}');
      } else {
        print('Not present, adding: type=$type, date=$today');
        list.add({'date': today, 'count': delta});
        print('After add: type=$type, date=$today, value=$delta');
      }
      analytics[type] = list;
      transaction.set(
          docRef, {'analytics': analytics}, SetOptions(merge: true));
    });
  }
}
