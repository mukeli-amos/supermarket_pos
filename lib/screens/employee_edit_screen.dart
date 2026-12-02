
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EmployeeEditScreen extends StatefulWidget {
  final Map<String, dynamic> employee;

  const EmployeeEditScreen({
    super.key,
    required this.employee,
  });

  @override
  State<EmployeeEditScreen> createState() =>
      _EmployeeEditScreenState();
}

class _EmployeeEditScreenState extends State<EmployeeEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fullnameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;

  late int _selectedRole;

  bool _isLoading = false;

  static const Color navy = Color(0xFF172B4D);
  static const Color blue = Color(0xFF2878D0);

  final List<Map<String, dynamic>> _roles = [
    {'id': 1, 'name': 'Administrator'},
    {'id': 2, 'name': 'Manager'},
    {'id': 3, 'name': 'Cashier'},
    {'id': 4, 'name': 'Accountant'},
  ];

  @override
  void initState() {
    super.initState();

    _fullnameController = TextEditingController(
      text: widget.employee['fullname']?.toString() ?? '',
    );

    _usernameController = TextEditingController(
      text: widget.employee['username']?.toString() ?? '',
    );

    _emailController = TextEditingController(
      text: widget.employee['email']?.toString() ?? '',
    );

    _selectedRole =
        int.tryParse(widget.employee['role_id'].toString()) ?? 3;
  }

  @override
  void dispose() {
    _fullnameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(
          color: blue,
          width: 2,
        ),
      ),
    );
  }

  Future<void> _updateEmployee() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await ApiService.updateEmployee(
      employeeId: int.parse(widget.employee['id'].toString()),
      fullname: _fullnameController.text.trim(),
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      roleId: _selectedRole,
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Update completed.'),
        backgroundColor:
            result['success'] == true ? Colors.green : Colors.red,
      ),
    );

    if (result['success'] == true) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      appBar: AppBar(
        title: const Text('Edit Employee'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Card(
              color: Colors.white,
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Update Employee Details',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: navy,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Employee ID: ${widget.employee['id']}',
                        style: const TextStyle(
                          color: Colors.blueGrey,
                        ),
                      ),

                      const SizedBox(height: 24),

                      TextFormField(
                        controller: _fullnameController,
                        decoration: _decoration(
                          'Full Name',
                          Icons.person_outline,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter full name'
                                : null,
                      ),

                      const SizedBox(height: 18),

                      TextFormField(
                        controller: _usernameController,
                        decoration: _decoration(
                          'Username',
                          Icons.account_circle_outlined,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Enter username'
                                : null,
                      ),

                      const SizedBox(height: 18),

                      TextFormField(
                        controller: _emailController,
                        decoration: _decoration(
                          'Email (Optional)',
                          Icons.email_outlined,
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value != null &&
                              value.trim().isNotEmpty &&
                              !RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      DropdownButtonFormField<int>(
                        initialValue: _roles.any(
                          (role) => role['id'] == _selectedRole,
                        )
                            ? _selectedRole
                            : null,
                        decoration: _decoration(
                          'Employee Role',
                          Icons.work_outline,
                        ),
                        items: _roles.map((role) {
                          return DropdownMenuItem<int>(
                            value: role['id'] as int,
                            child: Text(role['name'] as String),
                          );
                        }).toList(),
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedRole = value;
                                  });
                                }
                              },
                        validator: (value) =>
                            value == null ? 'Select employee role' : null,
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed:
                              _isLoading ? null : _updateEmployee,
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isLoading
                                ? 'Saving Changes...'
                                : 'Save Changes',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
