
import 'package:flutter/material.dart';
import 'package:faspro/core/theme/app_colors.dart';

import 'home_page.dart';
import 'kelola_teknisi_page.dart';
import 'package:faspro/features/profile/screens/profile_page.dart';

class AdminMainPage extends StatefulWidget {
  const AdminMainPage({super.key});

  @override
  State<AdminMainPage> createState() => _AdminMainPageState();
}

class _AdminMainPageState extends State<AdminMainPage> {
  int _index = 0;

  late final List<Widget> _pages = const [
    AdminHomePage(),
    KelolaTeknisiPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
        },
        backgroundColor: AppColors.white,
        indicatorColor: const Color(0xFFDBEAFE),
        labelBehavior:
            NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(
              Icons.home,
              color: Color(0xFF2563EB),
            ),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.engineering_outlined),
            selectedIcon: Icon(
              Icons.engineering,
              color: Color(0xFF2563EB),
            ),
            label: 'Teknisi',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(
              Icons.person,
              color: Color(0xFF2563EB),
            ),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
