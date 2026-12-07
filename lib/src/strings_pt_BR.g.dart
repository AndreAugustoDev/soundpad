///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import

import 'package:intl/intl.dart';
import 'package:slang/generated.dart';

import 'strings.g.dart';

// Path: <root>
class TranslationsPtBr with BaseTranslations<AppLocale, Translations> implements Translations {
  /// You can call this constructor and build your own translation instance of this locale.
  /// Constructing via the enum [AppLocale.build] is preferred.
  TranslationsPtBr({
    Map<String, Node>? overrides,
    PluralResolver? cardinalResolver,
    PluralResolver? ordinalResolver,
    TranslationMetadata<AppLocale, Translations>? meta,
  }) : assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
       _meta =
           meta ??
           TranslationMetadata(
             locale: AppLocale.ptBr,
             overrides: overrides ?? {},
             cardinalResolver: cardinalResolver,
             ordinalResolver: ordinalResolver,
           ) {
    _meta.setFlatMapFunction(_flatMapFunction);
  }

  /// Metadata for the translations of <pt-BR>.
  final TranslationMetadata<AppLocale, Translations> _meta;
  @override
  TranslationMetadata<AppLocale, Translations> get $meta => _meta;

  /// Access flat map
  @override
  dynamic operator [](String key) => _meta.getTranslation(key);

  late final TranslationsPtBr _root = this; // ignore: unused_field

  @override
  TranslationsPtBr $copyWith({TranslationMetadata<AppLocale, Translations>? meta}) =>
      TranslationsPtBr(meta: meta ?? this.$meta);

  // Translations
  @override
  String get languageName => 'Português (Brasil)';
  @override
  late final Translations$topBar$pt_BR topBar = Translations$topBar$pt_BR._(_root);
  @override
  late final Translations$sidebar$pt_BR sidebar = Translations$sidebar$pt_BR._(_root);
  @override
  late final Translations$settings$pt_BR settings = Translations$settings$pt_BR._(_root);
  @override
  late final Translations$playback$pt_BR playback = Translations$playback$pt_BR._(_root);
  @override
  late final Translations$rename$pt_BR rename = Translations$rename$pt_BR._(_root);
  @override
  late final Translations$shortcut$pt_BR shortcut = Translations$shortcut$pt_BR._(_root);
  @override
  late final Translations$delete$pt_BR delete = Translations$delete$pt_BR._(_root);
  @override
  late final Translations$moveLibrary$pt_BR moveLibrary = Translations$moveLibrary$pt_BR._(_root);
  @override
  late final Translations$cover$pt_BR cover = Translations$cover$pt_BR._(_root);
  @override
  late final Translations$empty$pt_BR empty = Translations$empty$pt_BR._(_root);
  @override
  late final Translations$errors$pt_BR errors = Translations$errors$pt_BR._(_root);
}

// Path: topBar
class Translations$topBar$pt_BR implements Translations$topBar$en_US {
  Translations$topBar$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get searchHint => 'Buscar em todos os sons';
  @override
  String get clearSearch => 'Limpar busca';
  @override
  String get mute => 'Silenciar';
  @override
  String get unmute => 'Ativar som';
  @override
  String muteOutput({required Object device}) => 'Silenciar ${device}';
  @override
  String unmuteOutput({required Object device}) => 'Ativar som em ${device}';
  @override
  String outputVolume({required Object device}) => 'Volume enviado para ${device}';
  @override
  String get muteMonitor => 'Silenciar o que você ouve';
  @override
  String get unmuteMonitor => 'Voltar a ouvir';
  @override
  String get monitorVolume => 'Volume que você ouve';
}

// Path: sidebar
class Translations$sidebar$pt_BR implements Translations$sidebar$en_US {
  Translations$sidebar$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get categories => 'Categorias';
  @override
  String get rootCategory => 'Geral';
  @override
  String get settings => 'Configurações';
}

