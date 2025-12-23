import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../main.dart'; // for AppTheme, ApiService, AppState

// ==================== Stock Management Screen ====================
class StockManagementScreen extends StatefulWidget {
  const StockManagementScreen({super.key});

  @override
  State<StockManagementScreen> createState() => _StockManagementScreenState();
}

class _StockManagementScreenState extends State<StockManagementScreen> {
  bool _isLoading = true;
  List<dynamic> _products = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final data = await ApiService.getProducts(appState.currentUser!.token);
      setState(() {
        _products = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading products: $e')),
      );
    }
  }

  Future<void> _addOrEditProduct({Map<String, dynamic>? existing}) async {
    final nameController = TextEditingController(text: existing?['name'] ?? '');
    final categoryController =
        TextEditingController(text: existing?['category'] ?? '');
    final unitController = TextEditingController(text: existing?['unit'] ?? '');
    final quantityController = TextEditingController(
        text: existing?['quantity']?.toString() ?? '');
    final minStockController = TextEditingController(
        text: existing?['min_stock_alert']?.toString() ?? '');
    final descriptionController =
        TextEditingController(text: existing?['description'] ?? '');

    final isEdit = existing != null;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? 'Edit Product' : 'Add Product'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: categoryController,
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              TextField(
                controller: unitController,
                decoration: const InputDecoration(labelText: 'Unit'),
              ),
              TextField(
                controller: quantityController,
                decoration: const InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: minStockController,
                decoration:
                    const InputDecoration(labelText: 'Minimum Stock Alert'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final appState = Provider.of<AppState>(context, listen: false);
              final token = appState.currentUser!.token;

              final productData = {
                'name': nameController.text,
                'category': categoryController.text,
                'unit': unitController.text,
                'quantity': int.tryParse(quantityController.text) ?? 0,
                'min_stock_alert': int.tryParse(minStockController.text) ?? 0,
                'description': descriptionController.text,
              };

              try {
                if (isEdit) {
                  await ApiService.updateProduct(
                      token, existing!['id'], productData);
                } else {
                  await ApiService.addProduct(token, productData);
                }
                if (mounted) {
                  Navigator.pop(context);
                  _loadProducts();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEdit
                          ? 'Product updated successfully'
                          : 'Product added successfully'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: Text(isEdit ? 'Save Changes' : 'Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(int id) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final token = appState.currentUser!.token;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this product?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ApiService.deleteProduct(token, id);
        _loadProducts();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product deleted successfully'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final filteredProducts = _products
        .where((p) =>
            p['name'].toLowerCase().contains(_searchQuery.toLowerCase()) ||
            p['category'].toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Management'),
        actions: [
          if (appState.currentUser?.role == 'admin')
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _addOrEditProduct(),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProducts,
              child: Column(
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search products...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) {
                        setState(() => _searchQuery = value);
                      },
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        final p = filteredProducts[index];
                        final isLow = p['quantity'] < p['min_stock_alert'];

                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 6),
                          color: isLow
                              ? Colors.red.shade50
                              : Colors.grey.shade50,
                          child: ListTile(
                            leading: Icon(
                              isLow
                                  ? Icons.warning_amber_rounded
                                  : Icons.inventory_2_outlined,
                              color: isLow
                                  ? AppTheme.dangerColor
                                  : AppTheme.accentColor,
                            ),
                            title: Text(p['name']),
                            subtitle: Text(
                                'Qty: ${p['quantity']} ${p['unit']} | Min: ${p['min_stock_alert']}'),
                            trailing: appState.currentUser?.role == 'admin'
                                ? PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _addOrEditProduct(existing: p);
                                      } else if (value == 'delete') {
                                        _deleteProduct(p['id']);
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      const PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit')),
                                      const PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete')),
                                    ],
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
