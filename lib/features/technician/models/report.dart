
import 'package:cloud_firestore/cloud_firestore.dart';

class TechnicianReport {
  final String id;
  final String judul;
  final String deskripsi;
  final String kategori;
  final String fakultas;
  final String gedung;
  final String lantai;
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
    this.fakultas = '',
    required this.gedung,
    this.lantai = '',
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

  factory TechnicianReport.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data() ?? {};

    String text(dynamic value) =>
        value is String ? value : '';

    String? optionalText(dynamic value) =>
        value is String && value.trim().isNotEmpty
            ? value
            : null;

    DateTime? ts(dynamic value) =>
        value is Timestamp ? value.toDate() : null;

    List<String> photos(dynamic value) {
      if (value is String &&
          value.trim().isNotEmpty) {
        return [value.trim()];
      }

      if (value is List) {
        return value
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }

      return <String>[];
    }

    final damagePhotos = <String>{
      ...photos(d['fotoUrl']),
      ...photos(d['fotoUrls']),
    }.toList();

    return TechnicianReport(
      id: doc.id,
      judul: text(d['judul']),
      deskripsi: text(d['deskripsi']),
      kategori: text(d['kategori']),
      fakultas: text(d['fakultas']),
      gedung: text(d['gedung']),
      lantai: text(d['lantai']),
      ruangan: text(d['ruangan']),
      status: text(d['status']),

      pelaporId:
          optionalText(d['uidPelapor']) ??
          text(d['pelaporId']),

      pelaporNama:
          optionalText(d['namaPelapor']) ??
          optionalText(d['pelaporNama']),

      teknisiId: optionalText(d['teknisiId']),

      fotoUrls: damagePhotos,
      fotoHasilUrls: photos(d['fotoHasilUrls']),

      catatanTeknisi:
          optionalText(d['catatanTeknisi']),

      dibuatPada:
          ts(d['createdAt']) ??
          ts(d['dibuatPada']),

      dimulaiPada: ts(d['dimulaiPada']),
      selesaiPada: ts(d['selesaiPada']),
    );
  }
}
