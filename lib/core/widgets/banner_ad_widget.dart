import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../services/ad_service.dart';
import '../services/purchase_service.dart';

/// Adaptive banner. Takes no space until an ad has loaded, and nothing for
/// Pro users or when consent does not allow ad requests.
class BannerAdBox extends StatefulWidget {
  const BannerAdBox({super.key});

  @override
  State<BannerAdBox> createState() => _BannerAdBoxState();
}

class _BannerAdBoxState extends State<BannerAdBox> {
  BannerAd? _ad;
  bool _loaded = false;
  int _retry = 2;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    // A capture draws no ad, and asks the SDK for none.
    if (AdConfig.captureMode) return;
    AdService.ready.addListener(_start);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    AdService.init();
  }

  Future<void> _start() async {
    if (AdConfig.captureMode) return;
    if (_disposed || _ad != null || !AdService.canRequestAds) return;
    if (PurchaseService.proUnlocked || !mounted) return;
    final width = MediaQuery.of(context).size.width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null || _disposed) return;
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: size,
      request: AdService.adRequest,
      listener: BannerAdListener(
        onAdLoaded: (a) {
          if (_disposed) {
            a.dispose();
            return;
          }
          setState(() => _loaded = true);
        },
        onAdFailedToLoad: (a, _) {
          a.dispose();
          if (_disposed) return;
          _ad = null;
          if (_retry > 0) {
            _retry--;
            Future.delayed(const Duration(seconds: 8), () {
              if (!_disposed) {
                _ad = null;
                _start();
              }
            });
          }
        },
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _disposed = true;
    AdService.ready.removeListener(_start);
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AdConfig.captureMode) return const SizedBox.shrink();
    return ValueListenableBuilder(
      valueListenable: PurchaseService.state,
      builder: (context, proState, _) {
        final ad = _ad;
        if (proState.pro || !_loaded || ad == null) {
          return const SizedBox.shrink();
        }
        return SizedBox(
          width: ad.size.width.toDouble(),
          height: ad.size.height.toDouble(),
          child: AdWidget(ad: ad),
        );
      },
    );
  }
}
