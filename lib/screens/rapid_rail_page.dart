import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:photo_view/photo_view.dart';

class RapidRailPage extends StatefulWidget {
  @override
  _RapidRailPageState createState() => _RapidRailPageState();
}

class _RapidRailPageState extends State<RapidRailPage> with SingleTickerProviderStateMixin {
  List<dynamic> serviceStatusData = [];
  List<dynamic> spotterStatusData = [];
  bool isServiceLoading = true;
  bool isSpotterLoading = true;
  String currentTimestamp = '';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchServiceStatus();
    fetchSpotterStatus();
    updateCurrentTimestamp();
  }

  Future<void> fetchServiceStatus() async {
    final url = Uri.parse('https://api.mtrec.name.my/api/servicestatus');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          serviceStatusData = data['Data'];
          isServiceLoading = false;
        });
      } else {
        setState(() => isServiceLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load service status')),
        );
      }
    } catch (e) {
      setState(() => isServiceLoading = false);
      print('Error fetching service status: $e');
    }
  }

  Future<void> fetchSpotterStatus() async {
    final url = Uri.parse('https://api.mtrec.name.my/api/spottersstatus');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          spotterStatusData = data['Data'];
          isSpotterLoading = false;
        });
      } else {
        setState(() => isSpotterLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load spotter status')),
        );
      }
    } catch (e) {
      setState(() => isSpotterLoading = false);
      print('Error fetching spotter status: $e');
    }
  }

  void _showImageDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: PhotoView(
            imageProvider: AssetImage('routes/rapidrail.jpg'),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 2,
            backgroundDecoration: BoxDecoration(
              color: Colors.transparent,
            ),
          ),
        );
      },
    );
  }

void updateCurrentTimestamp() {
  final now = DateTime.now();
  final formattedHour = now.hour.toString().padLeft(2, '0');  // Pad hour with leading zero if needed
  final formattedMinute = now.minute.toString().padLeft(2, '0');  // Pad minute with leading zero if needed
  final formattedDate = "$formattedHour:$formattedMinute ${now.hour < 12 ? 'AM' : 'PM'}";
  
  setState(() {
    currentTimestamp = formattedDate;
  });
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("RapidRail Status"),
        bottom: TabBar(
          labelColor: Colors.white,
          unselectedLabelColor: Colors.grey[500],
          controller: _tabController,
          tabs: [
            Tab(text: "Service Status"),
            Tab(text: "Spotter Status"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildServiceStatusTab(),
          _buildSpotterStatusTab(),
        ],
      ),
    );
  }

  Widget _buildServiceStatusTab() {
    return isServiceLoading
        ? Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Current Service Status as of $currentTimestamp',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                _buildServiceStatusList(serviceStatusData),
                GestureDetector(
                  onTap: () => _showImageDialog(context),
                  child: Container(
                    height: 300,
                    child: Image.asset(
                      'routes/rapidrail.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ),
          );
  }

  Widget _buildSpotterStatusTab() {
    return isSpotterLoading
        ? Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Current Spotter Status as of $currentTimestamp',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                _buildSpotterStatusList(spotterStatusData),
              ],
            ),
          );
  }

  Widget _buildServiceStatusList(List<dynamic> data) {
    return Column(
      children: data.map((line) {
        String lineName = line['Line'] ?? 'Unknown Line';
        String status = line['Status'] ?? 'No Status Available';
        String? lineColourHex = line['Line_Colour'];
        String? statusColour = line['Status_Colour'];

        return Card(
          color: lineColourHex != null
              ? Color(int.parse('0xff${lineColourHex}'))
              : Colors.grey.shade200,
          child: ListTile(
            title: Text(
              lineName,
              style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              status,
              style: TextStyle(color: Colors.grey),
            ),
            trailing: Icon(
              Icons.circle,
              color: _getStatusColor(statusColour,status),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSpotterStatusList(List<dynamic> data) {
    return Column(
      children: data.map((line) {
        String lineName = line['line'] ?? 'Unknown Line';
        String notSpotted = line['Not_Spotted'] ?? '0';
        String inService = line['In_Service'] ?? '0';
        String decommissioned = line['Decommissioned'] ?? '0';

        return Card(
          child: ListTile(
            title: Text(
              lineName,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text("Not Spotted: $notSpotted, In Service: $inService, Decommissioned: $decommissioned"),
          ),
        );
      }).toList(),
    );
  }

  Color _getStatusColor(String? statusColour, String status) {
  if (status == 'Normal Service') {
    return Colors.green; // Green for normal service
  }

  // Check for other statuses and return the corresponding color
  if (statusColour != null) {
    // If a specific status color is provided
    try {
      return Color(int.parse('0xff$statusColour'));
    } catch (e) {
      return Colors.grey; // Default color if parsing fails
    }
  }

  // Default color if no specific color is provided
  return Colors.grey;
}
}
