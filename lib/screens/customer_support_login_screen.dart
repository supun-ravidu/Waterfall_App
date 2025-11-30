import 'package:flutter/material.dart';
import 'customer_support_screen.dart';

class CustomerSupportLoginScreen extends StatefulWidget {
  const CustomerSupportLoginScreen({super.key});

  @override
  State<CustomerSupportLoginScreen> createState() => _CustomerSupportLoginScreenState();
}

class _CustomerSupportLoginScreenState extends State<CustomerSupportLoginScreen>
    with TickerProviderStateMixin {
  late AnimationController _lockAnimationController;
  late Animation<double> _lockRotationAnimation;
  late Animation<double> _lockScaleAnimation;
  bool _isUnlocked = false;

  @override
  void initState() {
    super.initState();
    _lockAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _lockRotationAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(
      CurvedAnimation(parent: _lockAnimationController, curve: Curves.elasticOut),
    );
    _lockScaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(parent: _lockAnimationController, curve: Curves.bounceOut),
    );
  }

  @override
  void dispose() {
    _lockAnimationController.dispose();
    super.dispose();
  }

  void _unlockSupport() {
    setState(() {
      _isUnlocked = true;
    });
    _lockAnimationController.forward().then((_) {
      _navigateToSupport();
    });
  }

  void _navigateToSupport() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const CustomerSupportScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Customer Support'),
        backgroundColor: Colors.teal,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.teal, Colors.tealAccent],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _lockAnimationController,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: _lockRotationAnimation.value * 3.14159,
                    child: Transform.scale(
                      scale: _isUnlocked ? _lockScaleAnimation.value : 1.0,
                      child: Icon(
                        _isUnlocked ? Icons.lock_open : Icons.lock,
                        size: 120,
                        color: Colors.white,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),
              const Text(
                'Tap to Unlock Customer Support',
                style: TextStyle(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              const Text(
                'Access developer contact information',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white70,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 60),
              ElevatedButton(
                onPressed: _isUnlocked ? null : _unlockSupport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 8,
                ),
                child: const Text(
                  'Unlock Support',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}