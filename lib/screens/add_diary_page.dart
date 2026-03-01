import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import 'package:fluttertoast/fluttertoast.dart';

import 'package:video_player/video_player.dart';
class AddDiaryPage extends StatefulWidget {
  @override
  _AddDiaryPageState createState() => _AddDiaryPageState();
}

class _AddDiaryPageState extends State<AddDiaryPage> {
  User? currentUser;
  String? _description;
  String? _title;
  String? _price;
  String? _transactionMethod;
  String? _location;
  List<File> _images = [];
  List<File> _videos = [];
  late VideoPlayerController _videoController;
  final ImagePicker _picker = ImagePicker();
  final DatabaseReference _database = FirebaseDatabase.instance.ref().child('diary');
  bool _isPublic = false;
  TextEditingController _descriptionController = TextEditingController();
  TextEditingController _titleController = TextEditingController();
  TextEditingController _locationController = TextEditingController();
  TextEditingController _priceController = TextEditingController();
   late List<VideoPlayerController> _videoControllers = [];
   late VideoPlayerController _videoPlayerController;
  

  @override
  void initState() {
    super.initState();
    _videoPlayerController = VideoPlayerController.network('');
    currentUser = FirebaseAuth.instance.currentUser;
  }
   @override
  void dispose() {
        _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _videoPlayerController.dispose();
    super.dispose();
  }


  // Method to pick either an image or video
 Future<void> _pickMedia() async {
  final pickedMedia = await showDialog<File>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text("Select Media Type"),
        actions: [
          TextButton(
            onPressed: () async {
              final pickedImage = await _picker.pickImage(source: ImageSource.gallery);
              if (pickedImage != null) {
                Navigator.pop(context, File(pickedImage.path)); // Return as File
              } else {
                Navigator.pop(context, null);
              }
            },
            child: Text('Pick Image'),
          ),
          TextButton(
            onPressed: () async {
              final pickedVideo = await _picker.pickVideo(source: ImageSource.gallery);
              if (pickedVideo != null) {
                Navigator.pop(context, File(pickedVideo.path)); // Return as File
              } else {
                Navigator.pop(context, null);
              }
            },
            child: Text('Pick Video'),
          ),
        ],
      );
    },
  );

  if (pickedMedia != null) {
    String filePath = pickedMedia.path;
    if (filePath.endsWith('.jpg') || filePath.endsWith('.png') || filePath.endsWith('.jpeg')) {
      // Handle Image
      setState(() {
        _images.add(pickedMedia);
      });
    } else if (filePath.endsWith('.mp4')) {
      // Handle Video
        setState(() {
          _videos.add(pickedMedia); // Add video to _videos list
          // Initialize VideoController for the new video
          _videoControllers.add(VideoPlayerController.file(pickedMedia)..initialize().then((_) {
            setState(() {}); // Refresh UI once the video is initialized
          }));
        });
      }
  }
}

  // Upload images and videos to Firebase
  Future<void> _uploadMediaAndSaveData() async {
    if (_descriptionController.text.isEmpty ||
        _titleController.text.isEmpty ||
        _priceController.text.isEmpty ||
        _locationController.text.isEmpty ||
        (_images.isEmpty && _videos.isEmpty)) {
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
      List<String> mediaUrls = [];
      
      // Upload images
      for (File image in _images) {
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        Reference ref = FirebaseStorage.instanceFor(
          bucket: "travelbuddy-cdbf8.appspot.com",
        ).ref().child('diary/images/$fileName');
        await ref.putFile(image);
        String imageUrl = await ref.getDownloadURL();
        mediaUrls.add(imageUrl);
      }

      // Upload videos
      for (File video in _videos) {
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        Reference ref = FirebaseStorage.instanceFor(
          bucket: "travelbuddy-cdbf8.appspot.com",
        ).ref().child('diary/videos/$fileName');
        await ref.putFile(video);
        String videoUrl = await ref.getDownloadURL();
        mediaUrls.add(videoUrl);
      }

      setState(() {
        _description = _descriptionController.text;
        _title = _titleController.text;
        _price = _priceController.text;
        _location = _locationController.text;
      });

      if (currentUser != null) {
        String userId = currentUser!.uid;

        DatabaseReference newDiaryRef = _database.push();
        String diaryKey = newDiaryRef.key!;

        await newDiaryRef.set({
          'id': diaryKey,
          'description': _description,
          'title': _title,
          'location': _location,
          'public': _isPublic,
          'mediaUrls': mediaUrls,
          'dateTime': DateTime.now().toIso8601String(),
          'provider': userId,
          'price': _price,
          'rate':0.0,
          'numberRate':0.0
        });

        Fluttertoast.showToast(
          msg: 'Diary entry added successfully.',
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
        title: Text('Add Diary', style: TextStyle(color: Colors.white),),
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
                minLines: 3,
                maxLines: null,
              ),
              SizedBox(height: 20),
              TextField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  labelText: 'Price',
                  prefixIcon: Icon(Icons.attach_money),
                ),
              ),
              SizedBox(height: 20),
              TextField(
                controller: _locationController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                  hintText: "Enter Google Maps URL",
                ),
                minLines: 1,
                maxLines: null,
              ),
              SizedBox(height: 20),
              SizedBox(
  child: LayoutBuilder(
    builder: (context, constraints) {
      // 每个格子的宽度，确保为正方形
      final itemSize = (constraints.maxWidth - 16) / 3; // 减去间距后每个格子的宽度

      return Wrap(
        spacing: 8, // 水平间距
        runSpacing: 8, // 垂直间距
        children: List.generate(_images.length + _videos.length + 1, (index) {
          // Add media picker button at the last index
          if (index == _images.length + _videos.length) {
            return GestureDetector(
              onTap: _pickMedia,
              child: Container(
                width: itemSize,
                height: itemSize, // 保证宽高相同，形成正方形
                color: Colors.grey[300],
                child: Icon(Icons.add),
              ),
            );
          } else {
            // Display image if index is within the images list
            if (index < _images.length) {
              return Container(
                width: itemSize,
                height: itemSize, // 保证宽高相同，形成正方形
                child: Image.file(
                  _images[index],
                  fit: BoxFit.cover, // 设置为 BoxFit.cover，填充整个正方形
                ),
              );
            } else {
              final videoIndex = index - _images.length;
              return GestureDetector(
                onTap: () {
                  _videoControllers[videoIndex].play();
                },
                child: Container(
                  width: itemSize,
                  height: itemSize, // 保证宽高相同，形成正方形
                  child: _videoControllers[videoIndex].value.isInitialized
                      ? AspectRatio(
                          aspectRatio: 1, // 强制宽高比为1:1，即正方形
                          child: VideoPlayer(_videoControllers[videoIndex]),
                        )
                      : Center(child: CircularProgressIndicator()),
                ),
              );
            }
          }
        }),
      );
    },
  ),
),

              SizedBox(height: 20,),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Public', style: TextStyle(fontSize: 16)),
                  Switch(
                    activeColor: Colors.indigo[900],
                    value: _isPublic,
                    onChanged: (value) {
                      setState(() {
                        _isPublic = value;
                      });
                    },
                  ),
                ],
              ),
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
                        'Publish',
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