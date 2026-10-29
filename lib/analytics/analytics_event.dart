part of 'analytics_bloc.dart';

abstract class AnalyticsEvent {}

class AnalyticsLoadStarted extends AnalyticsEvent {}

class AnalyticsRefreshRequested extends AnalyticsEvent {}

class AnalyticsFilterChanged extends AnalyticsEvent {
  final AnalyticsFilter filter;

  AnalyticsFilterChanged({required this.filter});
}

class AnalyticsMonthSelected extends AnalyticsEvent {
  final String? monthKey;

  AnalyticsMonthSelected({this.monthKey});
}
