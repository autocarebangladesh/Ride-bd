import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Google AdMob banner for Ride BD Customer and Driver apps.
/// Debug builds use Google's official test unit; release builds use the
/// Customer production unit created in the Ride BD AdMob account.
class RideBdAdMobBanner extends StatefulWidget {
  const RideBdAdMobBanner({super.key, this.audience = 'customer'});

  final String audience;

  @override
  State<RideBdAdMobBanner> createState() => _RideBdAdMobBannerState();
}

class _RideBdAdMobBannerState extends State<RideBdAdMobBanner> {
  static const String _customerAdUnitId =
      'ca-app-pub-9125528994169790/9636364474';
  static const String _driverAdUnitId =
      'ca-app-pub-9125528994169790/9253221094';
  static const String _testAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';

  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    final ad = BannerAd(
      adUnitId: kDebugMode
          ? _testAdUnitId
          : (widget.audience == 'driver' ? _driverAdUnitId : _customerAdUnitId),
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _loaded = false);
        },
      ),
    );
    _banner = ad;
    ad.load();
  }

  @override
  void dispose() {
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _banner;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(ad: ad),
        ),
      ),
    );
  }
}
