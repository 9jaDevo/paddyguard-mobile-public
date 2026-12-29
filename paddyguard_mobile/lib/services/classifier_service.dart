import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/classification_result.dart';
import 'leaf_check.dart';

/// Thrown when assets/models/model.tflite has not been added yet.
class ModelNotAvailableException implements Exception {}

/// On-device crop disease classifier (EfficientNet-B0, TensorFlow Lite).
///
/// Model contract (must match the Colab training notebook):
///  * input  : float32 [1, 224, 224, 3], RGB, pixel values 0–255
///             (Keras EfficientNet includes its own rescaling layer)
///  * output : float32 [1, N] softmax probabilities
///  * labels : assets/models/labels.txt, one label per line, in the same
///             order as the training classes
/// Export with float16 weight quantisation: inputs/outputs stay float32.
class ClassifierService {
  static const modelAsset = 'assets/models/model.tflite';
  static const labelsAsset = 'assets/models/labels.txt';
  static const inputSize = 224;

  Interpreter? _interpreter;
  IsolateInterpreter? _isolateInterpreter;
  List<String> _labels = const [];

  bool get isLoaded => _interpreter != null;

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;

    try {
      await rootBundle.load(modelAsset);
    } catch (_) {
      throw ModelNotAvailableException();
    }

    final options = InterpreterOptions()..threads = 4;
    final interpreter = await Interpreter.fromAsset(modelAsset, options: options);

    final inputTensor = interpreter.getInputTensor(0);
    final outputTensor = interpreter.getOutputTensor(0);
    if (inputTensor.type != TensorType.float32 ||
        outputTensor.type != TensorType.float32) {
      interpreter.close();
      throw StateError(
        'Model must have float32 input/output '
        '(got ${inputTensor.type} / ${outputTensor.type}). '
        'Export with float16 quantisation, not full int8.',
      );
    }

    _labels = (await rootBundle.loadString(labelsAsset))
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final classCount = outputTensor.shape.last;
    if (classCount != _labels.length) {
      interpreter.close();
      throw StateError(
        'labels.txt has ${_labels.length} labels but the model outputs '
        '$classCount classes.',
      );
    }

    _interpreter = interpreter;
    _isolateInterpreter =
        await IsolateInterpreter.create(address: interpreter.address);
  }

  /// Classifies the leaf photo at [imagePath].
  Future<ClassificationResult> classify(String imagePath) async {
    await _ensureLoaded();

    final bytes = await File(imagePath).readAsBytes();
    // Decode/resize off the UI thread so the screen doesn't freeze.
    final (pixels, plant, brightness, sharpness) =
        await compute(_preprocess, bytes);

    final input = pixels.reshape([1, inputSize, inputSize, 3]);
    final output = List.filled(_labels.length, 0.0).reshape([1, _labels.length]);

    final stopwatch = Stopwatch()..start();
    await _isolateInterpreter!.run(input, output);
    stopwatch.stop();

    final probabilities = (output.first as List).cast<double>();
    final predictions = [
      for (var i = 0; i < _labels.length; i++)
        Prediction(_labels[i], probabilities[i]),
    ]..sort((a, b) => b.confidence.compareTo(a.confidence));

    return ClassificationResult(predictions, stopwatch.elapsed,
        plantFraction: plant, brightness: brightness, sharpness: sharpness);
  }

  void dispose() {
    _isolateInterpreter?.close();
    _interpreter?.close();
  }
}

/// Biggest photo accepted: 50 MP covers every phone camera.
const _maxPixels = 50 * 1000 * 1000;
const _maxFileBytes = 40 * 1024 * 1024;

/// Runs in a background isolate: decode → fix rotation → centre-crop
/// to a square → resize to 224×224 → float32 RGB (0–255), plus the share
/// of leaf-coloured pixels for the "is this a leaf?" check.
(Float32List, double, double, double) _preprocess(Uint8List bytes) {
  // Security: check the size in the file header before decoding, so a
  // crafted image ("decompression bomb") cannot use up the phone's memory.
  // Photos are only ever decoded as pixels: nothing inside an image (for
  // example a QR code) is read as text, links or code.
  if (bytes.length > _maxFileBytes) {
    throw const FormatException('Image file too large');
  }
  final info = img.findDecoderForData(bytes)?.startDecode(bytes);
  if (info == null) throw const FormatException('Unsupported image');
  if (info.width * info.height > _maxPixels) {
    throw const FormatException('Image too large');
  }
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported image');

  final oriented = img.bakeOrientation(decoded);
  final side = oriented.width < oriented.height ? oriented.width : oriented.height;
  final cropped = img.copyCrop(
    oriented,
    x: (oriented.width - side) ~/ 2,
    y: (oriented.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final resized = img.copyResize(
    cropped,
    width: ClassifierService.inputSize,
    height: ClassifierService.inputSize,
    interpolation: img.Interpolation.linear,
  );

  final out = Float32List(ClassifierService.inputSize * ClassifierService.inputSize * 3);
  var i = 0;
  for (final pixel in resized) {
    out[i++] = pixel.r.toDouble();
    out[i++] = pixel.g.toDouble();
    out[i++] = pixel.b.toDouble();
  }
  final (brightness, sharpness) = photoQuality(resized);
  return (out, plantFraction(resized), brightness, sharpness);
}
