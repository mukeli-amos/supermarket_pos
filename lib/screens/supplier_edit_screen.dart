
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SupplierEditScreen extends StatefulWidget {
  final Map<String, dynamic> supplier;

  const SupplierEditScreen({
    super.key,
    required this.supplier,
  });

  @override
  State<SupplierEditScreen> createState() =>
      _SupplierEditScreenState();
}

class _SupplierEditScreenState extends State<SupplierEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _contactController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _taxPinController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;

  bool _isSaving = false;

  static const Color navy = Color(0xFF172B4D);
  static const Color blue = Color(0xFF2878D0);

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.supplier['supplier_name']?.toString() ?? '',
    );
    _contactController = TextEditingController(
      text: widget.supplier['contact_person']?.toString() ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.supplier['phone']?.toString() ?? '',
    );
    _emailController = TextEditingController(
      text: widget.supplier['email']?.toString() ?? '',
    );
    _taxPinController = TextEditingController(
      text: widget.supplier['tax_pin']?.toString() ?? '',
    );
    _addressController = TextEditingController(
      text: widget.supplier['address']?.toString() ?? '',
    );
    _notesController = TextEditingController(
      text: widget.supplier['notes']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _taxPinController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final result = await ApiService.updateSupplier(
      supplierId: int.parse(widget.supplier['id'].toString()),
      supplierName: _nameController.text.trim(),
      contactPerson: _contactController.text.trim(),
      phone: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      taxPin: _taxPinController.text.trim(),
      address: _addressController.text.trim(),
      notes: _notesController.text.trim(),
    );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message'] ??
              (result['success'] == true
                  ? 'Supplier updated successfully.'
                  : 'Failed to update supplier.'),
        ),
      ),
    );

    if (result['success'] == true) {
      Navigator.pop(context, true);
    }
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      appBar: AppBar(
        title: const Text(
          'Edit Supplier',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: navy,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildField(
                label: 'Supplier Name *',
                controller: _nameController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Supplier name is required.';
                  }
                  return null;
                },
              ),
              _buildField(
                label: 'Contact Person',
                controller: _contactController,
              ),
              _buildField(
                label: 'Phone Number',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
              ),
              _buildField(
                label: 'Email Address',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value != null &&
                      value.trim().isNotEmpty &&
                      !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                          .hasMatch(value.trim())) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              _buildField(
                label: 'KRA PIN',
                controller: _taxPinController,
              ),
              _buildField(
                label: 'Address',
                controller: _addressController,
                maxLines: 2,
              ),
              _buildField(
                label: 'Additional Notes',
                controller: _notesController,
                maxLines: 3,
              ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveChanges,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Changes',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
