import 'package:flutter_test/flutter_test.dart';

import 'package:workspace/utils/id_utils.dart';

void main() {
  test('parseId handles ints, nums, strings, and invalids', () {
    expect(parseId(5), 5);
    expect(parseId(5.9), 5);
    expect(parseId('42'), 42);
    expect(parseId('bad'), isNull);
    expect(parseId(null), isNull);
    expect(parseId({'id': 1}), isNull);
  });
}
