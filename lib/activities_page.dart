import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'activity_repository.dart';

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  State<ActivitiesPage> createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage> {
  static const _green = Color(0xFF2E7D32);
  static const _background = Color(0xFFF1F8F1);

  final _repository = ActivityRepository();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _durationController = TextEditingController();
  final _notesController = TextEditingController();

  late Future<List<Activity>> _activitiesFuture;
  bool _loading = true;
  bool _busy = false;
  int? _editingId;
  DateTime _selectedDate = DateTime.now();
  Future<List<Activity>>? _notifiedLoadErrorFor;

  @override
  void initState() {
    super.initState();
    _activitiesFuture = _repository.list();
    _finishInitialLoad(_activitiesFuture);
  }

  Future<void> _finishInitialLoad(Future<List<Activity>> request) async {
    try {
      await request;
    } catch (_) {
      // FutureBuilder reports loading errors after the current frame.
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _reload({bool afterMutation = false}) async {
    if (_loading || (_busy && !afterMutation)) return;

    late final Future<List<Activity>> request;
    setState(() {
      _loading = true;
      request = _repository.list();
      _activitiesFuture = request;
    });

    try {
      await request;
    } catch (_) {
      // FutureBuilder renders the error and reports it after the current frame.
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _reportLoadError(Future<List<Activity>> failedRequest, Object error) {
    if (identical(_notifiedLoadErrorFor, failedRequest)) return;
    _notifiedLoadErrorFor = failedRequest;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_activitiesFuture, failedRequest)) return;
      _showMessage('Gagal memuat aktivitas: $error');
    });
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year + 5),
      helpText: 'Pilih tanggal aktivitas',
    );
    if (!mounted || picked == null) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _saveActivity() async {
    if (_busy || _loading || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _nameController.text.trim();
    final duration = int.parse(_durationController.text.trim());
    final notes = _notesController.text.trim();
    final editingId = _editingId;

    setState(() {
      _busy = true;
    });

    try {
      if (editingId == null) {
        await _repository.add(
          namaAktivitas: name,
          durasiMenit: duration,
          catatan: notes,
          tanggal: _selectedDate,
        );
      } else {
        await _repository.edit(
          id: editingId,
          namaAktivitas: name,
          durasiMenit: duration,
          catatan: notes,
          tanggal: _selectedDate,
        );
      }
      if (!mounted) return;

      _clearForm();
      _showMessage(
        editingId == null
            ? 'Aktivitas berhasil disimpan.'
            : 'Aktivitas berhasil diperbarui.',
      );
      await _reload(afterMutation: true);
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal menyimpan aktivitas: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _durationController.clear();
    _notesController.clear();
    setState(() {
      _editingId = null;
      _selectedDate = DateTime.now();
    });
  }

  void _editActivity(Activity activity) {
    if (_busy) return;
    final id = int.tryParse(activity['id'].toString());
    if (id == null) {
      _showMessage('ID aktivitas tidak valid.');
      return;
    }

    final parsedDate = DateTime.tryParse(activity['tanggal']?.toString() ?? '');
    setState(() {
      _editingId = id;
      _selectedDate = parsedDate == null
          ? DateTime.now()
          : DateTime(parsedDate.year, parsedDate.month, parsedDate.day);
      _nameController.text = activity['nama_aktivitas']?.toString() ?? '';
      _durationController.text = activity['durasi_menit']?.toString() ?? '';
      _notesController.text = activity['catatan']?.toString() ?? '';
    });
  }

  Future<void> _confirmRemove(Activity activity) async {
    if (_busy) return;
    final id = int.tryParse(activity['id'].toString());
    if (id == null) {
      _showMessage('ID aktivitas tidak valid.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus aktivitas?'),
        content: Text(
          'Aktivitas "${activity['nama_aktivitas'] ?? 'ini'}" akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;

    setState(() {
      _busy = true;
    });
    try {
      await _repository.remove(id);
      if (!mounted) return;

      if (_editingId == id) _clearForm();
      _showMessage('Aktivitas berhasil dihapus.');
      await _reload(afterMutation: true);
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal menghapus aktivitas: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() {
      _busy = true;
    });
    try {
      await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error) {
      if (mounted) _showMessage('Gagal keluar: ${error.message}');
    } catch (error) {
      if (mounted) _showMessage('Gagal keluar: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  String _dateLabel(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  DateTime? _parseDate(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  Widget _buildHeader(List<Activity>? activities) {
    final count = activities?.length;
    final totalMinutes = activities?.fold<int>(
      0,
      (total, activity) =>
          total + ((activity['durasi_menit'] as num?)?.toInt() ?? 0),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF2E7D32), Color(0xFF388E3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.monitor_heart_outlined,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SehatGo',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Langkah kecil, hidup lebih sehat.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _SummaryItem(
                  icon: Icons.favorite_border,
                  label: 'Total aktivitas',
                  value: count == null ? '—' : '$count',
                ),
              ),
              Container(width: 1, height: 42, color: Colors.white30),
              Expanded(
                child: _SummaryItem(
                  icon: Icons.timer_outlined,
                  label: 'Total durasi',
                  value: totalMinutes == null ? '—' : '$totalMinutes menit',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final editing = _editingId != null;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFE2EBE2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    editing ? Icons.edit_note : Icons.add_circle_outline,
                    color: _green,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      editing ? 'Edit aktivitas' : 'Catat aktivitas sehat',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                enabled: !_busy && !_loading,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Nama aktivitas',
                  hintText: 'Contoh: Jalan pagi',
                  prefixIcon: Icon(Icons.directions_walk),
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Nama aktivitas wajib diisi.';
                  if (name.length > 100) return 'Maksimal 100 karakter.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _durationController,
                enabled: !_busy && !_loading,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Durasi (menit)',
                  hintText: 'Contoh: 30',
                  prefixIcon: Icon(Icons.timer_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final duration = int.tryParse(value?.trim() ?? '');
                  if (duration == null) {
                    return 'Durasi wajib berupa bilangan bulat.';
                  }
                  if (duration < 1 || duration > 1440) {
                    return 'Durasi harus antara 1 sampai 1440 menit.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notesController,
                enabled: !_busy && !_loading,
                minLines: 2,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) => (value?.length ?? 0) > 2000
                    ? 'Maksimal 2000 karakter.'
                    : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _busy || _loading ? null : _pickDate,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text('Tanggal: ${_dateLabel(_selectedDate)}'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  alignment: Alignment.centerLeft,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy || _loading ? null : _saveActivity,
                icon: Icon(editing ? Icons.save_outlined : Icons.add),
                label: Text(
                  _busy
                      ? 'Memproses...'
                      : editing
                      ? 'Simpan aktivitas'
                      : 'Simpan aktivitas',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              if (editing) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _clearForm,
                  child: const Text('Batal edit'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistory(List<Activity> activities) {
    if (activities.isEmpty) {
      return Card(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFFE2EBE2)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
          child: Column(
            children: [
              Icon(
                Icons.health_and_safety_outlined,
                size: 52,
                color: Colors.green.shade600,
              ),
              const SizedBox(height: 12),
              Text(
                'Belum ada aktivitas sehat.',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              const Text('Mulai catat kebiasaan sehat hari ini.'),
            ],
          ),
        ),
      );
    }

    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFE2EBE2)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Row(
              children: [
                const Icon(Icons.history, color: _green),
                const SizedBox(width: 9),
                Text(
                  'Riwayat aktivitas',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${activities.length}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          for (var index = 0; index < activities.length; index++)
            _buildActivityTile(
              activities[index],
              last: index == activities.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _buildActivityTile(Activity activity, {required bool last}) {
    final name = activity['nama_aktivitas']?.toString() ?? 'Aktivitas';
    final duration = (activity['durasi_menit'] as num?)?.toInt() ?? 0;
    final date = _parseDate(activity['tanggal']);
    final notes = activity['catatan']?.toString() ?? '';
    final id = activity['id'];

    return Column(
      children: [
        ExpansionTile(
          key: ValueKey('activity-$id'),
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFE8F5E9),
            foregroundColor: _green,
            child: const Icon(Icons.favorite_outline),
          ),
          title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            '$duration menit  •  ${date == null ? 'Tanggal tidak valid' : _dateLabel(date)}',
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailLine(
                    icon: Icons.directions_walk,
                    label: 'Aktivitas',
                    value: name,
                  ),
                  _DetailLine(
                    icon: Icons.timer_outlined,
                    label: 'Durasi',
                    value: '$duration menit',
                  ),
                  _DetailLine(
                    icon: Icons.calendar_today_outlined,
                    label: 'Tanggal',
                    value: date == null ? 'Tidak valid' : _dateLabel(date),
                  ),
                  _DetailLine(
                    icon: Icons.notes_outlined,
                    label: 'Catatan',
                    value: notes.isEmpty ? 'Tidak ada catatan' : notes,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _editActivity(activity),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _confirmRemove(activity),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (!last) const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }

  Widget _buildActivityContent(AsyncSnapshot<List<Activity>> snapshot) {
    final activities = snapshot.data;
    if (snapshot.hasError) {
      _reportLoadError(_activitiesFuture, snapshot.error!);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(activities),
        const SizedBox(height: 18),
        _buildForm(),
        const SizedBox(height: 22),
        if (snapshot.connectionState == ConnectionState.waiting &&
            activities == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(color: _green)),
          )
        else if (snapshot.hasError)
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    color: Colors.deepOrange,
                    size: 38,
                  ),
                  const SizedBox(height: 8),
                  const Text('Riwayat gagal dimuat.'),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _loading || _busy
                        ? null
                        : () {
                            _reload();
                          },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          )
        else if (activities != null)
          _buildHistory(activities),
        if (snapshot.connectionState == ConnectionState.waiting &&
            activities != null)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(color: _green),
          ),
        const SizedBox(height: 20),
        const Center(
          child: Text(
            'Irfan Nur Iqbal · 152023142',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text(
          'SehatGo SDG3 - 142',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        titleSpacing: 12,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading || _busy
                ? null
                : () {
                    _reload();
                  },
            icon: const Icon(Icons.refresh),
          ),
          TextButton(
            onPressed: _busy ? null : _signOut,
            child: const Text('Keluar'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: FutureBuilder<List<Activity>>(
        future: _activitiesFuture,
        builder: (context, snapshot) => LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: constraints.maxWidth > 900 ? 820 : double.infinity,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                children: [_buildActivityContent(snapshot)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white70, size: 17),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF2E7D32), size: 19),
          const SizedBox(width: 9),
          SizedBox(
            width: 74,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const Text(':  '),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
