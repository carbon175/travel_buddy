import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:travel_buddy/models/todo_model.dart';
import 'package:travel_buddy/services/database_services.dart';

class PendingWidget extends StatefulWidget {
  const PendingWidget({super.key});

  @override
  State<PendingWidget> createState() => _PendingWidgetState();
}

class _PendingWidgetState extends State<PendingWidget> {

  User? user = FirebaseAuth.instance.currentUser;
  late String uid;

  final DatabaseService _databaseService = DatabaseService();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    uid = FirebaseAuth.instance.currentUser!.uid;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Todo>>(
      stream: _databaseService.todos,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          List<Todo> todos = snapshot.data!;
          return ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: todos.length,
            itemBuilder: (context, index) {
              Todo todo = todos[index];
              final DateTime dt = todo.timeStamp.toDate();
              return Container(
                margin: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[200], 
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Slidable(
                  key: ValueKey(todo.id),
                  endActionPane: ActionPane(
                    motion: DrawerMotion(),
                    children: [
                      SlidableAction(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        icon: Icons.done,
                          label: "Done",
                        onPressed: (context) {
                          _databaseService.updateTodoStatus(todo.id, true);
                        }
                      ),
                    ],
                  ),
                  startActionPane: ActionPane(
                    motion: DrawerMotion(),
                    children: [
                      SlidableAction(
                        backgroundColor: Colors.amber,
                        foregroundColor: Colors.white,
                        icon: Icons.edit,
                        label: "Edit",
                        onPressed: (context) {
                          _showTaskDialog(context, todo: todo);
                        }
                      ),
                      SlidableAction(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          icon: Icons.delete,
                          label: "Delete",
                          onPressed: (context) async {
                            await _databaseService.deleteTodoStatus(todo.id);
                          }
                      ),
                    ],
                  ),
                  child: ListTile(
                    leading: ClipRRect(
                      child: Image.asset(
                        'assets/${todo.type}.jpg',
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                      ),
                    ),
                    title: Text(
                      todo.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      todo.description,
                    ),
                    trailing: Text(
                      //'${dt.day}/${dt.month}/${dt.year}',
                      todo.userDate,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }
          );
        } else {
          print('Error fetching data: ${snapshot.error}');
          return Center(
            child: CircularProgressIndicator(
              color: Colors.white,
            ),
          );
        }
      },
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
          backgroundColor: Colors.white,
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
                      labelText: "Date",
                      floatingLabelStyle: TextStyle(color: Colors.indigo[900]),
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
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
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
