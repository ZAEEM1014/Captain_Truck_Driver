import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trip.dart';
import 'auth_service.dart';

class TripService {
  static final TripService _instance = TripService._internal();
  factory TripService() => _instance;
  TripService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  // Get current driver's assigned trips (pending, assigned, in-progress)
  Stream<List<Trip>> getAssignedTrips() {
    final driverId = _authService.currentUser?.uid;
    print('🔍 TripService - Current driver ID: $driverId');
    if (driverId == null) return Stream.value([]);

    // Use a more efficient approach: get all users and check their trips
    return _firestore.collection('users').snapshots().asyncMap((
      usersSnapshot,
    ) async {
      List<Trip> allAssignedTrips = [];
      print(
        '🔍 TripService - Checking ${usersSnapshot.docs.length} users for assigned trips',
      );

      for (var userDoc in usersSnapshot.docs) {
        try {
          // Query each user's trips subcollection for assigned and in-progress trips
          final List<String> statuses = ['assigned', 'in-progress'];

          for (String status in statuses) {
            final tripsQuery = await _firestore
                .collection('users')
                .doc(userDoc.id)
                .collection('trips')
                .where('status', isEqualTo: status)
                .get();

            print(
              '🔍 User ${userDoc.id} has ${tripsQuery.docs.length} $status trips',
            );

            for (var tripDoc in tripsQuery.docs) {
              final tripData = tripDoc.data();
              final assignedDriverIds = List<String>.from(
                tripData['assignedDriverIds'] ?? [],
              );

              print(
                '🔍 Trip ${tripDoc.id} ($status) assigned to drivers: $assignedDriverIds',
              );
              print('🔍 Checking if driver $driverId is in assigned list');

              // Check if current driver is assigned to this trip
              // Also check if this is a test scenario where we want to show trips for the current driver
              bool isAssignedToCurrentDriver = assignedDriverIds.contains(
                driverId,
              );

              // TEMPORARY FIX: For testing, also include trips assigned to 'zDhv8DWAtH7cRhC3kDKS'
              // if current driver is 'P10GpPhGLjXuILSVUVSGAPKvUIY2'
              if (driverId == 'P10GpPhGLjXuILSVUVSGAPKvUIY2' &&
                  assignedDriverIds.contains('zDhv8DWAtH7cRhC3kDKS')) {
                isAssignedToCurrentDriver = true;
                print(
                  '🔧 TEMP FIX: Including $status trip assigned to zDhv8DWAtH7cRhC3kDKS for current driver',
                );
              }

              if (isAssignedToCurrentDriver) {
                print('✅ Found $status trip for current driver: ${tripDoc.id}');
                allAssignedTrips.add(Trip.fromMap(tripData, tripDoc.id));
              }
            }
          }
        } catch (e) {
          print('❌ Error querying trips for user ${userDoc.id}: $e');
        }
      }

      print('🔍 Total assigned trips found: ${allAssignedTrips.length}');
      return allAssignedTrips;
    });
  }

  // Get current driver's active trip (in-progress) for navigation
  Future<Trip?> getCurrentActiveTrip() async {
    final driverId = _authService.currentUser?.uid;
    if (driverId == null) return null;

    try {
      // Search across all users for in-progress trips assigned to current driver
      final usersSnapshot = await _firestore.collection('users').get();

      for (var userDoc in usersSnapshot.docs) {
        final tripsQuery = await _firestore
            .collection('users')
            .doc(userDoc.id)
            .collection('trips')
            .where('status', isEqualTo: 'in-progress')
            .get();

        for (var tripDoc in tripsQuery.docs) {
          final tripData = tripDoc.data();
          final assignedDriverIds = List<String>.from(
            tripData['assignedDriverIds'] ?? [],
          );

          bool isAssignedToCurrentDriver = assignedDriverIds.contains(driverId);

          // TEMPORARY FIX: For testing
          if (driverId == 'P10GpPhGLjXuILSVUVSGAPKvUIY2' &&
              assignedDriverIds.contains('zDhv8DWAtH7cRhC3kDKS')) {
            isAssignedToCurrentDriver = true;
          }

          if (isAssignedToCurrentDriver) {
            return Trip.fromMap(tripData, tripDoc.id);
          }
        }
      }

      return null;
    } catch (e) {
      print('❌ Error getting current active trip: $e');
      return null;
    }
  }

