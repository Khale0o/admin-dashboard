import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_service.dart';

class FirestoreReadService {
  const FirestoreReadService();

  Stream<QuerySnapshot<Map<String, dynamic>>> collectionStream(
    String collection, {
    int limit = 50,
    String? orderBy,
    bool descending = true,
  }) {
    Query<Map<String, dynamic>> query = FirebaseService.firestore.collection(
      collection,
    );

    if (orderBy != null) {
      query = query.orderBy(orderBy, descending: descending);
    }

    return query.limit(limit).snapshots();
  }

  Stream<int> collectionCount(String collection) {
    return FirebaseService.firestore
        .collection(collection)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  Stream<int> filteredCollectionCount(
    String collection,
    bool Function(QueryDocumentSnapshot<Map<String, dynamic>> document) test,
  ) {
    return FirebaseService.firestore.collection(collection).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.where(test).length;
    });
  }
}
