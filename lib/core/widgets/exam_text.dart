import 'package:material_ui/material_ui.dart';

/// Turkish exam content. It is always laid out left to right with the system
/// font, so it stays correct inside the Arabic (right-to-left) interface and
/// shows every Turkish letter (the bundled Arabic font has no ğ, ş, İ, ı).
class ExamText extends StatelessWidget {
  const ExamText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: AlignmentDirectional.centerStart.resolve(TextDirection.ltr),
        child: Text(
          text,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: TextAlign.left,
          style: base.copyWith(
            fontFamily: 'Roboto',
            fontFamilyFallback: const ['Almarai', 'AppGlyphs'],
          ),
        ),
      ),
    );
  }
}
