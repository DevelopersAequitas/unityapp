// import 'package:geolocator/geolocator.dart';
// import 'package:permission_handler/permission_handler.dart';

// class LocationService {
//   Future<bool> handlePermission() async {
//     bool serviceEnabled;
//     LocationPermission permission;

//     serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       return false;
//     }

//     permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         return false;
//       }
//     }

//     if (permission == LocationPermission.deniedForever) {
//       return false;
//     }

//     return true;
//   }

//   Future<Position?> getCurrentLocation() async {
//     try {
//       final hasPermission = await handlePermission();
//       if (!hasPermission) return null;

//       return await Geolocator.getCurrentPosition(
//         locationSettings: const LocationSettings(
//           accuracy: LocationAccuracy.high,
//           distanceFilter: 10,
//         ),
//       );
//     } catch (e) {
//       return null;
//     }
//   }

//   Stream<Position> getLocationStream() {
//     return Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.high,
//         distanceFilter: 10,
//       ),
//     );
//   }

//   double calculateDistance(double startLat, double startLng, double endLat, double endLng) {
//     return Geolocator.distanceBetween(startLat, startLng, endLat, endLng) / 1000; // to KM
//   }
// }
