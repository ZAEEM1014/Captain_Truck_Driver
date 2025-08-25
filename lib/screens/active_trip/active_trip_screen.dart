import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import '../../constants/app_colors.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';

class ActiveTripScreen extends StatefulWidget {
  const ActiveTripScreen({super.key});

  @override
  State<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen> {
  final TripService _tripService = TripService();
  Position? _currentPosition;
  bool _hasInitializedMap = false;
  Timer? _locationTimer;
  Timer? _tripTimer;
  final MapController _mapController = MapController();

  late Trip _trip;
  late String _customerId;
  bool _hasActiveTrip = false;
  bool _tripStarted = false;
  Duration _tripDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeTrip();
    });
  }

  void _initializeTrip() async {
    final args =
        ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

    if (args != null) {
      // Trip passed as argument
      _trip = args['trip'] as Trip;
      _customerId = args['customerId'] as String;
      _hasActiveTrip = true;
    } else {
      // Fallback: Get current active trip
      final tripService = TripService();
      final activeTrip = await tripService.getCurrentActiveTrip();

      if (activeTrip != null) {
        _trip = activeTrip;
        _customerId = activeTrip.customerId;
        _hasActiveTrip = true;
      } else {
        // No active trip found, just show map with current location
        _hasActiveTrip = false;
        if (mounted) {
          setState(() {});
          _getCurrentLocation();
          _startLocationTracking();
        }
        return;
      }
    }

    _tripStarted = _trip.status == 'in-progress';

    if (_tripStarted && _trip.inProgressAt != null) {
      _startTripTimer();
    }

    if (mounted) {
      setState(() {});
      _getCurrentLocation();
      _startLocationTracking();
    }
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    _tripTimer?.cancel();
    super.dispose();
  }

  void _startLocationTracking() {
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _getCurrentLocation();
    });
  }

  void _startTripTimer() {
    if (_trip.inProgressAt != null) {
      _tripDuration = DateTime.now().difference(_trip.inProgressAt!);
    }

    _tripTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _trip.inProgressAt != null) {
        setState(() {
          _tripDuration = DateTime.now().difference(_trip.inProgressAt!);
        });
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (mounted) {
        setState(() {
          _currentPosition = position;
        });

        // Only move the map on initial load, not on every location update
        if (_currentPosition != null && !_hasInitializedMap) {
          _mapController.move(
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            15.0,
          );
          _hasInitializedMap = true;
        }
      }
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  List<LatLng> _generateRoute(LatLng start, LatLng pickup, LatLng dropoff) {
    // For now, create a more realistic route with waypoints
    List<LatLng> route = [];

    // Add start point
    route.add(start);

    // Add intermediate points to simulate road routing
    double startLat = start.latitude;
    double startLng = start.longitude;
    double pickupLat = pickup.latitude;
    double pickupLng = pickup.longitude;
    double dropoffLat = dropoff.latitude;
    double dropoffLng = dropoff.longitude;

    // Create waypoints between start and pickup
    for (int i = 1; i <= 3; i++) {
      double t = i / 4.0;
      double lat = startLat + (pickupLat - startLat) * t;
      double lng = startLng + (pickupLng - startLng) * t;

      // Add slight offset to simulate road curves
      lat += (i % 2 == 0 ? 0.001 : -0.001) * (i * 0.5);
      lng += (i % 2 == 1 ? 0.001 : -0.001) * (i * 0.5);

      route.add(LatLng(lat, lng));
    }

    // Add pickup point
    route.add(pickup);

    // Create waypoints between pickup and dropoff
    for (int i = 1; i <= 5; i++) {
      double t = i / 6.0;
      double lat = pickupLat + (dropoffLat - pickupLat) * t;
      double lng = pickupLng + (dropoffLng - pickupLng) * t;

      // Add more variation for longer route
      lat += (i % 2 == 0 ? 0.002 : -0.002) * (i * 0.3);
      lng += (i % 2 == 1 ? 0.002 : -0.002) * (i * 0.3);

      route.add(LatLng(lat, lng));
    }

    // Add dropoff point
    route.add(dropoff);

    return route;
  }

  Future<void> _startTrip() async {
    try {
      await _tripService.startTrip(_customerId, _trip.id);
      setState(() {
        _tripStarted = true;
        _trip = _trip.copyWith(
          status: 'in-progress',
          inProgressAt: DateTime.now(),
        );
      });
      _startTripTimer();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip started successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting trip: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _cancelTrip() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _buildCancelDialog(),
    );

    if (result != null && result['reason'] != null) {
      try {
        await _tripService.cancelTrip(_customerId, _trip.id, result['reason']!);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Trip cancelled successfully'),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error cancelling trip: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildCancelDialog() {
    String selectedReason = 'Customer request';
    final reasons = [
      'Customer request',
      'Vehicle breakdown',
      'Emergency',
      'Road conditions',
      'Other',
    ];

    return StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: const Text('Cancel Trip'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Please select a reason for cancellation:'),
              const SizedBox(height: 16),
              ...reasons.map(
                (reason) => RadioListTile<String>(
                  title: Text(reason),
                  value: reason,
                  groupValue: selectedReason,
                  onChanged: (value) {
                    setState(() {
                      selectedReason = value!;
                    });
                  },
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, {'reason': selectedReason}),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _completeTrip() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete Trip'),
        content: const Text('Are you sure you want to complete this trip?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _tripService.updateTripStatus(_customerId, _trip.id, 'completed');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Trip completed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error completing trip: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Active Trip'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Map Section
            Container(
              height: size.height * 0.4,
              margin: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPosition != null
                        ? LatLng(
                            _currentPosition!.latitude,
                            _currentPosition!.longitude,
                          )
                        : _hasActiveTrip
                        ? LatLng(_trip.pickupLat, _trip.pickupLng)
                        : const LatLng(31.5204, 74.3587), // Default to Lahore
                    initialZoom: 13.0,
                    minZoom: 5.0,
                    maxZoom: 18.0,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.driver_app',
                    ),
                    // Only show polylines and trip markers if there's an active trip
                    if (_hasActiveTrip && _currentPosition != null)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _generateRoute(
                              LatLng(
                                _currentPosition!.latitude,
                                _currentPosition!.longitude,
                              ),
                              LatLng(_trip.pickupLat, _trip.pickupLng),
                              LatLng(_trip.dropoffLat, _trip.dropoffLng),
                            ),
                            strokeWidth: 4.0,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        // Current location marker (always show)
                        if (_currentPosition != null)
                          Marker(
                            point: LatLng(
                              _currentPosition!.latitude,
                              _currentPosition!.longitude,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.my_location,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        // Trip markers (only show if there's an active trip)
                        if (_hasActiveTrip) ...[
                          Marker(
                            point: LatLng(_trip.pickupLat, _trip.pickupLng),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          Marker(
                            point: LatLng(_trip.dropoffLat, _trip.dropoffLng),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Content below map - different based on whether there's an active trip
            if (!_hasActiveTrip)
              // No Active Trip UI
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.local_shipping_outlined,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No Active Trip',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You don\'t have any active trips at the moment.\nCheck your assigned trips for new assignments.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pushReplacementNamed(context, '/dashboard');
                      },
                      icon: const Icon(Icons.dashboard),
                      label: const Text('Back to Dashboard'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              // Active Trip UI
              _buildActiveTripContent(context, size),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTripContent(BuildContext context, Size size) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Trip Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _tripStarted ? Icons.directions_car : Icons.assignment,
                  color: AppColors.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tripStarted ? 'Trip in Progress' : 'Trip Assigned',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      if (_tripStarted) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Duration: ${_formatDuration(_tripDuration)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Trip Details
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.green),
                    const SizedBox(width: 8),
                    const Text(
                      'Pickup Location',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _trip.pickupAddress,
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.red),
                    const SizedBox(width: 8),
                    const Text(
                      'Drop-off Location',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _trip.dropoffAddress,
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              if (!_tripStarted)
                Expanded(
                  child: ElevatedButton(
                    onPressed: _startTrip,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Start Trip',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              if (_tripStarted) ...[
                Expanded(
                  child: ElevatedButton(
                    onPressed: _completeTrip,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Complete Trip',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _cancelTrip,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel Trip',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
