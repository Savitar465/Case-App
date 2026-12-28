import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/remote/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/domain/usecases/login_use_case.dart';
import 'features/auth/domain/usecases/logout_use_case.dart';
import 'features/auth/domain/usecases/restore_session_use_case.dart';
import 'features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'features/auth/domain/usecases/signup_use_case.dart';
import 'features/auth/domain/usecases/watch_password_recovery_use_case.dart';
import 'features/auth/domain/usecases/watch_sign_ins_use_case.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/pages/forgot_password_page.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/new_password_page.dart';
import 'features/auth/presentation/pages/signup_page.dart';
import 'features/business/data/datasources/remote/business_remote_data_source.dart';
import 'features/business/data/repositories/business_repository_impl.dart';
import 'features/business/domain/repositories/business_repository.dart';
import 'features/business_register/data/datasources/remote/business_registration_remote_data_source.dart';
import 'features/business_register/data/datasources/remote/catalog_remote_data_source.dart';
import 'features/business_register/data/datasources/remote/places_remote_data_source.dart';
import 'features/business_register/data/repositories/business_registration_repository_impl.dart';
import 'features/business_register/data/repositories/catalog_repository_impl.dart';
import 'features/business_register/data/repositories/place_search_repository_impl.dart';
import 'features/business_register/domain/repositories/business_registration_repository.dart';
import 'features/business_register/domain/repositories/catalog_repository.dart';
import 'features/business_register/domain/repositories/place_search_repository.dart';
import 'features/favorites/data/datasources/remote/favorites_remote_data_source.dart';
import 'features/favorites/data/repositories/favorites_repository_impl.dart';
import 'features/favorites/domain/repositories/favorites_repository.dart';
import 'features/favorites/domain/usecases/refresh_favorites_use_case.dart';
import 'features/favorites/domain/usecases/toggle_favorite_use_case.dart';
import 'features/favorites/domain/usecases/watch_favorites_use_case.dart';
import 'features/favorites/presentation/bloc/favorites_cubit.dart';
import 'features/items/data/datasources/remote/item_remote_data_source.dart';
import 'features/items/data/repositories/item_repository_impl.dart';
import 'features/items/domain/repositories/item_repository.dart';
import 'features/market/data/datasources/market_remote_data_source.dart';
import 'features/market/data/repositories/market_repository_impl.dart';
import 'features/market/domain/repositories/market_repository.dart';
import 'features/market/presentation/pages/market_home_page.dart';
import 'features/notifications/data/datasources/local/notifications_local_data_source.dart';
import 'features/notifications/data/datasources/remote/notifications_remote_data_source.dart';
import 'features/notifications/data/repositories/notifications_repository_impl.dart';
import 'features/notifications/domain/repositories/notifications_repository.dart';
import 'features/notifications/domain/usecases/delete_notification_use_case.dart';
import 'features/notifications/domain/usecases/mark_all_notifications_read_use_case.dart';
import 'features/notifications/domain/usecases/mark_notification_read_use_case.dart';
import 'features/notifications/domain/usecases/refresh_notifications_use_case.dart';
import 'features/notifications/domain/usecases/watch_notifications_use_case.dart';
import 'features/notifications/presentation/bloc/notifications_cubit.dart';
import 'features/notifications/presentation/pages/notifications_page.dart';
import 'features/notifications/presentation/services/local_notification_service.dart';
import 'features/offers/data/datasources/remote/offer_remote_data_source.dart';
import 'features/offers/data/repositories/offer_repository_impl.dart';
import 'features/offers/domain/repositories/offer_repository.dart';
import 'features/plans/data/datasources/remote/plans_remote_data_source.dart';
import 'features/plans/data/repositories/plans_repository_impl.dart';
import 'features/plans/domain/repositories/plans_repository.dart';
import 'features/plans/presentation/pages/boost_business_page.dart';
import 'features/profile/data/datasources/remote/profile_remote_data_source.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/domain/repositories/profile_repository.dart';
import 'features/reviews/data/datasources/remote/review_remote_data_source.dart';
import 'features/reviews/data/repositories/review_repository_impl.dart';
import 'features/reviews/domain/repositories/review_repository.dart';
import 'features/settings/data/datasources/remote/settings_remote_data_source.dart';
import 'features/settings/data/repositories/settings_repository_impl.dart';
import 'features/settings/domain/entities/theme_preference.dart';
import 'features/settings/domain/repositories/settings_repository.dart';
import 'features/settings/domain/usecases/load_account_settings_use_case.dart';
import 'features/settings/domain/usecases/update_theme_preference_use_case.dart';
import 'features/settings/presentation/bloc/appearance_cubit.dart';
import 'features/welcome/presentation/pages/welcome_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final supabase = await _initializeSupabase();
  final dependencies = _buildDependencies(supabase);
  await dependencies.localNotificationService.initialize(
    onTap: () => _AppRoot.openNotifications(),
  );

  runApp(_AppRoot(dependencies: dependencies));
}

