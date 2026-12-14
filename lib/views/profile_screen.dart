import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/auth_model.dart';
import '../models/job_seeker_profile.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profileStore,
    required this.auth,
    required this.onToggleDarkMode,
  });

  final JobSeekerProfileStore profileStore;
  final AuthModel auth;
  final VoidCallback onToggleDarkMode;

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
  bool _isUploadingImage = false;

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
    _salaryController = TextEditingController(text: profile.salaryExpectation);
    _skillsController = TextEditingController(text: profile.skills);
    _summaryController = TextEditingController(text: profile.summary);
    widget.profileStore.addListener(_profileChanged);
  }

  void _profileChanged() {
    if (!mounted) return;
    if (!_isEditing) _loadSavedProfile();
    setState(() {});
  }

  @override
  void dispose() {
    widget.profileStore.removeListener(_profileChanged);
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

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      await widget.profileStore.save(
        JobSeekerProfile(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          targetRole: _roleController.text.trim(),
          preferredLocation: _locationController.text.trim(),
          experience: _experienceController.text.trim(),
          salaryExpectation: _salaryController.text.trim(),
          skills: _skillsController.text.trim(),
          summary: _summaryController.text.trim(),
          profileImageBase64: widget.profileStore.profile.profileImageBase64,
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save profile: $error')),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile saved.')));
  }

  Future<void> _pickProfileImage() async {
    if (_isUploadingImage) return;
    try {
      final selected = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 65,
      );
      if (selected == null || !mounted) return;

      setState(() => _isUploadingImage = true);
      await widget.profileStore.uploadProfileImage(File(selected.path));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile image saved.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not upload profile image: $error')),
        );
      }
    } finally {
      if (mounted && _isUploadingImage) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = TextEditingController();
    final newPassword = TextEditingController();
    final confirmPassword = TextEditingController();
    final answers = AuthModel.questions
        .map((_) => TextEditingController())
        .toList();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var isSaving = false;
        String? errorMessage;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            title: const Text('Change password'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: currentPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Current password',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'New password',
                        helperText: 'Use at least 8 characters.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Confirm new password',
                      ),
                    ),
                    const SizedBox(height: 20),
                    for (
                      var index = 0;
                      index < AuthModel.questions.length;
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(height: 12),
                      Text(AuthModel.questions[index]),
                      TextField(
                        controller: answers[index],
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Answer ${index + 1}',
                        ),
                      ),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (newPassword.text != confirmPassword.text) {
                          setDialogState(
                            () => errorMessage =
                                'The new passwords do not match.',
                          );
                          return;
                        }

                        setDialogState(() {
                          isSaving = true;
                          errorMessage = null;
                        });
                        try {
                          await widget.auth.changePassword(
                            currentPassword: currentPassword.text,
                            newPassword: newPassword.text,
                            answers: answers
                                .map((controller) => controller.text)
                                .toList(),
                          );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Password changed.'),
                              ),
                            );
                          }
                        } catch (error) {
                          if (dialogContext.mounted) {
                            setDialogState(() => errorMessage = '$error');
                          }
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Change password'),
              ),
            ],
          ),
        );
      },
    );

    currentPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    for (final answer in answers) {
      answer.dispose();
    }
  }

  ImageProvider? _profileImage(String encodedImage) {
    try {
      return MemoryImage(base64Decode(encodedImage));
    } on FormatException {
      return null;
    }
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

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _startEditing,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Create profile'),
            ),
          ],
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
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
                CircleAvatar(
                  radius: 56,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  backgroundImage: profile.profileImageBase64.isEmpty
                      ? null
                      : _profileImage(profile.profileImageBase64),
                  child: profile.profileImageBase64.isEmpty
                      ? Text(
                          _initials(profile.fullName),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                                fontWeight: FontWeight.bold,
                              ),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  profile.fullName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (profile.targetRole.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    profile.targetRole,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Job preferences', style: Theme.of(context).textTheme.titleLarge),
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
      ],
    );
  }

  Widget _buildEditor(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        key: const ValueKey('profile-editor'),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Tell employers what you are looking for.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Full name',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Enter your name.'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final email = value?.trim() ?? '';
              if (email.isNotEmpty &&
                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
                return 'Enter a valid email address.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _roleController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Target job title',
              prefixIcon: Icon(Icons.work_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _locationController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Preferred location',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _experienceController,
            decoration: const InputDecoration(
              labelText: 'Experience',
              hintText: 'For example, 3 years',
              prefixIcon: Icon(Icons.timeline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _salaryController,
            keyboardType: TextInputType.text,
            decoration: const InputDecoration(
              labelText: 'Salary expectation',
              hintText: 'For example, \$70k-\$85k',
              prefixIcon: Icon(Icons.payments_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _skillsController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Skills',
              hintText: 'Separate skills with commas',
              prefixIcon: Icon(Icons.auto_awesome_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _summaryController,
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'About me',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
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
                child: FilledButton(
                  onPressed: _saveProfile,
                  child: const Text('Save profile'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loadError = widget.profileStore.loadError;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (widget.auth.canChangePassword)
            IconButton(
              tooltip: 'Change password',
              onPressed: _changePassword,
              icon: const Icon(Icons.lock_reset),
            ),
          IconButton(
            tooltip: 'Change profile image',
            onPressed: _isUploadingImage ? null : _pickProfileImage,
            icon: _isUploadingImage
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_a_photo_outlined),
          ),
          if (!_isEditing && !widget.profileStore.profile.isEmpty)
            IconButton(
              tooltip: 'Edit profile',
              onPressed: _startEditing,
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            tooltip: Theme.of(context).brightness == Brightness.dark
                ? 'Switch to light mode'
                : 'Switch to dark mode',
            onPressed: widget.onToggleDarkMode,
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (loadError != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Text(
                'Could not load cloud profile: $loadError',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _isEditing
                  ? _buildEditor(context)
                  : _buildProfile(context),
            ),
          ),
        ],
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
