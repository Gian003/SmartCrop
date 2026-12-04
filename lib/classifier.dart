import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'labels.dart';

class Prediction {
  const Prediction(this.label, this.confidence);

  final String label;
  final double confidence; // 0.0 to 1.0
}

class Classifier {
  Classifier(this.interpreter);

  final Interpreter interpreter;

  static Future<Classifier> load() async {
    return Classifier(
      await Interpreter.fromAsset('assets/plant_disease.tflite'),
    );
  }

  Future<Prediction> classify(Uint8List photo) async {
    // compute() works in the background so the screen doesn't freeze.
    final input = await compute(preprocess, photo);

    // An empty list with 38 slots, which the model fills with scores.
    final output = [List<double>.filled(labels.length, 0)];
    interpreter.run(input, output);

    // Find the position of the highest score.
    final scores = output[0];
    var best = 0;
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    return Prediction(labels[best], scores[best]);
  }
}

// Turns a photo into the numbers the model expects.
List<List<List<List<double>>>> preprocess(Uint8List photo) {
  final decoded = img.decodeImage(photo);
  if (decoded == null) throw Exception('Could not read this image.');

  final upright = img.bakeOrientation(decoded); // fix sideways photos
  final small = img.copyResizeCropSquare(
    upright,
    size: 224,
    interpolation: img.Interpolation.linear,
  );

  return [
    List.generate(224, (y) {
      return List.generate(224, (x) {
        final pixel = small.getPixel(x, y);
        // Colors are 0-255, but the model was trained on 0-1.
        return [pixel.r / 255, pixel.g / 255, pixel.b / 255];
      });
    }),
  ];
}