import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get real-time stream of notifications for current driver
  Stream<List<NotificationModel>> getNotificationsStream() {
    final user = _auth.currentUser;
    print('🔔 NotificationService - Current user ID: ${user?.uid}');
    if (user == null) {
      print('🔔 NotificationService - No user logged in');
      return Stream.value([]);
    }

    print(
      '🔔 NotificationService - Fetching notifications for driver: ${user.uid}',
    );

    // First try to get notifications for current user
    Stream<List<NotificationModel>> currentUserStream = _firestore
        .collection('drivers')
        .doc(user.uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          print(
            '🔔 NotificationService - Found ${snapshot.docs.length} notifications for current driver ${user.uid}',
          );
          return snapshot.docs.map((doc) {
            try {
              return NotificationModel.fromMap(doc.data(), doc.id);
            } catch (e) {
              print('🔔 Error parsing notification ${doc.id}: $e');
              rethrow;
            }
          }).toList();
        });

    // TEMPORARY: Also check the driver ID from Firebase screenshot for debugging
    String firebaseDriverId = 'zDhv8DWAtH7cRhC3kDKS';
    if (user.uid != firebaseDriverId) {
      print('� TEMP: Also checking Firebase driver ID: $firebaseDriverId');

      Stream<List<NotificationModel>> firebaseDriverStream = _firestore
          .collection('drivers')
          .doc(firebaseDriverId)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            print(
              '🔧 TEMP - Found ${snapshot.docs.length} notifications for Firebase driver $firebaseDriverId',
            );
            return snapshot.docs.map((doc) {
              try {
                return NotificationModel.fromMap(doc.data(), doc.id);
              } catch (e) {
                print('� TEMP Error parsing notification ${doc.id}: $e');
                rethrow;
              }
            }).toList();
          });

      // Combine both streams
      return currentUserStream.asyncMap((currentNotifs) async {
        List<NotificationModel> firebaseNotifs = [];
        await for (var firebaseList in firebaseDriverStream.take(1)) {
          firebaseNotifs = firebaseList;
          break;
        }

        // Combine and sort by creation date
        List<NotificationModel> allNotifs = [
          ...currentNotifs,
          ...firebaseNotifs,
        ];
        allNotifs.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        print(
          '🔔 Total notifications (current + firebase): ${allNotifs.length}',
        );
        return allNotifs;
      });
    }

    return currentUserStream;
  }

  // Get unread notification count
  Stream<int> getUnreadNotificationCount() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value(0);
    }

    print(
      '🔔 NotificationService - Getting unread count for driver: ${user.uid}',
    );
    return _firestore
        .collection('drivers')
        .doc(user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) {
          final count = snapshot.docs.length;
          print('🔔 NotificationService - Unread notifications count: $count');
          return count;
        });
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      print(
        '🔔 Marking notification $notificationId as read for driver ${user.uid}',
      );
      await _firestore
          .collection('drivers')
          .doc(user.uid)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
      print('✅ Notification marked as read successfully');
    } catch (e) {
      print('❌ Error marking notification as read: $e');
    }
  }

  // Mark all notifications as read
  Future<void> markAllAsRead() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    final notifications = await _firestore
        .collection('drivers')
        .doc(user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  // Delete notification
  Future<void> deleteNotification(String notificationId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      print('🗑️ Deleting notification $notificationId for driver ${user.uid}');

      final docRef = _firestore
          .collection('drivers')
          .doc(user.uid)
          .collection('notifications')
          .doc(notificationId);

      final doc = await docRef.get();
      if (doc.exists) {
        await docRef.delete();
        print('✅ Notification deleted successfully');
      } else {
        print('⚠️ Notification $notificationId not found');
      }
    } catch (e) {
      print('❌ Error deleting notification: $e');
    }
  }

  // Delete all notifications
  Future<void> deleteAllNotifications() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final batch = _firestore.batch();
    final notifications = await _firestore
        .collection('drivers')
        .doc(user.uid)
        .collection('notifications')
        .get();

    for (var doc in notifications.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  // Debug method to check current driver and notifications
  Future<Map<String, dynamic>> debugNotifications() async {
    final user = _auth.currentUser;
    if (user == null) {
      return {
        'error': 'No user logged in',
        'currentUser': null,
        'notificationCount': 0,
        'notifications': [],
      };
    }

    try {
      // Get notifications for current driver
      final currentDriverNotifications = await _firestore
          .collection('drivers')
          .doc(user.uid)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .get();

      List<Map<String, dynamic>> currentNotifications = [];
      for (var doc in currentDriverNotifications.docs) {
        currentNotifications.add({'id': doc.id, 'data': doc.data()});
      }

      // Also check the Firebase driver ID for comparison
      String firebaseDriverId = 'zDhv8DWAtH7cRhC3kDKS';
      final firebaseDriverNotifications = await _firestore
          .collection('drivers')
          .doc(firebaseDriverId)
          .collection('notifications')
          .orderBy('createdAt', descending: true)
          .get();

      List<Map<String, dynamic>> firebaseNotifications = [];
      for (var doc in firebaseDriverNotifications.docs) {
        firebaseNotifications.add({'id': doc.id, 'data': doc.data()});
      }

      return {
        'currentUser': {'uid': user.uid, 'email': user.email},
        'currentDriverNotificationCount':
            currentDriverNotifications.docs.length,
        'currentDriverNotifications': currentNotifications,
        'currentDriverPath': 'drivers/${user.uid}/notifications',
        'firebaseDriverId': firebaseDriverId,
        'firebaseDriverNotificationCount':
            firebaseDriverNotifications.docs.length,
        'firebaseDriverNotifications': firebaseNotifications,
        'firebaseDriverPath': 'drivers/$firebaseDriverId/notifications',
        'idsMatch': user.uid == firebaseDriverId,
      };
    } catch (e) {
      return {
        'error': 'Error fetching notifications: $e',
        'currentUser': {'uid': user.uid, 'email': user.email},
        'notificationCount': 0,
        'notifications': [],
      };
    }
  }
}
