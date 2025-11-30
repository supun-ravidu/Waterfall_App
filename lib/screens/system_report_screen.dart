import 'package:flutter/material.dart';
import '../services/system_report_service.dart';

class SystemReportScreen extends StatefulWidget {
  const SystemReportScreen({super.key});

  @override
  State<SystemReportScreen> createState() => _SystemReportScreenState();
}

class _SystemReportScreenState extends State<SystemReportScreen>
    with TickerProviderStateMixin {
  final SystemReportService _reportService = SystemReportService();

  SystemReportData? _reportData;
  Map<String, int>? _collectionCounts;
  Map<String, dynamic>? _recentActivity;
  bool _isLoading = true;

  // Animation controllers
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadReportData();
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _fadeController.forward();
    _scaleController.forward();
  }

  Future<void> _loadReportData() async {
    try {
      final reportData = await _reportService.generateSystemReport();
      final collectionCounts = await _reportService.getCollectionCounts();
      final recentActivity = await _reportService.getRecentActivity();

      setState(() {
        _reportData = reportData;
        _collectionCounts = collectionCounts;
        _recentActivity = recentActivity;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading report: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('System Reports'),
        backgroundColor: Colors.blue.shade700,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
              });
              _loadReportData();
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 24),
                        _buildUserStats(),
                        const SizedBox(height: 24),
                        _buildTicketStats(),
                        const SizedBox(height: 24),
                        _buildSalesStats(),
                        const SizedBox(height: 24),
                        _buildSystemHealth(),
                        const SizedBox(height: 24),
                        _buildRecentActivity(),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.blue.shade800],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics, color: Colors.white, size: 32),
              const SizedBox(width: 12),
              Text(
                'System Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Comprehensive system statistics and analytics',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
            ),
          ),
          if (_reportData != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Generated: ${_formatDateTime(_reportData!.generatedAt)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUserStats() {
    if (_reportData == null) return const SizedBox.shrink();

    return _buildStatsSection('User Statistics', Icons.people, Colors.green, [
      _buildStatItem('Total Users', _reportData!.totalUsers.toString()),
      _buildStatItem('Administrators', _reportData!.totalAdmins.toString()),
      _buildStatItem('Staff Members', _reportData!.totalStaff.toString()),
      _buildStatItem('Customers', _reportData!.totalCustomers.toString()),
    ]);
  }

  Widget _buildTicketStats() {
    if (_reportData == null) return const SizedBox.shrink();

    return _buildStatsSection(
      'Ticket Statistics',
      Icons.confirmation_number,
      Colors.orange,
      [
        _buildStatItem('Total Tickets', _reportData!.totalTickets.toString()),
        _buildStatItem('Active Tickets', _reportData!.activeTickets.toString()),
        _buildStatItem('Used Tickets', _reportData!.usedTickets.toString()),
        _buildStatItem(
          'Available Tickets',
          (_reportData!.totalTickets - _reportData!.usedTickets).toString(),
        ),
      ],
    );
  }

  Widget _buildSalesStats() {
    if (_reportData == null) return const SizedBox.shrink();

    return _buildStatsSection(
      'Sales Statistics',
      Icons.attach_money,
      Colors.purple,
      [
        _buildStatItem(
          'Total Purchases',
          _reportData!.totalPurchases.toString(),
        ),
        _buildStatItem(
          'Total Revenue',
          'Rs ${_reportData!.totalRevenue.toStringAsFixed(2)}',
        ),
        _buildStatItem(
          'Average Order Value',
          _reportData!.totalPurchases > 0
              ? 'Rs ${(_reportData!.totalRevenue / _reportData!.totalPurchases).toStringAsFixed(2)}'
              : 'Rs 0.00',
        ),
        _buildStatItem(
          'Tickets per Purchase',
          _reportData!.totalPurchases > 0
              ? (_reportData!.totalTickets / _reportData!.totalPurchases)
                    .toStringAsFixed(1)
              : '0.0',
        ),
      ],
    );
  }

  Widget _buildSystemHealth() {
    if (_collectionCounts == null) return const SizedBox.shrink();

    return _buildStatsSection(
      'System Health',
      Icons.health_and_safety,
      Colors.teal,
      [
        _buildStatItem(
          'Users Collection',
          _collectionCounts!['users'].toString(),
        ),
        _buildStatItem(
          'Tickets Collection',
          _collectionCounts!['tickets'].toString(),
        ),
        _buildStatItem(
          'Purchases Collection',
          _collectionCounts!['purchases'].toString(),
        ),
        _buildStatItem(
          'Ticket Types',
          _collectionCounts!['ticket_types'].toString(),
        ),
        _buildStatItem(
          'Staff Performance Records',
          _collectionCounts!['staff_performance'].toString(),
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    if (_recentActivity == null) return const SizedBox.shrink();

    return _buildStatsSection(
      'Recent Activity (${_recentActivity!['period']})',
      Icons.trending_up,
      Colors.indigo,
      [
        _buildStatItem(
          'Recent Purchases',
          _recentActivity!['recentPurchases'].toString(),
        ),
        _buildStatItem(
          'Recent Tickets Sold',
          _recentActivity!['recentTicketsSold'].toString(),
        ),
        _buildStatItem(
          'Recent Revenue',
          'Rs ${_recentActivity!['recentRevenue'].toStringAsFixed(2)}',
        ),
        _buildStatItem('Activity Status', 'Active'),
      ],
    );
  }

  Widget _buildStatsSection(
    String title,
    IconData icon,
    Color color,
    List<Widget> items,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    super.dispose();
  }
}
