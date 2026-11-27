import 'dart:io';

void main(List<String> arguments) {
  final name = arguments.isNotEmpty
      ? arguments.first
      : (Platform.environment['MODULE_NAME'] ?? '');
  final root = File.fromUri(Platform.script).parent.parent;
  try {
    scaffoldModule(root, name);
    final targetPath =
        '${root.path}${Platform.pathSeparator}lib'
        '${Platform.pathSeparator}features${Platform.pathSeparator}$name';
    final format = Process.runSync(Platform.resolvedExecutable, [
      'format',
      targetPath,
    ]);
    if (format.exitCode != 0) {
      stderr.writeln('Could not format generated module:');
      stderr.write(format.stdout);
      stderr.write(format.stderr);
      exitCode = format.exitCode;
      return;
    }
    final words = name.split('_');
    final variableName =
        '${words.first}${words.skip(1).map((word) => '${word[0].toUpperCase()}${word.substring(1)}').join()}';
    stdout.writeln(
      'Created module: lib${Platform.pathSeparator}features'
      '${Platform.pathSeparator}$name',
    );
    _printNextSteps(name, variableName);
  } on ArgumentError catch (error) {
    stderr.writeln(error.message);
    exitCode = 64;
  } on FileSystemException catch (error) {
    stderr.writeln('Could not generate module: $error');
    stderr.writeln(
      'Check lib/features/$name for any partially generated files.',
    );
    exitCode = 1;
  }
}

