import 'package:flutter/material.dart';
import 'package:flutter_highlighter/flutter_highlighter.dart';
import 'package:flutter_highlighter/themes/atom-one-dark.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;

class CodeElementBuilder extends MarkdownElementBuilder {
  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    // Determine language from class (e.g. "language-elixir")
    var language = '';
    if (element.attributes['class'] != null) {
      String lg = element.attributes['class'] as String;
      language = lg.replaceFirst('language-', '');
    }

    final codeContent = element.textContent.trim();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2C2454), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: HighlightView(
        codeContent,
        language: language.isEmpty ? 'text' : language,
        theme: atomOneDarkTheme,
        padding: const EdgeInsets.all(16),
        textStyle: const TextStyle(
          fontFamily: 'Courier New',
          fontSize: 14,
          height: 1.4,
        ),
      ),
    );
  }
}
