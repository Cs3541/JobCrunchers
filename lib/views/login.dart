import 'package:flutter/material.dart';

import '../models/auth_model.dart';

part 'signup.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.auth,
    required this.onLogin,
    required this.onGuest,
  });

  final AuthModel auth;
  final ValueChanged<String> onLogin;
  final VoidCallback onGuest;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _password = TextEditingController();
  final _form = _AuthForm();

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    _form.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.busy) return;

    FocusScope.of(context).unfocus();

    setState(_form.start);

    try {
      final challenge = await widget.auth.login(_id.text, _password.text);
      final name = await widget.auth.finishLogin(challenge);
      if (mounted) widget.onLogin(name);
    } catch (e) {
      if (mounted) {
        _form.showError(e);
      }
    } finally {
      if (mounted) {
        setState(() => _form.busy = false);
      }
    }
  }

  Future<void> _guest() async {
    if (_form.busy) return;
    setState(_form.start);
    try {
      await widget.auth.signInAsGuest();
      if (mounted) widget.onGuest();
    } catch (error) {
      if (mounted) setState(() => _form.showError(error));
    } finally {
      if (mounted) setState(() => _form.busy = false);
    }
  }

  Future<void> _signup() async {
    _password.clear();

    setState(_form.clear);

    final name = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => SignupScreen(auth: widget.auth)),
    );

    if (mounted && name != null) {
      widget.onLogin(name);
    }
  }

  Future<void> _forgotPassword() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(auth: widget.auth),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthScreenLayout(
      scroll: _form.scroll,
      title: 'Welcome back',
      description: 'Sign in to continue to Job Crunchers.',
      errorMessage: _form.error,
      fields: [
        _form.field(
          _id,
          'Email or username on this device',
          Icons.email_outlined,
          hint: AutofillHints.username,
        ),
        const SizedBox(height: 16),
        _form.field(
          _password,
          'Password',
          Icons.lock_outline,
          secret: true,
          hint: AutofillHints.password,
          done: _submit,
        ),
      ],
      submitLabel: 'Login',
      onSubmit: _form.busy ? null : _submit,
      onGuest: _form.busy ? null : _guest,
      onForgotPassword: _form.busy ? null : _forgotPassword,
      switchPrompt: "Don't have an account?",
      switchLabel: 'Sign up',
      onSwitch: _signup,
    );
  }
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.auth});

  final AuthModel auth;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = _AuthForm();
  final _id = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    _form.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.busy) return;

    FocusScope.of(context).unfocus();
    setState(_form.start);

    try {
      await widget.auth.requestPasswordReset(
        identifier: _id.text,
        answers: _form.answers,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Reset email sent'),
          content: const Text(
            'Check your email for a link to reset your password.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) _form.showError(e);
    } finally {
      if (mounted) setState(() => _form.busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_form.busy,
      child: AuthScreenLayout(
        scroll: _form.scroll,
        title: 'Forgot password',
        description:
            'Answer your security questions to receive a password reset email.',
        errorMessage: _form.error,
        fields: [
          _form.field(
            _id,
            'Email or username',
            Icons.email_outlined,
            hint: AutofillHints.username,
          ),
          const SizedBox(height: 20),
          ..._form.questions(_submit),
        ],
        submitLabel: 'Send reset email',
        onSubmit: _form.busy ? null : _submit,
        switchPrompt: 'Remembered your password?',
        switchLabel: 'Login',
        onSwitch: () => Navigator.pop(context),
      ),
    );
  }
}

class _AuthForm {
  final scroll = ScrollController();

  final _answers = AuthModel.questions
      .map((_) => TextEditingController())
      .toList();

  List<String> get answers =>
      _answers.map((controller) => controller.text).toList();

  bool busy = false;

  String? error;

  void dispose() {
    scroll.dispose();

    for (final controller in _answers) {
      controller.dispose();
    }
  }

  void start() {
    busy = true;
    error = null;
  }

  void clear() {
    error = null;

    for (final controller in _answers) {
      controller.clear();
    }

    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  void showError(Object e) {
    error = e is AuthError
        ? e.message
        : 'Could not connect to Firebase. Check your connection and try again.';

    if (scroll.hasClients) {
      scroll.jumpTo(0);
    }
  }

  Widget field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
    bool secret = false,
    VoidCallback? done,
  }) {
    return TextField(
      key: ObjectKey(controller),
      controller: controller,
      enabled: !busy,
      obscureText: secret,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: icon == Icons.email_outlined
          ? TextInputType.emailAddress
          : TextInputType.text,
      autofillHints: hint == null ? null : [hint],
      textInputAction: done == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: done == null ? null : (_) => done(),
      decoration: AuthScreenLayout.inputDecoration(label: label, icon: icon),
    );
  }

  List<Widget> questions(VoidCallback submit) {
    return [
      for (var i = 0; i < _answers.length; i++) ...[
        if (i > 0) const SizedBox(height: 16),
        Text(
          AuthModel.questions[i],
          style: const TextStyle(color: Color(0xFF555555), fontSize: 15),
        ),
        const SizedBox(height: 8),
        field(
          _answers[i],
          'Answer ${i + 1}',
          Icons.help_outline,
          secret: true,
          done: i == _answers.length - 1 ? submit : null,
        ),
      ],
    ];
  }
}

