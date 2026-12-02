

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'employee_registration_screen.dart';
import 'employee_edit_screen.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController _searchController =
      TextEditingController();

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

  // LOAD EMPLOYEES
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

  // OPEN REGISTRATION SCREEN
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

  // OPEN EDIT SCREEN
  Future<void> _editEmployee(
    Map<String, dynamic> employee,
  ) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EmployeeEditScreen(
          employee: employee,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      _loadEmployees(
        search: _searchController.text,
      );
    }
  }

  // CONFIRM AND CHANGE EMPLOYEE STATUS
  Future<void> _changeEmployeeStatus(
    Map<String, dynamic> employee,
  ) async {
    final employeeId = int.parse(employee['id'].toString());

    final isCurrentlyActive = employee['is_active'] == true;
    final newStatus = !isCurrentlyActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            newStatus ? 'Activate Employee' : 'Deactivate Employee',
          ),
          content: Text(
            newStatus
                ? 'Are you sure you want to activate ${employee['fullname']}?'
                : 'Are you sure you want to deactivate ${employee['fullname']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    newStatus ? Colors.blue : Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                newStatus ? 'Activate' : 'Deactivate',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoading = true);

    final result = await ApiService.updateEmployeeStatus(
      employeeId: employeeId,
      isActive: newStatus,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Status update completed.'),
        backgroundColor:
            result['success'] == true ? Colors.blue : Colors.red,
      ),
    );

    await _loadEmployees(
      search: _searchController.text,
    );
  }

  // PAGE HEADER
  Widget _buildHeader() {
    return Row(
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
    );
  }

  // SEARCH FIELD
  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onSubmitted: (value) {
        _loadEmployees(search: value);
      },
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
    );
  }

  // EMPLOYEE STATUS BADGE
  Widget _statusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: isActive
            ? const Color(0xFFE5F5EB)
            : const Color(0xFFFCE8E8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          color: isActive
              ? const Color(0xFF237A45)
              : Colors.red,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  // EMPLOYEE TABLE
  Widget _buildEmployeeTable() {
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
              DataColumn(label: Text('Status')),
              DataColumn(label: Text('Actions')),
            ],
            rows: _employees.map((item) {
              final employee =
                  Map<String, dynamic>.from(item as Map);

              final isActive = employee['is_active'] == true;

            
              return DataRow(
                cells: [
                  DataCell(
                    Text('${employee['id']}'),
                  ),
                  DataCell(
                    Text('${employee['fullname']}'),
                  ),
                  DataCell(
                    Text('${employee['username']}'),
                  ),
                  DataCell(
                    Text(employee['email'] ?? '-'),
                  ),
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
                  DataCell(
                    _statusBadge(isActive),
                  ),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Edit employee',
                          onPressed: () => _editEmployee(employee),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: blue,
                          ),
                        ),
                        IconButton(
                          tooltip: isActive
                              ? 'Deactivate employee'
                              : 'Activate employee',
                          onPressed: () =>
                              _changeEmployeeStatus(employee),
                          icon: Icon(
                            isActive
                                ? Icons.person_off_outlined
                                : Icons.person_outline,
                            color: isActive
                                ? Colors.red
                                : Colors.blue,
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildSearchField(),
          const SizedBox(height: 20),
          Expanded(
            child: _buildEmployeeTable(),
          ),
        ],
      ),
    );
  }
}
