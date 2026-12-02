
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

import '../providers/app_provider.dart';
import '../services/api_service.dart';

import 'login_screen.dart';
import 'pos_screen.dart';
import 'items_screen.dart';
import 'inventory_screen.dart';
import 'purchases_screen.dart';
import 'suppliers_screen.dart';
import 'sales_screen.dart';
import 'accounting_screen.dart';
import 'reports_screen.dart';
import 'employees_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<String> menuItems = [
    'Dashboard',
    'Point of Sale',
    'Products',
    'Inventory',
    'Purchases',
    'Suppliers',
    'Sales',
    'Accounting',
    'Reports',
  ];

  final List<IconData> menuIcons = [
    Icons.dashboard_outlined,
    Icons.point_of_sale,
    Icons.shopping_bag_outlined,
    Icons.inventory_2_outlined,
    Icons.shopping_cart_checkout_outlined,
    Icons.local_shipping_outlined,
    Icons.receipt_long_outlined,
    Icons.account_balance_outlined,
    Icons.bar_chart_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final employee = context.watch<AppProvider>();

    final isAdmin = employee.employeeRole == 'Administrator';

    final visibleMenuItems = [
      ...menuItems,
      if (isAdmin) 'Employees',
    ];

    final visibleMenuIcons = [
      ...menuIcons,
      if (isAdmin) Icons.people_outline,
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F8),
      body: Row(
        children: [
          // SIDEBAR
          Container(
            width: 230,
            color: Colors.white,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'SUPERMARKET POS',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF172B4D),
                    ),
                  ),
                ),

                const Divider(),

                Expanded(
                  child: ListView.builder(
                    itemCount: visibleMenuItems.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        selected: selectedIndex == index,
                        selectedColor: const Color(0xFF2878D0),
                        selectedTileColor: const Color(0xFFEAF2FC),

                        leading: Icon(
                          visibleMenuIcons[index],
                          color: selectedIndex == index
                              ? const Color(0xFF2878D0)
                              : Colors.grey[700],
                        ),

                        title: Text(
                          visibleMenuItems[index],
                          style: TextStyle(
                            fontWeight: selectedIndex == index
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: selectedIndex == index
                                ? const Color(0xFF2878D0)
                                : const Color(0xFF333333),
                          ),
                        ),

                        onTap: () {
                          setState(() {
                            selectedIndex = index;
                          });
                        },
                      );
                    },
                  ),
                ),

                const Divider(),

                ListTile(
                  leading: const Icon(
                    Icons.logout,
                    color: Colors.red,
                  ),
                  title: const Text('Logout'),
                  onTap: () {
                    context.read<AppProvider>().logout();

                    ApiService.authToken = null;

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  },
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),

          // MAIN CONTENT
          Expanded(
            child: Column(
              children: [
                // TOP HEADER
                Container(
                  height: 75,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 25,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        visibleMenuItems[selectedIndex],
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF172B4D),
                        ),
                      ),

                      Row(
                        children: [
                          const Icon(Icons.person_outline),

                          const SizedBox(width: 8),

                          Text(
                            employee.employeeName ?? 'Employee',
                          ),

                          const SizedBox(width: 12),

                          Text(
                            employee.employeeRole ?? '',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // SELECTED PAGE
                Expanded(
                  child: _buildSelectedPage(isAdmin),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // PAGE NAVIGATION
  Widget _buildSelectedPage(bool isAdmin) {
    switch (selectedIndex) {
      case 0:
        return _buildDashboard();

      case 1:
        return const PosScreen();

      case 2:
        return const ItemsScreen();

      case 3:
        return const InventoryScreen();

      case 4:
        return const PurchasesScreen();

      case 5:
        return const SuppliersScreen();

      case 6:
        return const SalesScreen();

      case 7:
        return const AccountingScreen();

      case 8:
        return const ReportsScreen();

      case 9:
        if (isAdmin) {
          return const EmployeesScreen();
        }
        return _buildDashboard();

      default:
        return _buildDashboard();
    }
  }

  // DASHBOARD
  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Business Overview',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172B4D),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Monitor your supermarket performance.',
            style: TextStyle(color: Colors.grey),
          ),

          const SizedBox(height: 25),

          Wrap(
            spacing: 15,
            runSpacing: 15,
            children: const [
              SummaryCard(
                title: "Today's Sales",
                value: 'KSh 85,000',
                icon: Icons.point_of_sale,
              ),

              SummaryCard(
                title: 'Purchases',
                value: 'KSh 42,000',
                icon: Icons.shopping_bag_outlined,
              ),

              SummaryCard(
                title: 'Expenses',
                value: 'KSh 12,000',
                icon: Icons.money_off,
              ),

              SummaryCard(
                title: 'Net Profit',
                value: 'KSh 31,000',
                icon: Icons.account_balance,
              ),
            ],
          ),

          const SizedBox(height: 30),

          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 850
                  ? (constraints.maxWidth - 15) / 2
                  : constraints.maxWidth;

              return Wrap(
                spacing: 15,
                runSpacing: 15,
                children: [
                  SizedBox(
                    width: width,
                    child: _salesChart(),
                  ),

                  SizedBox(
                    width: width,
                    child: _paymentChart(),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 25),

          _topProducts(),
        ],
      ),
    );
  }

  // WEEKLY SALES CHART
  Widget _salesChart() {
    const days = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Weekly Sales',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172B4D),
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  maxY: 20000,
                  minY: 0,

                  barGroups: [
                    _bar(0, 8000),
                    _bar(1, 12000),
                    _bar(2, 10000),
                    _bar(3, 15000),
                    _bar(4, 13000),
                    _bar(5, 18000),
                    _bar(6, 16000),
                  ],

                  gridData: const FlGridData(show: true),

                  borderData: FlBorderData(show: false),

                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),

                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                      ),
                    ),

                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 45,
                      ),
                    ),

                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,

                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();

                          if (index < 0 ||
                              index >= days.length) {
                            return const SizedBox.shrink();
                          }

                          return SideTitleWidget(
                            meta: meta,
                            child: Text(days[index]),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _bar(int x, double value) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: value,
          width: 18,
          color: const Color(0xFF2878D0),
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  // PAYMENT METHODS CHART
  Widget _paymentChart() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Methods',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172B4D),
              ),
            ),

            const SizedBox(height: 15),

            SizedBox(
              height: 250,
              child: PieChart(
                PieChartData(
                  centerSpaceRadius: 45,
                  sectionsSpace: 3,

                  sections: [
                    PieChartSectionData(
                      value: 45,
                      title: '45%',
                      color: const Color(0xFF2878D0),
                      radius: 65,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    PieChartSectionData(
                      value: 35,
                      title: '35%',
                      color: const Color(0xFF172B4D),
                      radius: 65,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    PieChartSectionData(
                      value: 20,
                      title: '20%',
                      color: Colors.orange,
                      radius: 65,
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            _legendItem(
              'Cash',
              const Color(0xFF2878D0),
            ),

            _legendItem(
              'M-Pesa',
              const Color(0xFF172B4D),
            ),

            _legendItem(
              'Bank Card',
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 10),

          Text(label),
        ],
      ),
    );
  }

  // TOP SELLING PRODUCTS
  Widget _topProducts() {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Top Selling Products',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF172B4D),
              ),
            ),

            const SizedBox(height: 15),

            _topProduct('Sugar 1kg', '120 units sold'),

            _topProduct('Milk 500ml', '95 units sold'),

            _topProduct('Bread', '85 units sold'),

            _topProduct('Rice 1kg', '70 units sold'),
          ],
        ),
      ),
    );
  }

  Widget _topProduct(String name, String quantity) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            color: Color(0xFF2878D0),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(name),
          ),

          Text(
            quantity,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF172B4D),
            ),
          ),
        ],
      ),
    );
  }
}

// SUMMARY CARD
class SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const SummaryCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 230,
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 28,
            color: const Color(0xFF2878D0),
          ),

          const SizedBox(height: 15),

          Text(
            title,
            style: const TextStyle(
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Color(0xFF172B4D),
            ),
          ),
        ],
      ),
    );
  }
}
