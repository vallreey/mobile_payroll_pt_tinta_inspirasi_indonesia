import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
          description: record.locationDescription,
          kind: 'tracking',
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

  void _focusEmployee(TrackedEmployee employee, TrackingData data) {
    setState(() => _selectedEmployeeId = employee.id);
    for (final record in data.latestRecords) {
      if (record.employeeId == employee.id) {
        _mapKey.currentState?.focus(record.latitude, record.longitude);
        break;
      }
    }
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
    final selectedEmployee = data.employees
        .where((employee) => employee.id == _selectedEmployeeId)
        .firstOrNull;
    final selectedRecord = selectedEmployee == null
        ? null
        : data.latestRecords
              .where((record) => record.employeeId == selectedEmployee.id)
              .firstOrNull;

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
          _buildDetailsCard(selectedEmployee, selectedRecord),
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
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Ketuk peta untuk memilih titik lokasi.',
              style: TextStyle(color: _muted, fontSize: 11),
            ),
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
                  record.locationDescription.isEmpty
                      ? 'Lokasi GPS diterima'
                      : record.locationDescription,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _statusBadge(record.isRecent ? 'Baru' : 'Data lama', record.isRecent),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(TrackedEmployee? employee, TrackingRecord? record) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detail lokasi',
            style: TextStyle(
              color: _navy,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          if (employee == null)
            _emptyMessage('Pilih karyawan untuk melihat detail lokasi.')
          else if (record == null)
            _emptyMessage('${employee.name} belum memiliki data lokasi.')
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employee.name,
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pembaruan: ${record.dateLabel} ${record.timeLabel}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                Text(
                  'Koordinat: ${record.latitude.toStringAsFixed(6)}, '
                  '${record.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
                if (record.locationDescription.isNotEmpty)
                  Text(
                    record.locationDescription,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
              ],
            ),
        ],
      ),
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
      child: Material(
        color: selected ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _focusEmployee(employee, data),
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
                const Icon(Icons.chevron_right, color: _muted, size: 19),
              ],
            ),
          ),
        ),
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
  });

  final List<TrackedEmployee> employees;
  final List<TrackingRecord> latestRecords;
  final List<TrackingGoal> goals;
  final List<SavedLocation> savedLocations;
  final int? profileId;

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
        .order('created_at', ascending: false)
        .limit(500);
    final employeeIds = employees.map((employee) => employee.id).toSet();
    final latestByEmployee = <int, TrackingRecord>{};
    for (final row in trackingRows) {
      final record = TrackingRecord.fromMap(row);
      if (employeeIds.contains(record.employeeId)) {
        latestByEmployee.putIfAbsent(record.employeeId, () => record);
      }
    }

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

    return TrackingData(
      employees: employees,
      latestRecords: latestByEmployee.values.toList(growable: false)
        ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt)),
      goals: goals,
      savedLocations: savedLocations,
      profileId: profileId,
    );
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
  });

  final int employeeId;
  final double latitude;
  final double longitude;
  final String locationDescription;
  final DateTime recordedAt;

  bool get isRecent =>
      DateTime.now().difference(recordedAt).inMinutes.abs() < 5;

  String get dateLabel => _formatDate(recordedAt);
  String get timeLabel => _formatTime(recordedAt);

  factory TrackingRecord.fromMap(Map<String, dynamic> row) {
    final date = row['tanggal']?.toString() ?? '';
    final time = row['waktu']?.toString() ?? '';
    final recordedAt =
        DateTime.tryParse(row['created_at']?.toString() ?? '') ??
        DateTime.tryParse('${date}T$time') ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return TrackingRecord(
      employeeId: _toInt(row['id_karyawan']) ?? 0,
      latitude: _toDouble(row['latitude']) ?? 0,
      longitude: _toDouble(row['longitude']) ?? 0,
      locationDescription: row['keterangan']?.toString() ?? '',
      recordedAt: recordedAt,
    );
  }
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
    this.onPointSelected,
  });

  final List<MapPoint> markers;
  final ValueChanged<MapPoint>? onPointSelected;

  @override
  State<_LeafletMapView> createState() => _LeafletMapViewState();
}

class _LeafletMapViewState extends State<_LeafletMapView> {
  late final WebViewController _controller;
  bool _ready = false;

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
          },
        ),
      )
      ..loadHtmlString(_leafletHtml);
  }

  @override
  void didUpdateWidget(covariant _LeafletMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markers != widget.markers) _syncMarkers();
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
    _controller.runJavaScript(
      'window.setTrackingMarkers(${jsonEncode(markers)});',
    );
  }

  void focus(double latitude, double longitude) {
    _controller.runJavaScript(
      'window.focusTrackingPoint($latitude, $longitude);',
    );
  }

  void fitAll() {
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
      goal: '#1E40AF',
      saved: '#12883E',
      selected: '#D13B3B'
    };
    window.setTrackingMarkers = function(raw) {
      const markers = JSON.parse(raw);
      markerLayer.clearLayers();
      markers.forEach(function(point) {
        const marker = L.circleMarker(
          [point.latitude, point.longitude],
          {
            radius: point.kind === 'tracking' ? 8 : 7,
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
      if (markers.length > 0) window.fitTrackingMarkers();
    };
    window.fitTrackingMarkers = function() {
      if (markerLayer.getLayers().length > 0 && markerLayer.getBounds().isValid()) {
        map.fitBounds(markerLayer.getBounds(), { padding: [24, 24], maxZoom: 15 });
      }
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
