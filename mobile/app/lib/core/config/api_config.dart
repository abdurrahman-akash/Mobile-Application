class ApiConfig {
  const ApiConfig._();

  static const defaultBaseUrl = 'http://10.0.2.2:3000/api';

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: defaultBaseUrl,
  );
}
