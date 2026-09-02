import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart'; // For DashboardScreen

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String _currentPin = '';
  String _expectedPin = '1234'; // Default
  bool _isUnlocked = false;
  bool _hasError = false;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadMasterPin();
    
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 40.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInExpo),
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _animController, curve: const Interval(0.0, 0.5, curve: Curves.easeOut)),
    );
  }

  Future<void> _loadMasterPin() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _expectedPin = prefs.getString('master_pin') ?? '1234';
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onNumPadTap(String digit) {
    if (_currentPin.length < 4 && !_hasError && !_isUnlocked) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentPin += digit;
      });
      if (_currentPin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _onBackspace() {
    if (_currentPin.isNotEmpty && !_hasError && !_isUnlocked) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentPin = _currentPin.substring(0, _currentPin.length - 1);
      });
    }
  }

  void _verifyPin() {
    if (_currentPin == _expectedPin) {
      setState(() {
        _isUnlocked = true;
        _hasError = false;
      });
      HapticFeedback.heavyImpact();
      
      _animController.forward().then((_) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      });
    } else {
      setState(() {
        _hasError = true;
      });
      HapticFeedback.vibrate();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _currentPin = '';
            _hasError = false;
          });
        }
      });
    }
  }

  Widget _buildPinDot(int index) {
    final theme = Theme.of(context);
    bool isFilled = index < _currentPin.length;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 10),
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled
            ? (_hasError ? theme.colorScheme.error : theme.colorScheme.primary)
            : theme.dividerColor.withOpacity(0.3),
        border: Border.all(
          color: isFilled
              ? (_hasError ? theme.colorScheme.error : theme.colorScheme.primary)
              : theme.dividerColor.withOpacity(0.8),
          width: 2,
        ),
      ),
    );
  }

  Widget _buildNumButton(String digit) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _onNumPadTap(digit),
      customBorder: const CircleBorder(),
      splashColor: theme.colorScheme.primary.withOpacity(0.2),
      child: Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.dividerColor.withOpacity(0.2)),
        ),
        child: Text(
          digit,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w400, color: theme.textTheme.bodyLarge?.color),
        ),
      ),
    );
  }

  Widget _buildBackspaceButton() {
    final theme = Theme.of(context);
    return InkWell(
      onTap: _onBackspace,
      customBorder: const CircleBorder(),
      splashColor: theme.colorScheme.error.withOpacity(0.2),
      child: Container(
        width: 72,
        height: 72,
        alignment: Alignment.center,
        child: Icon(Icons.backspace_outlined, size: 28, color: theme.iconTheme.color?.withOpacity(0.6)),
      ),
    );
  }

  Widget _buildEmptyButton() {
    return const SizedBox(width: 72, height: 72);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Background UI (Fades out when unlocking)
          FadeTransition(
            opacity: _fadeAnimation,
            child: SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Icon(
                    _isUnlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                    size: 64,
                    color: _isUnlocked ? Colors.green : theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'CYBERSHIELD',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      color: theme.textTheme.titleLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter your security PIN',
                    style: TextStyle(
                      fontSize: 14,
                      color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 36),
                  
                  // PIN Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) => _buildPinDot(index)),
                  ),
                  
                  const SizedBox(height: 48),
                  
                  // Custom NumPad
                  Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildNumButton('1'),
                          const SizedBox(width: 24),
                          _buildNumButton('2'),
                          const SizedBox(width: 24),
                          _buildNumButton('3'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildNumButton('4'),
                          const SizedBox(width: 24),
                          _buildNumButton('5'),
                          const SizedBox(width: 24),
                          _buildNumButton('6'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildNumButton('7'),
                          const SizedBox(width: 24),
                          _buildNumButton('8'),
                          const SizedBox(width: 24),
                          _buildNumButton('9'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildEmptyButton(),
                          const SizedBox(width: 24),
                          _buildNumButton('0'),
                          const SizedBox(width: 24),
                          _buildBackspaceButton(),
                        ],
                      ),
                    ],
                  ),
                  const Spacer(),
                  Icon(Icons.fingerprint, size: 40, color: theme.dividerColor),
                  const SizedBox(height: 8),
                  Text(
                    'Touch ID sensor',
                    style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.4)),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
          
          // Hero Unlocking Animation
          if (_isUnlocked)
            AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.surface,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
