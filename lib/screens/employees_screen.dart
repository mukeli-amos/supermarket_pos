
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'employee_registration_screen.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _employees = [];
  bool _isLoading = true;
  String? _errorMessage;

  static const Color navy = Color(0xFF172B4D);
  static const Color blue = Color(0xFF2878D0);
  static const Color background = Color(0xFFF3F5F8);

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Retrieve employees from PostgreSQL through the API.
  Future<void> _loadEmployees({String search = ''}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getEmployees(search: search);

    if (!mounted) return;

    setState(() {
      _isLoading = false;

      if (result['success'] == true) {
        _employees = result['employees'] ?? [];
      } else {
        _errorMessage = result['message'];
      }
    });
  }

  // Search employees.
  void _searchEmployees(String value) {
    _loadEmployees(search: value);
  }

  // Open the registration screen and refresh after successful registration.
  Future<void> _openRegistrationScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const EmployeeRegistrationScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _searchController.clear();
      _loadEmployees();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Page heading and registration button.
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employee Management',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'View and manage supermarket employees.',
                      style: TextStyle(color: Colors.blueGrey),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: _openRegistrationScreen,
                icon: const Icon(Icons.person_add),
                label: const Text('Register Employee'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Search field.
          TextField(
            controller: _searchController,
            onSubmitted: _searchEmployees,
            decoration: InputDecoration(
              hintText: 'Search by name, username or email...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: () {
                  _searchController.clear();
                  _loadEmployees();
                },
                icon: const Icon(Icons.clear),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Employee list.
          Expanded(
            child: _buildEmployeeContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorMessage!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _loadEmployees(
                search: _searchController.text,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_employees.isEmpty) {
      return const Center(
        child: Text('No employees found.'),
      );
    }

    return Card(
      color: Colors.white,
      elevation: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(
              const Color(0xFFEAF2FC),
            ),
            columns: const [
              DataColumn(label: Text('ID')),
              DataColumn(label: Text('Full Name')),
              DataColumn(label: Text('Username')),
              DataColumn(label: Text('Email')),
              DataColumn(label: Text('Role')),
            ],
            rows: _employees.map((employee) {
              return DataRow(
                cells: [
                  DataCell(Text('${employee['id']}')),
                  DataCell(Text('${employee['fullname']}')),
                  DataCell(Text('${employee['username']}')),
                  DataCell(Text(employee['email'] ?? '-')),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2FC),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${employee['role_name']}',
                        style: const TextStyle(
                          color: navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
