import 'package:flutter/material.dart';

import '../models/job_seeker_profile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profileStore,
    required this.isDarkMode,
  });

  final JobSeekerProfileStore profileStore;
  final ValueNotifier<bool> isDarkMode;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _roleController;
  late final TextEditingController _locationController;
  late final TextEditingController _experienceController;
  late final TextEditingController _salaryController;
  late final TextEditingController _skillsController;
  late final TextEditingController _summaryController;

  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profileStore.profile;
    _nameController = TextEditingController(text: profile.fullName);
    _emailController = TextEditingController(text: profile.email);
    _roleController = TextEditingController(text: profile.targetRole);
    _locationController = TextEditingController(
      text: profile.preferredLocation,
    );
    _experienceController = TextEditingController(text: profile.experience);
    _salaryController = TextEditingController(
      text: profile.salaryExpectation,
    );
    _skillsController = TextEditingController(text: profile.skills);
    _summaryController = TextEditingController(text: profile.summary);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _roleController.dispose();
    _locationController.dispose();
    _experienceController.dispose();
    _salaryController.dispose();
    _skillsController.dispose();
    _summaryController.dispose();
    super.dispose();
  }

  void _loadSavedProfile() {
    final profile = widget.profileStore.profile;
    _nameController.text = profile.fullName;
    _emailController.text = profile.email;
    _roleController.text = profile.targetRole;
    _locationController.text = profile.preferredLocation;
    _experienceController.text = profile.experience;
    _salaryController.text = profile.salaryExpectation;
    _skillsController.text = profile.skills;
    _summaryController.text = profile.summary;
  }

  void _startEditing() {
    _loadSavedProfile();
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    _loadSavedProfile();
    setState(() => _isEditing = false);
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    widget.profileStore.save(
      JobSeekerProfile(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        targetRole: _roleController.text.trim(),
        preferredLocation: _locationController.text.trim(),
        experience: _experienceController.text.trim(),
        salaryExpectation: _salaryController.text.trim(),
        skills: _skillsController.text.trim(),
        summary: _summaryController.text.trim(),
      ),
    );
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved.')),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (name.trim().isEmpty) {
      return '?';
    }
    return parts
        .take(2)
        .map((part) => part.substring(0, 1))
        .join()
        .toUpperCase();
  }

  Widget _buildEmptyProfile(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),
          CircleAvatar(
            radius: 42,
            backgroundColor: colors.primaryContainer,
            child: Icon(
              Icons.person_outline,
              size: 44,
              color: colors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Build your job-seeker profile',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your target role, location, experience, and skills.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _startEditing,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Create profile'),
          ),
          const SizedBox(height: 24),
          _buildDarkModeSetting(),
        ],
      ),
    );
  }

  Widget _buildDarkModeSetting() {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isDarkMode,
      builder: (context, isDarkMode, child) => Card(
        child: SwitchListTile(
          key: const Key('darkModeSwitch'),
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const Text('Dark mode'),
          subtitle: const Text('Use a dark theme throughout the app'),
          value: isDarkMode,
          onChanged: (enabled) => widget.isDarkMode.value = enabled,
        ),
      ),
    );
  }

  Widget _buildProfile(BuildContext context) {
    final profile = widget.profileStore.profile;
    if (profile.isEmpty) {
      return _buildEmptyProfile(context);
    }

    return ListView(
      key: const ValueKey('profile-summary'),
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: Text(
                    _initials(profile.fullName),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.fullName,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (profile.targetRole.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          profile.targetRole,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Job preferences',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Card(
          child: Column(
            children: [
              _ProfileInfoTile(
                icon: Icons.email_outlined,
                label: 'Email',
                value: profile.email,
              ),
              _ProfileInfoTile(
                icon: Icons.location_on_outlined,
                label: 'Preferred location',
                value: profile.preferredLocation,
              ),
              _ProfileInfoTile(
                icon: Icons.work_outline,
                label: 'Experience',
                value: profile.experience,
              ),
              _ProfileInfoTile(
                icon: Icons.payments_outlined,
                label: 'Salary expectation',
                value: profile.salaryExpectation,
              ),
            ],
          ),
        ),
        if (profile.skillList.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('Skills', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: profile.skillList
                .map((skill) => Chip(label: Text(skill)))
                .toList(),
          ),
        ],
        if (profile.summary.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text('About me', style: Theme.of(context).textTheme.titleLarge),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(profile.summary),
            ),
          ),
        ],
        const SizedBox(height: 20),
        _buildDarkModeSetting(),
      ],
    );
  }

  Widget _buildEditorSection({
    required BuildContext context,
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildEditor(BuildContext context) {
    const fieldGap = SizedBox(height: 14);
    const fieldBorder = OutlineInputBorder();

    return Form(
      key: _formKey,
      child: ListView(
        key: const ValueKey('profile-editor'),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Create your job-seeker profile',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Add a few details to help tailor your job search.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 20),
          _buildEditorSection(
            context: context,
            title: 'Personal details',
            icon: Icons.person_outline,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.badge_outlined),
                  border: fieldBorder,
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your name.'
                    : null,
              ),
              fieldGap,
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: fieldBorder,
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isNotEmpty &&
                      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildEditorSection(
            context: context,
            title: 'Job preferences',
            icon: Icons.work_outline,
            children: [
              TextFormField(
                controller: _roleController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Target job title',
                  prefixIcon: Icon(Icons.work_outline),
                  border: fieldBorder,
                ),
              ),
              fieldGap,
              TextFormField(
                controller: _locationController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Preferred location',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  border: fieldBorder,
                ),
              ),
              fieldGap,
              TextFormField(
                controller: _experienceController,
                decoration: const InputDecoration(
                  labelText: 'Experience',
                  hintText: 'For example, 3 years',
                  prefixIcon: Icon(Icons.timeline),
                  border: fieldBorder,
                ),
              ),
              fieldGap,
              TextFormField(
                controller: _salaryController,
                decoration: const InputDecoration(
                  labelText: 'Salary expectation',
                  hintText: 'For example, \$70k-\$85k',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: fieldBorder,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildEditorSection(
            context: context,
            title: 'Skills and introduction',
            icon: Icons.auto_awesome_outlined,
            children: [
              TextFormField(
                controller: _skillsController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Skills',
                  hintText: 'Separate skills with commas',
                  prefixIcon: Icon(Icons.sell_outlined),
                  border: fieldBorder,
                ),
              ),
              fieldGap,
              TextFormField(
                controller: _summaryController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'About me',
                  hintText: 'A short introduction for employers',
                  alignLabelWithHint: true,
                  border: fieldBorder,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _cancelEditing,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saveProfile,
                  icon: const Icon(Icons.check),
                  label: const Text('Save profile'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (!_isEditing && !widget.profileStore.profile.isEmpty)
            IconButton(
              tooltip: 'Edit profile',
              onPressed: _startEditing,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _isEditing ? _buildEditor(context) : _buildProfile(context),
      ),
    );
  }
}

class _ProfileInfoTile extends StatelessWidget {
  const _ProfileInfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value.isEmpty ? 'Not added' : value),
    );
  }
}
