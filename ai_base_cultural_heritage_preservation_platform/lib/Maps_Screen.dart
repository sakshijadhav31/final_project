// import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart' as ll;
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'dart:async';

// class MapsScreen extends StatefulWidget {
//   const MapsScreen({super.key});

//   @override
//   State<MapsScreen> createState() => _MapsScreenState();
// }

// class _MapsScreenState extends State<MapsScreen> {
//   // 1. Initial Position (Defaults to Satara region until GPS fix)
//   ll.LatLng _currentPos = const ll.LatLng(17.6805, 74.0006);
//   ll.LatLng? _destinationPos;
//   String _currentAddress = "Fetching your location...";
//   String _destinationAddress = "Tap on map or search for a place";
//   List<ll.LatLng> _routePoints = [];
//   final MapController _mapController = MapController();

//   StreamSubscription<Position>? _positionStream;
//   double _currentHeading = 0.0;

//   List<dynamic> _searchResults = [];
//   final TextEditingController _searchController = TextEditingController();
//   Timer? _debounce;
//   bool _isSearching = false;
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _initLocationTracking(); // Initialize tracking on startup
//   }

//   @override
//   void dispose() {
//     _positionStream?.cancel();
//     _searchController.dispose();
//     _debounce?.cancel();
//     super.dispose();
//   }

//   // 2. Real-time Location and Permission Setup
//   Future<void> _initLocationTracking() async {
//     bool serviceEnabled;
//     LocationPermission permission;

//     // Check if GPS is enabled
//     serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       if (mounted) setState(() => _isLoading = false);
//       _showErrorSnackBar("Please enable your GPS/Location services.");
//       return;
//     }

//     // Check for permissions
//     permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         if (mounted) setState(() => _isLoading = false);
//         _showErrorSnackBar("Location permission denied.");
//         return;
//       }
//     }

//     if (permission == LocationPermission.deniedForever) {
//       if (mounted) setState(() => _isLoading = false);
//       _showErrorSnackBar(
//         "Permission permanently denied. Please enable from settings.",
//       );
//       return;
//     }

//     // 3. Get initial current position once
//     try {
//       Position position = await Geolocator.getCurrentPosition(
//         locationSettings: const LocationSettings(
//           accuracy: LocationAccuracy.high,
//         ),
//       );

//       if (mounted) {
//         setState(() {
//           _currentPos = ll.LatLng(position.latitude, position.longitude);
//           _isLoading = false;
//         });
//         _mapController.move(_currentPos, 16);
//         _fetchCurrentAddress(_currentPos);
//       }
//     } catch (e) {
//       debugPrint("Initial location error: $e");
//     }

//     // 4. Start Live Tracking (Arrow movement)
//     _positionStream = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.bestForNavigation,
//         distanceFilter: 2, // Update every 2 meters
//       ),
//     ).listen((Position position) {
//       if (mounted) {
//         // Safe Heading to avoid non-finite angle errors
//         double safeHeading = position.heading.isFinite ? position.heading : 0.0;

//         setState(() {
//           _currentPos = ll.LatLng(position.latitude, position.longitude);
//           _currentHeading = safeHeading;
//         });

//         // Move map automatically as user moves
//         _mapController.move(_currentPos, _mapController.camera.zoom);
//       }
//     });
//   }

//   // Fetch address from coordinates (Reverse Geocoding)
//   Future<void> _fetchCurrentAddress(ll.LatLng pos) async {
//     String addr = await _getAddressName(pos);
//     if (mounted) setState(() => _currentAddress = addr);
//   }

//   Future<String> _getAddressName(ll.LatLng latlng) async {
//     try {
//       final url =
//           'https://nominatim.openstreetmap.org/reverse?format=json&lat=${latlng.latitude}&lon=${latlng.longitude}';
//       final response = await http.get(
//         Uri.parse(url),
//         headers: {'User-Agent': 'flutter_navigation_app'},
//       );
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         return data['display_name'] ?? "Unknown Location";
//       }
//     } catch (e) {
//       return "Address not found";
//     }
//     return "Searching...";
//   }

