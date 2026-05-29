import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/group_model.dart';
import '../models/prayer_model.dart';

class GroupService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  CollectionReference get _groups => _db.collection('groups');

  CollectionReference _groupPrayerCollection(String groupId) =>
      _groups.doc(groupId).collection('prayers');

  Future<Group> createGroup({required String ownerId, required String name, List<String>? members}) async {
    final now = DateTime.now();
    final id = _uuid.v4();
    final group = Group(id: id, name: name, ownerId: ownerId, members: (members ?? [])..add(ownerId), createdAt: now);
    await _groups.doc(id).set(group.toFirestore());
    return group;
  }

  Stream<List<Group>> watchMyGroups(String userId) {
    return _groups.where('members', arrayContains: userId).orderBy('createdAt', descending: true).snapshots()
      .map((snap) => snap.docs.map((d) => Group.fromFirestore(d)).toList());
  }

  Stream<List<Prayer>> watchGroupPrayers(String groupId) {
    return _groupPrayerCollection(groupId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Prayer.fromFirestore(d)).toList());
  }

  Future<void> addMember(String groupId, String userId) async {
    await _groups.doc(groupId).update({'members': FieldValue.arrayUnion([userId])});
  }

  Future<void> removeMember(String groupId, String userId) async {
    await _groups.doc(groupId).update({'members': FieldValue.arrayRemove([userId])});
  }
}