// Path: settings
class Translations$settings$pt_BR implements Translations$settings$en_US {
  Translations$settings$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Configurações';
  @override
  String get back => 'Voltar';
  @override
  String get appearance => 'Aparência';
  @override
  String get theme => 'Tema';
  @override
  String get themeSystem => 'Sistema';
  @override
  String get themeLight => 'Claro';
  @override
  String get themeDark => 'Escuro';
  @override
  String get audio => 'Áudio';
  @override
  String get outputDevice => 'Saída';
  @override
  String get outputSystemDefault => 'Padrão do sistema';
  @override
  String get outputHint =>
      'Para tocar em chamadas e jogos como microfone, escolha um cabo virtual como o “CABLE Input” do VB-CABLE e use o “CABLE Output” dele como microfone lá.';
  @override
  String get monitor => 'Ouvir aqui';
  @override
  String get monitorHint =>
      'Com outra saída escolhida, os sons também tocam no dispositivo padrão do sistema, para você ouvir o que vai para o cabo sem ativar “Escutar este dispositivo”.';
  @override
  String get language => 'Idioma';
  @override
  String get interfaceLanguage => 'Idioma da interface';
  @override
  String get library => 'Biblioteca';
  @override
  String get soundsFolder => 'Pasta de sons';
  @override
  String get openFolder => 'Abrir pasta';
  @override
  String get changeFolder => 'Trocar pasta…';
  @override
  String get chooseFolder => 'Usar esta pasta';
  @override
  String get defaultFolder => 'Usar a pasta padrão';
  @override
  String get movingSounds => 'Movendo os sons…';
  @override
  String get soundsFolderHint =>
      'Cada subpasta é uma categoria, e cada arquivo de áudio dentro dela vira um pad. Arquivos de áudio colocados direto nesta pasta ficam em Geral.';
}

// Path: playback
class Translations$playback$pt_BR implements Translations$playback$en_US {
  Translations$playback$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get play => 'Tocar';
  @override
  String get stop => 'Parar';
  @override
  String get stopHint => 'Parar (Esc)';
  @override
  String get unknownSound => 'Desconhecido';
}

// Path: rename
class Translations$rename$pt_BR implements Translations$rename$en_US {
  Translations$rename$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get menu => 'Renomear';
  @override
  String get title => 'Renomear som';
  @override
  String invalid({required Object characters}) =>
      'Esse nome não pode ser usado. Evite ${characters} e ponto ou espaço no final.';
  @override
  String get confirm => 'Renomear';
  @override
  String get cancel => 'Cancelar';
}

// Path: shortcut
class Translations$shortcut$pt_BR implements Translations$shortcut$en_US {
  Translations$shortcut$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get menu => 'Definir atalho…';
  @override
  String title({required Object name}) => 'Atalho de ${name}';
  @override
  String get prompt => 'Pressione as teclas';
  @override
  String hint({required Object meta}) =>
      'Funciona em qualquer aplicativo, mesmo com o Soundpad em segundo plano. Use Ctrl, Alt, Shift ou ${meta} com uma tecla; F1–F24 e o teclado numérico também funcionam sozinhos.';
  @override
  String needsModifier({required Object meta}) =>
      'Adicione Ctrl, Alt, Shift ou ${meta}: uma tecla sozinha deixaria de funcionar nos outros aplicativos.';
  @override
  String taken({required Object name}) => 'Usado por ${name}; salvar o move para cá.';
  @override
  String get remove => 'Remover';
  @override
  String get cancel => 'Cancelar';
  @override
  String get confirm => 'Salvar';
}

// Path: delete
class Translations$delete$pt_BR implements Translations$delete$en_US {
  Translations$delete$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get menu => 'Excluir arquivo…';
  @override
  String get title => 'Excluir arquivo?';
  @override
  String body({required Object fileName}) => '"${fileName}" será excluído permanentemente do disco.';
  @override
  String get irreversible => 'Não é possível desfazer.';
  @override
  String get confirm => 'Excluir';
  @override
  String get cancel => 'Cancelar';
}

// Path: moveLibrary
class Translations$moveLibrary$pt_BR implements Translations$moveLibrary$en_US {
  Translations$moveLibrary$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get title => 'Mover seus sons?';
  @override
  String get body =>
      'A pasta atual tem sons. Mover as categorias, sons, capas e atalhos para a nova pasta, ou deixá-los onde estão e só trocar?';
  @override
  String get from => 'De';
  @override
  String get to => 'Para';
  @override
  String get cancel => 'Cancelar';
  @override
  String get keep => 'Só trocar';
  @override
  String get move => 'Mover';
}

