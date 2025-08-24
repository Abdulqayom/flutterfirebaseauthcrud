import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StudentList extends StatelessWidget {
  const StudentList({super.key});

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('Students');

  void _showEditDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final nameController = TextEditingController(text: data["Name"]);
    final rollController = TextEditingController(text: data["RollNo"]);
    final ageController = TextEditingController(text: data["Age"]);
    bool isPresent = data["Present"] ?? false;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Edit Student"),
        content: SingleChildScrollView(
          child: Column(children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: "Name")),
            TextField(controller: rollController, decoration: const InputDecoration(labelText: "Roll No")),
            TextField(controller: ageController, decoration: const InputDecoration(labelText: "Age"), keyboardType: TextInputType.number),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Present"),
                StatefulBuilder(
                  builder: (context, setStateSB) => Switch(
                    value: isPresent,
                    onChanged: (v) => setStateSB(() => isPresent = v),
                  ),
                ),
              ],
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final uid = FirebaseAuth.instance.currentUser!.uid;
              await _col(uid).doc(docId).update({
                "Name": nameController.text.trim(),
                "RollNo": rollController.text.trim(),
                "Age": ageController.text.trim(),
                "Present": isPresent,
                "Absent": !isPresent,
              });
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(backgroundColor: Colors.green, content: Text("Student updated successfully")),
                );
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteStudent(BuildContext context, String id) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await _col(uid).doc(id).delete();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.red, content: Text("Student deleted successfully")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Center(child: Text('Please sign in.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _col(user.uid).orderBy('Name').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text("No students found."));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final student = doc.data();
            return Card(
              margin: const EdgeInsets.all(8.0),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundImage: (student["Image"] ?? "").toString().isNotEmpty
                      ? NetworkImage(student["Image"])
                      : const AssetImage("assets/default.png") as ImageProvider,
                ),
                title: Text(student["Name"] ?? ""),
                subtitle: Text("Roll No: ${student["RollNo"]}, Age: ${student["Age"]}"),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chip(
                      label: Text(
                        student["Present"] == true ? "Present" : "Absent",
                        style: const TextStyle(color: Colors.white),
                      ),
                      backgroundColor: student["Present"] == true ? Colors.green : Colors.red,
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == "edit") {
                          _showEditDialog(context, doc.id, student);
                        } else if (value == "delete") {
                          _deleteStudent(context, doc.id);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: "edit", child: Text("Edit")),
                        PopupMenuItem(value: "delete", child: Text("Delete")),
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
}
