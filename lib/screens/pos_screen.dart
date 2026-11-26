
import 'package:flutter/material.dart';

class PosProduct {
  final int id;
  final String name;
  final double price;

  const PosProduct({
    required this.id,
    required this.name,
    required this.price,
  });
}

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final _searchController = TextEditingController();

  final List<PosProduct> _products = const [
    PosProduct(id: 1, name: 'Bread', price: 65),
    PosProduct(id: 2, name: 'Milk 500ml', price: 70),
    PosProduct(id: 3, name: 'Sugar 1kg', price: 180),
    PosProduct(id: 4, name: 'Rice 1kg', price: 220),
    PosProduct(id: 5, name: 'Cooking Oil 1L', price: 320),
    PosProduct(id: 6, name: 'Soap', price: 90),
    PosProduct(id: 7, name: 'Tea Leaves', price: 150),
    PosProduct(id: 8, name: 'Biscuits', price: 50),
  ];

  final Map<int, int> _cart = {};

  List<PosProduct> get _filteredProducts {
    final query = _searchController.text.toLowerCase();

    return _products
        .where((product) => product.name.toLowerCase().contains(query))
        .toList();
  }

  double get _total {
    double total = 0;

    for (final entry in _cart.entries) {
      final product = _products.firstWhere((p) => p.id == entry.key);
      total += product.price * entry.value;
    }

    return total;
  }

  void _addToCart(PosProduct product) {
    setState(() {
      _cart[product.id] = (_cart[product.id] ?? 0) + 1;
    });
  }

  void _changeQuantity(int productId, int change) {
    setState(() {
      final quantity = (_cart[productId] ?? 0) + change;

      if (quantity <= 0) {
        _cart.remove(productId);
      } else {
        _cart[productId] = quantity;
      }
    });
  }

  void _checkout() {
    if (_cart.isEmpty) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sale processing will be connected later.'),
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
    final products = _filteredProducts;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                const SizedBox(height: 15),
                TextField(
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
                const SizedBox(height: 15),
                Expanded(
                  child: GridView.builder(
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 220,
                      mainAxisExtent: 145,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemBuilder: (context, index) {
                      final product = products[index];

                      return Card(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.inventory_2_outlined,
                                size: 30,
                                color: Color(0xFF2878D0),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'KSh ${product.price.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF172B4D),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => _addToCart(product),
                                    icon: const Icon(
                                      Icons.add_circle,
                                      color: Color(0xFF2878D0),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 330,
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Current Sale',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF172B4D),
                      ),
                    ),
                    const Divider(height: 25),
                    Expanded(
                      child: _cart.isEmpty
                          ? const Center(
                              child: Text(
                                'No products added yet.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView(
                              children: _cart.entries.map((entry) {
                                final product = _products.firstWhere(
                                  (p) => p.id == entry.key,
                                );

                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        product.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Row(
                                        children: [
                                          Text(
                                            'KSh ${product.price.toStringAsFixed(0)}',
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            onPressed: () =>
                                                _changeQuantity(product.id, -1),
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                            ),
                                          ),
                                          Text('${entry.value}'),
                                          IconButton(
                                            onPressed: () =>
                                                _changeQuantity(product.id, 1),
                                            icon: const Icon(
                                              Icons.add_circle_outline,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        'Subtotal: KSh ${(product.price * entry.value).toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const Divider(),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'TOTAL',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'KSh ${_total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2878D0),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: _checkout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2878D0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(16),
                      ),
                      child: const Text('CHECKOUT'),
                    ),
                    TextButton(
                      onPressed: () => setState(_cart.clear),
                      child: const Text(
                        'Clear Cart',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
