import 'package:flutter/material.dart';

enum BillingPeriod {
  monthly('mensual', 'Mensual'),
  annual('anual', 'Anual');

  const BillingPeriod(this.id, this.label);
  final String id;
  final String label;

  static BillingPeriod fromId(String? id) =>
      id == annual.id ? annual : monthly;

  /// Fecha de la siguiente renovación a partir de [from].
  DateTime renewalFrom(DateTime from) => this == annual
      ? DateTime(from.year + 1, from.month, from.day, from.hour, from.minute)
      : DateTime(from.year, from.month + 1, from.day, from.hour, from.minute);
}

/// Plan del servicio de asesoría veterinaria de GanaderiApp.
class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.tagline,
    required this.icon,
    required this.monthlyPrice,
    required this.annualPrice,
    required this.discountPercent,
    required this.features,
    this.recommended = false,
  });

  final String id;
  final String name;
  final String tagline;
  final IconData icon;
  final double monthlyPrice;
  final double annualPrice;

  /// Descuento que el plan aplica a los pedidos de insumos.
  final int discountPercent;

  final List<String> features;
  final bool recommended;

  double priceFor(BillingPeriod period) =>
      period == BillingPeriod.annual ? annualPrice : monthlyPrice;

  /// Ahorro del pago anual frente a 12 pagos mensuales.
  double get annualSavings => monthlyPrice * 12 - annualPrice;
}

const subscriptionPlans = [
  SubscriptionPlan(
    id: 'basico',
    name: 'Básico',
    tagline: 'Para el pequeño productor',
    icon: Icons.grass_outlined,
    monthlyPrice: 149,
    annualPrice: 1490,
    discountPercent: 5,
    features: [
      '5% de descuento en todos los insumos',
      '1 consulta veterinaria en línea al mes',
      'Recordatorios del calendario de vacunación',
    ],
  ),
  SubscriptionPlan(
    id: 'profesional',
    name: 'Profesional',
    tagline: 'Para ranchos en crecimiento',
    icon: Icons.agriculture_outlined,
    monthlyPrice: 299,
    annualPrice: 2990,
    discountPercent: 10,
    recommended: true,
    features: [
      '10% de descuento en todos los insumos',
      '4 consultas veterinarias en línea al mes',
      'Plan sanitario personalizado para tu hato',
      'Recordatorios del calendario de vacunación',
    ],
  ),
  SubscriptionPlan(
    id: 'hacienda',
    name: 'Hacienda',
    tagline: 'Atención veterinaria completa',
    icon: Icons.home_work_outlined,
    monthlyPrice: 599,
    annualPrice: 5990,
    discountPercent: 15,
    features: [
      '15% de descuento en todos los insumos',
      'Consultas veterinarias en línea ilimitadas',
      'Visita veterinaria al rancho cada trimestre',
      'Plan sanitario personalizado y soporte prioritario',
    ],
  ),
];

SubscriptionPlan? planById(String? id) {
  for (final p in subscriptionPlans) {
    if (p.id == id) return p;
  }
  return null;
}
