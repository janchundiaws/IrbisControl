class AppConstants {
  // URL base de la API del backend (configurable mediante --dart-define=API_BASE_URL=...)
  static const String baseUrl = 'https://api.irbiscontrol.app';
  
  /*String.fromEnvironment(
    //'API_BASE_URL',
    //defaultValue: 'http://localhost:8000',
    defaultValue: 'https://api.irbiscontrol.app',
  );*/
  
  // Spacing & Paddings
  static const double spacingSm = 8.0;
  static const double spacingMd = 10.0;
  static const double spacingMd2 = 5.0;
  static const double spacingLg = 24.0;
  static const double marginMobile = 16.0;
  
  // Border Radii
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusFull = 999.0;

  // Nombres de la aplicacion
  static const String appName = 'Irbis Control';

  //cantidad por defecto de paginacion
  static const int defaultPageSize = 10;
  
}
