import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:travel_buddy/screens/add_diary_page.dart'; 
import 'package:travel_buddy/screens/diary_details.dart';

import 'package:video_player/video_player.dart';

class DiaryPage extends StatefulWidget {
  @override
  _DiaryPageState createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> with SingleTickerProviderStateMixin {
  final DatabaseReference _database = FirebaseDatabase.instance.ref().child('diary');
  Future<DataSnapshot>? _futureData;
  late TabController _tabController;
  late VideoPlayerController _videoPlayerController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); 
    _videoPlayerController = VideoPlayerController.network('');
    _fetchData(); 
  }

@override
void dispose() {
  _videoPlayerController.dispose();
  _tabController.dispose();
  super.dispose();
}



  Future<void> _fetchData() async {
    if(mounted)
    setState(() {
      _futureData = _database.once().then((event) => event.snapshot);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: true,
          title: Text('Diary', style: TextStyle(color: Colors.white)),
          actions: <Widget>[
            IconButton(
              icon: const Icon(Icons.add),
              color: Colors.white,
              onPressed: () async {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddDiaryPage(),
                    ),
                  ).then((_) => _fetchData());
              },
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'My Diary'),
            ],
            indicatorColor: const Color.fromRGBO(26, 35, 126, 1),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey[400],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildAllDiary(), // All diary view
            _buildMyDiary(),  // My diary view
          ],
        ),
      ),
    );
  }

  // Build the All Diary view
  Widget _buildAllDiary() {
    return FutureBuilder<DatabaseEvent>(
      future: _database.once(),
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasData) {
          DataSnapshot dataSnapshot = snapshot.data!.snapshot;

          if (dataSnapshot.value == null) {
            return Center(
              child: Text("No one has published any diary.", style: TextStyle(color: Colors.grey)),
            );
          }

          Map<dynamic, dynamic> data = dataSnapshot.value as Map<dynamic, dynamic>;
          List items = data.entries
            .where((e) => e.value['public'] == true) // Only include entries where 'public' is true
            .map((e) => e.value)
            .toList();

          if (items.isEmpty) {
            return Center(
              child: Text("No one has published any diary.", style: TextStyle(color: Colors.grey)),
            );
          }

          return _buildGridView(items);
        }

        return Center(child: Text("Failed to load data."));
      },
    );
  }

  Widget _buildMyDiary() {
    return FutureBuilder<DatabaseEvent>(
      future: _database.once(),
      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasData) {
          DataSnapshot dataSnapshot = snapshot.data!.snapshot;

          if (dataSnapshot.value == null) {
            return Center(
              child: Text("You have not published any diary yet.", style: TextStyle(color: Colors.grey)),
            );
          }

          Map<dynamic, dynamic> data = dataSnapshot.value as Map<dynamic, dynamic>;
          List items = data.entries.map((e) => e.value).toList();

          // Get current user ID
          User? currentUser = FirebaseAuth.instance.currentUser;
          String userId = currentUser?.uid ?? '';
          print("Current User ID: $userId");

          // Filter items based on provider matching current user ID
          List myItems = items.where((item) => item['provider'] == userId).toList();
          print("My Items: ${myItems.length} items found.");

          if (myItems.isEmpty) {
            return Center(
              child: Text("You have not published any diary yet.", style: TextStyle(color: Colors.grey)),
            );
          }

          return _buildGridView(myItems);
        }

        return Center(child: Text("Failed to load data."));
      },
    );
  }

  // Build GridView for displaying items
  Widget _buildGridView(List items) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10.0,
        mainAxisSpacing: 10.0,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        var item = items[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DiaryDetailPage(diaryData: item),
              ),
            ).then((_) {
              _fetchData(); // Fetch data again after returning from detail page
            });
          },
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.0),
                    topRight: Radius.circular(16.0),
                  ),
                  child: AspectRatio(
                    aspectRatio: 3 / 1.7,
                    child: _getMediaWidget(item['mediaUrls'][0]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title'] ?? 'No title',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      SizedBox(height: 4),
                      Text(
                        '${item['description'] }',
                        style: TextStyle(fontSize: 10, color: Colors.grey),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      SizedBox(height: 4),
                      Text(
  'RM ${double.tryParse(item['price'])?.toStringAsFixed(2) ?? '0.00'}',
  style: TextStyle(fontSize: 10, color: Colors.indigo, fontWeight: FontWeight.bold),
  overflow: TextOverflow.ellipsis,
  maxLines: 1,
),

                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Function to get media widget (image or video)
 Widget _getMediaWidget(String mediaUrl) {
    return FutureBuilder<bool>(
      future: _isVideo(mediaUrl),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        } else if (snapshot.hasError || !snapshot.hasData) {
          return Center(child: Text('Unsupported media type'));
        } else if (snapshot.data == true) {
          return _buildVideoPlayer(mediaUrl); // Video player widget
        } else {
          return Image.network(mediaUrl, fit: BoxFit.cover, width: double.infinity); // Image widget
        }
      },
    );
  }

  // Check if the media is a video by fetching metadata
  Future<bool> _isVideo(String url) async {
    try {
      final metadata = await FirebaseStorage.instanceFor(bucket: "travelbuddy-cdbf8.appspot.com")
          .refFromURL(url)
          .getMetadata();
      return metadata.contentType?.startsWith("video/") ?? false;
    } catch (e) {
      print("Error fetching metadata: $e");
      return false;
    }
  }
// Build the VideoPlayer widget with FutureBuilder for better async management
Widget _buildVideoPlayer(String videoUrl) {
  // Create a new VideoPlayerController for each video URL
  final videoController = VideoPlayerController.network(videoUrl);

  return FutureBuilder(
    future: videoController.initialize().catchError((error) {
      print("Video initialization error: $error");
    }),
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return Center(child: CircularProgressIndicator());
      } else if (snapshot.hasError) {
        return Center(child: Text('Failed to load video.'));
      } else if (snapshot.connectionState == ConnectionState.done) {
        return AspectRatio(
          aspectRatio: videoController.value.aspectRatio,
          child: VideoPlayer(videoController),
        );
      } else {
        return Center(child: Text('Unsupported media type.'));
      }
    },
  );
}


}

