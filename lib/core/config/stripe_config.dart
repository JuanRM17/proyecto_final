/// Clave PUBLICABLE de prueba de Stripe.
///
/// Dashboard de Stripe (modo de prueba) > Desarrolladores > Claves de API >
/// "Clave publicable" (empieza con `pk_test_`).
///
/// NUNCA pongas aquí la clave secreta (`sk_...`): la app solo necesita la
/// publicable, que está pensada para ir dentro de las apps.
const kStripePublishableKey = 'pk_test_51UkcFVGTzDzLHlSe0bJd4FYxwar1RFLj6f90oxjAZxIx8Xf0Zr7Fx1Ct9tnJchvOQTZs8kTgC1Bvu8uZGTflfT2400x5hn281N';

/// Solo se aceptan claves de prueba: la app no cobra dinero real.
bool get isStripeKeyConfigured =>
    kStripePublishableKey.startsWith('pk_test_') &&
    !kStripePublishableKey.contains('REEMPLAZA');
