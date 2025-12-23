import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart'; // AppState, ApiService, AppTheme, Staff model

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  bool _isLoading = true;
  List<Staff> _staffList = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() => _isLoading = true);
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final staff = await ApiService.getStaff(appState.currentUser!.token);
      if (mounted) {
        setState(() {
          _staffList = staff;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading staff: $e')),
        );
      }
    }
  }

  Future<void> _showAddEditDialog({Staff? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final specCtrl = TextEditingController(text: existing?.specialization ?? '');
    bool isActive = existing?.isActive ?? true;
    final isEdit = existing != null;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isEdit ? 'Edit Staff' : 'Add Staff'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: specCtrl,
                decoration: const InputDecoration(labelText: 'Specialization (optional)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Active'),
                  const SizedBox(width: 8),
                  Switch(
                    value: isActive,
                    onChanged: (v) {
                      isActive = v;
                      // Must update local state inside dialog's StatefulBuilder:
                      (context as Element).markNeedsBuild();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final phone = phoneCtrl.text.trim();
              final spec = specCtrl.text.trim();
              if (name.isEmpty || phone.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name and phone are required')),
                );
                return;
              }

              final appState = Provider.of<AppState>(context, listen: false);
              final token = appState.currentUser!.token;

              final payload = {
                'name': name,
                'phone': phone,
                'specialization': spec,
                'is_active': isActive,
              };

              try {
                if (isEdit) {
                  await ApiService.updateStaff(token, existing!.id, payload);
                } else {
                  await ApiService.addStaff(token, payload);
                }
                if (mounted) {
                  Navigator.pop(context);
                  await _loadStaff();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEdit ? 'Staff updated' : 'Staff added'),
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
            child: Text(isEdit ? 'Save' : 'Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Staff staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Staff'),
        content: Text('Delete ${staff.name}? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.dangerColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final appState = Provider.of<AppState>(context, listen: false);
        await ApiService.deleteStaff(appState.currentUser!.token, staff.id);
        await _loadStaff();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Staff deleted'), backgroundColor: AppTheme.dangerColor),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting staff: $e')),
        );
      }
    }
  }

  Future<void> _toggleActive(Staff staff, bool newValue) async {
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final token = appState.currentUser!.token;
      final payload = {
        'name': staff.name,
        'phone': staff.phone,
        'specialization': staff.specialization ?? '',
        'is_active': newValue,
      };
      await ApiService.updateStaff(token, staff.id, payload);
      await _loadStaff();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating status: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final filtered = _staffList.where((s) {
      final q = _searchQuery.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.phone.toLowerCase().contains(q) ||
          (s.specialization ?? '').toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Management'),
        actions: [
          if (appState.currentUser?.role == 'admin')
            IconButton(
              icon: const Icon(Icons.person_add),
              onPressed: () => _showAddEditDialog(),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStaff,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search staff by name, phone or specialization',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('No staff found'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: filtered.length,
                            itemBuilder: (context, i) {
                              final s = filtered[i];
                              return Card(
                                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppTheme.accentColor,
                                    child: Text(s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S'),
                                  ),
                                  title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Phone: ${s.phone}'),
                                      if ((s.specialization ?? '').isNotEmpty)
                                        Text('Spec: ${s.specialization}'),
                                    ],
                                  ),
                                  trailing: appState.currentUser?.role == 'admin'
                                      ? PopupMenuButton<String>(
                                          onSelected: (val) {
                                            if (val == 'edit') {
                                              _showAddEditDialog(existing: s);
                                            } else if (val == 'delete') {
                                              _confirmDelete(s);
                                            } else if (val == 'toggle') {
                                              _toggleActive(s, !(s.isActive));
                                            }
                                          },
                                          itemBuilder: (ctx) => [
                                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                            PopupMenuItem(value: 'toggle', child: Text(s.isActive ? 'Deactivate' : 'Activate')),
                                            const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                          ],
                                        )
                                      : Switch(
                                          value: s.isActive,
                                          onChanged: null,
                                        ),
                                ),
                              );
                            },
                          ),
                  )
                ],
              ),
            ),
    );
  }
}
