import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/theme.dart';
import '../services/marketplace_service.dart';

class AddItemScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic>? existingItem;

  const AddItemScreen({super.key, required this.user, this.existingItem});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final imageUrlController = TextEditingController();
  final stockController = TextEditingController();
  String selectedCategory = 'General';
  bool isLoading = false;

  final categories = ['General', 'Food', 'Toys', 'Accessories', 'Health', 'Grooming'];

  bool get isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final item = widget.existingItem!;
      nameController.text = item['name'] ?? '';
      descriptionController.text = item['description'] ?? '';
      priceController.text = item['price']?.toString() ?? '';
      imageUrlController.text = item['image_url'] ?? '';
      stockController.text = item['stock']?.toString() ?? '0';
      selectedCategory = item['category'] ?? 'General';
    }
  }

  Future<void> _saveItem() async {
    if (nameController.text.trim().isEmpty) {
      _showError("Item name is required");
      return;
    }
    if (nameController.text.trim().length < 2) {
      _showError("Item name must be at least 2 characters");
      return;
    }
    if (priceController.text.trim().isEmpty) {
      _showError("Price is required");
      return;
    }
    final price = double.tryParse(priceController.text.trim());
    if (price == null || price <= 0) {
      _showError("Please enter a valid price greater than 0");
      return;
    }
    if (price > 99999) {
      _showError("Price cannot exceed ₹99,999");
      return;
    }
    final stock = int.tryParse(stockController.text.trim()) ?? 0;
    if (stock < 0) {
      _showError("Stock cannot be negative");
      return;
    }

    setState(() => isLoading = true);

    try {
      final data = {
        'name': nameController.text.trim(),
        'description': descriptionController.text.trim(),
        'price': double.tryParse(priceController.text.trim()) ?? 0,
        'image_url': imageUrlController.text.trim(),
        'category': selectedCategory,
        'stock': int.tryParse(stockController.text.trim()) ?? 0,
        'user_id': widget.user['user_id'],
      };

      if (isEditing) {
        await MarketplaceService.updateItem(
            widget.existingItem!['item_id'], data);
      } else {
        await MarketplaceService.addItem(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                isEditing ? "Item updated!" : "Item added!",
                style: GoogleFonts.manrope()),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    }

    if (mounted) setState(() => isLoading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.manrope()),
        backgroundColor: AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    imageUrlController.dispose();
    stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEditing ? "Edit Item" : "Add New Item",
          style: GoogleFonts.manrope(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildField("Item Name", nameController, Icons.shopping_bag_outlined,
                formatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s\-&]')),
                  LengthLimitingTextInputFormatter(60),
                ]),
            const SizedBox(height: 14),
            _buildField("Description", descriptionController, Icons.notes,
                maxLines: 3,
                formatters: [LengthLimitingTextInputFormatter(300)]),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildField("Price (₹)", priceController,
                      Icons.attach_money, isNumber: true,
                      formatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        LengthLimitingTextInputFormatter(8),
                      ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildField("Stock", stockController,
                      Icons.inventory_2_outlined, isNumber: true,
                      formatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ]),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildField("Image URL", imageUrlController, Icons.image_outlined),
            const SizedBox(height: 14),

            // Category dropdown
            Text("Category",
                style: GoogleFonts.manrope(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(14),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  style: GoogleFonts.manrope(
                      fontSize: 14, color: AppTheme.textPrimary),
                  items: categories
                      .map((c) =>
                          DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) =>
                      setState(() => selectedCategory = val ?? 'General'),
                ),
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: isLoading ? null : _saveItem,
                style: AppTheme.primaryButton,
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Text(isEditing ? "Update Item" : "Add Item",
                        style: AppTheme.buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    IconData icon, {
    int maxLines = 1,
    bool isNumber = false,
    List<TextInputFormatter>? formatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          inputFormatters: formatters,
          style: GoogleFonts.manrope(fontSize: 14),
          decoration: AppTheme.inputDecoration(hint: label, icon: icon),
        ),
      ],
    );
  }
}
