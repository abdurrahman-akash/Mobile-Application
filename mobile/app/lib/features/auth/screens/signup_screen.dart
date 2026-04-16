import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_constants.dart';
import '../data/auth_validators.dart';
import '../providers/signup_notifier.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_text_field.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    ref.listenManual(signupNotifierProvider, (previous, next) {
      if (!mounted) {
        return;
      }

      if (next.errorMessage != null && next.errorMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.errorMessage!)));
        ref.read(signupNotifierProvider.notifier).clearMessages();
      }

      if (next.successMessage != null && next.successMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(next.successMessage!)));
        ref.read(signupNotifierProvider.notifier).clearMessages();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onSignup() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      return;
    }

    await ref
        .read(signupNotifierProvider.notifier)
        .signup(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(signupNotifierProvider);

    return AuthScaffold(
      title: AuthStrings.signupTitle,
      subtitle: AuthStrings.signupSubtitle,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthTextField(
              controller: _nameController,
              label: AuthStrings.nameLabel,
              hintText: AuthStrings.nameHint,
              textInputAction: TextInputAction.next,
              validator: AuthValidators.validateName,
              enabled: !state.isLoading,
            ),
            const SizedBox(height: AuthDimensions.fieldSpacing),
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
              hintText: AuthStrings.signupPasswordHint,
              obscureText: true,
              textInputAction: TextInputAction.done,
              validator: AuthValidators.validatePassword,
              enabled: !state.isLoading,
            ),
            const SizedBox(height: AuthDimensions.sectionSpacing),
            SizedBox(
              height: AuthDimensions.buttonHeight,
              child: FilledButton(
                onPressed: state.isLoading ? null : _onSignup,
                child: state.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(AuthStrings.signupButton),
              ),
            ),
            const SizedBox(height: AuthDimensions.mediumSpacing),
            TextButton(
              onPressed: state.isLoading ? null : () => Navigator.pop(context),
              child: const Text(AuthStrings.backToLogin),
            ),
          ],
        ),
      ),
    );
  }
}
