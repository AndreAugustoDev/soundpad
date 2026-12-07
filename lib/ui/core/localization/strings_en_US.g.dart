///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

part of 'strings.g.dart';

// Path: <root>
typedef TranslationsEnUs = Translations; // ignore: unused_element

class Translations with BaseTranslations<AppLocale, Translations> {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  Translations({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<AppLocale, Translations>? meta,
  }) : assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
       _meta =
           meta ??
           TranslationMetadata(
             locale: AppLocale.enUs,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <en-US>.
  final TranslationMetadata<AppLocale, Translations> _meta;
  @override
  TranslationMetadata<AppLocale, Translations> get $meta => _meta;

  /// Access flat map
  dynamic operator [](String key) => _meta.getTranslation(key);

  late final Translations _root = this; // ignore: unused_field

  Translations $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) =>
      Translations(meta: meta ?? this.$meta);

  // Translations

  /// The language's own name, shown in the language picker.
  ///
  /// en-US: 'English (US)'
  String get languageName => 'English (US)';

  late final Translations$topBar$en_US topBar = Translations$topBar$en_US._(_root);
  late final Translations$sidebar$en_US sidebar = Translations$sidebar$en_US._(_root);
  late final Translations$settings$en_US settings = Translations$settings$en_US._(_root);
  late final Translations$playback$en_US playback = Translations$playback$en_US._(_root);
  late final Translations$rename$en_US rename = Translations$rename$en_US._(_root);
  late final Translations$shortcut$en_US shortcut = Translations$shortcut$en_US._(_root);
  late final Translations$delete$en_US delete = Translations$delete$en_US._(_root);
  late final Translations$moveLibrary$en_US moveLibrary = Translations$moveLibrary$en_US._(_root);
  late final Translations$cover$en_US cover = Translations$cover$en_US._(_root);
  late final Translations$empty$en_US empty = Translations$empty$en_US._(_root);
  late final Translations$errors$en_US errors = Translations$errors$en_US._(_root);
}

// Path: topBar
class Translations$topBar$en_US {
  Translations$topBar$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Placeholder of the search box above the grid.
  ///
  /// en-US: 'Search all sounds'
  String get searchHint => 'Search all sounds';

  /// Tooltip of the button that empties the search box.
  ///
  /// en-US: 'Clear search'
  String get clearSearch => 'Clear search';

  /// Tooltip of the mute toggle while sound is on.
  ///
  /// en-US: 'Mute'
  String get mute => 'Mute';

  /// Tooltip of the mute toggle while muted.
  ///
  /// en-US: 'Unmute'
  String get unmute => 'Unmute';

  /// Tooltip of the mute toggle of the chosen output device (such as a virtual cable) while sound is on. {device} is its name.
  ///
  /// en-US: 'Mute {device}'
  String muteOutput({required Object device}) => 'Mute ${device}';

  /// Tooltip of the mute toggle of the chosen output device while muted. {device} is its name.
  ///
  /// en-US: 'Unmute {device}'
  String unmuteOutput({required Object device}) => 'Unmute ${device}';

  /// Accessibility label of the volume slider of the chosen output device, shown while the sound is also heard on the default device. {device} is its name.
  ///
  /// en-US: 'Volume sent to {device}'
  String outputVolume({required Object device}) => 'Volume sent to ${device}';

  /// Tooltip of the mute toggle of the sound repeated on the default device (what the user hears) while sound is on.
  ///
  /// en-US: 'Mute what you hear'
  String get muteMonitor => 'Mute what you hear';

  /// Tooltip of the mute toggle of the sound repeated on the default device while muted.
  ///
  /// en-US: 'Unmute what you hear'
  String get unmuteMonitor => 'Unmute what you hear';

  /// Accessibility label of the volume slider of the sound repeated on the default device.
  ///
  /// en-US: 'Volume you hear'
  String get monitorVolume => 'Volume you hear';
}

// Path: sidebar
class Translations$sidebar$en_US {
  Translations$sidebar$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Caption above the category list.
  ///
  /// en-US: 'Categories'
  String get categories => 'Categories';

