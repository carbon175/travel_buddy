import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:travel_buddy/screens/chat_screen.dart';
import 'package:travel_buddy/screens/currency_convert.dart';
import 'package:travel_buddy/screens/language_translation.dart';
import 'package:travel_buddy/screens/diary_page.dart';
import 'package:travel_buddy/screens/rapid_rail_page.dart';
import 'package:travel_buddy/screens/route_details_ktm.dart';
import 'package:travel_buddy/screens/route_details_mybas.dart';
import 'package:travel_buddy/screens/schedule.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';
import 'package:flutter/services.dart' show rootBundle;
import 'package:travel_buddy/screens/setting_page.dart';
import 'package:open_file/open_file.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:location/location.dart';
import 'package:geolocator/geolocator.dart' as geolocator;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class HomePage extends StatefulWidget {
  HomePage();

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List _attractions = [];
  String _fullName = '';
  bool _loading = true;
  List<Widget>? _pages;
  int _selectedIndex = 0;
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late Timer _timer;
  bool _isLoadingTransport = true;
  TextEditingController _controller = TextEditingController();
  List<dynamic> _places = [];
  TextEditingController _searchController = TextEditingController();

  // Google Places API URL
  final String _googleApiUrl =
      "https://maps.googleapis.com/maps/api/place/textsearch/json";

  // API 密钥
  final String _apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  final List<Map<String, dynamic>> _transportCategories = [
    {'name': 'KTM', 'icon': Icons.train},
    {'name': 'MyBas', 'icon': Icons.directions_bus},
    {'name': 'MyRapid', 'icon': Icons.directions_bus},
    {'name': 'RapidRail', 'icon': Icons.directions_subway_filled_outlined},
  ];
  String _selectedCategory = ''; // Track the selected category

  final List<String> _imageList = [
    'images/malacca.jpg',
    'images/klcc.jpg',
    'images/langkawi.jpg',
    'images/masjid.jpg',
    'images/malacca2.png'
  ];

  final List<String> _imageLinks = [
    'https://maps.app.goo.gl/BcUy76q2Q86Sg35XA',
    'https://maps.app.goo.gl/Y9vv8BWhUqeeLRqm8',
    'https://maps.app.goo.gl/DLTnZ7SkR66GRZbn8',
    'https://maps.app.goo.gl/83VR5enYqZEPKUxC6',
    'https://maps.app.goo.gl/BZi2saLZdFUa7QoFA',
  ];

  final List<String> catNames = [
    'Currency',
    'Translator',
    'ToDo',
  ];

  final List<Color> catColor = [
    Color(0xFF1e212a),
    Color(0xFFeb4342),
    Color(0xFF167bdf),
  ];

  final List<Icon> catIcon = [
    Icon(Icons.attach_money_outlined, color: Colors.white, size: 30),
    Icon(Icons.language, color: Colors.white, size: 30),
    Icon(Icons.list_alt_outlined, color: Colors.white, size: 30),
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _startAutoScroll();
    _initializePages();
    //_fetchTransportData();
    _fetchNearbyAttractions();
    _searchController.addListener(() {
      _searchPlaces(_searchController.text); // Call search on text change
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _timer.cancel();
    super.dispose();
  }

  void _searchPlaces(String query) async {
    if (query.isEmpty) {
      setState(() {
        _places = [];
      });
      return;
    }

    final double latitude = 3.139003;
    final double longitude = 101.6869;

    final response = await http.get(
      Uri.parse(
          "$_googleApiUrl?query=$query&key=$_apiKey&location=$latitude,$longitude&radius=50000&region=my"),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      print("Data: ${data['results']}");

      // Manually filter results to ensure they are only within Malaysia's boundaries
      final List filteredPlaces = data['results'].where((place) {
        final lat = place['geometry']['location']['lat'];
        final lng = place['geometry']['location']['lng'];

        // Filter based on Malaysia's approximate lat/lng bounds
        return lat >= 0.85 && lat <= 7.5 && lng >= 98.0 && lng <= 120.0;
      }).toList();

      setState(() {
        _places = filteredPlaces;
      });
    } else {
      print('Error: ${response.statusCode}');
    }
  }

  Future<void> _fetchNearbyAttractions() async {
    geolocator.Position position;
    try {
      position = await geolocator.Geolocator.getCurrentPosition(
          desiredAccuracy: geolocator.LocationAccuracy.high);
    } catch (e) {
      print('Error fetching location: $e');
      return;
    }

    final double lat = position.latitude;
    final double lon = position.longitude;

    final String apiKey = dotenv.env['OPENTRIPMAP_API_KEY'] ?? '';

    final url =
        'https://api.opentripmap.com/0.1/en/places/radius?radius=5000&lon=$lon&lat=$lat&rate=2&apikey=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _attractions = data['features'] ?? [];
        });
      } else {
        print(
            'Failed to load nearby attractions. Status code: ${response.statusCode}');
        print('Response body: ${response.body}');
      }
    } catch (error) {
      print('Error making API call: $error');
    }
  }

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      print('Error: $e');
    }
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(Duration(seconds: 3), (timer) {
      if (_pageController.hasClients) {
        int nextPage = _pageController.page!.toInt() + 1;
        if (nextPage == _imageList.length) {
          // Wrap around to the first image if we are at the end
          _pageController.jumpToPage(0);
        } else {
          _pageController.nextPage(
              duration: Duration(milliseconds: 300), curve: Curves.easeIn);
        }
      }
    });
  }

  Future<void> _fetchUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          setState(() {
            _fullName = userDoc['fullName'] ?? 'No Name';
            _loading = false;
          });
        } else {
          setState(() {
            _fullName = 'User not found';
            _loading = false;
          });
        }
      } else {
        setState(() {
          _fullName = 'No user logged in';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _fullName = 'Error fetching user data';
        _loading = false;
      });
      print('Error fetching user data: $e');
    }
  }

  void _initializePages() async {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (mounted) {
        setState(() {
          _pages = [
            HomePage(),
            ChatPage(),
            DiaryPage(),
            SettingsPage(),
          ];
        });
      }
    }
  }

  void _onItemTapped(int index) {
    if (mounted) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _selectedIndex == 0
          ? AppBar(
              title: Text(
                'Hello, $_fullName!',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              automaticallyImplyLeading: false,
              centerTitle: false,
            )
          : null,
      body: _selectedIndex == 0
          ? SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    height: MediaQuery.sizeOf(context).height * 0.1,
                    decoration: BoxDecoration(
                      color: Colors.indigo[900],
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x26171A1F),
                          offset: Offset(0, 0),
                          blurRadius: 0.5,
                        ),
                        BoxShadow(
                          color: Color(0x33171A1F),
                          offset: Offset(0, 0),
                          blurRadius: 1,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: "Where you want to go",
                          hintStyle: TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.1),
                          prefixIcon: Icon(Icons.search, color: Colors.white),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        style: TextStyle(color: Colors.white),
                        onChanged: (query) {
                          // If the search query is empty, clear the places list immediately
                          if (query.isEmpty) {
                            setState(() {
                              _places =
                                  []; // Clear the list when query is empty
                            });
                          } else {
                            _searchPlaces(
                                query); // Perform the search when the query is not empty
                          }
                        },
                      ),
                    ),
                  ),
                  Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: _places.isNotEmpty
                          ? ListView.builder(
                              shrinkWrap: true,
                              itemCount: _places.length,
                              itemBuilder: (context, index) {
                                return ListTile(
                                  title: Text(
                                    _places[index]
                                        ['name'], // Display place name
                                    style: TextStyle(color: Colors.black),
                                  ),
                                  onTap: () {
                                    // Retrieve the place details from the selected search result
                                    String placeName = _places[index]['name'];
                                    String placeAddress = _places[index]
                                            ['formatted_address'] ??
                                        'Address not available';
                                    double latitude = _places[index]['geometry']
                                        ['location']['lat'];
                                    double longitude = _places[index]
                                        ['geometry']['location']['lng'];

                                    // Navigate to the PlaceDetailsPage and pass the place data
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => PlaceDetailsPage(
                                          placeName: placeName,
                                          placeAddress: placeAddress,
                                          latitude: latitude,
                                          longitude: longitude,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            )
                          : null),

                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Container(
                      width: double.infinity,
                      height: MediaQuery.sizeOf(context).height * 0.2,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _imageList.length,
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              _launchURL(
                                  _imageLinks[index]); // Open the link on tap
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                image: DecorationImage(
                                  image: AssetImage(_imageList[index]),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Container(
                      child: GridView.builder(
                        itemCount: catNames.length,
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: MediaQuery.of(context).size.width /
                              (MediaQuery.of(context).size.height / 2),
                        ),
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              if (catNames[index] == "Currency") {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            CurrencyConverterPage()));
                              }
                              if (catNames[index] == "Translator") {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            LanguageTranslationPage()));
                              }
                              if (catNames[index] == "ToDo") {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => ToDoPage()));
                              }
                            },
                            child: Container(
                              margin: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: catColor[index],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  catIcon[index],
                                  SizedBox(height: 10),
                                  Text(
                                    catNames[index],
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // 推荐标题
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Text(
                                  "Transportation",
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.black54),
                                ))),
                        Container(
                          height: 200,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _transportCategories.length,
                            itemBuilder: (context, index) {
                              var category = _transportCategories[index];
                              return GestureDetector(
                                onTap: () {
                                  _selectedCategory = category['name'];
                                  if (category['name'] == 'KTM') {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            RouteDetailKTMPage(
                                                selectedCategory:
                                                    _selectedCategory),
                                      ),
                                    );
                                  }
                                  if (category['name'] == 'MyBas') {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            RouteDetailMyBasPage(
                                                selectedCategory:
                                                    _selectedCategory),
                                      ),
                                    );
                                  }
                                  if (category['name'] == 'MyRapid') {
                                    _launchURL(
                                        'https://myrapidbus.prasarana.com.my/kiosk?route=805&bus=');
                                  }
                                  if (category['name'] == 'RapidRail') {
                                    Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (context) =>
                                                RapidRailPage()));
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Card(
                                    color: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 2,
                                    margin: EdgeInsets.symmetric(horizontal: 8),
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                          left: 20, right: 20),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            category['icon'],
                                            size: 80,
                                            color: Colors.indigo[
                                                900], // Customize icon color as needed
                                          ),
                                          SizedBox(height: 5),
                                          Text(
                                            category['name'],
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        _attractions.isNotEmpty
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    "Recommended",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ),
                              )
                            : Container(), // or SizedBox.shrink() if you want it to occupy no space

                        _attractions.isNotEmpty
                            ? Container(
                                height: 200,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _attractions.length,
                                  itemBuilder: (context, index) {
                                    var attraction = _attractions[index];
                                    double lat = attraction['geometry']
                                        ['coordinates'][1]; // 假设纬度在此位置
                                    double lon = attraction['geometry']
                                        ['coordinates'][0]; // 假设经度在此位置
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: GestureDetector(
                                        onTap: () {
                                          // 点击景点时打开 Google Maps
                                          final String url =
                                              'https://www.google.com/maps?q=$lat,$lon';
                                          _launchURL(url);
                                        },
                                        child: Card(
                                          margin: EdgeInsets.symmetric(
                                              horizontal:
                                                  10), // Margin between cards
                                          elevation:
                                              2, // Shadow effect for card
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      10)), // Rounded corners
                                          color: Colors
                                              .white, // White background to prevent too much empty space
                                          child: Container(
                                            padding: EdgeInsets.all(
                                                12), // Padding inside the card
                                            width:
                                                180, // Fixed width for consistency
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment
                                                      .start, // Left-align text
                                              mainAxisAlignment: MainAxisAlignment
                                                  .center, // Center content vertically
                                              children: [
                                                // Attraction name
                                                Text(
                                                  attraction['properties']
                                                          ['name'] ??
                                                      'Attraction',
                                                  style: TextStyle(
                                                    fontSize:
                                                        16, // Slightly smaller font for better fit
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black,
                                                  ),
                                                  overflow: TextOverflow
                                                      .ellipsis, // Truncate long names
                                                  maxLines: 3,
                                                ),
                                                SizedBox(
                                                    height:
                                                        8), // Space between name and rating

                                                // Rating and additional icons/labels
                                                if (attraction['properties']
                                                        ['rate'] !=
                                                    null)
                                                  Row(
                                                    children: [
                                                      Icon(Icons.star,
                                                          color: Colors.amber,
                                                          size:
                                                              18), // Star icon for rating
                                                      SizedBox(width: 4),
                                                      Text(
                                                        '${attraction['properties']['rate']}',
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color:
                                                              Colors.grey[600],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                SizedBox(
                                                    height:
                                                        8), // Add some space for visual balance

                                                // Optional: Add a relevant icon based on the attraction type
                                                Row(
                                                  children: [
                                                    // Example icon for location or nature
                                                    Icon(Icons.location_on,
                                                        color: Colors.blue,
                                                        size:
                                                            18), // Location icon
                                                    SizedBox(width: 4),
                                                    Text(
                                                      "Nearby", // Example label for location
                                                      style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.grey),
                                                    ),
                                                  ],
                                                ),
                                                SizedBox(height: 8),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                            : Container()
                      ],
                    ),
                  ),
                ],
              ),
            )
          : _pages?[_selectedIndex] ?? Container(),
      bottomNavigationBar: BottomAppBar(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            IconButton(
              icon: Icon(Icons.home),
              color: _selectedIndex == 0 ? Colors.indigo[900] : Colors.grey,
              onPressed: () => _onItemTapped(0),
            ),
            IconButton(
              icon: Icon(Icons.chat),
              color: _selectedIndex == 1 ? Colors.indigo[900] : Colors.grey,
              onPressed: () => _onItemTapped(1),
            ),
            IconButton(
              icon: Icon(Icons.text_snippet),
              color: _selectedIndex == 2 ? Colors.indigo[900] : Colors.grey,
              onPressed: () => _onItemTapped(2),
            ),
            IconButton(
              icon: Icon(Icons.settings),
              color: _selectedIndex == 3 ? Colors.indigo[900] : Colors.grey,
              onPressed: () => _onItemTapped(3),
            ),
          ],
        ),
      ),
    );
  }
}

