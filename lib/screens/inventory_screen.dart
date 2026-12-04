
import 'package:flutter/material.dart';
import '../services/api_service.dart';

const Color navy = Color(0xFF172B4D);
const Color blue = Color(0xFF2878D0);
const Color background = Color(0xFFF3F5F8);

double _toDouble(dynamic value) {
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String _formatNumber(dynamic value) {
  final number = _toDouble(value);
  return number == number.roundToDouble()
      ? number.toStringAsFixed(0)
      : number.toStringAsFixed(2);
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _items = [];
  List<dynamic> _movements = [];

  Map<String, dynamic> _summary = {};

  bool _isLoading = true;
  bool _isAdjusting = false;
  bool _showMovements = false;

  String _stockFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInventory() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    final result = await ApiService.getInventory(
      search: _searchController.text.trim(),
      stockStatus: _stockFilter,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _items = result['inventory'] ?? [];
        _summary = Map<String, dynamic>.from(
          result['summary'] ?? {},
        );
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ?? 'Failed to load inventory.',
          ),
        ),
      );
    }
  }

  Future<void> _loadMovements() async {
    final result = await ApiService.getStockMovements();

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _movements = result['movements'] ?? [];
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ?? 'Failed to load stock movements.',
          ),
        ),
      );
    }
  }

 

  Future<void> _adjustStock(Map<String, dynamic> item) async {
    final quantityController = TextEditingController();
    final reasonController = TextEditingController();

    String movementType = 'increase';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Adjust ${item['product_name']}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current stock: ${_formatNumber(item['stock_on_hand'])} '
                      '${item['abbreviation'] ?? ''}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    const SizedBox(height: 18),
                    DropdownButtonFormField<String>(
                      initialValue: movementType,
                      decoration: const InputDecoration(
                        labelText: 'Adjustment type',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'increase',
                          child: Text('Increase stock'),
                        ),
                        DropdownMenuItem(
                          value: 'decrease',
                          child: Text('Decrease stock'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            movementType = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: quantityController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'Enter quantity',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: reasonController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Reason',
                        hintText: 'e.g. Damaged goods, stock count',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final quantity =
                        double.tryParse(quantityController.text.trim());

                    if (quantity == null || quantity <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enter a valid quantity.'),
                        ),
                      );
                      return;
                    }

                    if (reasonController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please provide a reason.'),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Save Adjustment'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true || !mounted) {
      quantityController.dispose();
      reasonController.dispose();
      return;
    }

    final quantity = double.parse(quantityController.text.trim());

    setState(() => _isAdjusting = true);

    final result = await ApiService.adjustStock(
      productId: int.parse(item['id'].toString()),
      movementType: movementType,
      quantity: quantity,
      reason: reasonController.text.trim(),
    );

    quantityController.dispose();
    reasonController.dispose();

    if (!mounted) return;

    setState(() => _isAdjusting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['success'] == true
              ? 'Stock adjusted successfully.'
              : result['message'] ?? 'Stock adjustment failed.',
        ),
      ),
    );

    if (result['success'] == true) {
      await _loadInventory();
    }
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Card(
        elevation: 1,
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

 Widget _stockStatus(Map<String, dynamic> item) {
  final stock = _toDouble(item['stock_on_hand']);
  final active = item['is_active'] == true;

  String label;
  Color color;

  if (!active) {
    label = 'Inactive';
    color = Colors.grey;
  } else if (stock <= 0) {
    label = 'Out of stock';
    color = Colors.red;
  } else if (stock < 100) {
    label = 'Low stock';
    color = Colors.orange;
  } else {
    label = 'In stock';
    color = Colors.green;
  }

  return Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 10,
      vertical: 5,
    ),
    decoration: BoxDecoration(
      color:color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    ),
  );
}
  Widget _inventoryTable() {
    if (_items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(35),
        child: Center(
          child: Text('No inventory products found.'),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(
          const Color(0xFFEAF0F8),
        ),
        columns: const [
          DataColumn(label: Text('Product')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Available Stock')),
          DataColumn(label: Text('Minimum Stock')),
          DataColumn(label: Text('Status')),
          DataColumn(label: Text('Action')),
        ],
        rows: _items.map<DataRow>((rawItem) {
          final item = Map<String, dynamic>.from(rawItem);

          return DataRow(
            cells: [
              DataCell(
                SizedBox(
                  width: 150,
                  child: Text(
                    item['product_name']?.toString() ?? '',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              DataCell(
                Text(item['category_name']?.toString() ?? 'Uncategorised'),
              ),
              DataCell(
                Text(
                  '${_formatNumber(item['stock_on_hand'])} '
                  '${item['abbreviation'] ?? ''}',
                ),
              ),
              DataCell(
                Text(_formatNumber(item['reorder_level'])),
              ),
              DataCell(_stockStatus(item)),
              DataCell(
                IconButton(
                  tooltip: 'Adjust stock',
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: blue,
                  ),
                  onPressed: _isAdjusting
                      ? null
                      : () => _adjustStock(item),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _movementHistory() {
    if (_movements.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Center(
          child: Text('No stock adjustments recorded yet.'),
        ),
      );
    }

    return Column(
      children: _movements.map<Widget>((rawMovement) {
        final movement =
            Map<String, dynamic>.from(rawMovement);
final movementType = movement['movement_type']?.toString().toLowerCase();

final increase = [
  'increase',
  'purchase',
  'opening_stock',
].contains(movementType);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: increase
                ? Colors.green.withValues(alpha: 0.12)
                : Colors.red.withValues(alpha: 0.12),
            child: Icon(
              increase ? Icons.add : Icons.remove,
              color: increase ? Colors.green : Colors.red,
            ),
          ),
          title: Text(
            movement['product_name']?.toString() ?? 'Product',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${movement['reason'] ?? ''}\n'
            'By: ${movement['performed_by'] ?? 'Unknown'}',
          ),
          isThreeLine: true,
          trailing: Text(
            '${increase ? '+' : '-'}${_formatNumber(movement['quantity'])}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: increase ? Colors.green : Colors.red,
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalProducts =
    _summary['total_products']?.toString() ?? '0';

final totalStock =
    _formatNumber(_summary['total_stock_units']);

final lowStock =
    _summary['low_stock_products']?.toString() ?? '0';

final outOfStock =
    _summary['out_of_stock_products']?.toString() ?? '0';

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text('Inventory Management'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadInventory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadInventory,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      _summaryCard(
                        'Total Products',
                        totalProducts,
                        Icons.inventory_2_outlined,
                        blue,
                      ),
                      const SizedBox(width: 8),
                      _summaryCard(
                        'Stock Units',
                        totalStock,
                        Icons.warehouse_outlined,
                        Colors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _summaryCard(
                        'Low Stock',
                        lowStock,
                        Icons.warning_amber_outlined,
                        Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      _summaryCard(
                        'Out of Stock',
                        outOfStock,
                        Icons.remove_shopping_cart_outlined,
                        Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: Colors.white,
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Inventory Overview',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search products...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  _loadInventory();
                                },
                              ),
                              border: const OutlineInputBorder(),
                            ),
                            onSubmitted: (_) => _loadInventory(),
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            initialValue: _stockFilter,
                            decoration: const InputDecoration(
                              labelText: 'Filter stock',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'All',
                                child: Text('All Products'),
                              ),
                              DropdownMenuItem(
                                value: 'low',
                                child: Text('Low Stock'),
                              ),
                              DropdownMenuItem(
                                value: 'out',
                                child: Text('Out of Stock'),
                              ),
                              DropdownMenuItem(
                                value: 'in',
                                child: Text('In Stock'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _stockFilter = value);
                                _loadInventory();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    elevation: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Stock Records',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: navy,
                                  ),
                                ),
                              ),
                              Text(
                                '${_items.length} products',
                                style: const TextStyle(
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _inventoryTable(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.white,
                    elevation: 1,
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text(
                            'Stock Movement History',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          subtitle: const Text(
                            'View manual stock adjustments',
                          ),
                          trailing: IconButton(
                            icon: Icon(
                              _showMovements
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: blue,
                            ),
                            onPressed: () async {
                              if (!_showMovements) {
                                await _loadMovements();
                              }
                              if (mounted) {
                                setState(() {
                                  _showMovements = !_showMovements;
                                });
                              }
                            },
                          ),
                        ),
                        if (_showMovements) ...[
                          const Divider(height: 1),
                          _movementHistory(),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

