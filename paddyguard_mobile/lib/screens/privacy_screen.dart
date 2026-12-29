import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_links.dart';
import '../core/theme.dart';
import '../data/history_repository.dart';
import '../l10n/generated/app_localizations.dart';
import '../widgets/ui.dart';

/// Privacy and terms of use, in the farmer's language and available
/// offline. The full policy is on the web (link at the bottom).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  Future<void> _deleteHistory(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final ok = await showPgConfirm(
      context,
      icon: Icons.delete_outline_rounded,
      title: t.deleteHistoryTitle,
      body: t.deleteHistoryBody,
      cancel: t.cancel,
      confirm: t.deleteAction,
    );
    if (!ok || !context.mounted) return;
    await context.read<HistoryRepository>().deleteAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.deleteHistoryDone)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return StatusBarStyle(
      dark: false,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              TopBar(
                title: t.privacyTitle,
                onBack: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    Text(t.privacyIntro,
                        style: const TextStyle(fontSize: 16, height: 1.5)),
                    SectionHeading(t.privacyOnPhoneTitle),
                    BulletList([
                      t.privacyOnPhone1,
                      t.privacyOnPhone2,
                      t.privacyOnPhone3,
                    ]),
                    SectionHeading(t.privacyInternetTitle),
                    BulletList([
                      t.privacyInternet1,
                      t.privacyInternet2,
                    ]),
                    SectionHeading(t.termsTitle),
                    BulletList([t.terms1, t.terms2, t.terms3]),
                    const SizedBox(height: 24),
                    PgButton(
                      t.readFullPolicy,
                      kind: BtnKind.outline,
                      icon: Icons.open_in_new_rounded,
                      onPressed: () => launchUrl(
                        Uri.parse(AppLinks.privacyPolicy),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                    const SizedBox(height: 10),
                    PgButton(
                      t.deleteHistoryTitle,
                      kind: BtnKind.light,
                      icon: Icons.delete_outline_rounded,
                      onPressed: () => _deleteHistory(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
