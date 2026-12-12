import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kanaru_ui/kanaru_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../state/playback_providers.dart';
import '../state/playback_settings_providers.dart';

/// Desktop volume: mute button and an 84 dp slider. The value is the
/// persisted setting (0-100); changes go through the controller. The scroll
/// wheel over the control changes it in steps of [scrollStep].
class VolumeControl extends ConsumerStatefulWidget {
  const VolumeControl({super.key});

  static const double sliderWidth = 84;

  /// Volume points per scroll notch.
  static const int scrollStep = 5;

  @override
  ConsumerState<VolumeControl> createState() => _VolumeControlState();
}

class _VolumeControlState extends ConsumerState<VolumeControl> {
  void _set(int volume) => ref.read(playerControllerProvider).setVolume(volume);

  /// Scrolling up raises the volume. Muted, it continues from the level
  /// before the mute (the controller knows it).
  void _onScroll(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final step = event.scrollDelta.dy < 0
        ? VolumeControl.scrollStep
        : -VolumeControl.scrollStep;
    ref.read(playerControllerProvider).changeVolumeBy(step);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final volume = ref.watch(volumeSettingProvider);
    final muted = volume == 0;
    final before = ref.watch(volumeBeforeMuteSettingProvider);
    return Listener(
      onPointerSignal: _onScroll,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KIconButton(
            icon: muted ? KIcons.volumeOff : KIcons.volume,
            tooltip: muted ? l10n.playbackUnmute : l10n.playbackMute,
            onPressed: () => ref.read(playerControllerProvider).toggleMute(),
          ),
          SizedBox(
            width: VolumeControl.sliderWidth,
            child: KSlider(
              value: volume.toDouble(),
              max: 100,
              density: KSliderDensity.compact,
              // The outer listener owns the wheel (it also covers the mute
              // button and unmutes from the level before the mute).
              wheel: false,
              // A click here must not take the arrow keys from the player.
              focusOnClick: false,
              stepFrom: muted ? before?.toDouble() : null,
              keyStep: 5,
              semanticLabel: l10n.playbackVolume,
              valueToText: (v) => '${v.round()}%',
              onChanged: (v) => _set(v.round()),
            ),
          ),
        ],
      ),
    );
  }
}
