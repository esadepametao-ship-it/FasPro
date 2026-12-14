
import 'package:flutter/material.dart';
import 'features/report_history/screens/report_history_page.dart';

void main() {
  runApp(const ReportHistoryPreview());
}

class ReportHistoryPreview extends StatelessWidget {
  const ReportHistoryPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Riwayat Laporan FasPro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0E7970),
        ),
        useMaterial3: true,
      ),
      home: const ReportHistoryPage(),
    );
  }
}
