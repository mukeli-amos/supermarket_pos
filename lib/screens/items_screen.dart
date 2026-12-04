import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'supplier_registration_screen.dart';

class Product {
  final int id;
  String name;
  String category;
  int? categoryId;
  int baseUnitId;
  String baseUnit;
  double costPrice;
  double price;
  double stock;
  double reorderLevel;
  bool isActive;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.categoryId,
    required this.baseUnitId,
    required this.baseUnit,
    required this.costPrice,
    required this.price,
    required this.stock,
    required this.reorderLevel,
    required this.isActive,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final sellingUnits = (json['selling_units'] as List?) ?? [];
    Map<String, dynamic>? defaultUnit;

    for (final item in sellingUnits) {
      final unit = Map<String, dynamic>.from(item);
      if (unit['is_default'] == true) {
        defaultUnit = unit;
        break;
      }
    }

    return Product(
      id: int.parse(json['id'].toString()),
      name: json['product_name']?.toString() ?? '',
      category: json['category_name']?.toString() ?? 'Uncategorised',
      categoryId: json['category_id'] == null
          ? null
          : int.parse(json['category_id'].toString()),
      baseUnitId: int.parse(json['base_unit_id'].toString()),
      baseUnit: json['base_unit_name']?.toString() ?? '',
      costPrice: double.tryParse(json['cost_price'].toString()) ?? 0,
      price: double.tryParse(
            defaultUnit?['selling_price']?.toString() ?? '0',
          ) ??
          0,
      stock: double.tryParse(json['stock_on_hand'].toString()) ?? 0,
      reorderLevel:
          double.tryParse(json['reorder_level'].toString()) ?? 0,
      isActive: json['is_active'] == true,
    );
  }
}

class _AdditionalUnitForm {
  int? unitId;
  final factorController = TextEditingController();
  final priceController = TextEditingController();

