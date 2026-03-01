import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:travel_buddy/screens/chat_person.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:fluttertoast/fluttertoast.dart';

class DiaryDetailPage extends StatefulWidget {
  final Map diaryData;
  

  DiaryDetailPage({required this.diaryData});

  @override
  _DiaryDetailPageState createState() => _DiaryDetailPageState();
}

class _DiaryDetailPageState extends State<DiaryDetailPage> {
  late StreamSubscription _ratingSubscription;
  final _descriptionController = TextEditingController();
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  late Future<String> _providerNameFuture;
  late Future<String> _providerProfileFuture;
  late String _providerId;
  User? currentUser;
  late String userId;
 late List<VideoPlayerController?> _videoControllers;
  late List<String> mediaUrls;
  bool? isVideo;
  int currentPage = 1;
  double currentRate=0.0;
  int currentNumberRate =0;
  
  // Function to fetch the provider's full name from Firestore
  Future<String> fetchProviderName() async {
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_providerId)
        .get();
    return userDoc.get('fullName') ?? 'Unknown User';
  }


Future<bool> _checkMedia(String url,int index) async {
  try {
    final metadata = await FirebaseStorage.instanceFor(bucket: "travelbuddy-cdbf8.appspot.com")
        .refFromURL(url)
        .getMetadata();
    return metadata.contentType?.startsWith("video/") ?? false;
  } catch (e) {
    print("Error fetching metadata: $e");
    return false; // Return false if there's an error
  }
}


void _showEditBottomSheet() {
  TextEditingController titleController =
      TextEditingController(text: widget.diaryData['title']);
  TextEditingController descriptionController =
      TextEditingController(text: widget.diaryData['description']);
  TextEditingController priceController =
      TextEditingController(
  text: (double.tryParse(widget.diaryData['price'].toString())?.toStringAsFixed(2)) ?? '0.00',);

  TextEditingController locationController = 
      TextEditingController(text: widget.diaryData['location']);
  
  // Use 'public' as the correct key and provide a default value if it is null
  bool _isPublic = widget.diaryData['public'] ?? false;
 
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Edit Transaction',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: InputDecoration(
                      labelText: 'Title',
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Price',
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context); // Close without saving
                        },
                        child: Text('Cancel'),
                      ),
                      SizedBox(width: 8),
                      TextButton(
                        onPressed: () async {
                          String newTitle = titleController.text;
                          String newDescription = descriptionController.text;
                          String newPrice = priceController.text;
                          bool newPublic = _isPublic;
                          await updateDiary(newDescription, newTitle, newPrice,newPublic);

                          Navigator.pop(context); // Close after saving    
                        },
                        child: Text('Save'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}


Future<String> fetchProviderProfile() async {
  DocumentSnapshot userDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(_providerId)
      .get();

  // Check if 'profilePic' field exists in the document
  if (userDoc.data() != null && (userDoc.data() as Map).containsKey('profilePic')) {
    return userDoc.get('profilePic') ?? '';
  } else {
    return ''; // Return an empty string if profilePic doesn't exist
  }
}

@override
void initState() {
  super.initState();
  _listenToRatingChanges();
  mediaUrls = List<String>.from(widget.diaryData['mediaUrls'] ?? []);
  
  _videoControllers = List<VideoPlayerController?>.filled(mediaUrls.length, null); // 初始化控制器列表

  for (int i = 0; i < mediaUrls.length; i++) {
_checkMedia(mediaUrls[i], i).then((isVideo) {
  if (isVideo) {
    // 如果是视频，创建 VideoPlayerController
    VideoPlayerController controller = VideoPlayerController.network(mediaUrls[i]);

    // 初始化控制器
    controller.initialize().then((_) {
      setState(() {
        // 在指定索引位置设置 video controller
        _videoControllers[i] = controller;
      });

      // 打印控制器的长度
      print("Video controllers length after initialization: ${_videoControllers.length}");
    }).catchError((error) {
      print("Error initializing video at index $i: $error");
    });
  } else {
    // 如果不是视频，你可以选择不做任何事情或执行其他操作
    print("Item at index $i is not a video.");
  }
});



  }
  
  _providerId = widget.diaryData['provider'];
  currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null) {
    userId = currentUser!.uid;
  }
  _providerNameFuture = fetchProviderName();
  _providerProfileFuture = fetchProviderProfile();
  _titleController.text = widget.diaryData['title'] ?? '';
  _descriptionController.text = widget.diaryData['description'] ?? '';
  _priceController.text = widget.diaryData['price'] ?? '';
}

