const _cartoApiKey = String.fromEnvironment('CARTO_API_KEY');

String get cartoTileUrlTemplate =>
    'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png'
    '${_cartoApiKey.isEmpty ? '' : '?key=$_cartoApiKey'}';
