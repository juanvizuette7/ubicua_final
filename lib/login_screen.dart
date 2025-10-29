import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'home_screen.dart';
import 'register_screen.dart';
import 'state/app_state.dart';
import 'widgets/animated_eye.dart';
import 'widgets/animated_feedback.dart';

enum _LockMood { idle, typing, success, error }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  static const routeName = '/login';

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _formShakeController;
  late final Animation<double> _formShakeAnimation;
  late final AnimationController _lockTiltController;

  bool _autoValidate = false;
  double _lockTiltMagnitude = 0.0;
  double _lockHideProgress = 0.0;
  _LockMood _lockMood = _LockMood.idle;

  @override
  void initState() {
    super.initState();
    _formShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _formShakeAnimation = CurvedAnimation(
      parent: _formShakeController,
      curve: Curves.elasticInOut,
    );
    _lockTiltController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _formShakeController.dispose();
    _lockTiltController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF141E30),
                Color(0xFF243B55),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                      color: Colors.white70,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildAnimatedLock(),
                  const SizedBox(height: 18),
                  Text(
                    'Bienvenido de vuelta',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 32),
                  ShakeTransition(
                    animation: _formShakeAnimation,
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _autoValidate
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: _buildFormContent(auth),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Column _buildFormContent(AuthProvider auth) {
    final children = <Widget>[
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(
          labelText: 'Correo electr\u00F3nico',
          prefixIcon: Icon(Icons.email_outlined),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'El correo es obligatorio';
          }
          final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
          if (!emailRegex.hasMatch(value.trim())) {
            return 'Ingresa un correo v\u00E1lido';
          }
          return null;
        },
        onChanged: (_) => auth.clearError(),
      ),
      const SizedBox(height: 20),
      TextFormField(
        controller: _passwordController,
        obscureText: true,
        decoration: const InputDecoration(
          labelText: 'Contrase\u00F1a',
          prefixIcon: Icon(Icons.lock_outline_rounded),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'La contrase\u00F1a es obligatoria';
          }
          if (value.length < 6) {
            return 'Debe tener al menos 6 caracteres';
          }
          return null;
        },
        onChanged: (_) {
          auth.clearError();
          _animateLockAttention();
        },
      ),
      const SizedBox(height: 32),
      SizedBox(
        height: 56,
        child: ElevatedButton(
          onPressed: auth.isBusy ? null : () => _submit(auth),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: auth.isBusy
                ? const SizedBox(
                    key: ValueKey('loader'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Text(
                    'Sign In',
                    key: ValueKey('label'),
                  ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextButton.icon(
        onPressed: () {
          Navigator.of(context).pushNamed(RegisterScreen.routeName);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('\u00BFNo tienes cuenta? Reg\u00EDstrate'),
      ),
    ];

    if (auth.error != null) {
      children.addAll([
        const SizedBox(height: 12),
        Text(
          auth.error!,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.w600,
          ),
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildAnimatedLock() {
    final bool isSuccess = _lockMood == _LockMood.success;

    Color glowColor;
    switch (_lockMood) {
      case _LockMood.success:
        glowColor = Colors.greenAccent.shade400;
        break;
      case _LockMood.error:
        glowColor = Colors.redAccent.shade200;
        break;
      case _LockMood.typing:
        glowColor = Colors.cyanAccent.shade200;
        break;
      default:
        glowColor = Colors.white;
        break;
    }

    final double openness = (1 - _lockHideProgress).clamp(0.0, 1.0);

    return Hero(
      tag: 'app_logo',
      child: AnimatedScale(
        scale: isSuccess ? 1.08 : 1.0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        child: AnimatedSlide(
          offset: Offset(0, _lockHideProgress * 0.2),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOutCubic,
          child: AnimatedOpacity(
            opacity: 1 - (_lockHideProgress * 0.5),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOutCubic,
            child: AnimatedBuilder(
              animation: _lockTiltController,
              builder: (context, child) {
                final angle = math.sin(_lockTiltController.value * math.pi) * _lockTiltMagnitude;
                return Transform.rotate(
                  angle: angle,
                  child: child,
                );
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInBack,
                child: isSuccess
                    ? Container(
                        key: const ValueKey('lock-success'),
                        height: 120,
                        width: 120,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              glowColor.withValues(alpha: 0.4),
                              Colors.white.withValues(alpha: 0.08),
                            ],
                          ),
                          border: Border.all(
                            color: glowColor.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.black,
                          size: 46,
                        ),
                      )
                    : AnimatedEyeAvatar(
                        key: ValueKey(_lockMood),
                        openness: openness,
                        glowColor: glowColor,
                        size: 120,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(AuthProvider auth) async {
    final form = _formKey.currentState;
    if (form == null) {
      return;
    }

    if (!form.validate()) {
      setState(() {
        _autoValidate = true;
      });
      _triggerLockMotion(magnitude: 0.12, mood: _LockMood.error);
      _formShakeController.forward(from: 0);
      return;
    }

    setState(() {
      _lockMood = _LockMood.idle;
      _lockHideProgress = 0.0;
    });

    final success = await auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _lockMood = _LockMood.success;
        _lockHideProgress = 0.0;
      });
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushNamedAndRemoveUntil(
        HomeScreen.routeName,
        (route) => false,
      );
    } else if (auth.error != null) {
      _triggerLockMotion(magnitude: 0.16, mood: _LockMood.error);
      _formShakeController.forward(from: 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error!),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
      Future<void>.delayed(const Duration(milliseconds: 900), () {
        if (!mounted || _lockMood == _LockMood.success) {
          return;
        }
        setState(() {
          _lockMood = _LockMood.idle;
          _lockHideProgress = 0.0;
        });
      });
    }
  }

  void _animateLockAttention() {
    if (_lockMood == _LockMood.success) {
      return;
    }
    _triggerLockMotion(magnitude: 0.06, mood: _LockMood.typing);
  }

  void _triggerLockMotion({
    required double magnitude,
    required _LockMood mood,
  }) {
    setState(() {
      _lockMood = mood;
      _lockTiltMagnitude = magnitude;
      _lockHideProgress = switch (mood) {
        _LockMood.typing => 0.9,
        _LockMood.error => 0.6,
        _ => 0.0,
      };
    });
    _lockTiltController.forward(from: 0);
  }
}