  void dispose() {
    factorController.dispose();
    priceController.dispose();
  }
}

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Product> _products = [];
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _units = [];
  List<Map<String, dynamic>> _suppliers = [];

  bool _isLoading = true;
  String? _errorMessage;

  static const Color primaryBlue = Color(0xFF2878D0);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  int _toInt(dynamic value) => int.parse(value.toString());

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        ApiService.getProducts(),
        ApiService.getCategories(),
        ApiService.getUnits(),
        ApiService.getSuppliers(),
      ]);

      if (!mounted) return;

      final productResult = results[0];
      final categoryResult = results[1];
      final unitResult = results[2];
      final supplierResult = results[3];

      if (productResult['success'] != true) {
        throw Exception(
          productResult['message'] ?? 'Could not load products.',
        );
      }

      if (categoryResult['success'] != true) {
        throw Exception(
          categoryResult['message'] ?? 'Could not load categories.',
        );
      }

      if (unitResult['success'] != true) {
        throw Exception(
          unitResult['message'] ?? 'Could not load units.',
        );
      }

      setState(() {
        _products = ((productResult['products'] as List?) ?? [])
            .map(
              (item) => Product.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();

        _categories = ((categoryResult['categories'] as List?) ?? [])
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        _units = ((unitResult['units'] as List?) ?? [])
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        _suppliers = supplierResult['success'] == true
            ? ((supplierResult['suppliers'] as List?) ?? [])
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : [];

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

  List<Product> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();

    return _products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.baseUnit.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _showProductForm({Product? product}) async {
    final nameController = TextEditingController(
      text: product?.name ?? '',
    );
    final barcodeController = TextEditingController();
    final skuController = TextEditingController();
    final costController = TextEditingController(
      text: product?.costPrice.toString() ?? '',
    );
    final sellingController = TextEditingController(
      text: product?.price.toString() ?? '',
    );
    final stockController = TextEditingController(
      text: product?.stock.toString() ?? '0',
    );
    final reorderController = TextEditingController(
      text: product?.reorderLevel.toString() ?? '0',
    );

    int? selectedCategoryId = product?.categoryId;
    int? selectedUnitId = product?.baseUnitId;
    int? selectedSupplierId;

    final additionalUnits = <_AdditionalUnitForm>[];
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isSaving = false;

        return StatefulBuilder(
          builder: (context, dialogSetState) {
            Future<void> saveProduct() async {
              if (isSaving) return;

              if (!formKey.currentState!.validate()) return;

              if (selectedUnitId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please select a base unit.'),
                  ),
                );
                return;
              }

              if (product == null &&
                  additionalUnits.any((unit) => unit.unitId == null)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Select a unit for every additional unit.',
                    ),
                  ),
                );
                return;
              }

              final additionalUnitData = <Map<String, dynamic>>[];

              for (final unit in additionalUnits) {
                final factor =
                    double.tryParse(unit.factorController.text);
                final price =
                    double.tryParse(unit.priceController.text);

                if (factor == null ||
                    factor <= 0 ||
                    price == null ||
                    price < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter valid conversion factors and unit prices.',
                      ),
                    ),
                  );
                  return;
                }

                additionalUnitData.add({
                  'unit_id': unit.unitId,
                  'conversion_factor': factor,
                  'selling_price': price,
                });
              }

              dialogSetState(() => isSaving = true);

              Map<String, dynamic> response;

              if (product == null) {
                response = await ApiService.registerProduct(
                  productName: nameController.text.trim(),
                  barcode: barcodeController.text.trim(),
                  sku: skuController.text.trim(),
                  categoryId: selectedCategoryId,
                  baseUnitId: selectedUnitId!,
                  costPrice: double.parse(costController.text),
                  sellingPrice: double.parse(sellingController.text),
                  openingStock: double.parse(stockController.text),
                  supplierId: selectedSupplierId,
                  reorderLevel: double.parse(reorderController.text),
                  additionalUnits: additionalUnitData,
                );
              } else {
                response = await ApiService.updateProduct(
                  productId: product.id,
                  productName: nameController.text.trim(),
                  barcode: barcodeController.text.trim(),
                  sku: skuController.text.trim(),
                  categoryId: selectedCategoryId,
                  baseUnitId: product.baseUnitId,
                  costPrice: double.parse(costController.text),
                  reorderLevel: double.parse(reorderController.text),
                );
              }

              if (!context.mounted || !dialogContext.mounted) return;

              if (response['success'] == true) {
                Navigator.pop(dialogContext, true);
              } else {
                dialogSetState(() => isSaving = false);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      response['message'] ?? 'Could not save product.',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            }

            return AlertDialog(
              title: Text(
                product == null ? 'Add Product' : 'Edit Product',
              ),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _textField(
                          controller: nameController,
                          label: 'Product Name',
                          required: true,
                        ),
                        _textField(
                          controller: barcodeController,
                          label: 'Barcode (optional)',
                        ),
                        _textField(
                          controller: skuController,
                          label: 'SKU (optional)',
                        ),
                        const SizedBox(height: 12),

                        DropdownButtonFormField<int?>(
                          initialValue: selectedCategoryId,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('No category'),
                            ),
                            ..._categories.map((category) {
                              return DropdownMenuItem<int?>(
                                value: _toInt(category['id']),
                                child: Text(
                                  category['category_name'].toString(),
                                ),
                              );
                            }),
                          ],
                          onChanged: (value) {
                            dialogSetState(
                              () => selectedCategoryId = value,
                            );
                          },
                        ),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () async {
                              final added = await _showAddCategoryDialog();

                              if (!context.mounted) return;

                              if (added == true) {
                                await _loadCategoriesOnly();

                                if (!context.mounted) return;

                                if (_categories.isNotEmpty) {
                                  dialogSetState(() {
                                    selectedCategoryId =
                                        _toInt(_categories.last['id']);
                                  });
                                }
                              }
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Add category'),
                          ),
                        ),

                        const SizedBox(height: 8),

                        DropdownButtonFormField<int>(
                          initialValue: product == null
                              ? selectedUnitId
                              : product.baseUnitId,
                          decoration: const InputDecoration(
                            labelText: 'Base Unit',
                            border: OutlineInputBorder(),
                          ),
                          items: _units.map((unit) {
                            return DropdownMenuItem<int>(
                              value: _toInt(unit['id']),
                              child: Text(
                                '${unit['unit_name']} (${unit['abbreviation']})',
                              ),
                            );
                          }).toList(),
                          onChanged: product == null
                              ? (value) {
                                  dialogSetState(
                                    () => selectedUnitId = value,
                                  );
                                }
                              : null,
                        ),

                        if (product != null)
                          const Padding(
                            padding: EdgeInsets.only(top: 5),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Base unit cannot be changed after registration.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),

                        const SizedBox(height: 12),

                        _textField(
                          controller: costController,
                          label: 'Cost Price (KSh per base unit)',
                          required: true,
                          numeric: true,
                        ),

                        _textField(
                          controller: sellingController,
                          label: 'Selling Price (KSh per base unit)',
                          required: product == null,
                          numeric: true,
                          enabled: product == null,
                        ),

                        if (product == null) ...[
                          _textField(
                            controller: stockController,
                            label: 'Opening Stock (base units)',
                            numeric: true,
                          ),

                          DropdownButtonFormField<int?>(
                            initialValue: selectedSupplierId,
                            decoration: const InputDecoration(
                              labelText: 'Opening Stock Supplier (optional)',
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('No supplier'),
                              ),
                              ..._suppliers.map((supplier) {
                                return DropdownMenuItem<int?>(
                                  value: _toInt(supplier['id']),
                                  child: Text(
                                    supplier['supplier_name']?.toString() ??
                                        'Unnamed supplier',
                                  ),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              dialogSetState(() {
                                selectedSupplierId = value;
                              });
                            },
                          ),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () async {
                                final registered = await Navigator.push<bool>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const SupplierRegistrationScreen(),
                                  ),
                                );

                                if (!context.mounted || registered != true) {
                                  return;
                                }

                                final result = await ApiService.getSuppliers();

                                if (!context.mounted ||
                                    result['success'] != true) {
                                  return;
                                }

                                dialogSetState(() {
                                  _suppliers =
                                      ((result['suppliers'] as List?) ?? [])
                                          .map((item) =>
                                              Map<String, dynamic>.from(item))
                                          .toList();
                                });

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Supplier registered. Select it from the supplier list.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Register new supplier'),
                            ),
                          ),

                          const SizedBox(height: 8),
                        ],

                        _textField(
                          controller: reorderController,
                          label: 'Reorder Level (base units)',
                          numeric: true,
                        ),

                        if (product == null) ...[
                          const SizedBox(height: 18),
                          const Divider(),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Additional Units',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  dialogSetState(() {
                                    additionalUnits.add(
                                      _AdditionalUnitForm(),
                                    );
                                  });
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Add unit'),
                              ),
                            ],
                          ),
                          const Text(
                            'Example: 1 carton = 12 pieces. Set its selling price separately.',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                          ...additionalUnits.asMap().entries.map((entry) {
                            final index = entry.key;
                            final unit = entry.value;

                            final availableUnits = _units.where((item) {
                              final id = _toInt(item['id']);

                              return id != selectedUnitId &&
                                  !additionalUnits.any(
                                    (other) =>
                                        other != unit &&
                                        other.unitId == id,
                                  );
                            }).toList();

                            return Card(
                              margin: const EdgeInsets.only(top: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Additional Unit ${index + 1}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () {
                                            dialogSetState(() {
                                              unit.dispose();
                                              additionalUnits.removeAt(index);
                                            });
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                    DropdownButtonFormField<int>(
                                      initialValue: unit.unitId,
                                      decoration: const InputDecoration(
                                        labelText: 'Unit',
                                        border: OutlineInputBorder(),
                                      ),
                                      items: availableUnits.map((item) {
                                        return DropdownMenuItem<int>(
                                          value: _toInt(item['id']),
                                          child: Text(
                                            '${item['unit_name']} (${item['abbreviation']})',
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (value) {
                                        dialogSetState(
                                          () => unit.unitId = value,
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 8),
                                    _textField(
                                      controller: unit.factorController,
                                      label: 'Conversion factor',
                                      required: true,
                                      numeric: true,
                                    ),
                                    _textField(
                                      controller: unit.priceController,
                                      label: 'Selling Price (KSh)',
                                      required: true,
                                      numeric: true,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving ? null : saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Product'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    barcodeController.dispose();
    skuController.dispose();
    costController.dispose();
    sellingController.dispose();
    stockController.dispose();
    reorderController.dispose();

    for (final unit in additionalUnits) {
      unit.dispose();
    }

    if (result == true && mounted) {
      await _loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null
                ? 'Product registered successfully.'
                : 'Product updated successfully.',
          ),
        ),
      );
    }
  }

  Future<void> _loadCategoriesOnly() async {
    final result = await ApiService.getCategories();

    if (!mounted || result['success'] != true) return;

    setState(() {
      _categories = ((result['categories'] as List?) ?? [])
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    });
  }

  Future<bool?> _showAddCategoryDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add Product Category'),
              content: SizedBox(
                width: 350,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Category Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Enter a category name.'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                          });

                          final response =
                              await ApiService.registerCategory(
                            categoryName: nameController.text.trim(),
                            description:
                                descriptionController.text.trim(),
                          );

                          if (!context.mounted ||
                              !dialogContext.mounted) {
                            return;
                          }

                          if (response['success'] == true) {
                            Navigator.pop(dialogContext, true);
                          } else {
                            setDialogState(() {
                              saving = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  response['message'] ??
                                      'Could not add category.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Category'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    descriptionController.dispose();

    return result;
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    bool required = false,
    bool numeric = false,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'This field is required.';
          }

          if (numeric && value != null && value.trim().isNotEmpty) {
            final number = double.tryParse(value);

            if (number == null || number < 0) {
              return 'Enter a valid non-negative number.';
            }
          }

          return null;
        },
      ),
    );
  }

  Future<void> _updateProductStatus(Product product) async {
    final newStatus = !product.isActive;

    final response = await ApiService.updateProductStatus(
      productId: product.id,
      isActive: newStatus,
    );

    if (!mounted) return;

    if (response['success'] == true) {
      await _loadData();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus
                ? '${product.name} activated.'
                : '${product.name} deactivated.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ?? 'Could not update product status.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;

    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              ElevatedButton.icon(
                onPressed: _isLoading || _units.isEmpty
                    ? null
                    : () => _showProductForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(17),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadData,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _errorMessage != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                                size: 40,
                              ),
                              const SizedBox(height: 10),
                              Text(_errorMessage!),
                              const SizedBox(height: 10),
                              ElevatedButton.icon(
                                onPressed: _loadData,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Try Again'),
                              ),
                            ],
                          ),
                        )
                      : products.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    size: 50,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'No products found.',
                                    style: TextStyle(fontSize: 16),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _products.isEmpty
                                        ? 'Register your first product to get started.'
                                        : 'Try another search.',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : SingleChildScrollView(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor:
                                      WidgetStateProperty.all(
                                    const Color(0xFFEAF1F8),
                                  ),
                                  columns: const [
                                    DataColumn(label: Text('Product')),
                                    DataColumn(label: Text('Category')),
                                    DataColumn(label: Text('Base Unit')),
                                    DataColumn(label: Text('Price (KSh)')),
                                    DataColumn(label: Text('Stock')),
                                    DataColumn(label: Text('Status')),
                                    DataColumn(label: Text('Actions')),
                                  ],
                                  rows: products.map((product) {
                                    return DataRow(
                                      cells: [
                                        DataCell(Text(product.name)),
                                        DataCell(Text(product.category)),
                                        DataCell(Text(product.baseUnit)),
                                        DataCell(
                                          Text(
                                            product.price.toStringAsFixed(2),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            product.stock.toStringAsFixed(2),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            product.isActive
                                                ? 'Active'
                                                : 'Inactive',
                                            style: TextStyle(
                                              color: product.isActive
                                                  ? Colors.green.shade700
                                                  : Colors.red,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Row(
                                            children: [
                                              IconButton(
                                                tooltip: 'Edit',
                                                onPressed: () =>
                                                    _showProductForm(
                                                  product: product,
                                                ),
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  color: primaryBlue,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: product.isActive
                                                    ? 'Deactivate'
                                                    : 'Activate',
                                                onPressed: () =>
                                                    _updateProductStatus(
                                                  product,
                                                ),
                                                icon: Icon(
                                                  product.isActive
                                                      ? Icons
                                                          .toggle_on_outlined
                                                      : Icons
                                                          .toggle_off_outlined,
                                                  color: product.isActive
                                                      ? Colors.orange
                                                      : Colors.grey,
                                                  size: 28,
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
            ),
          ),
        ],
      ),
    );
  }
}