@override
void dispose() {
  _ratingSubscription.cancel();
  for (var controller in _videoControllers) {
    controller?.dispose();
  }
  super.dispose();
}
void _listenToRatingChanges() {
    final transactionRef = FirebaseDatabase.instance
        .ref()
        .child('diary')
        .child(widget.diaryData['id']);

    // Listen to changes in the rate and numberRate fields
    _ratingSubscription = transactionRef.onValue.listen((event) {
      final updatedData = event.snapshot.value as Map;
      setState(() {
        widget.diaryData['rate'] = double.parse((updatedData['rate'] as num).toDouble().toStringAsFixed(2));
        widget.diaryData['numberRate'] = updatedData['numberRate'];
      });
    });
  }

void _togglePlayPause(int index) {
  final controller = _videoControllers[index];
  
  if (controller != null) { // Check if the controller is not null
    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
      } else {
        controller.play();
      }
    });
  } else {
    print("No video controller found at index $index");
  }
}

  // Function to safely pop context
  void safePop() {
   if (mounted) {
    Navigator.pop(context);
  }
}
Future<void> deleteTransaction() async {
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text('Confirm Deletion'),
        content: Text('Are you sure you want to delete this transaction?'),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext); // Close dialog without action
            },
            child: Text('Cancel'),
          ),
          TextButton(
            child: Text('Delete'),
            onPressed: () async {
              try {
                await FirebaseDatabase.instance
                    .ref()
                    .child('diary')
                    .child(widget.diaryData['id'])
                    .remove(); // Perform deletion
                
                // After deletion, we can choose to navigate or refresh the previous page if needed
                // But we do NOT pop the dialog context here

                // Optional: Refresh the list or take other actions
                
               // Navigator.pop(dialogContext); // Close dialog after deletion
                safePop(); // You can decide if you want to go back or just refresh
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to delete transaction')),
                );
              }
            },
          ),
        ],
      );
    },
  );
}

