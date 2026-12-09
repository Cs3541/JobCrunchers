part of 'login.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    required this.auth,
  });

  final AuthModel auth;

  @override
  State<SignupScreen> createState() =>
      _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = _AuthForm();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _form.dispose();

    super.dispose();
  }

  Future<void> _create() async {
    if (_form.busy) return;

    FocusScope.of(context).unfocus();

    setState(_form.start);

    try {
      final name = await widget.auth.signUp(
        username: _name.text,
        email: _email.text,
        password: _password.text,
        answers: _form.answers,
      );

      if (mounted) {
        Navigator.pop(context, name);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _form.showError(e);
          _form.busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_form.busy,
      child: AuthScreenLayout(
        scroll: _form.scroll,
        title: 'Create your account',
        description: 'Set up your profile on this device.',
        errorMessage: _form.error,
        fields: [
          _form.field(
            _name,
            'Username',
            Icons.person_outline,
            hint: AutofillHints.newUsername,
          ),
          const SizedBox(height: 16),
          _form.field(
            _email,
            'Email',
            Icons.email_outlined,
            hint: AutofillHints.email,
          ),
          const SizedBox(height: 16),
          _form.field(
            _password,
            'Password',
            Icons.lock_outline,
            hint: AutofillHints.newPassword,
            secret: true,
          ),
          const SizedBox(height: 6),
          const Text(
            'Use at least 8 characters.',
            style: TextStyle(
              color: Color(0xFF66594A),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Security questions',
            style: TextStyle(
              color: Color(0xFFB45309),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'You’ll answer these each time you sign in.',
            style: TextStyle(
              color: Color(0xFF66594A),
            ),
          ),
          const SizedBox(height: 16),
          ..._form.questions(_create),
        ],
        submitLabel: 'Sign up',
        onSubmit: _form.busy ? null : _create,
        switchPrompt: 'Already have an account?',
        switchLabel: 'Login',
        onSwitch: () => Navigator.pop(context),
      ),
    );
  }
}