class PlaceDetailsPage extends StatefulWidget {
  final String placeName;
  final String placeAddress;
  final double latitude;
  final double longitude;

  PlaceDetailsPage({
    required this.placeName,
    required this.placeAddress,
    required this.latitude,
    required this.longitude,
  });

  @override
  _PlaceDetailsPageState createState() => _PlaceDetailsPageState();
}

class _PlaceDetailsPageState extends State<PlaceDetailsPage> {
  late GoogleMapController _mapController;
  LocationData? _currentLocation;
  LatLng? _currentLatLng; // Make this nullable
  Set<Polyline> polylines = {}; // Set to hold polylines
  String travelTime = ''; // Define travelTime to store the total duration
  final List<String> _travelModes = [
    'driving',
    'walking',
    'bicycling',
    'transit'
  ]; // Available travel modes
  String _selectedMode = 'driving';
  String? mode;
  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  // Get the current location of the user
  Future<void> _getCurrentLocation() async {
    Location location = Location();
    bool _serviceEnabled;
    PermissionStatus _permissionGranted;

    // Check if location services are enabled
    _serviceEnabled = await location.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await location.requestService();
      if (!_serviceEnabled) {
        return;
      }
    }

    // Check for location permissions
    _permissionGranted = await location.hasPermission();
    if (_permissionGranted == PermissionStatus.denied) {
      _permissionGranted = await location.requestPermission();
      if (_permissionGranted != PermissionStatus.granted) {
        return;
      }
    }

