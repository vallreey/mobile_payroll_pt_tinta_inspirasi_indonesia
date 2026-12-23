import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'employee_location_tracking_service.dart';

class LocationTrackingPage extends StatefulWidget {
  const LocationTrackingPage({
    super.key,
    required this.isSuperAdmin,
    required this.onBack,
  });

  final bool isSuperAdmin;
  final VoidCallback onBack;

  @override
  State<LocationTrackingPage> createState() => _LocationTrackingPageState();
}

class _LocationTrackingPageState extends State<LocationTrackingPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  final _searchController = TextEditingController();
  final _mapKey = GlobalKey<_LeafletMapViewState>();
  Timer? _refreshTimer;
  TrackingData? _data;
  Object? _loadError;
  int? _selectedEmployeeId;
  MapPoint? _selectedMapPoint;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _refresh(),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      final data = await TrackingData.load(widget.isSuperAdmin);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loadError = null;
        if (_selectedEmployeeId != null &&
            !data.employees.any(
              (employee) => employee.id == _selectedEmployeeId,
            )) {
          _selectedEmployeeId = null;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  List<MapPoint> _mapPoints(TrackingData data) {
    final employeeNames = {
      for (final employee in data.employees) employee.id: employee.name,
    };
    final points = <MapPoint>[
      for (final record in data.latestRecords)
        MapPoint(
          latitude: record.latitude,
          longitude: record.longitude,
          title: employeeNames[record.employeeId] ?? 'Karyawan',
          description: record.displayDescription,
          kind: record.isSimulation ? 'simulation' : 'tracking',
          employeeId: record.employeeId,
        ),
      for (final goal in data.goals)
        MapPoint(
          latitude: goal.latitude,
          longitude: goal.longitude,
          title: goal.name,
          description: goal.employeeName,
          kind: 'goal',
          employeeId: goal.employeeId,
        ),
      for (final location in data.savedLocations)
        MapPoint(
          latitude: location.latitude,
          longitude: location.longitude,
          title: location.name,
          description: location.description,
          kind: 'saved',
        ),
    ];
    return points;
  }

  void _selectEmployee(TrackedEmployee employee) {
    setState(() => _selectedEmployeeId = employee.id);
    final record = _data?.latestRecords
        .where((item) => item.employeeId == employee.id)
        .firstOrNull;
    _viewEmployeeLocation(record);
  }

  void _viewEmployeeLocation(TrackingRecord? record) {
    if (record == null) {
      _showMessage('Karyawan ini belum memiliki data lokasi.');
      return;
    }
    _mapKey.currentState?.focus(record.latitude, record.longitude);
  }

  void _recenterMap(TrackingData data) {
    final selectedEmployeeId = _selectedEmployeeId;
    final record = selectedEmployeeId == null
        ? data.latestRecords.firstOrNull
        : data.latestRecords
              .where((item) => item.employeeId == selectedEmployeeId)
              .firstOrNull;
    if (record == null) {
      _showMessage(
        selectedEmployeeId == null
            ? 'Belum ada data lokasi untuk dipusatkan.'
            : 'Karyawan ini belum memiliki data lokasi.',
      );
      return;
    }
    _mapKey.currentState?.focus(record.latitude, record.longitude);
  }

  Future<void> _showEmployeeHistory(
    TrackedEmployee employee,
    TrackingRecord? latestRecord,
  ) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: EmployeeTrackingHistoryPage(
          employee: employee,
          initialDate: latestRecord?.recordedAt ?? DateTime.now(),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveLocation(TrackingData data) async {
    final point = _selectedMapPoint;
    final profileId = data.profileId;
    if (point == null) {
      _showMessage('Pilih titik pada peta terlebih dahulu.');
      return;
    }
    if (profileId == null) {
      _showMessage('Profil pengguna tidak ditemukan.');
      return;
    }

    final form = await _showLocationForm();
    if (form == null) return;
    try {
      await Supabase.instance.client.from('tbl_lokasi_kustom').insert({
        'nama_lokasi': form.name,
        'keterangan': form.description,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'id_pembuat': profileId,
      });
      if (!mounted) return;
      _showMessage('Lokasi berhasil disimpan.');
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan lokasi: $error');
    }
  }

  Future<void> _assignGoal(TrackingData data) async {
    final point = _selectedMapPoint;
    final profileId = data.profileId;
    if (point == null) {
      _showMessage('Pilih titik pada peta terlebih dahulu.');
      return;
    }
    if (profileId == null || data.employees.isEmpty) {
      _showMessage('Data pemberi tugas atau karyawan tidak tersedia.');
      return;
    }

    final form = await _showGoalForm(data.employees);
    if (form == null) return;
    try {
      await Supabase.instance.client.from('tbl_penugasan_lokasi_tujuan').insert(
        {
          'id_karyawan': form.employeeId,
          'nama_lokasi': form.name,
          'keterangan': form.description,
          'ikon': 'pin',
          'latitude': point.latitude,
          'longitude': point.longitude,
          'id_pemberi_tugas': profileId,
        },
      );
      if (!mounted) return;
      _showMessage('Tujuan berhasil ditambahkan.');
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      _showMessage('Gagal menambahkan tujuan: $error');
    }
  }

  Future<_LocationForm?> _showLocationForm() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final result = await showDialog<_LocationForm>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan lokasi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Nama lokasi'),
            ),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(
                context,
                _LocationForm(name, descriptionController.text.trim()),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    return result;
  }

  Future<_GoalForm?> _showGoalForm(List<TrackedEmployee> employees) async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    var employeeId = employees.first.id;
    final result = await showDialog<_GoalForm>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Tambah tujuan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: employeeId,
                  decoration: const InputDecoration(labelText: 'Karyawan'),
                  items: [
                    for (final employee in employees)
                      DropdownMenuItem(
                        value: employee.id,
                        child: Text(employee.name),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => employeeId = value);
                    }
                  },
                ),
                TextField(
                  controller: nameController,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Nama tujuan'),
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (opsional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                Navigator.pop(
                  context,
                  _GoalForm(
                    employeeId,
                    name,
                    descriptionController.text.trim(),
                  ),
                );
              },
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: data == null
              ? _loadError == null
                    ? const Center(
                        child: CircularProgressIndicator(color: _blue),
                      )
                    : _buildInitialError()
              : _buildContent(data),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back, color: _navy),
          ),
          const Expanded(
            child: Text(
              'Tracking Lokasi',
              style: TextStyle(
                color: _navy,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _isRefreshing ? null : _refresh,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, color: _navy),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: Color(0xFFD13B3B)),
            const SizedBox(height: 12),
            const Text(
              'Data tracking tidak dapat dimuat',
              style: TextStyle(color: _navy, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              _loadError.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(TrackingData data) {
    final points = _mapPoints(data);
    final filteredEmployees = data.employees
        .where(
          (employee) => employee.name.toLowerCase().contains(
            _searchController.text.trim().toLowerCase(),
          ),
        )
        .toList(growable: false);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pantau pembaruan lokasi GPS karyawan.',
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Live GPS',
                  style: TextStyle(
                    color: Color(0xFF14532D),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (_loadError != null) ...[
            const SizedBox(height: 12),
            _infoBanner('Refresh gagal: $_loadError', isError: true),
          ],
          const SizedBox(height: 16),
          _buildSummary(data),
          const SizedBox(height: 18),
          _buildMapCard(data, points),
          const SizedBox(height: 18),
          _buildActivityCard(data),
          const SizedBox(height: 18),
          _buildEmployeesCard(filteredEmployees, data),
        ],
      ),
    );
  }

  Widget _buildSummary(TrackingData data) {
    final recentCount = data.latestRecords
        .where((record) => record.isRecent)
        .length;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.65,
      children: [
        _statCard(
          'Karyawan dipantau',
          data.employees.length.toString(),
          'group.png',
          const Color(0xFFEFF6FF),
          _blue,
        ),
        _statCard(
          'Pembaruan <5 menit',
          recentCount.toString(),
          'sensors.png',
          const Color(0xFFDCFCE7),
          const Color(0xFF12883E),
        ),
        _statCard(
          'Tujuan aktif',
          data.goals.length.toString(),
          'location_on.png',
          const Color(0xFFFEF3C7),
          const Color(0xFFA56A07),
        ),
        _statCard(
          'Lokasi tersimpan',
          data.savedLocations.length.toString(),
          'apartment.png',
          const Color(0xFFDBEAFE),
          _navy,
        ),
      ],
    );
  }

  Widget _statCard(
    String label,
    String value,
    String icon,
    Color background,
    Color foreground,
  ) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Image.asset('assets/images/tracking_lokasi_assets/$icon'),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapCard(TrackingData data, List<MapPoint> points) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peta lokasi karyawan',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Pembaruan otomatis setiap 10 detik',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _mapKey.currentState?.fitAll(),
                icon: const Icon(Icons.center_focus_strong, size: 17),
                label: const Text('Lihat semua'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (widget.isSuperAdmin) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectedMapPoint == null
                      ? null
                      : () => _saveLocation(data),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 17),
                  label: const Text('Simpan lokasi'),
                ),
                FilledButton.icon(
                  onPressed: _selectedMapPoint == null || data.employees.isEmpty
                      ? null
                      : () => _assignGoal(data),
                  icon: const Icon(Icons.add_location, size: 17),
                  label: const Text('Tambah tujuan'),
                ),
                OutlinedButton.icon(
                  onPressed: data.employees.isEmpty
                      ? null
                      : () => _simulateTrackingRoute(data),
                  icon: const Icon(Icons.route_outlined, size: 17),
                  label: const Text('Simulasikan rute'),
                ),
                TextButton.icon(
                  onPressed: _deleteSimulatedTracking,
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Hapus simulasi'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Ketuk peta untuk memilih titik lokasi.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
            const SizedBox(height: 10),
          ] else if (data.currentEmployeeId != null) ...[
            _buildTrackingControls(data),
            const SizedBox(height: 10),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 280,
              child: Stack(
                children: [
                  _LeafletMapView(
                    key: _mapKey,
                    markers: points,
                    onPointSelected: (point) {
                      setState(() => _selectedMapPoint = point);
                    },
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      child: IconButton(
                        tooltip: 'Layar penuh',
                        onPressed: () => _showFullMap(points),
                        icon: const Icon(Icons.fullscreen, color: _navy),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      child: IconButton(
                        tooltip: 'Pusatkan lokasi',
                        onPressed: () => _recenterMap(data),
                        icon: const Icon(Icons.my_location, color: _blue),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Leaflet | © OpenStreetMap',
                style: TextStyle(color: _muted, fontSize: 10),
              ),
            ),
          ),
          if (_selectedMapPoint != null) ...[
            const SizedBox(height: 6),
            Text(
              'Titik dipilih: ${_selectedMapPoint!.latitude.toStringAsFixed(5)}, '
              '${_selectedMapPoint!.longitude.toStringAsFixed(5)}',
              style: const TextStyle(color: _blue, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTrackingControls(TrackingData data) {
    final service = EmployeeLocationTrackingService.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: service.isTracking,
      builder: (context, isTracking, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FilledButton.icon(
            onPressed: () => _toggleEmployeeTracking(data, service),
            icon: Icon(
              isTracking ? Icons.stop_circle_outlined : Icons.my_location,
            ),
            label: Text(
              isTracking ? 'Berhenti berbagi lokasi' : 'Mulai berbagi lokasi',
            ),
            style: FilledButton.styleFrom(
              backgroundColor: isTracking ? const Color(0xFFB91C1C) : _blue,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isTracking
                ? 'Lokasi diperbarui saat aplikasi berjalan di latar. Notifikasi mengikuti izin sistem.'
                : 'Pelacakan hanya dimulai setelah Anda memberi izin dan menekan tombol ini.',
            style: const TextStyle(color: _muted, fontSize: 11),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: service.errorMessage,
            builder: (context, error, _) => error == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      error,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 11,
                      ),
                    ),
                  ),
          ),
          ValueListenableBuilder<String?>(
            valueListenable: service.warningMessage,
            builder: (context, warning, _) => warning == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      warning,
                      style: const TextStyle(
                        color: Color(0xFF92400E),
                        fontSize: 11,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleEmployeeTracking(
    TrackingData data,
    EmployeeLocationTrackingService service,
  ) async {
    try {
      if (service.isTracking.value) {
        await service.stop();
        if (mounted) _showMessage('Berbagi lokasi dihentikan.');
      } else {
        await service.start(data.currentEmployeeId!);
        if (mounted) _showMessage('Berbagi lokasi dimulai.');
      }
    } catch (error) {
      if (mounted) _showMessage('Gagal mengubah tracking lokasi: $error');
    }
  }

  Future<void> _simulateTrackingRoute(TrackingData data) async {
    final employee =
        data.employees
            .where((item) => item.id == _selectedEmployeeId)
            .firstOrNull ??
        data.employees.first;
    final lastPoint = data.latestRecords
        .where((record) => record.employeeId == employee.id)
        .firstOrNull;
    final simulationId = DateTime.now().millisecondsSinceEpoch.toRadixString(
      36,
    );
    final route = TrackingData.simulatedRoute(
      employeeId: employee.id,
      startLatitude: lastPoint?.latitude ?? -7.4243,
      startLongitude: lastPoint?.longitude ?? 109.2302,
      simulationId: simulationId,
    );
    try {
      await Supabase.instance.client
          .from('tbl_tracking_lokasi')
          .insert(route.map((record) => record.toInsertMap()).toList());
      if (!mounted) return;
      setState(() => _selectedEmployeeId = employee.id);
      _showMessage('Rute simulasi berhasil dibuat untuk ${employee.name}.');
      await _refresh();
    } catch (error) {
      if (mounted) _showMessage('Gagal membuat simulasi: $error');
    }
  }

  Future<void> _deleteSimulatedTracking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus data simulasi?'),
        content: const Text(
          'Semua titik bertanda SIMULASI pada tracking lokasi akan dihapus. '
          'Data lokasi asli tidak akan berubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await Supabase.instance.client
          .from('tbl_tracking_lokasi')
          .delete()
          .like('keterangan', '[SIMULASI:%');
      if (!mounted) return;
      _showMessage('Data simulasi berhasil dihapus.');
      await _refresh();
    } catch (error) {
      if (mounted) _showMessage('Gagal menghapus data simulasi: $error');
    }
  }

  Future<void> _showFullMap(List<MapPoint> points) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Peta lokasi karyawan'),
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
          body: _LeafletMapView(markers: points),
        ),
      ),
    );
  }

  Widget _buildActivityCard(TrackingData data) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Aktivitas lokasi',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Pembaruan GPS terbaru',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
          const SizedBox(height: 8),
          if (data.latestRecords.isEmpty)
            _emptyMessage('Belum ada data lokasi GPS.')
          else
            for (final record in data.latestRecords.take(5))
              _activityRow(record, data),
        ],
      ),
    );
  }

  Widget _activityRow(TrackingRecord record, TrackingData data) {
    final employee = data.employees
        .where((item) => item.id == record.employeeId)
        .firstOrNull;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              record.timeLabel,
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          CircleAvatar(
            radius: 17,
            backgroundColor: const Color(0xFFEFF6FF),
            child: Text(
              _initials(employee?.name ?? 'K'),
              style: const TextStyle(
                color: _blue,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employee?.name ?? 'Karyawan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  record.displayDescription.isEmpty
                      ? 'Lokasi GPS diterima'
                      : record.displayDescription,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _statusBadge(
            record.isSimulation
                ? 'Simulasi'
                : record.isRecent
                ? 'Baru'
                : 'Data lama',
            record.isRecent,
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(TrackedEmployee? employee, TrackingRecord? record) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detail lokasi',
                      style: TextStyle(
                        color: _navy,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Karyawan yang dipilih',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (record != null)
                _statusBadge(
                  record.isSimulation
                      ? 'Simulasi'
                      : record.isRecent
                      ? 'Live'
                      : 'Data lama',
                  record.isRecent,
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (employee == null)
            _emptyMessage('Pilih karyawan untuk melihat detail lokasi.')
          else ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFFEFF6FF),
                  child: Text(
                    _initials(employee.name),
                    style: const TextStyle(
                      color: _blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        employee.name,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        employee.jobTitle ?? '—',
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailValue(
              'Tujuan',
              record == null || record.displayDescription.isEmpty
                  ? '—'
                  : record.displayDescription,
            ),
            const SizedBox(height: 10),
            _detailValue(
              'Pembaruan',
              record == null
                  ? 'Belum ada data'
                  : _relativeTime(record.recordedAt),
            ),
            const SizedBox(height: 10),
            _detailValue(
              'Koordinat',
              record == null
                  ? '—'
                  : '${record.latitude.toStringAsFixed(6)}, '
                        '${record.longitude.toStringAsFixed(6)}',
            ),
            if (record != null && !record.isRecent) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Lokasi mungkin sudah tidak aktual; terakhir diterima '
                  '${_relativeTime(record.recordedAt)}.',
                  style: const TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: record == null
                    ? null
                    : () => _viewEmployeeLocation(record),
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('Lihat Lokasi'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _blue,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: Color(0xFFBFDBFE)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _showEmployeeHistory(employee, record),
                style: FilledButton.styleFrom(
                  foregroundColor: const Color(0xFF4338CA),
                  backgroundColor: const Color(0xFFEEF2FF),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text('Lihat Detail'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailValue(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontSize: 12),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: _navy,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmployeesCard(
    List<TrackedEmployee> employees,
    TrackingData data,
  ) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daftar karyawan',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pilih nama untuk melihat lokasi terakhir.',
            style: TextStyle(color: _muted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari nama karyawan...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (employees.isEmpty)
            _emptyMessage('Tidak ada karyawan yang cocok.')
          else
            for (final employee in employees) _employeeTile(employee, data),
        ],
      ),
    );
  }

  Widget _employeeTile(TrackedEmployee employee, TrackingData data) {
    final record = data.latestRecords
        .where((item) => item.employeeId == employee.id)
        .firstOrNull;
    final selected = employee.id == _selectedEmployeeId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          Material(
            color: selected ? const Color(0xFFEFF6FF) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _selectEmployee(employee),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  border: Border.all(color: selected ? _blue : _border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFEFF6FF),
                      child: Text(
                        _initials(employee.name),
                        style: const TextStyle(
                          color: _blue,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            employee.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            record == null
                                ? employee.jobTitle ?? 'Belum ada data lokasi'
                                : '${employee.jobTitle ?? 'Karyawan'} · ${record.timeLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.expand_less : Icons.chevron_right,
                      color: _muted,
                      size: 19,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (selected) ...[
            const SizedBox(height: 8),
            _buildDetailsCard(employee, record),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(String label, bool recent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: recent ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: recent ? const Color(0xFF14532D) : _muted,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _emptyMessage(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 12),
        ),
      ),
    );
  }

  Widget _infoBanner(String text, {bool isError = false}) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFEF2F2) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isError ? const Color(0xFF991B1B) : _blue,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'K';
    return parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
              .toUpperCase();
  }
}

class TrackingData {
  const TrackingData({
    required this.employees,
    required this.latestRecords,
    required this.goals,
    required this.savedLocations,
    required this.profileId,
    required this.currentEmployeeId,
  });

  final List<TrackedEmployee> employees;
  final List<TrackingRecord> latestRecords;
  final List<TrackingGoal> goals;
  final List<SavedLocation> savedLocations;
  final int? profileId;
  final int? currentEmployeeId;

  static Future<TrackingData> load(bool isSuperAdmin) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final employeeRows = await client
        .from('tbl_karyawan')
        .select('id_karyawan,id_pengguna,nama_lengkap,jabatan,status')
        .eq('status', 'aktif')
        .order('nama_lengkap');
    final employees = employeeRows
        .map(TrackedEmployee.fromMap)
        .toList(growable: false);

    final trackingRows = await client
        .from('tbl_tracking_lokasi')
        .select(
          'id_tracking,id_karyawan,tanggal,waktu,latitude,longitude,keterangan,created_at',
        )
        .order('tanggal', ascending: false)
        .order('waktu', ascending: false)
        .limit(500);
    final employeeIds = employees.map((employee) => employee.id).toSet();
    final latestRecords = latestRecordsFromRows(
      trackingRows: trackingRows,
      employeeIds: employeeIds,
    );

    final goalRows = await client
        .from('tbl_penugasan_lokasi_tujuan')
        .select(
          'id_tujuan,id_karyawan,nama_lokasi,keterangan,latitude,longitude,created_at',
        )
        .order('created_at', ascending: false);
    final employeeNames = {
      for (final employee in employees) employee.id: employee.name,
    };
    final goals = goalRows
        .map(
          (row) => TrackingGoal.fromMap(
            row,
            employeeName: employeeNames[_toInt(row['id_karyawan'])] ?? '',
          ),
        )
        .toList(growable: false);

    final savedLocations = <SavedLocation>[];
    if (isSuperAdmin) {
      final locationRows = await client
          .from('tbl_lokasi_kustom')
          .select('id_lokasi,nama_lokasi,keterangan,latitude,longitude')
          .order('nama_lokasi');
      savedLocations.addAll(locationRows.map(SavedLocation.fromMap));
    }

    final profile = await client
        .from('tbl_pengguna')
        .select('id_pengguna')
        .eq('auth_id', user.id)
        .maybeSingle();
    final profileId = profile == null ? null : _toInt(profile['id_pengguna']);
    final currentEmployeeId = employees
        .where((employee) => employee.userId == profileId)
        .firstOrNull
        ?.id;

    return TrackingData(
      employees: employees,
      latestRecords: latestRecords,
      goals: goals,
      savedLocations: savedLocations,
      profileId: profileId,
      currentEmployeeId: currentEmployeeId,
    );
  }

  static List<TrackingRecord> latestRecordsFromRows({
    required Iterable<Map<String, dynamic>> trackingRows,
    required Set<int> employeeIds,
  }) {
    final latestByEmployee = <int, TrackingRecord>{};

    void consider(TrackingRecord record) {
      if (!employeeIds.contains(record.employeeId) ||
          record.latitude < -90 ||
          record.latitude > 90 ||
          record.longitude < -180 ||
          record.longitude > 180) {
        return;
      }
      final current = latestByEmployee[record.employeeId];
      if (current == null || record.recordedAt.isAfter(current.recordedAt)) {
        latestByEmployee[record.employeeId] = record;
      }
    }

    for (final row in trackingRows) {
      final latitude = _toDouble(row['latitude']);
      final longitude = _toDouble(row['longitude']);
      final record = TrackingRecord.fromMap(row);
      if (latitude == null ||
          longitude == null ||
          record.isAttendanceBreadcrumb) {
        continue;
      }
      consider(record);
    }

    return latestByEmployee.values.toList(growable: false)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  static List<TrackingRecord> simulatedRoute({
    required int employeeId,
    required double startLatitude,
    required double startLongitude,
    required String simulationId,
    DateTime? now,
  }) {
    const offsets = <(double, double)>[
      (0, 0),
      (0.0012, 0.0007),
      (0.0024, 0.0016),
      (0.0031, 0.0028),
      (0.0022, 0.0040),
      (0.0007, 0.0047),
      (-0.0005, 0.0037),
      (-0.0014, 0.0024),
      (-0.0008, 0.0011),
      (0.0001, 0.0002),
    ];
    final startedAt = now ?? DateTime.now();
    return [
      for (var index = 0; index < offsets.length; index++)
        TrackingRecord(
          employeeId: employeeId,
          latitude: startLatitude + offsets[index].$1,
          longitude: startLongitude + offsets[index].$2,
          locationDescription: '[SIMULASI:$simulationId] Titik ${index + 1}',
          recordedAt: startedAt.subtract(
            Duration(minutes: (offsets.length - index - 1) * 3),
          ),
          isSimulation: true,
        ),
    ];
  }
}

class TrackedEmployee {
  const TrackedEmployee({
    required this.id,
    required this.userId,
    required this.name,
    required this.jobTitle,
  });

  final int id;
  final int? userId;
  final String name;
  final String? jobTitle;

  factory TrackedEmployee.fromMap(Map<String, dynamic> row) {
    return TrackedEmployee(
      id: _toInt(row['id_karyawan']) ?? 0,
      userId: _toInt(row['id_pengguna']),
      name: row['nama_lengkap']?.toString() ?? 'Karyawan',
      jobTitle: row['jabatan']?.toString(),
    );
  }
}

class TrackingRecord {
  const TrackingRecord({
    required this.employeeId,
    required this.latitude,
    required this.longitude,
    required this.locationDescription,
    required this.recordedAt,
    this.isSimulation = false,
  });

  final int employeeId;
  final double latitude;
  final double longitude;
  final String locationDescription;
  final DateTime recordedAt;
  final bool isSimulation;

  String get displayDescription =>
      locationDescription.replaceFirst(RegExp(r'^\[SIMULASI:[^\]]+\]\s*'), '');

  bool get isRecent =>
      DateTime.now().difference(recordedAt).inMinutes.abs() < 5;

  bool get isAttendanceBreadcrumb =>
      locationDescription.startsWith('Check-in di ') ||
      locationDescription.startsWith('Check-out di ');

  String get dateLabel => _formatDate(recordedAt);
  String get timeLabel => _formatTime(recordedAt);

  factory TrackingRecord.fromMap(Map<String, dynamic> row) {
    final date = row['tanggal']?.toString() ?? '';
    final time = row['waktu']?.toString() ?? '';
    final recordedAt =
        DateTime.tryParse('${date}T$time') ??
        DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return TrackingRecord(
      employeeId: _toInt(row['id_karyawan']) ?? 0,
      latitude: _toDouble(row['latitude']) ?? 0,
      longitude: _toDouble(row['longitude']) ?? 0,
      locationDescription: row['keterangan']?.toString() ?? '',
      recordedAt: recordedAt,
      isSimulation: (row['keterangan']?.toString() ?? '').startsWith(
        '[SIMULASI:',
      ),
    );
  }

  Map<String, Object> toInsertMap() => {
    'id_karyawan': employeeId,
    'tanggal':
        '${recordedAt.year.toString().padLeft(4, '0')}-'
        '${recordedAt.month.toString().padLeft(2, '0')}-'
        '${recordedAt.day.toString().padLeft(2, '0')}',
    'waktu':
        '${recordedAt.hour.toString().padLeft(2, '0')}:'
        '${recordedAt.minute.toString().padLeft(2, '0')}:'
        '${recordedAt.second.toString().padLeft(2, '0')}',
    'latitude': double.parse(latitude.toStringAsFixed(7)),
    'longitude': double.parse(longitude.toStringAsFixed(7)),
    'keterangan': locationDescription,
  };
}

class EmployeeTrackingHistoryPage extends StatefulWidget {
  const EmployeeTrackingHistoryPage({
    super.key,
    required this.employee,
    required this.initialDate,
  });

  final TrackedEmployee employee;
  final DateTime initialDate;

  @override
  State<EmployeeTrackingHistoryPage> createState() =>
      _EmployeeTrackingHistoryPageState();
}

class _EmployeeTrackingHistoryPageState
    extends State<EmployeeTrackingHistoryPage> {
  static const _blue = Color(0xFF2563EB);
  static const _navy = Color(0xFF172554);
  static const _muted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  final _mapKey = GlobalKey<_LeafletMapViewState>();
  late DateTime _selectedDate;
  late Future<List<TrackingRecord>> _records;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _records = _loadRecords();
  }

  Future<List<TrackingRecord>> _loadRecords() async {
    final rows = await Supabase.instance.client
        .from('tbl_tracking_lokasi')
        .select(
          'id_tracking,id_karyawan,tanggal,waktu,latitude,longitude,keterangan,created_at',
        )
        .eq('id_karyawan', widget.employee.id)
        .eq('tanggal', _dateKey(_selectedDate))
        .order('waktu')
        .limit(1000);
    return rows
        .map(TrackingRecord.fromMap)
        .where((record) => !record.isAttendanceBreadcrumb)
        .toList(growable: false);
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
      _records = _loadRecords();
    });
  }

  void _showToday() {
    setState(() {
      final now = DateTime.now();
      _selectedDate = DateTime(now.year, now.month, now.day);
      _records = _loadRecords();
    });
  }

  List<MapPoint> _routeMarkers(List<TrackingRecord> records) {
    return [
      for (var index = 0; index < records.length; index++)
        MapPoint(
          latitude: records[index].latitude,
          longitude: records[index].longitude,
          title: index == 0
              ? 'Mulai'
              : index == records.length - 1
              ? 'Akhir'
              : 'Kunjungan',
          description:
              '${records[index].timeLabel}'
              '${records[index].isSimulation ? ' · Simulasi' : ''}'
              '${records[index].displayDescription.isEmpty ? '' : ' · ${records[index].displayDescription}'}',
          kind: index == 0
              ? 'start'
              : index == records.length - 1
              ? 'end'
              : 'visit',
          employeeId: widget.employee.id,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat perjalanan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            Text(
              widget.employee.name,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Tutup',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: FutureBuilder<List<TrackingRecord>>(
        future: _records,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _historyMessage(
              'Riwayat lokasi gagal dimuat.\n${snapshot.error}',
              onRetry: () => setState(() => _records = _loadRecords()),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: _blue));
          }
          return _buildHistory(snapshot.data!);
        },
      ),
    );
  }

  Widget _buildHistory(List<TrackingRecord> records) {
    final markers = _routeMarkers(records);
    final distanceMeters = _distanceMeters(records);
    final duration = records.length < 2
        ? Duration.zero
        : records.last.recordedAt.difference(records.first.recordedAt);
    final uniqueLocations = records
        .map(
          (record) =>
              '${record.latitude.toStringAsFixed(5)},'
              '${record.longitude.toStringAsFixed(5)}',
        )
        .toSet()
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(_dateLabel(_selectedDate)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _navy,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _showToday,
                child: const Text('Hari ini'),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: Text(
                '${records.length} titik GPS · ${_dateLabel(_selectedDate)}',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: _border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 340,
                    child: _LeafletMapView(
                      key: _mapKey,
                      markers: markers,
                      routePoints: markers,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _LegendItem(color: Color(0xFF12883E), label: 'Awal'),
                    _LegendItem(color: Color(0xFFF59E0B), label: 'Kunjungan'),
                    _LegendItem(color: Color(0xFFD13B3B), label: 'Akhir'),
                    _LegendItem(color: Color(0xFF7C3AED), label: 'Live'),
                    if (records.any((record) => record.isSimulation))
                      _LegendItem(
                        color: Color(0xFF9333EA),
                        label: 'Data simulasi',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Leaflet | © OpenStreetMap',
                    style: TextStyle(color: _muted, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 1.8,
            children: [
              _historyMetric('Jarak tercatat', _distanceLabel(distanceMeters)),
              _historyMetric('Durasi tercatat', _durationLabel(duration)),
              _historyMetric('Lokasi dikunjungi', '$uniqueLocations'),
              _historyMetric(
                'Mulai – selesai',
                records.isEmpty
                    ? '—'
                    : '${records.first.timeLabel} – ${records.last.timeLabel}',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _historyStatus(records),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Timeline perjalanan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${records.length} aktivitas',
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (records.isEmpty)
            _historyMessage('Tidak ada data lokasi pada tanggal ini.')
          else
            for (var index = 0; index < records.length && index < 100; index++)
              _timelineItem(records[index], index, records.length),
          if (records.length > 100)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Menampilkan 100 dari ${records.length} titik GPS.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyMetric(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _muted, fontSize: 10),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _navy,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyStatus(List<TrackingRecord> records) {
    if (records.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Belum ada pembaruan lokasi untuk tanggal ini.',
          style: TextStyle(color: _muted, fontSize: 12),
        ),
      );
    }

    final latest = records.last;
    final status = latest.isRecent
        ? 'Lokasi terakhir diperbarui ${_relativeTime(latest.recordedAt)}.'
        : 'Terakhir tercatat ${latest.timeLabel}; pembaruan lebih dari 5 menit.';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(color: _muted, fontSize: 12),
          children: [
            const TextSpan(
              text: 'Status lokasi terakhir: ',
              style: TextStyle(color: _navy, fontWeight: FontWeight.w600),
            ),
            TextSpan(text: status),
            TextSpan(
              text:
                  '\n${latest.latitude.toStringAsFixed(6)}, '
                  '${latest.longitude.toStringAsFixed(6)}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _timelineItem(TrackingRecord record, int index, int recordCount) {
    final isFirst = index == 0;
    final isLast = index == recordCount - 1;
    final color = isFirst
        ? const Color(0xFF12883E)
        : isLast
        ? const Color(0xFFD13B3B)
        : const Color(0xFFF59E0B);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.location_on, color: color, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFirst
                      ? 'Titik awal'
                      : isLast
                      ? 'Titik akhir'
                      : 'Titik GPS',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${record.timeLabel} · '
                  '${record.latitude.toStringAsFixed(6)}, '
                  '${record.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(color: _muted, fontSize: 10),
                ),
                if (record.isSimulation)
                  const Text(
                    'Data simulasi',
                    style: TextStyle(
                      color: Color(0xFF9333EA),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (record.displayDescription.isNotEmpty)
                  Text(
                    record.displayDescription,
                    style: const TextStyle(color: _muted, fontSize: 10),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: () =>
                _mapKey.currentState?.focus(record.latitude, record.longitude),
            child: const Text('Lihat Lokasi'),
          ),
        ],
      ),
    );
  }

  Widget _historyMessage(String message, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  double _distanceMeters(List<TrackingRecord> records) {
    var distance = 0.0;
    for (var index = 1; index < records.length; index++) {
      distance += _distanceBetween(records[index - 1], records[index]);
    }
    return distance;
  }

  double _distanceBetween(TrackingRecord from, TrackingRecord to) {
    const earthRadius = 6371000.0;
    final latitudeDelta = _radians(to.latitude - from.latitude);
    final longitudeDelta = _radians(to.longitude - from.longitude);
    final a =
        math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(_radians(from.latitude)) *
            math.cos(_radians(to.latitude)) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _radians(double degrees) => degrees * math.pi / 180;

  String _distanceLabel(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';

  String _durationLabel(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours} jam ${duration.inMinutes.remainder(60)} mnt';
    }
    return '${duration.inMinutes} mnt';
  }

  String _dateLabel(DateTime date) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class TrackingGoal {
  const TrackingGoal({
    required this.employeeId,
    required this.employeeName,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  final int employeeId;
  final String employeeName;
  final String name;
  final String description;
  final double latitude;
  final double longitude;

  factory TrackingGoal.fromMap(
    Map<String, dynamic> row, {
    required String employeeName,
  }) {
    return TrackingGoal(
      employeeId: _toInt(row['id_karyawan']) ?? 0,
      employeeName: employeeName,
      name: row['nama_lokasi']?.toString() ?? 'Tujuan',
      description: row['keterangan']?.toString() ?? '',
      latitude: _toDouble(row['latitude']) ?? 0,
      longitude: _toDouble(row['longitude']) ?? 0,
    );
  }
}

class SavedLocation {
  const SavedLocation({
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String description;
  final double latitude;
  final double longitude;

  factory SavedLocation.fromMap(Map<String, dynamic> row) {
    return SavedLocation(
      name: row['nama_lokasi']?.toString() ?? 'Lokasi',
      description: row['keterangan']?.toString() ?? '',
      latitude: _toDouble(row['latitude']) ?? 0,
      longitude: _toDouble(row['longitude']) ?? 0,
    );
  }
}

class MapPoint {
  const MapPoint({
    required this.latitude,
    required this.longitude,
    required this.title,
    required this.description,
    required this.kind,
    this.employeeId,
  });

  final double latitude;
  final double longitude;
  final String title;
  final String description;
  final String kind;
  final int? employeeId;

  Map<String, Object?> toMap() => {
    'latitude': latitude,
    'longitude': longitude,
    'title': title,
    'description': description,
    'kind': kind,
  };
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
        ),
      ],
    );
  }
}

class _LocationForm {
  const _LocationForm(this.name, this.description);

  final String name;
  final String description;
}

class _GoalForm {
  const _GoalForm(this.employeeId, this.name, this.description);

  final int employeeId;
  final String name;
  final String description;
}

class _LeafletMapView extends StatefulWidget {
  const _LeafletMapView({
    super.key,
    required this.markers,
    this.routePoints = const [],
    this.onPointSelected,
  });

  final List<MapPoint> markers;
  final List<MapPoint> routePoints;
  final ValueChanged<MapPoint>? onPointSelected;

  @override
  State<_LeafletMapView> createState() => _LeafletMapViewState();
}

class _LeafletMapViewState extends State<_LeafletMapView> {
  late final WebViewController _controller;
  bool _ready = false;
  List<double>? _pendingFocus;
  bool _pendingFitAll = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('TrackingMap', onMessageReceived: _onMapMessage)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _ready = true;
            _syncMarkers();
            final pendingFocus = _pendingFocus;
            if (pendingFocus != null) {
              focus(pendingFocus[0], pendingFocus[1]);
              _pendingFocus = null;
            } else if (_pendingFitAll) {
              fitAll();
              _pendingFitAll = false;
            }
          },
        ),
      )
      ..loadHtmlString(_leafletHtml);
  }

  @override
  void didUpdateWidget(covariant _LeafletMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_signature(oldWidget.markers) != _signature(widget.markers) ||
        _signature(oldWidget.routePoints) != _signature(widget.routePoints)) {
      _syncMarkers();
    }
  }

  void _onMapMessage(JavaScriptMessage message) {
    final payload = jsonDecode(message.message);
    if (payload is! Map<String, dynamic> ||
        payload['type'] != 'selectedPoint') {
      return;
    }
    final latitude = _toDouble(payload['latitude']);
    final longitude = _toDouble(payload['longitude']);
    if (latitude == null || longitude == null) return;
    widget.onPointSelected?.call(
      MapPoint(
        latitude: latitude,
        longitude: longitude,
        title: 'Titik peta',
        description: '',
        kind: 'selected',
      ),
    );
  }

  void _syncMarkers() {
    if (!_ready) return;
    final markers = jsonEncode(
      widget.markers.map((point) => point.toMap()).toList(growable: false),
    );
    final route = jsonEncode(
      widget.routePoints.map((point) => point.toMap()).toList(growable: false),
    );
    _controller.runJavaScript(
      'window.setTrackingMarkers(${jsonEncode(markers)}, ${jsonEncode(route)});',
    );
  }

  String _signature(List<MapPoint> points) =>
      jsonEncode(points.map((point) => point.toMap()).toList(growable: false));

  void focus(double latitude, double longitude) {
    if (!_ready) {
      _pendingFocus = [latitude, longitude];
      return;
    }
    _controller.runJavaScript(
      'window.focusTrackingPoint($latitude, $longitude);',
    );
  }

  void fitAll() {
    if (!_ready) {
      _pendingFitAll = true;
      return;
    }
    _controller.runJavaScript('window.fitTrackingMarkers();');
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}

const _leafletHtml = '''
<!doctype html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css">
  <style>
    html, body, #map { height: 100%; width: 100%; margin: 0; padding: 0; }
    .leaflet-container { font-family: Arial, sans-serif; }
  </style>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
</head>
<body>
  <div id="map"></div>
  <script>
    const map = L.map('map', { zoomControl: true }).setView([-2.5, 118], 4);
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; OpenStreetMap contributors'
    }).addTo(map);
    const markerLayer = L.featureGroup().addTo(map);
    const markerColors = {
      tracking: '#2563EB',
      simulation: '#9333EA',
      goal: '#1E40AF',
      saved: '#12883E',
      selected: '#D13B3B',
      start: '#12883E',
      visit: '#F59E0B',
      end: '#D13B3B'
    };
    const routeLayer = L.polyline([], {
      color: '#7C3AED',
      weight: 4,
      opacity: 0.8
    }).addTo(map);
    window.setTrackingMarkers = function(rawMarkers, rawRoute) {
      const markers = JSON.parse(rawMarkers);
      const route = JSON.parse(rawRoute);
      markerLayer.clearLayers();
      routeLayer.setLatLngs(route.map(function(point) {
        return [point.latitude, point.longitude];
      }));
      markers.forEach(function(point) {
        const marker = L.circleMarker(
          [point.latitude, point.longitude],
          {
            radius: point.kind === 'tracking' || point.kind === 'start' ||
              point.kind === 'end' ? 8 : 7,
            color: '#FFFFFF',
            weight: 2,
            fillColor: markerColors[point.kind] || '#2563EB',
            fillOpacity: 1
          }
        ).addTo(markerLayer);
        const popup = document.createElement('div');
        const title = document.createElement('strong');
        title.textContent = point.title || 'Lokasi';
        popup.appendChild(title);
        if (point.description) {
          const detail = document.createElement('div');
          detail.textContent = point.description;
          popup.appendChild(detail);
        }
        marker.bindPopup(popup);
      });
      if (route.length > 0 || markers.length > 0) window.fitTrackingMarkers();
    };
    window.fitTrackingMarkers = function() {
      const bounds = L.latLngBounds([]);
      if (markerLayer.getLayers().length > 0) bounds.extend(markerLayer.getBounds());
      if (routeLayer.getLatLngs().length > 0) bounds.extend(routeLayer.getBounds());
      if (bounds.isValid()) map.fitBounds(bounds, { padding: [24, 24], maxZoom: 15 });
    };
    window.focusTrackingPoint = function(latitude, longitude) {
      map.setView([latitude, longitude], 16);
    };
    map.on('click', function(event) {
      TrackingMap.postMessage(JSON.stringify({
        type: 'selectedPoint',
        latitude: event.latlng.lat,
        longitude: event.latlng.lng
      }));
    });
  </script>
</body>
</html>
''';

int? _toInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

String _formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/'
    '${date.month.toString().padLeft(2, '0')}/${date.year}';

String _formatTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

String _relativeTime(DateTime date) {
  final difference = DateTime.now().difference(date);
  if (difference.isNegative || difference.inMinutes < 1) return 'Baru saja';
  if (difference.inMinutes < 60) return '${difference.inMinutes} menit lalu';
  if (difference.inHours < 24) return '${difference.inHours} jam lalu';
  return '${difference.inDays} hari lalu';
}
