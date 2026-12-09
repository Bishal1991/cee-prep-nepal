import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app.dart';
import '../../core/config.dart';
import '../../core/repository.dart';

Future<void> showAuthDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _AuthDialog(),
  );
}

class _AuthDialog extends ConsumerStatefulWidget {
  const _AuthDialog();

  @override
  ConsumerState<_AuthDialog> createState() => _AuthDialogState();
}

class _AuthDialogState extends ConsumerState<_AuthDialog> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _submitting = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
      _info = null;
    });

    try {
      final auth = Supabase.instance.client.auth;
      if (_isSignUp) {
        final res = await auth.signUp(email: email, password: password);
        if (!mounted) return;
        if (res.session == null) {
          setState(() {
            _submitting = false;
            _info = 'Account created! Check your email to confirm, then sign in.';
          });
          return;
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }

      await ref.read(ceeRepositoryProvider).syncFromSupabase();
      ref.read(roiRefreshTickProvider.notifier).state++;
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed in! Your CEE progress is synced.')),
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Authentication failed: $e';
      });
    }
  }

  Future<void> _signOut() async {
    setState(() => _submitting = true);
    try {
      await Supabase.instance.client.auth.signOut();
      ref.read(roiRefreshTickProvider.notifier).state++;
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out. Local progress remains saved on this device.')),
      );
    } catch (_) {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AppConfig.isSupabaseConfigured
        ? Supabase.instance.client.auth.currentUser
        : null;

    if (user != null) {
      return AlertDialog(
        title: const Text('Your CEE Account'),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.primarySoft,
                    child: Icon(Icons.person_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.email ?? 'Signed-in Student',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const Text(
                          'Cloud sync active • Attempts & flags backed up',
                          style: TextStyle(fontSize: 12, color: AppColors.success),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            onPressed: _submitting ? null : _signOut,
            icon: const Icon(Icons.logout_rounded, size: 16),
            label: const Text('Sign Out'),
          ),
        ],
      );
    }

    return AlertDialog(
      title: Text(_isSignUp ? 'Create Free Account' : 'Sign In to Sync Progress'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your progress is always saved on this device. Sign in to back up attempts across devices and submit question fixes.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordCtrl,
              obscureText: true,
              onSubmitted: (_) => _submitting ? null : _submit(),
              decoration: const InputDecoration(
                labelText: 'Password (min 6 chars)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
            ],
            if (_info != null) ...[
              const SizedBox(height: 10),
              Text(_info!, style: const TextStyle(color: AppColors.success, fontSize: 12.5)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting
              ? null
              : () => setState(() {
                    _isSignUp = !_isSignUp;
                    _error = null;
                    _info = null;
                  }),
          child: Text(_isSignUp ? 'Already have an account? Sign In' : 'Need an account? Sign Up'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(_isSignUp ? 'Create Account' : 'Sign In'),
        ),
      ],
    );
  }
}
