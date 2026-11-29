/// Change only the display language; retain all invitation and routing data.
Uri withLanguageQuery(Uri uri, String code) {
  if (code != 'ja' && code != 'en') return uri;
  return uri.replace(queryParameters: {
    ...uri.queryParametersAll,
    'lang': [code],
  });
}