//   // Search Function
//   Future<void> _searchPlace(String query) async {
//     if (query.isEmpty) {
//       setState(() => _searchResults = []);
//       return;
//     }
//     setState(() => _isSearching = true);
//     try {
//       final url =
//           'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5';
//       final response = await http.get(
//         Uri.parse(url),
//         headers: {'User-Agent': 'flutter_navigation_app'},
//       );
//       if (response.statusCode == 200) {
//         setState(() {
//           _searchResults = json.decode(response.body);
//           _isSearching = false;
//         });
//       }
//     } catch (e) {
//       setState(() => _isSearching = false);
//     }
//   }

//   // Routing (OSRM API)
//   Future<void> _getRoute(ll.LatLng dest, {String? name}) async {
//     String destName = name ?? await _getAddressName(dest);
//     final url =
//         'https://router.project-osrm.org/route/v1/driving/'
//         '${_currentPos.longitude},${_currentPos.latitude};'
//         '${dest.longitude},${dest.latitude}?overview=full&geometries=geojson';

//     try {
//       final response = await http.get(Uri.parse(url));
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         final List points = data['routes'][0]['geometry']['coordinates'];
//         setState(() {
//           _destinationPos = dest;
//           _destinationAddress = destName;
//           _routePoints = points.map((p) => ll.LatLng(p[1], p[0])).toList();
//           _searchResults = [];
//           _searchController.clear();
//         });
//         _mapController.move(dest, 15);
//       }
//     } catch (e) {
//       debugPrint("Routing Error: $e");
//     }
//   }

//   void _showErrorSnackBar(String msg) {
//     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Live Navigator Tracker"),
//         backgroundColor: Colors.blueAccent,
//         foregroundColor: Colors.white,
//       ),
//       body: Stack(
//         children: [
//           // 5. Map Layer
//           FlutterMap(
//             mapController: _mapController,
//             options: MapOptions(
//               initialCenter: _currentPos,
//               initialZoom: 16,
//               onTap: (tapAlt, latlng) => _getRoute(latlng),
//             ),
//             children: [
//               TileLayer(
//                 urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//                 userAgentPackageName: 'com.example.app',
//               ),
//               if (_routePoints.isNotEmpty)
//                 PolylineLayer(
//                   polylines: [
//                     Polyline(
//                       points: _routePoints,
//                       color: Colors.blue.withOpacity(0.8),
//                       strokeWidth: 8,
//                     ),
//                   ],
//                 ),
//               MarkerLayer(
//                 markers: [
//                   // 6. User Navigation Arrow
//                   Marker(
//                     point: _currentPos,
//                     width: 70,
//                     height: 70,
//                     child: Transform.rotate(
//                       angle: (_currentHeading * (3.14159 / 180)),
//                       child: const Icon(
//                         Icons.navigation,
//                         color: Colors.blue,
//                         size: 50,
//                       ),
//                     ),
//                   ),
//                   if (_destinationPos != null)
//                     Marker(
//                       point: _destinationPos!,
//                       width: 60,
//                       height: 60,
//                       child: const Icon(
//                         Icons.location_on,
//                         color: Colors.red,
//                         size: 55,
//                       ),
//                     ),
//                 ],
//               ),
//             ],
//           ),

