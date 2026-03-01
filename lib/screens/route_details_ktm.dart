import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:open_file/open_file.dart';
import 'package:http/http.dart' as http;
import 'package:archive/archive.dart';

class RouteDetailKTMPage extends StatefulWidget {
  final String selectedCategory;

  // Constructor with named parameters
  RouteDetailKTMPage({
    required this.selectedCategory,  
  });

  @override
  _RouteDetailKTMPageState createState() => _RouteDetailKTMPageState();
}

class _RouteDetailKTMPageState extends State<RouteDetailKTMPage> {
  List<Map<String, String>>? _transportData;  // To hold routes data in map form
  List<Map<String, String>>? _agencyData;     // To hold agency data
  List<List<dynamic>>? stopsData;
  List<List<dynamic>>? stopTimesData;
  List<List<dynamic>>? tripsData;
  List<List<dynamic>>? calendarData;
  bool _isLoading = true;
    GoogleMapController? mapController;
  Position? _currentPosition;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _isNavigating = false;
  String? _gtfsUrl;

@override
void initState() {
  super.initState();
  _isLoading = true;
  _fetchGTFSUrl(widget.selectedCategory);
  _getCurrentLocation();
  _setupMarkers();
}
 void _fetchGTFSUrl(String category) async {

  switch (category) {
    case 'KTM':
      _gtfsUrl = 'https://api.data.gov.my/gtfs-static/ktmb';
      break;
    case 'MyBas':
      _gtfsUrl = 'https://api.data.gov.my/gtfs-static/mybas-johor';
      break;
    case 'MRT':
      _gtfsUrl = null;
      return;
    case 'MyRapid':
      _launchUrl('https://myrapidbus.prasarana.com.my/kiosk?route=805&bus=');
      break;
    default:
      print('Invalid category selected');
      return;
  }

  try {
    // 如果有GTFS URL，进行请求
    if (_gtfsUrl != null) {
      final response = await http.get(Uri.parse(_gtfsUrl!));
      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/transport_data.zip');
        await file.writeAsBytes(response.bodyBytes);

        final bytes = await file.readAsBytes();
        final archive = ZipDecoder().decodeBytes(bytes);

        for (var file in archive) {
          if (file.isFile) {
            final data = file.content as List<int>;
            final extractedFile = File('${tempDir.path}/${file.name}');
            await extractedFile.writeAsBytes(data);
            print('Extracted file: ${file.name}');
            await _parseGTFSFiles();
          }
        }
      } else {
        print('Failed to load transport data: ${response.statusCode}');
      }
    }
  } catch (e) {
    print('Error fetching transport data: $e');
  }

  setState(() {
    _isLoading = false;  // 加载完成时关闭加载动画
  });
}
  void _launchUrl(String url) async {
      try {
    final Uri uri = Uri.parse(url);
     await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    print('Error: $e');
  }
  }

