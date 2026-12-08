import 'package:flutter/material.dart';
import '../../data/models/enums.dart';
import '../network/api_exception.dart';

class AppFormatters {
  static String currency(num value, {String suffix = 'د.ع'}) {
    final isNegative = value < 0;
    final absVal = value.abs();
    final formatted = number(absVal);
    return '${isNegative ? '-' : ''}$formatted $suffix';
  }

  static String number(num value) {
    final bool isWhole = value == value.roundToDouble();
    final raw = isWhole ? value.round().toString() : value.toStringAsFixed(2);
    final parts = raw.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      final reverseIndex = intPart.length - i;
      if (i > 0 && reverseIndex % 3 == 0 && intPart[i - 1] != '-') {
        buf.write(',');
      }
      buf.write(intPart[i]);
    }
    if (parts.length > 1) {
      final frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
      if (frac.isNotEmpty) {
        buf.write('.$frac');
      }
    }
    return buf.toString();
  }

  static String date(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  static String dateTime(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '${date(local)} • $h:$min';
  }

  static String monthName(int month) {
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    if (month < 1 || month > 12) return '$month';
    return months[month - 1];
  }

  static String daysRemaining(DateTime endDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(endDate.toLocal().year, endDate.toLocal().month, endDate.toLocal().day);
    final diff = target.difference(today).inDays;
    if (diff < 0) {
      final overdue = diff.abs();
      return overdue == 1 ? 'منتهي منذ يوم' : 'منتهي منذ $overdue أيام';
    }
    if (diff == 0) return 'ينتهي اليوم';
    if (diff == 1) return 'متبقي يوم واحد';
    if (diff == 2) return 'متبقي يومان';
    return 'متبقي $diff أيام';
  }

  static String errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return 'حدث خطأ غير متوقع، يرجى المحاولة مجدداً.';
  }
}

extension UserRoleUi on UserRole {
  String get arabicLabel => switch (this) {
    UserRole.superAdmin => 'المدير العام',
    UserRole.towerOwner => 'مالك البرج',
    UserRole.collector => 'جابي',
    UserRole.technician => 'فني صيانة',
  };

  Color get color => switch (this) {
    UserRole.superAdmin => const Color(0xFF8B5CF6),
    UserRole.towerOwner => const Color(0xFF06B6D4),
    UserRole.collector => const Color(0xFF10B981),
    UserRole.technician => const Color(0xFFF59E0B),
  };

  IconData get icon => switch (this) {
    UserRole.superAdmin => Icons.shield_rounded,
    UserRole.towerOwner => Icons.cell_tower_rounded,
    UserRole.collector => Icons.payments_rounded,
    UserRole.technician => Icons.engineering_rounded,
  };
}

extension PermissionCodeUi on PermissionCode {
  String get arabicLabel => switch (this) {
    PermissionCode.manageEmployees => 'إدارة الموظفين',
    PermissionCode.manageTowersAndSectors => 'إدارة الأبراج والسكتر',
    PermissionCode.managePackages => 'إدارة الباقات',
    PermissionCode.viewFinancialReports => 'التقارير المالية',
    PermissionCode.manageExpenses => 'إدارة المصاريف',
    PermissionCode.receiveCollectorHandover => 'استلام عهدة الجباة',
    PermissionCode.activateSubscription => 'تفعيل الاشتراكات',
    PermissionCode.applyDiscount => 'منح خصومات',
    PermissionCode.overrideCreditLimit => 'تجاوز سقف الدين',
    PermissionCode.collectPayment => 'تحصيل الدفعات',
    PermissionCode.manageSupportTickets => 'تذاكر الدعم الفني',
  };

  IconData get icon => switch (this) {
    PermissionCode.manageEmployees => Icons.badge_rounded,
    PermissionCode.manageTowersAndSectors => Icons.cell_tower_rounded,
    PermissionCode.managePackages => Icons.inventory_2_rounded,
    PermissionCode.viewFinancialReports => Icons.analytics_rounded,
    PermissionCode.manageExpenses => Icons.receipt_long_rounded,
    PermissionCode.receiveCollectorHandover => Icons.handshake_rounded,
    PermissionCode.activateSubscription => Icons.bolt_rounded,
    PermissionCode.applyDiscount => Icons.discount_rounded,
    PermissionCode.overrideCreditLimit => Icons.credit_score_rounded,
    PermissionCode.collectPayment => Icons.account_balance_wallet_rounded,
    PermissionCode.manageSupportTickets => Icons.support_agent_rounded,
  };
}

extension SubscriberStatusUi on SubscriberStatus {
  String get arabicLabel => switch (this) {
    SubscriberStatus.active => 'نشط',
    SubscriberStatus.expired => 'منتهي',
    SubscriberStatus.suspended => 'موقوف',
    SubscriberStatus.churned => 'ملغي',
  };

  Color get color => switch (this) {
    SubscriberStatus.active => const Color(0xFF10B981),
    SubscriberStatus.expired => const Color(0xFFF59E0B),
    SubscriberStatus.suspended => const Color(0xFFF43F5E),
    SubscriberStatus.churned => const Color(0xFF64748B),
  };

