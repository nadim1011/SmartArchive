import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:path_provider/path_provider.dart';

class ImageEditScreen extends StatefulWidget {
  final File imageFile;

  const ImageEditScreen({super.key, required this.imageFile});

  @override
  State<ImageEditScreen> createState() => _ImageEditScreenState();
}

class _ImageEditScreenState extends State<ImageEditScreen> {
  double _brightness = 0;
  double _contrast = 1;
  double _saturation = 1;
  double _sharpness = 0;

  bool _isProcessing = false;

  List<double> _calculateColorMatrix() {
    double b = _brightness * 255;
    double c = _contrast;
    double s = _saturation;

    double t = (1.0 - c) / 2.0 * 255;
    List<double> contrastMatrix = [
      c, 0, 0, 0, t,
      0, c, 0, 0, t,
      0, 0, c, 0, t,
      0, 0, 0, 1, 0,
    ];

    contrastMatrix[4] += b;
    contrastMatrix[9] += b;
    contrastMatrix[14] += b;

    double invSat = 1.0 - s;
    double rWeight = 0.213 * invSat;
    double gWeight = 0.715 * invSat;
    double bWeight = 0.072 * invSat;

    return [
      (rWeight + s) * c, gWeight * c, bWeight * c, 0, (rWeight + s) * t + gWeight * t + bWeight * t + (rWeight + s) * b + gWeight * b + bWeight * b,
      rWeight * c, (gWeight + s) * c, bWeight * c, 0, rWeight * t + (gWeight + s) * t + bWeight * t + rWeight * b + (gWeight + s) * b + bWeight * b,
      rWeight * c, gWeight * c, (bWeight + s) * c, 0, rWeight * t + gWeight * t + (bWeight + s) * t + rWeight * b + gWeight * b + (bWeight + s) * b,
      0, 0, 0, 1, 0,
    ];
  }

  Future<void> _applyAndSave() async {
    setState(() => _isProcessing = true);
    try {
      final bytes = await widget.imageFile.readAsBytes();
      img.Image? image = img.decodeImage(bytes);
      if (image != null) {
        if (_brightness != 0 || _contrast != 1 || _saturation != 1) {
          image = img.adjustColor(image, brightness: _brightness, contrast: _contrast, saturation: _saturation);
        }
        if (_sharpness > 0) {
          double s = _sharpness;
          image = img.convolution(image, filter: [0, -s, 0, -s, 1 + 4 * s, -s, 0, -s, 0]);
        }
        final tempDir = await getTemporaryDirectory();
        final path = "${tempDir.path}/edited_${DateTime.now().millisecondsSinceEpoch}.jpg";
        final editedFile = File(path);
        await editedFile.writeAsBytes(img.encodeJpg(image));
        if (mounted) Navigator.pop(context, editedFile);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Enhance Document", style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(icon: const Icon(LucideIcons.x), onPressed: () => Navigator.pop(context)),
        actions: [
          if (!_isProcessing)
            IconButton(icon: const Icon(LucideIcons.check), onPressed: _applyAndSave),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _isProcessing
                  ? const CircularProgressIndicator(color: Color(0xFF6366F1))
                  : ColorFiltered(
                      colorFilter: ColorFilter.matrix(_calculateColorMatrix()),
                      child: Image.file(widget.imageFile),
                    ),
            ),
          ),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(color: Color(0xFF111827), borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSlider("Brightness", _brightness, -0.5, 0.5, (val) => setState(() => _brightness = val)),
          _buildSlider("Contrast", _contrast, 0.5, 1.5, (val) => setState(() => _contrast = val)),
          _buildSlider("Saturation", _saturation, 0, 2, (val) => setState(() => _saturation = val)),
          _buildSlider("Sharpness", _sharpness, 0, 1, (val) => setState(() => _sharpness = val)),
        ],
      ),
    );
  }

  Widget _buildSlider(String label, double value, double min, double max, ValueChanged<double> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 13)),
              Text(value.toStringAsFixed(2), style: const TextStyle(color: Color(0xFF6366F1), fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
          Slider(
            value: value, min: min, max: max,
            activeColor: const Color(0xFF6366F1),
            inactiveColor: Colors.white.withOpacity(0.05),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
