import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../constants/ad_constants.dart';

class AdService {
  static Completer<void>? _initCompleter;

  static Future<void> get ready => _initCompleter?.future ?? Future.value();

  RewardedAd? _rewardedAd;
  bool _isRewardedAdReady = false;
  bool _isLoadingRewarded = false;

  bool get isRewardedAdReady => _isRewardedAdReady;

  static Future<void> initialize() async {
    if (_initCompleter != null) return _initCompleter!.future;
    final completer = Completer<void>();
    _initCompleter = completer;
    try {
      if (!AdConstants.isAdMobEnabled) {
        debugPrint('[AdService] AdMob disabled for this build');
        return;
      }
      await MobileAds.instance.initialize();
      debugPrint('[AdService] MobileAds initialized');
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }
  }

  void loadRewardedAd() {
    if (!AdConstants.isAdMobEnabled ||
        _isRewardedAdReady ||
        _isLoadingRewarded) {
      return;
    }
    _isLoadingRewarded = true;
    unawaited(_loadRewardedAdInternal());
  }

  Future<void> _loadRewardedAdInternal() async {
    try {
      await AdService.ready;
      await RewardedAd.load(
        adUnitId: AdConstants.rewardedAdUnitId,
        request: AdConstants.adRequest,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            _isRewardedAdReady = true;
            _isLoadingRewarded = false;
            debugPrint('[AdService] Rewarded ad loaded');
          },
          onAdFailedToLoad: (error) {
            _isRewardedAdReady = false;
            _isLoadingRewarded = false;
            debugPrint('[AdService] Rewarded ad failed: ${error.message}');
          },
        ),
      );
    } catch (e) {
      _isLoadingRewarded = false;
      debugPrint('[AdService] Rewarded ad load threw: $e');
    }
  }

  Future<bool> showRewardedAd() async {
    if (!_isRewardedAdReady || _rewardedAd == null) return false;

    var rewarded = false;

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _isRewardedAdReady = false;
        loadRewardedAd(); // Pre-load next
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        _isRewardedAdReady = false;
        loadRewardedAd();
      },
    );

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        rewarded = true;
        debugPrint(
          '[AdService] User earned reward: ${reward.amount} ${reward.type}',
        );
      },
    );

    return rewarded;
  }

  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
  }
}
