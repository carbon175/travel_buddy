import 'dart:ui' if (dart.library.html) 'dart:ui_web';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:travel_buddy/components/chat_bubble.dart';
import 'package:travel_buddy/services/chat_service.dart';


class ChatPersonPage extends StatefulWidget {
  final String providerId;

  ChatPersonPage({required this.providerId, required String otherUserID});

  @override
  _ChatPersonPageState createState() => _ChatPersonPageState();
}

class _ChatPersonPageState extends State<ChatPersonPage> {
  User? currentUser = FirebaseAuth.instance.currentUser;
  late Future<String> _providerNameFuture;
  late Future<String> _providerProfileFuture;
  final TextEditingController _messageController = TextEditingController();
  final ChatService _chatService = ChatService();
  
  // 定义 ScrollController
  final ScrollController _scrollController = ScrollController();

  void sendMessage() async {
    if (_messageController.text.isNotEmpty) {
      await _chatService.sendMessage(widget.providerId, _messageController.text.trim());
      _messageController.clear();
      _scrollToBottom();
    }
  }

  // 滚动到底部函数
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }
    Future<String> fetchProviderName() async {
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.providerId)
        .get();
    return userDoc.get('fullName') ?? 'Unknown User';
  }

  Future<String> fetchProviderProfile() async {
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.providerId)
        .get();
    
    if (userDoc.data() != null && (userDoc.data() as Map<String, dynamic>).containsKey('profilePic')) {
      return userDoc.get('profilePic');
    } else {
      return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _providerNameFuture = fetchProviderName();
    _providerProfileFuture = fetchProviderProfile();
  }

  @override
  void dispose() {
    _scrollController.dispose(); 
    _messageController.dispose();
    super.dispose();
  }

  @override
Widget build(BuildContext context) {
  return FutureBuilder<String>(
    future: _providerNameFuture,
    builder: (context, nameSnapshot) {
      if (nameSnapshot.connectionState == ConnectionState.waiting) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Loading...', style: GoogleFonts.poppins(color: Colors.white)),
          ),
          body: Center(child: CircularProgressIndicator()),
        );
      }

      if (nameSnapshot.hasError) {
        return Scaffold(
          appBar: AppBar(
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
                title: Text('Loading...', style: GoogleFonts.poppins(color: Colors.white)),
              ),
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (profileSnapshot.hasError) {
            return Scaffold(
              appBar: AppBar(
                title: Text('Error', style: GoogleFonts.poppins(color: Colors.white)),
              ),
              body: Center(child: Text('Failed to load user data.')),
            );
          }

          String fullName = nameSnapshot.data ?? 'Unknown User';
          String profilePicUrl = profileSnapshot.data ?? '';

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
                    radius: 24,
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
                  Text(fullName, style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
            body: Column(
              children: [
                Expanded(child: _buildMessageList()),
                Container(
                  padding: EdgeInsets.only(bottom: 16, left: 16, right: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: 'Enter your message',
                            filled: true,
                            fillColor: Colors.grey[200],
                            contentPadding: EdgeInsets.symmetric(vertical: 15.0, horizontal: 15.0),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.0),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10.0),
                              borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.indigo[900],
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: IconButton(
                                onPressed: () {
                                  sendMessage();
                                  _messageController.clear();
                                },
                                icon: Icon(Icons.arrow_upward),
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}


  Widget _buildMessageList() {
    String senderID = currentUser!.uid;
    return StreamBuilder<QuerySnapshot>(
      stream: _chatService.getMessages(widget.providerId, senderID),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error loading messages.'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(child: Text('No messages yet.'));
        }

        // 自动滚动到底部
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToBottom();
        });

        return ListView(
          controller: _scrollController, // 使用 ScrollController
          children: snapshot.data!.docs.map((doc) => _buildMessageItem(doc)).toList(),
        );
      },
    );
  }

  Widget _buildMessageItem(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    bool isCurrentUser = data['senderID'] == currentUser!.uid;
    var alignment = isCurrentUser ? Alignment.centerRight : Alignment.centerLeft;
    return Container(
      alignment: alignment,
      child: Column(
        crossAxisAlignment: isCurrentUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          ChatBubble(message: data["message"], isCurrentUser: isCurrentUser),
        ],
      ),
    );
  }
}
