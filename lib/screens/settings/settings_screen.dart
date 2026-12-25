import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/l10n/app_strings.dart';
import '../../providers/locale_provider.dart';
import '../../providers/api_key_provider.dart';
import '../../providers/theme_provider.dart';
import '../../main.dart';
import 'api_setup_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String localeDisplayName(AppLocale locale) {
    return switch (locale) {
      AppLocale.en => 'English',
      AppLocale.ko => '한국어',
      AppLocale.zh => '中文',
      AppLocale.ru => 'Русский',
      AppLocale.es => 'Español',
      AppLocale.ja => '日本語',
    };
  }

  String themeModeName(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => tr('theme_light'),
      ThemeMode.dark => tr('theme_dark'),
      _ => tr('theme_system'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeProvider);
    final hasEmbeddingKey = (ref.watch(embeddingKeyProvider) ?? '').isNotEmpty;
    final hasLlmKey =
        (ref.watch(llmKeyProvider) ?? '').isNotEmpty ||
        (ref.watch(anthropicKeyProvider) ?? '').isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: Text(tr('settings'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          // ─── General ───
          _SectionHeader(title: tr('general')),

          ListTile(
            leading: const Icon(Icons.language),
            title: Text(tr('language')),
            subtitle: Text(localeDisplayName(locale)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLanguagePicker(context, ref, locale),
          ),

          // ─── Appearance ───
          const Divider(),
          _SectionHeader(title: tr('appearance')),

          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(tr('theme_mode')),
            subtitle: Text(themeModeName(themeMode)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showThemePicker(context, ref, themeMode),
          ),

          const Divider(),

          // ─── API ───
          _SectionHeader(title: tr('api_settings')),

          ListTile(
            leading: const Icon(Icons.data_array),
            title: Text(tr('embedding_api_setup')),
            subtitle: Text(
              hasEmbeddingKey ? tr('configured') : tr('not_set_optional'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    const ApiSetupScreen(type: ApiSetupType.embedding),
              ),
            ),
          ),

          ListTile(
            leading: const Icon(Icons.chat),
            title: Text(tr('llm_api_setup')),
            subtitle: Text(
              hasLlmKey ? tr('configured') : tr('not_set_optional'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ApiSetupScreen(type: ApiSetupType.llm),
              ),
            ),
          ),

          const Divider(),

          // ─── About ───
          _SectionHeader(title: tr('about')),

          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(tr('version')),
            subtitle: const Text('1.4.2'),
          ),

          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('GitHub'),
            subtitle: const Text('github.com/sanglimsoft-oss'),
            onTap: () => launchUrl(
              Uri.parse('https://github.com/sanglimsoft-oss'),
              mode: LaunchMode.externalApplication,
            ),
          ),

          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(tr('privacy_policy')),
            onTap: () => launchUrl(
              Uri.parse('https://opensource.sanglimsoft.com/dblinker/privacy'),
              mode: LaunchMode.externalApplication,
            ),
          ),

          ListTile(
            leading: const Icon(Icons.article_outlined),
            title: Text(
              MaterialLocalizations.of(context).viewLicensesButtonLabel,
            ),
            onTap: () =>
                showLicensePage(context: context, applicationName: 'DB Linker'),
          ),

          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(tr('terms_disclaimer')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showTermsDialog(context, locale),
          ),

          ListTile(
            leading: const Icon(Icons.help_outline),
            title: Text(tr('show_onboarding')),
            onTap: () {
              Hive.box('settings').put('onboarding_complete', false);
              ref.read(onboardingCompleteProvider.notifier).state = false;
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
    );
  }

  void _showThemePicker(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('theme_mode')),
        children: ThemeMode.values.map((mode) {
          final name = switch (mode) {
            ThemeMode.light => tr('theme_light'),
            ThemeMode.dark => tr('theme_dark'),
            _ => tr('theme_system'),
          };
          final icon = switch (mode) {
            ThemeMode.light => Icons.light_mode,
            ThemeMode.dark => Icons.dark_mode,
            _ => Icons.brightness_auto,
          };
          return ListTile(
            leading: Icon(
              current == mode
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Row(
              children: [
                Icon(icon, size: 18),
                const SizedBox(width: 8),
                Text(name),
              ],
            ),
            onTap: () {
              ref.read(themeProvider.notifier).setMode(mode);
              Navigator.pop(ctx);
            },
          );
        }).toList(),
      ),
    );
  }

  void _showTermsDialog(BuildContext context, AppLocale locale) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('terms_disclaimer')),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TermsSection(
                title: tr('terms_no_collection_title'),
                body: tr('terms_no_collection_body'),
              ),
              const SizedBox(height: 16),
              _TermsSection(
                title: tr('terms_user_responsibility_title'),
                body: tr('terms_user_responsibility_body'),
              ),
              const SizedBox(height: 16),
              _TermsSection(
                title: tr('terms_security_title'),
                body: tr('terms_security_body'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(tr('close')),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(
    BuildContext context,
    WidgetRef ref,
    AppLocale current,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(tr('language')),
        children: AppLocale.values.map((loc) {
          return ListTile(
            leading: Icon(
              current == loc
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: Text(localeDisplayName(loc)),
            onTap: () {
              ref.read(localeProvider.notifier).setLocale(loc);
              Navigator.pop(ctx);
            },
          );
        }).toList(),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _TermsSection extends StatelessWidget {
  final String title;
  final String body;
  const _TermsSection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(body, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}
