
import 'package:flutter/material.dart';

class InventoryItem {
  final String name;
  final String category;
  int quantity;
  final int minimumStock;

  InventoryItem({
    required this.name,
    required this.category,
    required this.quantity,
    required this.minimumStock,
  });
}

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();

  final List<InventoryItem> _items = [
    InventoryItem(name: 'Bread', category: 'Bakery', quantity: 50, minimumStock: 10),
    InventoryItem(name: 'Milk 500ml', category: 'Dairy', quantity: 8, minimumStock: 15),
    InventoryItem(name: 'Sugar 1kg', category: 'Groceries', quantity: 20, minimumStock: 10),
    InventoryItem(name: 'Rice 1kg', category: 'Groceries', quantity: 5, minimumStock: 10),
    InventoryItem(name: 'Cooking Oil 1L', category: 'Cooking', quantity: 25, minimumStock: 10),
  ];

  List<InventoryItem> get _filteredItems {
    final query = _searchController.text.toLowerCase();

    return _items.where((item) {
      return item.name.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);
    }).toList();
  }

  void _updateStock(InventoryItem item) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Update ${item.name} Stock'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Quantity to add or remove',
            hintText: 'Enter a positive or negative number',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final amount = int.tryParse(controller.text.trim());

              if (amount == null || amount == 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Enter a valid quantity.')),
                );
                return;
              }

              if (item.quantity + amount < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Stock cannot be negative.')),
                );
                return;
              }

              setState(() => item.quantity += amount);
              Navigator.pop(dialogContext);
              controller.dispose();
            },
            child: const Text('Update Stock'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    final totalProducts = _items.length;
    final lowStock = _items.where(
      (item) => item.quantity <= item.minimumStock,
    ).length;
    final totalUnits = _items.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );

    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  'Total Products',
                  '$totalProducts',
                  Icons.inventory_2_outlined,
                  const Color(0xFF2878D0),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _summaryCard(
                  'Total Stock Units',
                  '$totalUnits',
                  Icons.warehouse_outlined,
                  const Color(0xFF172B4D),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _summaryCard(
                  'Low Stock Items',
                  '$lowStock',
                  Icons.warning_amber_outlined,
                  Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search inventory...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: items.isEmpty
                  ? const Center(child: Text('No inventory items found.'))
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Product')),
                            DataColumn(label: Text('Category')),
                            DataColumn(label: Text('Available Stock')),
                            DataColumn(label: Text('Minimum Stock')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Action')),
                          ],
                          rows: items.map((item) {
                            final isLow =
                                item.quantity <= item.minimumStock;

                            return DataRow(
                              cells: [
                                DataCell(Text(item.name)),
                                DataCell(Text(item.category)),
                                DataCell(Text('${item.quantity}')),
                                DataCell(Text('${item.minimumStock}')),
                                DataCell(
                                  Text(
                                    isLow ? 'Low Stock' : 'In Stock',
                                    style: TextStyle(
                                      color: isLow
                                          ? Colors.red
                                          : Colors.blue,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  IconButton(
                                    tooltip: 'Update Stock',
                                    onPressed: () => _updateStock(item),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: Color(0xFF2878D0),
                                    ),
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

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, size: 30, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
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
}
