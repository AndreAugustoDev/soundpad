import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:soundpad/data/services/folders.dart';

void main() {
  final home = p.join(p.rootPrefix(p.current), 'home', 'ana');

  group('parseMusicDir', () {
    test(r'expands $HOME', () {
      expect(parseMusicDir('XDG_MUSIC_DIR="\$HOME/Música"\n', home), p.join(home, 'Música'));
    });

    test('keeps absolute paths and skips other entries and comments', () {
      final absolute = p.join(p.rootPrefix(p.current), 'media', 'music');
      final contents =
          '# written by xdg-user-dirs-update\nXDG_DESKTOP_DIR="\$HOME/Desktop"\n'
          'XDG_MUSIC_DIR="${absolute.replaceAll(r'\', '/')}"\n';
      expect(parseMusicDir(contents, home), p.normalize(absolute));
    });

    test('reads a disabled or missing entry as null', () {
      expect(parseMusicDir('XDG_MUSIC_DIR="\$HOME/"\n', home), isNull);
      expect(parseMusicDir('XDG_MUSIC_DIR="\$HOME"\n', home), isNull);
      expect(parseMusicDir('XDG_VIDEOS_DIR="\$HOME/Videos"\n', home), isNull);
      expect(parseMusicDir('XDG_MUSIC_DIR="relative/music"\n', home), isNull);
    });
  });

  group('musicDirectory', () {
    test(r'prefers $XDG_MUSIC_DIR', () {
      final music = p.join(home, 'Songs');
      expect(musicDirectory({'HOME': home, 'XDG_MUSIC_DIR': music}, 'XDG_MUSIC_DIR="\$HOME/Other"'), music);
    });

    test('then user-dirs.dirs, then Music in the home folder', () {
      expect(musicDirectory({'HOME': home}, 'XDG_MUSIC_DIR="\$HOME/Musik"'), p.join(home, 'Musik'));
      expect(musicDirectory({'HOME': home}, null), p.join(home, 'Music'));
    });

    test(r'uses %USERPROFILE% when $HOME is unset, and gives up without either', () {
      expect(musicDirectory({'USERPROFILE': home}, null), p.join(home, 'Music'));
      expect(musicDirectory({}, null), isNull);
    });
  });

  test(r'user-dirs.dirs lives under $XDG_CONFIG_HOME, else ~/.config', () {
    final config = p.join(home, 'cfg');
    expect(userDirsFile({'HOME': home, 'XDG_CONFIG_HOME': config}), p.join(config, 'user-dirs.dirs'));
    expect(userDirsFile({'HOME': home}), p.join(home, '.config', 'user-dirs.dirs'));
    expect(userDirsFile({}), isNull);
  });
}
