import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:travel_buddy/models/message.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> sendMessage(String receiverID, String message) async {
    String currentUserID = _auth.currentUser!.uid;
    String currentUserEmail = _auth.currentUser!.email!;
    final Timestamp timestamp = Timestamp.now();

    // 创建新消息对象
    Message newMessage = Message(
      senderID: currentUserID,
      senderEmail: currentUserEmail,
      receiverID: receiverID,
      message: message,
      timestamp: timestamp,
    );

    List<String> ids = [currentUserID, receiverID];
    ids.sort();
    String chatRoomID = ids.join('_');

    // 检查聊天房间是否存在，如果不存在则创建它
    DocumentSnapshot chatRoomSnapshot =
        await _firestore.collection('chat_rooms').doc(chatRoomID).get();

    if (!chatRoomSnapshot.exists) {
      await _firestore.collection('chat_rooms').doc(chatRoomID).set({
        'users': ids,
        'lastMessage': message,
        'lastMessageTime': timestamp,
      });
    } else {
      await _firestore.collection('chat_rooms').doc(chatRoomID).update({
        'lastMessage': message,
        'lastMessageTime': timestamp,
      });
    }

    // 将消息添加到消息集合中
    await _firestore
        .collection('chat_rooms')
        .doc(chatRoomID)
        .collection('messages')
        .add(newMessage.toMap());

    // 发送通知
    await sendNotification(receiverID, message);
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

  static Future<void> sendNotification(
      String receiverID, String messageContent) async {
    // Fetch the device token from Firestore
    DocumentSnapshot userSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(receiverID)
        .get();

    if (!userSnapshot.exists) {
      print('Receiver does not exist');
      return; // Optionally handle this case
    }

    // Cast the data to a Map<String, dynamic>
    Map<String, dynamic>? userData =
        userSnapshot.data() as Map<String, dynamic>?;

    if (userData == null) {
      print('No data found for receiver: $receiverID');
      return; // Optionally handle this case
    }

    String? deviceToken =
        userData['deviceToken']; // Use the index operator here

    if (deviceToken == null) {
      print('Device token not found for receiver: $receiverID');
      return; // Optionally handle this case
    }

    final String serverAccessTokenKey = await getAccessToken();
    String endpointFirebaseCloudMessaging =
        'https://fcm.googleapis.com/v1/projects/travelbuddy-cdbf8/messages:send';

    final Map<String, dynamic> fcmMessage = {
      'message': {
        'token': deviceToken,
        'notification': {
          'title': 'New Message Received',
          'body': messageContent,
        }
      }
    };

    final http.Response response = await http.post(
      Uri.parse(endpointFirebaseCloudMessaging),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $serverAccessTokenKey',
      },
      body: jsonEncode(fcmMessage),
    );

    if (response.statusCode == 200) {
      print('Notification sent successfully: ${response.body}');
    } else {
      print('Failed to send FCM message ${response.statusCode}');
    }
  }

  // 获取消息流
  Stream<QuerySnapshot> getMessages(String userID, String otherUserID) {
    List<String> ids = [userID, otherUserID];
    ids.sort();
    String chatRoomID = ids.join('_');
    return _firestore
        .collection('chat_rooms')
        .doc(chatRoomID)
        .collection('messages')
        .orderBy("timestamp", descending: false)
        .snapshots();
  }
}
