
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';

class MasterDataService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> importMasterData() async {
    // Membaca file JSON.
    final jsonString =
        await rootBundle.loadString('seed/master_data.json');

    final Map<String, dynamic> data = jsonDecode(jsonString);

    final batch = _db.batch();

    // Memasukkan data kategori.
    for (final item in data['kategori']) {
      final ref = _db.collection('kategori').doc(item['id']);

      batch.set(ref, {
        'nama': item['nama'],
        'deskripsi': item['deskripsi'],
      }, SetOptions(merge: true));
    }

    // Memasukkan data gedung.
    for (final item in data['gedung']) {
      final ref = _db.collection('gedung').doc(item['id']);

      batch.set(ref, {
        'nama': item['nama'],
      }, SetOptions(merge: true));
    }

    // Memasukkan data ruangan.
    for (final item in data['ruangan']) {
      final ref = _db.collection('ruangan').doc(item['id']);

      batch.set(ref, {
        'nama': item['nama'],
        'gedungId': item['gedungId'],
      }, SetOptions(merge: true));
    }

    await batch.commit();
  }
}
