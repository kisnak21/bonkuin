import 'dart:async';

import 'package:bonkuin/data/models/user_model.dart';
import 'package:bonkuin/data/network/api_config.dart';
import 'package:bonkuin/data/network/bonkuin_api_client.dart';
import 'package:bonkuin/data/repositories/auth_repository.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/data/repositories/remote/remote_auth_repository.dart';
import 'package:bonkuin/data/repositories/remote/remote_expense_repository.dart';
import 'package:bonkuin/data/repositories/remote/remote_split_bill_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/data/storage/session_storage.dart';
import 'package:bonkuin/data/storage/user_data_storage.dart';
import 'package:bonkuin/features/access/access_controller.dart';
import 'package:bonkuin/features/access/access_gate.dart';
import 'package:bonkuin/features/access/access_state.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:bonkuin/features/auth/login_screen.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/home_screen.dart';
import 'package:bonkuin/features/onboarding/first_use_gate.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

/// Root Bonkuin Flutter application wired to Vercel API with injectable overrides for tests.
class BonkuinApp extends StatefulWidget {
  const BonkuinApp({
    super.key,
    this.home,
    this.authRepository,
    this.expenseRepository,
    this.splitBillRepository,
    this.httpClient,
    this.sessionStorage,
    this.apiBaseUrl = ApiConfig.baseUrl,
    this.userDataStorageFactory,
  });

  final Widget? home;
  final AuthRepository? authRepository;
  final ExpenseRepository? expenseRepository;
  final SplitBillRepository? splitBillRepository;
  final http.Client? httpClient;
  final SessionStorage? sessionStorage;
  final String apiBaseUrl;
  final UserDataStorage Function(int userId)? userDataStorageFactory;

  @override
  State<BonkuinApp> createState() => _BonkuinAppState();
}

class _BonkuinAppState extends State<BonkuinApp> with WidgetsBindingObserver {
  BonkuinApiClient? _apiClient;
  late final AuthRepository _authRepo;
  late final ExpenseRepository _expenseRepo;
  late final SplitBillRepository _splitRepo;
  late final AuthBloc _authBloc;
  AccessController? _access;

  @override
  void initState() {
    super.initState();
    // Register before WidgetsApp so locked system-back never pops private routes.
    WidgetsBinding.instance.addObserver(this);
    final needsRemoteSplit =
        widget.splitBillRepository == null &&
        widget.expenseRepository is! FakeExpenseRepository;
    final needsApiClient =
        widget.authRepository == null ||
        widget.expenseRepository == null ||
        needsRemoteSplit;

    final usePinAccess = widget.authRepository == null && widget.home == null;
    final SessionStorage storage = usePinAccess
        ? MemorySessionStorage()
        : widget.sessionStorage ?? const SecureSessionStorage();
    BonkuinApiClient? client;
    if (needsApiClient) {
      client = BonkuinApiClient(
        baseUrl: widget.apiBaseUrl,
        sessionStorage: storage,
        httpClient: widget.httpClient,
        onUnauthorized: _handleUnauthorized,
      );
      _apiClient = client;
    }

    _authRepo =
        widget.authRepository ??
        RemoteAuthRepository(apiClient: client!, sessionStorage: storage);
    _expenseRepo =
        widget.expenseRepository ?? RemoteExpenseRepository(apiClient: client!);
    _splitRepo =
        widget.splitBillRepository ??
        (widget.expenseRepository is FakeExpenseRepository
            ? FakeSplitBillRepository(expenseRepository: _expenseRepo)
            : RemoteSplitBillRepository(apiClient: client!));

    _authBloc = AuthBloc(authRepository: _authRepo)..add(const AuthStarted());
    if (usePinAccess) {
      _access = AccessController(
        apiBaseUrl: widget.apiBaseUrl,
        session: storage as MemorySessionStorage,
        legacyStorage: widget.sessionStorage,
        httpClient: widget.httpClient,
      );
      unawaited(_access!.initialize());
    }
    if (client != null) {
      unawaited(client.warmUpHealth());
    }
  }

