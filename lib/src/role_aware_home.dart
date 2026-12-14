import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import 'home_screen.dart';
import 'firebase_push_service.dart';
import 'ride_api.dart';
import 'customer_navigation.dart';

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

    if (rideBdAppRole == 'customer') {
      return const CustomerExperienceShell();
    }

    final tabs = <Widget>[];
    final destinations = <NavigationDestination>[];

    if (rideBdAppRole != 'driver' && rideBdAppRole != 'admin') {
      tabs.add(const CustomerBookingPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.directions_car), label: 'সম্মানিত যাত্রী'));
    }
    if (rideBdAppRole != 'customer' && rideBdAppRole != 'admin' && canRide) {
      tabs.add(const RiderPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.two_wheeler), label: 'সম্মানিত ড্রাইভার'));
    }
    if ((rideBdAppRole == 'combined' || rideBdAppRole == 'admin') && canAdmin) {
      tabs.add(const AdminPanel());
      destinations.add(const NavigationDestination(
        icon: Icon(Icons.admin_panel_settings), label: 'Admin'));
    }
    if (tabs.isEmpty && rideBdAppRole == 'driver' && !canAdmin) {
      return _RiderApplicationScreen(onSubmitted: _detectRoles);
    }

    if (tabs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(rideBdAppRole == 'driver'
            ? 'Ride BD সম্মানিত ড্রাইভার'
            : 'Ride BD – সম্মানিত যাত্রী')),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(rideBdAppRole == 'driver' ? Icons.two_wheeler : rideBdAppRole == 'admin' ? Icons.admin_panel_settings : Icons.directions_car,
                size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(rideBdAppRole == 'driver' && canAdmin
                ? 'এই অ্যাকাউন্টটি Admin হিসেবে নিবন্ধিত। Driver আবেদন করতে Customer অ্যাকাউন্ট দিয়ে লগইন করুন।'
                : rideBdAppRole == 'driver'
                    ? 'আপনার Driver অ্যাকাউন্ট এখনো অনুমোদিত হয়নি।'
                    : rideBdAppRole == 'admin'
                        ? 'এই অ্যাকাউন্টে Admin অনুমতি নেই।'
                        : 'আপনার Customer অ্যাকাউন্টে প্রবেশের অনুমতি পাওয়া যায়নি.',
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
              onPressed: () => RideBdPushService.signOut(),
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
  Widget build(BuildContext context) {
    // Roles can refresh while this shell is alive; keep the selected tab
    // inside the currently available page/destination range.
    final safeIndex = index.clamp(0, widget.pages.length - 1);
    return Scaffold(
    appBar: AppBar(
      toolbarHeight: 68,
      titleSpacing: 16,
      title: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: rideBdAppRole == 'customer'
                  ? const [Color(0xFF6D28D9), Color(0xFF3B0764)]
                  : const [Color(0xFF155EEF), Color(0xFF082D68)],
              begin: Alignment.topLeft, end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.route_rounded, color: Colors.white, size: 25),
        ),
        const SizedBox(width: 11),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(rideBdAppRole == 'admin'
                ? 'Ride BD Admin'
                : rideBdAppRole == 'driver'
                    ? 'Ride BD সম্মানিত ড্রাইভার'
                    : safeIndex == 0
                        ? 'Ride BD'
                        : widget.destinations[safeIndex].label == 'সম্মানিত ড্রাইভার'
                            ? 'Ride BD সম্মানিত ড্রাইভার' : 'Ride BD Admin',
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            Text(rideBdAppRole == 'driver' ? 'সম্মানিত ড্রাইভার' :
                rideBdAppRole == 'admin' ? 'Admin Dashboard' : 'সম্মানিত যাত্রী',
              style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        )),
      ]),
      actions: [
        IconButton(
          tooltip: 'অনুমতি আবার যাচাই',
          onPressed: widget.onRefreshRoles,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: 'লগআউট',
          onPressed: () => RideBdPushService.signOut(),
          icon: const Icon(Icons.logout_rounded),
        ),
        const SizedBox(width: 4),
      ],
    ),
    body: Column(children: [
      if (widget.warning != null)
        MaterialBanner(
          content: Text(widget.warning!),
          actions: [TextButton(onPressed: widget.onRefreshRoles, child: const Text('আবার চেষ্টা'))],
        ),
      Expanded(child: IndexedStack(index: safeIndex, children: widget.pages)),
    ]),
    // Use a small custom bar instead of Material NavigationBar so even
    // a single-role app can never hit NavigationBar's 2-destination assert.
    bottomNavigationBar: widget.destinations.length >= 2
        ? BottomAppBar(
            child: Row(
              children: List.generate(widget.destinations.length, (i) {
                final destination = widget.destinations[i];
                final selected = i == safeIndex;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => index = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 5),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Theme.of(context).colorScheme.primary.withValues(alpha: .12)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: IconTheme(
                              data: IconThemeData(
                                color: selected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                                size: 23,
                              ),
                              child: destination.icon,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            destination.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          )
        : null,
    );
  }
}


