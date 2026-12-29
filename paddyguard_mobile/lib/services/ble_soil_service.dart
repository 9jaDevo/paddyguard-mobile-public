import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/soil_reading.dart';

enum SoilSensorState {
  idle,
  bluetoothOff,
  scanning,
  notFound,
  connecting,
  connected,
  error,
}

/// Talks to the PaddyGuard ESP32 soil module over Bluetooth Low Energy.
///
/// These UUIDs MUST match the ESP32 firmware.
/// The ESP32 advertises [serviceUuid] and sends a JSON reading
/// (see [SoilReading]) as a notification on [readingCharUuid]
/// every few seconds.
class BleSoilService extends ChangeNotifier {
  static final Guid serviceUuid = Guid('7a1f0001-5b6e-4c4f-9d2a-5061646479a1');
  static final Guid readingCharUuid = Guid('7a1f0002-5b6e-4c4f-9d2a-5061646479a1');

  SoilSensorState _state = SoilSensorState.idle;
  SoilReading? _latest;
  String? _errorMessage;
  BluetoothDevice? _device;
  StreamSubscription<List<int>>? _valueSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;

  SoilSensorState get state => _state;
  SoilReading? get latest => _latest;
  String? get errorMessage => _errorMessage;

  void _set(SoilSensorState s, {String? error}) {
    _state = s;
    _errorMessage = error;
    notifyListeners();
  }

  Future<void> connect() async {
    if (_state == SoilSensorState.scanning ||
        _state == SoilSensorState.connecting ||
        _state == SoilSensorState.connected) {
      return;
    }

    try {
      if (await FlutterBluePlus.isSupported == false) {
        _set(SoilSensorState.error, error: 'Bluetooth LE not supported');
        return;
      }

      final adapter = await FlutterBluePlus.adapterState
          .where((s) => s != BluetoothAdapterState.unknown)
          .first;
      if (adapter != BluetoothAdapterState.on) {
        _set(SoilSensorState.bluetoothOff);
        return;
      }

      // 1. Scan only for our service UUID.
      _set(SoilSensorState.scanning);
      final found = Completer<BluetoothDevice?>();
      final scanSub = FlutterBluePlus.onScanResults.listen((results) {
        if (results.isNotEmpty && !found.isCompleted) {
          found.complete(results.first.device);
          FlutterBluePlus.stopScan();
        }
      });
      await FlutterBluePlus.startScan(
        withServices: [serviceUuid],
        timeout: const Duration(seconds: 12),
      );
      await FlutterBluePlus.isScanning.where((v) => v == false).first;
      await scanSub.cancel();
      if (!found.isCompleted) found.complete(null);

      final device = await found.future;
      if (device == null) {
        _set(SoilSensorState.notFound);
        return;
      }

      // 2. Connect. flutter_blue_plus: free licence tier for non-profit/educational use.
      _set(SoilSensorState.connecting);
      _device = device;
      await device.connect(license: License.nonprofit, timeout: const Duration(seconds: 15));

      _connSub = device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected &&
            _state == SoilSensorState.connected) {
          _cleanup();
          _set(SoilSensorState.idle);
        }
      });

      // 3. Find the reading characteristic and subscribe.
      final services = await device.discoverServices();
      final service = services.firstWhere((s) => s.uuid == serviceUuid);
      final chr = service.characteristics
          .firstWhere((c) => c.uuid == readingCharUuid);

      _valueSub = chr.onValueReceived.listen((bytes) {
        final reading = SoilReading.tryParse(bytes);
        if (reading != null) {
          _latest = reading;
          notifyListeners();
        }
      });
      device.cancelWhenDisconnected(_valueSub!);
      await chr.setNotifyValue(true);

      _set(SoilSensorState.connected);
    } catch (e) {
      await _device?.disconnect();
      _cleanup();
      _set(SoilSensorState.error, error: e.toString());
    }
  }

  /// Debug builds only: fake a reading so the soil screen can be
  /// developed on the emulator, which has no Bluetooth.
  void useDemoReading() {
    assert(kDebugMode);
    _latest = SoilReading(
      moisturePercent: 48,
      ph: 5.6,
      temperatureC: 31.5,
      humidityPercent: 72,
      receivedAt: DateTime.now(),
    );
    notifyListeners();
  }

  Future<void> disconnect() async {
    await _device?.disconnect();
    _cleanup();
    _set(SoilSensorState.idle);
  }

  void _cleanup() {
    _valueSub?.cancel();
    _connSub?.cancel();
    _valueSub = null;
    _connSub = null;
    _device = null;
  }

  @override
  void dispose() {
    _device?.disconnect();
    _cleanup();
    super.dispose();
  }
}
