import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideBdCustomerRewardsCard extends StatefulWidget {
  const RideBdCustomerRewardsCard({super.key});
  @override
  State<RideBdCustomerRewardsCard> createState() => _RideBdCustomerRewardsCardState();
}

class _RideBdCustomerRewardsCardState extends State<RideBdCustomerRewardsCard> {
  Map<String, dynamic> offer = {};
  Map<String, dynamic> rewards = {};
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final db = Supabase.instance.client;
      final results = await Future.wait([
        db.rpc('rbd_get_rewards_offer_v1'),
        db.rpc('rbd_my_rewards_v1'),
      ]);
      if (!mounted) return;
      setState(() {
        offer = Map<String, dynamic>.from(results[0] as Map);
        rewards = Map<String, dynamic>.from(results[1] as Map);
        loading = false;
      });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Card(child: Padding(padding: EdgeInsets.all(14), child: LinearProgressIndicator()));
    if (offer['enabled'] != true || offer['customer_enabled'] != true) return const SizedBox.shrink();
    final balance = (rewards['wallet_balance'] as num?)?.toDouble() ?? 0;
    final total = (rewards['customer_rewards_total'] as num?)?.toDouble() ?? 0;
    return Card(
      color: const Color(0xFFF3E8FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: const [
            Icon(Icons.card_giftcard, color: Color(0xFF6D28D9)),
            SizedBox(width: 8),
            Expanded(child: Text('Ride BD যাত্রী রিওয়ার্ড', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text('অ্যাপ ব্যালেন্স', style: TextStyle(color: Colors.deepPurple.shade700))),
            Text('৳${balance.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF6D28D9))),
          ]),
          Text('মোট অর্জিত রিওয়ার্ড: ৳${total.toStringAsFixed(2)}'),
          Text('প্রতি সম্পন্ন রাইডে ${offer['customer_reward_percent'] ?? 1}% পর্যন্ত · মাসিক সর্বোচ্চ ৳${offer['customer_monthly_cap'] ?? 100}',
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 4),
          const Text('রিওয়ার্ড নগদ টাকা নয়; অ্যাপ ব্যালেন্সে সংরক্ষিত থাকবে।', style: TextStyle(fontSize: 11, color: Colors.black54)),
          Align(alignment: Alignment.centerRight, child: IconButton(onPressed: load, icon: const Icon(Icons.refresh))),
        ]),
      ),
    );
  }
}

class RideBdDriverRewardsCard extends StatefulWidget {
  const RideBdDriverRewardsCard({super.key});
  @override
  State<RideBdDriverRewardsCard> createState() => _RideBdDriverRewardsCardState();
}

class _RideBdDriverRewardsCardState extends State<RideBdDriverRewardsCard> {
  Map<String, dynamic> offer = {};
  Map<String, dynamic> rewards = {};
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    try {
      final db = Supabase.instance.client;
      final results = await Future.wait([
        db.rpc('rbd_get_rewards_offer_v1'),
        db.rpc('rbd_my_rewards_v1'),
      ]);
      if (!mounted) return;
      setState(() {
        offer = Map<String, dynamic>.from(results[0] as Map);
        rewards = Map<String, dynamic>.from(results[1] as Map);
        loading = false;
      });
    } catch (_) { if (mounted) setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Card(child: Padding(padding: EdgeInsets.all(14), child: LinearProgressIndicator()));
    if (offer['enabled'] != true || offer['driver_enabled'] != true) return const SizedBox.shrink();
    final pending = (rewards['driver_bonus_pending'] as num?)?.toDouble() ?? 0;
    final paid = (rewards['driver_bonus_paid'] as num?)?.toDouble() ?? 0;
    final current = (rewards['this_week_bonus'] as num?)?.toDouble() ?? 0;
    final tiers = (offer['driver_weekly_tiers'] as List?) ?? [];
    return Card(
      color: const Color(0xFFEAF2FF),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.emoji_events, color: Color(0xFF155EEF)),
            SizedBox(width: 8),
            Expanded(child: Text('সাপ্তাহিক ড্রাইভার বোনাস', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text('এই সপ্তাহের সম্ভাব্য বোনাস')),
            Text('৳${current.toStringAsFixed(0)}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF155EEF))),
          ]),
          Text('অনুমোদন/পেমেন্ট বাকি: ৳${pending.toStringAsFixed(0)} · Paid: ৳${paid.toStringAsFixed(0)}'),
          const Divider(),
          const Text('সাপ্তাহিক টার্গেট', style: TextStyle(fontWeight: FontWeight.w700)),
          ...tiers.map((tier) => Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('${tier['rides']}টি সম্পন্ন রাইড = ৳${tier['bonus']} বোনাস'),
          )),
          const SizedBox(height: 4),
          const Text('বোনাস Admin যাচাই ও অনুমোদনের পর পরিশোধযোগ্য হবে।', style: TextStyle(fontSize: 11, color: Colors.black54)),
          Align(alignment: Alignment.centerRight, child: IconButton(onPressed: load, icon: const Icon(Icons.refresh))),
        ]),
      ),
    );
  }
}

