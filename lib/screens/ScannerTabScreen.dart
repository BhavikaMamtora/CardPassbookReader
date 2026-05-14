import 'package:flutter/material.dart';
import 'CardScannerView.dart';
import 'PassbookScannerView.dart';

class ScannerTabScreen extends StatefulWidget {
  const ScannerTabScreen({super.key});

  @override
  State<ScannerTabScreen> createState() => _ScannerTabScreenState();
}

class _ScannerTabScreenState extends State<ScannerTabScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    // Two tabs: 0 for Card, 1 for Passbook
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Document Scanner"),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          labelColor: Colors.blueAccent,
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(icon: Icon(Icons.credit_card), text: "Card Scanner"),
            Tab(icon: Icon(Icons.account_balance), text: "Passbook Scanner"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        // Ensure the camera doesn't dispose/re-init unnecessarily
        // by using keys if needed, or simply keeping the views here.
        children: [
          CardScannerView(),
          PassbookScannerView(),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}