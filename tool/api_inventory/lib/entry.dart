import 'package:analyzer/dart/element/element.dart';

/// One public name of trama and the libraries that export it.
final class Entry {
  Entry(this.name, this.element);

  final String name;
  final Element element;
  final libraries = <String>[];

  String get kind => switch (element) {
    ClassElement(isAbstract: true, isSealed: false) => 'abstract class',
    ClassElement(isSealed: true) => 'sealed class',
    ClassElement() => 'class',
    MixinElement() => 'mixin',
    EnumElement() => 'enum',
    ExtensionTypeElement() => 'extension type',
    ExtensionElement() => 'extension',
    TypeAliasElement() => 'typedef',
    TopLevelFunctionElement() => 'function',
    TopLevelVariableElement(isConst: true) => 'const',
    TopLevelVariableElement() => 'variable',
    GetterElement() => 'getter',
    SetterElement() => 'setter',
    _ => element.kind.displayName,
  };

  String get declaredIn {
    final uri = element.library?.uri.toString() ?? '';
    final match = RegExp(r'^package:([\w]+)/').firstMatch(uri);
    return match?[1] ?? uri;
  }

  bool get deprecated => element.metadata.hasDeprecated;

  String get summary {
    final doc = element.documentationComment;
    if (doc == null) return '';
    final text = doc
        .split('\n')
        .map((l) => l.replaceFirst(RegExp(r'^\s*///?\s?'), ''))
        .takeWhile((l) => l.trim().isNotEmpty)
        .join(' ')
        .trim();
    final end = RegExp(r'\.(\s|$)').firstMatch(text);
    return end == null ? text : text.substring(0, end.start + 1);
  }

  /// The public constructors and members of a type, one line each.
  List<String> get members {
    final e = element;
    if (e is! InterfaceElement && e is! ExtensionElement) return const [];
    final out = <String>[];
    if (e is InterfaceElement) {
      for (final c in e.constructors) {
        if (!c.isPublic) continue;
        final name = c.name == null || c.name == 'new' ? '' : '.${c.name}';
        out.add(
          '${c.isFactory ? 'factory ' : ''}${e.name}$name(${_params(c)})',
        );
      }
    }
    if (e is InstanceElement) {
      for (final f in e.fields) {
        if (!f.isPublic || !f.isOriginDeclaration) continue;
        out.add('${f.isStatic ? 'static ' : ''}${f.type} ${f.name}');
      }
      for (final g in e.getters) {
        if (!g.isPublic || !g.isOriginDeclaration) continue;
        out.add(
          '${g.isStatic ? 'static ' : ''}get ${g.name} → ${g.returnType}',
        );
      }
      for (final m in e.methods) {
        if (!m.isPublic) continue;
        out.add(
          '${m.isStatic ? 'static ' : ''}${m.name}(${_params(m)}) → ${m.returnType}',
        );
      }
    }
    if (e is EnumElement) {
      out.add('values: ${e.constants.map((c) => c.name).join(', ')}');
    }
    return out;
  }

  /// The whole doc comment, without the `///` marks.
  String get documentation => cleanDoc(element.documentationComment);

  /// The public constructors and members of a type, each with its
  /// signature and the first sentence of its doc comment.
  List<(String, String)> get documentedMembers {
    final e = element;
    final out = <(String, String)>[];
    if (e is InterfaceElement) {
      for (final c in e.constructors) {
        if (!c.isPublic) continue;
        final name = c.name == null || c.name == 'new' ? '' : '.${c.name}';
        out.add((
          '${c.isFactory ? 'factory ' : ''}${e.name}$name(${_params(c)})',
          firstSentence(c.documentationComment),
        ));
      }
    }
    if (e is InstanceElement) {
      for (final f in e.fields) {
        if (!f.isPublic || !f.isOriginDeclaration) continue;
        out.add((
          '${f.isStatic ? 'static ' : ''}${f.type} ${f.name}',
          firstSentence(f.documentationComment),
        ));
      }
      for (final g in e.getters) {
        if (!g.isPublic || !g.isOriginDeclaration) continue;
        out.add((
          '${g.isStatic ? 'static ' : ''}${g.returnType} get ${g.name}',
          firstSentence(g.documentationComment),
        ));
      }
      for (final m in e.methods) {
        if (!m.isPublic) continue;
        out.add((
          '${m.isStatic ? 'static ' : ''}${m.returnType} ${m.name}(${_params(m)})',
          firstSentence(m.documentationComment),
        ));
      }
    }
    if (e is EnumElement) {
      out.add(('values', e.constants.map((c) => c.name).join(', ')));
    }
    if (e is ExecutableElement) {
      out.add(('${e.returnType} $name(${_params(e)})', ''));
    }
    return out;
  }

  static String _params(ExecutableElement e) => e.formalParameters
      .map((p) {
        final prefix = p.isRequiredNamed ? 'required ' : '';
        final name = p.isNamed
            ? '{${p.name}}'
            : (p.isOptionalPositional ? '[${p.name}]' : p.name);
        return '$prefix${p.type} $name';
      })
      .join(', ');
}

/// A doc comment without its `///` marks.
String cleanDoc(String? doc) {
  if (doc == null) return '';
  return doc
      .split('\n')
      .map((l) => l.replaceFirst(RegExp(r'^\s*///? ?'), ''))
      .join('\n')
      .trim();
}

/// The first sentence of a doc comment.
String firstSentence(String? doc) {
  final text = cleanDoc(doc).split('\n\n').first.replaceAll('\n', ' ').trim();
  final end = RegExp(r'\.(\s|$)').firstMatch(text);
  return end == null ? text : text.substring(0, end.start + 1);
}
