import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';
import '../../widgets/custom_animation.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';

class TripDetailsScreen extends StatefulWidget {
  final Trip trip;

  const TripDetailsScreen({super.key, required this.trip});

  @override
  State<TripDetailsScreen> createState() => _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final TripService _tripService = TripService();

  Map<String, dynamic>? _customerInfo;
  Map<String, dynamic>? _driverInfo;
  Map<String, dynamic>? _truckInfo;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAdditionalInfo();
  }

  Future<void> _fetchAdditionalInfo() async {
    try {
      // Fetch customer info
      _customerInfo = await _tripService.getCustomerInfo(
        widget.trip.customerId,
      );

      // Fetch driver info (use the first assigned driver for now)
      if (widget.trip.assignedDriverIds.isNotEmpty) {
        _driverInfo = await _tripService.getDriverInfo(
          widget.trip.assignedDriverIds.first,
        );
      }

      // Fetch truck info (use the first assigned truck for now)
      if (widget.trip.assignedTruckIds.isNotEmpty) {
        _truckInfo = await _tripService.getTruckInfo(
          widget.trip.assignedTruckIds.first,
        );
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error fetching additional info: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top image and header with animation (fixed)
            Stack(
              children: [
                FadeSlideAnimation(
                  duration: const Duration(milliseconds: 700),
                  beginOffset: const Offset(0, 0.2),
                  curve: Curves.easeIn,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(32),
                      bottomRight: Radius.circular(32),
                    ),
                    child: Image.asset(
                      'assets/images/TripDetails.jpg',
                      width: double.infinity,
                      height: size.height * 0.28,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: size.height * 0.20,
                  child: FadeSlideAnimation(
                    duration: const Duration(milliseconds: 900),
                    beginOffset: const Offset(-0.5, 0),
                    curve: Curves.easeOut,
                    child: Text(
                      'Trip Details',
                      style: TextStyle(
                        fontSize: size.width * 0.06,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: size.height * 0.02),
            // Only the card scrolls
            Expanded(
              child: SingleChildScrollView(
                child: FadeSlideAnimation(
                  duration: const Duration(milliseconds: 900),
                  beginOffset: const Offset(0, 0.2),
                  curve: Curves.easeOut,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: size.width * 0.00,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: size.width * 0.04,
                      ),
                      width: double.infinity,
                      child: Card(
                        elevation: 4,
                        color: const Color(0xFFFBE9E0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(size.width * 0.045),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Trip ID: ${widget.trip.id.substring(0, 8).toUpperCase()}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: size.width * 0.045,
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),
                              const Text(
                                'Status',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                widget.trip.statusDisplayText,
                                style: TextStyle(
                                  fontSize: size.width * 0.038,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),
                              const Text(
                                'Pick Up',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                widget.trip.pickupAddress,
                                style: TextStyle(
                                  fontSize: size.width * 0.038,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),
                              const Text(
                                'Drop-Off',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                widget.trip.dropoffAddress,
                                style: TextStyle(
                                  fontSize: size.width * 0.038,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),
                              const Text(
                                'Distance',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                widget.trip.formattedDistance,
                                style: TextStyle(
                                  fontSize: size.width * 0.038,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),
                              const Text(
                                'Weight',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                widget.trip.formattedWeight,
                                style: TextStyle(
                                  fontSize: size.width * 0.038,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                              SizedBox(height: size.height * 0.012),

                              // Show loading indicator while fetching data
                              if (_isLoading)
                                const Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.primary,
                                    ),
                                  ),
                                ),

                              if (!_isLoading) ...[
                                // Customer Details grouped
                                const Text(
                                  'Customer Details',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Name: ${_customerInfo?['name'] ?? widget.trip.customerName ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                Text(
                                  'Phone: ${_customerInfo?['phone'] ?? widget.trip.customerPhone ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                SizedBox(height: size.height * 0.012),

                                // Driver Information grouped
                                const Text(
                                  'Driver Information',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Name: ${_driverInfo?['name'] ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                Text(
                                  'Phone: ${_driverInfo?['phone'] ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                SizedBox(height: size.height * 0.012),

                                // Truck Information
                                const Text(
                                  'Truck Information',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Number: ${_truckInfo?['plateNumber'] ?? _truckInfo?['number'] ?? _truckInfo?['licensePlate'] ?? _truckInfo?['truckNumber'] ?? 'N/A'}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                Text(
                                  'Type: ${_truckInfo?['type'] ?? widget.trip.truckType}',
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],

                              if (widget.trip.inProgressAt != null) ...[
                                SizedBox(height: size.height * 0.012),
                                const Text(
                                  'Trip Started',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  widget.trip.inProgressAt!
                                      .toLocal()
                                      .toString()
                                      .split('.')[0],
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                              if (widget.trip.completedAt != null) ...[
                                SizedBox(height: size.height * 0.012),
                                const Text(
                                  'Trip Completed',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  widget.trip.completedAt!
                                      .toLocal()
                                      .toString()
                                      .split('.')[0],
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                              if (widget.trip.cancelledAt != null) ...[
                                SizedBox(height: size.height * 0.012),
                                const Text(
                                  'Trip Cancelled',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.red,
                                  ),
                                ),
                                Text(
                                  widget.trip.cancelledAt!
                                      .toLocal()
                                      .toString()
                                      .split('.')[0],
                                  style: TextStyle(
                                    fontSize: size.width * 0.038,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                if (widget.trip.cancellationReason != null) ...[
                                  SizedBox(height: size.height * 0.008),
                                  const Text(
                                    'Cancellation Reason',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Colors.red,
                                    ),
                                  ),
                                  Text(
                                    widget.trip.cancellationReason!,
                                    style: TextStyle(
                                      fontSize: size.width * 0.038,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
