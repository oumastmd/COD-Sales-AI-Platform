import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// Text field (`field` + `inp`): label above, help or error below, never a placeholder-only label.
/// Optional fixed prefix/suffix (« +212 », « DH ») like the prototype's `affix`; gold ring when focused.
class CodTextField extends StatefulWidget {
  const CodTextField({
    super.key,
    this.label,
    this.controller,
    this.initialValue,
    this.placeholder,
    this.help,
    this.error,
    this.prefix,
    this.prefixIcon,
    this.suffix,
    this.multiline = false,
    this.maxLength,
    this.enabled = true,
    this.height,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.semanticLabel,
  }) : assert(label != null || semanticLabel != null, 'A field needs a visible label or an accessible one');

  final String? label;
  final TextEditingController? controller;

  /// Starting text when no [controller] is given.
  final String? initialValue;
  final String? placeholder;
  final String? help;

  /// Says how to fix the value; replaces [help] and turns the field red.
  final String? error;
  final String? prefix;

  /// Icon in place of a text prefix (search fields).
  final CodIcons? prefixIcon;
  final String? suffix;
  final bool multiline;

  /// Stops the text at this many characters and shows a « n / max » counter.
  final int? maxLength;
  final bool enabled;

  /// Least height in place of the usual 48 px (the fee of a city is 44) or 96 px of a multiline field (the quality sheet is 168).
  final double? height;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  /// Enter pressed on a single-line field.
  final ValueChanged<String>? onSubmitted;
  final String? semanticLabel;

  @override
  State<CodTextField> createState() => _CodTextFieldState();
}

class _CodTextFieldState extends State<CodTextField> {
  final _focus = FocusNode();
  TextEditingController? _own;

  TextEditingController get _controller => widget.controller ?? (_own ??= TextEditingController(text: widget.initialValue));

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _controller.addListener(_onText);
  }

  void _onText() {
    if (widget.maxLength != null) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onText);
    _focus.dispose();
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final hasError = widget.error != null;
    final focused = _focus.hasFocus;
    final borderColor = !widget.enabled ? c.border : (hasError ? c.danger : c.borderStrong);
    final shadows = focused
        ? CodShadows.focusRing(c, context.brightness)
        : (hasError ? [BoxShadow(color: c.danger, spreadRadius: 1)] : null);
    final textStyle = CodText.body.copyWith(color: widget.enabled ? c.text : c.textDisabled);
    final hasAffix = widget.prefix != null || widget.prefixIcon != null || widget.suffix != null;
    final affixStyle = CodText.body.copyWith(color: c.textMuted, fontWeight: FontWeight.w600);
    final horizontal = hasAffix ? CodSpace.space3 : 14.0;

    final field = TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: widget.enabled,
      obscureText: widget.obscureText,
      keyboardType: widget.multiline ? TextInputType.multiline : widget.keyboardType,
      maxLines: widget.multiline ? null : 1,
      // A textarea keeps its height (96 px, `.ta`) and scrolls inside: a browser textarea does not grow with its text.
      minLines: widget.multiline ? null : 1,
      expands: widget.multiline,
      // The strut that Flutter forces by default sets the text 1 px lower than a browser does in a 22 px line.
      strutStyle: StrutStyle.disabled,
      inputFormatters: widget.maxLength == null ? null : [LengthLimitingTextInputFormatter(widget.maxLength)],
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      style: textStyle,
      cursorColor: c.brandSecondary,
      // No decorator: it sets the text 4 px higher than a browser does in a 22 px line. The padding and the
      // placeholder are drawn here instead.
      decoration: null,
    );
    final placeholder = widget.placeholder;
    final input = Padding(
      // A textarea has 12 px above and below its text. A single line is centred in the box (which is `height` high, 48 px
      // or 44 px), and a browser sets the text of an `input` 1 px lower than that.
      padding: widget.multiline
          ? EdgeInsets.symmetric(horizontal: horizontal, vertical: CodSpace.space3)
          : EdgeInsets.fromLTRB(horizontal, 2, horizontal, 0),
      child: Stack(
        fit: widget.multiline ? StackFit.expand : StackFit.loose,
        children: [
          if (placeholder != null)
            PositionedDirectional(
              start: 0,
              end: 0,
              top: 0,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) => _controller.text.isEmpty
                        ? Text(
                            placeholder,
                            maxLines: widget.multiline ? null : 1,
                            overflow: TextOverflow.ellipsis,
                            style: CodText.body.copyWith(color: c.textMuted),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          field,
        ],
      ),
    );

    final box = AnimatedContainer(
      duration: CodMotion.of(context, CodMotion.durationFast),
      height: widget.multiline ? (widget.height ?? 96) : null,
      constraints: widget.multiline ? null : BoxConstraints(minHeight: widget.height ?? CodProto.inputH),
      decoration: BoxDecoration(
        color: widget.enabled ? c.surface : c.surfaceSunken,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(CodSpace.radiusMd),
        boxShadow: shadows,
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: widget.multiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (widget.prefixIcon != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: CodSpace.space3),
              child: CodIcon(widget.prefixIcon!, color: c.textMuted),
            ),
          if (widget.prefix != null)
            Padding(padding: const EdgeInsetsDirectional.only(start: CodSpace.space3), child: Text(widget.prefix!, style: affixStyle)),
          Expanded(child: input),
          if (widget.suffix != null)
            Padding(padding: const EdgeInsetsDirectional.only(end: CodSpace.space3), child: Text(widget.suffix!, style: affixStyle)),
        ],
      ),
    );

    final below = widget.error ?? widget.help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          ExcludeSemantics(
            child: Text(widget.label!, style: CodText.label.copyWith(color: widget.enabled ? c.text : c.textDisabled)),
          ),
          const SizedBox(height: 6),
        ],
        MergeSemantics(
          child: Semantics(
            label: widget.label ?? widget.semanticLabel,
            hint: placeholder,
            // A tall box is all the field: a tap below the text puts the cursor in it.
            child: MouseRegion(
              cursor: widget.enabled ? SystemMouseCursors.text : MouseCursor.defer,
              child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: widget.enabled ? _focus.requestFocus : null, child: box),
            ),
          ),
        ),
        if (below != null || widget.maxLength != null) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (below != null)
                // Help is a `cap muted` line in the prototype; an error keeps the larger text.
                Expanded(child: Text(below, style: (hasError ? CodText.bodySm : CodText.caption).copyWith(color: hasError ? c.danger : c.textMuted)))
              else
                const Spacer(),
              if (widget.maxLength != null)
                Text(
                  context.ltr('${fmtNum(_controller.text.characters.length)} / ${fmtNum(widget.maxLength!)}'),
                  style: CodText.caption.copyWith(color: c.textMuted, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
