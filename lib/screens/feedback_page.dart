import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
class FeedbackPage extends StatefulWidget {
  @override
  _FeedbackPageState createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  User? currentUser;
  String? _description;
  String? _title;
  String? _fullName;
  String? _email;
  final FirebaseAuth _auth = FirebaseAuth.instance;
   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DatabaseReference _database = FirebaseDatabase.instance.ref().child('feedback');
  TextEditingController _descriptionController = TextEditingController();
  TextEditingController _titleController = TextEditingController();
  TextEditingController _emailController = TextEditingController();
  TextEditingController _fullNameController = TextEditingController();
  

  @override
  void initState() {
    super.initState();
    currentUser = FirebaseAuth.instance.currentUser;
    _fetchUserInfo();
  }
   @override
  void dispose() {
        _titleController.dispose();
    _descriptionController.dispose();
    _emailController.dispose();
    _fullNameController.dispose();
    super.dispose();
  }
    Future<void> _fetchUserInfo() async {
    User? user = _auth.currentUser;
    if (user != null) {
      try {
        // Fetch user document from Firestore using UID
        DocumentSnapshot userDoc = await _firestore.collection('users').doc(user.uid).get();
        
        if (userDoc.exists && userDoc.data() != null) {
          String name = userDoc['fullName'];
          String email = userDoc['email'];
          setState(() {
            _emailController.text = email;
            _fullNameController.text = name;
          });
        } else {
          String email = '';
          String name='';
          setState(() {
            _emailController.text = email;
             _fullNameController.text = name;
          });
        }
      } catch (e) {
        print('Error fetching user email: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to fetch user email: $e')),
        );
      }
    }
  }
  // Upload images and videos to Firebase
  Future<void> _uploadMediaAndSaveData() async {
    if (_descriptionController.text.isEmpty ||
        _titleController.text.isEmpty ||
        _fullNameController.text.isEmpty ||
        _emailController.text.isEmpty){
      Fluttertoast.showToast(
        msg: 'Please fill in all required fields.',
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.CENTER,
        fontSize: 16.0,
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              CircularProgressIndicator(),
              SizedBox(width: 16),
              Text('Uploading...'),
            ],
          ),
        );
      },
    );

    try {

      if (currentUser != null) {
        String userId = currentUser!.uid;

        DatabaseReference newFeedbackRef = _database.push();
        String feedbackKey = newFeedbackRef.key!;

        await newFeedbackRef.set({
          'id': feedbackKey,
          'description': _descriptionController.text.trim(),
          'title': _titleController.text.trim(),
          'email': _emailController.text.trim(),
          'dateTime': DateTime.now().toIso8601String(),
          'provider': userId,
        });

        Fluttertoast.showToast(
          msg: 'Your feedback has been submitted to the admin.',
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          fontSize: 16.0,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      Fluttertoast.showToast(
        msg: "Error: $e",
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.CENTER,
        fontSize: 16.0,
      );
      print("Error uploading data: $e");
    } finally {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Customer Feedback', style: TextStyle(color: Colors.white),),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _fullNameController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  hintText: "Full Name",
                ),
                minLines: 1,
                maxLines: null,
              ),
              SizedBox(height: 20,),
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  hintText: "Email Adress",
                ),
                minLines: 1,
                maxLines: null,
              ),
              SizedBox(height: 20,),
              TextField(
                controller: _titleController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  hintText: "Title",
                ),
                minLines: 1,
                maxLines: null,
              ),
              SizedBox(height: 20),
              TextField(
                controller: _descriptionController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  hintText: "Description",
                ),
                minLines: 11,
                maxLines: null,
              ),
              SizedBox(height: 20),
            
              SizedBox(height: 20),

            

              Container(
                margin: EdgeInsets.fromLTRB(0, 32, 0, 15),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo[900],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  ),
                  onPressed: _uploadMediaAndSaveData,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 12),
                    child: Align(
                      alignment: Alignment.center,
                      child: Text(
                        'Submit',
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
      ),
      
    );
    
  }
  
}