import 'package:supabase_flutter/supabase_flutter.dart';

typedef Activity = Map<String, dynamic>;

class ActivityRepository {
  final _db = Supabase.instance.client;

  Future<List<Activity>> list() async {
    return await _db
        .from('aktivitas_sehat')
        .select('id, nama_aktivitas, durasi_menit, catatan, tanggal')
        .order('created_at', ascending: false)
        .order('id', ascending: false);
  }

  Future<void> add({
    required String namaAktivitas,
    required int durasiMenit,
    required String catatan,
    required DateTime tanggal,
  }) async {
    await _db.from('aktivitas_sehat').insert({
      'nama_aktivitas': namaAktivitas,
      'durasi_menit': durasiMenit,
      'catatan': catatan,
      'tanggal': _formatDate(tanggal),
    });
  }

  Future<void> edit({
    required int id,
    required String namaAktivitas,
    required int durasiMenit,
    required String catatan,
    required DateTime tanggal,
  }) async {
    final result = await _db
        .from('aktivitas_sehat')
        .update({
          'nama_aktivitas': namaAktivitas,
          'durasi_menit': durasiMenit,
          'catatan': catatan,
          'tanggal': _formatDate(tanggal),
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Aktivitas tidak dapat diubah.');
    }
  }

  Future<void> remove(int id) async {
    final result = await _db
        .from('aktivitas_sehat')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();

    if (result == null) {
      throw StateError('Aktivitas tidak dapat dihapus.');
    }
  }

  String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
