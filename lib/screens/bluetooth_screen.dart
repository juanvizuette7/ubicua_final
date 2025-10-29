import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

class BluetoothScreen extends StatefulWidget {
  const BluetoothScreen({super.key});

  @override
  State<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends State<BluetoothScreen> {
  late final TextEditingController _deviceController;

  @override
  void initState() {
    super.initState();
    final bluetooth = context.read<BluetoothProvider>();
    _deviceController = TextEditingController(text: bluetooth.deviceName);
  }

  @override
  void dispose() {
    _deviceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bluetooth = context.watch<BluetoothProvider>();
    final medication = context.watch<MedicationProvider>().selectedMedication;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Conexión ESP32',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 18),
          _ConnectionStatus(bluetooth: bluetooth),
          const SizedBox(height: 18),
          TextField(
            controller: _deviceController,
            decoration: InputDecoration(
              labelText: 'Nombre del dispositivo',
              suffixIcon: IconButton(
                tooltip: 'Guardar nombre',
                icon: const Icon(Icons.save_rounded),
                onPressed: () {
                  context.read<BluetoothProvider>().updateDeviceName(_deviceController.text);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Nombre configurado: ${_deviceController.text}'),
                    ),
                  );
                },
              ),
            ),
            onSubmitted: (value) {
              context.read<BluetoothProvider>().updateDeviceName(value);
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: bluetooth.isConnecting ? null : _handleConnect,
                  icon: const Icon(Icons.bluetooth_searching),
                  label: Text(bluetooth.isConnecting ? 'Conectando...' : 'Conectar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: bluetooth.isConnected
                      ? () => context.read<BluetoothProvider>().disconnect()
                      : null,
                  icon: const Icon(Icons.link_off),
                  label: const Text('Desconectar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Enviar estado',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Colors.white.withValues(alpha: 0.06),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const FaIcon(FontAwesomeIcons.paperPlane, color: Colors.white70),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          medication != null
                              ? 'Enviar ${medication.name} (${medication.level.label})'
                              : 'Selecciona un medicamento antes de enviar.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: bluetooth.isSending ? null : () => _handleSend(medication),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: bluetooth.isSending
                            ? const SizedBox(
                                key: ValueKey('sending'),
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  valueColor: AlwaysStoppedAnimation(Colors.white),
                                ),
                              )
                            : const Text(
                                'Enviar al ESP32',
                                key: ValueKey('send'),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (bluetooth.lastMessage != null)
                    Text(
                      bluetooth.lastMessage!,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Colors.white70),
                    ),
                  if (bluetooth.error != null)
                    Text(
                      bluetooth.error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleConnect() async {
    if (!await _ensureBluetoothPermissions()) {
      return;
    }
    if (!mounted) {
      return;
    }
    try {
      await context.read<BluetoothProvider>().connect();
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$error'),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
    }
  }

  Future<void> _handleSend(Medication? medication) async {
    if (!await _ensureBluetoothPermissions()) {
      return;
    }
    if (!mounted) {
      return;
    }
    if (medication == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Selecciona un medicamento antes de enviar.'),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
      return;
    }

    try {
      await context.read<BluetoothProvider>().sendMedication(medication);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Estado enviado: ${medication.name} (${medication.level.label})'),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo enviar: $error'),
          backgroundColor: Colors.redAccent.shade200,
        ),
      );
    }
  }

  Future<bool> _ensureBluetoothPermissions() async {
    final permissions = <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.bluetoothAdvertise,
    ];
    final List<Permission> optional = [
      Permission.bluetooth,
      Permission.locationWhenInUse,
    ];
    if (optional.isNotEmpty) {
      permissions.addAll(optional);
    }

    final toRequest = <Permission>[];
    for (final permission in permissions) {
      final status = await permission.status;
      if (!status.isGranted && !status.isLimited) {
        toRequest.add(permission);
      }
    }

    if (toRequest.isNotEmpty) {
      final results = await toRequest.request();
      final denied = results.entries.where(
        (entry) => !entry.value.isGranted && !entry.value.isLimited,
      );
      if (denied.isNotEmpty) {
        if (mounted) {
          final permanentlyDenied =
              denied.any((entry) => entry.value.isPermanentlyDenied);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Autoriza Bluetooth y localización para conectar con el ESP32.'),
              action: permanentlyDenied
                  ? SnackBarAction(
                      label: 'Configurar',
                      textColor: Colors.white,
                      onPressed: openAppSettings,
                    )
                  : null,
            ),
          );
        }
        return false;
      }
    }

    return true;
  }
}

class _ConnectionStatus extends StatelessWidget {
  const _ConnectionStatus({required this.bluetooth});

  final BluetoothProvider bluetooth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(
            bluetooth.isConnected ? Icons.check_circle : Icons.radio_button_unchecked,
            color: bluetooth.isConnected ? Colors.greenAccent : Colors.white38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bluetooth.isConnected ? 'Dispositivo conectado' : 'Sin conexión',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bluetooth.isConnected
                      ? 'Listo para enviar estados al ESP32.'
                      : 'Conéctate al módulo Bluetooth del ESP32 para enviar información.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
