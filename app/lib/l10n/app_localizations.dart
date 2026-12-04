import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('pt', 'BR'),
    Locale('pt'),
  ];

  /// Nome do aplicativo exibido na barra de título e no onboarding.
  ///
  /// In pt, this message translates to:
  /// **'AID Play'**
  String get appName;

  /// Rótulo da aba inicial na navegação inferior.
  ///
  /// In pt, this message translates to:
  /// **'Início'**
  String get home;

  /// Rótulo da aba de descoberta de canais.
  ///
  /// In pt, this message translates to:
  /// **'Explorar'**
  String get explore;

  /// Rótulo da aba com os canais salvos pelo usuário.
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get favorites;

  /// Rótulo da aba com os canais assistidos recentemente.
  ///
  /// In pt, this message translates to:
  /// **'Histórico'**
  String get history;

  /// Rótulo da aba de perfil do usuário.
  ///
  /// In pt, this message translates to:
  /// **'Perfil'**
  String get profile;

  /// Título da tela de ajustes do aplicativo.
  ///
  /// In pt, this message translates to:
  /// **'Configurações'**
  String get settings;

  /// Texto de sugestão no campo de busca.
  ///
  /// In pt, this message translates to:
  /// **'Buscar canais'**
  String get searchHint;

  /// Selo curto que indica transmissão em andamento.
  ///
  /// In pt, this message translates to:
  /// **'Ao vivo'**
  String get live;

  /// Ação para abrir a lista completa de uma seção.
  ///
  /// In pt, this message translates to:
  /// **'Ver todos'**
  String get seeAll;

  /// Mensagem exibida enquanto os dados são carregados.
  ///
  /// In pt, this message translates to:
  /// **'Carregando...'**
  String get loading;

  /// Mensagem genérica de erro para falhas inesperadas.
  ///
  /// In pt, this message translates to:
  /// **'Algo deu errado'**
  String get errorGeneric;

  /// Rótulo do botão que repete uma operação falha.
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get retry;

  /// Título exibido quando uma lista está vazia.
  ///
  /// In pt, this message translates to:
  /// **'Nada por aqui'**
  String get emptyTitle;

  /// Texto de apoio exibido abaixo do título de lista vazia.
  ///
  /// In pt, this message translates to:
  /// **'Volte em breve para descobrir novos canais.'**
  String get emptyMessage;

  /// Título do filtro por gênero de canais.
  ///
  /// In pt, this message translates to:
  /// **'Categorias'**
  String get categories;

  /// Título do filtro por país de origem dos canais.
  ///
  /// In pt, this message translates to:
  /// **'Países'**
  String get countries;

  /// Título do filtro por idioma de transmissão.
  ///
  /// In pt, this message translates to:
  /// **'Idiomas'**
  String get languages;

  /// Opção que remove o filtro atual e mostra todos os itens.
  ///
  /// In pt, this message translates to:
  /// **'Todos'**
  String get all;

  /// Rótulo do botão que inicia a reprodução do canal.
  ///
  /// In pt, this message translates to:
  /// **'Assistir ao vivo'**
  String get watchLive;

  /// Título da tela com informações do canal selecionado.
  ///
  /// In pt, this message translates to:
  /// **'Detalhes do canal'**
  String get channelDetails;

  /// Título da seção com a nota dada pelos espectadores.
  ///
  /// In pt, this message translates to:
  /// **'Avaliações'**
  String get viewerRatings;

  /// Título da seção de opiniões publicadas pelos usuários.
  ///
  /// In pt, this message translates to:
  /// **'Comentários da comunidade'**
  String get communityReviews;

  /// Título da lista de canais relacionados.
  ///
  /// In pt, this message translates to:
  /// **'Canais semelhantes'**
  String get similarChannels;

  /// Mensagem exibida quando o canal não está no ar.
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma transmissão no momento'**
  String get noStreams;

  /// Título genérico para a lista de transmissões disponíveis.
  ///
  /// In pt, this message translates to:
  /// **'Transmissões'**
  String get streams;

  /// Opção de ordenação pelos canais mais assistidos.
  ///
  /// In pt, this message translates to:
  /// **'Mais populares'**
  String get sortMostPopular;

  /// Opção de ordenação alfabética do A ao Z.
  ///
  /// In pt, this message translates to:
  /// **'A-Z'**
  String get sortAZ;

  /// Rótulo do botão para avançar sem concluir a etapa.
  ///
  /// In pt, this message translates to:
  /// **'Pular'**
  String get skip;

  /// Rótulo do botão para avançar para a próxima etapa.
  ///
  /// In pt, this message translates to:
  /// **'Continuar'**
  String get continueLabel;

  /// Rótulo do botão de autenticação.
  ///
  /// In pt, this message translates to:
  /// **'Entrar'**
  String get signIn;

  /// Pergunta exibida antes do botão de entrar.
  ///
  /// In pt, this message translates to:
  /// **'Já tem uma conta?'**
  String get alreadyAccount;

  /// Título da seção com transmissões em destaque.
  ///
  /// In pt, this message translates to:
  /// **'Destaques ao vivo'**
  String get featuredLive;

  /// Título da seção com canais transmitindo neste instante.
  ///
  /// In pt, this message translates to:
  /// **'No ar agora'**
  String get onAirNow;

  /// Título da seção de canais mais populares.
  ///
  /// In pt, this message translates to:
  /// **'Canais populares'**
  String get popularChannels;

  /// Título da seção de canais com melhor avaliação.
  ///
  /// In pt, this message translates to:
  /// **'Canais mais bem avaliados'**
  String get topRatedChannels;

  /// Título da seção com os últimos canais assistidos.
  ///
  /// In pt, this message translates to:
  /// **'Assistidos recentemente'**
  String get recentlyWatched;

  /// Título da lista de canais com transmissão ativa.
  ///
  /// In pt, this message translates to:
  /// **'Canais ao vivo'**
  String get liveChannels;

  /// Título da lista de resultados da busca de canais.
  ///
  /// In pt, this message translates to:
  /// **'Canais encontrados'**
  String get channelsFound;

  /// Mensagem exibida durante a sincronização de dados locais.
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando...'**
  String get syncing;

  /// Rótulo do número da versão do aplicativo nas configurações.
  ///
  /// In pt, this message translates to:
  /// **'Versão'**
  String get version;

  /// Título da primeira tela de introdução.
  ///
  /// In pt, this message translates to:
  /// **'TV ao vivo, do seu jeito'**
  String get onboarding1Title;

  /// Texto da primeira tela de introdução.
  ///
  /// In pt, this message translates to:
  /// **'Descubra canais de todo o mundo e assista onde estiver.'**
  String get onboarding1Body;

  /// Título da segunda tela de introdução, sobre favoritos.
  ///
  /// In pt, this message translates to:
  /// **'Assista ao vivo com baixa latência'**
  String get onboarding2Title;

  /// Texto da segunda tela de introdução, sobre favoritos.
  ///
  /// In pt, this message translates to:
  /// **'Troca de canal instantânea e reprodução 4K HDR adaptada à sua conexão.'**
  String get onboarding2Body;

  /// Título da terceira tela de introdução, sobre avaliações.
  ///
  /// In pt, this message translates to:
  /// **'Avalie, comente e sincronize'**
  String get onboarding3Title;

  /// Texto da terceira tela de introdução, sobre avaliações.
  ///
  /// In pt, this message translates to:
  /// **'Crie listas, compartilhe avaliações e retome a transmissão em qualquer tela.'**
  String get onboarding3Body;

  /// Mensagem exibida quando a lista de favoritos está vazia.
  ///
  /// In pt, this message translates to:
  /// **'Você ainda não tem favoritos'**
  String get noFavorites;

  /// Mensagem exibida quando o histórico de reprodução está vazio.
  ///
  /// In pt, this message translates to:
  /// **'Seu histórico está vazio'**
  String get noHistory;

  /// Rótulo do filtro de categoria de canais.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por categoria'**
  String get filterByCategory;

  /// Rótulo do filtro de país de canais.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por país'**
  String get filterByCountry;

  /// Rótulo do filtro de idioma de canais.
  ///
  /// In pt, this message translates to:
  /// **'Filtrar por idioma'**
  String get filterByLanguage;

  /// Rótulo do seletor de critério de ordenação.
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por'**
  String get sortBy;

  /// Selo curto que indica que o usuário ou serviço está disponível.
  ///
  /// In pt, this message translates to:
  /// **'Online'**
  String get online;

  /// Selo curto que indica que o usuário ou serviço está indisponível.
  ///
  /// In pt, this message translates to:
  /// **'Offline'**
  String get offline;

  /// Legenda da splash
  ///
  /// In pt, this message translates to:
  /// **'IPTV e transmissões ao vivo'**
  String get tagline;

  /// Selo PRO na splash
  ///
  /// In pt, this message translates to:
  /// **'PRO'**
  String get badgePro;

  /// Chip de qualidade na splash
  ///
  /// In pt, this message translates to:
  /// **'ULTRA HD'**
  String get chipUltraHd;

  /// Chip de latência na splash
  ///
  /// In pt, this message translates to:
  /// **'ZERO LAG'**
  String get chipZeroLag;

  /// Chip de EPG na splash
  ///
  /// In pt, this message translates to:
  /// **'EPG INTELIGENTE'**
  String get chipSmartEpg;

  /// Mensagem de progresso da splash
  ///
  /// In pt, this message translates to:
  /// **'Sincronizando guia de programação...'**
  String get syncingEpg;

  /// Versão exibida na splash e nas configurações
  ///
  /// In pt, this message translates to:
  /// **'{version} • AID Tecnologia'**
  String versionLabel(String version);

  /// Eyebrow do onboarding 1
  ///
  /// In pt, this message translates to:
  /// **'PILAR 01 • TV AO VIVO MUNDIAL'**
  String get pillar01;

  /// Eyebrow do onboarding 2
  ///
  /// In pt, this message translates to:
  /// **'PILAR 02 • PERFORMANCE'**
  String get pillar02;

  /// Eyebrow do onboarding 3
  ///
  /// In pt, this message translates to:
  /// **'PILAR 03 • COMUNIDADE'**
  String get pillar03;

  /// Exemplo de canal no onboarding
  ///
  /// In pt, this message translates to:
  /// **'Sky Arena HD • Premier League'**
  String get sample1;

  /// Exemplo de filme no onboarding
  ///
  /// In pt, this message translates to:
  /// **'CineMax Prime • Interstellar'**
  String get sample2;

  /// Exemplo de contagem no onboarding
  ///
  /// In pt, this message translates to:
  /// **'1.200+ canais globais'**
  String get sample3;

  /// Dica do microfone na busca
  ///
  /// In pt, this message translates to:
  /// **'Ditado de voz em breve'**
  String get microphoneHint;

  /// Recurso ainda não disponível
  ///
  /// In pt, this message translates to:
  /// **'Em breve'**
  String get comingSoon;

  /// Ação de favoritar
  ///
  /// In pt, this message translates to:
  /// **'Favorito'**
  String get favoriteHint;

  /// Ação de compartilhar
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar'**
  String get shareHint;

  /// Aviso de avaliações
  ///
  /// In pt, this message translates to:
  /// **'Avaliações disponíveis em breve'**
  String get ratingSoon;

  /// Título da tela do player
  ///
  /// In pt, this message translates to:
  /// **'Player ao vivo'**
  String get livePlayer;

  /// Rótulo de fonte
  ///
  /// In pt, this message translates to:
  /// **'Fonte'**
  String get source;

  /// Rótulo de qualidade
  ///
  /// In pt, this message translates to:
  /// **'Qualidade'**
  String get quality;

  /// Indicador de latência
  ///
  /// In pt, this message translates to:
  /// **'Baixa latência'**
  String get lowLatency;

  /// Título da seção de fontes
  ///
  /// In pt, this message translates to:
  /// **'Fontes de transmissão'**
  String get streamSources;

  /// Ação de avaliar
  ///
  /// In pt, this message translates to:
  /// **'Avaliar canal'**
  String get rateChannel;

  /// Título de relacionados
  ///
  /// In pt, this message translates to:
  /// **'A seguir e canais relacionados'**
  String get upNext;

  /// Ação de troca rápida
  ///
  /// In pt, this message translates to:
  /// **'Troca rápida'**
  String get quickSwitch;

  /// Ação de repetir
  ///
  /// In pt, this message translates to:
  /// **'Tentar novamente'**
  String get retrySource;

  /// Estado vazio de fontes
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma fonte disponível'**
  String get noSources;

  /// Estado de carregamento
  ///
  /// In pt, this message translates to:
  /// **'Carregando...'**
  String get buffering;

  /// Mensagem de erro
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível reproduzir esta transmissão'**
  String get playbackError;

  /// Ação de tela cheia
  ///
  /// In pt, this message translates to:
  /// **'Tela cheia'**
  String get fullscreen;

  /// Ação de sair da tela cheia
  ///
  /// In pt, this message translates to:
  /// **'Sair da tela cheia'**
  String get exitFullscreen;

  /// Ação de pausar
  ///
  /// In pt, this message translates to:
  /// **'Pausar'**
  String get pause;

  /// Ação de reproduzir
  ///
  /// In pt, this message translates to:
  /// **'Reproduzir'**
  String get resume;

  /// Aviso de troca de fonte
  ///
  /// In pt, this message translates to:
  /// **'Trocando para fonte alternativa...'**
  String get sourceFallback;

  /// Badge ao vivo
  ///
  /// In pt, this message translates to:
  /// **'AO VIVO'**
  String get liveNow;

  /// watchHistory
  ///
  /// In pt, this message translates to:
  /// **'Histórico de reprodução'**
  String get watchHistory;

  /// historySubtitle
  ///
  /// In pt, this message translates to:
  /// **'Acompanhe os canais que você assistiu'**
  String get historySubtitle;

  /// clear
  ///
  /// In pt, this message translates to:
  /// **'Limpar'**
  String get clear;

  /// allHistory
  ///
  /// In pt, this message translates to:
  /// **'Todo o histórico'**
  String get allHistory;

  /// today
  ///
  /// In pt, this message translates to:
  /// **'Hoje'**
  String get today;

  /// thisWeek
  ///
  /// In pt, this message translates to:
  /// **'Esta semana'**
  String get thisWeek;

  /// earlier
  ///
  /// In pt, this message translates to:
  /// **'Antes'**
  String get earlier;

  /// watchedLabel
  ///
  /// In pt, this message translates to:
  /// **'Assistido'**
  String get watchedLabel;

  /// cloudSync
  ///
  /// In pt, this message translates to:
  /// **'Sincronização na nuvem'**
  String get cloudSync;

  /// cloudSyncBody
  ///
  /// In pt, this message translates to:
  /// **'O histórico é sincronizado entre os dispositivos conectados à sua conta AID.'**
  String get cloudSyncBody;

  /// editProfile
  ///
  /// In pt, this message translates to:
  /// **'Editar perfil'**
  String get editProfile;

  /// proMember
  ///
  /// In pt, this message translates to:
  /// **'MEMBRO PRO'**
  String get proMember;

  /// memberSince
  ///
  /// In pt, this message translates to:
  /// **'Membro desde'**
  String get memberSince;

  /// favoritesCountLabel
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get favoritesCountLabel;

  /// rated
  ///
  /// In pt, this message translates to:
  /// **'Avaliados'**
  String get rated;

  /// reviews
  ///
  /// In pt, this message translates to:
  /// **'Comentários'**
  String get reviews;

  /// communityActivity
  ///
  /// In pt, this message translates to:
  /// **'Atividade da comunidade'**
  String get communityActivity;

  /// streamPlayback
  ///
  /// In pt, this message translates to:
  /// **'Transmissão e reprodução'**
  String get streamPlayback;

  /// accountSync
  ///
  /// In pt, this message translates to:
  /// **'Conta e sincronização'**
  String get accountSync;

  /// general
  ///
  /// In pt, this message translates to:
  /// **'Geral'**
  String get general;

  /// signOut
  ///
  /// In pt, this message translates to:
  /// **'Sair da AID Play'**
  String get signOut;

  /// playbackStream
  ///
  /// In pt, this message translates to:
  /// **'Reprodução e transmissão'**
  String get playbackStream;

  /// autoReconnect
  ///
  /// In pt, this message translates to:
  /// **'Reconectar automaticamente'**
  String get autoReconnect;

  /// hardwareAcceleration
  ///
  /// In pt, this message translates to:
  /// **'Aceleração de hardware'**
  String get hardwareAcceleration;

  /// bufferSize
  ///
  /// In pt, this message translates to:
  /// **'Tamanho do buffer'**
  String get bufferSize;

  /// wifiOnly
  ///
  /// In pt, this message translates to:
  /// **'Transmitir apenas em Wi-Fi'**
  String get wifiOnly;

  /// fullscreenAutoRotate
  ///
  /// In pt, this message translates to:
  /// **'Rotação automática em tela cheia'**
  String get fullscreenAutoRotate;

  /// appearanceTheme
  ///
  /// In pt, this message translates to:
  /// **'Aparência e tema'**
  String get appearanceTheme;

  /// notifications
  ///
  /// In pt, this message translates to:
  /// **'Notificações'**
  String get notifications;

  /// aboutLegal
  ///
  /// In pt, this message translates to:
  /// **'Sobre a AID Play e termos legais'**
  String get aboutLegal;

  /// defaultQuality
  ///
  /// In pt, this message translates to:
  /// **'Qualidade padrão'**
  String get defaultQuality;

  /// qualityAuto
  ///
  /// In pt, this message translates to:
  /// **'Automática'**
  String get qualityAuto;

  /// clearCache
  ///
  /// In pt, this message translates to:
  /// **'Limpar cache'**
  String get clearCache;

  /// syncNow
  ///
  /// In pt, this message translates to:
  /// **'Sincronizar agora'**
  String get syncNow;

  /// lastSynced
  ///
  /// In pt, this message translates to:
  /// **'Última sincronização'**
  String get lastSynced;

  /// minutesAgo
  ///
  /// In pt, this message translates to:
  /// **'há {n} min'**
  String minutesAgo(Object n);

  /// hoursAgo
  ///
  /// In pt, this message translates to:
  /// **'há {n} h'**
  String hoursAgo(Object n);

  /// channelsWatched
  ///
  /// In pt, this message translates to:
  /// **'canais assistidos'**
  String get channelsWatched;

  /// continueWatching
  ///
  /// In pt, this message translates to:
  /// **'Continuar assistindo'**
  String get continueWatching;

  /// favoriteAdded
  ///
  /// In pt, this message translates to:
  /// **'Adicionado aos favoritos'**
  String get favoriteAdded;

  /// favoriteRemoved
  ///
  /// In pt, this message translates to:
  /// **'Removido dos favoritos'**
  String get favoriteRemoved;

  /// historyCleared
  ///
  /// In pt, this message translates to:
  /// **'Histórico limpo'**
  String get historyCleared;

  /// syncedLocally
  ///
  /// In pt, this message translates to:
  /// **'Salvo neste dispositivo'**
  String get syncedLocally;

  /// Título da seção de interface nas configurações
  ///
  /// In pt, this message translates to:
  /// **'Interface e exibição'**
  String get interfaceDisplay;

  /// signUp
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get signUp;

  /// forgotPassword
  ///
  /// In pt, this message translates to:
  /// **'Esqueci a senha'**
  String get forgotPassword;

  /// resetPassword
  ///
  /// In pt, this message translates to:
  /// **'Redefinir senha'**
  String get resetPassword;

  /// email
  ///
  /// In pt, this message translates to:
  /// **'E-mail'**
  String get email;

  /// password
  ///
  /// In pt, this message translates to:
  /// **'Senha'**
  String get password;

  /// confirmPassword
  ///
  /// In pt, this message translates to:
  /// **'Confirmar senha'**
  String get confirmPassword;

  /// displayName
  ///
  /// In pt, this message translates to:
  /// **'Nome de exibição'**
  String get displayName;

  /// username
  ///
  /// In pt, this message translates to:
  /// **'Nome de usuário'**
  String get username;

  /// createAccount
  ///
  /// In pt, this message translates to:
  /// **'Criar conta'**
  String get createAccount;

  /// haveAccount
  ///
  /// In pt, this message translates to:
  /// **'Já tem uma conta?'**
  String get haveAccount;

  /// noAccount
  ///
  /// In pt, this message translates to:
  /// **'Ainda não tem conta?'**
  String get noAccount;

  /// sendResetLink
  ///
  /// In pt, this message translates to:
  /// **'Enviar link de recuperação'**
  String get sendResetLink;

  /// checkEmail
  ///
  /// In pt, this message translates to:
  /// **'Verifique seu e-mail'**
  String get checkEmail;

  /// verificationSent
  ///
  /// In pt, this message translates to:
  /// **'Enviamos um link de verificação para o seu e-mail'**
  String get verificationSent;

  /// verifyEmail
  ///
  /// In pt, this message translates to:
  /// **'Verificar e-mail'**
  String get verifyEmail;

  /// resendCode
  ///
  /// In pt, this message translates to:
  /// **'Reenviar'**
  String get resendCode;

  /// verified
  ///
  /// In pt, this message translates to:
  /// **'E-mail verificado'**
  String get verified;

  /// invalidCredentials
  ///
  /// In pt, this message translates to:
  /// **'E-mail ou senha inválidos'**
  String get invalidCredentials;

  /// authError
  ///
  /// In pt, this message translates to:
  /// **'Não foi possível concluir a operação'**
  String get authError;

  /// welcomeBack
  ///
  /// In pt, this message translates to:
  /// **'Bem-vindo de volta'**
  String get welcomeBack;

  /// enterDetails
  ///
  /// In pt, this message translates to:
  /// **'Informe seus dados'**
  String get enterDetails;

  /// termsAccept
  ///
  /// In pt, this message translates to:
  /// **'Ao continuar, você aceita os Termos de Uso e a Política de Privacidade'**
  String get termsAccept;

  /// privacyPolicy
  ///
  /// In pt, this message translates to:
  /// **'Política de Privacidade'**
  String get privacyPolicy;

  /// termsOfUse
  ///
  /// In pt, this message translates to:
  /// **'Termos de Uso'**
  String get termsOfUse;

  /// recoveryBody
  ///
  /// In pt, this message translates to:
  /// **'Enviaremos um link para redefinir sua senha.'**
  String get recoveryBody;

  /// writeReview
  ///
  /// In pt, this message translates to:
  /// **'Escrever avaliação'**
  String get writeReview;

  /// yourRating
  ///
  /// In pt, this message translates to:
  /// **'Sua avaliação'**
  String get yourRating;

  /// ratings
  ///
  /// In pt, this message translates to:
  /// **'Avaliações'**
  String get ratings;

  /// addComment
  ///
  /// In pt, this message translates to:
  /// **'Adicionar comentário'**
  String get addComment;

  /// editComment
  ///
  /// In pt, this message translates to:
  /// **'Editar comentário'**
  String get editComment;

  /// deleteComment
  ///
  /// In pt, this message translates to:
  /// **'Excluir comentário'**
  String get deleteComment;

  /// report
  ///
  /// In pt, this message translates to:
  /// **'Denunciar'**
  String get report;

  /// reportAbuse
  ///
  /// In pt, this message translates to:
  /// **'Denunciar conteúdo'**
  String get reportAbuse;

  /// submit
  ///
  /// In pt, this message translates to:
  /// **'Enviar'**
  String get submit;

  /// noRatings
  ///
  /// In pt, this message translates to:
  /// **'Nenhuma avaliação ainda'**
  String get noRatings;

  /// noComments
  ///
  /// In pt, this message translates to:
  /// **'Nenhum comentário ainda'**
  String get noComments;

  /// ratingSaved
  ///
  /// In pt, this message translates to:
  /// **'Avaliação salva'**
  String get ratingSaved;

  /// ratingUpdated
  ///
  /// In pt, this message translates to:
  /// **'Avaliação atualizada'**
  String get ratingUpdated;

  /// commentPosted
  ///
  /// In pt, this message translates to:
  /// **'Comentário publicado'**
  String get commentPosted;

  /// commentUpdated
  ///
  /// In pt, this message translates to:
  /// **'Comentário atualizado'**
  String get commentUpdated;

  /// commentDeleted
  ///
  /// In pt, this message translates to:
  /// **'Comentário excluído'**
  String get commentDeleted;

  /// reportSent
  ///
  /// In pt, this message translates to:
  /// **'Denúncia enviada'**
  String get reportSent;

  /// mostRecent
  ///
  /// In pt, this message translates to:
  /// **'Mais recentes'**
  String get mostRecent;

  /// highestRated
  ///
  /// In pt, this message translates to:
  /// **'Melhor avaliados'**
  String get highestRated;

  /// helpful
  ///
  /// In pt, this message translates to:
  /// **'Útil'**
  String get helpful;

  /// commentHint
  ///
  /// In pt, this message translates to:
  /// **'Compartilhe sua experiência com este canal...'**
  String get commentHint;

  /// ratingCount
  ///
  /// In pt, this message translates to:
  /// **'avaliações'**
  String get ratingCount;

  /// averageRating
  ///
  /// In pt, this message translates to:
  /// **'Nota média'**
  String get averageRating;

  /// yourReview
  ///
  /// In pt, this message translates to:
  /// **'Seu comentário'**
  String get yourReview;

  /// spam
  ///
  /// In pt, this message translates to:
  /// **'Spam'**
  String get spam;

  /// inappropriate
  ///
  /// In pt, this message translates to:
  /// **'Conteúdo inadequado'**
  String get inappropriate;

  /// brokenStream
  ///
  /// In pt, this message translates to:
  /// **'Transmissão indisponível'**
  String get brokenStream;

  /// Selo curto em canais sem transmissão disponível no momento.
  ///
  /// In pt, this message translates to:
  /// **'SEM FONTE'**
  String get noStreamBadge;

  /// other
  ///
  /// In pt, this message translates to:
  /// **'Outro'**
  String get other;

  /// reason
  ///
  /// In pt, this message translates to:
  /// **'Motivo'**
  String get reason;

  /// description
  ///
  /// In pt, this message translates to:
  /// **'Descrição'**
  String get description;

  /// accountCreated
  ///
  /// In pt, this message translates to:
  /// **'Conta criada'**
  String get accountCreated;

  /// loginRequired
  ///
  /// In pt, this message translates to:
  /// **'Entre para continuar'**
  String get loginRequired;

  /// syncComplete
  ///
  /// In pt, this message translates to:
  /// **'Sincronização concluída'**
  String get syncComplete;

  /// syncFailed
  ///
  /// In pt, this message translates to:
  /// **'Falha na sincronização'**
  String get syncFailed;

  /// localDataSynced
  ///
  /// In pt, this message translates to:
  /// **'Dados locais sincronizados'**
  String get localDataSynced;

  /// createList
  ///
  /// In pt, this message translates to:
  /// **'Criar lista'**
  String get createList;

  /// myLists
  ///
  /// In pt, this message translates to:
  /// **'Minhas listas'**
  String get myLists;

  /// listName
  ///
  /// In pt, this message translates to:
  /// **'Nome da lista'**
  String get listName;

  /// listVisibility
  ///
  /// In pt, this message translates to:
  /// **'Visibilidade'**
  String get listVisibility;

  /// privateList
  ///
  /// In pt, this message translates to:
  /// **'Privada'**
  String get privateList;

  /// publicList
  ///
  /// In pt, this message translates to:
  /// **'Pública'**
  String get publicList;

  /// addToList
  ///
  /// In pt, this message translates to:
  /// **'Adicionar à lista'**
  String get addToList;

  /// saveList
  ///
  /// In pt, this message translates to:
  /// **'Salvar lista'**
  String get saveList;

  /// listCreated
  ///
  /// In pt, this message translates to:
  /// **'Lista criada'**
  String get listCreated;

  /// listSaved
  ///
  /// In pt, this message translates to:
  /// **'Lista salva'**
  String get listSaved;

  /// noLists
  ///
  /// In pt, this message translates to:
  /// **'Você ainda não tem listas'**
  String get noLists;

  /// channelsInList
  ///
  /// In pt, this message translates to:
  /// **'canais na lista'**
  String get channelsInList;

  /// private
  ///
  /// In pt, this message translates to:
  /// **'Privada'**
  String get private;

  /// public
  ///
  /// In pt, this message translates to:
  /// **'Pública'**
  String get public;

  /// moderation
  ///
  /// In pt, this message translates to:
  /// **'Moderação'**
  String get moderation;

  /// hideComment
  ///
  /// In pt, this message translates to:
  /// **'Ocultar comentário'**
  String get hideComment;

  /// showComment
  ///
  /// In pt, this message translates to:
  /// **'Reexibir comentário'**
  String get showComment;

  /// reportThreshold
  ///
  /// In pt, this message translates to:
  /// **'Oculto após denúncias'**
  String get reportThreshold;

  /// adminOnly
  ///
  /// In pt, this message translates to:
  /// **'Ação disponível para administradores'**
  String get adminOnly;

  /// listDetails
  ///
  /// In pt, this message translates to:
  /// **'Detalhes da lista'**
  String get listDetails;

  /// removeFromList
  ///
  /// In pt, this message translates to:
  /// **'Remover da lista'**
  String get removeFromList;

  /// listUpdated
  ///
  /// In pt, this message translates to:
  /// **'Lista atualizada'**
  String get listUpdated;

  /// topRated
  ///
  /// In pt, this message translates to:
  /// **'Mais bem avaliados'**
  String get topRated;

  /// sortByName
  ///
  /// In pt, this message translates to:
  /// **'Ordenar por nome'**
  String get sortByName;

  /// listEmpty
  ///
  /// In pt, this message translates to:
  /// **'Esta lista está vazia'**
  String get listEmpty;

  /// deleteList
  ///
  /// In pt, this message translates to:
  /// **'Excluir lista'**
  String get deleteList;

  /// networkData
  ///
  /// In pt, this message translates to:
  /// **'Rede e dados'**
  String get networkData;

  /// cinemaDark
  ///
  /// In pt, this message translates to:
  /// **'Cinema escuro'**
  String get cinemaDark;

  /// getStarted
  ///
  /// In pt, this message translates to:
  /// **'Começar'**
  String get getStarted;

  /// recommend
  ///
  /// In pt, this message translates to:
  /// **'recomendam'**
  String get recommend;

  /// changeEmail
  ///
  /// In pt, this message translates to:
  /// **'Alterar e-mail'**
  String get changeEmail;

  /// support
  ///
  /// In pt, this message translates to:
  /// **'Suporte'**
  String get support;

  /// streamHighlights
  ///
  /// In pt, this message translates to:
  /// **'Destaques da transmissão'**
  String get streamHighlights;

  /// reviewPublicNotice
  ///
  /// In pt, this message translates to:
  /// **'Sua avaliação será publicada publicamente seguindo as'**
  String get reviewPublicNotice;

  /// communityGuidelines
  ///
  /// In pt, this message translates to:
  /// **'Diretrizes da Comunidade'**
  String get communityGuidelines;

  /// postReview
  ///
  /// In pt, this message translates to:
  /// **'Publicar avaliação'**
  String get postReview;

  /// aspectStreamQuality
  ///
  /// In pt, this message translates to:
  /// **'Qualidade de transmissão'**
  String get aspectStreamQuality;

  /// aspectAudioSync
  ///
  /// In pt, this message translates to:
  /// **'Sincronização de áudio'**
  String get aspectAudioSync;

  /// aspectContentNews
  ///
  /// In pt, this message translates to:
  /// **'Conteúdo e notícias'**
  String get aspectContentNews;

  /// cancel
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// exitAppTitle
  ///
  /// In pt, this message translates to:
  /// **'Sair do app?'**
  String get exitAppTitle;

  /// exitAppMessage
  ///
  /// In pt, this message translates to:
  /// **'Você realmente deseja fechar o AID Play?'**
  String get exitAppMessage;

  /// exitAppConfirm
  ///
  /// In pt, this message translates to:
  /// **'Sair'**
  String get exitAppConfirm;

  /// tapToTag
  ///
  /// In pt, this message translates to:
  /// **'Toque para marcar'**
  String get tapToTag;

  /// includeDiagnostics
  ///
  /// In pt, this message translates to:
  /// **'Incluir diagnósticos'**
  String get includeDiagnostics;

  /// diagnosticsBody
  ///
  /// In pt, this message translates to:
  /// **'1080p FHD • Android • Wi-Fi • 60fps'**
  String get diagnosticsBody;

  /// sentimentPoor
  ///
  /// In pt, this message translates to:
  /// **'Transmissão instável'**
  String get sentimentPoor;

  /// sentimentNeedsImprovement
  ///
  /// In pt, this message translates to:
  /// **'Precisa melhorar'**
  String get sentimentNeedsImprovement;

  /// sentimentAverage
  ///
  /// In pt, this message translates to:
  /// **'Qualidade média'**
  String get sentimentAverage;

  /// sentimentGreat
  ///
  /// In pt, this message translates to:
  /// **'Ótima imagem e som'**
  String get sentimentGreat;

  /// sentimentExcellent
  ///
  /// In pt, this message translates to:
  /// **'Excelente! Adorei a transmissão'**
  String get sentimentExcellent;

  /// tagHighBitrate
  ///
  /// In pt, this message translates to:
  /// **'Alto bitrate (1080p)'**
  String get tagHighBitrate;

  /// tagNoBuffering
  ///
  /// In pt, this message translates to:
  /// **'Sem buffering'**
  String get tagNoBuffering;

  /// tagAudioSync
  ///
  /// In pt, this message translates to:
  /// **'Áudio sincronizado'**
  String get tagAudioSync;

  /// tagEpg
  ///
  /// In pt, this message translates to:
  /// **'Guia preciso'**
  String get tagEpg;

  /// tagFastLoading
  ///
  /// In pt, this message translates to:
  /// **'Carregamento rápido'**
  String get tagFastLoading;

  /// tagReliableAudio
  ///
  /// In pt, this message translates to:
  /// **'Áudio estável'**
  String get tagReliableAudio;

  /// manageAccount
  ///
  /// In pt, this message translates to:
  /// **'Gerenciar conta'**
  String get manageAccount;

  /// balanced
  ///
  /// In pt, this message translates to:
  /// **'Equilibrado'**
  String get balanced;

  /// playerAmbience
  ///
  /// In pt, this message translates to:
  /// **'Ambiente do player'**
  String get playerAmbience;

  /// oledPureBlack
  ///
  /// In pt, this message translates to:
  /// **'Preto puro OLED'**
  String get oledPureBlack;

  /// epgDensity
  ///
  /// In pt, this message translates to:
  /// **'Densidade da programação'**
  String get epgDensity;

  /// compact
  ///
  /// In pt, this message translates to:
  /// **'Compacta'**
  String get compact;

  /// comfortable
  ///
  /// In pt, this message translates to:
  /// **'Confortável'**
  String get comfortable;

  /// licenses
  ///
  /// In pt, this message translates to:
  /// **'Licenças'**
  String get licenses;

  /// customUserAgent
  ///
  /// In pt, this message translates to:
  /// **'User-Agent personalizado'**
  String get customUserAgent;

  /// save
  ///
  /// In pt, this message translates to:
  /// **'Salvar'**
  String get save;

  /// audioSubtitles
  ///
  /// In pt, this message translates to:
  /// **'Áudio e legendas'**
  String get audioSubtitles;

  /// subtitleSize
  ///
  /// In pt, this message translates to:
  /// **'Tamanho da legenda'**
  String get subtitleSize;

  /// subtitleFont
  ///
  /// In pt, this message translates to:
  /// **'Fonte da legenda'**
  String get subtitleFont;

  /// subtitleScrim
  ///
  /// In pt, this message translates to:
  /// **'Fundo da legenda'**
  String get subtitleScrim;

  /// small
  ///
  /// In pt, this message translates to:
  /// **'Pequeno'**
  String get small;

  /// medium
  ///
  /// In pt, this message translates to:
  /// **'Médio'**
  String get medium;

  /// large
  ///
  /// In pt, this message translates to:
  /// **'Grande'**
  String get large;

  /// addToFavorites
  ///
  /// In pt, this message translates to:
  /// **'Adicionar aos favoritos'**
  String get addToFavorites;

  /// viewEpgGuide
  ///
  /// In pt, this message translates to:
  /// **'Ver programação do canal'**
  String get viewEpgGuide;

  /// removeFromHistory
  ///
  /// In pt, this message translates to:
  /// **'Remover do histórico'**
  String get removeFromHistory;

  /// subtle
  ///
  /// In pt, this message translates to:
  /// **'Suave'**
  String get subtle;

  /// strong
  ///
  /// In pt, this message translates to:
  /// **'Forte'**
  String get strong;

  /// exploreLiveTv
  ///
  /// In pt, this message translates to:
  /// **'Explorar TV ao vivo'**
  String get exploreLiveTv;

  /// lowLatency1080p
  ///
  /// In pt, this message translates to:
  /// **'1080p baixa latência'**
  String get lowLatency1080p;

  /// displayNameHelper
  ///
  /// In pt, this message translates to:
  /// **'Exibido nas suas avaliações públicas'**
  String get displayNameHelper;

  /// strongPassword
  ///
  /// In pt, this message translates to:
  /// **'Senha forte'**
  String get strongPassword;

  /// passwordLevel
  ///
  /// In pt, this message translates to:
  /// **'Nível {level} / 4'**
  String passwordLevel(int level);

  /// atLeast8Chars
  ///
  /// In pt, this message translates to:
  /// **'Pelo menos 8 caracteres'**
  String get atLeast8Chars;

  /// includesNumberOrSymbol
  ///
  /// In pt, this message translates to:
  /// **'Inclui número ou símbolo'**
  String get includesNumberOrSymbol;

  /// iAgreeTo
  ///
  /// In pt, this message translates to:
  /// **'Aceito os'**
  String get iAgreeTo;

  /// termsOfService
  ///
  /// In pt, this message translates to:
  /// **'Termos de Serviço'**
  String get termsOfService;

  /// andConjunction
  ///
  /// In pt, this message translates to:
  /// **'e'**
  String get andConjunction;

  /// matchAlerts
  ///
  /// In pt, this message translates to:
  /// **'Alertas de jogos e transmissões'**
  String get matchAlerts;

  /// matchAlertsSubtitle
  ///
  /// In pt, this message translates to:
  /// **'Notificações de início e eventos esportivos ao vivo'**
  String get matchAlertsSubtitle;

  /// createFreeAccount
  ///
  /// In pt, this message translates to:
  /// **'Criar conta grátis'**
  String get createFreeAccount;

  /// registerWith
  ///
  /// In pt, this message translates to:
  /// **'Ou registre-se com'**
  String get registerWith;

  /// encryptedPrivacy
  ///
  /// In pt, this message translates to:
  /// **'Ao se cadastrar, seus dados de visualização permanecem privados e criptografados sob os padrões da AID Tecnologia.'**
  String get encryptedPrivacy;

  /// close
  ///
  /// In pt, this message translates to:
  /// **'Fechar'**
  String get close;

  /// streamingNodeReady
  ///
  /// In pt, this message translates to:
  /// **'Nó de streaming pronto'**
  String get streamingNodeReady;

  /// aidCloudSync
  ///
  /// In pt, this message translates to:
  /// **'AID Cloud Sync'**
  String get aidCloudSync;

  /// cloudSyncReadyBody
  ///
  /// In pt, this message translates to:
  /// **'Backup instantâneo pronto para mais de 12 feeds ao vivo de esportes e cinema'**
  String get cloudSyncReadyBody;

  /// signInToAidPlay
  ///
  /// In pt, this message translates to:
  /// **'Entrar no AID Play'**
  String get signInToAidPlay;

  /// orContinueWith
  ///
  /// In pt, this message translates to:
  /// **'Ou continue com'**
  String get orContinueWith;

  /// rememberDevice
  ///
  /// In pt, this message translates to:
  /// **'Lembrar dispositivo'**
  String get rememberDevice;

  /// tvCode
  ///
  /// In pt, this message translates to:
  /// **'Código da TV'**
  String get tvCode;

  /// browseAsGuest
  ///
  /// In pt, this message translates to:
  /// **'Navegar como convidado'**
  String get browseAsGuest;

  /// guestAccessBody
  ///
  /// In pt, this message translates to:
  /// **'Acesso instantâneo aos canais de transmissão não criptografados'**
  String get guestAccessBody;

  /// protectedBy
  ///
  /// In pt, this message translates to:
  /// **'Protegido pelo Protocolo de Segurança e Privacidade da AID Tecnologia'**
  String get protectedBy;

  /// outOfFive
  ///
  /// In pt, this message translates to:
  /// **'de 5.0'**
  String get outOfFive;

  /// lowestRating
  ///
  /// In pt, this message translates to:
  /// **'Menor nota'**
  String get lowestRating;

  /// syncActive
  ///
  /// In pt, this message translates to:
  /// **'Sincronização ativa'**
  String get syncActive;

  /// manageSubscription
  ///
  /// In pt, this message translates to:
  /// **'Gerenciar assinatura'**
  String get manageSubscription;

  /// proPlanAnnualActive
  ///
  /// In pt, this message translates to:
  /// **'Plano Pro AID (anual) • Ativo'**
  String get proPlanAnnualActive;

  /// notificationPreferences
  ///
  /// In pt, this message translates to:
  /// **'Preferências de notificação'**
  String get notificationPreferences;

  /// notificationPreferencesSubtitle
  ///
  /// In pt, this message translates to:
  /// **'Inícios de jogos e notícias urgentes'**
  String get notificationPreferencesSubtitle;

  /// Versão exibida no perfil
  ///
  /// In pt, this message translates to:
  /// **'{version} • AID Tecnologia'**
  String aboutSubtitle(String version);

  /// shareProfile
  ///
  /// In pt, this message translates to:
  /// **'Compartilhar perfil'**
  String get shareProfile;

  /// audioSubtitlesSubtitle
  ///
  /// In pt, this message translates to:
  /// **'Português (BR) • Legendas ativadas'**
  String get audioSubtitlesSubtitle;

  /// checkSpam
  ///
  /// In pt, this message translates to:
  /// **'Verifique sua pasta de spam ou lixo eletrônico se não receber o e-mail em 2 minutos.'**
  String get checkSpam;

  /// tryAnotherWay
  ///
  /// In pt, this message translates to:
  /// **'ou tente outra forma'**
  String get tryAnotherWay;

  /// magicLink
  ///
  /// In pt, this message translates to:
  /// **'Link mágico de uso único'**
  String get magicLink;

  /// magicLinkBody
  ///
  /// In pt, this message translates to:
  /// **'Login instantâneo com um toque enviado por e-mail'**
  String get magicLinkBody;

  /// smsPhoneVerification
  ///
  /// In pt, this message translates to:
  /// **'Verificação por SMS'**
  String get smsPhoneVerification;

  /// smsPhoneVerificationBody
  ///
  /// In pt, this message translates to:
  /// **'Código para o número vinculado terminando em ••82'**
  String get smsPhoneVerificationBody;

  /// connectAndroidTv
  ///
  /// In pt, this message translates to:
  /// **'Conectar via Android TV'**
  String get connectAndroidTv;

  /// connectAndroidTvBody
  ///
  /// In pt, this message translates to:
  /// **'Escaneie o QR no seu AID Play box ativo'**
  String get connectAndroidTvBody;

  /// rememberPassword
  ///
  /// In pt, this message translates to:
  /// **'Lembrou a senha?'**
  String get rememberPassword;

  /// backToSignIn
  ///
  /// In pt, this message translates to:
  /// **'Voltar para entrar'**
  String get backToSignIn;

  /// needHelp
  ///
  /// In pt, this message translates to:
  /// **'Ainda com problemas?'**
  String get needHelp;

  /// contactSupport
  ///
  /// In pt, this message translates to:
  /// **'Falar com o suporte AID'**
  String get contactSupport;

  /// resendIn
  ///
  /// In pt, this message translates to:
  /// **'Reenviar em {seconds}s'**
  String resendIn(int seconds);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['pt'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'pt':
      {
        switch (locale.countryCode) {
          case 'BR':
            return AppLocalizationsPtBr();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
