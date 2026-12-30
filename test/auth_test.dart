import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException;

import 'fakes.dart';

/// Finds the text box under a label, by its hint.
Finder field(String hint) => find.widgetWithText(TextFormField, hint);

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> openApp(WidgetTester tester, FakeAuthRepository auth) async {
  await tester.pumpWidget(testApp(auth: auth));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Guest can browse, then return to the login screen', (
    tester,
  ) async {
    await openApp(tester, FakeAuthRepository());
    expect(find.text('Welcome back'), findsOneWidget);

    await tapText(tester, 'Continue as guest');
    expect(find.text('What are you craving?'), findsOneWidget);

    await tapText(tester, 'Profile');
    expect(find.text('You are browsing as a guest'), findsOneWidget);
    await tapText(tester, 'Log in');
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Log in opens Home, and log out makes you a guest', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);

    await tester.enterText(field('you@example.com'), ' ayesha@example.com ');
    await tester.enterText(field('Enter your password'), 'secret123');
    await tapText(tester, 'Log In');
    expect(auth.calls, ['logIn ayesha@example.com secret123']);
    expect(find.text('What are you craving?'), findsOneWidget);

    await tapText(tester, 'Profile');
    expect(find.text('Ayesha Khan'), findsOneWidget);
    expect(find.text('AK'), findsOneWidget);
    expect(find.text('ayesha@example.com'), findsOneWidget);

    await tapText(tester, 'Log out');
    expect(find.text('You are browsing as a guest'), findsOneWidget);
    expect(find.text('Ayesha Khan'), findsNothing);
  });

  testWidgets('Someone already logged in starts on Home', (tester) async {
    await openApp(tester, FakeAuthRepository(loggedIn: true));
    expect(find.text('What are you craving?'), findsOneWidget);
  });

  testWidgets('Wrong password shows a clear message', (tester) async {
    final auth = FakeAuthRepository()
      ..error = const AuthException('x', code: 'invalid_credentials');
    await openApp(tester, auth);

    await tester.enterText(field('you@example.com'), 'a@example.com');
    await tester.enterText(field('Enter your password'), 'wrong');
    await tapText(tester, 'Log In');

    expect(find.text('The email or password is not correct.'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget); // the button works again
  });

  testWidgets('Offline login says that it needs internet', (tester) async {
    final auth = FakeAuthRepository()..error = AuthRetryableFetchException();
    await openApp(tester, auth);
    await tester.enterText(field('you@example.com'), 'a@example.com');
    await tester.enterText(field('Enter your password'), 'secret');
    await tapText(tester, 'Log In');
    expect(find.textContaining('You need internet for this'), findsOneWidget);
  });

  testWidgets('Empty or wrong fields are not sent', (tester) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);
    await tapText(tester, 'Log In');
    expect(find.text('Please enter a valid email address'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    await tapText(tester, 'Sign up');
    await tester.enterText(field('At least 8 characters'), 'short');
    await tapText(tester, 'Create account');
    expect(find.text('Please enter your name'), findsOneWidget);
    expect(find.text('Please use at least 8 characters'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('Sign up asks the person to check their email', (tester) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);
    await tapText(tester, 'Sign up');

    await tester.enterText(field('Ayesha Khan'), 'Sara Ali');
    await tester.enterText(field('you@example.com'), 'sara@example.com');
    await tester.enterText(field('At least 8 characters'), 'secret123');
    await tapText(tester, 'Create account');

    expect(auth.calls, ['signUp Sara Ali sara@example.com secret123']);
    expect(find.text('Check your email'), findsOneWidget);
    await tapText(tester, 'Log in');
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('A login from the email link closes the sign up page', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);
    await tapText(tester, 'Sign up');
    await auth.logIn(email: 'a', password: 'b');
    await tester.pumpAndSettle();
    expect(find.text('What are you craving?'), findsOneWidget);
    expect(find.text('Create your account'), findsNothing);
  });

  testWidgets('Password reset from start to end', (tester) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);
    await tapText(tester, 'Forgot password?');
    await tester.enterText(field('you@example.com').last, 'a@example.com');
    await tapText(tester, 'Send link');
    expect(find.text('Check your email'), findsOneWidget);

    auth.openResetLink();
    await tester.pumpAndSettle();
    expect(
      find.text('Choose a new password for your account.'),
      findsOneWidget,
    );

    await tester.enterText(field('At least 8 characters'), 'newsecret1');
    await tester.enterText(field('Type it again'), 'different1');
    await tapText(tester, 'Save password');
    expect(find.text('The two passwords are not the same'), findsOneWidget);

    await tester.enterText(field('Type it again'), 'newsecret1');
    await tapText(tester, 'Save password');
    expect(auth.calls, ['reset a@example.com', 'change newsecret1']);
    expect(find.text('What are you craving?'), findsOneWidget);
    expect(find.text('Your password has been changed'), findsOneWidget);
  });

  testWidgets('An old email link shows a message', (tester) async {
    final auth = FakeAuthRepository();
    await openApp(tester, auth);
    auth.controller.addError(const AuthException('x', code: 'otp_expired'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ask for a new email link'), findsOneWidget);
  });

  testWidgets('Login pages fit on a small phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // The test fails by itself if anything overflows the screen.
    await openApp(tester, FakeAuthRepository());
    await tapText(tester, 'Sign up');
    await tapText(tester, 'Log in');
    await tapText(tester, 'Forgot password?');
    expect(find.text('Send link'), findsOneWidget);
  });
}