Future<SupabaseClient> _initializeSupabase() async {
  final rawUrl = const String.fromEnvironment('SUPABASE_URL');
  const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  if (rawUrl.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'Supabase credentials are missing. '
      'Provide SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define.',
    );
  }

  // Sanitizamos la URL: eliminamos espacios, barras finales y el sufijo /rest/v1 si existe
  final url = rawUrl
      .trim()
      .replaceAll(RegExp(r'/rest/v1/?$'), '')
      .replaceAll(RegExp(r'/$'), '');

  await Supabase.initialize(url: url, anonKey: anonKey);
  return Supabase.instance.client;
}

_AppDependencies _buildDependencies(SupabaseClient supabase) {
  final authRepository = AuthRepositoryImpl(
    remoteDataSource: AuthRemoteDataSource(supabase),
  );

  final businessRepository = BusinessRepositoryImpl(
    remoteDataSource: BusinessRemoteDataSource(supabase),
  );

  final itemRepository = ItemRepositoryImpl(
    remoteDataSource: ItemRemoteDataSource(supabase),
  );

  final offerRepository = OfferRepositoryImpl(
    remoteDataSource: OfferRemoteDataSource(supabase),
  );

  final marketRepository = MarketRepositoryImpl(
    remoteDataSource: MarketRemoteDataSource(supabase),
  );

  final reviewRepository = ReviewRepositoryImpl(
    remoteDataSource: ReviewRemoteDataSource(supabase),
  );

  final profileRepository = ProfileRepositoryImpl(
    remoteDataSource: ProfileRemoteDataSource(supabase),
  );

  final businessRegistrationRepository = BusinessRegistrationRepositoryImpl(
    remoteDataSource: BusinessRegistrationRemoteDataSource(supabase),
  );

  final catalogRepository = CatalogRepositoryImpl(
    remoteDataSource: CatalogRemoteDataSource(supabase),
  );

  // Optional: without MAPS_API_KEY the location picker still works, it just
  // shows no address suggestions.
  final placeSearchRepository = PlaceSearchRepositoryImpl(
    remoteDataSource: PlacesRemoteDataSource(
      apiKey: const String.fromEnvironment('MAPS_API_KEY'),
    ),
  );

  final favoritesRepository = FavoritesRepositoryImpl(
    remoteDataSource: FavoritesRemoteDataSource(supabase),
  );

  final settingsRepository = SettingsRepositoryImpl(
    remoteDataSource: SettingsRemoteDataSource(supabase),
  );

  final plansRepository = PlansRepositoryImpl(
    remoteDataSource: PlansRemoteDataSource(supabase),
  );

  final notificationsRepository = NotificationsRepositoryImpl(
    remoteDataSource: NotificationsRemoteDataSource(supabase),
    localDataSource: NotificationsLocalDataSource(),
  );

  final localNotificationService = LocalNotificationService();

  return _AppDependencies(
    authRepository: authRepository,
    businessRepository: businessRepository,
    itemRepository: itemRepository,
    offerRepository: offerRepository,
    marketRepository: marketRepository,
    reviewRepository: reviewRepository,
    profileRepository: profileRepository,
    businessRegistrationRepository: businessRegistrationRepository,
    catalogRepository: catalogRepository,
    placeSearchRepository: placeSearchRepository,
    favoritesRepository: favoritesRepository,
    settingsRepository: settingsRepository,
    plansRepository: plansRepository,
    notificationsRepository: notificationsRepository,
    localNotificationService: localNotificationService,
  );
}