Future<void> _parseGTFSFiles() async {
  
  final tempDir = await getTemporaryDirectory();

  final routesFile = File('${tempDir.path}/routes.txt');
  final stopsFile = File('${tempDir.path}/stops.txt');
  if (await routesFile.exists()) {
    final lines = await routesFile.readAsLines();
    final headers = lines.first.split(',');

    final agencyIndex = headers.indexOf('agency_id');
    final routeNameIndex = headers.indexOf('route_long_name');
    final routeTypeIndex = headers.indexOf('route_type');

    setState(() {
      _transportData = lines.skip(1).map((line) {
        final values = line.split(',');
        return {
          'agency_id': values[agencyIndex],
          'route_name': values[routeNameIndex],
          'route_type': values[routeTypeIndex],  // Add any additional data you need
        };
      }).toList();
    });
  }

    if (await stopsFile.exists()) {
      final lines = await stopsFile.readAsLines();
      final headers = lines.first.split(',');

      final stopIdIndex = headers.indexOf('stop_id');
      final stopNameIndex = headers.indexOf('stop_name');
      final stopLatIndex = headers.indexOf('stop_lat');
      final stopLonIndex = headers.indexOf('stop_lon');

      setState(() {
        stopsData = lines.skip(1).map((line) {
          final values = line.split(',');
          return [
            values[stopIdIndex],  // stop_id
            values[stopNameIndex], // stop_name
            values[stopLatIndex],  // stop_lat
            values[stopLonIndex],  // stop_lon
          ];
        }).toList();

        // Convert stops to markers for the map
        _markers = stopsData!.map((stop) {
          return Marker(
            markerId: MarkerId(stop[0]), // Use stop_id as the marker id
            position: LatLng(double.parse(stop[2]), double.parse(stop[3])), // LatLng
            infoWindow: InfoWindow(
              title: stop[1], // Stop Name
              snippet: 'Lat: ${stop[2]}, Long: ${stop[3]}',
            ),
            
          );
        }).toSet();

      });
    }

}


  Future<void> loadGTFSData() async {
    final tempDir = await getTemporaryDirectory();
    final routesFile = File('${tempDir.path}/routes.txt');
    final stopsFile = File('${tempDir.path}/stops.txt');
    final stopTimesFile = File('${tempDir.path}/stop_times.txt');
    final tripsFile = File('${tempDir.path}/trips.txt');
    final calendarFile = File('${tempDir.path}/calendar.txt');
    final agencyFile = File('${tempDir.path}/agency.txt');

    // Read and parse routes.txt file
    if (await routesFile.exists()) {
      final lines = await routesFile.readAsLines();
      final headers = lines.first.split(',');  // Get headers from the first line

      final agencyIndex = headers.indexOf('agency_id');
      final routeNameIndex = headers.indexOf('route_long_name');

      setState(() {
        _transportData = lines.skip(1).map((line) {
          final values = line.split(',');
          return {
            'agency_id': values[agencyIndex],
            'route_name': values[routeNameIndex],
          };
        }).toList();
      });
    }

    // Read and parse agency.txt file
    if (await agencyFile.exists()) {
      final lines = await agencyFile.readAsLines();
      final headers = lines.first.split(',');
        

      final agencyIdIndex = headers.indexOf('agency_id');
      final agencyNameIndex = headers.indexOf('agency_name');
      final agencyUrlIndex = headers.indexOf('agency_url');

      setState(() {
        _agencyData = lines.skip(1).map((line) {
          final values = line.split(',');
          return {
            'agency_id': values[agencyIdIndex],
            'agency_name': values[agencyNameIndex],
            'agency_url': values[agencyUrlIndex],
          };
        }).toList();
      });
    }

    // Read and parse stops.txt file (optional)
    if (await stopsFile.exists()) {
      final lines = await stopsFile.readAsLines();
      final headers = lines.first.split(',');

      final stopIdIndex = headers.indexOf('stop_id');
      final stopNameIndex = headers.indexOf('stop_name');
      final stopLatIndex = headers.indexOf('stop_lat');
      final stopLonIndex = headers.indexOf('stop_lon');

      setState(() {
        stopsData = lines.skip(1).map((line) {
          final values = line.split(',');
          return [
            values[stopIdIndex],  // stop_id
            values[stopNameIndex], // stop_name
            values[stopLatIndex],  // stop_lat
            values[stopLonIndex],  // stop_lon
          ];
        }).toList();

        // Convert stops to markers for the map
        _markers = stopsData!.map((stop) {
          return Marker(
            markerId: MarkerId(stop[0]), // Use stop_id as the marker id
            position: LatLng(double.parse(stop[2]), double.parse(stop[3])), // LatLng
            infoWindow: InfoWindow(
              title: stop[1], // Stop Name
              snippet: 'Lat: ${stop[2]}, Long: ${stop[3]}',
            ),
            
          );
        }).toSet();

      });
    }

    // Read and parse stop_times.txt file (optional)
    if (await stopTimesFile.exists()) {
      final lines = await stopTimesFile.readAsLines();
      final headers = lines.first.split(',');

      final tripIdIndex = headers.indexOf('trip_id');
      final arrivalTimeIndex = headers.indexOf('arrival_time');
      final stopIdIndex = headers.indexOf('stop_id');

      setState(() {
        stopTimesData = lines.skip(1).map((line) {
          final values = line.split(',');
          return [
            values[tripIdIndex],  // trip_id
            values[arrivalTimeIndex], // arrival_time
            values[stopIdIndex],  // stop_id
          ];
        }).toList();
      });
    }

    // Read and parse trips.txt file (optional)
    if (await tripsFile.exists()) {
      final lines = await tripsFile.readAsLines();
      final headers = lines.first.split(',');

      final routeIdIndex = headers.indexOf('route_id');
      final serviceIdIndex = headers.indexOf('service_id');
      final tripIdIndex = headers.indexOf('trip_id');

      setState(() {
        tripsData = lines.skip(1).map((line) {
          final values = line.split(',');
          return [
            values[routeIdIndex],  // route_id
            values[serviceIdIndex], // service_id
            values[tripIdIndex],    // trip_id
          ];
        }).toList();
      });
    }

    setState(() {
      _isLoading = false;
    });
  }
 Future<void> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    LocationPermission permission = await Geolocator.checkPermission();

    if (!serviceEnabled || permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    _currentPosition = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      _markers.add(
        Marker(
          markerId: MarkerId('userLocation'),
          position: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
      );
    });

    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        15,
      ),
    );
  }
