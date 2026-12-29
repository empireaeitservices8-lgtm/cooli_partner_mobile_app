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
  static final ValueNotifier<int?> requestedTab = ValueNotifier<int?>(null);
  static bool skipNextAutoRestore = false;

  final int initialTab;
  final int? initialBookingsTab;

  const MainShellScreen({
    super.key,
    this.initialTab = 0,
    this.initialBookingsTab,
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
    MainShellScreen.requestedTab.addListener(_handleRequestedTab);
    if (_currentIndex == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final currentPartner = ref.read(partnerNotifierProvider).partner;
        if (currentPartner.role == PartnerRole.truckDriver ||
            currentPartner.role == PartnerRole.fleetOwner) {
          ref.read(truckNotifierProvider.notifier).loadTruckData();
        } else {
          ref.read(jobsNotifierProvider.notifier).loadJobs();
        }
      });
    }
  }

  void _handleRequestedTab() {
    final tab = MainShellScreen.requestedTab.value;
    if (tab == null || !mounted) return;
    MainShellScreen.requestedTab.value = null;
    if (_currentIndex != tab) {
      setState(() => _currentIndex = tab);
    }
  }

  @override
  void dispose() {
    MainShellScreen.requestedTab.removeListener(_handleRequestedTab);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant MainShellScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != oldWidget.initialTab) {
      _currentIndex = widget.initialTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final partner = ref.watch(partnerNotifierProvider).partner;
    final showBookings = partner.role != PartnerRole.porter &&
        partner.role != PartnerRole.rider;
    final effectiveIndex =
        (!showBookings && _currentIndex == 1) ? 0 : _currentIndex;

    final pages = [
      DriverHomeScreen(isActive: effectiveIndex == 0),
      JobsDashboardScreen(initialTabIndex: widget.initialBookingsTab),
      const EarningsDashboardScreen(),
      const VehiclesListScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: effectiveIndex,
        children: pages,
      ),
      bottomNavigationBar: CooliBottomNavigation(
        currentIndex: effectiveIndex,
        showBookings: showBookings,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          if (index == 1) {
            final currentPartner = ref.read(partnerNotifierProvider).partner;
            if (currentPartner.role == PartnerRole.truckDriver ||
                currentPartner.role == PartnerRole.fleetOwner) {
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