class _AppDependencies {
  const _AppDependencies({
    required this.authRepository,
    required this.businessRepository,
    required this.itemRepository,
    required this.offerRepository,
    required this.marketRepository,
    required this.reviewRepository,
    required this.profileRepository,
    required this.businessRegistrationRepository,
    required this.catalogRepository,
    required this.placeSearchRepository,
    required this.favoritesRepository,
    required this.settingsRepository,
    required this.plansRepository,
    required this.notificationsRepository,
    required this.localNotificationService,
  });

  final AuthRepository authRepository;
  final BusinessRepository businessRepository;
  final ItemRepository itemRepository;
  final OfferRepository offerRepository;
  final MarketRepository marketRepository;
  final ReviewRepository reviewRepository;
  final ProfileRepository profileRepository;
  final BusinessRegistrationRepository businessRegistrationRepository;
  final CatalogRepository catalogRepository;
  final PlaceSearchRepository placeSearchRepository;
  final FavoritesRepository favoritesRepository;
  final SettingsRepository settingsRepository;
  final PlansRepository plansRepository;
  final NotificationsRepository notificationsRepository;
  final LocalNotificationService localNotificationService;
}

class _AppRoot extends StatelessWidget {
  const _AppRoot({required this.dependencies});

  final _AppDependencies dependencies;

  /// Lets app-wide listeners (favorites errors) show snackbars on any route.
  static final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// Lets the password-reset deep link open "Nueva contraseña" on any route.
  static final _navigatorKey = GlobalKey<NavigatorState>();