  /// Name of the category holding the audio files placed directly in the sounds folder, not in a subfolder.
  ///
  /// en-US: 'General'
  String get rootCategory => 'General';

  /// Tooltip of the icon button next to the app name, at the top of the sidebar, that opens the settings page, followed by its shortcut in parentheses.
  ///
  /// en-US: 'Settings'
  String get settings => 'Settings';
}

// Path: settings
class Translations$settings$en_US {
  Translations$settings$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Title of the settings page.
  ///
  /// en-US: 'Settings'
  String get title => 'Settings';

  /// Tooltip of the button that closes the settings page.
  ///
  /// en-US: 'Back'
  String get back => 'Back';

  /// Caption of the theme section.
  ///
  /// en-US: 'Appearance'
  String get appearance => 'Appearance';

  /// Label of the theme picker.
  ///
  /// en-US: 'Theme'
  String get theme => 'Theme';

  /// Theme option that follows the operating system.
  ///
  /// en-US: 'System'
  String get themeSystem => 'System';

  /// Light theme option.
  ///
  /// en-US: 'Light'
  String get themeLight => 'Light';

  /// Dark theme option.
  ///
  /// en-US: 'Dark'
  String get themeDark => 'Dark';

  /// Caption of the audio output section.
  ///
  /// en-US: 'Audio'
  String get audio => 'Audio';

  /// Label of the output device picker.
  ///
  /// en-US: 'Output'
  String get outputDevice => 'Output';

  /// Output option that follows the operating system's default device.
  ///
  /// en-US: 'System default'
  String get outputSystemDefault => 'System default';

  /// Hint under the output device picker.
  ///
  /// en-US: 'To play into calls and games as a microphone, pick a virtual cable such as VB-CABLE's “CABLE Input” and use its “CABLE Output” as the microphone there.'
  String get outputHint =>
      'To play into calls and games as a microphone, pick a virtual cable such as VB-CABLE\'s “CABLE Input” and use its “CABLE Output” as the microphone there.';

  /// Label of the switch that also plays sounds on the system's default device.
  ///
  /// en-US: 'Hear it here'
  String get monitor => 'Hear it here';

  /// Hint under the monitoring switch.
  ///
  /// en-US: 'While another output is chosen, sounds also play on the system's default device, so you hear what goes into the cable without turning on “Listen to this device”.'
  String get monitorHint =>
      'While another output is chosen, sounds also play on the system\'s default device, so you hear what goes into the cable without turning on “Listen to this device”.';

  /// Caption of the interface language section.
  ///
  /// en-US: 'Language'
  String get language => 'Language';

  /// Label of the dropdown that picks the interface language, with country flags.
  ///
  /// en-US: 'Interface language'
  String get interfaceLanguage => 'Interface language';

  /// Caption of the section about the sounds folder.
  ///
  /// en-US: 'Library'
  String get library => 'Library';

  /// Label of the sounds folder path.
  ///
  /// en-US: 'Sounds folder'
  String get soundsFolder => 'Sounds folder';

  /// Button that shows the sounds folder in the system file manager.
  ///
  /// en-US: 'Open folder'
  String get openFolder => 'Open folder';

  /// Button that picks another folder for the sounds library.
  ///
  /// en-US: 'Change folder…'
  String get changeFolder => 'Change folder…';

  /// Confirm button of the system folder picker that chooses the new sounds folder.
  ///
  /// en-US: 'Use this folder'
  String get chooseFolder => 'Use this folder';

  /// Button that switches the sounds library back to the default folder; shown only while another folder is in use.
  ///
  /// en-US: 'Use the default folder'
  String get defaultFolder => 'Use the default folder';

  /// Shown while the library's contents move to the new folder.
  ///
  /// en-US: 'Moving the sounds…'
  String get movingSounds => 'Moving the sounds…';

  /// Explanation under the sounds folder path.
  ///
  /// en-US: 'Each subfolder is a category, and every audio file inside it becomes a pad. Audio files placed directly in this folder go to General.'
  String get soundsFolderHint =>
      'Each subfolder is a category, and every audio file inside it becomes a pad. Audio files placed directly in this folder go to General.';
}

