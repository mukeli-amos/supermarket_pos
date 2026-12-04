


import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://localhost:3001/api';

  static String? authToken;

  // Common request headers.
  static Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

  // Decode API response safely.
  static Map<String, dynamic> _decodeResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) return decoded;

      return {
        'success': false,
        'message': 'Unexpected server response format.',
      };
    } catch (error) {
      final body = response.body.length > 300
          ? response.body.substring(0, 300)
          : response.body;

      return {
        'success': false,
        'message': 'Invalid server response (HTTP ${response.statusCode}): $body',
      };
    }
  }

  // =====================================================
  // INVENTORY MANAGEMENT
  // =====================================================

  // GET INVENTORY AND STOCK SUMMARY
  static Future<Map<String, dynamic>> getInventory({
    String search = '',
    String stockStatus = 'All',
  }) async {
    try {
      final queryParams = <String, String>{};

      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      if (stockStatus != 'All') {
        queryParams['stock_status'] = stockStatus;
      }

      final uri = Uri.parse('$baseUrl/inventory').replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200 && data['success'] == true,
        'inventory': data['inventory'] ?? [],
        'summary': data['summary'] ?? {},
        'total': data['total'] ?? 0,
        'message': data['message'],
      };
    } catch (error) {
      return {
        'success': false,
        'inventory': [],
        'summary': {},
        'message': 'Could not retrieve inventory: $error',
      };
    }
  }

  // ADJUST STOCK
  static Future<Map<String, dynamic>> adjustStock({
    required int productId,
    required String movementType,
    required double quantity,
    required String reason,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/inventory/adjustments'),
        headers: _headers,
        body: jsonEncode({
          'product_id': productId,
          'movement_type': movementType,
          'quantity': quantity,
          'reason': reason.trim(),
        }),
      );

      final data = _decodeResponse(response);

      return {
        ...data,
        'success': response.statusCode == 201 && data['success'] == true,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not adjust stock: $error',
      };
    }
  }

  // GET STOCK MOVEMENT HISTORY
  static Future<Map<String, dynamic>> getStockMovements({
    String search = '',
    String movementType = 'All',
  }) async {
    try {
      final queryParams = <String, String>{};

      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      if (movementType != 'All') {
        queryParams['movement_type'] = movementType;
      }

      final uri = Uri.parse('$baseUrl/inventory/movements').replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200 &&
            data['success'] == true,
        'movements': data['movements'] ?? [],
        'total': data['total'] ?? 0,
        'message': data['message'],
      };
    } catch (error) {
      return {
        'success': false,
        'movements': [],
        'message': 'Could not retrieve stock movements: $error',
      };
    }
  }

  // =====================================================
  // 1. LOGIN
  // =====================================================

  static Future<Map<String, dynamic>> login({
    required String login,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: _headers,
        body: jsonEncode({
          'login': login.trim(),
          'password': password,
        }),
      );

      final data = _decodeResponse(response);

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

  // =====================================================
  // 2. REGISTER EMPLOYEE
  // =====================================================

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
        headers: _headers,
        body: jsonEncode({
          'fullname': fullname.trim(),
          'username': username.trim(),
          'email': email.trim().isEmpty ? null : email.trim(),
          'password': password,
          'role_id': roleId,
        }),
      );

      final data = _decodeResponse(response);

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

  // =====================================================
  // 3. GET EMPLOYEES
  // =====================================================

  static Future<Map<String, dynamic>> getEmployees({
    String search = '',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/employees').replace(
        queryParameters:
            search.trim().isEmpty ? null : {'search': search.trim()},
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'employees': data['employees'] ?? [],
          'total': data['total'] ?? 0,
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

  // =====================================================
  // 4. UPDATE EMPLOYEE
  // =====================================================

  static Future<Map<String, dynamic>> updateEmployee({
    required int employeeId,
    required String fullname,
    required String username,
    required String email,
    required int roleId,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/auth/employees/$employeeId'),
        headers: _headers,
        body: jsonEncode({
          'fullname': fullname.trim(),
          'username': username.trim(),
          'email': email.trim().isEmpty ? null : email.trim(),
          'role_id': roleId,
        }),
      );

      final data = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Employee updated successfully.',
          'user': data['user'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Employee update failed.',
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Unable to connect to the server.',
      };
    }
  }

  // =====================================================
  // 11. SALES MANAGEMENT
  // =====================================================

  // GET SALES HISTORY
  static Future<Map<String, dynamic>> getSales({
    String search = '',
    String paymentMethod = '',
    String saleStatus = '',
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      if (paymentMethod.isNotEmpty && paymentMethod != 'All') {
        queryParams['payment_method'] = paymentMethod;
      }

      if (saleStatus.isNotEmpty) {
        queryParams['sale_status'] = saleStatus;
      }

      final uri = Uri.parse('$baseUrl/sales').replace(
        queryParameters: queryParams,
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        'sales': data['sales'] ?? [],
        'pagination': data['pagination'] ?? {},
        'total_records': data['total_records'] ?? 0,
        'total_pages': data['total_pages'] ?? 1,
        'page': data['page'] ?? page,
        'limit': data['limit'] ?? limit,
        'message': data['message'],
      };
    } catch (error) {
      return {
        'success': false,
        'sales': [],
        'message': 'Could not retrieve sales: $error',
      };
    }
  }

  // GET ALL PAYMENT TRANSACTIONS
  static Future<Map<String, dynamic>> getPaymentTransactions({
    String search = '',
    String paymentMethod = '',
    String paymentStatus = '',
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      if (paymentMethod.isNotEmpty && paymentMethod != 'All') {
        queryParams['payment_method'] = paymentMethod;
      }

      if (paymentStatus.isNotEmpty && paymentStatus != 'All') {
        queryParams['payment_status'] = paymentStatus;
      }

      final uri = Uri.parse('$baseUrl/sales/transactions')
          .replace(queryParameters: queryParams);

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200 &&
            data['success'] == true,
        'transactions': data['transactions'] ?? [],
        'pagination': data['pagination'] ?? {},
        'total_records': data['total_records'] ?? 0,
        'total_pages': data['total_pages'] ?? 1,
        'message': data['message'],
      };
    } catch (error) {
      return {
        'success': false,
        'transactions': [],
        'message': 'Could not retrieve payment transactions: $error',
      };
    }
  }

  // GET INDIVIDUAL SALE DETAILS
  static Future<Map<String, dynamic>> getSale({
    required int saleId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/sales/$saleId'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve sale details: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> createSale({
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
    double discount = 0,
    double taxAmount = 0,
    String referenceNumber = '',
    int? customerId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/sales'),
        headers: _headers,
        body: jsonEncode({
          'payment_method': paymentMethod,
          'items': items,
          'discount': discount,
          'tax_amount': taxAmount,
          'reference_number': referenceNumber.trim().isEmpty
              ? null
              : referenceNumber.trim(),
          'customer_id': customerId,
        }),
      );

      final data = _decodeResponse(response);

      return {
        ...data,
        'success': response.statusCode == 201 && data['success'] == true,
        'http_status': response.statusCode,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not complete sale: $error',
      };
    }
  }

  // =====================================================
  // 5. ACTIVATE / DEACTIVATE EMPLOYEE
  // =====================================================

  static Future<Map<String, dynamic>> updateEmployeeStatus({
    required int employeeId,
    required bool isActive,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/auth/employees/$employeeId/status'),
        headers: _headers,
        body: jsonEncode({'is_active': isActive}),
      );

      final data = _decodeResponse(response);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Employee status updated.',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Could not update employee status.',
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Unable to connect to the server.',
      };
    }
  }

  // =====================================================
  // 6. SUPPLIER MANAGEMENT
  // =====================================================

  static Future<Map<String, dynamic>> getSuppliers({
    String search = '',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/suppliers').replace(
        queryParameters:
            search.trim().isEmpty ? null : {'search': search.trim()},
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve suppliers: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> getSupplier({
    required int supplierId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/suppliers/$supplierId'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve supplier: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> registerSupplier({
    required String supplierName,
    String contactPerson = '',
    String phone = '',
    String email = '',
    String taxPin = '',
    String address = '',
    String notes = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/suppliers'),
        headers: _headers,
        body: jsonEncode({
          'supplier_name': supplierName,
          'contact_person': contactPerson,
          'phone': phone,
          'email': email,
          'tax_pin': taxPin,
          'address': address,
          'notes': notes,
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 201,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not register supplier: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> updateSupplier({
    required int supplierId,
    required String supplierName,
    String contactPerson = '',
    String phone = '',
    String email = '',
    String taxPin = '',
    String address = '',
    String notes = '',
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/suppliers/$supplierId'),
        headers: _headers,
        body: jsonEncode({
          'supplier_name': supplierName,
          'contact_person': contactPerson,
          'phone': phone,
          'email': email,
          'tax_pin': taxPin,
          'address': address,
          'notes': notes,
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not update supplier: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> updateSupplierStatus({
    required int supplierId,
    required bool isActive,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/suppliers/$supplierId/status'),
        headers: _headers,
        body: jsonEncode({'is_active': isActive}),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not update supplier status: $error',
      };
    }
  }

  // =====================================================
  // 7. PRODUCT CATEGORIES
  // =====================================================

  static Future<Map<String, dynamic>> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/categories'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve categories: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> registerCategory({
    required String categoryName,
    String description = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products/categories'),
        headers: _headers,
        body: jsonEncode({
          'category_name': categoryName.trim(),
          'description': description.trim(),
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 201,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not register category: $error',
      };
    }
  }

  // =====================================================
  // 8. MEASUREMENT UNITS
  // =====================================================

  static Future<Map<String, dynamic>> getUnits() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/units'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve units: $error',
      };
    }
  }

  // =====================================================
  // 9. PRODUCT MANAGEMENT
  // =====================================================

  static Future<Map<String, dynamic>> getProducts({
    String search = '',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/products').replace(
        queryParameters:
            search.trim().isEmpty ? null : {'search': search.trim()},
      );

      final response = await http.get(uri, headers: _headers);
      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve products: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> getProduct({
    required int productId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products/$productId'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve product: $error',
      };
    }
  }

  // REGISTER PRODUCT
  static Future<Map<String, dynamic>> registerProduct({
    required String productName,
    String barcode = '',
    String sku = '',
    int? categoryId,
    required int baseUnitId,
    required double costPrice,
    required double sellingPrice,
    double openingStock = 0,

    // Optional supplier for opening stock.
    int? supplierId,

    double reorderLevel = 0,
    List<Map<String, dynamic>> additionalUnits = const [],
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products'),
        headers: _headers,
        body: jsonEncode({
          'product_name': productName.trim(),
          'barcode': barcode.trim().isEmpty ? null : barcode.trim(),
          'sku': sku.trim().isEmpty ? null : sku.trim(),
          'category_id': categoryId,
          'base_unit_id': baseUnitId,
          'cost_price': costPrice,
          'selling_price': sellingPrice,
          'opening_stock': openingStock,

          // Sent as null when no supplier is selected.
          'opening_supplier_id': supplierId,

          'reorder_level': reorderLevel,
          'additional_units': additionalUnits,
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 201,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not register product: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> updateProduct({
    required int productId,
    required String productName,
    String barcode = '',
    String sku = '',
    int? categoryId,
    required int baseUnitId,
    required double costPrice,
    required double reorderLevel,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/products/$productId'),
        headers: _headers,
        body: jsonEncode({
          'product_name': productName.trim(),
          'barcode': barcode.trim().isEmpty ? null : barcode.trim(),
          'sku': sku.trim().isEmpty ? null : sku.trim(),
          'category_id': categoryId,
          'base_unit_id': baseUnitId,
          'cost_price': costPrice,
          'reorder_level': reorderLevel,
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not update product: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> updateProductStatus({
    required int productId,
    required bool isActive,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/products/$productId/status'),
        headers: _headers,
        body: jsonEncode({'is_active': isActive}),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not update product status: $error',
      };
    }
  }

  // =====================================================
  // 10. PURCHASE MANAGEMENT
  // =====================================================

  static Future<Map<String, dynamic>> getPurchases({
    String search = '',
    String status = '',
  }) async {
    try {
      final queryParams = <String, String>{};

      if (search.trim().isNotEmpty) {
        queryParams['search'] = search.trim();
      }

      if (status.trim().isNotEmpty) {
        queryParams['status'] = status.trim();
      }

      final uri = Uri.parse('$baseUrl/purchases').replace(
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final response = await http.get(
        uri,
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve purchases: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> getPurchase({
    required int purchaseId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/purchases/$purchaseId'),
        headers: _headers,
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 200,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not retrieve purchase: $error',
      };
    }
  }

  static Future<Map<String, dynamic>> createPurchase({
    required int supplierId,
    String invoiceNumber = '',
    String? purchaseDate,
    double discount = 0,
    required List<Map<String, dynamic>> items,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/purchases'),
        headers: _headers,
        body: jsonEncode({
          'supplier_id': supplierId,
          'invoice_number': invoiceNumber.trim(),
          'purchase_date': purchaseDate,
          'discount': discount,
          'items': items,
        }),
      );

      final data = _decodeResponse(response);

      return {
        'success': response.statusCode == 201,
        ...data,
      };
    } catch (error) {
      return {
        'success': false,
        'message': 'Could not create purchase: $error',
      };
    }
  }
}
