import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/effects.dart';
import '../core/theme.dart';
import '../data/api_service.dart';
import '../data/store.dart';
import 'shell_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.popOnSuccess = false});

  /// When opened from Profile, pop back instead of replacing the route stack.
  final bool popOnSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  String? _error;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  void _enterApp() {
    if (widget.popOnSuccess) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, _, _) => const Shell(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: a, curve: Curves.easeInOutCubic),
          child: child,
        ),
      ),
    );
  }

  void _sendOtp() {
    final digits = _phoneCtrl.text.trim();
    if (digits.length != 10) {
      setState(() => _error = 'Please enter a valid 10-digit mobile number');
      return;
    }
    HapticFeedback.lightImpact();
    ApiService.post('/auth/send-otp', {'phone': digits})
        .catchError((_) => const <String, dynamic>{});
    setState(() {
      _error = null;
      _otpSent = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: wine,
          content: Text('OTP sent to +91 $digits (Demo OTP: 1234)'),
        ),
      );
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCtrl.text.trim();
    if (otp.length != 4) {
      setState(() => _error = 'Enter the 4-digit OTP');
      return;
    }
    HapticFeedback.mediumImpact();
    final digits = _phoneCtrl.text.trim();
    try {
      final res = await ApiService.post('/auth/verify-otp', {
        'phone': digits,
        'otp': otp,
      });
      final token = res['token'] as String? ?? '';
      if (!mounted) return;
      store.loginWithPhone(digits, token: token);
      _enterApp();
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Invalid OTP or network error. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: deepWine,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.35),
                  radius: 1.15,
                  colors: [Color(0xFF7D0D26), wine, deepWine],
                ),
              ),
            ),
            if (!widget.popOnSuccess)
              Positioned(
                top: topPad + 8,
                right: 12,
                child: TextButton(
                  onPressed: _enterApp,
                  child: const Text(
                    'Skip',
                    style: TextStyle(
                      color: lightGold,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            if (widget.popOnSuccess)
              Positioned(
                top: topPad + 8,
                left: 8,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back, color: lightGold),
                ),
              ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Hero(
                        tag: 'jmv-logo',
                        createRectTween: (begin, end) =>
                            MaterialRectArcTween(begin: begin, end: end),
                        child: Image.asset(
                          'assets/images/jmv_logo.png',
                          height: 112,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _otpSent ? 'Verify OTP' : 'Welcome to JMV',
                        style: serif(28, color: lightGold, weight: 700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _otpSent
                            ? 'Enter the 4-digit code sent to +91 ${_phoneCtrl.text.trim()}'
                            : 'Login with your mobile number',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: cream,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Reveal(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: cream,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: gold, width: 1.4),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x44000000),
                                blurRadius: 20,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: _otpSent
                                ? _buildOtpStep()
                                : _buildPhoneStep(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoneStep() => Column(
    key: const ValueKey('phone'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('Mobile Number', style: serif(16, color: wine, weight: 600)),
      const SizedBox(height: 10),
      TextField(
        controller: _phoneCtrl,
        keyboardType: TextInputType.phone,
        maxLength: 10,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: deepWine,
        ),
        decoration: InputDecoration(
          counterText: '',
          hintText: '9876543210',
          prefixIcon: Container(
            margin: const EdgeInsets.only(right: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            width: 62,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: gold.withValues(alpha: 0.7)),
              ),
            ),
            child: const Text(
              '+91',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: wine,
              ),
            ),
          ),
          filled: true,
          fillColor: const Color(0xFFFFF8F0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: gold.withValues(alpha: 0.7)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: gold.withValues(alpha: 0.7)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: wine, width: 1.6),
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(
          _error!,
          style: const TextStyle(
            color: crimson,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
      const SizedBox(height: 18),
      _goldButton('Send OTP →', _sendOtp),
    ],
  );

  Widget _buildOtpStep() => Column(
    key: const ValueKey('otp'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('4-Digit OTP', style: serif(16, color: wine, weight: 600)),
          TextButton(
            onPressed: () => setState(() {
              _otpSent = false;
              _otpCtrl.clear();
              _error = null;
            }),
            child: const Text('Change'),
          ),
        ],
      ),
      TextField(
        controller: _otpCtrl,
        keyboardType: TextInputType.number,
        maxLength: 4,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          letterSpacing: 14,
          color: deepWine,
        ),
        decoration: InputDecoration(
          counterText: '',
          hintText: '••••',
          filled: true,
          fillColor: const Color(0xFFFFF8F0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: gold.withValues(alpha: 0.7)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: wine, width: 1.6),
          ),
        ),
      ),
      if (_error != null) ...[
        const SizedBox(height: 8),
        Text(
          _error!,
          style: const TextStyle(
            color: crimson,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
      const SizedBox(height: 18),
      _goldButton('Verify & Continue →', _verifyOtp),
    ],
  );

  Widget _goldButton(String label, VoidCallback onTap) => SizedBox(
    height: 52,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [wine, deepWine]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: gold, width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: lightGold,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
