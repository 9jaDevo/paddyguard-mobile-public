import 'package:image/image.dart' as img;

/// Share of pixels (0–1) whose colour is plant-like: yellow-green to
/// green hues, not grey, not too dark. Diseased leaves (yellowing, brown
/// spots) still score high; people, walls, black or blank camera views
/// score close to 0. Tuned on test images: leaves ≈ 0.37–0.41, non-leaves
/// ≤ 0.05 — see [ClassificationResult.minPlantFraction].
double plantFraction(img.Image image) {
  var plant = 0;
  var total = 0;
  for (final p in image) {
    total++;
    final r = p.r / p.maxChannelValue;
    final g = p.g / p.maxChannelValue;
    final b = p.b / p.maxChannelValue;
    final maxC = [r, g, b].reduce((a, c) => a > c ? a : c);
    final minC = [r, g, b].reduce((a, c) => a < c ? a : c);
    final delta = maxC - minC;
    final value = maxC;
    final saturation = maxC == 0 ? 0.0 : delta / maxC;
    if (delta == 0 || saturation < 0.18 || value < 0.15) continue;
    double hue;
    if (maxC == r) {
      hue = 60 * (((g - b) / delta) % 6);
    } else if (maxC == g) {
      hue = 60 * ((b - r) / delta + 2);
    } else {
      hue = 60 * ((r - g) / delta + 4);
    }
    if (hue >= 35 && hue <= 170) plant++;
  }
  return total == 0 ? 0 : plant / total;
}

/// Mean brightness (0–255) and sharpness (variance of the Laplacian of the
/// grey image) of the 224×224 model input. Used to warn about photos from
/// weak cameras: too dark, too bright or blurred. Calibrated on test images:
/// sharp photos > 200, heavily blurred < 20.
(double brightness, double sharpness) photoQuality(img.Image image) {
  final w = image.width, h = image.height;
  final grey = List<double>.filled(w * h, 0);
  var sum = 0.0;
  var i = 0;
  for (final p in image) {
    final g = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
    grey[i++] = g;
    sum += g;
  }
  var n = 0;
  var mean = 0.0, m2 = 0.0;
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final c = y * w + x;
      final lap = grey[c - 1] + grey[c + 1] + grey[c - w] + grey[c + w] - 4 * grey[c];
      n++;
      final d = lap - mean;
      mean += d / n;
      m2 += d * (lap - mean);
    }
  }
  return (sum / (w * h), n > 1 ? m2 / (n - 1) : 0.0);
}
