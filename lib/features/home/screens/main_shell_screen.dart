import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/cooli_bottom_navigation.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';
import 'driver_home_screen.dart';
import '../../jobs/screens/jobs_dashboard_screen.dart';
import '../../earnings/screens/earnings_dashboard_screen.dart';
import '../../vehicles/screens/vehicles_list_screen.dart';
import '../../profile/screens/profile_screen.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const MainShellScreen({
    super.key,
    this.initialTab = 0,
  });

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DriverHomeScreen(isActive: _currentIndex == 0),
      const JobsDashboardScreen(),
      const EarningsDashboardScreen(),
      const VehiclesListScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: CooliBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 1) {
            final partner = ref.read(partnerNotifierProvider).partner;
            if (partner.role == PartnerRole.truckDriver ||
                partner.role == PartnerRole.fleetOwner) {
              ref.read(truckNotifierProvider.notifier).loadTruckData();
            } else {
              ref.read(jobsNotifierProvider.notifier).loadJobs();
            }
          } else if (index == 2) {
            ref.read(earningsNotifierProvider.notifier).loadEarnings();
          } else if (index == 3) {
            ref.read(vehicleNotifierProvider.notifier).loadVehicles();
          }
        },
      ),
      extendBody: true,
    );
  }
}
