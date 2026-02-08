import 'dart:io'; 
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart'; 
import 'package:firebase_storage/firebase_storage.dart'; 
import '../controllers/product_controller.dart'; 
import '../model/product_model.dart';

class ManageProductsPage1 extends ConsumerStatefulWidget {
  const ManageProductsPage1({super.key});

  @override
  ConsumerState<ManageProductsPage1> createState() => _ManageProductsPage1State();
}

class _ManageProductsPage1State extends ConsumerState<ManageProductsPage1> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _costController;
  late final TextEditingController _imgController;
  late final TextEditingController _shortDescController;

  // --- CATEGORIES DHAMMAYSTIRAN OO KALA MADAX-BANAAN ---
  final List<String> _categories = [
    'Women', 
    'Curve', 
    'Kids', 
    'Men', 
    'Shoes', 
    'Jewelry', 
    'Baby', 
    'Tops', 
    'Men Fashion', // Halkan waa lagu kala saaray Kids iyo Men Fashion
    'Electronics'
  ];
  
  String _selectedCategory = 'Women';
  bool _isUploading = false; 

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _priceController = TextEditingController();
    _costController = TextEditingController();
    _imgController = TextEditingController();
    _shortDescController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _imgController.dispose();
    _shortDescController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage(StateSetter setModalState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setModalState(() => _isUploading = true);
      try {
        String fileName = 'products/${DateTime.now().millisecondsSinceEpoch}.jpg';
        Reference ref = FirebaseStorage.instance.ref().child(fileName);
        await ref.putFile(File(image.path));
        String downloadUrl = await ref.getDownloadURL();
        
        setModalState(() {
          _imgController.text = downloadUrl;
          _isUploading = false;
        });
      } catch (e) {
        setModalState(() => _isUploading = false);
        debugPrint("Upload Error: $e");
      }
    }
  }

  void _openProductSheet({ProductModel? product}) {
    final isEdit = product != null;
    
    if (isEdit) {
      _nameController.text = product.title;
      _priceController.text = product.price.toString();
      _costController.text = product.costPrice.toString();
      _imgController.text = product.imgUrl;
      _shortDescController.text = product.shortDescription;
      _selectedCategory = product.category;
    } else {
      _nameController.clear();
      _priceController.clear();
      _costController.clear();
      _imgController.clear();
      _shortDescController.clear();
      _selectedCategory = 'Women';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 20, right: 20, top: 15,
        ),
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                  ),
                  const Gap(20),
                  Text(
                    isEdit ? "Wax ka beddel Alaabta" : "Post Garee Alaab Cusub",
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF8E3B6D)),
                  ),
                  const Gap(25),
                  
                  _buildInput(_nameController, "Magaca Alaabta", Icons.shopping_bag_outlined),
                  const Gap(15),
                  
                  Row(
                    children: [
                      Expanded(child: _buildInput(_priceController, "Qiimaha Iibka (\$)", Icons.attach_money, isNumber: true)),
                      const Gap(10),
                      Expanded(child: _buildInput(_costController, "Cost Price (\$)", Icons.account_balance_wallet_outlined, isNumber: true)),
                    ],
                  ),
                  const Gap(15),
                  
                  // --- DROPDOWNKA SI SAX AH LOO HAGAAJIYAY ---
                  DropdownButtonFormField<String>(
                    value: _categories.contains(_selectedCategory) ? _selectedCategory : _categories.first,
                    dropdownColor: Colors.white, 
                    iconEnabledColor: const Color(0xFF8E3B6D),
                    style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w500), 
                    decoration: _inputDecoration("Dooro Qaybta Saxda ah", Icons.category_outlined),
                    items: _categories.map((String category) {
                      return DropdownMenuItem<String>(
                        value: category, 
                        child: Text(category, style: const TextStyle(color: Colors.black)), 
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        // Halkan waxaa lagu hubinayaa in setModalState uu beddelo qiimaha
                        setModalState(() {
                           _selectedCategory = newValue;
                        });
                        debugPrint("Category la doortay: $_selectedCategory");
                      }
                    },
                  ),
                  const Gap(15),
                  
                  Row(
                    children: [
                      Expanded(child: _buildInput(_imgController, "Sawirka (URL)", Icons.link)),
                      const Gap(10),
                      GestureDetector(
                        onTap: () => _pickAndUploadImage(setModalState),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8E3B6D).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: const Color(0xFF8E3B6D))
                          ),
                          child: _isUploading 
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.add_a_photo, color: Color(0xFF8E3B6D)),
                        ),
                      )
                    ],
                  ),
                  const Gap(15),
                  
                  _buildInput(_shortDescController, "Sharaxaad kooban", Icons.notes_rounded),
                  const Gap(25),
                  
                  GestureDetector(
                    onTap: () {
                      // Halkan waxaan ku xaqiijinaynaa in _selectedCategory ay tahay middii ugu dambeysay
                      final newProduct = ProductModel(
                        pid: isEdit ? product.pid : DateTime.now().millisecondsSinceEpoch,
                        title: _nameController.text,
                        price: double.tryParse(_priceController.text) ?? 0.0,
                        costPrice: double.tryParse(_costController.text) ?? 0.0, 
                        imgUrl: _imgController.text,
                        shortDescription: _shortDescController.text,
                        longDescription: _shortDescController.text,
                        category: _selectedCategory, // Xogta saxda ah ee la doortay
                        rating: isEdit ? product.rating : 5.0,
                        review: isEdit ? product.review : 1,
                      );

                      if (isEdit) {
                        ref.read(productNotifierProvider.notifier).editProduct(newProduct);
                      } else {
                        ref.read(productNotifierProvider.notifier).addProduct(newProduct);
                      }
                      
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Waxaad alaabta ku dartay: $_selectedCategory"), 
                          backgroundColor: Colors.indigo,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      height: 55,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF8E3B6D), Colors.indigo]),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Text(
                        isEdit ? "KEYDI ISBEDELKA" : "PUBLISH NOW", 
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  const Gap(30),
                ],
              ),
            );
          }
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text("Product Management", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF8E3B6D), Colors.indigo]),
          ),
        ),
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: products.isEmpty 
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[300]),
                const Gap(10),
                const Text("Wali wax alaab ah ma jiraan.", style: TextStyle(color: Colors.grey)),
              ],
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 20),
            itemCount: products.length,
            itemBuilder: (context, index) {
              return _buildProductCard(products[index]);
            },
          ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductSheet(),
        backgroundColor: Colors.indigo,
        elevation: 4,
        label: const Text("Add Product", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        icon: const Icon(Icons.add_circle_outline, color: Colors.white),
      ),
    );
  }

  Widget _buildProductCard(ProductModel product) {
    final profit = product.price - product.costPrice;
print("Calculating image  forrrrrrrrrrrrrr ${product.imgUrl}: Price = ${product.price}, Cost = ${product.costPrice}, Profit = $profit"); // Debug print
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: CachedNetworkImage(
                imageUrl: product.imgUrl,
                width: 75, height: 75, fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: Colors.grey[100]),
                errorWidget: (context, url, error) => Container(color: Colors.grey[100], child: const Icon(Icons.image_not_supported)),
              ),
            ),
            const Gap(15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title, 
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black),
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Gap(4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
                    child: Text(product.category, style: const TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
                  const Gap(4),
                  Wrap(
                    spacing: 8,
                    children: [
                      Text("Price: \$${product.price}", style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text("Cost: \$${product.costPrice}", style: TextStyle(color: Colors.orange.shade800, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const Gap(4),
                  Text("Profit: \$${profit.toStringAsFixed(2)}", 
                    style: TextStyle(color: Colors.indigo.shade400, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.edit_note_rounded, color: Colors.blueAccent), 
                  onPressed: () => _openProductSheet(product: product)
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent), 
                  onPressed: () => _showDeleteDialog(product.pid)
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500),
      floatingLabelStyle: const TextStyle(color: Color(0xFF8E3B6D), fontWeight: FontWeight.bold),
      hintText: label,
      hintStyle: const TextStyle(color: Colors.black38),
      prefixIcon: Icon(icon, color: const Color(0xFF8E3B6D)),
      filled: true,
      fillColor: const Color(0xFFFDFDFD),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade400)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade400)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF8E3B6D), width: 1.5)),
    );
  }

  Widget _buildInput(TextEditingController controller, String label, IconData icon, {bool isNumber = false}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.black, fontSize: 16), 
      keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: _inputDecoration(label, icon),
    );
  }

  void _showDeleteDialog(int pid) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Ma hubtaa?"),
        content: const Text("Alaabtan si joogto ah ayaa loo tirtiri doonaa."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Maya", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              ref.read(productNotifierProvider.notifier).deleteProduct(pid);
              Navigator.pop(context);
            }, 
            child: const Text("Haa, Tirtir", style: TextStyle(color: Colors.white))),
        ],
      ),
    );
  }
}