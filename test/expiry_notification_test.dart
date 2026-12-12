import 'package:flutter_test/flutter_test.dart';
import 'package:wastewise/data/expiry_notification_service.dart';

void main() {
  group('expiry reminder timing', () {
    test('schedules a heads-up for 9 AM the day before expiry', () {
      final now = DateTime(2026, 12, 12, 12);
      final scheduled = ExpiryNotificationService.reminderTime(
        DateTime(2026, 12, 16),
        now,
      );
      expect(scheduled, DateTime(2026, 12, 15, 9));
    });

    test('uses expiry morning when an item is added on the day before', () {
      final now = DateTime(2026, 12, 12, 10);
      final scheduled = ExpiryNotificationService.reminderTime(
        DateTime(2026, 12, 13),
        now,
      );
      expect(scheduled, DateTime(2026, 12, 13, 9));
    });

    test('does not schedule a reminder for an expired item', () {
      final now = DateTime(2026, 12, 12, 10);
      expect(
        ExpiryNotificationService.reminderTime(DateTime(2026, 12, 11), now),
        isNull,
      );
    });
  });
}
