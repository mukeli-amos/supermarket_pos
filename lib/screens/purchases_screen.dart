
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  static const Color navy = Color(0xFF172B4D);
  static const Color blue = Color(0xFF2878D0);
  static const Color background = Color(0xFFF3F5F8);

  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _costController = TextEditingController();
  final _invoiceController = TextEditingController();

  List<Map<String, dynamic>> _purchases = [];
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _units = [];

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  int? _toInt(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  double _toDouble(dynamic value) {
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> _extractList(
    Map<String, dynamic> response,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = response[key];

      if (value is List) {
        return value
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    }

    final data = response['data'];

    if (data is List) {
      return data
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (data is Map) {
      for (final key in keys) {
        final value = data[key];

        if (value is List) {
          return value
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      }
    }

    return [];
  }

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.getPurchases(),
        ApiService.getSuppliers(),
        ApiService.getProducts(),
        ApiService.getUnits(),
      ]);

      if (!mounted) return;

      final purchaseResult = results[0];
      final supplierResult = results[1];
      final productResult = results[2];
      final unitResult = results[3];

      if (purchaseResult['success'] != true) {
        throw Exception(
          purchaseResult['message'] ?? 'Could not load purchases.',
        );
      }

      if (supplierResult['success'] != true) {
        throw Exception(
          supplierResult['message'] ?? 'Could not load suppliers.',
        );
      }

      if (productResult['success'] != true) {
        throw Exception(
          productResult['message'] ?? 'Could not load products.',
        );
      }

      if (unitResult['success'] != true) {
        throw Exception(
          unitResult['message'] ?? 'Could not load units.',
        );
      }

      setState(() {
        _purchases = _extractList(
          purchaseResult,
          ['purchases'],
        );

        _suppliers = _extractList(
          supplierResult,
          ['suppliers'],
        ).where((item) => item['is_active'] != false).toList();

        _products = _extractList(
          productResult,
          ['products'],
        ).where((item) => item['is_active'] != false).toList();

        _units = _extractList(
          unitResult,
          ['units'],
        );

        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  double get _totalPurchases {
    return _purchases.fold(
      0,
      (total, purchase) =>
          total + _toDouble(purchase['total_amount']),
    );
  }

  int get _totalItems {
    return _purchases.fold(
      0,
      (total, purchase) =>
          total + (_toInt(purchase['item_count']) ?? 0),
    );
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _currency(dynamic value) {
    return 'KSh ${_toDouble(value).toStringAsFixed(2)}';
  }

  String _supplierName(int? id) {
    for (final supplier in _suppliers) {
      if (_toInt(supplier['id']) == id) {
        return supplier['supplier_name']?.toString() ?? 'Supplier';
      }
    }

    return 'Supplier #${id ?? '-'}';
  }

  List<Map<String, dynamic>> _getProductUnits(
    Map<String, dynamic> product,
  ) {
    final sellingUnits = product['selling_units'];

    if (sellingUnits is List && sellingUnits.isNotEmpty) {
      return sellingUnits
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    final baseUnitId = _toInt(product['base_unit_id']);

    final baseUnit = _units.where(
      (unit) => _toInt(unit['id']) == baseUnitId,
    );

    if (baseUnit.isNotEmpty) {
      return [
        {
          'unit_id': baseUnitId,
          'unit_name': baseUnit.first['unit_name'],
          'abbreviation': baseUnit.first['abbreviation'],
          'conversion_factor': 1,
        }
      ];
    }

    return [];
  }

  String _unitName(Map<String, dynamic> unit) {
    final name = unit['unit_name'] ??
        unit['name'] ??
        'Unit';

    final abbreviation = unit['abbreviation'];

    if (abbreviation != null &&
        abbreviation.toString().isNotEmpty) {
      return '$name ($abbreviation)';
    }

    return name.toString();
  }

  Future<void> _showPurchaseForm() async {
    if (_suppliers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Register a supplier before recording a purchase.'),
        ),
      );
      return;
    }

    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Register a product before recording a purchase.'),
        ),
      );
      return;
    }

    _quantityController.clear();
    _costController.clear();
    _invoiceController.clear();

    int? selectedSupplierId = _toInt(_suppliers.first['id']);
    int? selectedProductId = _toInt(_products.first['id']);

    DateTime selectedDate = DateTime.now();

    final initialUnits = _getProductUnits(_products.first);

    int? selectedUnitId = initialUnits.isNotEmpty
        ? _toInt(
            initialUnits.first['unit_id'] ??
                initialUnits.first['id'],
          )
        : null;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedProduct = _products.firstWhere(
              (product) =>
                  _toInt(product['id']) == selectedProductId,
              orElse: () => _products.first,
            );

            final productUnits = _getProductUnits(selectedProduct);

            final validUnitIds = productUnits
                .map(
                  (unit) => _toInt(
                    unit['unit_id'] ?? unit['id'],
                  ),
                )
                .whereType<int>()
                .toList();

            if (!validUnitIds.contains(selectedUnitId)) {
              selectedUnitId =
                  validUnitIds.isNotEmpty ? validUnitIds.first : null;
            }

            return AlertDialog(
              title: const Text(
                'Record New Purchase',
                style: TextStyle(
                  color: navy,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DropdownButtonFormField<int>(
                          initialValue: selectedSupplierId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Supplier',
                            prefixIcon: Icon(Icons.business_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: _suppliers.map((supplier) {
                            final id = _toInt(supplier['id']);

                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(
                                supplier['supplier_name']?.toString() ??
                                    'Supplier',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedSupplierId = value;
                            });
                          },
                          validator: (value) =>
                              value == null ? 'Select a supplier.' : null,
                        ),
                        const SizedBox(height: 14),

                        DropdownButtonFormField<int>(
                          initialValue: selectedProductId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Product',
                            prefixIcon: Icon(Icons.inventory_2_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: _products.map((product) {
                            return DropdownMenuItem<int>(
                              value: _toInt(product['id']),
                              child: Text(
                                product['product_name']?.toString() ??
                                    'Product',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedProductId = value;

                              final product = _products.firstWhere(
                                (item) => _toInt(item['id']) == value,
                                orElse: () => _products.first,
                              );

                              final units = _getProductUnits(product);

                              selectedUnitId = units.isNotEmpty
                                  ? _toInt(
                                      units.first['unit_id'] ??
                                          units.first['id'],
                                    )
                                  : null;
                            });
                          },
                          validator: (value) =>
                              value == null ? 'Select a product.' : null,
                        ),
                        const SizedBox(height: 14),

                        DropdownButtonFormField<int>(
                          initialValue: selectedUnitId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Purchase Unit',
                            prefixIcon: Icon(Icons.straighten),
                            border: OutlineInputBorder(),
                          ),
                          items: productUnits.map((unit) {
                            return DropdownMenuItem<int>(
                              value: _toInt(
                                unit['unit_id'] ?? unit['id'],
                              ),
                              child: Text(_unitName(unit)),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setDialogState(() {
                              selectedUnitId = value;
                            });
                          },
                          validator: (value) =>
                              value == null ? 'Select a unit.' : null,
                        ),
                        const SizedBox(height: 14),

                        TextFormField(
                          controller: _invoiceController,
                          decoration: const InputDecoration(
                            labelText: 'Invoice Number',
                            prefixIcon: Icon(Icons.receipt_long_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 14),

                        TextFormField(
                          controller: _quantityController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Quantity',
                            prefixIcon: Icon(Icons.numbers),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final quantity = double.tryParse(
                              value?.trim() ?? '',
                            );

                            if (quantity == null || quantity <= 0) {
                              return 'Enter a valid quantity.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        TextFormField(
                          controller: _costController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Cost per Unit (KSh)',
                            prefixIcon: Icon(Icons.payments_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final cost = double.tryParse(
                              value?.trim() ?? '',
                            );

                            if (cost == null || cost <= 0) {
                              return 'Enter a valid unit cost.';
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        InkWell(
                          onTap: () async {
                            final pickedDate = await showDatePicker(
                              context: dialogContext,
                              initialDate: selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now(),
                            );

                            if (pickedDate != null &&
                                dialogContext.mounted) {
                              setDialogState(() {
                                selectedDate = pickedDate;
                              });
                            }
                          },
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Purchase Date',
                              prefixIcon: Icon(Icons.calendar_today),
                              border: OutlineInputBorder(),
                            ),
                            child: Text(_formatDate(selectedDate)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: _isSaving
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) {
                            return;
                          }

                          if (selectedSupplierId == null ||
                              selectedProductId == null ||
                              selectedUnitId == null) {
                            return;
                          }

                          setDialogState(() {
                            _isSaving = true;
                          });

                          try {
                            final result =
                                await ApiService.createPurchase(
                              supplierId: selectedSupplierId!,
                              invoiceNumber:
                                  _invoiceController.text.trim(),
                              purchaseDate:
                                  selectedDate.toIso8601String(),
                              items: [
                                {
                                  'product_id': selectedProductId,
                                  'unit_id': selectedUnitId,
                                  'quantity': double.parse(
                                    _quantityController.text.trim(),
                                  ),
                                  'unit_cost': double.parse(
                                    _costController.text.trim(),
                                  ),
                                }
                              ],
                            );

                            // Verify both contexts before using them.
                            if (!mounted || !dialogContext.mounted) {
                              return;
                            }

                            if (result['success'] == true) {
                              Navigator.pop(dialogContext);

                              await _loadData();

                              if (!mounted) return;

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Purchase saved successfully.',
                                  ),
                                ),
                              );
                            } else {
                              setDialogState(() {
                                _isSaving = false;
                              });

                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Could not save purchase.',
                                  ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (!mounted || !dialogContext.mounted) {
                              return;
                            }

                            setDialogState(() {
                              _isSaving = false;
                            });

                            ScaffoldMessenger.of(dialogContext).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Error saving purchase: $error',
                                ),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Purchase'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F0FE),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 27, color: blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _costController.dispose();
    _invoiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Purchase Management',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: navy,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Manage supplier purchases and incoming stock.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 22),

          LayoutBuilder(
            builder: (context, constraints) {
              final cards = [
                _summaryCard(
                  'Total Purchases',
                  _currency(_totalPurchases),
                  Icons.shopping_bag_outlined,
                ),
                _summaryCard(
                  'Purchase Records',
                  '${_purchases.length}',
                  Icons.receipt_long_outlined,
                ),
                _summaryCard(
                  'Purchase Lines',
                  '$_totalItems',
                  Icons.inventory_2_outlined,
                ),
              ];

              if (constraints.maxWidth > 650) {
                return Row(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      Expanded(child: cards[i]),
                      if (i != cards.length - 1)
                        const SizedBox(width: 15),
                    ],
                  ],
                );
              }

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: cards.map((card) {
                  return SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: card,
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _showPurchaseForm,
              icon: const Icon(Icons.add),
              label: const Text('Record Purchase'),
              style: ElevatedButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          Expanded(
            child: Card(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Purchase History',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: navy,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          onPressed: _isLoading ? null : _loadData,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(),
                          )
                        : _errorMessage != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.error_outline,
                                        color: Colors.red,
                                        size: 40,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        _errorMessage!,
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton(
                                        onPressed: _loadData,
                                        child: const Text('Retry'),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : _purchases.isEmpty
                                ? const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.receipt_long_outlined,
                                          size: 55,
                                          color: Colors.grey,
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                          'No purchase records available.',
                                          style: TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: SingleChildScrollView(
                                      child: DataTable(
                                        headingRowColor:
                                            WidgetStateProperty.all(
                                          const Color(0xFFF3F5F8),
                                        ),
                                        columns: const [
                                          DataColumn(label: Text('Date')),
                                          DataColumn(label: Text('Invoice')),
                                          DataColumn(label: Text('Supplier')),
                                          DataColumn(label: Text('Items')),
                                          DataColumn(label: Text('Subtotal')),
                                          DataColumn(label: Text('Total')),
                                          DataColumn(label: Text('Status')),
                                        ],
                                        rows: _purchases.map((purchase) {
                                          final supplierId =
                                              _toInt(purchase['supplier_id']);

                                          return DataRow(
                                            cells: [
                                              DataCell(
                                                Text(
                                                  _formatDate(
                                                    purchase['purchase_date'],
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  purchase['invoice_number']
                                                          ?.toString() ??
                                                      '-',
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  purchase['supplier_name']
                                                          ?.toString() ??
                                                      _supplierName(supplierId),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  '${purchase['item_count'] ?? 0}',
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  _currency(
                                                    purchase['subtotal'],
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  _currency(
                                                    purchase['total_amount'],
                                                  ),
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                              DataCell(
                                                Text(
                                                  purchase['purchase_status']
                                                          ?.toString() ??
                                                      '-',
                                                ),
                                              ),
                                            ],
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
