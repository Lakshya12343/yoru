// SPDX-License-Identifier: GPL-3.0-only

class OpenSourceCredit {
  const OpenSourceCredit({
    required this.name,
    required this.version,
    required this.license,
    required this.url,
  });

  final String name;
  final String version;
  final String license;
  final String url;

  String get summary => version.isEmpty ? license : '$version, $license';
}

const List<OpenSourceCredit> kOpenSourceCredits = <OpenSourceCredit>[
  OpenSourceCredit(
    name: 'OpenRecorder (NoneBaiano)',
    version: '1.0.4',
    license: 'GPL-3.0-only',
    url: 'https://github.com/NoneBaiano/OpenRecorder',
  ),
  OpenSourceCredit(
    name: 'Miuix (compose-miuix-ui)',
    version: '0.9.3',
    license: 'Apache-2.0',
    url: 'https://github.com/compose-miuix-ui/miuix',
  ),
  OpenSourceCredit(
    name: 'Flutter SDK',
    version: '3.x',
    license: 'BSD-3-Clause',
    url: 'https://flutter.dev',
  ),
  OpenSourceCredit(
    name: 'dynamic_color',
    version: '1.9.0',
    license: 'Apache-2.0',
    url: 'https://pub.dev/packages/dynamic_color',
  ),
  OpenSourceCredit(
    name: 'shared_preferences',
    version: '2.5.6',
    license: 'BSD-3-Clause',
    url: 'https://pub.dev/packages/shared_preferences',
  ),
  OpenSourceCredit(
    name: 'url_launcher',
    version: '6.3.3',
    license: 'BSD-3-Clause',
    url: 'https://pub.dev/packages/url_launcher',
  ),
  OpenSourceCredit(
    name: 'flutter_svg',
    version: '2.6.0',
    license: 'MIT',
    url: 'https://pub.dev/packages/flutter_svg',
  ),
];
