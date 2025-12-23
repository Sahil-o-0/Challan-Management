// lib/main.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

// ==================== Configuration ====================
class AppConfig {
  static const String apiBaseUrl = 'http://127.0.0.1:8000'; // Change when deploying
  static const String apiPrefix = '/api';
}

// ==================== Models ====================
class User {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final String token;

  User({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    required this.token,
  });

  factory User.fromJson(Map<String, dynamic> json, String token) {
    return User(
      id: json['id'],
      username: json['username'],
      fullName: json['full_name'] ?? json['fullName'] ?? '',
      role: json['role'] ?? 'manager',
      token: token,
    );
  }
}

class Product {
  final int id;
  final String name;
  final String category;
  final String unit;
  final double quantity;
  final double minStockAlert;
  final String? description;
  final bool isActive;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
    required this.minStockAlert,
    this.description,
    required this.isActive,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      unit: json['unit'] ?? '',
      quantity: (json['quantity'] as num).toDouble(),
      minStockAlert: (json['min_stock_alert'] as num).toDouble(),
      description: json['description'],
      isActive: json['is_active'] is bool
          ? json['is_active']
          : (json['is_active'] == 1 || json['is_active'] == '1'),
    );
  }
}

class Staff {
  final int id;
  final String name;
  final String phone;
  final String? specialization;
  final bool isActive;

  Staff({
    required this.id,
    required this.name,
    required this.phone,
    this.specialization,
    required this.isActive,
  });

  factory Staff.fromJson(Map<String, dynamic> json) {
    return Staff(
      id: json['id'],
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      specialization: json['specialization'],
      isActive: json['is_active'] is bool
          ? json['is_active']
          : (json['is_active'] == 1 || json['is_active'] == '1'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'specialization': specialization,
      'is_active': isActive,
    };
  }
}

class Client {
  final int id;
  final String name;
  final String phone;
  final String address;
  final String? email;
  final bool isActive;

  Client({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    this.email,
    required this.isActive,
  });

  factory Client.fromJson(Map<String, dynamic> json) {
    return Client(
      id: json['id'],
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
      email: json['email'],
      isActive: json['is_active'] is bool
          ? json['is_active']
          : (json['is_active'] == 1 || json['is_active'] == '1'),
    );
  }
}

// ==================== API Service ====================
class ApiService {
  // Auth already existed earlier in your code — keep consistent style
  static Future<Map<String, dynamic>> login(String username, String password, {String? adminPassword}) async {
    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
          if (adminPassword != null) 'admin_password': adminPassword,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } else {
        final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
        throw Exception(body['detail'] ?? 'Login failed');
      }
    } catch (e) {
      throw Exception('Connection error: $e');
    }
  }

  // Products
  static Future<List<Product>> getProducts(String token) async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/products'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      return data.map((json) => Product.fromJson(json as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load products');
    }
  }

  static Future<Map<String, dynamic>> addProduct(String token, Map<String, dynamic> productData) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/products'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(productData),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to add product');
    }
  }

  static Future<Map<String, dynamic>> updateProduct(String token, int productId, Map<String, dynamic> productData) async {
    final response = await http.put(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/products/$productId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(productData),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to update product');
    }
  }

  static Future<void> deleteProduct(String token, int productId) async {
    final response = await http.delete(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/products/$productId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to delete product');
    }
  }

  // Staff
  static Future<List<Staff>> getStaff(String token) async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/staff'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((j) => Staff.fromJson(j as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load staff');
    }
  }

  static Future<Map<String, dynamic>> addStaff(String token, Map<String, dynamic> staffData) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/staff'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(staffData),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to add staff');
    }
  }

  static Future<Map<String, dynamic>> updateStaff(String token, int staffId, Map<String, dynamic> staffData) async {
    final response = await http.put(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/staff/$staffId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(staffData),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to update staff');
    }
  }

  static Future<void> deleteStaff(String token, int staffId) async {
    final response = await http.delete(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/staff/$staffId'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to delete staff');
    }
  }

  // Clients
  static Future<List<Client>> getClients(String token) async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/clients'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Client.fromJson(json as Map<String, dynamic>)).toList();
    } else {
      throw Exception('Failed to load clients');
    }
  }

  static Future<Map<String, dynamic>> addClient(String token, Map<String, dynamic> clientData) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/clients'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(clientData),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to add client');
    }
  }

  // Challans
  static Future<Map<String, dynamic>> createChallan(String token, Map<String, dynamic> challanData) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/challans'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(challanData),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to create challan');
    }
  }

  static Future<List<dynamic>> getChallans(String token, {String? status}) async {
    String url = '${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/challans';
    if (status != null && status.isNotEmpty) {
      url += '?status=${Uri.encodeComponent(status)}';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      final body = response.body.isNotEmpty ? jsonDecode(response.body) : {};
      throw Exception(body['detail'] ?? 'Failed to load challans');
    }
  }

  // Backup and dashboard
  static Future<void> createBackup(String token) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/backup'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 200) {
      throw Exception('Backup failed');
    }
  }

  static Future<Map<String, dynamic>> getDashboardStats(String token) async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}${AppConfig.apiPrefix}/dashboard/stats'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception('Failed to load stats');
    }
  }
}