Future<void> updateDiary(String? newDescription, String? newTitle, String? newPrice, bool newPublic) async {
  // 检查是否有任何必填字段为空
  if (newDescription == null || newDescription.isEmpty ||
      newTitle == null || newTitle.isEmpty ||
      newPrice == null || newPrice.isEmpty) {
    Fluttertoast.showToast(
      msg: 'Please fill in all fields',  // 显示提示信息
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,  // Toast 在屏幕底部显示
      timeInSecForIosWeb: 1,  // 在 iOS 和 Web 上显示时间
      backgroundColor: Colors.black,
      textColor: Colors.white,
      fontSize: 16.0,
    );
    return;  // 提前退出，避免继续执行
  } 

  try {
    final transactionRef = FirebaseDatabase.instance
        .ref()
        .child('diary')
        .child(widget.diaryData['id']);
        
    // 更新数据库中的所有相关字段，包括 public 字段
    await transactionRef.update({
      'description': newDescription,
      'title': newTitle,
      'price': (double.tryParse(newPrice) ?? 0.00).toStringAsFixed(2),
      'public': newPublic, // 更新 public 字段
    });
    
    // 更新本地状态以反映更改
    setState(() {
      widget.diaryData['title'] = newTitle;
      widget.diaryData['description'] = newDescription;
      widget.diaryData['price'] = (double.tryParse(newPrice) ?? 0.00).toStringAsFixed(2); 
      widget.diaryData['public'] = newPublic; // 更新本地状态的 public 字段
    });

    // Navigator.pop(context, true); // 成功后关闭弹出框
  } catch (e) {
    // 处理错误
    Fluttertoast.showToast(
      msg: 'Failed to update transaction',  // 错误处理提示
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.red,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }
}
Future<void> updateRate(double newRate) async {
  try {
    final transactionRef = FirebaseDatabase.instance
        .ref()
        .child('diary')
        .child(widget.diaryData['id']);
    
    // 获取原始评分和评分数量，并确保它们是 double 类型
     currentRate = double.parse((widget.diaryData['rate'] as num).toDouble().toStringAsFixed(2));

    currentNumberRate = widget.diaryData['numberRate'];

    // 计算新的平均评分
 double updatedRate = double.parse(((currentRate * currentNumberRate + newRate) / (currentNumberRate + 1)).toStringAsFixed(2));

    
    // 更新数据库中的评分和评分次数
    await transactionRef.update({
      'rate': updatedRate,  // 更新后的评分
      'numberRate': currentNumberRate + 1,  // 增加评分次数
    });
    setState(() {
      // 更新评分信息
      widget.diaryData['rate'] = updatedRate;
      widget.diaryData['numberRate'] = currentNumberRate + 1;
    });

    // 成功后处理逻辑
    print("Updated rate: $updatedRate");
    // Navigator.pop(context, true); // 关闭弹出框（如果需要）
  } catch (e) {
    // 错误处理
    print("Failed to update rate:$e");
    Fluttertoast.showToast(
      msg: 'Failed to update rate',  // 错误处理提示
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      timeInSecForIosWeb: 1,
      backgroundColor: Colors.black,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }
}


@override
Widget build(BuildContext context) {
  String dateTimeString = widget.diaryData['dateTime'];
  DateTime dateTime = DateTime.parse(dateTimeString);
  String formattedDate = DateFormat('dd MMM yyyy hh:mm a').format(dateTime);

  Future<void> _launchURL(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      print('Error: $e');
    }
  }

  return FutureBuilder<String>(
    future: _providerNameFuture,
    builder: (context, nameSnapshot) {
      if (nameSnapshot.connectionState == ConnectionState.waiting) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            actions: [Icon(Icons.more_vert)],
            title: Text('Loading...', style: GoogleFonts.poppins(color: Colors.white)),
          ),
          body: Center(child: CircularProgressIndicator()),
        );
      }

      if (nameSnapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            actions: [Icon(Icons.more_vert)],
            title: Text('Error', style: GoogleFonts.poppins(color: Colors.white)),
          ),
          body: Center(child: Text('Failed to load user data.')),
        );
      }

      return FutureBuilder<String>(
        future: _providerProfileFuture,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
                actions: [Icon(Icons.more_vert)],
                title: Text('Loading...', style: GoogleFonts.poppins(color: Colors.white)),
              ),
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (profileSnapshot.hasError) {
            return Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context);
                  },
                ),
                actions: [Icon(Icons.more_vert)],
                title: Text('Error', style: GoogleFonts.poppins(color: Colors.white)),
              ),
              body: Center(child: Text('Failed to load user data.')),
            );
          }

          String fullName = nameSnapshot.data ?? 'Unknown User';
          String profilePicUrl = profileSnapshot.data ?? '';
          List<dynamic> mediaUrls = widget.diaryData['mediaUrls'];

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              title: Row(
                children: [
                  CircleAvatar(
                    radius: 24, // Adjust radius as needed
                    backgroundImage: profilePicUrl.isNotEmpty
                        ? NetworkImage(profilePicUrl)
                        : null,
                    child: profilePicUrl.isEmpty
                        ? Text(
                            fullName.isNotEmpty ? fullName[0] : '?',
                            style: TextStyle(fontSize: 24),
                          )
                        : null,
                  ),
                  SizedBox(width: 8),
                  Text(fullName, style: GoogleFonts.poppins(color: Colors.white)),
                ],
              ),
            ),
            body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 400.0,
                    width: double.infinity,
                    child: Stack(
                      children: [
                        PageView.builder(
                          itemCount: mediaUrls.length,
                          onPageChanged: (index) {
                            setState(() {
                              currentPage = index + 1; // 更新当前页码
                            });
                          },
                          itemBuilder: (context, index) {
                            String mediaUrl = mediaUrls[index];

                            return FutureBuilder<bool>(
                              future: _checkMedia(mediaUrl, index), // 检查媒体是否为视频
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return Center(child: CircularProgressIndicator()); // 加载指示器
                                }

                                bool isVideo = snapshot.data ?? false; // 获取 _checkMedia 的结果

                                // 检查是否存在视频控制器
                               if (isVideo && (index >= _videoControllers.length || _videoControllers[index] == null)) {
        return Center(child: CircularProgressIndicator());
      }

                                return Center(
  child: Stack(
    alignment: Alignment.center, // 使所有子元素居中
    children: [
      // 媒体内容（视频或图片）
      Center(
        child: isVideo &&
                index < _videoControllers.length &&
                _videoControllers[index]?.value.isInitialized == true
            ? GestureDetector(
                onTap: () => _togglePlayPause(index),
                child: AspectRatio(
                  aspectRatio: _videoControllers[index]!.value.aspectRatio,
                  child: VideoPlayer(_videoControllers[index]!),
                ),
              )
            : Image.network(
                mediaUrl,
                fit: BoxFit.cover, // 保持内容比例居中显示
                width: double.infinity,
                height: double.infinity,
              ),
      ),

      // 播放/暂停按钮，位于中心
      if (isVideo)
        Positioned.fill(
          child: Center(
            child: IconButton(
              icon: Icon(
                _videoControllers[index]?.value.isPlaying ?? false
                    ? Icons.pause
                    : Icons.play_arrow,
                color: Colors.white,
                size: 48.0, // 调整大小以更明显
              ),
              onPressed: () => _togglePlayPause(index),
            ),
          ),
        ),
    ],
  ),
);

                              },
                            );
                          },
                        ),
                        // 当前页码显示
                        Positioned(
                          bottom: 10,
                          left: 10,
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
                            color: Colors.black54,
                            child: Text(
                              '$currentPage/${mediaUrls.length}',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 显示标题
            Text(
              '${widget.diaryData['title']}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(width: 8), // 给标题和星星之间留点空隙
            
            // 显示星星图标和评分
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    double rating = double.parse(widget.diaryData['rate'].toStringAsFixed(2)) ?? 0.0 ; // 使用当前评分作为初始值
                    return AlertDialog(
                      title: Text('Rate this'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RatingBar.builder(
                            initialRating: rating,
                            minRating: 1,
                            direction: Axis.horizontal,
                            allowHalfRating: true,
                            itemCount: 5,
                            itemPadding: EdgeInsets.symmetric(horizontal: 4.0),
                            itemBuilder: (context, _) => Icon(
                              Icons.star,
                              color: Colors.amber,
                            ),
                            onRatingUpdate: (value) {
                              rating = value;
                            },
                          ),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () {
                            updateRate(rating);
                            Navigator.of(context).pop();
                            print("User rated: $rating");
                          },
                          child: Text('Submit'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20),
                  Text(
                    "${double.tryParse(widget.diaryData['rate'].toString()) ?? 0.0} (${widget.diaryData['numberRate']})",
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
                        SizedBox(height: 8),
                        Text('${widget.diaryData['description']}',
                            style: TextStyle(fontSize: 16, color: Colors.grey)),
                        SizedBox(height: 8),
                        Text(
  'RM ${double.tryParse(widget.diaryData['price'])?.toStringAsFixed(2) ?? '0.00'}',
  style: TextStyle(fontSize: 16, color: Colors.indigo[900], fontWeight: FontWeight.bold),
),

                        SizedBox(height: 50),
                        Text('$formattedDate', style: TextStyle(fontSize: 14, color: Colors.grey)),
                        SizedBox(height: 30),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                                  backgroundColor: Colors.indigo[900],
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () {
                                  _launchURL(widget.diaryData['location'] ?? '');
                                },
                                child: Text('Start Navigation'),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            floatingActionButton: userId == _providerId
                ? FloatingActionButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text('Edit or Delete'),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                _showEditBottomSheet();
                              },
                              child: Text('Edit'),
                            ),
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(context);
                                await deleteTransaction();
                                safePop();
                              },
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Icon(Icons.edit, color: Colors.white),
                    backgroundColor: Colors.indigo[900],
                    shape: CircleBorder(),
                  )
                : FloatingActionButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatPersonPage(
                            providerId: _providerId,
                            otherUserID: currentUser!.uid,
                          ),
                        ),
                      );
                    },
                    child: Icon(Icons.chat, color: Colors.white),
                    backgroundColor: Colors.indigo[900],
                    shape: CircleBorder(),
                  ),
          );
        },
      );
    },
  );
}
}