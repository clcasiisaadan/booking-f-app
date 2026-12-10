import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; // Ku dar kani
import 'package:image_picker/image_picker.dart';
import 'package:gap/gap.dart';
import 'package:sarifle/constants/themes.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({super.key});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  final _complaintController = TextEditingController();
  final _productNameController = TextEditingController();
  File? _selectedImage;
  bool _isSending = false;

  final user = FirebaseAuth.instance.currentUser;

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() => _selectedImage = File(pickedFile.path));
    }
  }

  // Shaqada Upload-ka Sawirka
  Future<String> _uploadImage(File image) async {
    String fileName = DateTime.now().millisecondsSinceEpoch.toString();
    Reference ref = FirebaseStorage.instance.ref().child('complaints/$fileName');
    UploadTask uploadTask = ref.putFile(image);
    TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  Future<void> _sendComplaint() async {
    if (_complaintController.text.isEmpty || _productNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fadlan buuxi meelaha banaan")),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      String imageUrl = "";
      
      // Haddii uu sawir jiro, upload gareey
      if (_selectedImage != null) {
        imageUrl = await _uploadImage(_selectedImage!);
      }

      await FirebaseFirestore.instance.collection('complaints').add({
        'userId': user?.uid,
        'userName': user?.displayName ?? "Macaamiil",
        'userEmail': user?.email,
        'productName': _productNameController.text.trim(),
        'message': _complaintController.text.trim(),
        'imageUrl': imageUrl, // Hadda Link-ga sawirka halkan ayuu galayaa
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _complaintController.clear();
      _productNameController.clear();
      setState(() {
        _selectedImage = null;
        _isSending = false;
      });

      _showSuccessDialog();
    } catch (e) {
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Khalad: $e")));
    }
  }

  // ... (Sii wad build-ka sidii hore)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text("Cabasho & Taageero", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        leading: const Icon(Icons.support_agent, color: Color(0xFF8E3B6D)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text("Ma haysaa cabasho alaabta ah?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Gap(20),
            TextField(
              controller: _productNameController,
              decoration: InputDecoration(
                labelText: "Magaca Alaabta",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const Gap(15),
            TextField(
              controller: _complaintController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: "Faahfaahinta Cabashada",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
            const Gap(15),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: _selectedImage != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(15), child: Image.file(_selectedImage!, fit: BoxFit.cover))
                    : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo), Text("Soo geli sawirka alaabta")]),
              ),
            ),
            const Gap(30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8E3B6D), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                onPressed: _isSending ? null : _sendComplaint,
                child: _isSending ? const CircularProgressIndicator(color: Colors.white) : const Text("DIR CABASHADA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Guul"),
        content: const Text("Cabashadaada si guul leh ayaa loo diray."),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
      ),
    );
  }
}