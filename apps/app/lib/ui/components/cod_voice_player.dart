import 'package:flutter/material.dart';

import '../../core/bidi.dart';
import '../../core/deterministic.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_auto_text.dart';
import 'cod_icon.dart';
import 'cod_pressable.dart';

/// Voice note of a customer (`VoicePlayer`): play button, waveform, duration, and the transcription with its translation.
/// Playback is simulated: the first 15 of 26 bars light up while it « plays ».
class CodVoicePlayer extends StatelessWidget {
  const CodVoicePlayer({
    super.key,
    required this.durationLabel,
    required this.seed,
    required this.playing,
    required this.onTogglePlay,
    required this.transcript,
    required this.translation,
    required this.transcriptOpen,
    required this.onToggleTranscript,
  });

  /// `0:12`
  final String durationLabel;

  /// Number drawn from the message id: each note has its own waveform.
  final int seed;
  final bool playing;
  final VoidCallback onTogglePlay;
  final String transcript;
  final String? translation;
  final bool transcriptOpen;
  final VoidCallback onToggleTranscript;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 236),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              CodPressable(
                onTap: onTogglePlay,
                borderRadius: BorderRadius.circular(CodSpace.radiusFull),
                semanticLabel: playing ? l.voicePause : l.voicePlay,
                builder: (context, state) => ExcludeSemantics(
                  child: Container(
                    width: CodSize.touchTarget,
                    height: CodSize.touchTarget,
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.border),
                    ),
                    child: Center(child: CodIcon(playing ? CodIcons.pause : CodIcons.play, color: c.text)),
                  ),
                ),
              ),
              const SizedBox(width: CodSpace.space2),
              Expanded(
                child: _Waveform(seed: seed, playing: playing),
              ),
              const SizedBox(width: CodSpace.space2),
              Text(
                context.ltr(durationLabel),
                style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: CodSpace.space2),
          CodPressable(
            onTap: onToggleTranscript,
            borderRadius: BorderRadius.circular(CodSpace.radiusSm),
            semanticLabel: transcriptOpen ? l.transcriptHide : l.transcriptShow,
            scaleOnPress: false,
            builder: (context, state) => ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: CodSpace.space1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CodIcon(CodIcons.doc, size: CodSize.iconSm, color: c.textMuted),
                      const SizedBox(width: CodSpace.space1),
                      Flexible(
                        child: Text(
                          transcriptOpen ? l.transcriptHide : l.transcriptShow,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CodText.labelSm.copyWith(letterSpacing: 0, color: c.textMuted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (transcriptOpen) ...[
            const SizedBox(height: CodSpace.space2),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: CodSpace.space2),
              decoration: BoxDecoration(
                color: c.surface,
                border: Border.all(color: c.border),
                borderRadius: BorderRadius.circular(CodSpace.radiusMd),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  CodAutoText(
                    transcript,
                    style: CodText.body.copyWith(color: c.text, height: 22 / 15),
                  ),
                  if (translation != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      translation!,
                      style: CodText.bodySm.copyWith(color: c.textMuted, height: 18 / 13),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Waveform extends StatelessWidget {
  const _Waveform({required this.seed, required this.playing});

  final int seed;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return ExcludeSemantics(
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            for (var i = 0; i < 26; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Container(
                width: 3,
                height: (6 + rnd(seed * 31 + i) * 20).roundToDouble(),
                decoration: BoxDecoration(
                  color: playing && i < 15 ? c.ai : c.textMuted.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