    // Get the current location
    _currentLocation = await location.getLocation();
    setState(() {
      _currentLatLng =
          LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!);
    });

    // After getting the current location, fetch directions
    if (_currentLatLng != null) {
      _getDirections();
    }
  }

  Future<void> _getDirections() async {
    final String googleApiKey =
        dotenv.env['GOOGLE_MAPS_API_KEY'] ?? ''; // Use your own Google API key
    final origin = '${_currentLatLng!.latitude},${_currentLatLng!.longitude}';
    final destination = '${widget.latitude},${widget.longitude}';

    final directionsUrl = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?origin=$origin&destination=$destination&key=$googleApiKey');

    final response = await http.get(directionsUrl);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('API Response: $data'); // Print the full response to debug

      // Check if routes are present in the response
      if (data['routes'] != null && data['routes'].isNotEmpty) {
        final route =
            data['routes'][0]['legs'][0]; // Get the first route and leg

        // Print out the travel mode and duration for each step
        for (var step in route['steps']) {
          print('Mode: ${step['travel_mode']}');
          print('Duration: ${step['duration']['text']}');
        }

        // Check for polyline in the overview
        if (route['overview_polyline'] != null &&
            route['overview_polyline']['points'] != null) {
          final List<LatLng> polylineCoordinates =
              _decodePolyline(route['overview_polyline']['points']);
          setState(() {
            polylines.add(Polyline(
              polylineId: PolylineId('route'),
              points: polylineCoordinates,
              color: Colors.blue,
              width: 5,
            ));
          });
        } else {
          print('No overview polyline points found, checking steps...');

          // Check if polyline data exists in steps
          if (route['steps'] != null && route['steps'].isNotEmpty) {
            for (var step in route['steps']) {
              if (step['polyline'] != null &&
                  step['polyline']['points'] != null) {
                final List<LatLng> polylineCoordinates =
                    _decodePolyline(step['polyline']['points']);
                setState(() {
                  polylines.add(Polyline(
                    polylineId:
                        PolylineId('route-step-${step['distance']['text']}'),
                    points: polylineCoordinates,
                    color: Colors.blue,
                    width: 5,
                  ));
                });
              }
            }
          } else {
            print('No polyline points found in steps');
          }
        }

        // Display travel time and mode information in the UI (for example)
        setState(() {
          travelTime = route['duration']
              ['text']; // Total duration from start to destination
          mode = _selectedMode; // Mode of transport for the first step
        });
      } else {
        print('No routes found');
      }
    } else {
      print('Error: ${response.statusCode}');
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> polyline = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b;
      int shift = 0;
      int result = 0;
      do {
        b = encoded.codeUnitAt(index) - 63;
        index++;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = (result & 0x1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index) - 63;
        index++;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = (result & 0x1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      polyline.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return polyline;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.placeName)),
      body: _currentLatLng == null // Check if _currentLatLng is null
          ? Center(
              child:
                  CircularProgressIndicator()) // Show loading until location is fetched
          : Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    // Travel Time Widget
                    _buildInfoCard(
                      Icons.access_time,
                      'Travel Time',
                      travelTime ??
                          'Loading...', // Display travel time or placeholder text
                    ),
                    // Mode of Transport Widget
                    _buildInfoCard(
                      Icons.directions_car,
                      'Mode',
                      mode ?? 'Loading...', // Display mode or placeholder text
                    ),
                  ],
                ), // Display mode of transport
                Expanded(
                  child: GoogleMap(
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    initialCameraPosition: CameraPosition(
                      target: LatLng(widget.latitude, widget.longitude),
                      zoom: 12,
                    ),
                    markers: {
                      Marker(
                        markerId: MarkerId('userLocation'),
                        position: _currentLatLng!,
                        infoWindow: InfoWindow(title: 'Your Location'),
                      ),
                      Marker(
                        markerId: MarkerId('placeLocation'),
                        position: LatLng(widget.latitude, widget.longitude),
                        infoWindow: InfoWindow(
                          title: widget.placeName,
                          snippet: widget.placeAddress,
                        ),
                      ),
                    },
                    polylines:
                        polylines, // Pass polylines here to display on the map
                  ),
                ),
              ],
            ),
    );
  }
}

Widget _buildInfoCard(IconData icon, String title, String info) {
  return Card(
    elevation: 5,
    margin: EdgeInsets.symmetric(vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10), // Rounded corners for the card
    ),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Icon(icon,
              size: 30,
              color: Colors.blue), // Icon to represent the information
          SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              SizedBox(height: 4),
              Text(
                info,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
