/// GPX 1.1 serialization + native share. The serializer is pure; the exporter
/// is the only side-effecting half.

import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/route.dart';
import 'contracts.dart';

String escapeXml(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String toGpx(GhostRoute route) {
  final name = escapeXml(route.idea.name);
  final trkpts = route.coordinates
      .map((p) =>
          '      <trkpt lat="${p.lat}" lon="${p.lng}"></trkpt>')
      .join('\n');
  // Distance is embedded as metadata only; the app never renders it.
  return '''<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="Ghost Tracks" xmlns="http://www.topografix.com/GPX/1/1">
  <metadata>
    <name>$name</name>
    <desc>Ghost Tracks route — distance ${route.distanceMeters.round()} m</desc>
  </metadata>
  <trk>
    <name>$name</name>
    <trkseg>
$trkpts
    </trkseg>
  </trk>
</gpx>
''';
}

String safeFileName(String name) {
  final cleaned = name
      .replaceAll(RegExp(r'[^a-z0-9]+', caseSensitive: false), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '')
      .toLowerCase();
  return cleaned.isEmpty ? 'route' : cleaned;
}

class NativeGpxService implements GpxService {
  @override
  Future<void> export(GhostRoute route) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${safeFileName(route.idea.name)}.gpx');
    if (await file.exists()) await file.delete();
    await file.writeAsString(toGpx(route));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/gpx+xml')],
        title: 'Export GPX',
      ),
    );
  }
}
