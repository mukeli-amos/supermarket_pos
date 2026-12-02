


import 'package:flutter/material.dart';
import '../services/api_service.dart';

const Color navy = Color(0xFF172B4D);
const Color blue = Color(0xFF2878D0);
const Color background = Color(0xFFF3F5F8);

double _toDouble(dynamic value) {
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _toInt(dynamic value) {
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _formatMoney(dynamic value) {
  return 'KSh ${_toDouble(value).toStringAsFixed(2)}';
}

String _formatMethod(dynamic value) {
  switch (value?.toString().toLowerCase()) {
    case 'mpesa':
      return 'M-Pesa';
    case 'bank_card':
      return 'Bank Card';
    case 'cash':
      return 'Cash';
    default:
      return value?.toString() ?? 'Unknown';
  }
}

String _formatDate(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');

  if (date == null) return 'Unknown';

  final local = date.toLocal();

  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/'
      '${local.year} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

Color _statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'successful':
    case 'completed':
      return Colors.green;
    case 'pending':
      return Colors.orange;
    case 'failed':
    case 'voided':
    case 'refunded':
      return Colors.red;
    default:
      return Colors.grey;
  }
}

class Sale {
  final int id;
  final String receiptNumber;
  final String cashier;
  final String paymentMethod;
  final double total;
  final DateTime? date;
  final String status;
  final String paymentStatus;

  Sale.fromJson(Map<String, dynamic> json)
      : id = _toInt(json['id']),
        receiptNumber = (json['receipt_number'] ??
                json['receipt_no'] ??
                'SALE-${json['id'] ?? ''}')
            .toString(),
        cashier = (json['cashier_name'] ??
                json['fullname'] ??
                json['cashier'] ??
                json['cashier_id'] ??
                'Unknown')
            .toString(),
        paymentMethod = (json['payment_method'] ?? 'Unknown').toString(),
        total = _toDouble(json['total_amount']),
        date = DateTime.tryParse(
          (json['created_at'] ?? json['sale_date'] ?? '').toString(),
        ),
        status = (json['sale_status'] ?? json['status'] ?? 'completed')
            .toString(),
        paymentStatus =
            (json['payment_status'] ?? 'Unknown').toString();
}

class PaymentTransaction {
  final int id;
  final int saleId;
  final String receiptNumber;
  final String paymentMethod;
  final double amount;
  final String? referenceNumber;
  final String paymentStatus;
  final DateTime? date;
  final String saleStatus;

  PaymentTransaction.fromJson(Map<String, dynamic> json)
      : id = _toInt(json['transaction_id'] ?? json['id']),
        saleId = _toInt(json['sale_id']),
        receiptNumber = (json['receipt_number'] ??
                'SALE-${json['sale_id'] ?? ''}')
            .toString(),
        paymentMethod = (json['payment_method'] ?? 'Unknown').toString(),
        amount = _toDouble(json['amount']),
        referenceNumber = json['reference_number']?.toString(),
        paymentStatus = (json['payment_status'] ?? 'Unknown').toString(),
        date = DateTime.tryParse(
          (json['transaction_date'] ?? json['created_at'] ?? '').toString(),
        ),
        saleStatus = (json['sale_status'] ?? 'Unknown').toString();
}

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<Sale> _sales = [];
  List<PaymentTransaction> _transactions = [];

  bool _showTransactions = false;
  bool _isLoading = true;
  String? _errorMessage;

  String _salesMethodFilter = 'All';
  String _transactionMethodFilter = 'All';
  String _transactionStatusFilter = 'All';

  int _salesPage = 1;
  int _salesTotalPages = 1;
  int _salesTotalRecords = 0;

  int _transactionPage = 1;
  int _transactionTotalPages = 1;
  int _transactionTotalRecords = 0;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSales({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getSales(
      search: _searchController.text.trim(),
      paymentMethod: _salesMethodFilter,
      page: page,
      limit: 20,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final records = result['sales'];

      setState(() {
        _sales = records is List
            ? records
                .whereType<Map>()
                .map((item) => Sale.fromJson(
                      Map<String, dynamic>.from(item),
                    ))
                .toList()
            : [];

        _salesPage = _toInt(result['page'] ?? page);
        _salesTotalPages = _toInt(result['total_pages'] ?? 1);
        _salesTotalRecords = _toInt(result['total_records'] ?? 0);
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage =
            result['message']?.toString() ?? 'Could not retrieve sales.';
      });
    }
  }

  Future<void> _loadTransactions({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getPaymentTransactions(
      search: _searchController.text.trim(),
      paymentMethod: _transactionMethodFilter,
      paymentStatus: _transactionStatusFilter,
      page: page,
      limit: 20,
    );

    if (!mounted) return;

    if (result['success'] == true) {
      final records = result['transactions'];

      setState(() {
        _transactions = records is List
            ? records
                .whereType<Map>()
                .map((item) => PaymentTransaction.fromJson(
                      Map<String, dynamic>.from(item),
                    ))
                .toList()
            : [];

        _transactionPage = _toInt(result['page'] ?? page);
        _transactionTotalPages = _toInt(result['total_pages'] ?? 1);
        _transactionTotalRecords =
            _toInt(result['total_records'] ?? 0);
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = result['message']?.toString() ??
            'Could not retrieve payment transactions.';
      });
    }
  }

  void _switchView(bool transactions) {
    setState(() {
      _showTransactions = transactions;
      _searchController.clear();
    });

    if (transactions) {
      _loadTransactions();
    } else {
      _loadSales();
    }
  }

  double get _completedSales {
    return _sales
        .where((sale) => sale.status.toLowerCase() == 'completed')
        .fold(0.0, (total, sale) => total + sale.total);
  }

  double get _successfulTransactions {
    return _transactions
        .where((transaction) =>
            transaction.paymentStatus.toLowerCase() == 'successful')
        .fold(0.0, (total, transaction) => total + transaction.amount);
  }

  Future<void> _showSaleDetails(Sale sale) async {
    final result = await ApiService.getSale(saleId: sale.id);

    if (!mounted) return;

    if (result['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Could not load sale details.',
          ),
        ),
      );
      return;
    }

    final saleData = result['sale'] is Map
        ? Map<String, dynamic>.from(result['sale'])
        : <String, dynamic>{};

    final items = result['items'] is List
        ? result['items'] as List
        : [];

    final payments = result['payments'] is List
        ? result['payments'] as List
        : [];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Receipt ${sale.receiptNumber}',
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _detailRow(
                    'Date',
                    _formatDate(
                      saleData['created_at'] ?? sale.date?.toIso8601String(),
                    ),
                  ),
                  _detailRow('Cashier', sale.cashier),
                  _detailRow(
                    'Status',
                    saleData['sale_status'] ?? sale.status,
                  ),
                  const Divider(height: 25),
                  const Text(
                    'Items',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const Text('No item details available.')
                  else
                    ...items.map((item) {
                      final data = Map<String, dynamic>.from(item);
                      final name =
                          data['product_name'] ?? data['name'] ?? 'Product';
                      final quantity = data['quantity'] ?? 0;
                      final lineTotal = data['line_total'] ?? 0;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('$name  x$quantity'),
                            ),
                            Text(
                              _formatMoney(lineTotal),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const Divider(height: 25),
                  _detailRow(
                    'Subtotal',
                    _formatMoney(saleData['subtotal'] ?? sale.total),
                  ),
                  _detailRow(
                    'Discount',
                    _formatMoney(saleData['discount']),
                  ),
                  _detailRow(
                    'Tax',
                    _formatMoney(saleData['tax_amount']),
                  ),
                  _detailRow(
                    'Total',
                    _formatMoney(saleData['total_amount'] ?? sale.total),
                    bold: true,
                  ),
                  const Divider(height: 25),
                  const Text(
                    'Payments',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (payments.isEmpty)
                    _detailRow('Payment method', sale.paymentMethod)
                  else
                    ...payments.map((payment) {
                      final data = Map<String, dynamic>.from(payment);

                      return Column(
                        children: [
                          _detailRow(
                            'Method',
                            _formatMethod(data['payment_method']),
                          ),
                          _detailRow(
                            'Amount',
                            _formatMoney(data['amount']),
                          ),
                          _detailRow(
                            'Payment status',
                            data['payment_status'] ?? 'Unknown',
                          ),
                          if (data['reference_number'] != null)
                            _detailRow(
                              'Reference',
                              data['reference_number'].toString(),
                            ),
                        ],
                      );
                    }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(
    String label,
    dynamic value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          const SizedBox(width: 15),
          Flexible(
            child: Text(
              value?.toString() ?? '-',
              textAlign: TextAlign.right,
              style: TextStyle(
                color: navy,
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    if (_showTransactions) {
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _searchField('Search receipt or reference...'),
          _dropdown(
            label: 'Payment Method',
            value: _transactionMethodFilter,
            values: const [
              'All',
              'cash',
              'mpesa',
              'bank_card',
            ],
            labels: const [
              'All',
              'Cash',
              'M-Pesa',
              'Bank Card',
            ],
            onChanged: (value) {
              setState(() => _transactionMethodFilter = value);
              _loadTransactions();
            },
          ),
          _dropdown(
            label: 'Payment Status',
            value: _transactionStatusFilter,
            values: const [
              'All',
              'successful',
              'pending',
              'failed',
            ],
            labels: const [
              'All',
              'Successful',
              'Pending',
              'Failed',
            ],
            onChanged: (value) {
              setState(() => _transactionStatusFilter = value);
              _loadTransactions();
            },
          ),
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _searchField('Search receipt number...'),
        _dropdown(
          label: 'Payment Method',
          value: _salesMethodFilter,
          values: const [
            'All',
            'cash',
            'mpesa',
            'bank_card',
          ],
          labels: const [
            'All',
            'Cash',
            'M-Pesa',
            'Bank Card',
          ],
          onChanged: (value) {
            setState(() => _salesMethodFilter = value);
            _loadSales();
          },
        ),
      ],
    );
  }

  Widget _searchField(String hint) {
    return SizedBox(
      width: 260,
      child: TextField(
        controller: _searchController,
        onSubmitted: (_) {
          if (_showTransactions) {
            _loadTransactions();
          } else {
            _loadSales();
          }
        },
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Search',
            onPressed: () {
              if (_showTransactions) {
                _loadTransactions();
              } else {
                _loadSales();
              }
            },
            icon: const Icon(Icons.arrow_forward),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> values,
    required List<String> labels,
    required ValueChanged<String> onChanged,
  }) {
    return SizedBox(
      width: 170,
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        items: List.generate(
          values.length,
          (index) => DropdownMenuItem(
            value: values[index],
            child: Text(labels[index]),
          ),
        ),
        onChanged: (newValue) {
          if (newValue != null) onChanged(newValue);
        },
      ),
    );
  }

  Widget _buildPagination() {
    final currentPage =
        _showTransactions ? _transactionPage : _salesPage;
    final totalPages =
        _showTransactions ? _transactionTotalPages : _salesTotalPages;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          'Page $currentPage of $totalPages',
          style: const TextStyle(color: navy),
        ),
        const SizedBox(width: 12),
        IconButton(
          tooltip: 'Previous page',
          onPressed: _isLoading || currentPage <= 1
              ? null
              : () {
                  if (_showTransactions) {
                    _loadTransactions(page: currentPage - 1);
                  } else {
                    _loadSales(page: currentPage - 1);
                  }
                },
          icon: const Icon(Icons.chevron_left),
        ),
        IconButton(
          tooltip: 'Next page',
          onPressed: _isLoading || currentPage >= totalPages
              ? null
              : () {
                  if (_showTransactions) {
                    _loadTransactions(page: currentPage + 1);
                  } else {
                    _loadSales(page: currentPage + 1);
                  }
                },
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: blue),
      );
    }

    if (_errorMessage != null) {
      return Center(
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
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  if (_showTransactions) {
                    _loadTransactions();
                  } else {
                    _loadSales();
                  }
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return _showTransactions
        ? _buildTransactionsTable()
        : _buildSalesTable();
  }

  Widget _buildSalesTable() {
    if (_sales.isEmpty) {
      return _emptyState('No sales found.');
    }

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor:
              WidgetStateProperty.all(const Color(0xFFEAF0F8)),
          columns: const [
            DataColumn(label: Text('Receipt')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Cashier')),
            DataColumn(label: Text('Payment')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Details')),
          ],
          rows: _sales.map((sale) {
            final completed = sale.status.toLowerCase() == 'completed';

            return DataRow(
              cells: [
                DataCell(
                  Text(
                    sale.receiptNumber,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: navy,
                    ),
                  ),
                  onTap: () => _showSaleDetails(sale),
                ),
                DataCell(
                  Text(
                    sale.date == null
                        ? 'Unknown'
                        : _formatDate(sale.date!.toIso8601String()),
                  ),
                ),
                DataCell(Text(sale.cashier)),
                DataCell(Text(_formatMethod(sale.paymentMethod))),
                DataCell(Text(_formatMoney(sale.total))),
                DataCell(
                  Text(
                    sale.status,
                    style: TextStyle(
                      color: completed ? Colors.green : Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                DataCell(
                  IconButton(
                    tooltip: 'View sale details',
                    icon: const Icon(
                      Icons.visibility_outlined,
                      color: blue,
                    ),
                    onPressed: () => _showSaleDetails(sale),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTransactionsTable() {
    if (_transactions.isEmpty) {
      return _emptyState('No payment transactions found.');
    }

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor:
              WidgetStateProperty.all(const Color(0xFFEAF0F8)),
          columns: const [
            DataColumn(label: Text('Transaction ID')),
            DataColumn(label: Text('Receipt')),
            DataColumn(label: Text('Date')),
            DataColumn(label: Text('Payment Method')),
            DataColumn(label: Text('Amount')),
            DataColumn(label: Text('Reference')),
            DataColumn(label: Text('Payment Status')),
            DataColumn(label: Text('Sale Status')),
          ],
          rows: _transactions.map((transaction) {
            return DataRow(
              cells: [
                DataCell(Text('#${transaction.id}')),
                DataCell(
                  Text(
                    transaction.receiptNumber,
                    style: const TextStyle(
                      color: navy,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    final sale = _sales.where(
                      (item) => item.id == transaction.saleId,
                    );

                    if (sale.isNotEmpty) {
                      _showSaleDetails(sale.first);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Open Sales History to view this receipt.',
                          ),
                        ),
                      );
                    }
                  },
                ),
                DataCell(
                  Text(
                    transaction.date == null
                        ? 'Unknown'
                        : _formatDate(
                            transaction.date!.toIso8601String(),
                          ),
                  ),
                ),
                DataCell(
                  Text(_formatMethod(transaction.paymentMethod)),
                ),
                DataCell(
                  Text(
                    _formatMoney(transaction.amount),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                DataCell(
                  Text(
                    transaction.referenceNumber?.isNotEmpty == true
                        ? transaction.referenceNumber!
                        : '-',
                  ),
                ),
                DataCell(
                  Text(
                    transaction.paymentStatus,
                    style: TextStyle(
                      color: _statusColor(transaction.paymentStatus),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    transaction.saleStatus,
                    style: TextStyle(
                      color: _statusColor(transaction.saleStatus),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.receipt_long,
            color: Colors.grey,
            size: 45,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Card(
      color: Colors.white,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(icon, size: 32, color: blue),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 19,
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
  Widget build(BuildContext context) {
    final totalRecords = _showTransactions
        ? _transactionTotalRecords
        : _salesTotalRecords;

    return Container(
      color: background,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _summaryCard(
                  _showTransactions
                      ? 'Successful Payments (Current Page)'
                      : 'Completed Sales (Current Page)',
                  _formatMoney(
                    _showTransactions
                        ? _successfulTransactions
                        : _completedSales,
                  ),
                  Icons.point_of_sale,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: _summaryCard(
                  _showTransactions
                      ? 'Total Payment Transactions'
                      : 'Total Sales',
                  totalRecords.toString(),
                  Icons.receipt_long,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Sales Management',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _isLoading
                    ? null
                    : () {
                        if (_showTransactions) {
                          _loadTransactions();
                        } else {
                          _loadSales();
                        }
                      },
                icon: const Icon(Icons.refresh, color: blue),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Sales History'),
                selected: !_showTransactions,
                selectedColor: const Color(0xFFDCEBFA),
                onSelected: (_) => _switchView(false),
              ),
              const SizedBox(width: 10),
              ChoiceChip(
                label: const Text('Payment Transactions'),
                selected: _showTransactions,
                selectedColor: const Color(0xFFDCEBFA),
                onSelected: (_) => _switchView(true),
              ),
            ],
          ),
          const SizedBox(height: 15),
          _buildFilters(),
          const SizedBox(height: 18),
          Expanded(
            child: Card(
              color: Colors.white,
              elevation: 1,
              clipBehavior: Clip.antiAlias,
              child: _buildContent(),
            ),
          ),
          const SizedBox(height: 12),
          _buildPagination(),
        ],
      ),
    );
  }
}
