import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_constants.dart';
import '../providers/providers.dart';

/// Returns `true` when the user is already signed in.
///
/// Otherwise shows a "login required" dialog. If the user chooses to sign in,
/// they are sent to the login page with a `redirect` back to the current page,
/// so they can finish the action after signing in.
Future<bool> ensureLoggedIn(
  BuildContext context,
  WidgetRef ref, {
  String message = 'Please sign in to continue.',
}) async {
  if (ref.read(authStateProvider).valueOrNull != null) return true;

  final from = GoRouterState.of(context).uri.toString();
  final signIn = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 20),
          SizedBox(width: 8),
          Text('Login required'),
        ],
      ),
      content: Text(message, style: const TextStyle(fontSize: 14, height: 1.5)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Keep browsing',
              style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Sign In'),
        ),
      ],
    ),
  );

  if (signIn == true && context.mounted) {
    context.go('${AppRoutes.login}?redirect=${Uri.encodeComponent(from)}');
  }
  return false;
}
