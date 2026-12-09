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

  LoginChallenge? _challenge;

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    _form.dispose();

    super.dispose();
  }

  void _back() {
    FocusScope.of(context).unfocus();

    _form.clear();

    setState(() => _challenge = null);
  }

  Future<void> _submit() async {
    if (_form.busy) return;

    FocusScope.of(context).unfocus();

    setState(_form.start);

    try {
      final challenge = _challenge;

      if (challenge == null) {
        final next = await widget.auth.login(
          _id.text,
          _password.text,
        );

        if (!mounted) return;

        _password.clear();
        _form.clear();

        setState(() => _challenge = next);
      } else {
        final name = await widget.auth.verify(
          challenge,
          _form.answers,
        );

        if (mounted) {
          widget.onLogin(name);
        }
      }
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

  Future<void> _signup() async {
    _password.clear();

    setState(_form.clear);

    final name = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => SignupScreen(
          auth: widget.auth,
        ),
      ),
    );

    if (mounted && name != null) {
      widget.onLogin(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checking = _challenge != null;

    return PopScope(
      canPop: !checking,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && checking && !_form.busy) {
          _back();
        }
      },
      child: AuthScreenLayout(
        scroll: _form.scroll,
        title: checking
            ? 'Security questions'
            : 'Welcome back',
        description: checking
            ? 'Answer both questions to finish signing in.'
            : 'Sign in to continue to Job Crunchers.',
        errorMessage: _form.error,
        fields: checking
            ? _form.questions(_submit)
            : [
                _form.field(
                  _id,
                  'Email or username',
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
        submitLabel: checking
            ? 'Verify answers'
            : 'Login',
        onSubmit: _form.busy ? null : _submit,
        onGuest: checking ? null : widget.onGuest,
        switchPrompt: checking
            ? 'Wrong account?'
            : "Don't have an account?",
        switchLabel: checking
            ? 'Back to login'
            : 'Sign up',
        onSwitch: checking ? _back : _signup,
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
        : 'Could not access accounts on this device. '
            'Check your storage settings.';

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
      onSubmitted: done == null
          ? null
          : (_) => done(),
      decoration: AuthScreenLayout.inputDecoration(
        label: label,
        icon: icon,
      ),
    );
  }

  List<Widget> questions(VoidCallback submit) {
    return [
      for (var i = 0; i < _answers.length; i++) ...[
        if (i > 0) const SizedBox(height: 16),
        Text(
          AuthModel.questions[i],
          style: const TextStyle(
            color: Color(0xFF66594A),
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 8),
        field(
          _answers[i],
          'Answer ${i + 1}',
          Icons.help_outline,
          secret: true,
          done: i == _answers.length - 1
              ? submit
              : null,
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
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        primaryColor: const Color.fromARGB(
          255,
          248,
          76,
          2,
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF7E7CE),
        appBar: AppBar(
          centerTitle: true,
          backgroundColor: const Color(0xFFF7E7CE),
          foregroundColor: const Color(0xFF1F5DA8),
          elevation: 0,
          title: const Text(
            'Job Crunchers',
            style: TextStyle(
              fontSize: 22.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'Homemade Apple',
              color: Color(0xFFB45309),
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
                    constraints: const BoxConstraints(
                      maxWidth: 440.0,
                    ),
                    child: Card(
                      color: Colors.white,
                      elevation: 2.0,
                      shadowColor: const Color(0x331F5DA8),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(20.0),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFB45309),
                                fontSize: 26.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8.0),
                            Text(
                              description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF66594A),
                                fontSize: 15.0,
                              ),
                            ),
                            const SizedBox(height: 28.0),
                            if (errorMessage != null) ...[
                              Container(
                                padding:
                                    const EdgeInsets.all(12.0),
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFFFFF0ED),
                                  borderRadius:
                                      BorderRadius.circular(10.0),
                                  border: Border.all(
                                    color: const Color(
                                      0xFFE8B4AA,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  errorMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF9B2C20),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16.0),
                            ],
                            ...fields,
                            const SizedBox(height: 24.0),
                            SizedBox(
                              height: 56.0,
                              child: ElevatedButton(
                                onPressed: onSubmit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFF1F5DA8),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(
                                      12.0,
                                    ),
                                  ),
                                ),
                                child: onSubmit == null
                                    ? const SizedBox.square(
                                        dimension: 22,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        submitLabel,
                                        style: const TextStyle(
                                          fontSize: 16.0,
                                          fontWeight:
                                              FontWeight.w600,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12.0),
                            if (onGuest != null)
                              TextButton.icon(
                                onPressed: onSubmit == null
                                    ? null
                                    : onGuest,
                                icon: const Icon(
                                  Icons.person_outline,
                                  size: 20,
                                ),
                                label: const Text(
                                  'Login as Guest',
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor:
                                      const Color(0xFF1F5DA8),
                                ),
                              ),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment:
                                  WrapCrossAlignment.center,
                              children: [
                                Text(
                                  switchPrompt,
                                  style: const TextStyle(
                                    color: Color(0xFF66594A),
                                  ),
                                ),
                                TextButton(
                                  onPressed: onSubmit == null
                                      ? null
                                      : onSwitch,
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
      prefixIcon: Icon(
        icon,
        color: const Color(0xFF1F5DA8),
      ),
      filled: true,
      fillColor: const Color(0xFFFFFBF5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: Color(0xFFE6D5BD),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: Color(0xFFE6D5BD),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.0),
        borderSide: const BorderSide(
          color: Color(0xFF1F5DA8),
          width: 2.0,
        ),
      ),
    );
  }
}