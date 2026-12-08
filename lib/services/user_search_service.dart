// lib/services/user_search_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserSearchService {
  UserSearchService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _firebaseAuth;

  Future<List<Map<String, dynamic>>> searchByUsername(String username) async {
    final String query = username.trim().toLowerCase();

    if (query.length < 3) {
      return <Map<String, dynamic>>[];
    }

    final String? currentUserId = _firebaseAuth.currentUser?.uid;

    if (currentUserId == null) {
      throw StateError('You must be logged in to search for readers.');
    }

    // Lekérjük az összes publikus felhasználót, és kliens oldalon szűrünk
    // (mivel a Firestore nem támogatja a "contains" szűrést)
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestore
        .collection('users')
        .where('accountVisibility', isEqualTo: 'public')
        .limit(100) // Biztonsági limit, hogy ne töltsünk le túl sokat
        .get();

    return snapshot.docs
        .where((doc) => doc.id != currentUserId) // Ne találja meg önmagát
        .map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'username': data['username'] as String? ?? '',
            'profileImage': data['profileImage'] as String? ?? '',
          };
        })
        .where((user) {
          // Kliensoldali szűrés: a felhasználónév tartalmazza-e a keresett szöveget
          final String docUsername = (user['username'] as String).toLowerCase();
          return docUsername.contains(query);
        })
        .toList();
  }
}