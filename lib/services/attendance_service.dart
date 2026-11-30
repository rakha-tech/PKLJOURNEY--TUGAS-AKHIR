import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/attendance_record.dart';

class AttendanceService {
  final _client = Supabase.instance.client;

  static const String _bucket = 'attendance-photos';

  /// Mengambil semua presensi milik siswa yang sedang login.
  /// Diurutkan dari tanggal terbaru.
  Future<List<AttendanceRecord>> fetchMyAttendances() async {
    final userId = _client.auth.currentUser!.id;

    final data = await _client
        .from('attendances')
        .select()
        .eq('user_id', userId)
        .order('attendance_date', ascending: false);

    return (data as List)
        .map((e) => AttendanceRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Presensi masuk:
  /// 1. Upload foto ke Supabase Storage.
  /// 2. Simpan waktu masuk dan URL foto ke database.
  Future<AttendanceRecord> checkIn({required XFile photoFile}) async {
    final userId = _client.auth.currentUser!.id;

    final photoUrl = await _uploadPhoto(
      userId: userId,
      photoFile: photoFile,
      type: 'masuk',
    );

    final data = await _client
        .from('attendances')
        .upsert({
          'user_id': userId,
          'check_in': DateTime.now().toUtc().toIso8601String(),
          'check_in_photo': photoUrl,
          'attendance_status': 'pending',
        })
        .select()
        .single();

    return AttendanceRecord.fromMap(data);
  }

  /// Presensi pulang:
  /// 1. Upload foto pulang.
  /// 2. Simpan waktu pulang dan URL foto ke database.
  Future<AttendanceRecord> checkOut({required XFile photoFile}) async {
    final userId = _client.auth.currentUser!.id;

    final photoUrl = await _uploadPhoto(
      userId: userId,
      photoFile: photoFile,
      type: 'pulang',
    );

    final todayDate = DateTime.now().toIso8601String().substring(0, 10);

    final data = await _client
        .from('attendances')
        .update({
          'check_out': DateTime.now().toUtc().toIso8601String(),
          'check_out_photo': photoUrl,
        })
        .eq('user_id', userId)
        .eq('attendance_date', todayDate)
        .select()
        .single();

    return AttendanceRecord.fromMap(data);
  }

  /// Mengambil presensi hari ini milik user yang sedang login.
  Future<AttendanceRecord?> fetchTodayAttendance() async {
    final userId = _client.auth.currentUser!.id;

    final todayDate = DateTime.now().toIso8601String().substring(0, 10);

    try {
      final data = await _client
          .from('attendances')
          .select()
          .eq('user_id', userId)
          .eq('attendance_date', todayDate)
          .maybeSingle();

      if (data == null) return null;

      return AttendanceRecord.fromMap(data);
    } catch (_) {
      return null;
    }
  }

  /// Upload foto ke Supabase Storage.
  ///
  /// Menggunakan XFile.readAsBytes() dan uploadBinary()
  /// agar kompatibel dengan Flutter Web, Android, dan iOS.
  ///
  /// Mengembalikan signed URL yang berlaku selama 7 hari.
  Future<String> _uploadPhoto({
    required String userId,
    required XFile photoFile,
    required String type,
  }) async {
    final bytes = await photoFile.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('File foto kosong atau tidak dapat dibaca.');
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final mimeType = photoFile.mimeType ?? 'image/jpeg';

    final extension = _getFileExtension(
      mimeType: mimeType,
      fileName: photoFile.name,
    );

    final path = '$userId/presensi_${type}_$timestamp.$extension';

    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: true),
        );

    final signedUrl = await _client.storage
        .from(_bucket)
        .createSignedUrl(path, 60 * 60 * 24 * 7);

    return signedUrl;
  }

  /// Menentukan ekstensi file berdasarkan MIME type.
  /// Jika MIME type tidak dikenal, gunakan ekstensi file asli.
  String _getFileExtension({
    required String mimeType,
    required String fileName,
  }) {
    switch (mimeType.toLowerCase()) {
      case 'image/jpeg':
      case 'image/jpg':
        return 'jpg';

      case 'image/png':
        return 'png';

      case 'image/webp':
        return 'webp';

      case 'image/gif':
        return 'gif';

      case 'image/heic':
        return 'heic';

      case 'image/heif':
        return 'heif';

      default:
        final dotIndex = fileName.lastIndexOf('.');

        if (dotIndex != -1 && dotIndex < fileName.length - 1) {
          return fileName.substring(dotIndex + 1).toLowerCase();
        }

        return 'jpg';
    }
  }

  // ============================================================
  // FUNGSI UNTUK MENTOR
  // ============================================================

  /// Mengambil riwayat presensi siswa yang dibimbing.
  Future<List<AttendanceRecord>> fetchStudentAttendances(
    String studentId,
  ) async {
    final data = await _client
        .from('attendances')
        .select()
        .eq('user_id', studentId)
        .order('attendance_date', ascending: false);

    return (data as List)
        .map((e) => AttendanceRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Menyetujui presensi siswa.
  Future<AttendanceRecord> approveAttendance(String attendanceId) async {
    final data = await _client
        .from('attendances')
        .update({'attendance_status': 'approved'})
        .eq('attendance_id', attendanceId)
        .select()
        .single();

    return AttendanceRecord.fromMap(data);
  }

  /// Menolak presensi siswa beserta catatan penolakan.
  Future<AttendanceRecord> rejectAttendance(
    String attendanceId, {
    required String note,
  }) async {
    final data = await _client
        .from('attendances')
        .update({'attendance_status': 'rejected', 'rejection_note': note})
        .eq('attendance_id', attendanceId)
        .select()
        .single();

    return AttendanceRecord.fromMap(data);
  }
}
