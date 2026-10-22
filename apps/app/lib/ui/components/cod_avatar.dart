import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// Status-colour pairs used for customer initials (the prototype picks one per customer).
enum CodAvatarTone { confirmed, toValidate, preparing, shipped, paid, unreachable, postponed, duplicate }

/// [tiny] (18 px) marks the sender line above AI messages.
enum CodAvatarSize { tiny, small, medium, large }

enum _AvatarKind { customer, ai, seller, neutral }

/// Round avatar: customer initials, the AI (ring-bubble symbol on `ai`) or the seller.
class CodAvatar extends StatelessWidget {
  const CodAvatar({
    super.key,
    required String this.initials,
    required CodAvatarTone this.tone,
    this.size = CodAvatarSize.medium,
    this.whatsapp = false,
  }) : _kind = _AvatarKind.customer;

  const CodAvatar.ai({super.key, this.size = CodAvatarSize.medium})
      : _kind = _AvatarKind.ai,
        initials = null,
        tone = null,
        whatsapp = false;

  const CodAvatar.seller({super.key, required String this.initials, this.size = CodAvatarSize.medium})
      : _kind = _AvatarKind.seller,
        tone = null,
        whatsapp = false;

  /// A test customer (sandbox): sunken background, muted initials.
  const CodAvatar.neutral({super.key, required String this.initials, this.size = CodAvatarSize.medium})
      : _kind = _AvatarKind.neutral,
        tone = null,
        whatsapp = false;

  final String? initials;
  final CodAvatarTone? tone;
  final CodAvatarSize size;

  /// Green WhatsApp marker at the bottom end.
  final bool whatsapp;
  final _AvatarKind _kind;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final (double d, double font) = switch (size) {
      CodAvatarSize.tiny => (CodSize.avatarTiny, 10),
      CodAvatarSize.small => (CodSize.avatarSm, 12),
      CodAvatarSize.medium => (CodSize.avatarMd, 14),
      CodAvatarSize.large => (CodSize.avatarLg, 20),
    };
    final (Color bg, Color fg) = switch (_kind) {
      _AvatarKind.ai => (c.ai, c.onAi),
      _AvatarKind.seller => (c.brandPrimary, c.onBrandPrimary),
      _AvatarKind.neutral => (c.surfaceSunken, c.textMuted),
      _AvatarKind.customer => _toneColors(c, tone!),
    };
    return SizedBox.square(
      dimension: d,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: _kind == _AvatarKind.ai
                ? CodIcon(CodIcons.ai, size: size == CodAvatarSize.tiny ? 12 : d * 0.55, color: fg)
                : Text(initials!.toUpperCase(), style: CodText.label.copyWith(fontSize: font, height: 1, color: fg)),
          ),
          if (whatsapp)
            PositionedDirectional(
              end: -1,
              bottom: -1,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: c.whatsapp,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static (Color, Color) _toneColors(CodColors c, CodAvatarTone t) => switch (t) {
        CodAvatarTone.confirmed => (c.statusConfirmedSoft, c.statusConfirmed),
        CodAvatarTone.toValidate => (c.statusToValidateSoft, c.statusToValidate),
        CodAvatarTone.preparing => (c.statusPreparingSoft, c.statusPreparing),
        CodAvatarTone.shipped => (c.statusShippedSoft, c.statusShipped),
        CodAvatarTone.paid => (c.statusPaidSoft, c.statusPaid),
        CodAvatarTone.unreachable => (c.statusUnreachableSoft, c.statusUnreachable),
        CodAvatarTone.postponed => (c.statusPostponedSoft, c.statusPostponed),
        CodAvatarTone.duplicate => (c.statusDuplicateSoft, c.statusDuplicate),
      };
}
