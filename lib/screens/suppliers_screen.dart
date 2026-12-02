

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'supplier_registration_screen.dart';
import 'supplier_edit_screen.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  List<dynamic> _suppliers = [];
  bool _isLoading = true;
  String? _errorMessage;

  static const Color navy = Color(0xFF172B4D);
  static const Color blue = Color(0xFF2878D0);
  static const Color background = Color(0xFFF3F5F8);

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers({String search = ''}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getSuppliers(search: search);

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _suppliers = result['suppliers'] ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage =
            result['message'] ?? 'Failed to load suppliers.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openRegistration() async {
    final registered = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SupplierRegistrationScreen(),
      ),
    );

    if (!mounted) return;

    if (registered == true) {
      _loadSuppliers(search: _searchController.text);
    }
  }

  // Open supplier editing screen.
  Future<void> _editSupplier(
    Map<String, dynamic> supplier,
  ) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierEditScreen(
          supplier: supplier,
        ),
      ),
    );

    if (!mounted) return;

    if (updated == true) {
      _loadSuppliers(search: _searchController.text);
    }
  }

  Widget _buildSupplierCard(Map<String, dynamic> supplier) {
    final bool isActive = supplier['is_active'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE8F0FE),
                  child: const Icon(
                    Icons.business,
                    color: blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    supplier['supplier_name']?.toString() ??
                        'Unnamed Supplier',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFFE8F0FE)
                        : const Color(0xFFFCE8E6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color: isActive
                          ? blue
                          : Colors.red.shade700,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            _detailRow(
              Icons.person_outline,
              supplier['contact_person']?.toString() ??
                  'Not provided',
            ),

            _detailRow(
              Icons.phone_outlined,
              supplier['phone']?.toString() ??
                  'Not provided',
            ),

            _detailRow(
              Icons.email_outlined,
              supplier['email']?.toString() ??
                  'Not provided',
            ),

            const Divider(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _editSupplier(supplier),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    _confirmStatusChange(
                      supplier,
                      !isActive,
                    );
                  },
                  icon: Icon(
                    isActive
                        ? Icons.block
                        : Icons.check_circle_outline,
                  ),
                  label: Text(
                    isActive ? 'Deactivate' : 'Activate',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor:
                        isActive ? Colors.red : blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: Colors.grey.shade600,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmStatusChange(
    Map<String, dynamic> supplier,
    bool newStatus,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          newStatus
              ? 'Activate Supplier'
              : 'Deactivate Supplier',
        ),
        content: Text(
          'Are you sure you want to '
          '${newStatus ? 'activate' : 'deactivate'} '
          '${supplier['supplier_name']}?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: Text(
              newStatus ? 'Activate' : 'Deactivate',
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final result = await ApiService.updateSupplierStatus(
      supplierId: int.parse(supplier['id'].toString()),
      isActive: newStatus,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['message'] ??
              (result['success'] == true
                  ? 'Supplier status updated.'
                  : 'Could not update supplier status.'),
        ),
      ),
    );

    if (result['success'] == true) {
      _loadSuppliers(
        search: _searchController.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Suppliers',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: navy,
        iconTheme: const IconThemeData(
          color: Colors.white,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openRegistration,
        backgroundColor: blue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Supplier'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                _loadSuppliers(search: value);
              },
              decoration: InputDecoration(
                hintText: 'Search suppliers...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    _loadSuppliers();
                  },
                  icon: const Icon(Icons.clear),
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_errorMessage!),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () {
                                _loadSuppliers(
                                  search: _searchController.text,
                                );
                              },
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _suppliers.isEmpty
                        ? const Center(
                            child: Text('No suppliers found.'),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _loadSuppliers(
                              search: _searchController.text,
                            ),
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                90,
                              ),
                              itemCount: _suppliers.length,
                              itemBuilder: (context, index) {
                                return _buildSupplierCard(
                                  Map<String, dynamic>.from(
                                    _suppliers[index],
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
