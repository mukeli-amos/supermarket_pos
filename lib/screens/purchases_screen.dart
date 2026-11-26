
import 'package:flutter/material.dart';

class Purchase {
  final int id;
  final String supplier;
  final String product;
  final int quantity;
  final double unitCost;
  final DateTime date;

  Purchase({
    required this.id,
    required this.supplier,
    required this.product,
    required this.quantity,
    required this.unitCost,
    required this.date,
  });

  double get total => quantity * unitCost;
}

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  final List<Purchase> _purchases = [];

  final _supplierController = TextEditingController();
  final _productController = TextEditingController();
  final _quantityController = TextEditingController();
  final _costController = TextEditingController();

  double get _totalPurchases =>
      _purchases.fold(0, (total, purchase) => total + purchase.total);

  void _showPurchaseForm() {
    _supplierController.clear();
    _productController.clear();
    _quantityController.clear();
    _costController.clear();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record New Purchase'),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _supplierController,
                  decoration: const InputDecoration(
                    labelText: 'Supplier Name',
                  ),
                ),
                TextField(
                  controller: _productController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name',
                  ),
                ),
                TextField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                  ),
                ),
                TextField(
                  controller: _costController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Cost per Unit (KSh)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final supplier = _supplierController.text.trim();
              final product = _productController.text.trim();
              final quantity = int.tryParse(_quantityController.text);
              final cost = double.tryParse(_costController.text);

              if (supplier.isEmpty ||
                  product.isEmpty ||
                  quantity == null ||
                  quantity <= 0 ||
                  cost == null ||
                  cost <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Enter valid purchase details.'),
                  ),
                );
                return;
              }

              setState(() {
                _purchases.insert(
                  0,
                  Purchase(
                    id: DateTime.now().microsecondsSinceEpoch,
                    supplier: supplier,
                    product: product,
                    quantity: quantity,
                    unitCost: cost,
                    date: DateTime.now(),
                  ),
                );
              });

              Navigator.pop(dialogContext);
            },
            child: const Text('Save Purchase'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _supplierController.dispose();
    _productController.dispose();
    _quantityController.dispose();
    _costController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  'Total Purchases',
                  'KSh ${_totalPurchases.toStringAsFixed(2)}',
                  Icons.shopping_bag_outlined,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _summaryCard(
                  'Purchase Records',
                  '${_purchases.length}',
                  Icons.receipt_long_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _showPurchaseForm,
              icon: const Icon(Icons.add),
              label: const Text('Record Purchase'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2878D0),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: _purchases.isEmpty
                  ? const Center(
                      child: Text('No purchase records available.'),
                    )
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Supplier')),
                            DataColumn(label: Text('Product')),
                            DataColumn(label: Text('Quantity')),
                            DataColumn(label: Text('Unit Cost')),
                            DataColumn(label: Text('Total')),
                          ],
                          rows: _purchases.map((purchase) {
                            return DataRow(
                              cells: [
                                DataCell(Text(
                                  '${purchase.date.day}/${purchase.date.month}/${purchase.date.year}',
                                )),
                                DataCell(Text(purchase.supplier)),
                                DataCell(Text(purchase.product)),
                                DataCell(Text('${purchase.quantity}')),
                                DataCell(Text(
                                  'KSh ${purchase.unitCost.toStringAsFixed(2)}',
                                )),
                                DataCell(Text(
                                  'KSh ${purchase.total.toStringAsFixed(2)}',
                                )),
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

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, size: 32, color: const Color(0xFF2878D0)),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 20,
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
