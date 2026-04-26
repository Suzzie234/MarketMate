import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final quantityController = TextEditingController();
  final descriptionController = TextEditingController();
  final locationController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  XFile? imageFile;
  bool isLoading = false;

  String _selectedCategory = 'Vegetables';
  String _selectedUnit = 'kg';

  final List<String> _categories = [
    'Vegetables', 'Fruits', 'Grains', 'Tubers', 'Legumes', 'Spices'
  ];
  final List<String> _units = ['kg', 'bag', 'bunch', 'cob', 'crate', 'piece'];

  Future<void> _pickFromGallery() async {
    final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) setState(() => imageFile = picked);
  }

  Future<void> _pickFromCamera() async {
    final picked = await _picker.pickImage(
        source: ImageSource.camera, imageQuality: 70);
    if (picked != null) setState(() => imageFile = picked);
  }

  Future<String?> _uploadImage(XFile file) async {
    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = FirebaseStorage.instance.ref().child('products/$fileName');
      await ref.putFile(File(file.path));
      return await ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> saveProduct() async {
    final user = FirebaseAuth.instance.currentUser;
    final authUser = context.read<AuthProvider>().currentUser;

    if (user == null) { _snack('Not logged in'); return; }

    final name = nameController.text.trim();
    final priceText = priceController.text.trim();
    final qtyText = quantityController.text.trim();
    final location = locationController.text.trim();

    if (name.isEmpty || priceText.isEmpty || qtyText.isEmpty || location.isEmpty) {
      _snack('Please fill all required fields');
      return;
    }

    final price = double.tryParse(priceText);
    final qty = int.tryParse(qtyText);

    if (price == null || price <= 0) { _snack('Enter a valid price'); return; }
    if (qty == null || qty <= 0) { _snack('Enter a valid quantity'); return; }

    setState(() => isLoading = true);

    String? imageUrl;
    if (imageFile != null) {
      imageUrl = await _uploadImage(imageFile!);
    }

    try {
      final now = Timestamp.now();
      await FirebaseFirestore.instance.collection('products').add({
        'farmerId': user.uid,
        'farmerName': authUser?.name ?? '',
        'name': name,
        'category': _selectedCategory,
        'price': price,
        'unit': _selectedUnit,
        'quantity': qty,
        'description': descriptionController.text.trim(),
        'imageUrl': imageUrl,
        'locationName': location,
        'latitude': null,
        'longitude': null,
        'isAvailable': true,
        'orderCount': 0,
        'createdAt': now,
        'updatedAt': now,
      });

      if (!mounted) return;
      Navigator.pop(context);
      _snack('Product added successfully!');
    } catch (e) {
      _snack('Failed to add product. Try again.');
    }

    setState(() => isLoading = false);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt, color: Color(0xFF2D7A4F)),
            title: const Text('Take Photo'),
            onTap: () { Navigator.pop(context); _pickFromCamera(); },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library, color: Color(0xFF2D7A4F)),
            title: const Text('Choose from Gallery'),
            onTap: () { Navigator.pop(context); _pickFromGallery(); },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D7A4F),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Add Product', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image picker
            GestureDetector(
              onTap: _showImageOptions,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3DE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFF2D7A4F).withOpacity(0.3),
                      style: BorderStyle.solid),
                ),
                child: imageFile == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 48, color: Color(0xFF2D7A4F)),
                          SizedBox(height: 8),
                          Text('Tap to add product photo',
                              style: TextStyle(color: Color(0xFF2D7A4F))),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(imageFile!.path),
                            fit: BoxFit.cover, width: double.infinity),
                      ),
              ),
            ),
            const SizedBox(height: 20),

            _label('Product Name *'),
            _input('e.g. Fresh Tomatoes', nameController),

            _label('Category *'),
            _dropdown(_categories, _selectedCategory,
                (v) => setState(() => _selectedCategory = v!)),

            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Price (₵) *'),
                _input('0.00', priceController, number: true),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Unit *'),
                _dropdown(_units, _selectedUnit,
                    (v) => setState(() => _selectedUnit = v!)),
              ])),
            ]),

            _label('Quantity Available *'),
            _input('e.g. 50', quantityController, number: true),

            _label('Pickup Location *'),
            _input('e.g. Kumasi Central Market', locationController),

            _label('Description (optional)'),
            _input('Describe your product...', descriptionController, lines: 3),

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: isLoading ? null : saveProduct,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D7A4F),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Save Product',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 4),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87)),
      );

  Widget _input(String hint, TextEditingController ctrl,
      {bool number = false, int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: ctrl,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        maxLines: lines,
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200)),
        ),
      ),
    );
  }

  Widget _dropdown(List<String> items, String value, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            items: items
                .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
