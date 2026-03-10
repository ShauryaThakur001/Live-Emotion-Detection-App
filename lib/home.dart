import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:liveemotiondetection/main.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  CameraController? cameraController;
  CameraImage? cameraImage;

  Interpreter? interpreter;

  String output = "Waiting...";
  bool isDetecting = false;

  @override
  void initState() {
    super.initState();
    loadModel();
    loadCamera();
  }

  @override
  void dispose() {
    cameraController?.dispose();
    interpreter?.close();
    super.dispose();
  }

  // LOAD MODEL

  Future<void> loadModel() async {
    interpreter = await Interpreter.fromAsset('model_unquant.tflite');
    print("Model Loaded");
  }

  // LOAD CAMERA

  Future<void> loadCamera() async {

    cameraController = CameraController(
      camera![0],
      ResolutionPreset.medium,
      enableAudio: false,
    );

    await cameraController!.initialize();

    if (!mounted) return;

    setState(() {});

    cameraController!.startImageStream((image) {

      if (isDetecting) return;

      cameraImage = image;
      isDetecting = true;

      runModel();
    });
  }

  // RUN MODEL

  Future<void> runModel() async {

    if (cameraImage == null || interpreter == null) {
      isDetecting = false;
      return;
    }

    try {

      // Dummy input example (replace with preprocessing later)
      var input = List.generate(
        1,
        (i) => List.generate(
          224,
          (y) => List.generate(
            224,
            (x) => List.filled(3, 0.0),
          ),
        ),
      );

      var outputBuffer = List.filled(7, 0).reshape([1,7]);

      interpreter!.run(input, outputBuffer);

      print(outputBuffer);

      setState(() {
        output = outputBuffer.toString();
      });

    } catch (e) {
      print("Error: $e");
    }

    isDetecting = false;
  }

  // UI

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: const Text("Live Emotion Detector"),
      ),

      body: Column(
        children: [

          Padding(
            padding: const EdgeInsets.all(20),

            child: SizedBox(
              height: MediaQuery.of(context).size.height * 0.65,
              width: MediaQuery.of(context).size.width,

              child: cameraController == null ||
                      !cameraController!.value.isInitialized
                  ? const Center(child: CircularProgressIndicator())

                  : AspectRatio(
                      aspectRatio: cameraController!.value.aspectRatio,
                      child: CameraPreview(cameraController!),
                    ),
            ),
          ),

          const SizedBox(height: 20),

          Text(
            output,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}