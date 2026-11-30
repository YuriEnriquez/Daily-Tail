// Supply the CARTO public Maps API key at build time so it is included in both
// debug and release builds without keeping it in the source code.
const _cartoApiKey = String.fromEnvironment('CARTO_API_KEY');

String get cartoTileUrlTemplate {
  final hasKey = _cartoApiKey.isNotEmpty;
  final keyQuery = hasKey
      ? '?key=${Uri.encodeQueryComponent(_cartoApiKey)}'
      : '';
  return 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png$keyQuery';
}
