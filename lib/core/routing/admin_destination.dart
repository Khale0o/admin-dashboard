import 'package:flutter/material.dart';

import '../../features/analytics/presentation/analytics_screen.dart';
import '../../features/bookings/presentation/bookings_screen.dart';
import '../../features/dashboard/presentation/dashboard_home_screen.dart';
import '../../features/iot_control/presentation/iot_control_screen.dart';
import '../../features/parking_status/presentation/parking_status_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/qr_management/presentation/qr_management_screen.dart';
import '../../features/users/presentation/users_screen.dart';

enum AdminDestination {
  dashboard('Dashboard', Icons.dashboard_outlined, DashboardHomeScreen()),
  parkingStatus(
    'Parking Status',
    Icons.local_parking_outlined,
    ParkingStatusScreen(),
  ),
  bookings('Reservations', Icons.event_available_outlined, BookingsScreen()),
  users('Customers', Icons.people_alt_outlined, UsersScreen()),
  payments('Payments', Icons.payments_outlined, PaymentsScreen()),
  qrManagement('QR Management', Icons.qr_code_2_outlined, QrManagementScreen()),
  analytics('Analytics', Icons.analytics_outlined, AnalyticsScreen()),
  iotControl('IoT Control', Icons.sensors_outlined, IotControlScreen());

  const AdminDestination(this.label, this.icon, this.screen);

  final String label;
  final IconData icon;
  final Widget screen;
}
