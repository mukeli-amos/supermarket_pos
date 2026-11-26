
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://localhost:3001/api';

  static String? authToken;
static Future<Map<String, dynamic>> getEmployees({
  String search = '',
}) async {
  try {
    final uri = Uri.parse('$baseUrl/auth/employees').replace(
      queryParameters: search.trim().isEmpty
          ? null
          : {'search': search.trim()},
    );

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $authToken',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return {
        'success': true,
        'employees': data['employees'],
        'total': data['total'],
      };
    }

    return {
      'success': false,
      'message': data['message'] ?? 'Could not retrieve employees.',
    };
  } catch (error) {
    return {
      'success': false,
      'message': 'Unable to connect to the server.',
    };
  }
}
  static Future<Map<String, dynamic>> login({
    required String login,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login': login.trim(),
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        authToken = data['token'];

        return {
          'success': true,
          'message': data['message'],
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Login failed.',
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Unable to connect to the server.',
      };
    }
  }

  static Future<Map<String, dynamic>> registerEmployee({
    required String fullname,
    required String username,
    required String email,
    required String password,
    required int roleId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({
          'fullname': fullname.trim(),
          'username': username.trim(),
          'email': email.trim().isEmpty ? null : email.trim(),
          'password': password,
          'role_id': roleId,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {
          'success': true,
          'message': data['message'],
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Registration failed.',
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Unable to connect to the server.',
      };
    }
  }
}