void _setupMarkers() {
  List<LatLng> stops = [
    LatLng(37.7749, -122.4194),
    LatLng(34.0522, -118.2437),
  ];

  for (int i = 0; i < stops.length; i++) {
    _markers.add(
      Marker(
        markerId: MarkerId('stop_$i'),
        position: stops[i],
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        onTap: () {
          print("Marker tapped: stop_$i at ${stops[i]}");
          _startNavigation(stops[i]);
        },
      ),
    );
  }

  setState(() {
    print("Markers loaded: ${_markers.length}");
  });
}


  getData(LatLng tapped) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Is this your correct location?"),
          content: Text("Location: $tapped"),
          actions: [
            Row(
              children: [
                TextButton(
                  child: Text('Yes'),
                  onPressed: () {
                    Navigator.pop(context);
                    _startNavigation(tapped);
                  },
                ),
                TextButton(
                  child: Text('No'),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
 
Future<void> _startNavigation(LatLng destination) async {
  if (_currentPosition == null) {
    print("Current position is not available");
    return;
  }

  // 创建路径的坐标点，包括当前位置和目标位置
  List<LatLng> coordinates = [
    LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
    destination,
  ];

  // 使用 generatePolyLineFromPoints 来生成路线
  _polylines.clear();
  Polyline polyline = Polyline(
    polylineId: PolylineId("route"),
    color: Colors.blue,
    width: 5,
    points: coordinates,
  );

  setState(() {
    _polylines.add(polyline);
    _isNavigating = true;
  });

  mapController?.animateCamera(
    CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(
          coordinates[0].latitude < coordinates[1].latitude
              ? coordinates[0].latitude
              : coordinates[1].latitude,
          coordinates[0].longitude < coordinates[1].longitude
              ? coordinates[0].longitude
              : coordinates[1].longitude,
        ),
        northeast: LatLng(
          coordinates[0].latitude > coordinates[1].latitude
              ? coordinates[0].latitude
              : coordinates[1].latitude,
          coordinates[0].longitude > coordinates[1].longitude
              ? coordinates[0].longitude
              : coordinates[1].longitude,
        ),
      ),
      50.0,
    ),
  );
}


Future<bool> _fileExists(String? routeName) async {
  if (routeName == null) return false; // Early return if routeName is null
  try {
    // Attempt to load the PDF file
    await rootBundle.load('routes/$routeName.pdf');
    return true;
  } catch (_) {
    try {
      // If PDF doesn't exist, check for PNG
      await rootBundle.load('routes/$routeName.png');
      return true;
    } catch (_) {
      // File not found
      return false;
    }
  }
}

void _downloadAndSaveFile(String routeName) async {
  String sanitizedRouteName = routeName.replaceAll('/', '');
  String pdfFileName = '$sanitizedRouteName.pdf';
  String pngFileName = '$sanitizedRouteName.png';

  try {
    // Check if the PDF file exists in assets
    ByteData data;
    try {
      data = await rootBundle.load('routes/$pdfFileName');
    } catch (_) {
      // If the PDF file does not exist, load the PNG file instead
      data = await rootBundle.load('routes/$pngFileName');
      pdfFileName = pngFileName;
    }

    // Get the app's document directory to save the file
    final appDocDir = await getApplicationDocumentsDirectory();
    final savedFile = File('${appDocDir.path}/$pdfFileName');

    // Write the asset data to a file
    await savedFile.writeAsBytes(data.buffer.asUint8List());
    print('File saved at: ${savedFile.path}');

    // After saving, open the file
    final result = await OpenFile.open(savedFile.path);

    // Optional: Handle any errors or issues opening the file
    if (result.type != ResultType.done) {
      print('Error opening file: ${result.message}');
    }
  } catch (e) {
    print("Download error: $e");
  }
}
void generatePolyLineFromPoints(List<LatLng> coordinates) {
  setState(() {
    _polylines.clear();
    _polylines.add(
      Polyline(
        polylineId: PolylineId('route_polyline'),
        points: coordinates,
        width: 5,
        color: Colors.blue,
      ),
    );
  });
}


 @override
Widget build(BuildContext context) {
  if (_isLoading) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.selectedCategory),
      ),
      body: Center(child: CircularProgressIndicator()),
    );
  }

  return Scaffold(
    appBar: AppBar(
      title: Text(widget.selectedCategory),
    ),
    body: ListView(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
  columns: const [
    DataColumn(label: Text('Route Name',style: TextStyle(fontWeight: FontWeight.bold))),  
    // Add more columns as needed
  ],
  rows: List.generate(
    _transportData?.length ?? 0,
    (index) {
      final route = _transportData?[index];

      if (route == null) {
        return DataRow(cells: [
                  DataCell(
                    FutureBuilder<bool>(
                      future: _fileExists(route!['route_name']),
                      builder: (context, snapshot) {
                        final isFileAvailable = snapshot.data ?? false;
                        return GestureDetector(
                          onTap: () {
                             _downloadAndSaveFile(route!['route_name']!);
                          },
                          child: Text(
                            route['route_name'] ?? '-',
                            style: TextStyle(
                              color: isFileAvailable ? Colors.blue : Colors.black,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ]);
      }

      // Find matching agency data or provide a default if not found
      final agency = _agencyData?.firstWhere(
        (agency) => agency['agency_id'] == route['agency_id'],
        orElse: () => {'agency_id': '-', 'agency_name': '-', 'agency_url': '-'},
      );

      // Replace this logic to show PDF on tap
      return DataRow(cells: [
        DataCell(
          GestureDetector(
            onTap: () {
              // Trigger the logic to display the PDF
              _downloadAndSaveFile(route['route_name']!);
            },
            child: Text(route['route_name'] ?? '-'), // Route Name
          ),
        ),
        // Additional cells for other data, if needed
      ]);
    },
  ),
),
        ),
        
        // Stops Information
        ListTile(title: Text('Stop Stations and Your Current Location:',style: TextStyle(fontWeight: FontWeight.bold,fontSize: 14),)),

       SizedBox(
          height: 300,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: GoogleMap(
              onMapCreated: (GoogleMapController controller) {
                mapController = controller;
                
                _getCurrentLocation(); // Initialize user's location on map load
              }, 
              
              initialCameraPosition: CameraPosition(
                target: LatLng(0, 0), // Default location, updated with _getCurrentLocation
                zoom: 10,
              ),
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              scrollGesturesEnabled: true,
              zoomGesturesEnabled: true, 
            ),
          ),
        ),


        
        // Additional data or widgets as needed
      ],
    ),
  );
}
}

