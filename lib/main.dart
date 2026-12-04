import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'classifier.dart';
import 'labels.dart';

void main() => runApp(const SmartCropApp());

class SmartCropApp extends StatelessWidget {
  const SmartCropApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartCrop',
      debugShowCheckedModeBanner: false, // hides the DEBUG ribbon
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        scaffoldBackgroundColor: const Color(0xFFF4F8F1),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Future<Classifier> classifier = Classifier.load();

  Uint8List? photo;
  Prediction? result;
  String? error;
  bool busy = false;

  Future<void> scan(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
      );
      if (file == null) return; // the user cancelled

      final bytes = await file.readAsBytes();
      setState(() {
        photo = bytes;
        result = null;
        error = null;
        busy = true;
      });

      final prediction = await (await classifier).classify(bytes);
      setState(() => result = prediction);
    } catch (e) {
      setState(() => error = 'Something went wrong: $e');
    } finally {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartCrop'),
        centerTitle: true,
        backgroundColor: Colors.green.shade800,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          PhotoBox(photo),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
            onPressed: busy ? null : () => scan(ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Take photo'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
            onPressed: busy ? null : () => scan(ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: const Text('Choose from gallery'),
          ),
          const SizedBox(height: 20),
          if (busy) const Center(child: CircularProgressIndicator()),
          if (error != null) Text(error!),
          if (result != null) ResultCard(result!),
        ],
      ),
    );
  }
}

// Shows the leaf photo, or a hint before the first scan.
class PhotoBox extends StatelessWidget {
  const PhotoBox(this.photo, {super.key});

  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 280,
        color: Colors.green.shade100,
        child: photo != null
            ? Image.memory(photo!, fit: BoxFit.cover)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.eco, size: 80, color: Colors.green.shade700),
                  const SizedBox(height: 12),
                  const Text('Take a clear photo of one leaf'),
                ],
              ),
      ),
    );
  }
}

class ResultCard extends StatelessWidget {
  const ResultCard(this.result, {super.key});

  final Prediction result;

  @override
  Widget build(BuildContext context) {
    // 'Tomato - Late blight' becomes ['Tomato', 'Late blight']
    final [crop, disease] = result.label.split(' - ');
    final percent = (result.confidence * 100).toStringAsFixed(1);
    final healthy = disease == 'Healthy';
    final color = healthy ? Colors.green.shade700 : Colors.deepOrange.shade700;

    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                healthy ? Icons.check_circle : Icons.warning_rounded,
                color: color,
                size: 40,
              ),
              title: Text(
                disease,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              subtitle: Text(crop),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: result.confidence,
              color: color,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 8),
            Text('Confidence: $percent%'),
            if (result.confidence < 0.6)
              const Text('Not sure. Try a closer, brighter photo.'),
            const Divider(height: 32),
            const Text(
              'What to do',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(advice[disease] ?? 'No advice available.'),
          ],
        ),
      ),
    );
  }
}