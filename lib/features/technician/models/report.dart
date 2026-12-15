import 'package:cloud_firestore/cloud_firestore.dart';

class TechnicianReport {
  final String id;
  final String judul;
  final String deskripsi;
  final String kategori;
  final String gedung;
  final String ruangan;
  final String status;
  final String pelaporId;
  final String? pelaporNama;
  final String? teknisiId;
  final List<String> fotoUrls;
  final List<String> fotoHasilUrls;
  final String? catatanTeknisi;
  final DateTime? dibuatPada;
  final DateTime? dimulaiPada;
  final DateTime? selesaiPada;

  const TechnicianReport({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.kategori,
    required this.gedung,
    required this.ruangan,
    required this.status,
    required this.pelaporId,
    this.pelaporNama,
    this.teknisiId,
    this.fotoUrls = const [],
    this.fotoHasilUrls = const [],
    this.catatanTeknisi,
    this.dibuatPada,
    this.dimulaiPada,
    this.selesaiPada,
  });

  factory TechnicianReport.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    DateTime? ts(dynamic v) => v is Timestamp ? v.toDate() : null;
    List<String> list(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];

    return TechnicianReport(
      id: doc.id,
      judul: d['judul'] ?? '',
      deskripsi: d['deskripsi'] ?? '',
      kategori: d['kategori'] ?? '',
      gedung: d['gedung'] ?? '',
      ruangan: d['ruangan'] ?? '',
      status: d['status'] ?? '',
      pelaporId: d['pelaporId'] ?? '',
      pelaporNama: d['pelaporNama'],
      teknisiId: d['teknisiId'],
      fotoUrls: list(d['fotoUrls']),
      fotoHasilUrls: list(d['fotoHasilUrls']),
      catatanTeknisi: d['catatanTeknisi'],
      dibuatPada: ts(d['dibuatPada']),
      dimulaiPada: ts(d['dimulaiPada']),
      selesaiPada: ts(d['selesaiPada']),
    );
  }
}