class RideBdAdminRewardsPanel extends StatefulWidget {
  const RideBdAdminRewardsPanel({super.key});
  @override
  State<RideBdAdminRewardsPanel> createState() => _RideBdAdminRewardsPanelState();
}

class _RideBdAdminRewardsPanelState extends State<RideBdAdminRewardsPanel> {
  final percent = TextEditingController(text: '1');
  final cap = TextEditingController(text: '100');
  final budget = TextEditingController(text: '30');
  final rides = [TextEditingController(text: '50'), TextEditingController(text: '100'), TextEditingController(text: '150')];
  final bonuses = [TextEditingController(text: '200'), TextEditingController(text: '500'), TextEditingController(text: '900')];
  bool enabled = false, customerEnabled = true, driverEnabled = true, loading = true, saving = false;
  Map<String, dynamic> overview = {};
  String message = '';

  @override
  void initState() { super.initState(); load(); }

  @override
  void dispose() {
    percent.dispose(); cap.dispose(); budget.dispose();
    for (final c in rides) { c.dispose(); }
    for (final c in bonuses) { c.dispose(); }
    super.dispose();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final data = Map<String, dynamic>.from(await Supabase.instance.client.rpc('rbd_admin_rewards_overview_v1') as Map);
      final s = Map<String, dynamic>.from(data['settings'] as Map? ?? {});
      final tiers = (s['driver_weekly_tiers'] as List?) ?? [];
      if (!mounted) return;
      setState(() {
        overview = data;
        enabled = s['enabled'] == true;
        customerEnabled = s['customer_enabled'] != false;
        driverEnabled = s['driver_enabled'] != false;
        percent.text = (s['customer_reward_percent'] ?? 1).toString();
        cap.text = (s['customer_monthly_cap'] ?? 100).toString();
        budget.text = (s['rewards_budget_percent_of_commission'] ?? 30).toString();
        for (var i=0; i<3; i++) {
          if (i < tiers.length) {
            rides[i].text = tiers[i]['rides'].toString();
            bonuses[i].text = tiers[i]['bonus'].toString();
          }
        }
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { loading = false; message = 'অফার তথ্য লোড হয়নি: $e'; });
    }
  }