  void _handleUnauthorized() {
    if (_access != null) {
      _access!.sessionExpired();
      return;
    }
    if (!_authBloc.isClosed) {
      _authBloc.add(const AuthSessionExpired());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      FocusManager.instance.primaryFocus?.unfocus();
      _access?.lock();
    }
  }

  @override
  Future<bool> didPopRoute() async =>
      _access != null && _access!.mode != AccessMode.unlocked;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      _access != null && _access!.mode != AccessMode.unlocked;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _access?.dispose();
    _authBloc.close();
    _apiClient?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(value: _authRepo),
        RepositoryProvider<ExpenseRepository>.value(value: _expenseRepo),
        RepositoryProvider<SplitBillRepository>.value(value: _splitRepo),
      ],
      child: BlocProvider<AuthBloc>.value(
        value: _authBloc,
        child: _access == null
            ? _buildMaterialApp()
            : AnimatedBuilder(
                animation: _access!,
                builder: (context, _) => _buildMaterialApp(),
              ),
      ),
    );
  }

  Widget _buildMaterialApp() => MaterialApp(
    key: _access == null
        ? null
        : ValueKey('personal:${_access!.user?.id ?? "pending"}'),
    title: 'Bonkuin',
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    builder: _access == null
        ? null
        : (context, child) => AccessGate(
            controller: _access!,
            child: FirstUseGate(
              userId: _access!.user?.id,
              apiBaseUrl: widget.apiBaseUrl,
              storageFactory: widget.userDataStorageFactory,
              child: child!,
            ),
          ),
    home:
        widget.home ??
        (_access != null
            ? _PersonalHome(
                user: _access!.user,
                onLock: _access!.lock,
                apiBaseUrl: widget.apiBaseUrl,
                userDataStorageFactory: widget.userDataStorageFactory,
              )
            : _AuthGate(
                apiBaseUrl: widget.apiBaseUrl,
                userDataStorageFactory: widget.userDataStorageFactory,
              )),
  );
}

class _PersonalHome extends StatelessWidget {
  const _PersonalHome({
    required this.user,
    required this.onLock,
    required this.apiBaseUrl,
    this.userDataStorageFactory,
  });
  final UserModel? user;
  final VoidCallback onLock;
  final String apiBaseUrl;
  final UserDataStorage Function(int userId)? userDataStorageFactory;

  @override
  Widget build(BuildContext context) {
    final account = user;
    if (account == null) return const Scaffold();
    final repository = context.read<ExpenseRepository>();
    return BlocProvider(
      key: ValueKey('$apiBaseUrl:${account.id}'),
      create: (_) => HomeBloc(
        expenseRepository: repository,
        userDataStorage:
            userDataStorageFactory?.call(account.id) ??
            UserDataStorage(userId: account.id, apiBaseUrl: apiBaseUrl),
      )..add(const HomeStarted()),
      child: HomeScreen(expenseRepository: repository, onLock: onLock),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({required this.apiBaseUrl, this.userDataStorageFactory});
  final String apiBaseUrl;
  final UserDataStorage Function(int userId)? userDataStorageFactory;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          (previous is AuthAuthenticated && current is AuthUnauthenticated) ||
          (current is AuthAuthenticated && current.errorMessage != null),
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        } else if (state is AuthAuthenticated && state.errorMessage != null) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        }
      },
      builder: (context, state) {
        if (state is AuthInitial) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state is AuthAuthenticated) {
          final expenseRepo = context.read<ExpenseRepository>();
          return BlocProvider(
            key: ValueKey('$apiBaseUrl:${state.user.id}'),
            create: (_) => HomeBloc(
              expenseRepository: expenseRepo,
              userDataStorage:
                  userDataStorageFactory?.call(state.user.id) ??
                  UserDataStorage(
                    userId: state.user.id,
                    apiBaseUrl: apiBaseUrl,
                  ),
            )..add(const HomeStarted()),
            child: HomeScreen(expenseRepository: expenseRepo),
          );
        }
        return const LoginScreen();
      },
    );
  }
}
