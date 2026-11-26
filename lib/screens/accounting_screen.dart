
import 'package:flutter/material.dart';

class FinancialTransaction {
  final String description;
  final String type;
  final String method;
  final double amount;
  final DateTime date;

  FinancialTransaction({
    required this.description,
    required this.type,
    required this.method,
    required this.amount,
    required this.date,
  });
}

class AccountingScreen extends StatefulWidget {
  const AccountingScreen({super.key});

  @override
  State<AccountingScreen> createState() => _AccountingScreenState();
}

class _AccountingScreenState extends State<AccountingScreen> {
  final List<FinancialTransaction> _transactions = [
    FinancialTransaction(
      description: 'Product Sales',
      type: 'Income',
      method: 'Cash',
      amount: 12500,
      date: DateTime.now(),
    ),
    FinancialTransaction(
      description: 'Shop Rent',
      type: 'Expense',
      method: 'Bank',
      amount: 8000,
      date: DateTime.now(),
    ),
    FinancialTransaction(
      description: 'M-Pesa Sales',
      type: 'Income',
      method: 'M-Pesa',
      amount: 6500,
      date: DateTime.now(),
    ),
    FinancialTransaction(
      description: 'Electricity Bill',
      type: 'Expense',
      method: 'Bank',
      amount: 2500,
      date: DateTime.now(),
    ),
  ];

  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();

  String _type = 'Income';
  String _method = 'Cash';

  double get _income => _transactions
      .where((transaction) => transaction.type == 'Income')
      .fold(0, (sum, transaction) => sum + transaction.amount);

  double get _expenses => _transactions
      .where((transaction) => transaction.type == 'Expense')
      .fold(0, (sum, transaction) => sum + transaction.amount);

  double get _profit => _income - _expenses;

  void _showTransactionForm() {
    _descriptionController.clear();
    _amountController.clear();
    _type = 'Income';
    _method = 'Cash';

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: const Text('Add Transaction'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount (KSh)',
                    ),
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: ['Income', 'Expense']
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        updateDialog(() => _type = value);
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    initialValue: _method,
                    decoration: const InputDecoration(
                      labelText: 'Payment Method',
                    ),
                    items: ['Cash', 'M-Pesa', 'Bank']
                        .map((value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        updateDialog(() => _method = value);
                      }
                    },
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
                final description = _descriptionController.text.trim();
                final amount = double.tryParse(_amountController.text);

                if (description.isEmpty || amount == null || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter valid transaction details.'),
                    ),
                  );
                  return;
                }

                setState(() {
                  _transactions.insert(
                    0,
                    FinancialTransaction(
                      description: description,
                      type: _type,
                      method: _method,
                      amount: amount,
                      date: DateTime.now(),
                    ),
                  );
                });

                Navigator.pop(dialogContext);
              },
              child: const Text('Save Transaction'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 15,
            runSpacing: 15,
            children: [
              _summaryCard('Total Income', _income, Icons.trending_up),
              _summaryCard('Total Expenses', _expenses, Icons.money_off),
              _summaryCard('Net Profit', _profit, Icons.account_balance),
            ],
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Financial Transactions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF172B4D),
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _showTransactionForm,
                icon: const Icon(Icons.add),
                label: const Text('Add Transaction'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2878D0),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Description')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('Method')),
                      DataColumn(label: Text('Amount')),
                      DataColumn(label: Text('Date')),
                    ],
                    rows: _transactions.map((transaction) {
                      return DataRow(
                        cells: [
                          DataCell(Text(transaction.description)),
                          DataCell(Text(transaction.type)),
                          DataCell(Text(transaction.method)),
                          DataCell(Text(
                            'KSh ${transaction.amount.toStringAsFixed(2)}',
                          )),
                          DataCell(Text(
                            '${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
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

  Widget _summaryCard(String title, double amount, IconData icon) {
    return SizedBox(
      width: 230,
      child: Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 30, color: const Color(0xFF2878D0)),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 8),
              Text(
                'KSh ${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF172B4D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
