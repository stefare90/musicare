import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/features/onboarding/presentation/widgets/onboarding_bottom_action_button.dart';
import 'package:music_are/features/onboarding/presentation/widgets/onboarding_step_scaffold.dart';
import 'package:music_are/features/plugin/discovery/presentation/widgets/plugin_discovery_widget.dart';
import 'package:music_are/features/plugin/management/presentation/cubit/plugin_manager_cubit.dart';
import 'package:music_are/features/plugin/shared/presentation/cubit/plugin_session_cubit.dart';
import 'package:music_are/features/plugin/shared/data/models/plugin_type.dart';

class WelcomeLyricsPage extends StatelessWidget {
  final VoidCallback onFinishTap;

  const WelcomeLyricsPage({super.key, required this.onFinishTap});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PluginSessionCubit, PluginSessionState>(
      builder: (context, state) {
        final plugin = state.stateOf(PluginType.lyrics);

        return OnboardingStepScaffold(
          key: const PageStorageKey('lyrics_step_page'),
          title: context.l10n.onboardingStepLyrics,
          subtitle: context.l10n.onboardingStepLyricsSubtitle,
          icon: Icons.lyrics_outlined,
          bottomAction: OnboardingBottomActionButton(
            label: context.l10n.finishSetup,
            icon: Icons.check_rounded,
            onPressed: onFinishTap,
          ),
          child: PluginDiscoveryWidget(
            key: const ValueKey('lyrics_discovery'),
            pluginType: PluginType.lyrics,
            installed: plugin.manifest,
            onSelected: (manifest) => context.read<PluginManagerCubit>().change(
              PluginType.lyrics,
              manifest,
            ),
          ),
        );
      },
    );
  }
}