// Shared login and signup layout based on CarbCrunchers.
class AuthScreenLayout extends StatelessWidget {
  const AuthScreenLayout({
    required this.scroll,
    required this.title,
    required this.description,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.switchPrompt,
    required this.switchLabel,
    required this.onSwitch,
    this.onGuest,
    this.onForgotPassword,
    this.errorMessage,
    super.key,
  });

  final ScrollController scroll;
  final String title;
  final String description;
  final List<Widget> fields;
  final String submitLabel;
  final VoidCallback? onSubmit;
  final String switchPrompt;
  final String switchLabel;
  final VoidCallback onSwitch;
  final VoidCallback? onGuest;
  final VoidCallback? onForgotPassword;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: Colors.black,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.black,
        ),
        scaffoldBackgroundColor: Colors.white,
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: Colors.black),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          title: const Text(
            'Job Crunchers',
            style: TextStyle(
              fontSize: 22.0,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              controller: scroll,
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight > 48.0
                      ? constraints.maxHeight - 48.0
                      : 0.0,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440.0),
                    child: Card(
                      color: Colors.white,
                      elevation: 2.0,
                      shadowColor: const Color(0x22000000),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.0),
                        side: const BorderSide(color: Color(0xFFCCCCCC)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 26.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            Text(
                              description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF555555),
                                fontSize: 15.0,
                              ),
                            ),
                            const SizedBox(height: 28.0),
                            if (errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12.0),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(10.0),
                                  border: Border.all(
                                    color: const Color(0xFF777777),
                                  ),
                                ),
                                child: Text(
                                  errorMessage!,
                                  style: const TextStyle(
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16.0),
                            ],
                            ...fields,
                            if (onForgotPassword != null) ...[
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: onSubmit == null
                                      ? null
                                      : onForgotPassword,
                                  child: const Text('Forgot password?'),
                                ),
                              ),
                            ],
                            const SizedBox(height: 24.0),
                            SizedBox(
                              height: 56.0,
                              child: ElevatedButton(
                                onPressed: onSubmit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                ),
                                child: onSubmit == null
                                    ? const SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        submitLabel,
                                        style: const TextStyle(
                                          fontSize: 16.0,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12.0),
                            if (onGuest != null)
                              TextButton.icon(
                                onPressed: onSubmit == null ? null : onGuest,
                                icon: const Icon(
                                  Icons.person_outline,
                                  size: 20,
                                ),
                                label: const Text('Login as Guest'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.black,
                                ),
                              ),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  switchPrompt,
                                  style: const TextStyle(
                                    color: Color(0xFF555555),
                                  ),
                                ),
                                TextButton(
                                  onPressed: onSubmit == null ? null : onSwitch,
                                  child: Text(switchLabel),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static InputDecoration inputDecoration({
    required String label,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.black),
      filled: true,
      fillColor: const Color(0xFFFAFAFA),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Color(0xFFCCCCCC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(color: Colors.black, width: 2.0),
      ),
    );
  }
}
