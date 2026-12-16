
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final _nimRegex = RegExp(r'^\d{5,20}$');
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  // Inisialisasi Google Sign-In
  static Future<void>? _googleInitialization;

  Future<void> _initializeGoogle() async {
    try {
      await (_googleInitialization ??=
          GoogleSignIn.instance.initialize());
    } catch (_) {
      _googleInitialization = null;
      rethrow;
    }
  }

  // VALIDASI
  static bool isValidEmail(String s) =>
      _emailRegex.hasMatch(s.trim());

  static bool isValidNim(String s) =>
      _nimRegex.hasMatch(s.trim());

  User? get currentUser => _auth.currentUser;

  // =================================================
  // LOGIN DENGAN NIM/NIP ATAU EMAIL
  // =================================================

  Future<String> _resolveEmail(String identifier) async {
    final id = identifier.trim();

    if (id.contains('@')) {
      if (!isValidEmail(id)) {
        throw Exception('Format email tidak valid.');
      }

      return id.toLowerCase();
    }

    if (!isValidNim(id)) {
      throw Exception(
        'Masukkan NIM/NIP (angka) atau email.',
      );
    }

    final doc = await _firestore
        .collection('nimIndex')
        .doc(id)
        .get();

    final email = doc.data()?['email'] as String?;

    if (email == null) {
      throw Exception(
        'NIM/NIP atau kata sandi salah.',
      );
    }

    return email;
  }

  // =================================================
  // VALIDASI DATA PROFIL
  // =================================================

  void _validateProfile({
    required String nama,
    required String nimNip,
    required String jenisAkun,
  }) {
    if (nama.trim().length < 3 ||
        nama.trim().length > 60) {
      throw Exception(
        'Nama harus terdiri dari 3–60 karakter.',
      );
    }

    if (jenisAkun != 'mahasiswa' &&
        jenisAkun != 'pegawai') {
      throw Exception('Jenis akun tidak valid.');
    }

    if (jenisAkun == 'mahasiswa' &&
        !RegExp(r'^\d{9}$').hasMatch(nimNip)) {
      throw Exception('NIM harus 9 digit.');
    }

    if (jenisAkun == 'pegawai' &&
        nimNip.isNotEmpty &&
        !RegExp(r'^\d{8,18}$').hasMatch(nimNip)) {
      throw Exception('NIP harus 8–18 digit.');
    }
  }

  // =================================================
  // MEMBUAT PROFIL DI FIRESTORE
  // =================================================

  Future<void> _createProfile({
    required User user,
    required String nama,
    required String nimNip,
    required String jenisAkun,
    required String email,
  }) async {
    final cleanNama = nama.trim();
    final cleanNim = nimNip.trim();
    final cleanEmail = email.trim().toLowerCase();

    _validateProfile(
      nama: cleanNama,
      nimNip: cleanNim,
      jenisAkun: jenisAkun,
    );

    final userRef = _firestore
        .collection('users')
        .doc(user.uid);

    await _firestore.runTransaction(
      (transaction) async {
        final existingProfile =
            await transaction.get(userRef);

        // Jangan menimpa profil akun lama
        if (existingProfile.exists) {
          return;
        }

        final nimRef = cleanNim.isNotEmpty
            ? _firestore
                .collection('nimIndex')
                .doc(cleanNim)
            : null;

        // Memastikan NIM/NIP belum digunakan
        if (nimRef != null) {
          final existingNim =
              await transaction.get(nimRef);

          if (existingNim.exists) {
            throw Exception(
              'NIM/NIP sudah terdaftar.',
            );
          }
        }

        // Semua akun baru berperan sebagai pelapor
        transaction.set(userRef, {
          'uid': user.uid,
          'nama': cleanNama,
          'nimNip': cleanNim,
          'jenisAkun': jenisAkun,
          'email': cleanEmail,
          'role': 'pelapor',
          'fotoUrl': null,
          'notifikasiAktif': true,
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Simpan index untuk login dengan NIM/NIP
        if (nimRef != null) {
          transaction.set(nimRef, {
            'uid': user.uid,
            'email': cleanEmail,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      },
    );
  }

  // =================================================
  // REGISTRASI MANUAL
  // =================================================

  Future<UserCredential> register({
    required String nama,
    required String nimNip,
    required String jenisAkun,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanNim = nimNip.trim();

    if (!isValidEmail(cleanEmail)) {
      throw Exception('Format email tidak valid.');
    }

    if (password.length < 6) {
      throw Exception(
        'Kata sandi minimal 6 karakter.',
      );
    }

    _validateProfile(
      nama: nama,
      nimNip: cleanNim,
      jenisAkun: jenisAkun,
    );

    final credential =
        await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = credential.user!;

    try {
      await _createProfile(
        user: user,
        nama: nama,
        nimNip: cleanNim,
        jenisAkun: jenisAkun,
        email: cleanEmail,
      );
    } catch (_) {
      // Membatalkan akun jika profil gagal dibuat
      try {
        await user.delete();
      } catch (e) {
        debugPrint('Gagal membatalkan akun: $e');
      }

      rethrow;
    }

    // Kirim email verifikasi
    try {
      await user.sendEmailVerification();
    } catch (e) {
      debugPrint(
        'Gagal mengirim email verifikasi: $e',
      );
    }

    return credential;
  }

  // =================================================
  // LOGIN MANUAL SEMUA ROLE
  // =================================================

  Future<UserCredential> login({
    required String identifier,
    required String password,
  }) async {
    final cleanEmail =
        await _resolveEmail(identifier);

    final credential =
        await _auth.signInWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = credential.user!;

    if (!user.emailVerified) {
      await _auth.signOut();

      throw Exception(
        'Email belum diverifikasi. '
        'Silakan cek kotak masuk email kamu.',
      );
    }

    // Pastikan akun memiliki profil FasPro
    final profile = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    if (!profile.exists) {
      await _auth.signOut();

      throw Exception(
        'Akun belum terdaftar di FasPro.',
      );
    }

    return credential;
  }

  // =================================================
  // LOGIN DAN REGISTRASI GOOGLE
  // =================================================

  Future<UserCredential> signInWithGoogle() async {
    UserCredential userCredential;

    if (kIsWeb) {
      // Google Sign-In untuk Edge dan Chrome
      final provider = GoogleAuthProvider();

      provider.setCustomParameters({
        'prompt': 'select_account',
      });

      userCredential =
          await _auth.signInWithPopup(provider);
    } else {
      // Google Sign-In untuk Android
      await _initializeGoogle();

      final googleUser =
          await GoogleSignIn.instance.authenticate();

      final googleAuth =
          googleUser.authentication;

      final idToken = googleAuth.idToken;

      if (idToken == null) {
        throw Exception(
          'Gagal mendapatkan token Google.',
        );
      }

      final credential =
          GoogleAuthProvider.credential(
        idToken: idToken,
      );

      userCredential =
          await _auth.signInWithCredential(
        credential,
      );
    }

    final user = userCredential.user;

    if (user == null) {
      throw Exception(
        'Gagal mendapatkan akun Google.',
      );
    }

    if (!user.emailVerified) {
      await logout();

      throw Exception(
        'Email Google belum diverifikasi.',
      );
    }

    // Akun Google baru tidak dihapus.
    // AuthGate akan memeriksa keberadaan profil
    // dan mengarahkan pengguna sesuai kondisi akun.

    return userCredential;
  }

  // =================================================
  // MELENGKAPI PROFIL GOOGLE
  // =================================================

  Future<void> completeGoogleProfile({
    required String nama,
    required String nimNip,
    required String jenisAkun,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    final isGoogleUser = user.providerData.any(
      (provider) =>
          provider.providerId == 'google.com',
    );

    if (!isGoogleUser || !user.emailVerified) {
      throw Exception('Akun Google tidak valid.');
    }

    final email = user.email?.trim().toLowerCase();

    if (email == null || !isValidEmail(email)) {
      throw Exception('Email Google tidak valid.');
    }

    await _createProfile(
      user: user,
      nama: nama,
      nimNip: nimNip,
      jenisAkun: jenisAkun,
      email: email,
    );
  }

  // =================================================
  // CEK KELENGKAPAN PROFIL
  // =================================================

  Future<bool> hasProfile() async {
    final user = _auth.currentUser;

    if (user == null) return false;

    final doc = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    return doc.exists;
  }

  // =================================================
  // KIRIM ULANG EMAIL VERIFIKASI
  // =================================================

  Future<void> resendVerificationEmail() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Pengguna belum login.');
    }

    if (!user.emailVerified) {
      await user.sendEmailVerification();
    }
  }

  // =================================================
  // LUPA PASSWORD
  // =================================================

  Future<void> resetPassword(
    String identifier,
  ) async {
    final cleanEmail =
        await _resolveEmail(identifier);

    await _auth.sendPasswordResetEmail(
      email: cleanEmail,
    );
  }

  // =================================================
  // LOGOUT
  // =================================================

  Future<void> logout() async {
    final isGoogleUser =
        _auth.currentUser?.providerData.any(
              (provider) =>
                  provider.providerId == 'google.com',
            ) ??
            false;

    // Akhiri sesi Firebase
    await _auth.signOut();

    // Logout Google hanya untuk platform native
    if (!kIsWeb && isGoogleUser) {
      try {
        await _initializeGoogle().timeout(
          const Duration(seconds: 5),
        );

        await GoogleSignIn.instance.signOut().timeout(
          const Duration(seconds: 5),
        );
      } catch (e) {
        debugPrint('Google Sign-Out: $e');
      }
    }
  }
}
