import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:travel_buddy/models/todo_model.dart';
import 'package:travel_buddy/services/auth_services.dart';
import 'package:travel_buddy/services/database_services.dart';
import 'package:travel_buddy/widgets/completed_widget.dart';
import 'package:travel_buddy/widgets/pending_widget.dart';

class ToDoPage extends StatefulWidget {
  const ToDoPage({super.key});

  @override
  State<ToDoPage> createState() => _ToDoPageState();
}

class _ToDoPageState extends State<ToDoPage> {

  int _buttonIndex = 0;
  final _widgets = [
    // Pending task widget
    PendingWidget(),
    //Completed task widget
    CompletedWidget(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //backgroundColor: Color(0xFF1d2630),
      appBar: AppBar(
        title: Text("ToDo"),
       /* actions: [
          IconButton(
            onPressed: () async {
              await AuthService().signOut();
              Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (context) => LoginScreen()));
            },
            icon: Icon(Icons.exit_to_app),
          ),
        ], */
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _buttonIndex = 0;
                    });
                  },
                  child: Container(
                    height: 50,
                    width: MediaQuery.of(context).size.width / 2.2,
                    decoration: BoxDecoration(
                      color: _buttonIndex == 0 ? Colors.indigo[900] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        "Pending",
                        style: TextStyle(
                          fontSize: _buttonIndex == 0 ? 16 : 14,
                          fontWeight: FontWeight.w500,
                          color: _buttonIndex == 0 ? Colors.white : Colors.black38,
                        ),
                      ),
                    ),
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    setState(() {
                      _buttonIndex = 1;
                    });
                  },
                  child: Container(
                    height: 50,
                    width: MediaQuery.of(context).size.width / 2.2,
                    decoration: BoxDecoration(
                      color: _buttonIndex == 1 ? Colors.indigo[900] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        "Completed",
                        style: TextStyle(
                          fontSize: _buttonIndex == 0 ? 16 : 14,
                          fontWeight: FontWeight.w500,
                          color: _buttonIndex == 1 ? Colors.white : Colors.black38,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 30),
            _widgets[_buttonIndex],
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
          backgroundColor: Colors.indigo[900],
          foregroundColor: Colors.grey[200],
          child: Icon(Icons.add),
          onPressed: () {
            _showTaskDialog(context);
          }),
    );
  }

  void _showTaskDialog(BuildContext context, {Todo? todo}) {

    final TextEditingController _titleController =
    TextEditingController(text: todo?.title);
    final TextEditingController _descriptionController =
    TextEditingController(text: todo?.description);
    String? _selectedType;
    final List<String> _types = ['Transportation', 'Accommodation', 'Food',
      'Shopping', 'Entertainment', 'Others'];
    final TextEditingController _dateController = TextEditingController(text: todo?.userDate);

    final DatabaseService _databaseService = DatabaseService();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[200],
          title: Text(
            todo == null ? "Add Task" : "Edit Task",
            style: TextStyle(
              fontWeight: FontWeight.w500,
            ),
          ),
          content: SingleChildScrollView(
            child: Container(
              width: MediaQuery.of(context).size.width,
              child: Column(
                children: [
                  TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      labelText: "Title",
                      floatingLabelStyle: TextStyle(color: Colors.indigo[900]),
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                        
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                    ),
                    
                  ),
                  SizedBox(height: 10),
                  TextField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      labelText: "Description",
                      floatingLabelStyle: TextStyle(color: Colors.indigo[900]),
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                    ),
                  ),
                  SizedBox(height: 10),
                  DropdownButtonFormField(
                    items: _types.map((String type) {
                      return DropdownMenuItem<String>(
                        value: type,
                        child: Text(type),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        _selectedType = newValue;
                      });
                    },
                    decoration: InputDecoration(
                      labelText: "Type",
                      floatingLabelStyle: TextStyle(color: Colors.indigo[900]),
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                    ),
                  ),
                  SizedBox(height: 10),
                  TextField(
                    controller: _dateController,
                    
                    decoration: InputDecoration(
                      floatingLabelStyle: TextStyle(color: Colors.indigo[900]),
                      labelText: "Date",
                      filled: true,
                      border: OutlineInputBorder(),
                      focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: const Color.fromRGBO(26, 35, 126, 1), width: 2.0),
                  ),
                    ),
                    onTap: () async {
                      DateTime? _picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (_picked != null) {
                        setState(() {
                          _dateController.text = _picked.toString().split(" ")[0];
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo[900],
                foregroundColor: Colors.grey[200], 
              ),
              onPressed: () async {
                if (todo == null) {
                  await _databaseService.addTodoTask(
                      _titleController.text,
                      _descriptionController.text,
                      _selectedType ?? 'Others',
                      _dateController.text
                  );
                } else {
                  await _databaseService.updateTodo(todo.id,
                      _titleController.text,
                      _descriptionController.text,
                      _selectedType ?? 'Others',
                      _dateController.text
                  );
                }
                Navigator.pop(context);
              }, child: Text(todo == null ? "Add" : "Update"),
            ),
          ],
        );
      },
    );

  }
}
