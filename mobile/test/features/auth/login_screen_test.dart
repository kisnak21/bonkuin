import 'package:bonkuin/data/repositories/fake/fake_auth_repository.dart';
import 'package:bonkuin/features/auth/bloc/auth_bloc.dart';
import 'package:bonkuin/features/auth/bloc/auth_state.dart';
import 'package:bonkuin/features/auth/login_screen.dart';
import 'package:bonkuin/theme/app_tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget buildSubject(AuthBloc bloc) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: BlocProvider.value(value: bloc, child: const LoginScreen()),
    );
  }

  testWidgets('shows inline validation when email or password is empty', (
    WidgetTester tester,
  ) async {
    final bloc = AuthBloc(
      authRepository: FakeAuthRepository(delay: Duration.zero),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildSubject(bloc));
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    expect(bloc.state, isA<AuthInitial>());
  });

  testWidgets('autofills demo account and logs in successfully', (
    WidgetTester tester,
  ) async {
    final bloc = AuthBloc(
      authRepository: FakeAuthRepository(delay: Duration.zero),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildSubject(bloc));
    await tester.tap(find.text('Isi akun demo'));
    await tester.pump();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(bloc.state, isA<AuthAuthenticated>());
  });

  testWidgets('toggles password visibility icon', (WidgetTester tester) async {
    final bloc = AuthBloc(
      authRepository: FakeAuthRepository(delay: Duration.zero),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildSubject(bloc));
    final toggleFinder = find.byTooltip('Tampilkan kata sandi');
    expect(toggleFinder, findsOneWidget);

    await tester.tap(toggleFinder);
    await tester.pump();

    expect(find.byTooltip('Sembunyikan kata sandi'), findsOneWidget);
  });

  testWidgets('clears inline validation errors immediately when fields are edited', (
    WidgetTester tester,
  ) async {
    final bloc = AuthBloc(
      authRepository: FakeAuthRepository(delay: Duration.zero),
    );
    addTearDown(bloc.close);

    await tester.pumpWidget(buildSubject(bloc));
    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'kresna@bonkuin.id');
    await tester.pump();

    expect(find.text('Email wajib diisi.'), findsNothing);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'secret12');
    await tester.pump();

    expect(find.text('Kata sandi wajib diisi.'), findsNothing);
  });
}
