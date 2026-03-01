import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class FeedbackAdminPage extends StatefulWidget {
  @override
  _FeedbackAdminPageState createState() => _FeedbackAdminPageState();
}

class _FeedbackAdminPageState extends State<FeedbackAdminPage> {
  
  final DatabaseReference _feedbackRef = FirebaseDatabase.instance.ref().child('feedback');
   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> feedbackData = [];
  bool isLoading = true;


    @override
  void initState() {
    super.initState();
    _fetchFeedbackData();
  }


  Future<void> _fetchFeedbackData() async {
  try {
    DataSnapshot snapshot = await _feedbackRef.get();
    if (snapshot.exists) {
      Map<dynamic, dynamic> data = snapshot.value as Map<dynamic, dynamic>;
      setState(() {
        feedbackData = data.entries
            .map((entry) => {
                  'key': entry.key,
                  ...Map<String, dynamic>.from(entry.value as Map<dynamic, dynamic>)
                })
            .toList();
        isLoading = false;
      });
    } else {
      print('No feedback data found.');
      if(mounted)
      setState(() {
        feedbackData = [];
        isLoading = false;
      });
    }
  } catch (e) {
    print('Error fetching feedback data: $e');
    if(mounted)
    setState(() {
      isLoading = false;
    });
  }
}
 Future<String> _getProviderName(String providerId) async {
    try {
      DocumentSnapshot providerSnapshot = await _firestore.collection('users').doc(providerId).get();
      if (providerSnapshot.exists) {
        Map<String, dynamic>? providerData = providerSnapshot.data() as Map<String, dynamic>?;
        return providerData?['fullName'] ?? 'Unknown';
      } else {
        return 'Unknown';
      }
    } catch (e) {
      print('Error fetching provider name: $e');
      return 'Unknown';
    }
  }
   Future launchEmail({
    required String toEmail,
    required String subject,
    required String message,
  }) async {
    final url =
        "mailto:$toEmail?subject=${Uri.encodeFull(subject)}&body=${Uri.encodeFull(message)}";
    if (await canLaunch(url)) {
      await launch(url);
    }
  }
  Future<String> _getProviderEmail(String providerId) async {
    try {
      DocumentSnapshot providerSnapshot = await _firestore.collection('users').doc(providerId).get();
      if (providerSnapshot.exists) {
        Map<String, dynamic>? providerData = providerSnapshot.data() as Map<String, dynamic>?;
        return providerData?['email'] ?? 'Unknown';
      } else {
        return 'Unknown';
      }
    } catch (e) {
      print('Error fetching provider email: $e');
      return 'Unknown';
    }
  }
  @override
  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('Customer Feedback', style: GoogleFonts.poppins(color: Colors.white)),
        leading: IconButton(
          onPressed: () {
           Navigator.pop(context);
          },
          icon: Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      body: isLoading // Check loading state first
          ? Center(child: CircularProgressIndicator())
          : feedbackData!.isEmpty // If loading is complete, check if data is empty
              ? Center(
                  child: Text(
                    'No feedback data found.',
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                )
              : ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: feedbackData.length,
        itemBuilder: (context, index) {
          var item = feedbackData[index];
          
          // Combine both futures using Future.wait
          return FutureBuilder<List<String>>(
            future: Future.wait([
              _getProviderName(item['provider']),
              _getProviderEmail(item['provider']),
            ]),
            builder: (context, snapshot) {
              // Check if both futures are complete
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }
              
              // If there's an error or no data, handle it here
              if (!snapshot.hasData || snapshot.hasError) {
                return Text('Error loading data');
              }
              
              // Both provider name and email are available
              String providerName = snapshot.data![0];
              String providerEmail = snapshot.data![1];
              
              return _buildDataCard(item, providerName, providerEmail);
            },
          );
        },
              )
    );
    
  }
}
 Widget _buildDataCard(Map<String, dynamic> item, String providerName,String providerEmail) {
  String dateTimeString = item['dateTime'];
DateTime dateTime = DateTime.parse(dateTimeString);
String formattedDate = DateFormat('dd MMM yyyy hh:mm a').format(dateTime);
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      elevation: 4,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item['title'] ?? 'Unknown Title',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: Color(0xFF171A1F),
              ),
            ),
            SizedBox(height: 4),
            Text(
              item['description'],
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w400,
                fontSize: 14,
                color: Color(0xFF171A1F),
              ),
            ),
           
            SizedBox(height:4),
             Text(
              'Provider Name: $providerName',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: Color(0xFF9095A0),
              ),
            ),
            SizedBox(height:4),
           Row(
  children: [
    Text(
      'Provider Email Address: ',
      style: GoogleFonts.manrope(
        fontWeight: FontWeight.w400,
        fontSize: 12,
        color: Color(0xFF9095A0), // Default color for the text
      ),
    ),
    InkWell(
      onTap: () async {
        launchEmail(
          toEmail: "$providerEmail",
          subject: "Response to Your Feedback on Travel Buddy",
          message: """
Dear $providerName,

Thank you for your valuable feedback on Travel Buddy. We appreciate the time you took to share your thoughts with us.

[Optional: Here you can address specific feedback or concerns raised by the user, if any.]

If you have any further questions or suggestions, please feel free to reach out.

Best regards,  
Team .TXT  
Travel Buddy
          """,
        );
      },
      child: Text(
        providerEmail,
        style: GoogleFonts.manrope(
          fontWeight: FontWeight.w400,
          fontSize: 12,
          color: Colors.blue, // Set the email color to blue
          decoration: TextDecoration.underline, // Underline to indicate it’s clickable
        ),
      ),
    ),
  ],
),
 SizedBox(height: 4,),
            
           Text(
              formattedDate ,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w400,
                fontSize: 12,
                color: Colors.grey,
              ),
            ),

          ],
        ),
      ),
    );
  }
  Future launchEmail({
    required String toEmail,
    required String subject,
    required String message,
  }) async {
    final url =
        "mailto:$toEmail?subject=${Uri.encodeFull(subject)}&body=${Uri.encodeFull(message)}";
    if (await canLaunch(url)) {
      await launch(url);
    }
  }