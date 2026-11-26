

import 'package:flutter/material.dart';

class Product {
  final int id;
  String name;
  String category;
  double price;
  int stock;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
  });
}

class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  final _searchController = TextEditingController();

  final List<Product> _products = [
    Product(id: 1, name: 'Bread', category: 'Bakery', price: 65, stock: 50),
    Product(id: 2, name: 'Milk 500ml', category: 'Dairy', price: 70, stock: 35),
    Product(id: 3, name: 'Sugar 1kg', category: 'Groceries', price: 180, stock: 20),
    Product(id: 4, name: 'Rice 1kg', category: 'Groceries', price: 220, stock: 15),
    Product(id: 5, name: 'Cooking Oil 1L', category: 'Cooking', price: 320, stock: 25),
  ];

  List<Product> get _filteredProducts {
    final query = _searchController.text.toLowerCase();

    return _products.where((product) {
      return product.name.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query);
    }).toList();
  }

  void _showProductForm({Product? product}) {
    final nameController = TextEditingController(text: product?.name ?? '');
    final categoryController =
        TextEditingController(text: product?.category ?? '');
    final priceController =
        TextEditingController(text: product?.price.toString() ?? '');
    final stockController =
        TextEditingController(text: product?.stock.toString() ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Product Name',
                    ),
                  ),
                  TextField(
                    controller: categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                    ),
                  ),
                  TextField(
                    controller: priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Selling Price (KSh)',
                    ),
                  ),
                  TextField(
                    controller: stockController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stock Quantity',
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
                final name = nameController.text.trim();
                final category = categoryController.text.trim();
                final price = double.tryParse(priceController.text);
                final stock = int.tryParse(stockController.text);

                if (name.isEmpty ||
                    category.isEmpty ||
                    price == null ||
                    price <= 0 ||
                    stock == null ||
                    stock < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter valid product details.'),
                    ),
                  );
                  return;
                }

                setState(() {
                  if (product == null) {
                    _products.add(
                      Product(
                        id: DateTime.now().microsecondsSinceEpoch,
                        name: name,
                        category: category,
                        price: price,
                        stock: stock,
                      ),
                    );
                  } else {
                    product.name = name;
                    product.category = category;
                    product.price = price;
                    product.stock = stock;
                  }
                });

                Navigator.pop(dialogContext);
                nameController.dispose();
                categoryController.dispose();
                priceController.dispose();
                stockController.dispose();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _deleteProduct(Product product) {
    setState(() => _products.remove(product));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${product.name} deleted.')),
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
                onPressed: () => _showProductForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2878D0),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Card(
              color: Colors.white,
              child: products.isEmpty
                  ? const Center(child: Text('No products found.'))
                  : SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Product')),
                            DataColumn(label: Text('Category')),
                            DataColumn(label: Text('Price (KSh)')),
                            DataColumn(label: Text('Stock')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: products.map((product) {
                            return DataRow(
                              cells: [
                                DataCell(Text(product.name)),
                                DataCell(Text(product.category)),
                                DataCell(
                                  Text(product.price.toStringAsFixed(2)),
                                ),
                                DataCell(Text('${product.stock}')),
                                DataCell(
                                  Row(
                                    children: [
                                      IconButton(
                                        tooltip: 'Edit',
                                        onPressed: () =>
                                            _showProductForm(product: product),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          color: Color(0xFF2878D0),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        onPressed: () =>
                                            _deleteProduct(product),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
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
