import 'package:flutter_test/flutter_test.dart';
import 'package:soundpad/domain/models/category_tab.dart';
import 'package:soundpad/domain/models/sound_item.dart';

void main() {
  test('models compare by value', () {
    const a = SoundItem(name: 'x', path: '/x.mp3');
    const b = SoundItem(name: 'x', path: '/x.mp3');
    expect(a, b);
    expect(const CategoryTab(name: 'c', sounds: [a]), const CategoryTab(name: 'c', sounds: [b]));
  });
}
