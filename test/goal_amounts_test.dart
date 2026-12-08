import 'package:flutter_test/flutter_test.dart';

import 'package:bitSave/core/data/models/api_models.dart';
import 'package:bitSave/ui/views/goals/goal_amounts.dart';

BitSaveSavingsGoal _goal({
  String id = 'goal-1',
  String target = '100000.00',
  String saved = '25000.00',
}) {
  return BitSaveSavingsGoal(
    id: id,
    userId: 'user-1',
    name: 'Test goal',
    targetAmountNgn: target,
    savedAmountNgn: saved,
  );
}

BitSaveTransaction _tx({
  required String id,
  String? goalId = 'goal-1',
  String status = 'completed',
  int sats = 0,
}) {
  return BitSaveTransaction(
    id: id,
    userId: 'user-1',
    goalId: goalId,
    type: 'GOAL_ALLOCATION',
    status: status,
    fiatAmount: '0.00',
    fiatCurrency: 'NGN',
    btcAmountSats: sats,
    provider: 'test',
    providerTransactionId: 'provider-$id',
  );
}

void main() {
  group('allocatedSatsForGoal', () {
    test('sums only completed transactions for the goal', () {
      final txs = [
        _tx(id: 'a', sats: 10000),
        _tx(id: 'b', sats: 5000, status: 'COMPLETED'),
        _tx(id: 'c', sats: 7000, status: 'pending'),
        _tx(id: 'd', sats: 9000, goalId: 'other-goal'),
        _tx(id: 'e', sats: 11000, goalId: null),
      ];

      expect(allocatedSatsForGoal('goal-1', txs), 15000);
    });

    test('returns zero when nothing matches', () {
      expect(allocatedSatsForGoal('goal-1', const []), 0);
    });
  });

  group('resolveGoalAmounts without a rate', () {
    test('falls back to NGN bookkeeping', () {
      final amounts = resolveGoalAmounts(goal: _goal(), btcPriceNgn: 0);

      expect(amounts.hasRate, isFalse);
      expect(amounts.savedSats, 0);
      expect(amounts.targetSats, 0);
      expect(amounts.estimatedSavedNgn, isNull);
      expect(amounts.savedPrimaryLabel, '₦25,000.00');
      expect(amounts.savedSecondaryLabel, 'Target ₦100,000.00');
      expect(amounts.remainingLabel, 'Target ₦100,000.00');
      expect(amounts.progress, 0.25);
    });

    test('still shows actual sats when allocations are known', () {
      final amounts = resolveGoalAmounts(
        goal: _goal(),
        btcPriceNgn: 0,
        allocatedSats: 12500,
      );

      expect(amounts.savedSats, 12500);
      expect(amounts.savedSatsEstimated, isFalse);
      expect(amounts.savedPrimaryLabel, '0.00012500 BTC');
      expect(
        amounts.savedSecondaryLabel,
        '12,500 sats • Target ₦100,000.00',
      );
      expect(amounts.estimatedSavedNgn, isNull);
    });
  });

  group('resolveGoalAmounts with a rate', () {
    // ₦100,000,000 per BTC → ₦1 = 1 sat.
    const rate = 100000000.0;

    test('estimates sats from NGN when allocations are unknown', () {
      final amounts = resolveGoalAmounts(goal: _goal(), btcPriceNgn: rate);

      expect(amounts.savedSats, 25000);
      expect(amounts.targetSats, 100000);
      expect(amounts.remainingSats, 75000);
      expect(amounts.savedSatsEstimated, isTrue);
      expect(amounts.savedPrimaryLabel, '0.00025000 BTC');
      expect(
        amounts.savedSecondaryLabel,
        '25,000 sats • Target 0.00100000 BTC',
      );
      expect(amounts.remainingLabel, '0.00075000 BTC left');
      expect(amounts.estimatedSavedNgn, 25000.00);
      expect(amounts.progress, 0.25);
    });

    test('actual allocated sats win over the NGN estimate', () {
      final amounts = resolveGoalAmounts(
        goal: _goal(),
        btcPriceNgn: rate,
        allocatedSats: 10000,
      );

      expect(amounts.savedSats, 10000);
      expect(amounts.savedSatsEstimated, isFalse);
      expect(amounts.savedPrimaryLabel, '0.00010000 BTC');
      expect(amounts.estimatedSavedNgn, 10000.00);
      expect(amounts.progress, 0.1);
      expect(amounts.remainingSats, 90000);
    });

    test('list and detail agree for the same inputs', () {
      final goal = _goal();
      final txs = [
        _tx(id: 'a', sats: 600000),
        _tx(id: 'b', sats: 400000),
      ];
      final allocated = allocatedSatsForGoal(goal.id, txs);

      final fromList = resolveGoalAmounts(
        goal: goal,
        btcPriceNgn: rate,
        allocatedSats: allocated,
      );
      final fromDetail = resolveGoalAmounts(
        goal: goal,
        btcPriceNgn: rate,
        allocatedSats: allocated,
      );

      expect(fromList.savedSats, fromDetail.savedSats);
      expect(fromList.savedPrimaryLabel, fromDetail.savedPrimaryLabel);
      expect(fromList.progress, fromDetail.progress);
    });

    test('remaining clamps at zero when over-allocated', () {
      final amounts = resolveGoalAmounts(
        goal: _goal(),
        btcPriceNgn: rate,
        allocatedSats: 20000000,
      );

      expect(amounts.remainingSats, 0);
      expect(amounts.progress, 1.0);
      expect(amounts.remainingLabel, '0.00000000 BTC left');
    });

    test('zero target yields zero progress without dividing by zero', () {
      final amounts = resolveGoalAmounts(
        goal: _goal(target: '0.00', saved: '0.00'),
        btcPriceNgn: rate,
      );

      expect(amounts.progress, 0.0);
      expect(amounts.targetSats, 0);
    });

    test('negative allocated sats clamp to zero', () {
      final amounts = resolveGoalAmounts(
        goal: _goal(),
        btcPriceNgn: rate,
        allocatedSats: -500,
      );

      expect(amounts.savedSats, 0);
    });
  });
}
