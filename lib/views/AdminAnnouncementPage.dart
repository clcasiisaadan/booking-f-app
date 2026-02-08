import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../constants/themes.dart';

class AdminNotificationPage extends StatefulWidget {
  const AdminNotificationPage({super.key});

  @override
  State<AdminNotificationPage> createState() => _AdminNotificationPageState();
}

class _AdminNotificationPageState extends State<AdminNotificationPage> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _messageController = TextEditingController(); 
  final TextEditingController _imageUrlController = TextEditingController();
  final List<String> _imageUrls = []; 
  bool _isLoading = false;

  void _addImageUrl() {
    if (_imageUrlController.text.isNotEmpty) {
      setState(() {
        _imageUrls.add(_imageUrlController.text.trim());
        _imageUrlController.clear();
      });
    }
  }

  Future<void> _sendNotification() async {
    if (_titleController.text.isEmpty || _messageController.text.isEmpty || _imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fadlan buuxi xogta oo dhan!")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ✅ Waxaan u diraynaa 'latest' oo kaliya si uu u qabto Slider-ka HomePage
      await FirebaseFirestore.instance.collection('announcements').doc('latest').set({
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'images': _imageUrls, 
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Slider-ka waa la baahiyey! ✅"), 
            backgroundColor: Colors.green
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dir Ogeysiis Slider ah"), 
        backgroundColor: kSecondaryColor
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Cinwaanka", style: TextStyle(fontWeight: FontWeight.bold)),
            const Gap(10),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                hintText: "Tusaale: 50% Qiimo Dhimis!",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const Gap(20),
            const Text("Sharaxaadda", style: TextStyle(fontWeight: FontWeight.bold)),
            const Gap(10),
            TextField(
              controller: _messageController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Qor waxyaabaha discount-ka ku jira...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const Gap(20),
            const Text("Sawirada (Link)", style: TextStyle(fontWeight: FontWeight.bold)),
            const Gap(10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _imageUrlController,
                    decoration: InputDecoration(
                      hintText: "https://link-ga-sawirka.com",
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _addImageUrl,
                  icon: const Icon(Icons.add_circle, color: kSecondaryColor, size: 40),
                ),
              ],
            ),
            const Gap(20),
            // Preview-ga sawirada
            if (_imageUrls.isNotEmpty)
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imageUrls.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(_imageUrls[index], width: 100, fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            const Gap(30),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor),
                onPressed: _isLoading ? null : _sendNotification,
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text("BAAHI OGE YSIISKA", style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}