import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'home_screen.dart';
import 'ride_api.dart';

const rideBdAppRole = String.fromEnvironment('RIDE_BD_APP_ROLE', defaultValue: 'combined');

/// Hides privileged navigation unless the backend confirms the signed-in role.
/// Backend RPC authorization remains the source of truth.
class RoleAwareHomeScreen extends StatefulWidget {
  const RoleAwareHomeScreen({super.key});

  @override
  State<RoleAwareHomeScreen> createState() => _RoleAwareHomeScreenState();
}

class _RoleAwareHomeScreenState extends State<RoleAwareHomeScreen> {
  bool checking = true;
  bool canRide = false;
  bool canAdmin = false;
  String? warning;

  @override
  void initState() {
    super.initState();
    _detectRoles();
  }

  Future<void> _detectRoles() async {
    var rider = false;
    var admin = false;

    // These are read-only summary RPCs already used by the starter app.
    try {
      await RideApi.commissionSummary();
      rider = true;
    } catch (_) {
      // A customer or unapproved rider should not see the Rider workspace.
    }
    try {
      await RideApi.adminSummary();
      admin = true;
    } catch (_) {
      // Non-admin users must not see the Admin workspace.
    }

    if (!mounted) return;
    setState(() {
      canRide = rider;
      canAdmin = admin;
      checking = false;
      warning = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return const Scaffold(
        body: Center(child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('আপনার অ্যাকাউন্টের অনুমতি যাচাই হচ্ছে...'),
          ],
        )),
      );
    }

    final tabs = <Widget>[];
    final destinations = <NavigationDestination>[];

    if (rideBdAppRole != 'driver') {
      tabs.add(const CustomerBookingPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.directions_car), label: 'সম্মানিত যাত্রী'));
    }
    if (rideBdAppRole != 'customer' && canRide) {
      tabs.add(const RiderPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.two_wheeler), label: 'সম্মানিত ড্রাইভার'));
    }
    if (rideBdAppRole == 'combined' && canAdmin) {
      tabs.add(const AdminPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.admin_panel_settings), label: 'Admin'));
    }
    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(rideBdAppRole == 'driver'
            ? 'Ride BD সম্মানিত ড্রাইভার'
            : 'Ride BD – সম্মানিত যাত্রী')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(rideBdAppRole == 'driver' ? Icons.two_wheeler : Icons.directions_car,
                size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(rideBdAppRole == 'driver'
                ? 'আপনার Driver অ্যাকাউন্ট এখনো অনুমোদিত হয়নি।'
                : 'আপনার Customer অ্যাকাউন্টে প্রবেশের অনুমতি পাওয়া যায়নি।',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text('অনুগ্রহ করে Ride BD Support-এর সঙ্গে যোগাযোগ করুন।',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _detectRoles,
              icon: const Icon(Icons.refresh),
              label: const Text('আবার যাচাই করুন'),
            ),
            TextButton.icon(
              onPressed: () => Supabase.instance.client.auth.signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('লগআউট'),
            ),
          ]),
        )),
      );
    }

    return _WorkspaceShell(
      pages: tabs,
      destinations: destinations,
      warning: warning,
      onRefreshRoles: _detectRoles,
    );
  }
}

class _WorkspaceShell extends StatefulWidget {
  const _WorkspaceShell({
    required this.pages,
    required this.destinations,
    required this.onRefreshRoles,
    this.warning,
  });

  final List<Widget> pages;
  final List<NavigationDestination> destinations;
  final Future<void> Function() onRefreshRoles;
  final String? warning;

  @override
  State<_WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<_WorkspaceShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(index == 0
          ? 'Ride BD – সম্মানিত যাত্রী'
          : widget.destinations[index].label == 'সম্মানিত ড্রাইভার'
              ? 'Ride BD সম্মানিত ড্রাইভার'
              : 'Ride BD Admin'),
      actions: [
        IconButton(
          tooltip: 'অনুমতি আবার যাচাই',
          onPressed: widget.onRefreshRoles,
          icon: const Icon(Icons.refresh),
        ),
        IconButton(
          tooltip: 'লগআউট',
          onPressed: () => Supabase.instance.client.auth.signOut(),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: Column(children: [
      if (widget.warning != null)
        MaterialBanner(
          content: Text(widget.warning!),
          actions: [TextButton(onPressed: widget.onRefreshRoles, child: const Text('আবার চেষ্টা'))],
        ),
      Expanded(child: IndexedStack(index: index, children: widget.pages)),
    ]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (value) => setState(() => index = value),
      destinations: widget.destinations,
    ),
  );
}