  Future<void> save() async {
    final p = double.tryParse(percent.text.trim());
    final c = double.tryParse(cap.text.trim());
    final budgetPercent = double.tryParse(budget.text.trim());
    final tiers = <Map<String, dynamic>>[];
    for (var i=0; i<3; i++) {
      final r = int.tryParse(rides[i].text.trim());
      final b = double.tryParse(bonuses[i].text.trim());
      if (r == null || r < 1 || b == null || b < 0) {
        setState(() => message = 'সাপ্তাহিক রাইড টার্গেট ও বোনাসের অঙ্ক সঠিকভাবে দিন।');
        return;
      }
      tiers.add({'rides': r, 'bonus': b});
    }
    if (p == null || p < 0 || p > 10 || c == null || c < 0 || budgetPercent == null || budgetPercent < 0 || budgetPercent > 50) {
      setState(() => message = 'যাত্রীর রিওয়ার্ড % ০-১০ এবং মাসিক সীমা ০ বা বেশি দিন।');
      return;
    }
    setState(() { saving = true; message = ''; });
    try {
      await Supabase.instance.client.rpc('rbd_admin_save_rewards_settings_v1', params: {
        'p_settings': {
          'enabled': enabled, 'customer_enabled': customerEnabled,
          'driver_enabled': driverEnabled, 'customer_reward_percent': p,
          'customer_monthly_cap': c, 'rewards_budget_percent_of_commission': budgetPercent, 'driver_weekly_tiers': tiers,
        },
      });
      await load();
      if (mounted) setState(() => message = 'অফার সেটিংস সংরক্ষণ হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'সংরক্ষণ হয়নি: $e'); }
    finally { if (mounted) setState(() => saving = false); }
  }

  Future<void> updatePayout(String id, String status) async {
    setState(() => saving = true);
    try {
      await Supabase.instance.client.rpc('rbd_admin_update_reward_payout_v1', params: {
        'p_reward_id': id, 'p_status': status,
      });
      await load();
      if (mounted) setState(() => message = status == 'approved' ? 'বোনাস অনুমোদিত হয়েছে।' : 'Paid হিসেবে সংরক্ষণ হয়েছে।');
    } catch (e) { if (mounted) setState(() => message = 'বোনাস আপডেট হয়নি: $e'); }
    finally { if (mounted) setState(() => saving = false); }
  }

  Widget _field(TextEditingController controller, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
  );

  @override
  Widget build(BuildContext context) {
    final pending = (overview['driver_bonus_pending'] as num?)?.toDouble() ?? 0;
    final paid = (overview['driver_bonus_paid'] as num?)?.toDouble() ?? 0;
    final customer = (overview['customer_reward_total'] as num?)?.toDouble() ?? 0;
    final items = (overview['pending_items'] as List?) ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.card_giftcard, color: Color(0xFF155EEF)),
            SizedBox(width: 8),
            Expanded(child: Text('যাত্রী ও ড্রাইভার অফার নিয়ন্ত্রণ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))),
          ]),
          if (loading) const LinearProgressIndicator(),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('সব অফার চালু / বন্ধ'),
            value: enabled, onChanged: loading || saving ? null : (v) => setState(() => enabled = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('যাত্রীর রিওয়ার্ড চালু'),
            value: customerEnabled, onChanged: loading || saving ? null : (v) => setState(() => customerEnabled = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('ড্রাইভারের সাপ্তাহিক বোনাস চালু'),
            value: driverEnabled, onChanged: loading || saving ? null : (v) => setState(() => driverEnabled = v)),
          _field(percent, 'প্রতি সম্পন্ন রাইডে যাত্রীর রিওয়ার্ড (%)'),
          _field(cap, 'যাত্রীর মাসিক সর্বোচ্চ রিওয়ার্ড (৳)'),
          _field(budget, 'Admin Commission-এর সর্বোচ্চ কত % অফার বাজেট (০–৫০%)'),
          const Text('অফার বাজেট Commission আয়ের নির্ধারিত অংশের বেশি খরচ হতে দেবে না।', style: TextStyle(fontSize: 11, color: Colors.black54)),
          const Text('ড্রাইভারের সাপ্তাহিক টার্গেট ও বোনাস', style: TextStyle(fontWeight: FontWeight.w800)),
          for (var i=0; i<3; i++)
            Row(children: [
              Expanded(child: _field(rides[i], 'রাইড সংখ্যা')),
              const SizedBox(width: 8),
              Expanded(child: _field(bonuses[i], 'বোনাস (৳)')),
            ]),
          FilledButton.icon(onPressed: loading || saving ? null : save,
            icon: const Icon(Icons.save), label: Text(saving ? 'সংরক্ষণ হচ্ছে...' : 'অফার সেটিংস সংরক্ষণ')),
          const Divider(height: 28),
          const Text('অফার হিসাব', style: TextStyle(fontWeight: FontWeight.w800)),
          Text('যাত্রী রিওয়ার্ড মোট: ৳${customer.toStringAsFixed(2)}'),
          Text('ড্রাইভার বোনাস অনুমোদন/পেমেন্ট বাকি: ৳${pending.toStringAsFixed(2)}'),
          Text('ড্রাইভার বোনাস Paid: ৳${paid.toStringAsFixed(2)}'),
          const SizedBox(height: 8),
          const Text('ড্রাইভার বোনাস অনুমোদন ও পেমেন্ট', style: TextStyle(fontWeight: FontWeight.w800)),
          if (items.isEmpty) const Text('এখনো কোনো ড্রাইভার বোনাস নেই।'),
          ...items.map((raw) {
            final item = Map<String, dynamic>.from(raw as Map);
            final status = item['status']?.toString() ?? '';
            return Card(
              child: ListTile(
                title: Text('${item['full_name'] ?? 'Driver'} · ৳${item['amount']}'),
                subtitle: Text('${item['phone'] ?? ''} · Week: ${item['week_start'] ?? '—'} · ${item['description'] ?? ''}\nStatus: $status'),
                isThreeLine: true,
                trailing: status == 'pending'
                    ? IconButton(tooltip: 'অনুমোদন', onPressed: saving ? null : () => updatePayout(item['id'].toString(), 'approved'), icon: const Icon(Icons.check_circle, color: Colors.green))
                    : status == 'approved'
                      ? IconButton(tooltip: 'পেমেন্ট সম্পন্ন', onPressed: saving ? null : () => updatePayout(item['id'].toString(), 'paid'), icon: const Icon(Icons.payments, color: Colors.blue))
                      : const Icon(Icons.verified, color: Colors.green),
              ),
            );
          }),
          if (message.isNotEmpty) Text(message, style: const TextStyle(color: Colors.blue)),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: loading || saving ? null : load, icon: const Icon(Icons.refresh), label: const Text('রিফ্রেশ'))),
          const Text('নোট: বোনাস কেবল সম্পন্ন রাইড ও কমিশন আয়ের উপলভ্য বাজেট থেকে তৈরি হয়। Paid চাপার আগে বাস্তবে টাকা পরিশোধ করুন।', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
      ),
    );
  }
}