// Path: playback
class Translations$playback$en_US {
  Translations$playback$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Context menu entry that plays a pad.
  ///
  /// en-US: 'Play'
  String get play => 'Play';

  /// Stop button and context menu entry.
  ///
  /// en-US: 'Stop'
  String get stop => 'Stop';

  /// Tooltip of the stop button in the now-playing bar.
  ///
  /// en-US: 'Stop (Esc)'
  String get stopHint => 'Stop (Esc)';

  /// Name shown when the playing file is no longer in the library.
  ///
  /// en-US: 'Unknown'
  String get unknownSound => 'Unknown';
}

// Path: rename
class Translations$rename$en_US {
  Translations$rename$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Tooltip of the pencil next to the sound's name in its context menu.
  ///
  /// en-US: 'Rename'
  String get menu => 'Rename';

  /// Title of the rename dialog.
  ///
  /// en-US: 'Rename sound'
  String get title => 'Rename sound';

  /// Shown under the rename field when the name is not valid; characters lists the forbidden ones.
  ///
  /// en-US: 'This name can't be used. Avoid {characters} and a dot or space at the end.'
  String invalid({required Object characters}) =>
      'This name can\'t be used. Avoid ${characters} and a dot or space at the end.';

  /// Button that renames the sound.
  ///
  /// en-US: 'Rename'
  String get confirm => 'Rename';

  /// Button that closes the rename dialog without changes.
  ///
  /// en-US: 'Cancel'
  String get cancel => 'Cancel';
}

// Path: shortcut
class Translations$shortcut$en_US {
  Translations$shortcut$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Context menu entry that binds a keyboard shortcut to the sound.
  ///
  /// en-US: 'Set shortcut…'
  String get menu => 'Set shortcut…';

  /// Title of the shortcut dialog.
  ///
  /// en-US: 'Shortcut for {name}'
  String title({required Object name}) => 'Shortcut for ${name}';

  /// Shown in the shortcut dialog before any key is pressed.
  ///
  /// en-US: 'Press the keys'
  String get prompt => 'Press the keys';

  /// Explains the shortcut dialog; meta is the platform name of the Windows/Command key.
  ///
  /// en-US: 'Works in every app, even with Soundpad in the background. Use Ctrl, Alt, Shift or {meta} with a key; F1–F24 and the numeric keypad also work alone.'
  String hint({required Object meta}) =>
      'Works in every app, even with Soundpad in the background. Use Ctrl, Alt, Shift or ${meta} with a key; F1–F24 and the numeric keypad also work alone.';

  /// The pressed key cannot be a shortcut on its own.
  ///
  /// en-US: 'Add Ctrl, Alt, Shift or {meta}: a key alone would stop working in other apps.'
  String needsModifier({required Object meta}) =>
      'Add Ctrl, Alt, Shift or ${meta}: a key alone would stop working in other apps.';

  /// The pressed shortcut already belongs to another sound.
  ///
  /// en-US: 'Used by {name}; saving moves it here.'
  String taken({required Object name}) => 'Used by ${name}; saving moves it here.';

  /// Button that removes the sound's shortcut.
  ///
  /// en-US: 'Remove'
  String get remove => 'Remove';

  /// Button that closes the shortcut dialog without changes.
  ///
  /// en-US: 'Cancel'
  String get cancel => 'Cancel';

  /// Button that saves the shortcut.
  ///
  /// en-US: 'Save'
  String get confirm => 'Save';
}

// Path: delete
class Translations$delete$en_US {
  Translations$delete$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Context menu entry that asks to delete a pad's file.
  ///
  /// en-US: 'Delete file…'
  String get menu => 'Delete file…';

  /// Title of the delete confirmation dialog.
  ///
  /// en-US: 'Delete file?'
  String get title => 'Delete file?';

  /// Body of the delete confirmation dialog.
  ///
  /// en-US: '"{fileName}" will be permanently deleted from disk.'
  String body({required Object fileName}) => '"${fileName}" will be permanently deleted from disk.';

