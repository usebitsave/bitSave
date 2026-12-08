import '../../../core/data/models/api_models.dart';
import '../../common/app_theme.dart';

/// Sums the sats actually allocated to [goalId] from completed transactions.
///
/// This is the single source both the goals list and the goal detail use, so
/// the same goal never shows different saved amounts on different screens.
int allocatedSatsForGoal(
  String goalId,
  List<BitSaveTransaction> transactions,
) {
  return transactions
      .where(
        (tx) => tx.goalId == goalId && tx.status.toLowerCase() == 'completed',
      )
      .fold<int>(0, (sum, tx) => sum + tx.btcAmountSats);
}

int _ngnToSats(double ngnAmount, double btcPriceNgn) {
  if (btcPriceNgn <= 0 || ngnAmount <= 0) return 0;
  return (ngnAmount / btcPriceNgn * 100000000).round();
}

double? _satsToNgn(int sats, double btcPriceNgn) {
  if (btcPriceNgn <= 0) return null;
  if (sats <= 0) return 0.0;
  final ngn = sats / 100000000.0 * btcPriceNgn;
  return double.parse(ngn.toStringAsFixed(2));
}

/// One consistent set of amounts for a savings goal, shared by the overview
/// card, the goal list card and the goal detail hero/breakdown.
class GoalAmounts {
  /// Saved amount in sats. Actual allocated sats when known, otherwise an
  /// estimate converted from the NGN saved amount at the current rate.
  final int savedSats;

  /// True when [savedSats] was estimated from NGN rather than measured from
  /// completed allocations.
  final bool savedSatsEstimated;

  /// Target converted at the current rate; 0 when no rate is available.
  final int targetSats;

  /// Sats still needed to reach the target (never negative).
  final int remainingSats;

  /// 0.0–1.0 progress. Sats-based when a rate exists, NGN-based otherwise.
  final double progress;

  /// Estimated NGN value of [savedSats], or null without a rate.
  final double? estimatedSavedNgn;

  final double savedNgn;
  final double targetNgn;
  final bool hasRate;

  const GoalAmounts._({
    required this.savedSats,
    required this.savedSatsEstimated,
    required this.targetSats,
    required this.remainingSats,
    required this.progress,
    required this.estimatedSavedNgn,
    required this.savedNgn,
    required this.targetNgn,
    required this.hasRate,
  });

  /// BTC whenever sats are known (actual allocations or a live rate),
  /// otherwise the NGN bookkeeping amount.
  String get savedPrimaryLabel => (hasRate || !savedSatsEstimated)
      ? BitSaveFormatters.formatBtcFromSats(savedSats)
      : BitSaveFormatters.formatNgn(savedNgn);

  /// `X sats • Target Y` in BTC mode, or the NGN target otherwise.
  String get savedSecondaryLabel {
    if (hasRate || !savedSatsEstimated) {
      final target = targetSats > 0
          ? BitSaveFormatters.formatBtcFromSats(targetSats)
          : BitSaveFormatters.formatNgn(targetNgn);
      return '${BitSaveFormatters.formatSats(savedSats)} • Target $target';
    }
    return 'Target ${BitSaveFormatters.formatNgn(targetNgn)}';
  }

  /// `X BTC left`, or the NGN target when sats cannot be derived.
  String get remainingLabel => targetSats > 0
      ? '${BitSaveFormatters.formatBtcFromSats(remainingSats)} left'
      : 'Target ${BitSaveFormatters.formatNgn(targetNgn)}';
}

/// Resolves [goal]'s amounts. Pass [allocatedSats] (see
/// [allocatedSatsForGoal]) whenever transaction history is available so the
/// list and detail agree exactly.
GoalAmounts resolveGoalAmounts({
  required BitSaveSavingsGoal goal,
  required double btcPriceNgn,
  int? allocatedSats,
}) {
  final hasRate = btcPriceNgn > 0;
  final savedNgn = goal.savedAmountDouble;
  final targetNgn = goal.targetAmountDouble;

  final targetSats = _ngnToSats(targetNgn, btcPriceNgn);

  final int savedSats;
  final bool savedSatsEstimated;
  if (allocatedSats != null) {
    savedSats = allocatedSats < 0 ? 0 : allocatedSats;
    savedSatsEstimated = false;
  } else {
    savedSats = _ngnToSats(savedNgn, btcPriceNgn);
    savedSatsEstimated = true;
  }

  final remainingSats = targetSats > savedSats ? targetSats - savedSats : 0;

  final double progress;
  if (targetSats > 0) {
    progress = (savedSats / targetSats).clamp(0.0, 1.0);
  } else if (targetNgn > 0) {
    progress = (savedNgn / targetNgn).clamp(0.0, 1.0);
  } else {
    progress = 0.0;
  }

  return GoalAmounts._(
    savedSats: savedSats,
    savedSatsEstimated: savedSatsEstimated,
    targetSats: targetSats,
    remainingSats: remainingSats,
    progress: progress,
    estimatedSavedNgn: _satsToNgn(savedSats, btcPriceNgn),
    savedNgn: savedNgn,
    targetNgn: targetNgn,
    hasRate: hasRate,
  );
}
