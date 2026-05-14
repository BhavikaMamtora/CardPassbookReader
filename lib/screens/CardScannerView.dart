import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:permission_handler/permission_handler.dart';
import '../viewmodel/ScannerViewModel.dart';

class CardScannerView extends StatefulWidget {
  @override
  _CardScannerViewState createState() => _CardScannerViewState();
}

class _CardScannerViewState extends State<CardScannerView> with AutomaticKeepAliveClientMixin{
  CameraController? _controller;
  final ScannerViewModel _viewModel = ScannerViewModel();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializeScanner();
  }

  Future<void> _initializeScanner() async {
    // If a controller already exists and is initialized, don't re-do it
    if (_controller != null && _controller!.value.isInitialized) return;

    var status = await Permission.camera.request();
    if (status.isGranted) {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final newController = CameraController(
        cameras[0],
        ResolutionPreset.max,
        enableAudio: false,
      );

      try {
        await newController.initialize();
        if (mounted) {
          setState(() {
            _controller = newController;
          });
        }
      } catch (e) {
        debugPrint("Camera Error: $e");
      }
    }
  }

  Future<void> _captureAndScan() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    try {
      final image = await _controller!.takePicture();
      final inputImage = InputImage.fromFilePath(image.path);
      await _viewModel.processCardImage(inputImage);
    } catch (e) {
      debugPrint("Error capturing image: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      appBar: AppBar(title: const Text("Secure Card Scanner"), backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 0),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          return Column(
            children: [
              // FIXED CAMERA VIEW
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  child: _controller != null && _controller!.value.isInitialized
                      ? Stack(
                    alignment: Alignment.center,
                    children: [
                      // This ensures the camera fill the container without distortion
                      CameraPreview(_controller!),
                      // The Scanner Overlay Guide
                      _buildOverlay(context),
                    ],
                  )
                      : const Center(child: CircularProgressIndicator()),
                ),
              ),

              // RESULTS AREA
              Expanded(
                flex: 2,
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  child: Column(
                    children: [
                      Expanded(child: Padding(padding: const EdgeInsets.all(20), child: _buildUIState())),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 30),
                        child: FloatingActionButton.extended(
                          backgroundColor: Colors.blueAccent,
                          onPressed: _viewModel.state == ScannerState.scanning ? null : _captureAndScan,
                          label: Text(_viewModel.state == ScannerState.scanning ? "Processing..." : "Scan Card"),
                          icon: _viewModel.state == ScannerState.scanning
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.camera_alt),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Visual guide to help user position the card - IMPROVES SCANNING
  Widget _buildOverlay(BuildContext context) {
    return Stack(
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.7), BlendMode.srcOut),
          child: Stack(
            children: [
              Container(decoration: const BoxDecoration(color: Colors.black, backgroundBlendMode: BlendMode.dstOut)),
              Align(
                alignment: Alignment.center,
                child: Container(
                  height: 220,
                  width: MediaQuery.of(context).size.width * 0.85,
                  decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ),
        // Border for the scanning area
        Align(
          alignment: Alignment.center,
          child: Container(
            height: 220,
            width: MediaQuery.of(context).size.width * 0.85,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.credit_card, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUIState() {
    if (_viewModel.state == ScannerState.error) {
      return Center(child: Text(_viewModel.errorMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)));
    }

    if (_viewModel.scannedCard != null) {
      final card = _viewModel.scannedCard!;
      return SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  _infoRow("Card Number", card.number.replaceAll(RegExp(r'\d(?=\d{4})'), 'X')),
                  const Divider(),
                  _infoRow("Expiry Date", card.expiry),
                  const Divider(),
                  _infoRow("Validity", card.isValid ? "Valid" : "Invalid Card",
                      color: card.isValid ? Colors.green : Colors.red),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return const Center(child: Text("Position your card inside the frame\nand tap Scan", textAlign: TextAlign.center));
  }

  Widget _infoRow(String label, String value, {Color color = Colors.black}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}