  /// Warning under the delete confirmation body.
  ///
  /// en-US: 'This cannot be undone.'
  String get irreversible => 'This cannot be undone.';

  /// Button that confirms the deletion.
  ///
  /// en-US: 'Delete'
  String get confirm => 'Delete';

  /// Button that closes the delete dialog without deleting.
  ///
  /// en-US: 'Cancel'
  String get cancel => 'Cancel';
}

// Path: moveLibrary
class Translations$moveLibrary$en_US {
  Translations$moveLibrary$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Title of the dialog asked when the sounds folder changes while the current one has sounds.
  ///
  /// en-US: 'Move your sounds?'
  String get title => 'Move your sounds?';

  /// Body of the dialog that asks whether the library's contents move to the new folder.
  ///
  /// en-US: 'The current folder has sounds. Move its categories, sounds, covers and shortcuts to the new folder, or leave them where they are and only switch?'
  String get body =>
      'The current folder has sounds. Move its categories, sounds, covers and shortcuts to the new folder, or leave them where they are and only switch?';

  /// Label of the current sounds folder's path.
  ///
  /// en-US: 'From'
  String get from => 'From';

  /// Label of the new sounds folder's path.
  ///
  /// en-US: 'To'
  String get to => 'To';

  /// Button that keeps the current sounds folder.
  ///
  /// en-US: 'Cancel'
  String get cancel => 'Cancel';

  /// Button that switches to the new folder and leaves the sounds in the old one.
  ///
  /// en-US: 'Only switch'
  String get keep => 'Only switch';

  /// Button that moves everything to the new folder and switches to it.
  ///
  /// en-US: 'Move'
  String get move => 'Move';
}

// Path: cover
class Translations$cover$en_US {
  Translations$cover$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Context menu entry that opens the cover dialog.
  ///
  /// en-US: 'Set image…'
  String get menu => 'Set image…';

  /// Title of the cover dialog.
  ///
  /// en-US: 'Set image'
  String get title => 'Set image';

  /// Placeholder of the cover dialog's field, which takes a web address or a file path.
  ///
  /// en-US: 'Paste an image URL or choose a file'
  String get fieldHint => 'Paste an image URL or choose a file';

  /// Tooltip of the folder button that opens the file picker.
  ///
  /// en-US: 'Choose a file'
  String get browse => 'Choose a file';

  /// File type filter of the cover image picker.
  ///
  /// en-US: 'Images'
  String get imageFiles => 'Images';

  /// Hint under the cover field.
  ///
  /// en-US: 'PNG, JPEG or WebP image, up to {maxMb: int} MB.'
  String formatsHint({required int maxMb}) => 'PNG, JPEG or WebP image, up to ${maxMb} MB.';

  /// Button that sets the cover from the field.
  ///
  /// en-US: 'Set image'
  String get confirm => 'Set image';

  /// Button that closes the cover dialog without changes.
  ///
  /// en-US: 'Cancel'
  String get cancel => 'Cancel';
}

// Path: empty
class Translations$empty$en_US {
  Translations$empty$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Shown when the sounds folder has no audio files and no subfolders.
  ///
  /// en-US: 'No sounds yet'
  String get libraryTitle => 'No sounds yet';

  /// Followed by the path of the sounds folder.
  ///
  /// en-US: 'Put audio files (mp3, wav, ogg, flac) in this folder, or sort them into subfolders, one per category:'
  String get libraryBody =>
      'Put audio files (mp3, wav, ogg, flac) in this folder, or sort them into subfolders, one per category:';

  /// Tip under the empty library message.
  ///
  /// en-US: 'Put an image with the same name in a covers folder next to the sound, or right-click a pad, to give it a cover.'
  String get coverTip =>
      'Put an image with the same name in a covers folder next to the sound, or right-click a pad, to give it a cover.';

  /// Shown when the selected category has no sounds.
  ///
  /// en-US: 'This folder is empty'
  String get folderTitle => 'This folder is empty';

