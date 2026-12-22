import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/surgery/pediatric_surgery_waiting_repository.dart';

void main() {
  test('detects duplicate waiting-list phones despite formatting', () {
    expect(
      hasDuplicateWaitingListPhone('010-1234-5678', [
        '01111111111',
        '010 1234 5678',
      ]),
      isTrue,
    );
  });

  test('detects a match in a multi-number phone entry', () {
    expect(
      hasDuplicateWaitingListPhone('01111111111', [
        '01000000000, 011-1111-1111',
      ]),
      isTrue,
    );
  });

  test('does not report empty or unmatched phone numbers as duplicates', () {
    expect(hasDuplicateWaitingListPhone('', ['01012345678']), isFalse);
    expect(
      hasDuplicateWaitingListPhone('01234567890', ['01012345678']),
      isFalse,
    );
  });
}
