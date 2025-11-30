import 'package:flutter/material.dart';
import '../models/system_config.dart';
import '../services/system_config_service.dart';

class SystemConfigScreen extends StatefulWidget {
  const SystemConfigScreen({super.key});

  @override
  State<SystemConfigScreen> createState() => _SystemConfigScreenState();
}

class _SystemConfigScreenState extends State<SystemConfigScreen> {
  final SystemConfigService _service = SystemConfigService();
  SystemConfig? _config;
  bool _isLoading = true;
  bool _isSaving = false;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _systemNameController;
  late TextEditingController _contactEmailController;
  late TextEditingController _supportPhoneController;
  late TextEditingController _maxDailyUsersController;
  late TextEditingController _systemVersionController;
  late TextEditingController _termsUrlController;
  late TextEditingController _privacyUrlController;
  bool _maintenanceMode = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadConfig();
  }

  void _initializeControllers() {
    _systemNameController = TextEditingController();
    _contactEmailController = TextEditingController();
    _supportPhoneController = TextEditingController();
    _maxDailyUsersController = TextEditingController();
    _systemVersionController = TextEditingController();
    _termsUrlController = TextEditingController();
    _privacyUrlController = TextEditingController();
  }

  @override
  void dispose() {
    _systemNameController.dispose();
    _contactEmailController.dispose();
    _supportPhoneController.dispose();
    _maxDailyUsersController.dispose();
    _systemVersionController.dispose();
    _termsUrlController.dispose();
    _privacyUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    setState(() => _isLoading = true);
    try {
      final config = await _service.getSystemConfig();
      setState(() {
        _config =
            config ??
            SystemConfig(
              systemName: 'Ticket System',
              contactEmail: '',
              supportPhone: '',
              maintenanceMode: false,
              maxDailyUsers: 1000,
              systemVersion: '1.0.0',
            );
        _updateControllers();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load configuration: $e')),
        );
      }
    }
  }

  void _updateControllers() {
    if (_config != null) {
      _systemNameController.text = _config!.systemName;
      _contactEmailController.text = _config!.contactEmail;
      _supportPhoneController.text = _config!.supportPhone;
      _maxDailyUsersController.text = _config!.maxDailyUsers.toString();
      _systemVersionController.text = _config!.systemVersion;
      _termsUrlController.text = _config!.termsUrl ?? '';
      _privacyUrlController.text = _config!.privacyUrl ?? '';
      _maintenanceMode = _config!.maintenanceMode;
    }
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final updatedConfig = _config!.copyWith(
        systemName: _systemNameController.text.trim(),
        contactEmail: _contactEmailController.text.trim(),
        supportPhone: _supportPhoneController.text.trim(),
        maintenanceMode: _maintenanceMode,
        maxDailyUsers: int.tryParse(_maxDailyUsersController.text) ?? 1000,
        systemVersion: _systemVersionController.text.trim(),
        termsUrl: _termsUrlController.text.trim().isEmpty
            ? null
            : _termsUrlController.text.trim(),
        privacyUrl: _privacyUrlController.text.trim().isEmpty
            ? null
            : _privacyUrlController.text.trim(),
      );

      await _service.updateSystemConfig(updatedConfig);
      setState(() {
        _config = updatedConfig;
        _isSaving = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Configuration saved successfully')),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save configuration: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('System Configuration'),
        backgroundColor: Colors.teal,
        elevation: 0,
        actions: [
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: ElevatedButton.icon(
                onPressed: _saveConfig,
                icon: const Icon(Icons.save, size: 18),
                label: const Text('Save'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.teal,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal, Colors.tealAccent],
          ),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // Header Card
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [Colors.white, Colors.grey.shade50],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.settings_system_daydream,
                        size: 48,
                        color: Colors.teal,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'System Configuration',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Manage your system settings and preferences',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // General Settings
              _buildSettingsSection(
                title: 'General Settings',
                icon: Icons.info,
                color: Colors.blue,
                children: [
                  _buildTextField(
                    controller: _systemNameController,
                    label: 'System Name',
                    icon: Icons.business,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'System name is required';
                      }
                      return null;
                    },
                  ),
                  _buildTextField(
                    controller: _systemVersionController,
                    label: 'System Version',
                    icon: Icons.tag,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'System version is required';
                      }
                      return null;
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Contact Information
              _buildSettingsSection(
                title: 'Contact Information',
                icon: Icons.contact_mail,
                color: Colors.green,
                children: [
                  _buildTextField(
                    controller: _contactEmailController,
                    label: 'Contact Email',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Contact email is required';
                      }
                      final emailRegex = RegExp(
                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                      );
                      if (!emailRegex.hasMatch(value.trim())) {
                        return 'Please enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  _buildTextField(
                    controller: _supportPhoneController,
                    label: 'Support Phone',
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // System Limits
              _buildSettingsSection(
                title: 'System Limits',
                icon: Icons.speed,
                color: Colors.orange,
                children: [
                  _buildTextField(
                    controller: _maxDailyUsersController,
                    label: 'Max Daily Users',
                    icon: Icons.people,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Maximum daily users is required';
                      }
                      final number = int.tryParse(value.trim());
                      if (number == null || number <= 0) {
                        return 'Please enter a valid positive number';
                      }
                      return null;
                    },
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Legal & Policies
              _buildSettingsSection(
                title: 'Legal & Policies',
                icon: Icons.gavel,
                color: Colors.purple,
                children: [
                  _buildTextField(
                    controller: _termsUrlController,
                    label: 'Terms & Conditions URL',
                    icon: Icons.description,
                    keyboardType: TextInputType.url,
                  ),
                  _buildTextField(
                    controller: _privacyUrlController,
                    label: 'Privacy Policy URL',
                    icon: Icons.privacy_tip,
                    keyboardType: TextInputType.url,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // System Status
              _buildSettingsSection(
                title: 'System Status',
                icon: Icons.toggle_on,
                color: Colors.red,
                children: [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SwitchListTile(
                      title: const Text(
                        'Maintenance Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Put system in maintenance mode'),
                      value: _maintenanceMode,
                      onChanged: (value) {
                        setState(() => _maintenanceMode = value);
                      },
                      secondary: Icon(
                        _maintenanceMode
                            ? Icons.build_circle
                            : Icons.check_circle,
                        color: _maintenanceMode ? Colors.red : Colors.green,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Last Updated Info
              if (_config?.lastUpdated != null)
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.teal),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Last updated: ${_config!.lastUpdated!.toLocal().toString().split('.')[0]}',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.teal),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.teal, width: 2),
          ),
          filled: true,
          fillColor: Colors.grey[50],
        ),
        keyboardType: keyboardType,
        validator: validator,
      ),
    );
  }
}
