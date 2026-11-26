
import 'package:flutter/material.dart';

class AppProvider extends ChangeNotifier {
  String? _employeeName;
  String? _employeeRole;
  bool _isLoggedIn = false;

  String? get employeeName => _employeeName;
  String? get employeeRole => _employeeRole;
  bool get isLoggedIn => _isLoggedIn;

  void login({
    required String name,
    required String role,
  }) {
    _employeeName = name;
    _employeeRole = role;
    _isLoggedIn = true;

    notifyListeners();
  }

  void logout() {
    _employeeName = null;
    _employeeRole = null;
    _isLoggedIn = false;

    notifyListeners();
  }
}
