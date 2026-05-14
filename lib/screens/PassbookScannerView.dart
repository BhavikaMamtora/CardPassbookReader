import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_ml_kit/google_ml_kit.dart';
import 'package:permission_handler/permission_handler.dart';
import '../viewmodel/ScannerViewModel.dart';

class PassbookScannerView extends StatefulWidget {
  const PassbookScannerView({super.key});

  @override
  _PassbookScannerViewState createState() => _PassbookScannerViewState();
}

class _PassbookScannerViewState extends State<PassbookScannerView> with AutomaticKeepAliveClientMixin {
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
      await _viewModel.processPassbookImage(inputImage);
    } catch (e) {
      debugPrint("Error capturing image: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        return Column(
          children: [
            // CAMERA SECTION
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


          // DATA DISPLAY SECTION
            Expanded(
              flex: 2,
              child: Container(
                width: double.infinity,
                color: Colors.white,
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: _buildUIState(),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 30),
                      child: FloatingActionButton.extended(
                        backgroundColor: Colors.indigo,
                        onPressed: _viewModel.state == ScannerState.scanning ? null : _captureAndScan,
                        label: Text(_viewModel.state == ScannerState.scanning ? "Reading..." : "Scan Passbook"),
                        icon: const Icon(Icons.document_scanner),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Larger rectangular overlay for Bank Passbooks/Cheques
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
                child: Icon(Icons.account_balance, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUIState() {
    if (_viewModel.state == ScannerState.error) {
      return Center(child: Text(_viewModel.errorMessage, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)));
    }

    if (_viewModel.scannedBank != null) {
      final bank = _viewModel.scannedBank!;
      return SingleChildScrollView(
        child: Column(
          children: [
            _dataTile("Account Holder", bank.accountHolder ?? "Not Detected"),
            const Divider(),
            _dataTile("Account Number", bank.accountNumber ?? "Not Detected"),
            const Divider(),
            _dataTile("IFSC Code", bank.ifscCode ?? "Not Detected"),
          ],
        ),
      );
    }

    return const Center(
      child: Text(
        "Place the passbook page with\nAccount Details inside the frame",
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.grey),
      ),
    );
  }

  Widget _dataTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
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