// Path: cover
class Translations$cover$pt_BR implements Translations$cover$en_US {
  Translations$cover$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get menu => 'Definir imagem…';
  @override
  String get title => 'Definir imagem';
  @override
  String get fieldHint => 'Cole a URL de uma imagem ou escolha um arquivo';
  @override
  String get browse => 'Escolher arquivo';
  @override
  String get imageFiles => 'Imagens';
  @override
  String formatsHint({required int maxMb}) => 'Imagem PNG, JPEG ou WebP, de até ${maxMb} MB.';
  @override
  String get confirm => 'Definir imagem';
  @override
  String get cancel => 'Cancelar';
}

// Path: empty
class Translations$empty$pt_BR implements Translations$empty$en_US {
  Translations$empty$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get libraryTitle => 'Nenhum som ainda';
  @override
  String get libraryBody =>
      'Coloque arquivos de áudio (mp3, wav, ogg, flac) nesta pasta, ou organize-os em subpastas, uma por categoria:';
  @override
  String get coverTip =>
      'Coloque uma imagem com o mesmo nome numa pasta covers ao lado do som, ou clique com o botão direito num pad, para dar uma capa a ele.';
  @override
  String get folderTitle => 'Esta pasta está vazia';
  @override
  String get folderBody => 'Coloque arquivos de áudio suportados nela; eles aparecem sozinhos.';
  @override
  String get noMatchesTitle => 'Nenhum resultado';
  @override
  String noMatchesBody({required Object query}) => 'Nenhum som corresponde a "${query}".';
}

// Path: errors
class Translations$errors$pt_BR implements Translations$errors$en_US {
  Translations$errors$pt_BR._(this._root);

  final TranslationsPtBr _root; // ignore: unused_field

  // Translations
  @override
  String get dismiss => 'Fechar';
  @override
  String createFolderFailed({required Object path, required Object error}) =>
      'Não foi possível criar ${path}: ${error}';
  @override
  String openFolderFailed({required Object error}) => 'Não foi possível abrir a pasta: ${error}';
  @override
  String get libraryNested =>
      'A nova pasta não pode ser a própria pasta de sons, uma pasta dentro dela nem uma que a contenha.';
  @override
  String libraryExists({required Object name}) => 'A nova pasta já tem ${name}; nada foi movido.';
  @override
  String libraryMoveFailed({required Object error}) =>
      'Não foi possível mover os sons: ${error}. Tudo ficou na pasta atual.';
  @override
  String outputDeviceFailed({required Object error}) => 'Não foi possível trocar a saída de áudio: ${error}';
  @override
  String filePickerFailed({required Object error}) => 'Não foi possível abrir o seletor de arquivos: ${error}';
  @override
  String renameExists({required Object name}) => 'Já existe um som chamado ${name} nesta categoria.';
  @override
  String renameFailed({required Object name, required Object error}) => 'Não foi possível renomear ${name}: ${error}';
  @override
  String coverNotImage({required Object name}) => '${name}: a imagem não é PNG, JPEG nem WebP.';
  @override
  String coverTooLarge({required Object name, required int maxMb}) => '${name}: a imagem passa de ${maxMb} MB.';
  @override
  String coverDownloadFailed({required Object name, required Object error}) =>
      'Não foi possível baixar a imagem de ${name}: ${error}';
  @override
  String coverSaveFailed({required Object name, required Object error}) =>
      'Não foi possível definir a imagem de ${name}: ${error}';
  @override
  String shortcutUnavailable({required Object keys, required Object name, required Object error}) =>
      'O atalho ${keys} de ${name} já é usado por outro aplicativo ou pelo sistema: ${error}';
  @override
  String shortcutSaveFailed({required Object path, required Object error}) =>
      'Não foi possível salvar os atalhos em ${path}: ${error}';
  @override
  String deleteFailed({required Object path, required Object error}) => 'Não foi possível excluir ${path}: ${error}';
}

