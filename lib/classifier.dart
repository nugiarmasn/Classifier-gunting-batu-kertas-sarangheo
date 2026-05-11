import 'dart:io';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class Classifier {
  Interpreter? _interpreter;
  List<String> _labels = [];

  static const int inputSize = 224;

  Future<void> loadModel() async {
    try {
      _interpreter = await Interpreter.fromAsset('assets/ml/model.tflite');
      print('✅ Model loaded');

      final labelsData = await rootBundle.loadString('assets/ml/labels.txt');
      _labels = labelsData
          .split('\n')
          .map((label) => label.trim())
          .map((label) => label.replaceAll(RegExp(r'^\d+\s*'), ''))
          .where((label) => label.isNotEmpty)
          .toList();

      print('✅ Labels loaded: $_labels');
    } catch (e) {
      print('❌ Error loading model: $e');
    }
  }

  Future<Map<String, dynamic>> classifyImage(String imagePath) async {
    try {
      if (_interpreter == null) {
        print('❌ Interpreter is null!');
        return {'label': 'Model Error', 'confidence': 0.0, 'all_probabilities': {}};
      }

      // Baca gambar
      final imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        print('❌ Image file not found: $imagePath');
        return {'label': 'File Error', 'confidence': 0.0, 'all_probabilities': {}};
      }

      final imageBytes = await imageFile.readAsBytes();
      final originalImage = img.decodeImage(imageBytes);
      if (originalImage == null) {
        print('❌ Failed to decode image');
        return {'label': 'Decode Error', 'confidence': 0.0, 'all_probabilities': {}};
      }

      final resizedImage = img.copyResize(
        originalImage,
        width: inputSize,
        height: inputSize,
      );

      // Cek shape input/output model
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      print('📐 Input shape: $inputShape');
      print('📐 Output shape: $outputShape');

      // Buat input tensor [1, 224, 224, 3]
      final inputTensor = List.generate(
        1,
            (_) => List.generate(
          inputSize,
              (y) => List.generate(
            inputSize,
                (x) {
              final pixel = resizedImage.getPixel(x, y);
              return [
                pixel.r / 255.0,
                pixel.g / 255.0,
                pixel.b / 255.0,
              ];
            },
          ),
        ),
      );

      // Output tensor
      final output = List.generate(
        1,
            (_) => List.filled(outputShape[1], 0.0),
      );

      // Jalankan model
      _interpreter!.run(inputTensor, output);
      print('✅ Inference done: ${output[0]}');

      final probabilities = output[0] as List<double>;

      // Cari index tertinggi
      int maxIndex = 0;
      double maxProb = 0.0;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }

      final label = maxIndex < _labels.length ? _labels[maxIndex] : 'Unknown';
      print('🎯 Result: $label ($maxProb)');

      return {
        'label': label,
        'confidence': maxProb,
        'all_probabilities': {
          for (int i = 0; i < _labels.length; i++)
            _labels[i]: probabilities[i]
        },
      };
    } catch (e, stackTrace) {
      print('❌ Classification error: $e');
      print('📋 StackTrace: $stackTrace');
      return {'label': 'Error', 'confidence': 0.0, 'all_probabilities': {}};
    }
  }

  void dispose() {
    _interpreter?.close();
  }
}