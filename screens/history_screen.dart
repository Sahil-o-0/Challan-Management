import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart'; // Access AppState, ApiService, AppTheme

// ==================== History Screen ====================
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> _challans = [];
  bool _isLoading = true;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadChallans();
  }

  Future<void> _loadChallans() async {
    setState(() => _isLoading = true);
    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final challans = await ApiService.getChallans(
        appState.currentUser!.token,
        status: _filterStatus == 'all' ? null : _filterStatus,
      );

      if (mounted) {
        setState(() {
          _challans = challans;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading challans: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Filter chips
          Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  _buildFilterChip('Pending', 'pending'),
                  _buildFilterChip('Completed', 'completed'),
                  _buildFilterChip('Returned', 'returned'),
                ],
              ),
            ),
          ),

          // Challan list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _challans.isEmpty
                    ? const Center(child: Text('No challans found'))
                    : RefreshIndicator(
                        onRefresh: _loadChallans,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _challans.length,
                          itemBuilder: (context, index) {
                            final challan = _challans[index];
                            return _buildChallanCard(challan);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String status) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _filterStatus == status,
        onSelected: (selected) {
          if (selected) {
            setState(() => _filterStatus = status);
            _loadChallans();
          }
        },
        selectedColor: AppTheme.accentColor.withOpacity(0.2),
        checkmarkColor: AppTheme.accentColor,
      ),
    );
  }

  Widget _buildChallanCard(Map<String, dynamic> challan) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          // TODO: Add Challan Detail Screen navigation
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    challan['challan_number'],
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(challan['status']).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      challan['status'].toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _getStatusColor(challan['status']),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Info Texts
              Text('Client: ${challan['client']?['name'] ?? 'N/A'}'),
              Text('Job Type: ${challan['job_type']}'),
              Text('Date: ${challan['issue_date']}'),
              Text(
                'Staff: ${(challan['staff'] as List?)?.map((s) => s['name']).join(', ') ?? 'N/A'}',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppTheme.successColor;
      case 'pending':
        return AppTheme.warningColor;
      case 'returned':
        return Colors.blue;
      case 'cancelled':
        return AppTheme.dangerColor;
      default:
        return AppTheme.textSecondary;
    }
  }
}
