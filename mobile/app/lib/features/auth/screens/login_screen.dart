import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_constants.dart';
import '../data/auth_validators.dart';
import '../providers/login_notifier.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_text_field.dart';
import 'signup_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.onLoginSuccess});

  final VoidCallback? onLoginSuccess;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    ref.listenManual(loginNotifierProvider, (previous, next) {
      if (!mounted) {
        return;
      }

      if (next.errorMessage != null && next.errorMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.errorMessage!)));
        ref.read(loginNotifierProvider.notifier).clearMessages();
      }

      if (next.successMessage != null && next.successMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.successMessage!)));
        ref.read(loginNotifierProvider.notifier).clearMessages();
        widget.onLoginSuccess?.call();
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    await ref
        .read(loginNotifierProvider.notifier)
        .login(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
  }

  void _goToSignup(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SignupScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginNotifierProvider);

    return AuthScaffold(
      title: AuthStrings.loginTitle,
      subtitle: AuthStrings.loginSubtitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _emailController,
              label: AuthStrings.emailLabel,
              hintText: AuthStrings.emailHint,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: AuthValidators.validateEmail,
              enabled: !state.isLoading,
            ),
            const SizedBox(height: AuthDimensions.fieldSpacing),
            AuthTextField(
              controller: _passwordController,
              label: AuthStrings.passwordLabel,
              hintText: AuthStrings.loginPasswordHint,
              obscureText: true,
              textInputAction: TextInputAction.done,
              validator: AuthValidators.validatePassword,
              enabled: !state.isLoading,
            ),
            const SizedBox(height: AuthDimensions.sectionSpacing),
            SizedBox(
              height: AuthDimensions.buttonHeight,
              child: FilledButton(
                onPressed: state.isLoading ? null : _onLogin,
                child: state.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(AuthStrings.loginButton),
              ),
            ),
            const SizedBox(height: AuthDimensions.mediumSpacing),
            TextButton(
              onPressed: state.isLoading ? null : () => _goToSignup(context),
              child: const Text(AuthStrings.createAccountCta),
            ),
          ],
        ),
      ),
    );
  }
}
