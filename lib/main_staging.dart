import 'package:medkerala/bootstrap.dart';
import 'package:medkerala/core/config/app_config.dart';

Future<void> main() async {
  await bootstrap(
    AppConfig.fromEnvironment(fallbackEnv: AppEnvironment.staging),
  );
}
