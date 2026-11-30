// lib/services/journal_service.dart
// CRUD jurnal ke tabel `journals` + upload foto ke bucket `journal-photos`.

import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/journal_entry.dart';

class JournalService {
  final _client = Supabase.instance.client;

  static const _bucket = 'journal-photos';

  /// Ambil semua jurnal milik user yang login.
  Future<List<JournalEntry>> fetchMyJournals() async {
    final data = await _client
        .from('journals')
        .select()
        .order('created_at', ascending: false);

    return (data as List)
        .map((e) => JournalEntry.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Tambah jurnal baru dan upload foto wajib.
  ///
  /// Menggunakan Uint8List agar kompatibel dengan Flutter Web.
  Future<JournalEntry> addJournal({
    required String title,
    required String description,
    required Uint8List photoBytes,
  }) async {
    final user = _client.auth.currentUser;

    if (user == null) {
      throw Exception('Kamu harus login untuk menyimpan jurnal.');
    }

    if (photoBytes.isEmpty) {
      throw Exception('Foto dokumentasi tidak boleh kosong.');
    }

    final userId = user.id;

    final photoUrl = await _uploadPhoto(userId: userId, bytes: photoBytes);

    final data = await _client
        .from('journals')
        .insert({
          'user_id': userId,
          'journal_title': title,
          'journal_description': description,
          'journal_document_photo': photoUrl,
          'journal_status': 'pending',
        })
        .select()
        .single();

    return JournalEntry.fromMap(data);
  }

  /// Upload bytes foto ke Supabase Storage.
  Future<String> _uploadPhoto({
    required String userId,
    required Uint8List bytes,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$userId/journal_$timestamp.jpg';

    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );

    return _client.storage
        .from(_bucket)
        .createSignedUrl(path, 60 * 60 * 24 * 7);
  }

  // ─── Untuk Mentor / Guru: fetch jurnal siswa ──────────────────────────

  Future<List<JournalEntry>> fetchStudentJournals(String studentId) async {
    final data = await _client
        .from('journals')
        .select()
        .eq('user_id', studentId)
        .order('created_at', ascending: false);

    return (data as List)
        .map((e) => JournalEntry.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Setujui jurnal siswa.
  Future<JournalEntry> approveJournal(String journalId) async {
    final data = await _client
        .from('journals')
        .update({'journal_status': 'approved'})
        .eq('journal_id', journalId)
        .select()
        .single();

    return JournalEntry.fromMap(data);
  }

  /// Tolak jurnal siswa dengan catatan.
  Future<JournalEntry> rejectJournal(
    String journalId, {
    required String note,
  }) async {
    final data = await _client
        .from('journals')
        .update({'journal_status': 'rejected', 'rejection_note': note})
        .eq('journal_id', journalId)
        .select()
        .single();

    return JournalEntry.fromMap(data);
  }
}