void scaffoldModule(Directory root, String name) {
  if (!RegExp(r'^[a-z][a-z0-9]*(?:_[a-z][a-z0-9]*)*$').hasMatch(name)) {
    throw ArgumentError(
      'Invalid module name "$name". Use lowercase snake_case, '
      'for example: dart run bin/clean_module.dart watchlist_items',
    );
  }

  final separator = Platform.pathSeparator;
  final target = Directory(
    '${root.path}${separator}lib${separator}features'
    '$separator$name',
  );
  if (FileSystemEntity.typeSync(target.path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    throw FileSystemException('Module already exists', target.path);
  }

  final words = name.split('_');
  final singular = _singularSnakeCase(name);
  final singularWords = singular.split('_');
  final className = singularWords
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join();
  final variableName =
      '${words.first}${words.skip(1).map((word) => '${word[0].toUpperCase()}${word.substring(1)}').join()}';
  final title = words
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
  final pubspec = File('${root.path}${separator}pubspec.yaml');
  final packageName = _readPackageName(pubspec);
  final replacements = {
    '__snake__': name,
    '__singular__': singular,
    '__camel__': variableName,
    '__pascal__': className,
    '__title__': title,
    '__package__': packageName,
  };
  final templates = <String, String>{
    'config.dart.tmpl': '${singular}_config.dart',
    'feature.dart.tmpl': '${singular}_feature.dart',
    'entity.dart.tmpl':
        'domain$separator'
        'entities$separator$singular.dart',
    'repository.dart.tmpl':
        'domain$separator'
        'repositories$separator${singular}_repository.dart',
    'use_cases.dart.tmpl':
        'domain$separator'
        'usecases$separator${singular}_use_cases.dart',
    'model.dart.tmpl':
        'data$separator'
        'models$separator${singular}_model.dart',
    'api.dart.tmpl':
        'data$separator'
        'datasources$separator${singular}_remote_data_source.dart',
    'repository_impl.dart.tmpl':
        'data$separator'
        'repositories$separator${singular}_repository_impl.dart',
    'providers.dart.tmpl':
        'presentation$separator'
        'providers$separator${singular}_providers.dart',
    'page.dart.tmpl':
        'presentation$separator'
        'screens$separator${singular}_page.dart',
    'form_page.dart.tmpl':
        'presentation$separator'
        'screens$separator${singular}_form_page.dart',
    'actions_widget.dart.tmpl':
        'presentation$separator'
        'widgets$separator${singular}_actions.dart',
  };

  final rendered = <String, String>{};
  for (final entry in templates.entries) {
    final template = File(
      '${root.path}${separator}tool${separator}module_templates'
      '$separator${entry.key}',
    ).readAsStringSync();
    var content = template;
    for (final replacement in replacements.entries) {
      content = content.replaceAll(replacement.key, replacement.value);
    }
    rendered[entry.value] = content;
  }

  target.createSync();
  for (final entry in rendered.entries) {
    final file = File('${target.path}$separator${entry.key}');
    file.parent.createSync(recursive: true);
    file.createSync(exclusive: true);
    file.writeAsStringSync(entry.value);
  }

  final folders = <String>[
    'domain',
    'domain${separator}entities',
    'domain${separator}repositories',
    'domain${separator}usecases',
    'data',
    'data${separator}models',
    'data${separator}datasources',
    'data${separator}repositories',
    'presentation',
    'presentation${separator}providers',
    'presentation${separator}screens',
    'presentation${separator}widgets',
  ];
  for (final folder in folders) {
    final directory = Directory('${target.path}$separator$folder');
    directory.createSync(recursive: true);
    final gitkeep = File('${directory.path}$separator.gitkeep');
    if (!gitkeep.existsSync()) {
      gitkeep.createSync();
    }
  }
}

void _printNextSteps(String moduleName, String variableName) {
  stdout.writeln('');
  stdout.writeln('Next steps to make your module operational:');
  stdout.writeln('');
  stdout.writeln('1. Register the feature:');
  stdout.writeln('   • Open lib/app_modules.dart');
  stdout.writeln(
    '   • Import: import \'package:\$PACKAGE/features/$moduleName/${moduleName}_feature.dart\';',
  );
  stdout.writeln('   • Add ${variableName}Feature to the appModules list');
  stdout.writeln('');
  stdout.writeln('2. Create Cubit and data sources (auto-registered):');
  stdout.writeln('   • Open lib/app.dart');
  stdout.writeln(
    '   • Verify imports for ${variableName}Cubit, ${variableName}RemoteDataSource, and ${variableName}RepositoryImpl are added',
  );
  stdout.writeln('');
  stdout.writeln('3. Add routes (auto-registered):');
  stdout.writeln('   • Open lib/core/routing/app_router.dart');
  stdout.writeln(
    '   • Verify imports and GoRoutes for create and edit paths are added',
  );
  stdout.writeln('');
  stdout.writeln('4. Customize for your API:');
  stdout.writeln(
    '   • Edit lib/features/$moduleName/data/datasources/${moduleName}_remote_data_source.dart',
  );
  stdout.writeln('   • Update the API endpoints and response handling');
  stdout.writeln(
    '   • Edit lib/features/$moduleName/domain/entities/$moduleName.dart',
  );
  stdout.writeln('   • Add your entity fields');
  stdout.writeln(
    '   • Edit templates in lib/features/$moduleName/presentation/',
  );
  stdout.writeln('   • Adjust permissions and form fields for your backend');
  stdout.writeln('');
}

String _singularSnakeCase(String name) {
  final segments = name.split('_');
  if (segments.isEmpty) return name;

  final irregular = <String, String>{
    'data': 'data',
    'news': 'news',
    'people': 'person',
    'children': 'child',
    'men': 'man',
    'women': 'woman',
  };
  var last = segments.last;
  if (irregular.containsKey(last)) {
    last = irregular[last]!;
  } else if (last.endsWith('ies') && last.length > 3) {
    last = '${last.substring(0, last.length - 3)}y';
  } else if (last.endsWith('sses') ||
      last.endsWith('xes') ||
      last.endsWith('zes') ||
      last.endsWith('ches') ||
      last.endsWith('shes') ||
      last.endsWith('ses')) {
    last = last.substring(0, last.length - 2);
  } else if (last.endsWith('s') && !last.endsWith('ss')) {
    last = last.substring(0, last.length - 1);
  }
  segments[segments.length - 1] = last;
  return segments.join('_');
}

String _readPackageName(File pubspec) {
  if (!pubspec.existsSync()) {
    throw FileSystemException('pubspec.yaml was not found', pubspec.path);
  }
  for (final line in pubspec.readAsLinesSync()) {
    final match = RegExp(r'^name:\s*["\x27]?([a-z][a-z0-9_]*)["\x27]?')
        .firstMatch(line);
    if (match != null) return match.group(1)!;
  }
  throw const FormatException(
    'pubspec.yaml must contain a valid package name.',
  );
}
