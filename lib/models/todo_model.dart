import 'package:cloud_firestore/cloud_firestore.dart';

class Todo {

  final String id;
  final String title;
  final String description;
  final bool completed;
  final Timestamp timeStamp;
  final String type;
  final String userDate;

  Todo(
      {
        required this.id,
        required this.title,
        required this.description,
        required this.completed,
        required this.timeStamp,
        required this.type,
        required this.userDate,
      }
      );

}