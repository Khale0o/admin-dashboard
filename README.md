# Smart Parking · Operations dashboard

Flutter dashboard for parking staff. Operators can review parking availability, reservations and payments, move between user and QR management screens, and inspect IoT controls and analytics.

## Architecture

- [Features](lib/features) separates the dashboard, bookings, parking status, users, payments, analytics and device views.
- [Routing](lib/core/routing) defines the admin destinations.
- The project uses Firebase Authentication, Cloud Firestore and fl_chart.

## Development

Install Flutter with Dart 3.10.4 or a compatible newer Dart 3 SDK. Run `flutter pub get`. Configure your own Firebase test project and access rules before running `flutter run`. Use test data and simulated devices for local development.