// ==================== App State ====================
class AppState extends ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAdmin => _currentUser?.role == 'admin';

  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  Future<void> saveUserSession() async {
    if (_currentUser != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', _currentUser!.token);
      await prefs.setInt('userId', _currentUser!.id);
      await prefs.setString('username', _currentUser!.username);
      await prefs.setString('fullName', _currentUser!.fullName);
      await prefs.setString('role', _currentUser!.role);
    }
  }

  Future<bool> loadUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null) {
      _currentUser = User(
        id: prefs.getInt('userId') ?? 0,
        username: prefs.getString('username') ?? '',
        fullName: prefs.getString('fullName') ?? '',
        role: prefs.getString('role') ?? '',
        token: token,
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _currentUser = null;
    notifyListeners();
  }
}

// ==================== Theme & Card helper ====================
class AppTheme {
  static const primaryColor = Color(0xFF2C3E50);
  static const accentColor = Color(0xFF3498DB);
  static const successColor = Color(0xFF27AE60);
  static const warningColor = Color(0xFFF39C12);
  static const dangerColor = Color(0xFFE74C3C);
  static const backgroundColor = Color(0xFFF5F7FA);
  static const cardColor = Colors.white;
  static const textPrimary = Color(0xFF2C3E50);
  static const textSecondary = Color(0xFF7F8C8D);

  static ThemeData get theme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      colorScheme: ColorScheme.fromSeed(seedColor: primaryColor),
      textTheme: GoogleFonts.interTextTheme(),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryColor,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      // NOTE: cardTheme removed to avoid SDK/engine mismatch
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 2,
        ),
      ),
    );
  }
}

// A helper widget to keep card styling consistent without using Theme.cardTheme
final RoundedRectangleBorder _globalCardShape =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

Widget appCard({
  required Widget child,
  EdgeInsetsGeometry? margin,
  Color? color,
  double elevation = 2,
}) {
  return Card(
    color: color ?? AppTheme.cardColor,
    elevation: elevation,
    shape: _globalCardShape,
    margin: margin ?? const EdgeInsets.all(8),
    child: child,
  );
}

// ==================== Main App ====================
void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const ChallanManagementApp(),
    ),
  );
}

class ChallanManagementApp extends StatelessWidget {
  const ChallanManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Challan Management System',
      theme: AppTheme.theme,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}

// Alias for tests that expected MyApp
class MyApp extends ChallanManagementApp {
  const MyApp({super.key});
}

