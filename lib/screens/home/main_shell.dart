import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/app_colors.dart';
import '../absensi/absensi_tab.dart';
import '../approvals_screen.dart';
import '../payroll_screen.dart';
import '../profile_screen.dart';
import '../requests_screen.dart';
import 'beranda_tab.dart';

/// Cangkang dengan bottom navigation: Beranda, Absensi, Pengajuan, User Manage, Profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _homeRefreshToken = 0;

  static const _items = [
    BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Beranda'),
    BottomNavigationBarItem(
      icon: Icon(Icons.access_time_rounded),
      label: 'Absensi',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.description_outlined),
      label: 'Pengajuan',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.manage_accounts_outlined),
      label: 'User Manage',
    ),
    BottomNavigationBarItem(
      icon: Icon(Icons.account_circle_outlined),
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            BerandaTab(
              refreshToken: _homeRefreshToken,
              onOpenMenu: _showNavigationMenu,
              onAttendanceTap: () => setState(() => _index = 1),
              onRequestsTap: () => setState(() => _index = 2),
              onApprovalsTap: () => setState(() => _index = 3),
              onPayrollTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PayrollScreen()),
                );
              },
              onOtherTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Belum ada notifikasi atau menu tambahan.'),
                  ),
                );
              },
            ),
            const AbsensiTab(),
            const RequestsScreen(),
            const ApprovalsScreen(),
            const ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BottomNavigationBar(
            currentIndex: _index,
            onTap: _selectTabIndex,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            elevation: 0,
            selectedItemColor: AppColors.link,
            unselectedItemColor: Colors.black87,
            selectedLabelStyle: GoogleFonts.poppins(
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
            unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
            items: _items,
          ),
        ),
      ),
    );
  }

  void _showNavigationMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _MenuDestination(
              icon: Icons.home_outlined,
              label: 'Beranda',
              onTap: () => _selectTab(sheetContext, 0),
            ),
            _MenuDestination(
              icon: Icons.access_time_rounded,
              label: 'Absensi',
              onTap: () => _selectTab(sheetContext, 1),
            ),
            _MenuDestination(
              icon: Icons.description_outlined,
              label: 'Pengajuan',
              onTap: () => _selectTab(sheetContext, 2),
            ),
            _MenuDestination(
              icon: Icons.manage_accounts_outlined,
              label: 'Persetujuan',
              onTap: () => _selectTab(sheetContext, 3),
            ),
            _MenuDestination(
              icon: Icons.account_circle_outlined,
              label: 'Profil',
              onTap: () => _selectTab(sheetContext, 4),
            ),
            _MenuDestination(
              icon: Icons.payments_outlined,
              label: 'Penggajian',
              onTap: () {
                Navigator.pop(sheetContext);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PayrollScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _selectTab(BuildContext sheetContext, int index) {
    Navigator.pop(sheetContext);
    _selectTabIndex(index);
  }

  void _selectTabIndex(int index) {
    setState(() {
      if (index == 0 && _index != 0) _homeRefreshToken++;
      _index = index;
    });
  }
}

class _MenuDestination extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MenuDestination({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(label), onTap: onTap);
}
