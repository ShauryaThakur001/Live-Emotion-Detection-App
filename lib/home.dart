import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:liveemotiondetection/main.dart';
import 'package:tflite/tflite.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  CameraImage? cameraImage;
  CameraController? cameraController;
  String output = "";
  bool isDetecting = false;

  @override
  void initState() {
    super.initState();
    loadCamera();
    loadModel();
  }

  @override
  void dispose() {
    cameraController?.dispose();
    Tflite.close();
    super.dispose();
  }

  // ---------------- CAMERA ----------------

  void loadCamera() {
    cameraController =
        CameraController(camera![0], ResolutionPreset.medium);

    cameraController!.initialize().then((value) {
      if (!mounted) return;

      setState(() {});

      cameraController!.startImageStream((image) {
        cameraImage = image;

        if (!isDetecting) {
          isDetecting = true;
          runModel();
        }
      });
    });
  }

  // ---------------- MODEL ----------------

  Future<void> loadModel() async {
    await Tflite.loadModel(
      model: "assets/model_unquant.tflite",
      labels: "assets/labels.txt",
    );
  }

  // ---------------- RUN MODEL ----------------

  Future<void> runModel() async {
    if (cameraImage == null) {
      isDetecting = false;
      return;
    }

    var predictions = await Tflite.runModelOnFrame(
      bytesList: cameraImage!.planes.map((plane) {
        return plane.bytes;
      }).toList(),
      imageHeight: cameraImage!.height,
      imageWidth: cameraImage!.width,
      imageMean: 127.5,
      imageStd: 127.5,
      rotation: 90,
      numResults: 2,
      threshold: 0.1,
      asynch: true,
    );

    if (predictions != null && predictions.isNotEmpty) {
      setState(() {
        output = predictions[0]['label'];
      });
    }

    isDetecting = false;
  }

  // ---------------- UI ----------------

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
              height: MediaQuery.of(context).size.height * 0.7,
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

          const SizedBox(height: 15),

          Text(
            output,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}