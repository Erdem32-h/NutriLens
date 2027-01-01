import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/ad_constants.dart';
import '../providers/monetization_provider.dart';
import '../services/ad_service.dart';

class AdBannerWidget extends ConsumerStatefulWidget {
  const AdBannerWidget({super.key});

  @override
  ConsumerState<AdBannerWidget> createState() => _AdBannerWidgetState();
}

class _AdBannerWidgetState extends ConsumerState<AdBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bannerAd == null) _loadAd();
  }

  Future<void> _loadAd() async {
    if (!AdConstants.isAdMobEnabled ||
        _isLoading ||
        _bannerAd != null ||
        ref.read(isPremiumProvider)) {
      return;
    }

    final width = MediaQuery.sizeOf(context).width.truncate();
    _isLoading = true;
    try {
      await AdService.ready;
      if (!mounted || ref.read(isPremiumProvider)) return;

      final adSize = await AdSize.getAnchoredAdaptiveBannerAdSize(
        Orientation.portrait,
        width,
      );

      if (adSize == null || !mounted || ref.read(isPremiumProvider)) return;

      _bannerAd = BannerAd(
        adUnitId: AdConstants.bannerAdUnitId,
        size: adSize,
        request: AdConstants.adRequest,
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _isLoaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _bannerAd = null;
            debugPrint('[AdBanner] Failed to load: ${error.message}');
          },
        ),
      )..load();
    } finally {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(isPremiumProvider, (_, isPrem) {
      if (isPrem && _bannerAd != null) {
        _bannerAd!.dispose();
        _bannerAd = null;
        if (mounted) setState(() => _isLoaded = false);
      }
    });

    final isPremium = ref.watch(isPremiumProvider);

    if (isPremium || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