  static void openNotifications() {
    _navigatorKey.currentState?.pushNamed(NotificationsPage.routeName);
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: dependencies.authRepository,
        ),
        RepositoryProvider<BusinessRepository>.value(
          value: dependencies.businessRepository,
        ),
        RepositoryProvider<ItemRepository>.value(
          value: dependencies.itemRepository,
        ),
        RepositoryProvider<OfferRepository>.value(
          value: dependencies.offerRepository,
        ),
        RepositoryProvider<MarketRepository>.value(
          value: dependencies.marketRepository,
        ),
        RepositoryProvider<ReviewRepository>.value(
          value: dependencies.reviewRepository,
        ),
        RepositoryProvider<ProfileRepository>.value(
          value: dependencies.profileRepository,
        ),
        RepositoryProvider<BusinessRegistrationRepository>.value(
          value: dependencies.businessRegistrationRepository,
        ),
        RepositoryProvider<CatalogRepository>.value(
          value: dependencies.catalogRepository,
        ),
        RepositoryProvider<PlaceSearchRepository>.value(
          value: dependencies.placeSearchRepository,
        ),
        RepositoryProvider<FavoritesRepository>.value(
          value: dependencies.favoritesRepository,
        ),
        RepositoryProvider<SettingsRepository>.value(
          value: dependencies.settingsRepository,
        ),
        RepositoryProvider<PlansRepository>.value(
          value: dependencies.plansRepository,
        ),
        RepositoryProvider<NotificationsRepository>.value(
          value: dependencies.notificationsRepository,
        ),
      ],
      // Bypass temporal del Login para probar la nueva pestaña directamente
      // child: App(authRepository: dependencies.authRepository),
      // AuthBloc se provee por encima del MaterialApp para que el botón de
      // logout (y el LoginPage al que navega) puedan acceder a él.
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (_) => AuthBloc(
              loginUseCase: LoginUseCase(dependencies.authRepository),
              logoutUseCase: LogoutUseCase(dependencies.authRepository),
              restoreSessionUseCase: RestoreSessionUseCase(
                dependencies.authRepository,
              ),
              signUpUseCase: SignUpUseCase(dependencies.authRepository),
              signInWithGoogleUseCase: SignInWithGoogleUseCase(
                dependencies.authRepository,
              ),
              watchSignInsUseCase: WatchSignInsUseCase(
                dependencies.authRepository,
              ),
              watchPasswordRecoveryUseCase: WatchPasswordRecoveryUseCase(
                dependencies.authRepository,
              ),
            )..add(const AuthStarted()),
          ),
          // Global: hearts on every screen share one favorites state.
          BlocProvider<FavoritesCubit>(
            create: (_) => FavoritesCubit(
              watchFavorites: WatchFavoritesUseCase(
                dependencies.favoritesRepository,
              ),
              refreshFavorites: RefreshFavoritesUseCase(
                dependencies.favoritesRepository,
              ),
              toggleFavorite: ToggleFavoriteUseCase(
                dependencies.favoritesRepository,
              ),
            )..initialize(),
          ),
          // Global: "Apariencia" switches the theme of the whole app.
          BlocProvider<AppearanceCubit>(
            create: (_) => AppearanceCubit(
              loadSettings: LoadAccountSettingsUseCase(
                dependencies.settingsRepository,
              ),
              updateTheme: UpdateThemePreferenceUseCase(
                dependencies.settingsRepository,
              ),
            )..load(),
          ),
          // Global: notifications bell badge stays in sync across screens.
          BlocProvider<NotificationsCubit>(
            create: (_) => NotificationsCubit(
              watchNotifications: WatchNotificationsUseCase(
                dependencies.notificationsRepository,
              ),
              refreshNotifications: RefreshNotificationsUseCase(
                dependencies.notificationsRepository,
              ),
              markNotificationRead: MarkNotificationReadUseCase(
                dependencies.notificationsRepository,
              ),
              markAllNotificationsRead: MarkAllNotificationsReadUseCase(
                dependencies.notificationsRepository,
              ),
              deleteNotification: DeleteNotificationUseCase(
                dependencies.notificationsRepository,
              ),
              onNewNotification: dependencies.localNotificationService.show,
            )..initialize(),
          ),
        ],
        child: MultiBlocListener(
          listeners: [
            // Favorites belong to the signed-in user: reload on login/logout.
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (prev, curr) =>
                  curr is AuthAuthenticated || curr is AuthInitial,
              listener: (context, _) {
                context.read<FavoritesCubit>().refresh();
                context.read<AppearanceCubit>().load();
                context.read<NotificationsCubit>().refresh();
              },
            ),
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (prev, curr) => curr is AuthPasswordRecovery,
              listener: (_, _) => _navigatorKey.currentState?.pushNamed(
                NewPasswordPage.routeName,
              ),
            ),
            BlocListener<FavoritesCubit, FavoritesState>(
              listenWhen: (prev, curr) =>
                  curr.error != null && prev.error != curr.error,
              listener: (_, state) => _messengerKey.currentState?.showSnackBar(
                SnackBar(content: Text(state.error!)),
              ),
            ),
          ],
          child: BlocSelector<AppearanceCubit, AppearanceState, ThemeMode>(
            selector: (state) => switch (state.preference) {
              ThemePreference.system => ThemeMode.system,
              ThemePreference.light => ThemeMode.light,
              ThemePreference.dark => ThemeMode.dark,
            },
            builder: (context, themeMode) => MaterialApp(
              scaffoldMessengerKey: _messengerKey,
              navigatorKey: _navigatorKey,
              debugShowCheckedModeBanner: false,
              themeMode: themeMode,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              home: const _StartupGate(),
              routes: {
                WelcomePage.routeName: (_) => const WelcomePage(),
                MarketHomePage.routeName: (_) => const MarketHomePage(),
                LoginPage.routeName: (_) => const LoginPage(),
                SignupPage.routeName: (_) => const SignupPage(),
                ForgotPasswordPage.routeName: (_) => const ForgotPasswordPage(),
                NewPasswordPage.routeName: (_) => const NewPasswordPage(),
                NotificationsPage.routeName: (_) => const NotificationsPage(),
                BoostBusinessPage.routeName: (context) {
                  final args = ModalRoute.of(context)?.settings.arguments;
                  return BoostBusinessPage(
                    initialBusinessId: args is String ? args : null,
                  );
                },
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Picks the first screen from the persisted Supabase session, so a signed-in
/// user lands on the home page instead of the welcome/login flow.
class _StartupGate extends StatelessWidget {
  const _StartupGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) => switch (state) {
        AuthAuthenticated() => const MarketHomePage(),
        AuthLoading() => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        _ => const WelcomePage(),
      },
    );
  }
}