  IconData get icon => switch (this) {
    SubscriberStatus.active => Icons.wifi_rounded,
    SubscriberStatus.expired => Icons.schedule_rounded,
    SubscriberStatus.suspended => Icons.pause_circle_rounded,
    SubscriberStatus.churned => Icons.wifi_off_rounded,
  };
}

extension SubscriberTagUi on SubscriberTag {
  String get arabicLabel => switch (this) {
    SubscriberTag.normal => 'عادي',
    SubscriberTag.vip => 'VIP',
    SubscriberTag.commercial => 'تجاري',
    SubscriberTag.frequentLate => 'كثير التأخير',
    SubscriberTag.atRisk => 'معرض للتسرب',
  };

  Color get color => switch (this) {
    SubscriberTag.normal => const Color(0xFF64748B),
    SubscriberTag.vip => const Color(0xFF8B5CF6),
    SubscriberTag.commercial => const Color(0xFF06B6D4),
    SubscriberTag.frequentLate => const Color(0xFFF59E0B),
    SubscriberTag.atRisk => const Color(0xFFF43F5E),
  };
}

extension PaymentMethodUi on PaymentMethod {
  String get arabicLabel => switch (this) {
    PaymentMethod.cash => 'نقداً',
    PaymentMethod.zainCash => 'زين كاش',
    PaymentMethod.masterCard => 'ماستركارد',
    PaymentMethod.bankTransfer => 'تحويل بنكي',
  };

  IconData get icon => switch (this) {
    PaymentMethod.cash => Icons.payments_outlined,
    PaymentMethod.zainCash => Icons.phone_android_rounded,
    PaymentMethod.masterCard => Icons.credit_card_rounded,
    PaymentMethod.bankTransfer => Icons.account_balance_rounded,
  };
}

extension PaymentStatusUi on PaymentStatus {
  String get arabicLabel => switch (this) {
    PaymentStatus.unpaid => 'غير مدفوع',
    PaymentStatus.partial => 'مدفوع جزئياً',
    PaymentStatus.paid => 'مدفوع بالكامل',
  };

  Color get color => switch (this) {
    PaymentStatus.unpaid => const Color(0xFFF43F5E),
    PaymentStatus.partial => const Color(0xFFF59E0B),
    PaymentStatus.paid => const Color(0xFF10B981),
  };
}

extension ExpenseCategoryUi on ExpenseCategory {
  String get arabicLabel => switch (this) {
    ExpenseCategory.upstreamBandwidth => 'تزويد الإنترنت',
    ExpenseCategory.generatorAndPower => 'مولدات وطاقة',
    ExpenseCategory.towerRent => 'إيجار البرج',
    ExpenseCategory.maintenance => 'صيانة ومعدات',
    ExpenseCategory.salaries => 'رواتب',
    ExpenseCategory.other => 'أخرى',
  };

  Color get color => switch (this) {
    ExpenseCategory.upstreamBandwidth => const Color(0xFF06B6D4),
    ExpenseCategory.generatorAndPower => const Color(0xFFF59E0B),
    ExpenseCategory.towerRent => const Color(0xFF8B5CF6),
    ExpenseCategory.maintenance => const Color(0xFFF43F5E),
    ExpenseCategory.salaries => const Color(0xFF10B981),
    ExpenseCategory.other => const Color(0xFF64748B),
  };

  IconData get icon => switch (this) {
    ExpenseCategory.upstreamBandwidth => Icons.router_rounded,
    ExpenseCategory.generatorAndPower => Icons.bolt_rounded,
    ExpenseCategory.towerRent => Icons.location_city_rounded,
    ExpenseCategory.maintenance => Icons.build_rounded,
    ExpenseCategory.salaries => Icons.groups_rounded,
    ExpenseCategory.other => Icons.category_rounded,
  };
}

extension TicketStatusUi on TicketStatus {
  String get arabicLabel => switch (this) {
    TicketStatus.open => 'مفتوحة',
    TicketStatus.inProgress => 'قيد المعالجة',
    TicketStatus.resolved => 'تم الحل',
    TicketStatus.closed => 'مغلقة',
  };

  Color get color => switch (this) {
    TicketStatus.open => const Color(0xFFF43F5E),
    TicketStatus.inProgress => const Color(0xFFF59E0B),
    TicketStatus.resolved => const Color(0xFF10B981),
    TicketStatus.closed => const Color(0xFF64748B),
  };

  IconData get icon => switch (this) {
    TicketStatus.open => Icons.error_outline_rounded,
    TicketStatus.inProgress => Icons.handyman_rounded,
    TicketStatus.resolved => Icons.check_circle_outline_rounded,
    TicketStatus.closed => Icons.lock_outline_rounded,
  };
}

extension AuditActionUi on AuditAction {
  String get arabicLabel => switch (this) {
    AuditAction.create => 'إنشاء',
    AuditAction.update => 'تعديل',
    AuditAction.softDelete => 'حذف',
  };

  Color get color => switch (this) {
    AuditAction.create => const Color(0xFF10B981),
    AuditAction.update => const Color(0xFF06B6D4),
    AuditAction.softDelete => const Color(0xFFF43F5E),
  };

  IconData get icon => switch (this) {
    AuditAction.create => Icons.add_circle_outline_rounded,
    AuditAction.update => Icons.edit_outlined,
    AuditAction.softDelete => Icons.delete_outline_rounded,
  };
}
