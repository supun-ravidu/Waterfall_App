import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/audit_log_service.dart';
import '../models/audit_log.dart';
import '../models/user.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen>
    with TickerProviderStateMixin {
  final AuditLogService _auditLogService = AuditLogService();

  List<AuditLog> _auditLogs = [];
  Map<String, dynamic>? _loginStats;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isConnected = true;
  int _currentPage = 0;
  final int _pageSize = 50;
  StreamSubscription<QuerySnapshot>? _auditLogSubscription;
  final ScrollController _scrollController = ScrollController();

  // Enhanced Animation controllers
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  // Enhanced Filter and search options
  String _selectedFilter = 'All';
  final List<String> _filterOptions = [
    'All',
    'Admin',
    'Staff',
    'Login',
    'Logout',
  ];
  String _searchQuery = '';
  bool _realTimeEnabled = true;
  DateTimeRange? _dateRange;
  int _selectedTabIndex = 0; // 0: Logs, 1: Analytics, 2: Export

  // Chart data
  List<FlSpot> _loginTrendData = [];
  Map<String, int> _hourlyLoginData = {};
  Map<String, int> _dailyLoginData = {};

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkConnectivity();
    _loadAuditLogs();
    _loadLoginStats();
    _setupScrollListener();
    _setupRealTimeUpdates();
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _fadeController.forward();
    _slideController.forward();
  }

  Future<void> _checkConnectivity() async {
    try {
      final connected = await _auditLogService.isConnected();
      setState(() {
        _isConnected = connected;
      });
    } catch (e) {
      setState(() {
        _isConnected = false;
      });
    }
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (_scrollController.position.pixels ==
          _scrollController.position.maxScrollExtent) {
        _loadMoreAuditLogs();
      }
    });
  }

  void _setupRealTimeUpdates() {
    if (!_realTimeEnabled) return;

    _auditLogSubscription = FirebaseFirestore.instance
        .collection('audit_logs')
        .where('userRole', whereIn: [UserRole.admin.name, UserRole.staff.name])
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .listen(
          (snapshot) {
            if (mounted) {
              final logs = snapshot.docs
                  .map((doc) => AuditLog.fromFirestore(doc))
                  .toList();
              setState(() {
                _auditLogs = logs;
              });
              _updateChartData();
            }
          },
          onError: (error) {
            // Real-time update error - falling back to manual refresh
            _auditLogSubscription?.cancel();
            setState(() {
              _realTimeEnabled = false;
            });
          },
        );
  }

  Future<void> _loadAuditLogs() async {
    if (!mounted) return;

    try {
      final logs = await _auditLogService.getAdminStaffAuditLogs(
        limit: _pageSize,
      );
      if (mounted) {
        setState(() {
          _auditLogs = logs;
          _isLoading = false;
          _currentPage = 1;
        });
        _updateChartData();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isConnected = false;
        });
        _showErrorSnackBar('Error loading audit logs: $e');
      }
    }
  }

  Future<void> _loadMoreAuditLogs() async {
    if (_isLoadingMore || !mounted) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      // For simplicity, we'll load more logs by getting all logs again
      // In a production app, you'd want to implement proper pagination
      final allLogs = await _auditLogService.getAdminStaffAuditLogs(
        limit: (_currentPage + 1) * _pageSize,
      );

      if (mounted) {
        setState(() {
          _auditLogs = allLogs;
          _isLoadingMore = false;
          _currentPage++;
        });
        _updateChartData();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
        _showErrorSnackBar('Error loading more logs: $e');
      }
    }
  }

  Future<void> _loadLoginStats() async {
    if (!mounted) return;

    try {
      final stats = await _auditLogService.getLoginStatistics();
      if (mounted) {
        setState(() {
          _loginStats = stats;
        });
      }
    } catch (e) {
      // Error loading login stats - will show default values
    }
  }

  void _updateChartData() {
    // Generate chart data from audit logs
    final now = DateTime.now();
    final last7Days = List.generate(
      7,
      (index) => now.subtract(Duration(days: 6 - index)),
    );

    _dailyLoginData = {};
    _hourlyLoginData = {};

    for (final log in _auditLogs) {
      if (log.eventType == AuditEventType.login) {
        final dayKey =
            '${log.timestamp.year}-${log.timestamp.month}-${log.timestamp.day}';
        final hourKey = '${log.timestamp.hour}';

        _dailyLoginData[dayKey] = (_dailyLoginData[dayKey] ?? 0) + 1;
        _hourlyLoginData[hourKey] = (_hourlyLoginData[hourKey] ?? 0) + 1;
      }
    }

    // Create trend data for the last 7 days
    _loginTrendData = last7Days.map((date) {
      final dayKey = '${date.year}-${date.month}-${date.day}';
      final index = last7Days.indexOf(date).toDouble();
      final value = (_dailyLoginData[dayKey] ?? 0).toDouble();
      return FlSpot(index, value);
    }).toList();
  }

  List<AuditLog> _getFilteredLogs() {
    List<AuditLog> filtered = _auditLogs;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where(
            (log) =>
                log.userName.toLowerCase().contains(
                  _searchQuery.toLowerCase(),
                ) ||
                log.userId.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    // Apply role/type filter
    switch (_selectedFilter) {
      case 'Admin':
        filtered = filtered
            .where((log) => log.userRole == UserRole.admin)
            .toList();
        break;
      case 'Staff':
        filtered = filtered
            .where((log) => log.userRole == UserRole.staff)
            .toList();
        break;
      case 'Login':
        filtered = filtered
            .where((log) => log.eventType == AuditEventType.login)
            .toList();
        break;
      case 'Logout':
        filtered = filtered
            .where((log) => log.eventType == AuditEventType.logout)
            .toList();
        break;
    }

    // Apply date range filter
    if (_dateRange != null) {
      filtered = filtered.where((log) {
        return log.timestamp.isAfter(_dateRange!.start) &&
            log.timestamp.isBefore(_dateRange!.end);
      }).toList();
    }

    return filtered;
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _loadAuditLogs,
          ),
        ),
      );
    }
  }

  Future<void> _exportAuditLogs() async {
    try {
      final filteredLogs = _getFilteredLogs();
      final csvData = _generateCSV(filteredLogs);

      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/audit_logs_${DateTime.now().millisecondsSinceEpoch}.csv',
      );
      await file.writeAsString(csvData);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Audit Logs Export',
        subject: 'Audit Logs - ${DateTime.now().toString().split(' ')[0]}',
      );
    } catch (e) {
      _showErrorSnackBar('Export failed: $e');
    }
  }

  String _generateCSV(List<AuditLog> logs) {
    final buffer = StringBuffer();
    buffer.writeln('Timestamp,User Name,User Role,Event Type,User ID');

    for (final log in logs) {
      buffer.writeln(
        '${log.timestamp.toIso8601String()},'
        '${log.userName},'
        '${log.userRole.name},'
        '${log.eventType.name},'
        '${log.userId}',
      );
    }

    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Audit Logs'),
        backgroundColor: Colors.red.shade700,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_realTimeEnabled ? Icons.wifi : Icons.wifi_off),
            onPressed: () {
              setState(() {
                _realTimeEnabled = !_realTimeEnabled;
              });
              if (_realTimeEnabled) {
                _setupRealTimeUpdates();
              } else {
                _auditLogSubscription?.cancel();
              }
            },
            tooltip: _realTimeEnabled
                ? 'Disable Real-time'
                : 'Enable Real-time',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _auditLogs.clear();
                _currentPage = 0;
              });
              _checkConnectivity();
              _loadAuditLogs();
              _loadLoginStats();
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.red.shade600,
            child: TabBar(
              controller: TabController(length: 3, vsync: this),
              onTap: (index) => setState(() => _selectedTabIndex = index),
              tabs: const [
                Tab(icon: Icon(Icons.list), text: 'Logs'),
                Tab(icon: Icon(Icons.analytics), text: 'Analytics'),
                Tab(icon: Icon(Icons.download), text: 'Export'),
              ],
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.red.shade50, Colors.white],
          ),
        ),
        child: Column(
          children: [
            // Connectivity status
            if (!_isConnected)
              Container(
                color: Colors.orange.shade100,
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange.shade800),
                    const SizedBox(width: 8),
                    Text(
                      'Offline Mode - Some features may be limited',
                      style: TextStyle(color: Colors.orange.shade800),
                    ),
                  ],
                ),
              ),

            // Search and filter bar
            _buildSearchAndFilterBar(),

            // Main content based on selected tab
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: _buildTabContent(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search field
          TextField(
            decoration: InputDecoration(
              hintText: 'Search by user name or ID...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.grey.shade50,
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 12),

          // Filter row
          Row(
            children: [
              // Filter dropdown
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedFilter,
                  decoration: InputDecoration(
                    labelText: 'Filter',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: _filterOptions.map((filter) {
                    return DropdownMenuItem(value: filter, child: Text(filter));
                  }).toList(),
                  onChanged: (value) =>
                      setState(() => _selectedFilter = value!),
                ),
              ),
              const SizedBox(width: 12),

              // Date range picker
              ElevatedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 365),
                    ),
                    lastDate: DateTime.now(),
                    initialDateRange: _dateRange,
                  );
                  if (picked != null) {
                    setState(() => _dateRange = picked);
                  }
                },
                icon: const Icon(Icons.date_range),
                label: Text(_dateRange == null ? 'Date Range' : 'Filtered'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _dateRange != null
                      ? Colors.red.shade100
                      : null,
                  foregroundColor: _dateRange != null
                      ? Colors.red.shade800
                      : null,
                ),
              ),

              // Clear filters
              if (_searchQuery.isNotEmpty ||
                  _selectedFilter != 'All' ||
                  _dateRange != null)
                IconButton(
                  onPressed: () => setState(() {
                    _searchQuery = '';
                    _selectedFilter = 'All';
                    _dateRange = null;
                  }),
                  icon: const Icon(Icons.clear),
                  tooltip: 'Clear filters',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _buildLogsTab();
      case 1:
        return _buildAnalyticsTab();
      case 2:
        return _buildExportTab();
      default:
        return _buildLogsTab();
    }
  }

  Widget _buildLogsTab() {
    final filteredLogs = _getFilteredLogs();

    if (filteredLogs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _searchQuery.isNotEmpty ||
                      _selectedFilter != 'All' ||
                      _dateRange != null
                  ? Icons.filter_list_off
                  : Icons.history,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty ||
                      _selectedFilter != 'All' ||
                      _dateRange != null
                  ? 'No logs match your filters'
                  : 'No audit logs found',
              style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: filteredLogs.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == filteredLogs.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        final log = filteredLogs[index];
        return _buildEnhancedAuditLogCard(log);
      },
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Statistics cards
          if (_loginStats != null) _buildEnhancedStatsHeader(),

          const SizedBox(height: 24),

          // Login trend chart
          _buildLoginTrendChart(),

          const SizedBox(height: 24),

          // Hourly distribution
          _buildHourlyDistributionChart(),
        ],
      ),
    );
  }

  Widget _buildExportTab() {
    final filteredLogs = _getFilteredLogs();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.download, size: 64, color: Colors.red.shade400),
          const SizedBox(height: 16),
          Text(
            'Export Audit Logs',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${filteredLogs.length} logs ready for export',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: filteredLogs.isEmpty ? null : _exportAuditLogs,
            icon: const Icon(Icons.file_download),
            label: const Text('Export as CSV'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedStatsHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red.shade600, Colors.red.shade800],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withValues(alpha: 0.3),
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
              Icon(Icons.security, color: Colors.white, size: 28),
              const SizedBox(width: 12),
              Text(
                'Advanced Analytics',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildEnhancedStatItem(
                'Total Logins',
                _loginStats!['totalLogins'].toString(),
                Icons.login,
              ),
              _buildEnhancedStatItem(
                'Admin Logins',
                _loginStats!['adminLogins'].toString(),
                Icons.admin_panel_settings,
              ),
              _buildEnhancedStatItem(
                'Staff Logins',
                _loginStats!['staffLogins'].toString(),
                Icons.people,
              ),
              _buildEnhancedStatItem(
                'Active Users',
                (_loginStats!['uniqueAdminUsers'] +
                        _loginStats!['uniqueStaffUsers'])
                    .toString(),
                Icons.group,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _loginStats!['period'],
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildLoginTrendChart() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Login Trend (Last 7 Days)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final days = [
                            'Mon',
                            'Tue',
                            'Wed',
                            'Thu',
                            'Fri',
                            'Sat',
                            'Sun',
                          ];
                          if (value.toInt() >= 0 &&
                              value.toInt() < days.length) {
                            return Text(
                              days[value.toInt()],
                              style: const TextStyle(fontSize: 12),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: true),
                  lineBarsData: [
                    LineChartBarData(
                      spots: _loginTrendData,
                      isCurved: true,
                      color: Colors.red.shade600,
                      barWidth: 3,
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.red.shade100,
                      ),
                      dotData: FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyDistributionChart() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hourly Login Distribution',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY:
                      (_hourlyLoginData.values.isNotEmpty
                              ? _hourlyLoginData.values.reduce(
                                      (a, b) => a > b ? a : b,
                                    ) +
                                    2
                              : 10)
                          .toDouble(),
                  barGroups: List.generate(24, (hour) {
                    return BarChartGroupData(
                      x: hour,
                      barRods: [
                        BarChartRodData(
                          toY: (_hourlyLoginData[hour.toString()] ?? 0)
                              .toDouble(),
                          color: Colors.red.shade600,
                          width: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() % 4 == 0) {
                            return Text(
                              '${value.toInt()}:00',
                              style: const TextStyle(fontSize: 10),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                  ),
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedAuditLogCard(AuditLog log) {
    final isLogin = log.eventType == AuditEventType.login;
    final color = log.userRole == UserRole.admin ? Colors.red : Colors.orange;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _showLogDetails(log),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar with icon
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.1),
                child: Icon(
                  isLogin ? Icons.login : Icons.logout,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User name and role
                    Row(
                      children: [
                        Text(
                          log.userName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            log.userRole.name.toUpperCase(),
                            style: TextStyle(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Event type and timestamp
                    Row(
                      children: [
                        Icon(
                          isLogin ? Icons.login : Icons.logout,
                          size: 16,
                          color: color,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isLogin ? 'Login' : 'Logout',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDateTime(log.timestamp),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Action indicator
              Icon(Icons.chevron_right, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogDetails(AuditLog log) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Audit Log Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 16),
            _buildDetailRow('User ID', log.userId),
            _buildDetailRow('User Name', log.userName),
            _buildDetailRow('Role', log.userRole.name.toUpperCase()),
            _buildDetailRow('Event', log.eventType.name.toUpperCase()),
            _buildDetailRow('Timestamp', log.timestamp.toString()),
            if (log.ipAddress != null)
              _buildDetailRow('IP Address', log.ipAddress!),
            if (log.userAgent != null)
              _buildDetailRow('User Agent', log.userAgent!),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(value, style: TextStyle(color: Colors.grey.shade900)),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays == 0) {
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Yesterday ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }

  @override
  void dispose() {
    _auditLogSubscription?.cancel();
    _fadeController.dispose();
    _slideController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