  /// Body of the empty category message.
  ///
  /// en-US: 'Drop supported audio files into it; they appear automatically.'
  String get folderBody => 'Drop supported audio files into it; they appear automatically.';

  /// Shown when the search finds nothing.
  ///
  /// en-US: 'No matches'
  String get noMatchesTitle => 'No matches';

  /// Body of the no-matches message.
  ///
  /// en-US: 'No sound matches "{query}".'
  String noMatchesBody({required Object query}) => 'No sound matches "${query}".';
}

// Path: errors
class Translations$errors$en_US {
  Translations$errors$en_US._(this._root);

  final Translations _root; // ignore: unused_field

  // Translations

  /// Tooltip of the button that hides the error bar.
  ///
  /// en-US: 'Dismiss'
  String get dismiss => 'Dismiss';

  /// The sounds folder could not be created.
  ///
  /// en-US: 'Could not create {path}: {error}'
  String createFolderFailed({required Object path, required Object error}) => 'Could not create ${path}: ${error}';

  /// The file manager could not be started to show the sounds folder.
  ///
  /// en-US: 'Could not open the folder: {error}'
  String openFolderFailed({required Object error}) => 'Could not open the folder: ${error}';

  /// The library cannot move into a folder that overlaps it.
  ///
  /// en-US: 'The new folder cannot be the sounds folder itself, a folder inside it or one that holds it.'
  String get libraryNested =>
      'The new folder cannot be the sounds folder itself, a folder inside it or one that holds it.';

  /// An entry of the library has the name of one already in the new folder.
  ///
  /// en-US: 'The new folder already has {name}; nothing was moved.'
  String libraryExists({required Object name}) => 'The new folder already has ${name}; nothing was moved.';

  /// The library's contents could not be moved; what had moved was put back.
  ///
  /// en-US: 'Could not move the sounds: {error}. Everything was left in the current folder.'
  String libraryMoveFailed({required Object error}) =>
      'Could not move the sounds: ${error}. Everything was left in the current folder.';

  /// The chosen output device could not be used.
  ///
  /// en-US: 'Could not switch the audio output: {error}'
  String outputDeviceFailed({required Object error}) => 'Could not switch the audio output: ${error}';

  /// The system file picker failed to open.
  ///
  /// en-US: 'Could not open the file picker: {error}'
  String filePickerFailed({required Object error}) => 'Could not open the file picker: ${error}';

  /// The new name is taken by another file in the category.
  ///
  /// en-US: 'There is already a sound named {name} in this category.'
  String renameExists({required Object name}) => 'There is already a sound named ${name} in this category.';

  /// The sound or its cover could not be renamed.
  ///
  /// en-US: 'Could not rename {name}: {error}'
  String renameFailed({required Object name, required Object error}) => 'Could not rename ${name}: ${error}';

  /// The chosen file or downloaded data is not a supported image.
  ///
  /// en-US: '{name}: the image is not PNG, JPEG or WebP.'
  String coverNotImage({required Object name}) => '${name}: the image is not PNG, JPEG or WebP.';

  /// The cover image exceeds the size limit.
  ///
  /// en-US: '{name}: the image is larger than {maxMb: int} MB.'
  String coverTooLarge({required Object name, required int maxMb}) => '${name}: the image is larger than ${maxMb} MB.';

  /// The cover image could not be downloaded.
  ///
  /// en-US: 'Could not download the image for {name}: {error}'
  String coverDownloadFailed({required Object name, required Object error}) =>
      'Could not download the image for ${name}: ${error}';

  /// The cover image could not be read or saved.
  ///
  /// en-US: 'Could not set the image for {name}: {error}'
  String coverSaveFailed({required Object name, required Object error}) =>
      'Could not set the image for ${name}: ${error}';

  /// The system refused to register a shortcut.
  ///
  /// en-US: 'The shortcut {keys} for {name} is taken by another app or the system: {error}'
  String shortcutUnavailable({required Object keys, required Object name, required Object error}) =>
      'The shortcut ${keys} for ${name} is taken by another app or the system: ${error}';

