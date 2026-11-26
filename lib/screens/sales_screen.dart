
import 'package:flutter/material.dart';

class Sale {
  final int id;
  final String receiptNumber;
  final String cashier;
  final String paymentMethod;
  final double total;
  final DateTime date;
  final String status;

  Sale({
    required this.id,
    required this.receiptNumber,
    required this.cashier,
    required this.paymentMethod,
    required this.total,
    required this.date,
    required this.status,
  });
}

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  String _filter = 'All';

  final List<Sale> _sales = [
    Sale(
      id: 1,
      receiptNumber: 'INV-001',
      cashier: 'John',
      paymentMethod: 'Cash',
      total: 1250,
      date: DateTime.now(),
      status: 'Completed',
    ),
    Sale(
      id: 2,
      receiptNumber: 'INV-002',
      cashier: 'Mary',
      paymentMethod: 'M-Pesa',
      total: 2450,
      date: DateTime.now(),
      status: 'Completed',
    ),
    Sale(
      id: 3,
      receiptNumber: 'INV-003',
      cashier: 'John',
      paymentMethod: 'Bank Card',
      total: 850,
      date: DateTime.now(),
      status: 'Pending',
    ),
  ];

  List<Sale> get _filteredSales {
    if (_filter == 'All') return _sales;

    return _sales
        .where((sale) => sale.paymentMethod == _filter)
        .toList();
  }

  double get _totalSales => _sales
      .where((sale) => sale.status == 'Completed')
      .fold(0, (total, sale) => total + sale.total);

  @override
  Widget build(BuildContext context) {
    final sales = _filteredSales;

    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  'Completed Sales',
                  'KSh ${_totalSales.toStringAsFixed(2)}',
                  Icons.point_of_sale,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _summaryCard(
                  'Total Transactions',
                  '${_sales.length}',
                  Icons.receipt_long,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              const Text(
                'Sales History',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B4D),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  initialValue: _filter,
                  decoration: const InputDecoration(
                    labelText: 'Payment Method',
                    border: OutlineInputBorder(),
                  ),
                  items: ['All', 'Cash', 'M-Pesa', 'Bank Card']
                      .map(
                        (method) => DropdownMenuItem(
                          value: method,
                          child: Text(method),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _filter = value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: sales.isEmpty
                  ? const Center(child: Text('No sales found.'))
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Receipt')),
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Cashier')),
                            DataColumn(label: Text('Payment')),
                            DataColumn(label: Text('Amount')),
                            DataColumn(label: Text('Status')),
                          ],
                          rows: sales.map((sale) {
                            return DataRow(
                              cells: [
                                DataCell(Text(sale.receiptNumber)),
                                DataCell(Text(
                                  '${sale.date.day}/${sale.date.month}/${sale.date.year}',
                                )),
                                DataCell(Text(sale.cashier)),
                                DataCell(Text(sale.paymentMethod)),
                                DataCell(Text(
                                  'KSh ${sale.total.toStringAsFixed(2)}',
                                )),
                                DataCell(
                                  Text(
                                    sale.status,
                                    style: TextStyle(
                                      color: sale.status == 'Completed'
                                          ? Colors.blue
                                          : Colors.orange,
                                      fontWeight: FontWeight.bold,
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
