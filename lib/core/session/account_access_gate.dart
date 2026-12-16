import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'account_role.dart';

/// Keeps a session blocked remotely from interacting with the application.
class AccountAccessGate extends StatefulWidget {
  const AccountAccessGate({
    required this.child,
    required this.onRoleChanged,
    super.key,
  });
  final VoidCallback onRoleChanged;
  final Widget child;

  @override
  State<AccountAccessGate> createState() => _AccountAccessGateState();
}

class _AccountAccessGateState extends State<AccountAccessGate> {
  late final StreamSubscription<User?> _session;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profile;
  bool _blocked = false;
  String? _role;

  @override
  void initState() {
    super.initState();
    _session = FirebaseAuth.instance.authStateChanges().listen((user) {
      unawaited(_profile?.cancel());
      _profile = null;
      _update(false);
      _role = null;
      if (user == null) return;
      _profile = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .listen(
            (profile) {
              if (FirebaseAuth.instance.currentUser?.uid == user.uid) {
                _update(profile.data()?['blocked'] == true);
                final next = effectiveRole(profile.data());
                if (_role != next) {
                  final wasAdmin = _role == 'admin';
                  _role = next;
                  if (wasAdmin || next == 'admin') widget.onRoleChanged();
                }
              }
            },
            onError: (Object _) {
              // Security Rules enforce access independently of this listener.
            },
          );
    });
  }

  void _update(bool blocked) {
    if (mounted && _blocked != blocked) setState(() => _blocked = blocked);
  }

  @override
  void dispose() {
    unawaited(_session.cancel());
    unawaited(_profile?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        excluding: _blocked,
        child: ExcludeFocus(excluding: _blocked, child: widget.child),
      ),
      if (_blocked) ...[
        const ModalBarrier(dismissible: false, color: Colors.black87),
        Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Tu acceso a EventPass está bloqueado.'),
                  TextButton(
                    onPressed: FirebaseAuth.instance.signOut,
                    child: const Text('Cerrar sesión'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