//           // 7. Search Bar (Top)
//           Positioned(
//             top: 20,
//             left: 15,
//             right: 15,
//             child: Column(
//               children: [
//                 Card(
//                   elevation: 8,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(30),
//                   ),
//                   child: TextField(
//                     controller: _searchController,
//                     decoration: InputDecoration(
//                       hintText: "Search for a destination...",
//                       prefixIcon: const Icon(Icons.search, color: Colors.blue),
//                       suffixIcon:
//                           _isSearching
//                               ? const Padding(
//                                 padding: EdgeInsets.all(12),
//                                 child: CircularProgressIndicator(
//                                   strokeWidth: 2,
//                                 ),
//                               )
//                               : null,
//                       border: InputBorder.none,
//                       contentPadding: const EdgeInsets.symmetric(vertical: 15),
//                     ),
//                     onChanged: (val) {
//                       if (_debounce?.isActive ?? false) _debounce!.cancel();
//                       _debounce = Timer(
//                         const Duration(milliseconds: 700),
//                         () => _searchPlace(val),
//                       );
//                     },
//                   ),
//                 ),
//                 if (_searchResults.isNotEmpty)
//                   Card(
//                     margin: const EdgeInsets.only(top: 8),
//                     child: ListView.builder(
//                       shrinkWrap: true,
//                       itemCount: _searchResults.length,
//                       itemBuilder: (context, i) {
//                         final item = _searchResults[i];
//                         return ListTile(
//                           leading: const Icon(
//                             Icons.place,
//                             color: Colors.orange,
//                           ),
//                           title: Text(
//                             item['display_name'],
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                           onTap: () {
//                             double lat = double.parse(item['lat']);
//                             double lon = double.parse(item['lon']);
//                             _getRoute(
//                               ll.LatLng(lat, lon),
//                               name: item['display_name'],
//                             );
//                             FocusScope.of(context).unfocus();
//                           },
//                         );
//                       },
//                     ),
//                   ),
//               ],
//             ),
//           ),

//           // 8. Info Card (Bottom)
//           Positioned(
//             bottom: 30,
//             left: 15,
//             right: 15,
//             child: Card(
//               elevation: 12,
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(20),
//               ),
//               child: Padding(
//                 padding: const EdgeInsets.all(16),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Text(
//                       "📍 Current: $_currentAddress",
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: Colors.black54,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     const Divider(height: 25),
//                     Text(
//                       "🏁 Destination: $_destinationAddress",
//                       style: const TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.blue,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),

//           // 9. Initial Loading Overlay
//           if (_isLoading)
//             Container(
//               color: Colors.white.withOpacity(0.8),
//               child: const Center(child: CircularProgressIndicator()),
//             ),
//         ],
//       ),
//       // 10. Recenter Button
//       floatingActionButton: Padding(
//         padding: const EdgeInsets.only(bottom: 140),
//         child: FloatingActionButton(
//           backgroundColor: Colors.white,
//           onPressed: () => _mapController.move(_currentPos, 17),
//           child: const Icon(Icons.my_location, color: Colors.blue),
//         ),
//       ),
//     );
//   }
// }

// import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart' as ll;
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'dart:async';

// class MapsScreen extends StatefulWidget {
//   const MapsScreen({super.key});

//   @override
//   State<MapsScreen> createState() => _MapsScreenState();
// }

// class _MapsScreenState extends State<MapsScreen> {
//   ll.LatLng _currentPos = const ll.LatLng(17.6805, 74.0006);
//   ll.LatLng? _destinationPos;

//   String _currentAddress = "Waiting for GPS...";
//   String _destinationAddress = "Tap to set destination";

//   String _distanceRemaining = "0.0 km";
//   String _timeRemaining = "0 min";
//   double _currentSpeed = 0.0;

//   List<ll.LatLng> _routePoints = [];
//   final MapController _mapController = MapController();
//   StreamSubscription<Position>? _positionStream;

//   List<dynamic> _searchResults = [];
//   final TextEditingController _searchController = TextEditingController();
//   Timer? _debounce;
//   bool _isSearching = false;
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _initLocationTracking();
//   }

//   @override
//   void dispose() {
//     _positionStream?.cancel();
//     _searchController.dispose();
//     _debounce?.cancel();
//     super.dispose();
//   }

//   Future<void> _initLocationTracking() async {
//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//     }

//     // Get current position once to start
//     Position pos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//     if (mounted) {
//       setState(() {
//         _currentPos = ll.LatLng(pos.latitude, pos.longitude);
//         _isLoading = false;
//       });
//       _fetchAddressName(_currentPos, isCurrent: true);
//     }

//     _positionStream = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.bestForNavigation,
//         distanceFilter: 10,
//       ),
//     ).listen((Position position) {
//       if (!mounted) return;
//       setState(() {
//         _currentPos = ll.LatLng(position.latitude, position.longitude);
//         _currentSpeed = (position.speed * 3.6).clamp(0, 200);
//       });
//       // Periodically update current address
//       _fetchAddressName(_currentPos, isCurrent: true);
//       if (_destinationPos != null)
//         _getRoute(_destinationPos!, updateOnly: true);
//     });
//   }

//   Future<void> _fetchAddressName(
//     ll.LatLng pos, {
//     required bool isCurrent,
//   }) async {
//     try {
//       final url = Uri.parse(
//         'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18',
//       );

//       // UNIQUE USER AGENT IS REQUIRED
//       final response = await http
//           .get(
//             url,
//             headers: {
//               'User-Agent': 'Flutter_Navigator_App_v5_Final',
//               'Accept-Language': 'en',
//             },
//           )
//           .timeout(const Duration(seconds: 10));

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         String full = data['display_name'] ?? "Unknown Area";
//         List<String> parts = full.split(',');
//         String short =
//             parts.length > 2 ? "${parts[0].trim()}, ${parts[1].trim()}" : full;

//         if (mounted) {
//           setState(() {
//             if (isCurrent)
//               _currentAddress = short;
//             else
//               _destinationAddress = short;
//           });
//         }
//       }
//     } catch (e) {
//       if (mounted) setState(() => _currentAddress = "API Error: Network Slow");
//     }
//   }

//   Future<void> _getRoute(
//     ll.LatLng dest, {
//     String? name,
//     bool updateOnly = false,
//   }) async {
//     final url = Uri.parse(
//       'https://router.project-osrm.org/route/v1/driving/${_currentPos.longitude},${_currentPos.latitude};${dest.longitude},${dest.latitude}?overview=full&geometries=geojson',
//     );
//     try {
//       final response = await http.get(url);
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         if (data['routes'].isEmpty) return;
//         final route = data['routes'][0];
//         if (mounted) {
//           setState(() {
//             _distanceRemaining =
//                 "${(route['distance'] / 1000).toStringAsFixed(1)} km";
//             _timeRemaining = "${(route['duration'] / 60).round()} min";
//             _routePoints =
//                 (route['geometry']['coordinates'] as List)
//                     .map((p) => ll.LatLng(p[1], p[0]))
//                     .toList();
//             if (!updateOnly) {
//               _destinationPos = dest;
//               _destinationAddress = name ?? "Point Selected";
//               _searchResults = [];
//               _searchController.clear();
//               _mapController.move(dest, 15);
//             }
//           });
//         }
//       }
//     } catch (e) {
//       debugPrint(e.toString());
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Stack(
//         children: [
//           FlutterMap(
//             mapController: _mapController,
//             options: MapOptions(
//               initialCenter: _currentPos,
//               initialZoom: 15,
//               onTap: (_, latlng) => _getRoute(latlng),
//             ),
//             children: [
//               TileLayer(
//                 urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//               ),
//               if (_routePoints.isNotEmpty)
//                 PolylineLayer(
//                   polylines: [
//                     Polyline(
//                       points: _routePoints,
//                       color: Colors.blueAccent,
//                       strokeWidth: 5,
//                     ),
//                   ],
//                 ),
//               MarkerLayer(
//                 markers: [
//                   Marker(
//                     point: _currentPos,
//                     child: const Icon(
//                       Icons.circle,
//                       color: Colors.blue,
//                       size: 20,
//                     ),
//                   ),
//                   if (_destinationPos != null)
//                     Marker(
//                       point: _destinationPos!,
//                       child: const Icon(
//                         Icons.location_on,
//                         color: Colors.red,
//                         size: 35,
//                       ),
//                     ),
//                 ],
//               ),
//             ],
//           ),

//           // Transparent Search Header
//           Positioned(
//             top: 50,
//             left: 15,
//             right: 15,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 15),
//               decoration: BoxDecoration(
//                 color: Colors.white.withOpacity(0.95),
//                 borderRadius: BorderRadius.circular(15),
//                 boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
//               ),
//               child: TextField(
//                 controller: _searchController,
//                 decoration: const InputDecoration(
//                   hintText: "Search Destination",
//                   border: InputBorder.none,
//                   icon: Icon(Icons.search, size: 18),
//                 ),
//                 onChanged: (val) {
//                   if (_debounce?.isActive ?? false) _debounce!.cancel();
//                   _debounce = Timer(const Duration(milliseconds: 600), () async {
//                     final response = await http.get(
//                       Uri.parse(
//                         'https://nominatim.openstreetmap.org/search?q=$val&format=json&limit=3',
//                       ),
//                       headers: {'User-Agent': 'Flutter_Nav_Search'},
//                     );
//                     if (response.statusCode == 200)
//                       setState(
//                         () => _searchResults = json.decode(response.body),
//                       );
//                   });
//                 },
//               ),
//             ),
//           ),

//           // Search Results
//           if (_searchResults.isNotEmpty)
//             Positioned(
//               top: 105,
//               left: 20,
//               right: 20,
//               child: Container(
//                 color: Colors.white,
//                 child: Column(
//                   children:
//                       _searchResults
//                           .map(
//                             (item) => ListTile(
//                               title: Text(item['display_name'], maxLines: 1),
//                               onTap:
//                                   () => _getRoute(
//                                     ll.LatLng(
//                                       double.parse(item['lat']),
//                                       double.parse(item['lon']),
//                                     ),
//                                     name: item['display_name'],
//                                   ),
//                             ),
//                           )
//                           .toList(),
//                 ),
//               ),
//             ),

//           // Speed Badge
//           Positioned(
//             top: 110,
//             left: 15,
//             child: Chip(
//               backgroundColor: Colors.blueAccent,
//               label: Text(
//                 "${_currentSpeed.toInt()} km/h",
//                 style: const TextStyle(color: Colors.white, fontSize: 10),
//               ),
//             ),
//           ),

//           // New Compact Bottom Navigation Info
//           Positioned(
//             bottom: 25,
//             left: 15,
//             right: 15,
//             child: Container(
//               padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(20),
//                 boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 15)],
//               ),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Row(
//                     children: [
//                       const Icon(Icons.gps_fixed, color: Colors.blue, size: 16),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           _currentAddress,
//                           style: const TextStyle(
//                             fontSize: 12,
//                             color: Colors.blueGrey,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                       IconButton(
//                         icon: const Icon(Icons.refresh, size: 16),
//                         onPressed:
//                             () =>
//                                 _fetchAddressName(_currentPos, isCurrent: true),
//                       ),
//                     ],
//                   ),
//                   const Divider(),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text(
//                               _destinationAddress,
//                               style: const TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 14,
//                               ),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                             if (_destinationPos != null)
//                               Text(
//                                 "$_distanceRemaining away",
//                                 style: const TextStyle(
//                                   fontSize: 11,
//                                   color: Colors.grey,
//                                 ),
//                               ),
//                           ],
//                         ),
//                       ),
//                       if (_destinationPos != null)
//                         Container(
//                           padding: const EdgeInsets.all(8),
//                           decoration: BoxDecoration(
//                             color: Colors.blue.withOpacity(0.1),
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                           child: Text(
//                             _timeRemaining,
//                             style: const TextStyle(
//                               color: Colors.blue,
//                               fontWeight: FontWeight.bold,
//                             ),
//                           ),
//                         ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           if (_isLoading) const Center(child: CircularProgressIndicator()),
//         ],
//       ),
//       floatingActionButton: Padding(
//         padding: const EdgeInsets.only(bottom: 145),
//         child: FloatingActionButton(
//           onPressed: () => _mapController.move(_currentPos, 16),
//           mini: true,
//           child: const Icon(Icons.my_location),
//         ),
//       ),
//     );
//   }
// }

// import 'package:flutter/material.dart';
// import 'package:flutter_map/flutter_map.dart';
// import 'package:latlong2/latlong.dart' as ll;
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'dart:convert';
// import 'dart:async';

// class MapsScreen extends StatefulWidget {
//   final String siteName;

//   const MapsScreen({super.key, required this.siteName});

//   @override
//   State<MapsScreen> createState() => _MapsScreenState();
// }

// class _MapsScreenState extends State<MapsScreen> {
//   // Default position (Pune/Satara area as placeholder)
//   ll.LatLng _currentPos = const ll.LatLng(17.6805, 74.0006);
//   ll.LatLng? _destinationPos;

//   String _currentAddress = "Locating you...";
//   String _destinationAddress = "Fetching destination...";

//   String _distanceRemaining = "0.0 km";
//   String _timeRemaining = "0 min";
//   double _currentSpeed = 0.0;

//   List<ll.LatLng> _routePoints = [];
//   final MapController _mapController = MapController();
//   StreamSubscription<Position>? _positionStream;
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _startNavigation();
//   }

//   Future<void> _startNavigation() async {
//     await _initLocationTracking();
//     await _getDestinationFromFirestore();
//   }

//   @override
//   void dispose() {
//     _positionStream?.cancel();
//     super.dispose();
//   }

//   // 1. Get Current Location
//   Future<void> _initLocationTracking() async {
//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//     }

//     Position pos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );

//     if (mounted) {
//       setState(() {
//         _currentPos = ll.LatLng(pos.latitude, pos.longitude);
//         _isLoading = false;
//       });
//       _fetchAddressName(_currentPos, isCurrent: true);
//     }

//     _positionStream = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.bestForNavigation,
//         distanceFilter: 10,
//       ),
//     ).listen((Position position) {
//       if (!mounted) return;
//       setState(() {
//         _currentPos = ll.LatLng(position.latitude, position.longitude);
//         _currentSpeed = (position.speed * 3.6).clamp(0, 200);
//       });
//       if (_destinationPos != null) {
//         _getRoute(_destinationPos!, updateOnly: true);
//       }
//     });
//   }

//   // 2. Get Destination from Firestore (Using 'lat' and 'lng' fields)
//   // 2. Get Destination from Firestore (Universal for all sites)
//   Future<void> _getDestinationFromFirestore() async {
//     try {
//       // 1. Naav clean kara (Extra spaces kadha ani small case kara)
//       String searchName = widget.siteName.trim().toLowerCase();
//       print("Searching for: '$searchName'"); // Debugging sathi check kara

//       final snapshot =
//           await FirebaseFirestore.instance
//               .collection('heritage_sites') // 2. Collection naav check kara
//               .where('name', isEqualTo: searchName)
//               .get();

//       if (snapshot.docs.isNotEmpty) {
//         final data = snapshot.docs.first.data();
//         print("Data found: $data"); // Check kara data yetoय ka

//         // 3. Firestore madhe 'lat' ani 'lng' hech naave pahijet
//         double lat = (data['lat'] ?? 0.0).toDouble();
//         double lng = (data['lng'] ?? 0.0).toDouble();

//         if (lat != 0.0) {
//           setState(() {
//             _destinationPos = ll.LatLng(lat, lng);
//             _destinationAddress = widget.siteName.toUpperCase();
//             _isLoading = false;
//           });
//           _getRoute(_destinationPos!);
//           _mapController.move(_destinationPos!, 14);
//         }
//       } else {
//         print("No match found in Firestore for $searchName");
//         setState(() {
//           _destinationAddress = "Site not found in DB";
//           _isLoading = false;
//         });
//       }
//     } catch (e) {
//       print("Firestore Error: $e");
//       setState(() => _isLoading = false);
//     }
//   }

//   Future<void> _fetchAddressName(
//     ll.LatLng pos, {
//     required bool isCurrent,
//   }) async {
//     try {
//       final url = Uri.parse(
//         'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18',
//       );
//       final response = await http.get(
//         url,
//         headers: {'User-Agent': 'Heritage_App'},
//       );

//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         String full = data['display_name'] ?? "Unknown";
//         List<String> parts = full.split(',');
//         String short =
//             parts.length > 2 ? "${parts[0].trim()}, ${parts[1].trim()}" : full;

//         if (mounted) setState(() => _currentAddress = short);
//       }
//     } catch (e) {
//       debugPrint(e.toString());
//     }
//   }

//   Future<void> _getRoute(ll.LatLng dest, {bool updateOnly = false}) async {
//     final url = Uri.parse(
//       'https://router.project-osrm.org/route/v1/driving/${_currentPos.longitude},${_currentPos.latitude};${dest.longitude},${dest.latitude}?overview=full&geometries=geojson',
//     );
//     try {
//       final response = await http.get(url);
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         if (data['routes'].isEmpty) return;
//         final route = data['routes'][0];
//         if (mounted) {
//           setState(() {
//             _distanceRemaining =
//                 "${(route['distance'] / 1000).toStringAsFixed(1)} km";
//             _timeRemaining = "${(route['duration'] / 60).round()} min";
//             _routePoints =
//                 (route['geometry']['coordinates'] as List)
//                     .map((p) => ll.LatLng(p[1], p[0]))
//                     .toList();
//             if (!updateOnly) {
//               _mapController.move(_currentPos, 14);
//             }
//           });
//         }
//       }
//     } catch (e) {
//       debugPrint(e.toString());
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text("Navigation", style: TextStyle(color: Colors.white)),
//         backgroundColor: Colors.deepPurple,
//         iconTheme: const IconThemeData(color: Colors.white),
//       ),
//       body: Stack(
//         children: [
//           FlutterMap(
//             mapController: _mapController,
//             options: MapOptions(initialCenter: _currentPos, initialZoom: 15),
//             children: [
//               TileLayer(
//                 urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
//               ),
//               if (_routePoints.isNotEmpty)
//                 PolylineLayer(
//                   polylines: [
//                     Polyline(
//                       points: _routePoints,
//                       color: Colors.blueAccent,
//                       strokeWidth: 5,
//                     ),
//                   ],
//                 ),
//               MarkerLayer(
//                 markers: [
//                   Marker(
//                     point: _currentPos,
//                     width: 40,
//                     height: 40,
//                     child: const Icon(
//                       Icons.navigation,
//                       color: Colors.blue,
//                       size: 30,
//                     ),
//                   ),
//                   if (_destinationPos != null)
//                     Marker(
//                       point: _destinationPos!,
//                       width: 40,
//                       height: 40,
//                       child: const Icon(
//                         Icons.location_on,
//                         color: Colors.red,
//                         size: 40,
//                       ),
//                     ),
//                 ],
//               ),
//             ],
//           ),

//           // Speed Badge
//           Positioned(
//             top: 20,
//             left: 15,
//             child: Chip(
//               backgroundColor: Colors.deepPurple,
//               label: Text(
//                 "${_currentSpeed.toInt()} km/h",
//                 style: const TextStyle(color: Colors.white, fontSize: 12),
//               ),
//             ),
//           ),

//           // Bottom Info Card
//           Positioned(
//             bottom: 25,
//             left: 15,
//             right: 15,
//             child: Container(
//               padding: const EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 color: Colors.white,
//                 borderRadius: BorderRadius.circular(20),
//                 boxShadow: const [
//                   BoxShadow(color: Colors.black26, blurRadius: 10),
//                 ],
//               ),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Row(
//                     children: [
//                       const Icon(
//                         Icons.my_location,
//                         color: Colors.blue,
//                         size: 18,
//                       ),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           _currentAddress,
//                           style: const TextStyle(fontSize: 13),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const Divider(height: 25),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             _destinationAddress,
//                             style: const TextStyle(
//                               fontWeight: FontWeight.bold,
//                               fontSize: 16,
//                             ),
//                           ),
//                           Text(
//                             "Distance: $_distanceRemaining",
//                             style: const TextStyle(color: Colors.grey),
//                           ),
//                         ],
//                       ),
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 12,
//                           vertical: 8,
//                         ),
//                         decoration: BoxDecoration(
//                           color: Colors.blue.withOpacity(0.1),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: Text(
//                           _timeRemaining,
//                           style: const TextStyle(
//                             color: Colors.blue,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           if (_isLoading) const Center(child: CircularProgressIndicator()),
//         ],
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:async';

class MapsScreen extends StatefulWidget {
  final String siteName;

  const MapsScreen({super.key, required this.siteName});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  ll.LatLng _currentPos = const ll.LatLng(17.6805, 74.0006);
  ll.LatLng? _destinationPos;

  String _currentAddress = "Locating you...";
  String _destinationAddress = "Fetching destination...";

  String _distanceRemaining = "0.0 km";
  String _timeRemaining = "0 min"; // He dynamically change hoil
  double _currentSpeed = 0.0;

  List<ll.LatLng> _routePoints = [];
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _positionStream;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _startNavigation();
  }

  Future<void> _startNavigation() async {
    await _initLocationTracking();
    await _getDestinationFromFirestore();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _initLocationTracking() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    Position pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    if (mounted) {
      setState(() {
        _currentPos = ll.LatLng(pos.latitude, pos.longitude);
        _isLoading = false;
      });
      _fetchAddressName(_currentPos, isCurrent: true);
    }

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      if (!mounted) return;
      setState(() {
        _currentPos = ll.LatLng(position.latitude, position.longitude);
        _currentSpeed = (position.speed * 3.6).clamp(0, 200);
      });
      if (_destinationPos != null) {
        _getRoute(_destinationPos!, updateOnly: true);
      }
    });
  }

  Future<void> _getDestinationFromFirestore() async {
    try {
      String searchName = widget.siteName.trim().toLowerCase();
      print("Searching for: '$searchName'");

      final snapshot =
          await FirebaseFirestore.instance
              .collection('heritage_sites')
              .where('name', isEqualTo: searchName)
              .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        double lat = (data['lat'] ?? 0.0).toDouble();
        double lng = (data['lng'] ?? 0.0).toDouble();

        if (lat != 0.0) {
          setState(() {
            _destinationPos = ll.LatLng(lat, lng);
            _destinationAddress = widget.siteName.toUpperCase();
            _isLoading = false;
          });
          _getRoute(_destinationPos!);
          _mapController.move(_destinationPos!, 14);
        }
      } else {
        setState(() {
          _destinationAddress = "Site not found in DB";
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Firestore Error: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchAddressName(
    ll.LatLng pos, {
    required bool isCurrent,
  }) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${pos.latitude}&lon=${pos.longitude}&zoom=18',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'Heritage_App'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        String full = data['display_name'] ?? "Unknown";
        List<String> parts = full.split(',');
        String short =
            parts.length > 2 ? "${parts[0].trim()}, ${parts[1].trim()}" : full;
        if (mounted) setState(() => _currentAddress = short);
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> _getRoute(ll.LatLng dest, {bool updateOnly = false}) async {
    final url = Uri.parse(
      'https://router.project-osrm.org/route/v1/driving/${_currentPos.longitude},${_currentPos.latitude};${dest.longitude},${dest.latitude}?overview=full&geometries=geojson',
    );
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'].isEmpty) return;
        final route = data['routes'][0];

        if (mounted) {
          // 🔥 Updated Logic: Minutes to Hours conversion
          int totalMinutes = (route['duration'] / 60).round();
          int hours = totalMinutes ~/ 60;
          int remainingMinutes = totalMinutes % 60;

          setState(() {
            _distanceRemaining =
                "${(route['distance'] / 1000).toStringAsFixed(1)} km";

            // Format time display
            if (hours > 0) {
              _timeRemaining = "${hours}h ${remainingMinutes}m";
            } else {
              _timeRemaining = "$totalMinutes min";
            }

            _routePoints =
                (route['geometry']['coordinates'] as List)
                    .map((p) => ll.LatLng(p[1], p[0]))
                    .toList();
            if (!updateOnly) {
              _mapController.move(_currentPos, 14);
            }
          });
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Navigation", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.deepPurple,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(initialCenter: _currentPos, initialZoom: 15),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: Colors.blueAccent,
                      strokeWidth: 5,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentPos,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.navigation,
                      color: Colors.blue,
                      size: 30,
                    ),
                  ),
                  if (_destinationPos != null)
                    Marker(
                      point: _destinationPos!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 20,
            left: 15,
            child: Chip(
              backgroundColor: Colors.deepPurple,
              label: Text(
                "${_currentSpeed.toInt()} km/h",
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          Positioned(
            bottom: 25,
            left: 15,
            right: 15,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 10),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _currentAddress,
                          style: const TextStyle(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _destinationAddress,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            "Distance: $_distanceRemaining",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _timeRemaining,
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
