// `dart run routefly` numbers the routes in the order the file system lists lib/app, which changes from one machine to
// another: the check that the generated code is committed would fail on Linux for code generated on a Mac. This runs the
// same generator with that list sorted.
// ignore_for_file: implementation_imports
import 'dart:io';

import 'package:routefly/src/entities/main_file_entity.dart';
import 'package:routefly/src/usecases/find_main_file.dart';
import 'package:routefly/src/usecases/generate_routes.dart';

Future<void> main() async {
  final (main, error) = const FindMainFile()(Directory('lib'));
  if (main == null) {
    error?.log();
    exit(1);
  }
  final sorted = MainFileEntity(
    fileName: main.fileName,
    noExtensionFilePath: main.noExtensionFilePath,
    appDir: _SortedDirectory(main.appDir),
    pageSuffix: main.pageSuffix,
  );
  await for (final response in const GenerateRoutes()(sorted)) {
    response.log();
  }
}

/// Only what the generator uses; anything else throws.
class _SortedDirectory(final Directory _directory) implements Directory {
  @override
  String get path => _directory.path;

  @override
  bool existsSync() => _directory.existsSync();

  @override
  List<FileSystemEntity> listSync({bool recursive = false, bool followLinks = true}) =>
      _directory.listSync(recursive: recursive, followLinks: followLinks)..sort((a, b) => a.path.compareTo(b.path));

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