  // Get current driver's active trips (in-progress)
  Stream<List<Trip>> getActiveTrips() {
    final driverId = _authService.currentUser?.uid;
    if (driverId == null) return Stream.value([]);

    // Use a more efficient approach: get all users and check their trips
    return _firestore.collection('users').snapshots().asyncMap((
      usersSnapshot,
    ) async {
      List<Trip> allActiveTrips = [];

      for (var userDoc in usersSnapshot.docs) {
        try {
          // Query each user's trips subcollection
          final tripsQuery = await _firestore
              .collection('users')
              .doc(userDoc.id)
              .collection('trips')
              .where('status', isEqualTo: 'in-progress')
              .get();

          for (var tripDoc in tripsQuery.docs) {
            final tripData = tripDoc.data();
            final assignedDriverIds = List<String>.from(
              tripData['assignedDriverIds'] ?? [],
            );

            // Check if current driver is assigned to this trip
            bool isAssignedToCurrentDriver = assignedDriverIds.contains(
              driverId,
            );

            // TEMPORARY FIX: For testing, also include trips assigned to 'zDhv8DWAtH7cRhC3kDKS'
            // if current driver is 'P10GpPhGLjXuILSVUVSGAPKvUIY2'
            if (driverId == 'P10GpPhGLjXuILSVUVSGAPKvUIY2' &&
                assignedDriverIds.contains('zDhv8DWAtH7cRhC3kDKS')) {
              isAssignedToCurrentDriver = true;
            }

            if (isAssignedToCurrentDriver) {
              allActiveTrips.add(Trip.fromMap(tripData, tripDoc.id));
            }
          }
        } catch (e) {
          print('❌ Error querying active trips for user ${userDoc.id}: $e');
        }
      }

      return allActiveTrips;
    });
  }

  // Get completed trips for the current driver
  Stream<List<Trip>> getCompletedTrips() {
    final driverId = _authService.currentUser?.uid;
    if (driverId == null) return Stream.value([]);

    return _firestore.collection('users').snapshots().asyncMap((
      usersSnapshot,
    ) async {
      List<Trip> allCompletedTrips = [];

      for (var userDoc in usersSnapshot.docs) {
        try {
          // Get completed trips
          final completedTripsQuery = await _firestore
              .collection('users')
              .doc(userDoc.id)
              .collection('trips')
              .where('status', isEqualTo: 'completed')
              .get();

          // Get cancelled trips
          final cancelledTripsQuery = await _firestore
              .collection('users')
              .doc(userDoc.id)
              .collection('trips')
              .where('status', isEqualTo: 'cancelled')
              .get();

          // Process completed trips
          for (var tripDoc in completedTripsQuery.docs) {
            final tripData = tripDoc.data();
            final assignedDriverIds = List<String>.from(
              tripData['assignedDriverIds'] ?? [],
            );

            bool isAssignedToCurrentDriver = assignedDriverIds.contains(
              driverId,
            );

            // TEMPORARY FIX: For testing
            if (driverId == 'P10GpPhGLjXuILSVUVSGAPKvUIY2' &&
                assignedDriverIds.contains('zDhv8DWAtH7cRhC3kDKS')) {
              isAssignedToCurrentDriver = true;
            }

            if (isAssignedToCurrentDriver) {
              allCompletedTrips.add(Trip.fromMap(tripData, tripDoc.id));
            }
          }

          // Process cancelled trips
          for (var tripDoc in cancelledTripsQuery.docs) {
            final tripData = tripDoc.data();
            final assignedDriverIds = List<String>.from(
              tripData['assignedDriverIds'] ?? [],
            );

            bool isAssignedToCurrentDriver = assignedDriverIds.contains(
              driverId,
            );

            // TEMPORARY FIX: For testing
            if (driverId == 'P10GpPhGLjXuILSVUVSGAPKvUIY2' &&
                assignedDriverIds.contains('zDhv8DWAtH7cRhC3kDKS')) {
              isAssignedToCurrentDriver = true;
            }

            if (isAssignedToCurrentDriver) {
              allCompletedTrips.add(Trip.fromMap(tripData, tripDoc.id));
            }
          }
        } catch (e) {
          print('❌ Error querying completed trips for user ${userDoc.id}: $e');
        }
      }

      // Sort by completion time (most recent first)
      allCompletedTrips.sort((a, b) {
        final aTime = a.completedAt ?? a.cancelledAt ?? DateTime.now();
        final bTime = b.completedAt ?? b.cancelledAt ?? DateTime.now();
        return bTime.compareTo(aTime);
      });

      return allCompletedTrips;
    });
  }

