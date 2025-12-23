import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart'; // for AppState, ApiService, AppTheme, models: Client, User, Staff, Product

// ==================== Create Challan Screen ====================
class CreateChallanScreen extends StatefulWidget {
  const CreateChallanScreen({super.key});

  @override
  State<CreateChallanScreen> createState() => _CreateChallanScreenState();
}

class _CreateChallanScreenState extends State<CreateChallanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();

  // Selected values
  Client? _selectedClient;
  User? _selectedManager;
  List<Staff> _selectedStaff = [];
  String _jobType = 'installation';
  List<Map<String, dynamic>> _selectedProducts = [];

  // Data lists
  List<Client> _clients = [];
  List<User> _managers = [];
  List<Staff> _staffList = [];
  List<Product> _products = [];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final token = appState.currentUser!.token;

      final clients = await ApiService.getClients(token);
      final staff = await ApiService.getStaff(token);
      final products = await ApiService.getProducts(token);

      if (mounted) {
        setState(() {
          _clients = clients;
          _staffList = staff;
          _products = products;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> _createChallan() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedClient == null || _selectedStaff.isEmpty || _selectedProducts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    try {
      final appState = Provider.of<AppState>(context, listen: false);

      final challanData = {
        'client_id': _selectedClient!.id,
        'manager_id': appState.currentUser!.id,
        'staff_ids': _selectedStaff.map((s) => s.id).toList(),
        'job_type': _jobType,
        'issue_date': DateTime.now().toIso8601String().split('T')[0],
        'issue_time': TimeOfDay.now().format(context),
        'items': _selectedProducts.map((p) => {
              'product_id': p['product'].id,
              'quantity_issued': p['quantity'],
              'remarks': p['remarks'] ?? '',
            }).toList(),
        'remarks': _remarksController.text,
      };

      await ApiService.createChallan(appState.currentUser!.token, challanData);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Challan created successfully!'),
            backgroundColor: AppTheme.successColor,
          ),
        );

        setState(() {
          _selectedClient = null;
          _selectedStaff = [];
          _selectedProducts = [];
          _remarksController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Create New Challan',
                style: GoogleFonts.inter(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // ================= Client Information =================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Client Information',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<Client>(
                        value: _selectedClient,
                        decoration: const InputDecoration(
                          labelText: 'Select Client',
                          prefixIcon: Icon(Icons.person),
                        ),
                        items: _clients.map((client) {
                          return DropdownMenuItem(
                            value: client,
                            child: Text(client.name),
                          );
                        }).toList(),
                        onChanged: (value) => setState(() => _selectedClient = value),
                        validator: (value) => value == null ? 'Required' : null,
                      ),
                      if (_selectedClient != null) ...[
                        const SizedBox(height: 8),
                        Text('Phone: ${_selectedClient!.phone}'),
                        Text('Address: ${_selectedClient!.address}'),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ================= Job Type =================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Job Type',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: ['installation', 'service', 'repair'].map((type) {
                          return ChoiceChip(
                            label: Text(type.toUpperCase()),
                            selected: _jobType == type,
                            onSelected: (selected) {
                              if (selected) setState(() => _jobType = type);
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ================= Staff Selection =================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Assign Staff',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _staffList.map((staff) {
                          final isSelected = _selectedStaff.contains(staff);
                          return FilterChip(
                            label: Text(staff.name),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedStaff.add(staff);
                                } else {
                                  _selectedStaff.remove(staff);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ================= Products Selection =================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Products',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showAddProductDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Product'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedProducts.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Text('No products added yet'),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _selectedProducts.length,
                          itemBuilder: (context, index) {
                            final item = _selectedProducts[index];
                            final product = item['product'] as Product;
                            return ListTile(
                              title: Text(product.name),
                              subtitle: Text(
                                'Quantity: ${item['quantity']} ${product.unit}',
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  setState(() => _selectedProducts.removeAt(index));
                                },
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ================= Remarks =================
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextFormField(
                    controller: _remarksController,
                    decoration: const InputDecoration(
                      labelText: 'Remarks (Optional)',
                      hintText: 'Enter any additional notes',
                    ),
                    maxLines: 3,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ================= Submit Button =================
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _createChallan,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'CREATE CHALLAN',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddProductDialog() {
    Product? selectedProduct;
    final quantityController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Product'),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<Product>(
                    value: selectedProduct,
                    decoration: const InputDecoration(labelText: 'Select Product'),
                    items: _products.map((product) {
                      return DropdownMenuItem(
                        value: product,
                        child: Text('${product.name} (${product.quantity} ${product.unit})'),
                      );
                    }).toList(),
                    onChanged: (value) => setState(() => selectedProduct = value),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: quantityController,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      suffix: Text(selectedProduct?.unit ?? ''),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedProduct != null && quantityController.text.isNotEmpty) {
                  final quantity = double.tryParse(quantityController.text);
                  if (quantity != null && quantity > 0) {
                    if (quantity <= selectedProduct!.quantity) {
                      setState(() {
                        _selectedProducts.add({
                          'product': selectedProduct,
                          'quantity': quantity,
                        });
                      });
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Insufficient stock. Available: ${selectedProduct!.quantity}'),
                        ),
                      );
                    }
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _remarksController.dispose();
    super.dispose();
  }
}
