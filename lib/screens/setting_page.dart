import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:travel_buddy/screens/change_password.dart';
import 'package:travel_buddy/screens/feedback_admin.dart';
import 'package:travel_buddy/screens/feedback_page.dart';
import 'package:travel_buddy/screens/login.dart';
import 'package:http/http.dart' as http;
import 'package:travel_buddy/services/chat_service.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SettingsPage extends StatefulWidget {
  SettingsPage();

  @override
  _SettingsPageState createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
// ... existing state fields ...
// (Note: I will only replace the part up to the start of the class to fix the structure)
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instanceFor(
    bucket: "travelbuddy-cdbf8.appspot.com",
  );

  final ImagePicker _picker = ImagePicker();
  String _fullName = '';
  String _email = '';
  String? _profilePicUrl;
  String _userType = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      // 获取当前用户
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        // 从Firestore中获取用户数据
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          // 确保小部件仍然挂载
          if (mounted) {
            setState(() {
              _fullName = userDoc.data().toString().contains('fullName')
                  ? userDoc['fullName']
                  : 'No Name';
              _email = userDoc.data().toString().contains('email')
                  ? userDoc['email']
                  : 'No Email';
              _profilePicUrl = userDoc.data().toString().contains('profilePic')
                  ? userDoc['profilePic']
                  : null;
              _userType = userDoc.data().toString().contains('userType')
                  ? userDoc['userType']
                  : null;
              _loading = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _fullName = 'User not found';
              _email = 'Email not found';
              _profilePicUrl = null;
              _loading = false;
            });
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _fullName = 'No user logged in';
            _email = 'No user logged in';
            _profilePicUrl = null;
            _loading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _fullName = 'Error fetching user data';
          _email = 'Error fetching user data';
          _profilePicUrl = null;
          _loading = false;
        });
      }
      print('Error fetching user data: $e');
    }
  }

  Future<void> _sendFCMPushNotification(
      List<String> deviceTokens, String title, String message) async {
    final String serverAccessTokenKey = await getAccessToken();
    String endpointFirebaseCloudMessaging =
        'https://fcm.googleapis.com/v1/projects/travelbuddy-cdbf8/messages:send';

    for (String deviceToken in deviceTokens) {
      final Map<String, dynamic> fcmMessage = {
        'message': {
          'token': deviceToken,
          'notification': {
            'title': title,
            'body': message,
          },
        },
      };

      try {
        final http.Response response = await http.post(
          Uri.parse(endpointFirebaseCloudMessaging),
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $serverAccessTokenKey',
          },
          body: jsonEncode(fcmMessage),
        );

        if (response.statusCode == 200) {
          print('Notification sent to $deviceToken successfully');
        } else {
          print(
              'Failed to send notification to $deviceToken: ${response.statusCode}: ${response.body}');
        }
      } catch (e) {
        print('Error occurred while sending notification to $deviceToken: $e');
      }
    }
  }

  Future<List<String>> _fetchAllUserDeviceTokens() async {
    List<String> deviceTokens = [];

    try {
      // Fetch all users from Firestore
      QuerySnapshot usersSnapshot =
          await FirebaseFirestore.instance.collection('users').get();

      for (var doc in usersSnapshot.docs) {
        // Ensure doc.data() is not null
        var data = doc.data() as Map<String,
            dynamic>?; // Casting to Map<String, dynamic> for null-safety

        if (data != null && data.containsKey('deviceToken')) {
          String? token = data['deviceToken'];
          if (token != null && token.isNotEmpty) {
            deviceTokens.add(token);
          }
        }
      }
    } catch (e) {
      print('Error fetching user device tokens: $e');
    }

    return deviceTokens;
  }

  static Future<String> getAccessToken() async {
    final String serviceAccountString =
        dotenv.env['FIREBASE_SERVICE_ACCOUNT_JSON'] ?? '{}';
    final serviceAccountJson = jsonDecode(serviceAccountString);

    List<String> scopes = [
      "https://www.googleapis.com/auth/userinfo.email",
      "https://www.googleapis.com/auth/firebase.database",
      "https://www.googleapis.com/auth/firebase.messaging"
    ];

    http.Client client = await auth.clientViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(serviceAccountJson),
      scopes,
    );

    auth.AccessCredentials credentials =
        await auth.obtainAccessCredentialsViaServiceAccount(
      auth.ServiceAccountCredentials.fromJson(serviceAccountJson),
      scopes,
      client,
    );
    client.close();

    return credentials.accessToken.data;
  }

  Future<void> _uploadProfilePic() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return Center(
            child: CircularProgressIndicator(),
          );
        },
      );

      final XFile? pickedImage =
          await _picker.pickImage(source: ImageSource.gallery);

      if (pickedImage != null) {
        File imageFile = File(pickedImage.path);
        User? user = FirebaseAuth.instance.currentUser;

        if (user != null) {
          String filePath = 'profile_pics/${user.uid}.png';
          await _storage.ref(filePath).putFile(imageFile);

          String downloadURL = await _storage.ref(filePath).getDownloadURL();

          await _firestore.collection('users').doc(user.uid).update({
            'profilePic': downloadURL,
          });

          setState(() {
            _profilePicUrl = downloadURL;
          });
        }
      }
    } catch (e) {
      print('Error uploading profile picture: $e');
    } finally {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title:
            Text('Settings', style: GoogleFonts.poppins(color: Colors.white)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 20,
            ),
            GestureDetector(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage:
                        _profilePicUrl != null && _profilePicUrl!.isNotEmpty
                            ? NetworkImage(_profilePicUrl!)
                            : null,
                    backgroundColor: _profilePicUrl == null ||
                            _profilePicUrl!.isEmpty
                        ? Colors
                            .blue[100] // Light blue background for the initial
                        : Colors
                            .transparent, // No background if profile picture exists
                    child: _profilePicUrl == null || _profilePicUrl!.isEmpty
                        ? Text(
                            _fullName.isNotEmpty
                                ? _fullName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Colors
                                  .blue[800], // Dark blue text for contrast
                            ),
                          )
                        : null,
                    // Optional border for more definition
                    // Add this line if you want to visually separate the avatar
                    // foregroundColor: Colors.blueAccent,
                  ),
                  Positioned(
                    bottom: 0, // Adjust the position of the edit icon
                    right: 0,
                    child: GestureDetector(
                      onTap: _uploadProfilePic, // Change profile picture on tap
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: Colors
                            .indigo[900], // Set background color for the icon
                        child: Icon(
                          Icons.edit, // Edit icon
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 10,
            ),
            Text(
              _fullName,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              _email,
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Column(
              children: [
                Container(
                  margin: EdgeInsets.all(25),
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.indigo[50],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Change Password",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      GestureDetector(
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) =>
                                        ChangePasswordPage()));
                          },
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.black,
                          )),
                    ],
                  ),
                ),
                _userType == 'admin'
                    ? Container(
                        margin: EdgeInsets.all(25),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.indigo[50],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Announcement to User",
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black),
                            ),
                            GestureDetector(
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (BuildContext context) {
                                      TextEditingController titleController =
                                          TextEditingController();
                                      TextEditingController messageController =
                                          TextEditingController();

                                      return AlertDialog(
                                        // title: Text('Provide Your Feedback'),
                                        content: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            TextField(
                                              controller: titleController,
                                              decoration: InputDecoration(
                                                labelText: 'Title',
                                                // hintText: 'Enter title for announcement',
                                              ),
                                            ),
                                            SizedBox(height: 10),
                                            TextField(
                                              controller: messageController,
                                              decoration: InputDecoration(
                                                labelText: 'Message',
                                                // hintText: 'Enter your annoucment message',
                                              ),
                                              maxLines: 4,
                                            ),
                                          ],
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () {
                                              // Close the dialog without submitting
                                              Navigator.of(context).pop();
                                            },
                                            child: Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () async {
                                              String title =
                                                  titleController.text;
                                              String message =
                                                  messageController.text;
                                              List<String> deviceTokens =
                                                  await _fetchAllUserDeviceTokens();
                                              // Handle the feedback submission
                                              if (title.isNotEmpty &&
                                                  message.isNotEmpty) {
                                                print('Title: $title');
                                                print('Message: $message');
                                                _sendFCMPushNotification(
                                                    deviceTokens,
                                                    title,
                                                    message);

                                                // Close the dialog
                                                Navigator.of(context).pop();
                                              } else {
                                                // If either field is empty, show a message
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                      content: Text(
                                                          'Please fill out both fields')),
                                                );
                                              }
                                            },
                                            child: Text('Submit'),
                                          ),
                                        ],
                                      );
                                    },
                                  );
                                },
                                child: Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: Colors.black,
                                )),
                          ],
                        ),
                      )
                    : Container(),
                Container(
                  margin: EdgeInsets.all(25),
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Colors.indigo[50],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Feedback",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                      GestureDetector(
                          onTap: () {
                            _userType != 'admin'
                                ? Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => FeedbackPage()))
                                : Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            FeedbackAdminPage()));
                          },
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.black,
                          )),
                    ],
                  ),
                ),
              ],
            ),
            Container(
              padding: EdgeInsets.all(25),
              margin: EdgeInsets.fromLTRB(0, 32, 0, 15),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5)),
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: Text(
                          "Log Out",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        content: Text("Are you sure you want to log out?"),
                        actions: [
                          TextButton(
                            child: Text("No"),
                            onPressed: () {
                              Navigator.of(context).pop();
                            },
                          ),
                          TextButton(
                            child: Text("Yes"),
                            onPressed: () async {
                              Navigator.of(context).pop();
                              await _logout(context);
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 12),
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      'Log Out',
                      style: GoogleFonts.getFont(
                        'Poppins',
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        height: 1.4,
                        color: Color(0xFFFFFFFF),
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

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => LoginPage()),
      );
    } catch (e) {
      print('Error signing out: $e');
    }
  }
}