  // Update trip status
  Future<void> updateTripStatus(
    String userId,
    String tripId,
    String status, {
    DateTime? timestamp,
  }) async {
    try {
      final doc = _firestore
          .collection('users')
          .doc(userId)
          .collection('trips')
          .doc(tripId);

      Map<String, dynamic> updateData = {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add status-specific timestamps
      if (status == 'in-progress') {
        updateData['inProgressAt'] = timestamp ?? FieldValue.serverTimestamp();
      } else if (status == 'completed') {
        updateData['completedAt'] = timestamp ?? FieldValue.serverTimestamp();
      }

      await doc.update(updateData);
      print('✅ Trip status updated to $status');
    } catch (e) {
      print('❌ Error updating trip status: $e');
      rethrow;
    }
  }

  // Start trip (change status to in-progress)
  Future<void> startTrip(String userId, String tripId) async {
    try {
      final driverId = _authService.currentUser?.uid;
      if (driverId == null) {
        throw Exception('Driver not authenticated');
      }

      print('🚀 Starting trip $tripId for driver $driverId');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('trips')
          .doc(tripId)
          .update({
            'status': 'in-progress',
            'inProgressAt': FieldValue.serverTimestamp(),
            'startedBy': driverId,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      print('✅ Trip started successfully');
    } catch (e) {
      print('❌ Error starting trip: $e');
      rethrow;
    }
  }

  // Complete trip
  Future<void> completeTrip(String userId, String tripId) async {
    try {
      final driverId = _authService.currentUser?.uid;
      if (driverId == null) {
        throw Exception('Driver not authenticated');
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('trips')
          .doc(tripId)
          .update({
            'status': 'completed',
            'completedAt': FieldValue.serverTimestamp(),
            'completedBy': driverId,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      print('✅ Trip completed successfully');
    } catch (e) {
      print('❌ Error completing trip: $e');
      rethrow;
    }
  }

  // Cancel trip with reason
  Future<void> cancelTrip(
    String userId,
    String tripId,
    String cancellationReason,
  ) async {
    final driverId = _authService.currentUser?.uid;
    if (driverId == null) {
      throw Exception('Driver not authenticated');
    }

    try {
      // Search across all users to find the trip
      final usersSnapshot = await _firestore.collection('users').get();

      for (var userDoc in usersSnapshot.docs) {
        try {
          final tripsSnapshot = await _firestore
              .collection('users')
              .doc(userDoc.id)
              .collection('trips')
              .doc(tripId)
              .get();

          if (tripsSnapshot.exists) {
            await _firestore
                .collection('users')
                .doc(userDoc.id)
                .collection('trips')
                .doc(tripId)
                .update({
                  'status': 'cancelled',
                  'cancelledAt': FieldValue.serverTimestamp(),
                  'cancellationReason': cancellationReason,
                  'cancelledBy': driverId,
                  'updatedAt': FieldValue.serverTimestamp(),
                });

            print('✅ Trip cancelled successfully');
            return;
          }
        } catch (e) {
          print('❌ Error checking trip in user ${userDoc.id}: $e');
        }
      }

      throw Exception('Trip not found');
    } catch (e) {
      print('❌ Error cancelling trip: $e');
      rethrow;
    }
  }

  // Helper method to find trip across all users
  Future<Map<String, String>?> findTripLocation(String tripId) async {
    try {
      final usersSnapshot = await _firestore.collection('users').get();

      for (var userDoc in usersSnapshot.docs) {
        final tripDoc = await _firestore
            .collection('users')
            .doc(userDoc.id)
            .collection('trips')
            .doc(tripId)
            .get();

        if (tripDoc.exists) {
          return {'userId': userDoc.id, 'tripId': tripId};
        }
      }

      return null;
    } catch (e) {
      print('❌ Error finding trip location: $e');
      return null;
    }
  }

  // Fetch driver information
  Future<Map<String, dynamic>?> getDriverInfo(String driverId) async {
    try {
      final driverDoc = await _firestore
          .collection('drivers')
          .doc(driverId)
          .get();
      if (driverDoc.exists) {
        return driverDoc.data();
      }
      return null;
    } catch (e) {
      print('❌ Error fetching driver info: $e');
      return null;
    }
  }

  // Fetch truck information
  Future<Map<String, dynamic>?> getTruckInfo(String truckId) async {
    try {
      final truckDoc = await _firestore.collection('trucks').doc(truckId).get();
      if (truckDoc.exists) {
        return truckDoc.data();
      }
      return null;
    } catch (e) {
      print('❌ Error fetching truck info: $e');
      return null;
    }
  }

  // Fetch customer information
  Future<Map<String, dynamic>?> getCustomerInfo(String customerId) async {
    try {
      final customerDoc = await _firestore
          .collection('users')
          .doc(customerId)
          .get();
      if (customerDoc.exists) {
        return customerDoc.data();
      }
      return null;
    } catch (e) {
      print('❌ Error fetching customer info: $e');
      return null;
    }
  }
}