  /// The shortcuts file could not be written.
  ///
  /// en-US: 'Could not save the shortcuts in {path}: {error}'
  String shortcutSaveFailed({required Object path, required Object error}) =>
      'Could not save the shortcuts in ${path}: ${error}';

  /// A sound file could not be deleted.
  ///
  /// en-US: 'Could not delete {path}: {error}'
  String deleteFailed({required Object path, required Object error}) => 'Could not delete ${path}: ${error}';
}

/// The flat map containing all translations for locale <en-US>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on Translations {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
      'languageName' => 'English (US)',
      'topBar.searchHint' => 'Search all sounds',
      'topBar.clearSearch' => 'Clear search',
      'topBar.mute' => 'Mute',
      'topBar.unmute' => 'Unmute',
      'topBar.muteOutput' => ({required Object device}) => 'Mute ${device}',
      'topBar.unmuteOutput' => ({required Object device}) => 'Unmute ${device}',
      'topBar.outputVolume' => ({required Object device}) => 'Volume sent to ${device}',
      'topBar.muteMonitor' => 'Mute what you hear',
      'topBar.unmuteMonitor' => 'Unmute what you hear',
      'topBar.monitorVolume' => 'Volume you hear',
      'sidebar.categories' => 'Categories',
      'sidebar.rootCategory' => 'General',
      'sidebar.settings' => 'Settings',
      'settings.title' => 'Settings',
      'settings.back' => 'Back',
      'settings.appearance' => 'Appearance',
      'settings.theme' => 'Theme',
      'settings.themeSystem' => 'System',
      'settings.themeLight' => 'Light',
      'settings.themeDark' => 'Dark',
      'settings.audio' => 'Audio',
      'settings.outputDevice' => 'Output',
      'settings.outputSystemDefault' => 'System default',
      'settings.outputHint' => 'To play into calls and games as a microphone, pick a virtual cable such as VB-CABLE\'s “CABLE Input” and use its “CABLE Output” as the microphone there.',
      'settings.monitor' => 'Hear it here',
      'settings.monitorHint' => 'While another output is chosen, sounds also play on the system\'s default device, so you hear what goes into the cable without turning on “Listen to this device”.',
      'settings.language' => 'Language',
      'settings.interfaceLanguage' => 'Interface language',
      'settings.library' => 'Library',
      'settings.soundsFolder' => 'Sounds folder',
      'settings.openFolder' => 'Open folder',
      'settings.changeFolder' => 'Change folder…',
      'settings.chooseFolder' => 'Use this folder',
      'settings.defaultFolder' => 'Use the default folder',
      'settings.movingSounds' => 'Moving the sounds…',
      'settings.soundsFolderHint' => 'Each subfolder is a category, and every audio file inside it becomes a pad. Audio files placed directly in this folder go to General.',
      'playback.play' => 'Play',
      'playback.stop' => 'Stop',
      'playback.stopHint' => 'Stop (Esc)',
      'playback.unknownSound' => 'Unknown',
      'rename.menu' => 'Rename',
      'rename.title' => 'Rename sound',
      'rename.invalid' => ({
        required Object characters,
      }) => 'This name can\'t be used. Avoid ${characters} and a dot or space at the end.',
      'rename.confirm' => 'Rename',
      'rename.cancel' => 'Cancel',
      'shortcut.menu' => 'Set shortcut…',
      'shortcut.title' => ({required Object name}) => 'Shortcut for ${name}',
      'shortcut.prompt' => 'Press the keys',
      'shortcut.hint' => ({
        required Object meta,
      }) => 'Works in every app, even with Soundpad in the background. Use Ctrl, Alt, Shift or ${meta} with a key; F1–F24 and the numeric keypad also work alone.',
      'shortcut.needsModifier' => ({
        required Object meta,
      }) => 'Add Ctrl, Alt, Shift or ${meta}: a key alone would stop working in other apps.',
      'shortcut.taken' => ({required Object name}) => 'Used by ${name}; saving moves it here.',
      'shortcut.remove' => 'Remove',
      'shortcut.cancel' => 'Cancel',
      'shortcut.confirm' => 'Save',
      'delete.menu' => 'Delete file…',
      'delete.title' => 'Delete file?',
      'delete.body' => ({required Object fileName}) => '"${fileName}" will be permanently deleted from disk.',
      'delete.irreversible' => 'This cannot be undone.',
      'delete.confirm' => 'Delete',
      'delete.cancel' => 'Cancel',
      'moveLibrary.title' => 'Move your sounds?',
      'moveLibrary.body' => 'The current folder has sounds. Move its categories, sounds, covers and shortcuts to the new folder, or leave them where they are and only switch?',
      'moveLibrary.from' => 'From',
      'moveLibrary.to' => 'To',
      'moveLibrary.cancel' => 'Cancel',
      'moveLibrary.keep' => 'Only switch',
      'moveLibrary.move' => 'Move',
      'cover.menu' => 'Set image…',
      'cover.title' => 'Set image',
      'cover.fieldHint' => 'Paste an image URL or choose a file',
      'cover.browse' => 'Choose a file',
      'cover.imageFiles' => 'Images',
      'cover.formatsHint' => ({required int maxMb}) => 'PNG, JPEG or WebP image, up to ${maxMb} MB.',
      'cover.confirm' => 'Set image',
      'cover.cancel' => 'Cancel',
      'empty.libraryTitle' => 'No sounds yet',
      'empty.libraryBody' =>
        'Put audio files (mp3, wav, ogg, flac) in this folder, or sort them into subfolders, one per category:',
      'empty.coverTip' => 'Put an image with the same name in a covers folder next to the sound, or right-click a pad, to give it a cover.',
      'empty.folderTitle' => 'This folder is empty',
      'empty.folderBody' => 'Drop supported audio files into it; they appear automatically.',
      'empty.noMatchesTitle' => 'No matches',
      'empty.noMatchesBody' => ({required Object query}) => 'No sound matches "${query}".',
      'errors.dismiss' => 'Dismiss',
      'errors.createFolderFailed' => ({
        required Object path,
        required Object error,
      }) => 'Could not create ${path}: ${error}',
      'errors.openFolderFailed' => ({required Object error}) => 'Could not open the folder: ${error}',
      'errors.libraryNested' =>
        'The new folder cannot be the sounds folder itself, a folder inside it or one that holds it.',
      'errors.libraryExists' => ({required Object name}) => 'The new folder already has ${name}; nothing was moved.',
      'errors.libraryMoveFailed' => ({
        required Object error,
      }) => 'Could not move the sounds: ${error}. Everything was left in the current folder.',
      'errors.outputDeviceFailed' => ({required Object error}) => 'Could not switch the audio output: ${error}',
      'errors.filePickerFailed' => ({required Object error}) => 'Could not open the file picker: ${error}',
      'errors.renameExists' => ({required Object name}) => 'There is already a sound named ${name} in this category.',
      'errors.renameFailed' => ({required Object name, required Object error}) => 'Could not rename ${name}: ${error}',
      'errors.coverNotImage' => ({required Object name}) => '${name}: the image is not PNG, JPEG or WebP.',
      'errors.coverTooLarge' => ({
        required Object name,
        required int maxMb,
      }) => '${name}: the image is larger than ${maxMb} MB.',
      'errors.coverDownloadFailed' => ({
        required Object name,
        required Object error,
      }) => 'Could not download the image for ${name}: ${error}',
      'errors.coverSaveFailed' => ({
        required Object name,
        required Object error,
      }) => 'Could not set the image for ${name}: ${error}',
      'errors.shortcutUnavailable' => ({
        required Object keys,
        required Object name,
        required Object error,
      }) => 'The shortcut ${keys} for ${name} is taken by another app or the system: ${error}',
      'errors.shortcutSaveFailed' => ({
        required Object path,
        required Object error,
      }) => 'Could not save the shortcuts in ${path}: ${error}',
      'errors.deleteFailed' => ({required Object path, required Object error}) => 'Could not delete ${path}: ${error}',
      _ => null,
    };
  }
}
