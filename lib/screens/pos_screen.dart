
import 'package:flutter/material.dart';
import '../services/api_service.dart';

const Color navy = Color(0xFF172B4D);
const Color blue = Color(0xFF2878D0);
const Color background = Color(0xFFF3F5F8);

// Shared conversion functions.
double _toDouble(dynamic value) {
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _toInt(dynamic value) {
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class _CartItem {
  final Map<String, dynamic> product;
  Map<String, dynamic> unit;
  int quantity;

  _CartItem({
    required this.product,
    required this.unit,
  }) : quantity = 1;

  double get price => _toDouble(unit['selling_price']);

  double get conversionFactor =>
      _toDouble(unit['conversion_factor']);

  double get subtotal => price * quantity;
}

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  List<Map<String, dynamic>> _products = [];
  final Map<int, _CartItem> _cart = {};

  bool _isLoading = true;
  bool _isProcessing = false;

  String _paymentMethod = 'cash';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  // LOAD PRODUCTS FROM DATABASE
  Future<void> _loadProducts() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final response = await ApiService.getProducts();

      if (response['success'] == false) {
        throw Exception(
          response['message'] ?? 'Failed to load products.',
        );
      }

      final rawProducts = response['products'] ??
          (response['data'] is Map
              ? response['data']['products']
              : null);

      if (rawProducts is! List) {
        throw Exception('Invalid products response.');
      }

      final loadedProducts = rawProducts
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((product) {
        final active = product['is_active'] == true ||
            product['is_active'].toString() == 'true';

        final stock = _toDouble(product['stock_on_hand']);
        final units = product['selling_units'];

        return active &&
            stock > 0 &&
            units is List &&
            units.isNotEmpty;
      }).toList();

      if (!mounted) return;

      setState(() {
        _products = loadedProducts;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);
      _showMessage('Products error: $error');
    }
  }

  // SEARCH PRODUCTS
  List<Map<String, dynamic>> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) return _products;

    return _products.where((product) {
      final name =
          (product['product_name'] ?? '').toString().toLowerCase();

      final barcode =
          (product['barcode'] ?? '').toString().toLowerCase();

      final sku =
          (product['sku'] ?? '').toString().toLowerCase();

      return name.contains(query) ||
          barcode.contains(query) ||
          sku.contains(query);
    }).toList();
  }

  // CART TOTAL
  double get _total {
    return _cart.values.fold(
      0,
      (sum, item) => sum + item.subtotal,
    );
  }

  // GET SELLING UNITS
  List<Map<String, dynamic>> _getSellingUnits(
    Map<String, dynamic> product,
  ) {
    final rawUnits = product['selling_units'];

    if (rawUnits is! List) return [];

    return rawUnits
        .whereType<Map>()
        .map((unit) => Map<String, dynamic>.from(unit))
        .toList();
  }

  // GET DEFAULT SELLING UNIT
  Map<String, dynamic>? _defaultUnit(
    Map<String, dynamic> product,
  ) {
    final units = _getSellingUnits(product);

    if (units.isEmpty) return null;

    return units.firstWhere(
      (unit) =>
          unit['is_default'] == true ||
          unit['is_default'].toString() == 'true',
      orElse: () => units.first,
    );
  }

  // ADD PRODUCT TO CART
  void _addToCart(Map<String, dynamic> product) {
    final productId = _toInt(product['id']);
    final stock = _toDouble(product['stock_on_hand']);

    if (productId <= 0) {
      _showMessage('Invalid product ID.');
      return;
    }

    if (stock <= 0) {
      _showMessage('This product is out of stock.');
      return;
    }

    if (_cart.containsKey(productId)) {
      _changeQuantity(productId, 1);
      return;
    }

    final units = _getSellingUnits(product);

    if (units.isEmpty) {
      _showMessage('No selling units found for this product.');
      return;
    }

    final unit = _defaultUnit(product);

    if (unit == null) {
      _showMessage('Could not find a selling unit.');
      return;
    }

    final unitId = _toInt(unit['unit_id']);
    final conversion = _toDouble(unit['conversion_factor']);
    final price = _toDouble(unit['selling_price']);

    if (unitId <= 0 || conversion <= 0 || price <= 0) {
      _showMessage('Invalid selling unit, conversion or price.');
      return;
    }

    if (conversion > stock) {
      _showMessage('Insufficient stock available.');
      return;
    }

    setState(() {
      _cart[productId] = _CartItem(
        product: product,
        unit: unit,
      );
    });

    _showMessage('${product['product_name']} added to cart.');
  }

  // CHANGE PRODUCT QUANTITY
  void _changeQuantity(int productId, int change) {
    final item = _cart[productId];

    if (item == null) return;

    final newQuantity = item.quantity + change;

    if (newQuantity <= 0) {
      setState(() {
        _cart.remove(productId);
      });
      return;
    }

    final stock = _toDouble(item.product['stock_on_hand']);
    final requiredStock = newQuantity * item.conversionFactor;

    if (requiredStock > stock) {
      _showMessage('Not enough stock available.');
      return;
    }

    setState(() {
      item.quantity = newQuantity;
    });
  }

  // CHANGE SELLING UNIT
  void _changeUnit(
    int productId,
    Map<String, dynamic> newUnit,
  ) {
    final item = _cart[productId];

    if (item == null) return;

    final stock = _toDouble(item.product['stock_on_hand']);
    final conversion = _toDouble(newUnit['conversion_factor']);
    final price = _toDouble(newUnit['selling_price']);

    if (conversion <= 0 || price <= 0) {
      _showMessage('Invalid selling unit or price.');
      return;
    }

    final requiredStock = item.quantity * conversion;

    if (requiredStock > stock) {
      _showMessage('Not enough stock for this selling unit.');
      return;
    }

    setState(() {
      item.unit = newUnit;
    });
  }

  // SHOW MESSAGE
  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // PAYMENT DIALOG
  Future<Map<String, String>?> _showPaymentDialog() async {
    String method = _paymentMethod;
    final referenceController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Complete Sale'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Total: KSh ${_total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Select payment method'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: method,
                    decoration: const InputDecoration(
                      labelText: 'Payment method',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'cash',
                        child: Text('Cash'),
                      ),
                      DropdownMenuItem(
                        value: 'mpesa',
                        child: Text('M-Pesa'),
                      ),
                      DropdownMenuItem(
                        value: 'bank_card',
                        child: Text('Bank Card'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          method = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: referenceController,
                    decoration: InputDecoration(
                      labelText: method == 'mpesa'
                          ? 'M-Pesa transaction code'
                          : 'Payment reference (optional)',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  if (method == 'mpesa') ...[
                    const SizedBox(height: 8),
                    const Text(
                      'M-Pesa payment will remain pending until confirmed.',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext, {
                      'method': method,
                      'reference': referenceController.text.trim(),
                    });
                  },
                  child: const Text('Confirm Sale'),
                ),
              ],
            );
          },
        );
      },
    );

    referenceController.dispose();
    return result;
  }

  // BUILD RECEIPT DATA FROM BACKEND RESPONSE
  Map<String, dynamic> _prepareReceipt(
    Map<String, dynamic> response,
    String paymentMethod,
  ) {
    // Prefer the receipt object returned by the backend.
    final receiptData = response['receipt'];

    if (receiptData is Map) {
      return Map<String, dynamic>.from(receiptData);
    }

    // Fallback for the existing backend response:
    // { sale, items, payment }
    final sale = response['sale'] is Map
        ? Map<String, dynamic>.from(response['sale'])
        : <String, dynamic>{};

    final payment = response['payment'] is Map
        ? Map<String, dynamic>.from(response['payment'])
        : <String, dynamic>{};

    final rawItems = response['items'];

    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
        : <Map<String, dynamic>>[];

    final saleId = sale['id'];

    return {
      'receipt_number': saleId == null
          ? 'N/A'
          : 'SALE-${saleId.toString().padLeft(6, '0')}',
      'sale_id': saleId,
      'sale_date': sale['created_at'] ??
          DateTime.now().toIso8601String(),
      'cashier_id': sale['user_id'],
      'items': items,
      'subtotal': sale['subtotal'] ?? 0,
      'discount': sale['discount'] ?? 0,
      'tax_amount': sale['tax_amount'] ?? 0,
      'total_amount': sale['total_amount'] ?? 0,
      'payment_method':
          payment['payment_method'] ?? paymentMethod,
      'payment_status': payment['payment_status'] ??
          (paymentMethod == 'mpesa' ? 'pending' : 'successful'),
      'reference_number': payment['reference_number'],
    };
  }

  // RECEIPT ROW
  Widget _receiptRow(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text('KSh ${amount.toStringAsFixed(2)}'),
        ],
      ),
    );
  }

  // DISPLAY RECEIPT
  void _showReceipt(Map<String, dynamic> receipt) {
    final rawItems = receipt['items'];

    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList()
        : <Map<String, dynamic>>[];

    final receiptNumber =
        receipt['receipt_number']?.toString() ?? 'N/A';

    final saleDate = DateTime.tryParse(
      receipt['sale_date']?.toString() ?? '',
    );

    final total = _toDouble(receipt['total_amount']);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Center(
            child: Text(
              'SUPERMARKET RECEIPT',
              style: TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Text('SALES RECEIPT')),
                  const Divider(),

                  Text('Receipt: $receiptNumber'),
                  Text('Sale ID: ${receipt['sale_id'] ?? 'N/A'}'),
                  Text('Cashier ID: ${receipt['cashier_id'] ?? 'N/A'}'),
                  Text(
                    'Date: ${saleDate?.toLocal().toString().substring(0, 16) ?? 'N/A'}',
                  ),

                  const Divider(),

                  const Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text(
                          'Product',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Qty',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Total',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),

                  const Divider(),

                  ...items.map((item) {
                    final name =
                        item['product_name']?.toString() ?? 'Product';

                    final unitName =
                        item['unit_name']?.toString() ?? '';

                    final quantity = _toDouble(item['quantity']);
                    final lineTotal = _toDouble(item['line_total']);

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (unitName.isNotEmpty)
                                  Text(
                                    unitName,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              quantity.toStringAsFixed(2),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              lineTotal.toStringAsFixed(2),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const Divider(),

                  _receiptRow(
                    'Subtotal',
                    _toDouble(receipt['subtotal']),
                  ),
                  _receiptRow(
                    'Discount',
                    _toDouble(receipt['discount']),
                  ),
                  _receiptRow(
                    'Tax',
                    _toDouble(receipt['tax_amount']),
                  ),

                  const Divider(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'TOTAL',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'KSh ${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: blue,
                        ),
                      ),
                    ],
                  ),

                  const Divider(),

                  Text(
                    'Payment: ${receipt['payment_method']?.toString().toUpperCase() ?? 'N/A'}',
                  ),
                  Text(
                    'Status: ${receipt['payment_status']?.toString().toUpperCase() ?? 'N/A'}',
                  ),

                  if (receipt['reference_number'] != null &&
                      receipt['reference_number'].toString().isNotEmpty)
                    Text('Reference: ${receipt['reference_number']}'),

                  const SizedBox(height: 15),

                  const Center(
                    child: Text(
                      'Thank you for shopping with us!',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }

  // CHECKOUT AND SAVE SALE
  Future<void> _checkout() async {
    if (_cart.isEmpty) {
      _showMessage('Add products to the cart first.');
      return;
    }

    if (_isProcessing) return;

    final payment = await _showPaymentDialog();

    if (payment == null || !mounted) return;

    final paymentMethod = payment['method']!;
    final reference = payment['reference']!;

    // Keep a snapshot of the sale before sending it.
    final items = _cart.values.map((item) {
      return {
        'product_id': _toInt(item.product['id']),
        'unit_id': _toInt(item.unit['unit_id']),
        'quantity': item.quantity,
        'discount': 0,
      };
    }).toList();

    setState(() {
      _isProcessing = true;
      _paymentMethod = paymentMethod;
    });

    try {
      final response = await ApiService.createSale(
        paymentMethod: paymentMethod,
        referenceNumber: reference,
        items: items,
      );

      if (!mounted) return;

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Sale could not be completed.',
        );
      }

      // Build receipt from the confirmed backend response.
      final receipt = _prepareReceipt(
        response,
        paymentMethod,
      );

      // Do not clear the cart until the backend confirms success.
      setState(() {
        _cart.clear();
        _isProcessing = false;
      });

      // Refresh stock after successful sale.
      await _loadProducts();

      if (!mounted) return;

      // Display the receipt.
      _showReceipt(receipt);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      _showMessage('Checkout failed: $error');
    }
  }

  // PRODUCT CARD
  Widget _buildProductCard(Map<String, dynamic> product) {
    final unit = _defaultUnit(product);
    final name =
        (product['product_name'] ?? 'Unnamed product').toString();

    final stock = _toDouble(product['stock_on_hand']);
    final productId = _toInt(product['id']);
    final isInCart = _cart.containsKey(productId);

    return Card(
      color: Colors.white,
      elevation: 1,
      child: InkWell(
        onTap: _isProcessing ? null : () => _addToCart(product),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 30,
                    color: blue,
                  ),
                  if (isInCart)
                    const Icon(
                      Icons.check_circle,
                      color: blue,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                unit == null
                    ? 'No selling unit'
                    : 'KSh ${_toDouble(unit['selling_price']).toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Stock: ${stock.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                    ),
                  ),
                  const Icon(
                    Icons.add_circle,
                    color: blue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // CART ITEM
  Widget _buildCartItem(int productId, _CartItem item) {
    final units = _getSellingUnits(item.product);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.product['product_name']?.toString() ?? '',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          DropdownButtonFormField<int>(
            initialValue: _toInt(item.unit['id']),
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Selling unit',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
            ),
            items: units.map((unit) {
              final unitRecordId = _toInt(unit['id']);
              final unitName =
                  unit['unit_name']?.toString() ?? 'Unit';
              final price = _toDouble(unit['selling_price']);

              return DropdownMenuItem<int>(
                value: unitRecordId,
                child: Text(
                  '$unitName - KSh ${price.toStringAsFixed(2)}',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: _isProcessing
                ? null
                : (selectedId) {
                    if (selectedId == null) return;

                    final matchingUnits = units.where(
                      (unit) => _toInt(unit['id']) == selectedId,
                    ).toList();

                    if (matchingUnits.length != 1) {
                      _showMessage(
                        'Could not identify the selected unit.',
                      );
                      return;
                    }

                    _changeUnit(productId, matchingUnits.first);
                  },
          ),

          const SizedBox(height: 5),

          Row(
            children: [
              Text(
                'KSh ${item.price.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.grey),
              ),
              const Spacer(),
              IconButton(
                onPressed: _isProcessing
                    ? null
                    : () => _changeQuantity(productId, -1),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: _isProcessing
                    ? null
                    : () => _changeQuantity(productId, 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),

          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Subtotal: KSh ${item.subtotal.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: navy,
              ),
            ),
          ),

          const Divider(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // MAIN SCREEN
  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;

    return Container(
      color: background,
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Point of Sale',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Refresh products',
                      onPressed: _isLoading || _isProcessing
                          ? null
                          : _loadProducts,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search by product, barcode or SKU...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),

                const SizedBox(height: 15),

                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(),
                        )
                      : products.isEmpty
                          ? const Center(
                              child: Text(
                                'No available products found.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : GridView.builder(
                              itemCount: products.length,
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisExtent: 155,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemBuilder: (context, index) {
                                return _buildProductCard(
                                  products[index],
                                );
                              },
                            ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 18),

          SizedBox(
            width: 350,
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Current Sale',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),

                    const Divider(height: 25),

                    Expanded(
                      child: _cart.isEmpty
                          ? const Center(
                              child: Text(
                                'No products added yet.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView(
                              children: _cart.entries.map((entry) {
                                return _buildCartItem(
                                  entry.key,
                                  entry.value,
                                );
                              }).toList(),
                            ),
                    ),

                    const Divider(),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'KSh ${_total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: blue,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    ElevatedButton(
                      onPressed: _cart.isEmpty || _isProcessing
                          ? null
                          : _checkout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                      child: _isProcessing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('CHECKOUT'),
                    ),

                    TextButton(
                      onPressed: _cart.isEmpty || _isProcessing
                          ? null
                          : () => setState(_cart.clear),
                      child: const Text(
                        'Clear Cart',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
