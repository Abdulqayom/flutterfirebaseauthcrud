import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_string/random_string.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddStudent extends StatefulWidget {
  const AddStudent({super.key});
  @override
  State<AddStudent> createState() => _AddStudentState();
}

class _AddStudentState extends State<AddStudent> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final rollIdController = TextEditingController();
  final ageController = TextEditingController();
  bool isPresent = false;
  File? _imageFile;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('Students');

  Future<void> pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _imageFile = File(pickedFile.path));
  }

  Future<String?> fakeUpload(String studentId) async {
    // No Firebase Storage configured — skip upload and return null
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final addID = randomAlphaNumeric(10);
    final imageUrl = await fakeUpload(addID);

    final data = {
      "Name": nameController.text.trim(),
      "RollNo": rollIdController.text.trim(),
      "Age": ageController.text.trim(),
      "Image": imageUrl ?? "",
      "Present": isPresent,
      "Absent": !isPresent,
      "created_at": FieldValue.serverTimestamp(),
    };

    await _col(uid).doc(addID).set(data);

    if (!mounted) return;
    nameController.clear();
    rollIdController.clear();
    ageController.clear();
    setState(() { isPresent = false; _imageFile = null; });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(backgroundColor: Colors.green, content: Text("✅ Student added successfully.")),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Student"), backgroundColor: Colors.deepPurple, centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(
                      child: GestureDetector(
                        onTap: pickImage,
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: _imageFile != null ? FileImage(_imageFile!) : null,
                          child: _imageFile == null ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey) : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: "Student Name", border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
                      validator: (v) => (v == null || v.isEmpty) ? "Enter name" : null,
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: rollIdController,
                      decoration: const InputDecoration(labelText: "Roll ID", border: OutlineInputBorder(), prefixIcon: Icon(Icons.badge)),
                      validator: (v) => (v == null || v.isEmpty) ? "Enter Roll ID" : null,
                    ),
                    const SizedBox(height: 15),
                    TextFormField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: "Age", border: OutlineInputBorder(), prefixIcon: Icon(Icons.calendar_today)),
                      validator: (v) => (v == null || v.isEmpty) ? "Enter age" : null,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Present", style: TextStyle(fontSize: 16)),
                        Switch(value: isPresent, activeColor: Colors.green, onChanged: (v) => setState(() => isPresent = v)),
                      ],
                    ),
                    const SizedBox(height: 25),
                    ElevatedButton.icon(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text("Add Student", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