/// The flat map containing all translations for locale <pt-BR>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on TranslationsPtBr {
  dynamic _flatMapFunction(String path) {
    return switch (path) {
      'languageName' => 'Português (Brasil)',
      'topBar.searchHint' => 'Buscar em todos os sons',
      'topBar.clearSearch' => 'Limpar busca',
      'topBar.mute' => 'Silenciar',
      'topBar.unmute' => 'Ativar som',
      'topBar.muteOutput' => ({required Object device}) => 'Silenciar ${device}',
      'topBar.unmuteOutput' => ({required Object device}) => 'Ativar som em ${device}',
      'topBar.outputVolume' => ({required Object device}) => 'Volume enviado para ${device}',
      'topBar.muteMonitor' => 'Silenciar o que você ouve',
      'topBar.unmuteMonitor' => 'Voltar a ouvir',
      'topBar.monitorVolume' => 'Volume que você ouve',
      'sidebar.categories' => 'Categorias',
      'sidebar.rootCategory' => 'Geral',
      'sidebar.settings' => 'Configurações',
      'settings.title' => 'Configurações',
      'settings.back' => 'Voltar',
      'settings.appearance' => 'Aparência',
      'settings.theme' => 'Tema',
      'settings.themeSystem' => 'Sistema',
      'settings.themeLight' => 'Claro',
      'settings.themeDark' => 'Escuro',
      'settings.audio' => 'Áudio',
      'settings.outputDevice' => 'Saída',
      'settings.outputSystemDefault' => 'Padrão do sistema',
      'settings.outputHint' => 'Para tocar em chamadas e jogos como microfone, escolha um cabo virtual como o “CABLE Input” do VB-CABLE e use o “CABLE Output” dele como microfone lá.',
      'settings.monitor' => 'Ouvir aqui',
      'settings.monitorHint' => 'Com outra saída escolhida, os sons também tocam no dispositivo padrão do sistema, para você ouvir o que vai para o cabo sem ativar “Escutar este dispositivo”.',
      'settings.language' => 'Idioma',
      'settings.interfaceLanguage' => 'Idioma da interface',
      'settings.library' => 'Biblioteca',
      'settings.soundsFolder' => 'Pasta de sons',
      'settings.openFolder' => 'Abrir pasta',
      'settings.changeFolder' => 'Trocar pasta…',
      'settings.chooseFolder' => 'Usar esta pasta',
      'settings.defaultFolder' => 'Usar a pasta padrão',
      'settings.movingSounds' => 'Movendo os sons…',
      'settings.soundsFolderHint' => 'Cada subpasta é uma categoria, e cada arquivo de áudio dentro dela vira um pad. Arquivos de áudio colocados direto nesta pasta ficam em Geral.',
      'playback.play' => 'Tocar',
      'playback.stop' => 'Parar',
      'playback.stopHint' => 'Parar (Esc)',
      'playback.unknownSound' => 'Desconhecido',
      'rename.menu' => 'Renomear',
      'rename.title' => 'Renomear som',
      'rename.invalid' => ({
        required Object characters,
      }) => 'Esse nome não pode ser usado. Evite ${characters} e ponto ou espaço no final.',
      'rename.confirm' => 'Renomear',
      'rename.cancel' => 'Cancelar',
      'shortcut.menu' => 'Definir atalho…',
      'shortcut.title' => ({required Object name}) => 'Atalho de ${name}',
      'shortcut.prompt' => 'Pressione as teclas',
      'shortcut.hint' => ({
        required Object meta,
      }) => 'Funciona em qualquer aplicativo, mesmo com o Soundpad em segundo plano. Use Ctrl, Alt, Shift ou ${meta} com uma tecla; F1–F24 e o teclado numérico também funcionam sozinhos.',
      'shortcut.needsModifier' => ({
        required Object meta,
      }) => 'Adicione Ctrl, Alt, Shift ou ${meta}: uma tecla sozinha deixaria de funcionar nos outros aplicativos.',
      'shortcut.taken' => ({required Object name}) => 'Usado por ${name}; salvar o move para cá.',
      'shortcut.remove' => 'Remover',
      'shortcut.cancel' => 'Cancelar',
      'shortcut.confirm' => 'Salvar',
      'delete.menu' => 'Excluir arquivo…',
      'delete.title' => 'Excluir arquivo?',
      'delete.body' => ({required Object fileName}) => '"${fileName}" será excluído permanentemente do disco.',
      'delete.irreversible' => 'Não é possível desfazer.',
      'delete.confirm' => 'Excluir',
      'delete.cancel' => 'Cancelar',
      'moveLibrary.title' => 'Mover seus sons?',
      'moveLibrary.body' => 'A pasta atual tem sons. Mover as categorias, sons, capas e atalhos para a nova pasta, ou deixá-los onde estão e só trocar?',
      'moveLibrary.from' => 'De',
      'moveLibrary.to' => 'Para',
      'moveLibrary.cancel' => 'Cancelar',
      'moveLibrary.keep' => 'Só trocar',
      'moveLibrary.move' => 'Mover',
      'cover.menu' => 'Definir imagem…',
      'cover.title' => 'Definir imagem',
      'cover.fieldHint' => 'Cole a URL de uma imagem ou escolha um arquivo',
      'cover.browse' => 'Escolher arquivo',
      'cover.imageFiles' => 'Imagens',
      'cover.formatsHint' => ({required int maxMb}) => 'Imagem PNG, JPEG ou WebP, de até ${maxMb} MB.',
      'cover.confirm' => 'Definir imagem',
      'cover.cancel' => 'Cancelar',
      'empty.libraryTitle' => 'Nenhum som ainda',
      'empty.libraryBody' =>
        'Coloque arquivos de áudio (mp3, wav, ogg, flac) nesta pasta, ou organize-os em subpastas, uma por categoria:',
      'empty.coverTip' => 'Coloque uma imagem com o mesmo nome numa pasta covers ao lado do som, ou clique com o botão direito num pad, para dar uma capa a ele.',
      'empty.folderTitle' => 'Esta pasta está vazia',
      'empty.folderBody' => 'Coloque arquivos de áudio suportados nela; eles aparecem sozinhos.',
      'empty.noMatchesTitle' => 'Nenhum resultado',
      'empty.noMatchesBody' => ({required Object query}) => 'Nenhum som corresponde a "${query}".',
      'errors.dismiss' => 'Fechar',
      'errors.createFolderFailed' => ({
        required Object path,
        required Object error,
      }) => 'Não foi possível criar ${path}: ${error}',
      'errors.openFolderFailed' => ({required Object error}) => 'Não foi possível abrir a pasta: ${error}',
      'errors.libraryNested' =>
        'A nova pasta não pode ser a própria pasta de sons, uma pasta dentro dela nem uma que a contenha.',
      'errors.libraryExists' => ({required Object name}) => 'A nova pasta já tem ${name}; nada foi movido.',
      'errors.libraryMoveFailed' => ({
        required Object error,
      }) => 'Não foi possível mover os sons: ${error}. Tudo ficou na pasta atual.',
      'errors.outputDeviceFailed' => ({required Object error}) => 'Não foi possível trocar a saída de áudio: ${error}',
      'errors.filePickerFailed' => ({
        required Object error,
      }) => 'Não foi possível abrir o seletor de arquivos: ${error}',
      'errors.renameExists' => ({required Object name}) => 'Já existe um som chamado ${name} nesta categoria.',
      'errors.renameFailed' => ({
        required Object name,
        required Object error,
      }) => 'Não foi possível renomear ${name}: ${error}',
      'errors.coverNotImage' => ({required Object name}) => '${name}: a imagem não é PNG, JPEG nem WebP.',
      'errors.coverTooLarge' => ({
        required Object name,
        required int maxMb,
      }) => '${name}: a imagem passa de ${maxMb} MB.',
      'errors.coverDownloadFailed' => ({
        required Object name,
        required Object error,
      }) => 'Não foi possível baixar a imagem de ${name}: ${error}',
      'errors.coverSaveFailed' => ({
        required Object name,
        required Object error,
      }) => 'Não foi possível definir a imagem de ${name}: ${error}',
      'errors.shortcutUnavailable' => ({
        required Object keys,
        required Object name,
        required Object error,
      }) => 'O atalho ${keys} de ${name} já é usado por outro aplicativo ou pelo sistema: ${error}',
      'errors.shortcutSaveFailed' => ({
        required Object path,
        required Object error,
      }) => 'Não foi possível salvar os atalhos em ${path}: ${error}',
      'errors.deleteFailed' => ({
        required Object path,
        required Object error,
      }) => 'Não foi possível excluir ${path}: ${error}',
      _ => null,
    };
  }
}
