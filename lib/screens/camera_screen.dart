import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../utils/translations.dart';
import '../ai_service.dart';
import '../services/tts_service.dart';
import '../models/disease_model.dart';
import 'result_screen.dart';

class CameraScreen extends StatefulWidget {
  final DiseaseType diseaseType;
  final String language;

  const CameraScreen({super.key, required this.diseaseType, required this.language});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? controller;
  List<CameraDescription>? cameras;
  bool isCameraReady = false;
  bool isAnalyzing = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
    TtsService.speak(Translations.translate('take_photo'), widget.language == 'hi' ? 'hi-IN' : widget.language == 'mar' ? 'hi-IN' : 'en-IN');
  }

  Future<void> _initCamera() async {
    cameras = await availableCameras();
    controller = CameraController(cameras![0], ResolutionPreset.high);
    await controller!.initialize();
    if (mounted) {
      setState(() {
        isCameraReady = true;
      });
    }
  }

  Future<void> _takePicture() async {
    if (!controller!.value.isInitialized || isAnalyzing) return;

    setState(() {
      isAnalyzing = true;
    });

    try {
      final XFile picture = await controller!.takePicture();
      final bytes = await picture.readAsBytes();

      // Analyze with Cloud AI
      TtsService.speak(Translations.translate('analyzing'), widget.language == 'hi' ? 'hi-IN' : widget.language == 'mar' ? 'hi-IN' : 'en-IN');
      
      final diagnosis = await AIService.processAndSubmitScan(
        scanType: widget.diseaseType.toString().split('.').last,
        queryText: "Analyze this ${widget.diseaseType.toString().split('.').last} scan.",
        imageBytes: bytes,
        language: widget.language,
      );

      if (!mounted) return;

      if (diagnosis != null) {
        final result = DiseaseResult(
          diseaseType: widget.diseaseType,
          riskLevel: diagnosis.isEmergency ? 'high' : 'normal',
          confidence: diagnosis.aiConfidence ?? 0.0,
          message: diagnosis.aiDiagnosis,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ResultScreen(
              result: result,
              imageBytes: bytes,
              diseaseType: widget.diseaseType,
              language: widget.language,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("AI analysis failed. Please try again.")),
        );
      }
    } catch (e) {
      debugPrint("Error during analysis: $e");
    } finally {
      if (mounted) {
        setState(() {
          isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Translations.translate('capture')), backgroundColor: Colors.teal),
      body: isCameraReady
          ? Stack(
              children: [
                Column(
                  children: [
                    Expanded(child: CameraPreview(controller!)),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FloatingActionButton.large(
                            onPressed: isAnalyzing ? null : _takePicture,
                            backgroundColor: isAnalyzing ? Colors.grey : Colors.teal,
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 30),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (isAnalyzing)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 16),
                          Text("Analyzing with AI...", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
              ],
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }
}