class _RiderApplicationScreen extends StatefulWidget {
  const _RiderApplicationScreen({required this.onSubmitted});
  final Future<void> Function() onSubmitted;

  @override
  State<_RiderApplicationScreen> createState() => _RiderApplicationScreenState();
}

class _RiderApplicationScreenState extends State<_RiderApplicationScreen> {
  final brand = TextEditingController();
  final model = TextEditingController();
  final registration = TextEditingController();
  final color = TextEditingController();
  String vehicleType = 'bike';
  bool saving = false;
  bool uploadingPhoto = false;
  String? avatarUrl;
  String message = '';

  @override
  void initState() {
    super.initState();
    _loadDriverPhoto();
  }

  Future<void> _loadDriverPhoto() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final row = await Supabase.instance.client.from('rbd_profiles')
          .select('avatar_path').eq('id', userId).maybeSingle();
      final path = row?['avatar_path'] as String?;
      if (path == null || path.isEmpty) return;
      final url = await Supabase.instance.client.storage
          .from('rbd-profile-photos').createSignedUrl(path, 3600);
      if (mounted) setState(() => avatarUrl = url);
    } catch (_) {
      // Profile photo is optional; registration remains available if loading fails.
    }
  }

  Future<void> _chooseDriverPhoto() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 82, maxWidth: 1200);
      if (picked == null) return;
      final extension = picked.name.split('.').last.toLowerCase();
      final mime = switch (extension) {
        'jpg' || 'jpeg' => 'image/jpeg',
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => '',
      };
      if (mime.isEmpty) {
        if (mounted) setState(() => message = 'JPG, PNG অথবা WEBP ছবি নির্বাচন করুন।');
        return;
      }
      if (mounted) setState(() { uploadingPhoto = true; message = ''; });
      final path = '$userId/avatar.$extension';
      await Supabase.instance.client.storage.from('rbd-profile-photos').uploadBinary(
        path, await picked.readAsBytes(),
        fileOptions: FileOptions(contentType: mime, upsert: true));
      await Supabase.instance.client.from('rbd_profiles')
          .update({'avatar_path': path}).eq('id', userId);
      final url = await Supabase.instance.client.storage
          .from('rbd-profile-photos').createSignedUrl(path, 3600);
      if (mounted) setState(() {
        avatarUrl = url;
        message = 'প্রোফাইল ছবি আপলোড হয়েছে।';
      });
    } catch (e) {
      if (mounted) setState(() => message = 'ছবি আপলোড হয়নি: $e');
    } finally {
      if (mounted) setState(() => uploadingPhoto = false);
    }
  }

  @override
  void dispose() {
    brand.dispose();
    model.dispose();
    registration.dispose();
    color.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (brand.text.trim().length < 2 ||
        model.text.trim().isEmpty ||
        registration.text.trim().length < 4) {
      setState(() => message = 'গাড়ির ব্র্যান্ড, মডেল ও সঠিক রেজিস্ট্রেশন নম্বর দিন।');
      return;
    }
    setState(() { saving = true; message = ''; });
    try {
      await Supabase.instance.client.rpc('rbd_submit_rider_application', params: {
        'p_vehicle_type': vehicleType,
        'p_brand': brand.text.trim(),
        'p_model': model.text.trim(),
        'p_registration_number': registration.text.trim(),
        'p_color': color.text.trim().isEmpty ? null : color.text.trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Driver আবেদন জমা হয়েছে। Admin অনুমোদনের পর Ride নিতে পারবেন।')),
      );
      await widget.onSubmitted();
    } catch (e) {
      final errorText = e.toString();
      final friendlyMessage = errorText.contains('This account cannot submit a rider application')
          ? 'এই অ্যাকাউন্টটি Driver আবেদন করার অনুমতি পায়নি। Customer অ্যাকাউন্ট দিয়ে লগইন করে আবার আবেদন করুন।'
          : errorText.contains('A pending or approved vehicle application already exists')
              ? 'আপনার একটি আবেদন আগে থেকেই Pending বা Approved আছে। Admin সিদ্ধান্ত না দেওয়া পর্যন্ত অপেক্ষা করুন।'
              : 'আবেদন জমা হয়নি: $e';
      if (mounted) setState(() => message = friendlyMessage);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Ride BD সম্মানিত ড্রাইভার'),
      actions: [
        IconButton(
          tooltip: 'লগআউট',
          onPressed: () => RideBdPushService.signOut(),
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Icon(Icons.two_wheeler, size: 64, color: Color(0xFF087F5B)),
        const SizedBox(height: 12),
        Text('Driver Registration', style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center),
        const SizedBox(height: 8),
        const Text(
          'Ride BD-তে ড্রাইভার হিসেবে কাজ শুরু করতে আপনার গাড়ির তথ্য জমা দিন। Admin যাচাই ও অনুমোদনের পর Online হতে পারবেন।',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: const Color(0xFFE4F2EC),
                backgroundImage: avatarUrl == null ? null : NetworkImage(avatarUrl!),
                child: avatarUrl == null
                    ? const Icon(Icons.person, size: 34, color: Color(0xFF087F5B))
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('আপনার প্রোফাইল ছবি', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('JPG, PNG বা WEBP · সর্বোচ্চ ৫ MB', style: TextStyle(fontSize: 12)),
                TextButton.icon(
                  onPressed: uploadingPhoto ? null : _chooseDriverPhoto,
                  icon: uploadingPhoto
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.add_a_photo_outlined),
                  label: Text(uploadingPhoto ? 'আপলোড হচ্ছে...' : 'ছবি নির্বাচন করুন'),
                ),
              ])),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bike', label: Text('Bike'), icon: Icon(Icons.two_wheeler)),
            ButtonSegment(value: 'cng', label: Text('CNG Auto'), icon: Icon(Icons.electric_rickshaw)),
            ButtonSegment(value: 'car', label: Text('Car'), icon: Icon(Icons.directions_car)),
          ],
          selected: {vehicleType},
          onSelectionChanged: saving ? null : (value) => setState(() => vehicleType = value.first),
        ),
        const SizedBox(height: 12),
        TextField(controller: brand, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'গাড়ির ব্র্যান্ড', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: model, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'মডেল', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: registration, textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'রেজিস্ট্রেশন নম্বর', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: color, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'রং (ঐচ্ছিক)', border: OutlineInputBorder())),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: saving ? null : submit,
          icon: const Icon(Icons.send),
          label: Text(saving ? 'জমা হচ্ছে...' : 'Driver আবেদন জমা দিন'),
        ),
        if (message.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 12),
        const Text('নোট: আবেদন Pending থাকবে। Admin অনুমোদনের আগে Ride গ্রহণ বা Online হওয়া যাবে না।'),
      ],
    ),
  );
}

