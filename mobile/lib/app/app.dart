import 'package:bonkuin/data/repositories/auth_repository.dart';
import 'package:bonkuin/data/repositories/expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_expense_repository.dart';
import 'package:bonkuin/data/repositories/fake/fake_split_bill_repository.dart';
import 'package:bonkuin/data/repositories/split_bill_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_event.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:bonkuin/features/auth/login_screen.dart';
import 'package:bonkuin/features/home/bloc/home_bloc.dart';
import 'package:bonkuin/features/home/bloc/home_event.dart';
import 'package:bonkuin/features/home/home_screen.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Root Bonkuin Flutter application configured with Style 1B tokens and Material 3 disabled.
class BonkuinApp extends StatefulWidget {
  const BonkuinApp({
    super.key,
    this.home,
    this.authRepository,
    this.expenseRepository,
    this.splitBillRepository,
  });

  final Widget? home;
  final AuthRepository? authRepository;
  final ExpenseRepository? expenseRepository;
  final SplitBillRepository? splitBillRepository;

  @override
  State<BonkuinApp> createState() => _BonkuinAppState();
}

class _BonkuinAppState extends State<BonkuinApp> {
  late final AuthRepository _authRepo;
  late final ExpenseRepository _expenseRepo;
  late final SplitBillRepository _splitRepo;
  late final AuthBloc _authBloc;

  @override
  void initState() {
    super.initState();
    _authRepo = widget.authRepository ?? FakeAuthRepository();
    _expenseRepo = widget.expenseRepository ?? FakeExpenseRepository();
    _splitRepo =
        widget.splitBillRepository ??
        FakeSplitBillRepository(expenseRepository: _expenseRepo);
    _authBloc = AuthBloc(authRepository: _authRepo)..add(const AuthStarted());
  }

  @override
  void dispose() {
    _authBloc.close();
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
        child: MaterialApp(
          title: 'Bonkuin',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          home: widget.home ?? const _AuthGate(),
        ),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated) {
          final expenseRepo = context.read<ExpenseRepository>();
          return BlocProvider(
            create: (_) =>
                HomeBloc(expenseRepository: expenseRepo)
                  ..add(const HomeStarted()),
            child: HomeScreen(expenseRepository: expenseRepo),
          );
        }
        return const LoginScreen();
      },
    );
  }
}
