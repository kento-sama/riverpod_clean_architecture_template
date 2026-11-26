import 'dart:io';

void main(List<String> arguments) {
  final name = arguments.isNotEmpty
      ? arguments.first
      : (Platform.environment['MODULE_NAME'] ?? '');
  final root = File.fromUri(Platform.script).parent.parent;
  try {
    removeModule(root, name);
  } on ArgumentError catch (error) {
    stderr.writeln(error.message);
    exitCode = 64;
  } on FileSystemException catch (error) {
    stderr.writeln('Could not remove module: $error');
    exitCode = 1;
  } on UserCancelledException {
    stdout.writeln('Removal cancelled.');
  }
}

void removeModule(Directory root, String name, {bool confirmed = false}) {
  if (!RegExp(r'^[a-z][a-z0-9]*(?:_[a-z][a-z0-9]*)*$').hasMatch(name)) {
    throw ArgumentError(
      'Invalid module name "$name". Use lowercase snake_case, '
      'for example: dart run bin/remove_clean_module.dart watchlist_items',
    );
  }

  final separator = Platform.pathSeparator;
  final target = Directory(
    '${root.path}${separator}lib${separator}features$separator$name',
  );
  if (!target.existsSync()) {
    throw FileSystemException('Module does not exist', target.path);
  }

  if (!confirmed) {
    stdout.write('Delete ${target.path}? [y/N] ');
    final input = stdin.readLineSync();
    if (input?.trim().toLowerCase() != 'y') {
      throw UserCancelledException();
    }
  }

  target.deleteSync(recursive: true);
  stdout.writeln('Deleted module: lib${separator}features$separator$name');
  stdout.writeln(
    'Remove its feature import and entry from lib/app_modules.dart '
    'if it is registered.',
  );
}

class UserCancelledException implements Exception {}
