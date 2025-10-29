import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';

import 'home_screen.dart';
import 'state/app_state.dart';
import 'widgets/animated_eye.dart';
import 'widgets/animated_feedback.dart';

enum _EyeMood { idle, watching, success, error }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  static const routeName = '/register';

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late final AnimationController _formShakeController;
  late final AnimationController _emailShakeController;
  late final AnimationController _passwordShakeController;
  late final Animation<double> _formShakeAnimation;
  late final Animation<double> _emailShakeAnimation;
  late final Animation<double> _passwordShakeAnimation;
  late final AnimationController _eyeBlinkController;

  bool _autoValidate = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  double _passwordStrength = 0;
  String _strengthLabel = 'D\u00E9bil';
  Color _strengthColor = Colors.redAccent.shade200;
  double _eyeBlinkStrength = 0;
  _EyeMood _eyeMood = _EyeMood.idle;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _formShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _formShakeAnimation = CurvedAnimation(
      parent: _formShakeController,
      curve: Curves.elasticInOut,
    );
    _emailShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _emailShakeAnimation = CurvedAnimation(
      parent: _emailShakeController,
      curve: Curves.easeOut,
    );
    _passwordShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _passwordShakeAnimation = CurvedAnimation(
      parent: _passwordShakeController,
      curve: Curves.easeOut,
    );
    _eyeBlinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _formShakeController.dispose();
    _emailShakeController.dispose();
    _passwordShakeController.dispose();
    _eyeBlinkController.dispose();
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
                Color(0xFF1E2761),
                Color(0xFF40306D),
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
                  _buildAnimatedEye(),
                  const SizedBox(height: 18),
                  Text(
                    'Crear una cuenta',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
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
        controller: _nameController,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Nombre completo',
          prefixIcon: Icon(Icons.person_outline),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'El nombre es obligatorio';
          }
          if (value.trim().length < 3) {
            return 'Ingresa al menos 3 caracteres';
          }
          return null;
        },
        onChanged: (_) => _clearInlineError(auth),
      ),
      const SizedBox(height: 20),
      ShakeTransition(
        animation: _emailShakeAnimation,
        magnitude: 8,
        child: TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
          labelText: 'Correo electr\u00F3nico o tel\u00E9fono',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Este campo es obligatorio';
            }
            final emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
            if (!emailRegex.hasMatch(value.trim())) {
            return 'Ingresa un correo v\u00E1lido';
            }
            return null;
          },
          onChanged: (_) {
            _clearInlineError(auth);
            _blinkEye(0.8);
          },
        ),
      ),
      const SizedBox(height: 20),
      ShakeTransition(
        animation: _passwordShakeAnimation,
        magnitude: 10,
        child: TextFormField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          decoration: InputDecoration(
          labelText: 'Contrase\u00F1a',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_rounded : Icons.visibility_off_rounded,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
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
          onChanged: (value) {
            _clearInlineError(auth);
            _updatePasswordStrength(value);
            _blinkEye(1.0);
          },
        ),
      ),
      const SizedBox(height: 16),
      _buildPasswordStrengthMeter(),
      const SizedBox(height: 20),
      TextFormField(
        controller: _confirmController,
        obscureText: _obscureConfirm,
        decoration: InputDecoration(
          labelText: 'Confirmar contrase\u00F1a',
          prefixIcon: const Icon(Icons.verified_user_outlined),
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirm ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            ),
            onPressed: () {
              setState(() => _obscureConfirm = !_obscureConfirm);
            },
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Confirma tu contrase\u00F1a';
          }
          if (value != _passwordController.text) {
            return 'Las contrase\u00F1as no coinciden';
          }
          return null;
        },
        onChanged: (_) => _clearInlineError(auth),
      ),
      AnimatedOpacity(
        opacity: _inlineError == null ? 0 : 1,
        duration: const Duration(milliseconds: 300),
        child: _inlineError == null
            ? const SizedBox.shrink()
            : Container(
                margin: const EdgeInsets.only(top: 16),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _inlineError!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
                    'Sign Up',
                    key: ValueKey('label'),
                  ),
          ),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildAnimatedEye() {
    final bool isSuccess = _eyeMood == _EyeMood.success;

    Color accentColor;
    switch (_eyeMood) {
      case _EyeMood.success:
        accentColor = Colors.greenAccent.shade400;
        break;
      case _EyeMood.error:
        accentColor = Colors.redAccent.shade200;
        break;
      case _EyeMood.watching:
        accentColor = Colors.amberAccent.shade200;
        break;
      default:
        accentColor = Colors.white;
        break;
    }

    return Hero(
      tag: 'app_logo',
      child: AnimatedScale(
        scale: isSuccess ? 1.06 : 1.0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        child: AnimatedBuilder(
          animation: _eyeBlinkController,
          builder: (context, child) {
            final blinkValue = math.sin(_eyeBlinkController.value * math.pi) * _eyeBlinkStrength;
            final openness = (1 - blinkValue).clamp(0.0, 1.0);
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeInBack,
              child: isSuccess
                  ? Container(
                      key: const ValueKey('eye-success'),
                      height: 120,
                      width: 120,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accentColor.withValues(alpha: 0.4),
                            Colors.white.withValues(alpha: 0.08),
                          ],
                        ),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.5),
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
                      key: ValueKey(_eyeMood),
                      openness: openness,
                      glowColor: accentColor,
                      size: 120,
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPasswordStrengthMeter() {
    return AnimatedOpacity(
      opacity: _passwordStrength > 0 ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FontAwesomeIcons.shieldHalved,
                color: _strengthColor,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'Seguridad: $_strengthLabel',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: _strengthColor.withValues(alpha: 0.9)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 8,
              color: Colors.white.withValues(alpha: 0.08),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double rawStrength = _passwordStrength.clamp(0.0, 1.0).toDouble();
                  final double safeStrength = _passwordStrength <= 0.05 ? 0.08 : rawStrength;
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                      width: constraints.maxWidth * safeStrength,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _strengthColor.withValues(alpha: 0.6),
                            _strengthColor,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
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
      _triggerErrorFeedback(auth, showSnackBar: false);
      return;
    }

    setState(() {
      _inlineError = null;
      _eyeMood = _EyeMood.idle;
      _eyeBlinkStrength = 0.0;
    });

    final success = await auth.signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) {
      return;
    }

    if (success) {
      setState(() {
        _eyeMood = _EyeMood.success;
        _eyeBlinkStrength = 0.0;
      });
      await Future<void>.delayed(const Duration(milliseconds: 580));
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushNamedAndRemoveUntil(
        HomeScreen.routeName,
        (route) => false,
      );
    } else {
      _inlineError = auth.error;
      _triggerErrorFeedback(auth);
    }
  }

  void _updatePasswordStrength(String value) {
    double score = 0;
    if (value.length >= 6) score += 0.25;
    if (value.length >= 10) score += 0.15;
    if (value.length >= 14) score += 0.1;
    if (RegExp(r'[A-Z]').hasMatch(value)) score += 0.15;
    if (RegExp(r'\d').hasMatch(value)) score += 0.2;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(value)) score += 0.15;
    score = score.clamp(0.0, 1.0).toDouble();

    setState(() {
      _passwordStrength = score;
      if (score < 0.34) {
        _strengthLabel = 'D\u00E9bil';
        _strengthColor = Colors.redAccent.shade200;
      } else if (score < 0.67) {
        _strengthLabel = 'Media';
        _strengthColor = Colors.amberAccent.shade200;
      } else {
        _strengthLabel = 'Fuerte';
        _strengthColor = Colors.lightGreenAccent.shade400;
      }
    });
  }

  void _clearInlineError(AuthProvider auth) {
    auth.clearError();
    if (_inlineError != null) {
      setState(() => _inlineError = null);
    }
  }

  void _blinkEye(double intensity) {
    if (_eyeMood == _EyeMood.success) {
      return;
    }
    setState(() {
      _eyeMood = _EyeMood.watching;
      _eyeBlinkStrength = intensity.clamp(0.0, 1.0);
    });
    _eyeBlinkController.forward(from: 0);
  }

  void _triggerErrorFeedback(AuthProvider auth, {bool showSnackBar = true}) {
    setState(() {
      _eyeMood = _EyeMood.error;
      _eyeBlinkStrength = 1.0;
    });
    _eyeBlinkController.forward(from: 0);
    _formShakeController.forward(from: 0);
    _emailShakeController.forward(from: 0);
    _passwordShakeController.forward(from: 0);

    if (showSnackBar && auth.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error!),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
    }

    Future<void>.delayed(const Duration(milliseconds: 800), () {
      if (!mounted || _eyeMood == _EyeMood.success) {
        return;
      }
      setState(() {
        _eyeMood = _EyeMood.idle;
        _eyeBlinkStrength = 0.0;
      });
    });
  }
}
