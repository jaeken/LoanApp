import 'package:battery_plus/battery_plus.dart';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() {
    return _CameraScreenState();
  }
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? controller;

  int? batteryLevel;

  String? error;

  bool takingPhoto = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    openCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    controller?.dispose();

    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden && error == null) {
      showError('Camera paused. Go back and try again.');
    }
  }

  void showError(String message) {
    if (!mounted) return;

    controller?.dispose();

    setState(() {
      controller = null;
      error = message;
    });
  }

  Future<bool> checkBattery() async {
    try {
      final level = await Battery().batteryLevel.timeout(
        const Duration(seconds: 5),
      );

      if (!mounted || error != null) return false;

      if (level < 0 || level > 100 || (kIsWeb && level == 0)) {
        showError('Battery level unavailable. The camera needs at least 15%.');

        return false;
      }

      if (level < 15) {
        showError(
          'Battery at $level%. Charge to at least 15% to use the camera.',
        );

        return false;
      }

      batteryLevel = level;

      return true;
    } catch (e) {
      showError('Could not check the battery level. Please try again.');

      return false;
    }
  }

  Future<void> openCamera() async {
    if (!await checkBattery() || !mounted || error != null) {
      return;
    }

    try {
      final cameras = await availableCameras();

      if (!mounted || error != null) return;

      if (cameras.isEmpty) {
        showError('No camera found on this device.');
        return;
      }

      final camera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller!.initialize();

      if (mounted && error == null) {
        setState(() {});
      }
    } catch (e) {
      showError(
        'Could not open the camera. Check camera permissions and try again.',
      );
    }
  }

  Future<void> capture() async {
    if (takingPhoto) return;

    setState(() {
      takingPhoto = true;
    });

    if (!await checkBattery() || !mounted || controller == null) {
      return;
    }

    try {
      final file = await controller!.takePicture();

      final bytes = await file.readAsBytes();

      if (!mounted ||
          error != null ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      if (bytes.isEmpty) {
        showError('The photo was empty. Please try again.');
        return;
      }

      Navigator.pop(context, bytes);
    } catch (e) {
      showError('Could not take the photo. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final camera = controller;

    return Scaffold(
      appBar: AppBar(title: const Text('Condition photo')),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            children: [
              if (error != null)
                Expanded(
                  child: Center(
                    child: Text(
                      '$error\nYou can still borrow without a photo.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (camera == null || !camera.value.isInitialized)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                Expanded(child: Center(child: CameraPreview(camera))),

                const SizedBox(height: 12),

                Text('Battery: $batteryLevel%'),

                const SizedBox(height: 8),

                FilledButton.icon(
                  onPressed: takingPhoto ? null : capture,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(takingPhoto ? 'Taking photo...' : 'Capture'),
                ),
              ],

              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to loan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
