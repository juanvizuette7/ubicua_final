import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  static const _loggedInKey = 'auth_logged_in';
  static const _userNameKey = 'auth_user_name';
  static const _userEmailKey = 'auth_user_email';
  static const _userPasswordKey = 'auth_user_password';
  static const _userAvatarKey = 'auth_user_avatar';

  bool _initializing = true;
  bool _isLoggedIn = false;
  bool _isBusy = false;
  String? _displayName;
  String? _email;
  String? _error;
  String? _avatarPath;

  AuthProvider() {
    _bootstrap();
  }

  bool get isInitializing => _initializing;
  bool get isLoggedIn => _isLoggedIn;
  bool get isBusy => _isBusy;
  String? get error => _error;
  String get displayName => _displayName ?? 'Usuario';
  String? get email => _email;
  String? get avatarPath => _avatarPath;

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    _isLoggedIn = prefs.getBool(_loggedInKey) ?? false;
    _displayName = prefs.getString(_userNameKey);
    _email = prefs.getString(_userEmailKey);
    _avatarPath = prefs.getString(_userAvatarKey);
    _initializing = false;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    final prefs = await SharedPreferences.getInstance();
    final storedEmail = prefs.getString(_userEmailKey);
    final storedPassword = prefs.getString(_userPasswordKey);
    final storedName = prefs.getString(_userNameKey);

    await Future<void>.delayed(const Duration(milliseconds: 600));

    if (storedEmail == null || storedPassword == null) {
      _setError('No hay usuarios registrados. Crea una cuenta primero.');
      _setBusy(false);
      return false;
    }

    if (storedEmail.trim().toLowerCase() != email.trim().toLowerCase() ||
        storedPassword != password) {
      _setError('Credenciales inválidas. Verifica tu correo y contraseña.');
      _setBusy(false);
      return false;
    }

    await prefs.setBool(_loggedInKey, true);
    _displayName = storedName ?? 'Usuario';
    _email = storedEmail;
    _avatarPath = prefs.getString(_userAvatarKey);
    _isLoggedIn = true;
    _error = null;
    _setBusy(false);
    notifyListeners();
    return true;
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _setBusy(true);
    final prefs = await SharedPreferences.getInstance();

    await Future<void>.delayed(const Duration(milliseconds: 600));

    if (name.trim().isEmpty) {
      _setError('El nombre no puede estar vacío.');
      _setBusy(false);
      return false;
    }
    if (!_isValidEmail(email)) {
      _setError('Ingresa un correo válido.');
      _setBusy(false);
      return false;
    }
    if (password.length < 6) {
      _setError('La contraseña debe tener al menos 6 caracteres.');
      _setBusy(false);
      return false;
    }

    await prefs.setString(_userNameKey, name.trim());
    await prefs.setString(_userEmailKey, email.trim());
    await prefs.setString(_userPasswordKey, password);
    await prefs.remove(_userAvatarKey);
    await prefs.setBool(_loggedInKey, true);

    _displayName = name.trim();
    _email = email.trim();
    _isLoggedIn = true;
    _error = null;
    _avatarPath = null;
    _setBusy(false);
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_loggedInKey, false);
    _isLoggedIn = false;
    _error = null;
    notifyListeners();
  }

  Future<void> updateProfile({
    String? name,
    String? avatarPath,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    if (name != null && name.trim().isNotEmpty) {
      final normalized = name.trim();
      _displayName = normalized;
      await prefs.setString(_userNameKey, normalized);
    }

    if (avatarPath != null) {
      _avatarPath = avatarPath.isEmpty ? null : avatarPath;
      if (avatarPath.isEmpty) {
        await prefs.remove(_userAvatarKey);
      } else {
        await prefs.setString(_userAvatarKey, avatarPath);
      }
    }

    notifyListeners();
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  bool _isValidEmail(String value) {
    final emailPattern = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    return emailPattern.hasMatch(value.trim());
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }
}

enum StockLevel {
  available,
  low,
  out,
}

extension StockLevelX on StockLevel {
  int get code {
    switch (this) {
      case StockLevel.available:
        return 1;
      case StockLevel.low:
        return 2;
      case StockLevel.out:
        return 3;
    }
  }

  String get label {
    switch (this) {
      case StockLevel.available:
        return 'Disponible';
      case StockLevel.low:
        return 'Bajo stock';
      case StockLevel.out:
        return 'Agotado';
    }
  }

  Color get color {
    switch (this) {
      case StockLevel.available:
        return Colors.tealAccent.shade400;
      case StockLevel.low:
        return Colors.amberAccent.shade700;
      case StockLevel.out:
        return Colors.redAccent.shade200;
    }
  }
}

class Medication {
  const Medication({
    required this.name,
    required this.level,
  });

  final String name;
  final StockLevel level;

  Medication copyWith({
    String? name,
    StockLevel? level,
  }) {
    return Medication(
      name: name ?? this.name,
      level: level ?? this.level,
    );
  }
}

class MedicationProvider extends ChangeNotifier {
  MedicationProvider();

  final List<Medication> _medications = <Medication>[
    const Medication(name: 'Acetaminofén', level: StockLevel.available),
    const Medication(name: 'Ibuprofeno', level: StockLevel.low),
    const Medication(name: 'Amoxicilina', level: StockLevel.out),
  ];

  Medication? _selected;
  String _query = '';
  String? _lastQrPayload;

  List<Medication> get medications => List<Medication>.unmodifiable(_medications);

  List<Medication> get filteredMedications {
    if (_query.isEmpty) {
      return medications;
    }
    final normalizedQuery = _query.toLowerCase();
    return medications
        .where((med) => med.name.toLowerCase().contains(normalizedQuery))
        .toList();
  }

  Medication? get selectedMedication => _selected;
  String get query => _query;
  String? get lastQrPayload => _lastQrPayload;

  void updateSearch(String value) {
    _query = value;
    notifyListeners();
  }

  void selectMedication(Medication medication) {
    _selected = medication;
    notifyListeners();
  }

  void applyQrPayload(String rawPayload) {
    _lastQrPayload = rawPayload;
    final trimmed = rawPayload.trim();

    if (trimmed.isEmpty) {
      notifyListeners();
      return;
    }

    Medication? matchedMedication;
    StockLevel? newLevel;

    if (trimmed.contains('{') && trimmed.contains('}')) {
      try {
        final decoded = jsonDecode(trimmed) as Map<String, dynamic>;
        final name = decoded['name'] as String?;
        final code = decoded['code'] is int
            ? decoded['code'] as int
            : int.tryParse('${decoded['code']}');
        matchedMedication = _matchMedicationByName(name);
        newLevel = _levelFromCode(code);
      } catch (_) {
        // Ignore malformed JSON.
      }
    }

    if (matchedMedication == null && trimmed.contains(RegExp(r'[|;,:]'))) {
      final parts = trimmed.split(RegExp(r'[|;,:]')).map((s) => s.trim()).toList();
      if (parts.length >= 2) {
        matchedMedication = _matchMedicationByName(parts.first);
        newLevel = _levelFromCode(int.tryParse(parts[1]));
      }
    }

    matchedMedication ??= _matchMedicationByName(trimmed);

    if (matchedMedication != null) {
      if (newLevel != null) {
        final updated = matchedMedication.copyWith(level: newLevel);
        final index = _medications.indexWhere(
          (med) => med.name.toLowerCase() == updated.name.toLowerCase(),
        );
        if (index >= 0) {
          _medications[index] = updated;
          matchedMedication = updated;
        }
      }
      selectMedication(matchedMedication);
    } else if (newLevel != null && _selected != null) {
      final currentIndex = _medications.indexOf(_selected!);
      final updated = _selected!.copyWith(level: newLevel);
      _medications[currentIndex] = updated;
      selectMedication(updated);
    } else {
      notifyListeners();
    }
  }

  Medication? _matchMedicationByName(String? name) {
    if (name == null) {
      return null;
    }
    final normalized = name.trim().toLowerCase();
    for (final medication in medications) {
      if (medication.name.toLowerCase() == normalized) {
        return medication;
      }
    }
    for (final medication in medications) {
      if (medication.name.toLowerCase().contains(normalized)) {
        return medication;
      }
    }
    return null;
  }

  StockLevel? _levelFromCode(int? code) {
    switch (code) {
      case 1:
        return StockLevel.available;
      case 2:
        return StockLevel.low;
      case 3:
        return StockLevel.out;
      default:
        return null;
    }
  }
}

class BluetoothProvider extends ChangeNotifier {
  BluetoothProvider();

  static final Guid medicationServiceUuid =
      Guid('0000FFE0-0000-1000-8000-00805F9B34FB');
  static final Guid medicationCharacteristicUuid =
      Guid('0000FFE1-0000-1000-8000-00805F9B34FB');

  String _deviceName = 'ESP32-MED';
  BluetoothDevice? _device;
  BluetoothCharacteristic? _txCharacteristic;
  bool _isConnecting = false;
  bool _isConnected = false;
  bool _isSending = false;
  String? _lastMessage;
  String? _error;

  String get deviceName => _deviceName;
  bool get isConnecting => _isConnecting;
  bool get isConnected => _isConnected;
  bool get isSending => _isSending;
  String? get lastMessage => _lastMessage;
  String? get error => _error;

  void updateDeviceName(String name) {
    _deviceName = name.trim();
    notifyListeners();
  }

  Future<void> connect() async {
    if (_isConnecting) {
      return;
    }
    _setConnecting(true);
    _setError(null);
    try {
      _device = await _findDeviceByName(_deviceName);
      if (_device == null) {
        throw Exception(
          'No se encontró el dispositivo $_deviceName. Verifica que esté encendido y en modo visible.',
        );
      }
      try {
        await _device!.connect(autoConnect: false);
      } catch (_) {
        // Device might already be connected; ignore.
      }

      final services = await _device!.discoverServices();
      for (final service in services) {
        if (service.uuid == medicationServiceUuid) {
          for (final characteristic in service.characteristics) {
            if (characteristic.uuid == medicationCharacteristicUuid &&
                characteristic.properties.write) {
              _txCharacteristic = characteristic;
              break;
            }
          }
        }
      }

      if (_txCharacteristic == null) {
        throw Exception(
          'No se encontró una característica de escritura en el servicio esperado.',
        );
      }

      _isConnected = true;
    } catch (error) {
      _isConnected = false;
      _setError(error.toString());
      rethrow;
    } finally {
      _setConnecting(false);
    }
  }

  Future<void> disconnect() async {
    if (_device != null) {
      try {
        await _device!.disconnect();
      } catch (_) {
        // Ignore disconnect errors.
      }
    }
    _device = null;
    _txCharacteristic = null;
    _isConnected = false;
    notifyListeners();
  }

  Future<void> sendMedication(Medication medication) async {
    _setError(null);
    if (_txCharacteristic == null || _device == null) {
      await connect();
    }

    if (_txCharacteristic == null) {
      throw Exception('No se pudo preparar la conexión Bluetooth.');
    }

    _isSending = true;
    notifyListeners();

    try {
      final payload = '${medication.name}|${medication.level.code}';
      final bytes = utf8.encode('$payload\n');
      await _txCharacteristic!.write(bytes, withoutResponse: true);
      _lastMessage =
          'Último envío: ${medication.name} (${medication.level.label})';
    } catch (error) {
      _setError('Error al enviar: $error');
      rethrow;
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<BluetoothDevice?> _findDeviceByName(String expectedName) async {
    final normalizedName = expectedName.trim();
    if (normalizedName.isEmpty) {
      return null;
    }

    final connectedDevices = FlutterBluePlus.connectedDevices;
    for (final device in connectedDevices) {
      final candidate = _preferredDeviceName(
        device.platformName,
        '',
        device.remoteId.str,
      );
      if (_matchesDeviceName(candidate, normalizedName)) {
        return device;
      }
    }

    final completer = Completer<BluetoothDevice?>();
    late StreamSubscription<List<ScanResult>> subscription;

    subscription = FlutterBluePlus.scanResults.listen((results) {
      for (final result in results) {
        final candidateName = _preferredDeviceName(
          result.device.platformName,
          result.advertisementData.advName,
          result.device.remoteId.str,
        );
        if (_matchesDeviceName(candidateName, normalizedName) &&
            !completer.isCompleted) {
          completer.complete(result.device);
          break;
        }
      }
    });

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 5),
      androidUsesFineLocation: false,
    );

    BluetoothDevice? device;
    try {
      device = await completer.future.timeout(const Duration(seconds: 6));
    } on TimeoutException {
      device = null;
    } finally {
      await FlutterBluePlus.stopScan();
      await subscription.cancel();
    }

    return device;
  }

  void _setConnecting(bool value) {
    _isConnecting = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _error = message;
    notifyListeners();
  }

  bool _matchesDeviceName(String candidate, String expected) {
    return candidate.trim().toLowerCase() == expected.toLowerCase();
  }

  String _preferredDeviceName(
    String platformName,
    String advertisementName, [
    String? remoteId,
  ]) {
    if (advertisementName.trim().isNotEmpty) {
      return advertisementName.trim();
    }
    if (platformName.trim().isNotEmpty) {
      return platformName.trim();
    }
    return remoteId?.trim() ?? '';
  }
}
