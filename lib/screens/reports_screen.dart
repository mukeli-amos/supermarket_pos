
import 'package:flutter/material.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedReport = 'Sales';

  final List<Map<String, dynamic>> _salesData = [
    {'label': 'Cash Sales', 'amount': 12500.0},
    {'label': 'M-Pesa Sales', 'amount': 18500.0},
    {'label': 'Bank Card Sales', 'amount': 7500.0},
  ];

  final List<Map<String, dynamic>> _purchaseData = [
    {'label': 'Food Supplies', 'amount': 15000.0},
    {'label': 'Beverages', 'amount': 8000.0},
    {'label': 'Household Goods', 'amount': 5000.0},
  ];

  final List<Map<String, dynamic>> _inventoryData = [
    {'label': 'Total Products', 'value': '120'},
    {'label': 'Available Stock Units', 'value': '850'},
    {'label': 'Low Stock Products', 'value': '12'},
    {'label': 'Out of Stock Products', 'value': '4'},
  ];

  final List<Map<String, dynamic>> _profitData = [
    {'label': 'Total Revenue', 'amount': 38500.0},
    {'label': 'Cost of Goods Sold', 'amount': 22000.0},
    {'label': 'Operating Expenses', 'amount': 5000.0},
    {'label': 'Net Profit', 'amount': 11500.0},
  ];

  List<Map<String, dynamic>> get _currentData {
    switch (_selectedReport) {
      case 'Purchases':
        return _purchaseData;
      case 'Inventory':
        return _inventoryData;
      case 'Profit & Loss':
        return _profitData;
      default:
        return _salesData;
    }
  }

  bool get _isFinancialReport => _selectedReport != 'Inventory';

  double get _reportTotal {
    return _currentData.fold(
      0.0,
      (total, item) => total + (item['amount'] as double? ?? 0.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _reportButton('Sales', Icons.point_of_sale),
              _reportButton('Purchases', Icons.shopping_bag_outlined),
              _reportButton('Inventory', Icons.inventory_2_outlined),
              _reportButton('Profit & Loss', Icons.bar_chart),
            ],
          ),
          const SizedBox(height: 25),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_selectedReport Report',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ..._currentData.map((item) {
                    final amount = item['amount'] as double?;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              item['label'] as String,
                              style: const TextStyle(fontSize: 15),
                            ),
                          ),
                          Text(
                            amount != null
                                ? 'KSh ${amount.toStringAsFixed(2)}'
                                : item['value'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF172B4D),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  if (_isFinancialReport) ...[
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Report Total',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          'KSh ${_reportTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2878D0),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportButton(String title, IconData icon) {
    final selected = _selectedReport == title;

    return ElevatedButton.icon(
      onPressed: () => setState(() => _selectedReport = title),
      icon: Icon(icon),
      label: Text(title),
      style: ElevatedButton.styleFrom(
        backgroundColor: selected
            ? const Color(0xFF172B4D)
            : Colors.white,
        foregroundColor: selected
            ? Colors.white
            : const Color(0xFF172B4D),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
      ),
    );
  }
}