// ==================== Splash Screen ====================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: const Duration(seconds: 2), vsync: this);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();

    _initialize();
  }

  Future<void> _initialize() async {
    final appState = Provider.of<AppState>(context, listen: false);

    // Simulate loading
    await Future.delayed(const Duration(seconds: 2));

    // Check for existing session
    final hasSession = await appState.loadUserSession();

    if (mounted) {
      if (hasSession) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                child: const Icon(Icons.receipt_long, size: 60, color: AppTheme.primaryColor),
              ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
              const SizedBox(height: 32),
              Text('Challan Management',
                      style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white))
                  .animate()
                  .fadeIn(delay: 400.ms),
              const SizedBox(height: 8),
              Text('System',
                      style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.w300, color: Colors.white70))
                  .animate()
                  .fadeIn(delay: 600.ms),
              const SizedBox(height: 48),
              const SizedBox(width: 40, height: 40, child: CircularProgressIndicator(strokeWidth: 3, valueColor: AlwaysStoppedAnimation<Color>(Colors.white))),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== Login Screen ====================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _adminPasswordController = TextEditingController();
  bool _isLoading = false;
  bool _isAdminLogin = false;
  bool _obscurePassword = true;
  bool _obscureAdminPassword = true;

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final result = await ApiService.login(
        _usernameController.text,
        _passwordController.text,
        adminPassword: _isAdminLogin ? _adminPasswordController.text : null,
      );

      final user = User.fromJson(result['user'] as Map<String, dynamic>, result['access_token'] as String);

      if (mounted) {
        final appState = Provider.of<AppState>(context, listen: false);
        appState.setUser(user);
        await appState.saveUserSession();

        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: AppTheme.dangerColor));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppTheme.primaryColor, AppTheme.primaryColor.withOpacity(0.8)]),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)]),
                    child: const Icon(Icons.receipt_long, size: 50, color: AppTheme.primaryColor),
                  ).animate().scale(duration: 600.ms, curve: Curves.easeOutBack),
                  const SizedBox(height: 32),
                  Text('Welcome Back', style: GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 8),
                  Text('Sign in to continue', style: GoogleFonts.inter(fontSize: 16, color: Colors.white70)).animate().fadeIn(delay: 300.ms),
                  const SizedBox(height: 48),
                  // Login Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, spreadRadius: 5)]),
                    child: Column(children: [
                      TextFormField(controller: _usernameController, decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)), validator: (value) {
                        if (value == null || value.isEmpty) return 'Please enter username';
                        return null;
                      }),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscurePassword = !_obscurePassword))),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter password';
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(children: [
                        Switch(value: _isAdminLogin, onChanged: (value) => setState(() => _isAdminLogin = value), activeColor: AppTheme.accentColor),
                        const Text('Login as Admin')
                      ]),
                      if (_isAdminLogin) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _adminPasswordController,
                          obscureText: _obscureAdminPassword,
                          decoration: InputDecoration(labelText: 'Admin Password', prefixIcon: const Icon(Icons.admin_panel_settings), suffixIcon: IconButton(icon: Icon(_obscureAdminPassword ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscureAdminPassword = !_obscureAdminPassword))),
                          validator: (value) {
                            if (_isAdminLogin && (value == null || value.isEmpty)) return 'Please enter admin password';
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                          child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation<Color>(Colors.white))) : const Text('Login', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ]),
                  ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.2, end: 0),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.3))),
                    child: Column(children: [
                      Text('Default Admin Login:', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Text('Username: admin | Password: admin123\nAdmin Password: admin@123', textAlign: TextAlign.center, style: GoogleFonts.inter(color: Colors.white70, fontSize: 12)),
                    ]),
                  ).animate().fadeIn(delay: 600.ms),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _adminPasswordController.dispose();
    super.dispose();
  }
}

// ==================== Home Screen ====================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isExiting = false;

  // keep these screens separated in files and import them; used shortcuts here for compile-time
  final List<Widget> _screens = [
    // placeholder widgets if your separate files are not yet imported
    const Center(child: Text('Dashboard')),
    const Center(child: Text('Create Challan')),
    const Center(child: Text('History')),
    const Center(child: Text('Settings')),
  ];

  Future<bool> _onWillPop() async {
    if (_isExiting) return true;

    final shouldBackup = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Application'),
        content: const Text('Would you like to create a backup before exiting?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Exit Without Backup')),
          ElevatedButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Backup & Exit')),
        ],
      ),
    );

    if (shouldBackup == true) {
      setState(() => _isExiting = true);
      try {
        final appState = Provider.of<AppState>(context, listen: false);
        await ApiService.createBackup(appState.currentUser!.token);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup created successfully'), backgroundColor: AppTheme.successColor));
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup failed: $e'), backgroundColor: AppTheme.dangerColor));
        }
      }
      return true;
    } else if (shouldBackup == false) {
      return true;
    }

    return false;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Challan Management System'),
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(appState.currentUser?.fullName ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(appState.currentUser?.role.toUpperCase() ?? '', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w400)),
                    ],
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    backgroundColor: AppTheme.accentColor,
                    child: Text(appState.currentUser?.fullName.substring(0, 1) ?? 'U', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: _screens[_selectedIndex],
        bottomNavigationBar: Container(
          decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))]),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) => setState(() => _selectedIndex = index),
            type: BottomNavigationBarType.fixed,
            selectedItemColor: AppTheme.accentColor,
            unselectedItemColor: AppTheme.textSecondary,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Dashboard'),
              BottomNavigationBarItem(icon: Icon(Icons.add_circle_outline), activeIcon: Icon(Icons.add_circle), label: 'New Challan'),
              BottomNavigationBarItem(icon: Icon(Icons.history_outlined), activeIcon: Icon(Icons.history), label: 'History'),
              BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), activeIcon: Icon(Icons.settings), label: 'Settings'),
            ],
          ),
        ),
      ),
    );
  }
}
