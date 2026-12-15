import 'package:flutter/foundation.dart';

Future<void> notifyStatusChanged({
  required String penerimaId,
  required String laporanId,
  required String judulLaporan,
  required String statusBaru,
}) async {
  final pesan = statusBaru == 'dikerjakan'
      ? 'Laporan "$judulLaporan" sedang dikerjakan teknisi.'
      : 'Laporan "$judulLaporan" sudah selesai diperbaiki.';

  // TODO: ganti dengan kirimNotifikasi() Anggota 3 kalau sudah ada
  debugPrint('[notif stub] ke $penerimaId: $pesan');
}