import 'package:flutter/material.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_sizes.dart';

// ─── Page 1: Welcome ───

class WelcomePage extends StatelessWidget {
  final ThemeData theme;
  const WelcomePage({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/images/app_logo.png', width: 170, height: 170),
          const SizedBox(height: 16),
          Text(
            'DB Linker',
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            tr('welcome_subtitle'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FeatureChip(
                icon: Icons.cloud,
                label: 'Supabase',
                color: const Color(0xFF34D399),
                theme: theme,
              ),
              const SizedBox(width: 12),
              _FeatureChip(
                icon: Icons.hub,
                label: 'Pinecone',
                color: Colors.blueGrey,
                theme: theme,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Page 2: Terms ───

class TermsPage extends StatelessWidget {
  final ThemeData theme;
  final bool agreed;
  final ValueChanged<bool> onChanged;

  const TermsPage({
    super.key,
    required this.theme,
    required this.agreed,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(
            Icons.shield_outlined,
            size: 40,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            tr('terms_of_use'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.3,
              ),
              borderRadius: BorderRadius.circular(AppSizes.corner12),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TermsItem(
                  icon: Icons.smartphone,
                  title: tr('terms_local_title'),
                  desc: tr('terms_local_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.dns_outlined,
                  title: tr('terms_no_server_title'),
                  desc: tr('terms_no_server_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.lock_outline,
                  title: tr('terms_security_resp_title'),
                  desc: tr('terms_security_resp_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.cloud_outlined,
                  title: tr('terms_external_api_title'),
                  desc: tr('terms_external_api_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.psychology_outlined,
                  title: tr('terms_ai_data_title'),
                  desc: tr('terms_ai_data_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.warning_amber_outlined,
                  title: tr('terms_disclaimer_title'),
                  desc: tr('terms_disclaimer_desc'),
                  theme: theme,
                ),
                const SizedBox(height: 14),
                _TermsItem(
                  icon: Icons.shield_outlined,
                  title: tr('terms_privacy_title'),
                  desc: tr('terms_privacy_desc'),
                  theme: theme,
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          InkWell(
            onTap: () => onChanged(!agreed),
            borderRadius: BorderRadius.circular(AppSizes.corner12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: agreed
                    ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3)
                    : null,
                borderRadius: BorderRadius.circular(AppSizes.corner12),
                border: Border.all(
                  color: agreed
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    agreed ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: agreed
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tr('terms_agree'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: agreed
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Page 3: How it works ───

class HowItWorksPage extends StatelessWidget {
  final ThemeData theme;
  const HowItWorksPage({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            tr('how_it_works'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('how_it_works_sub'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          const SizedBox(height: 32),
          _StepCard(
            step: '1',
            title: tr('step1_title'),
            description: tr('step1_desc'),
            icon: Icons.add_link,
            theme: theme,
          ),
          const SizedBox(height: 12),
          Icon(
            Icons.arrow_downward,
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          _StepCard(
            step: '2',
            title: tr('step2_title'),
            description: tr('step2_desc'),
            icon: Icons.auto_awesome,
            theme: theme,
          ),
          const SizedBox(height: 12),
          Icon(
            Icons.arrow_downward,
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          _StepCard(
            step: '3',
            title: tr('step3_title'),
            description: tr('step3_desc'),
            icon: Icons.search,
            theme: theme,
          ),
        ],
      ),
    );
  }
}

// ─── Page 4: Supabase Guide ───

class SupabasePage extends StatelessWidget {
  final ThemeData theme;
  const SupabasePage({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(Icons.cloud, size: 40, color: const Color(0xFF34D399)),
          const SizedBox(height: 12),
          Text(
            'Supabase',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          _InfoCard(
            title: tr('supabase_credentials'),
            theme: theme,
            children: [
              _BulletItem(text: tr('supabase_cred1'), theme: theme),
              _BulletItem(text: tr('supabase_cred2'), theme: theme),
              _BulletItem(text: tr('supabase_cred3'), theme: theme),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: tr('supabase_auto'),
            theme: theme,
            children: [
              _IconBullet(
                icon: Icons.table_chart,
                text: tr('supabase_auto1'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.view_column,
                text: tr('supabase_auto2'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.functions,
                text: tr('supabase_auto3'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.vpn_key,
                text: tr('supabase_auto4'),
                theme: theme,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: tr('supabase_can_do'),
            theme: theme,
            children: [
              _IconBullet(
                icon: Icons.visibility,
                text: tr('supabase_do1'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.filter_list,
                text: tr('supabase_do2'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.sort,
                text: tr('supabase_do3'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.play_arrow,
                text: tr('supabase_do4'),
                theme: theme,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─── Page 5: Pinecone Guide ───

class PineconePage extends StatelessWidget {
  final ThemeData theme;
  const PineconePage({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Icon(Icons.hub, size: 40, color: Colors.blueGrey),
          const SizedBox(height: 12),
          Text(
            'Pinecone',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          _InfoCard(
            title: tr('pinecone_credentials'),
            theme: theme,
            children: [
              _BulletItem(text: tr('pinecone_cred1'), theme: theme),
              _BulletItem(text: tr('pinecone_cred2'), theme: theme),
              _BulletItem(text: tr('pinecone_cred3'), theme: theme),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: tr('pinecone_auto'),
            theme: theme,
            children: [
              _IconBullet(
                icon: Icons.straighten,
                text: tr('pinecone_auto1'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.folder,
                text: tr('pinecone_auto2'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.storage,
                text: tr('pinecone_auto3'),
                theme: theme,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoCard(
            title: tr('pinecone_search'),
            theme: theme,
            children: [
              _IconBullet(
                icon: Icons.data_array,
                text: tr('pinecone_search1'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.tune,
                text: tr('pinecone_search2'),
                theme: theme,
              ),
              _IconBullet(
                icon: Icons.search,
                text: tr('pinecone_search3'),
                theme: theme,
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

// ─── Shared Widgets ───

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final ThemeData theme;

  const _FeatureChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.corner20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: AppSizes.text14,
            ),
          ),
        ],
      ),
    );
  }
}

class _TermsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final ThemeData theme;

  const _TermsItem({
    required this.icon,
    required this.title,
    required this.desc,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  final String step;
  final String title;
  final String description;
  final IconData icon;
  final ThemeData theme;

  const _StepCard({
    required this.step,
    required this.title,
    required this.description,
    required this.icon,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(AppSizes.corner16),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              step,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
          Icon(icon, color: theme.colorScheme.primary, size: 24),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final ThemeData theme;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.theme,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppSizes.corner12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _BulletItem extends StatelessWidget {
  final String text;
  final ThemeData theme;
  const _BulletItem({required this.text, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

class _IconBullet extends StatelessWidget {
  final IconData icon;
  final String text;
  final ThemeData theme;
  const _IconBullet({
    required this.icon,
    required this.text,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
