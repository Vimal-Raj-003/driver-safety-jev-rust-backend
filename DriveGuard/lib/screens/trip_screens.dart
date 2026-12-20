import 'package:material_ui/material_ui.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// 12 - Trip History Tab / Screen (with Filter Chips + Loading/Empty Demo States)
class TripHistoryTabScreen extends StatelessWidget {
  final DriveSafeState appState;
  final ValueChanged<TripRecord> onSelectTrip;
  final VoidCallback onStartNewDrive;

  const TripHistoryTabScreen({
    super.key,
    required this.appState,
    required this.onSelectTrip,
    required this.onStartNewDrive,
  });

  @override
  Widget build(BuildContext context) {
    final trips = appState.filteredTrips;
    final viewState = appState.historyViewState;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Trip History',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navyDark,
                ),
              ),
              // UI State Demo Switcher (Loaded / Loading / Empty per PDF Section 6)
              PopupMenuButton<HistoryViewState>(
                tooltip: 'Preview UI States',
                onSelected: appState.setHistoryViewState,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: HistoryViewState.loaded,
                    child: Text('Normal Loaded State'),
                  ),
                  PopupMenuItem(
                    value: HistoryViewState.loading,
                    child: Text('Simulate Loading State'),
                  ),
                  PopupMenuItem(
                    value: HistoryViewState.empty,
                    child: Text('Simulate Empty State'),
                  ),
                ],
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppColors.softCardShadow,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.layers_outlined, size: 15, color: AppColors.primaryBlue),
                      SizedBox(width: 5),
                      Text(
                        'UI State',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Safe (90+)', 'With Alerts'].map((f) {
                final selected = appState.tripFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: selected,
                    onSelected: (_) => appState.setTripFilter(f),
                    selectedColor: AppColors.primaryBlue,
                    labelStyle: TextStyle(
                      color: selected ? Colors.white : AppColors.navyMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),

          Expanded(
            child: Builder(
              builder: (context) {
                if (viewState == HistoryViewState.loading) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 14),
                        Text(
                          'Loading driving sessions...',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (viewState == HistoryViewState.empty || trips.isEmpty) {
                  return Center(
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.route_outlined,
                              size: 30,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Driving Sessions Found',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navyDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Start a monitored drive or switch back to Normal Loaded State to inspect recorded trips.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          if (viewState == HistoryViewState.empty)
                            PrimaryGradientButton(
                              label: 'Restore Sample Trips',
                              onPressed: () =>
                                  appState.setHistoryViewState(HistoryViewState.loaded),
                            )
                          else
                            PrimaryGradientButton(
                              label: 'Start Driving Now',
                              onPressed: onStartNewDrive,
                            ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: trips.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final trip = trips[idx];
                    return GlassCard(
                      onTap: () => onSelectTrip(trip),
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: trip.scoreColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${trip.safetyScore}',
                                  style: TextStyle(
                                    color: trip.scoreColor,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      trip.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppColors.navyDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      trip.dateLabel,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(
                                Icons.trip_origin_rounded,
                                size: 13,
                                color: AppColors.primaryBlue,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  '${trip.fromLocation} → ${trip.toLocation}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.navyMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _MiniTripTag(
                                icon: Icons.straighten_rounded,
                                text: '${trip.distanceKm} km',
                              ),
                              _MiniTripTag(
                                icon: Icons.schedule_rounded,
                                text: '${trip.durationMinutes} min',
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: trip.totalAlerts == 0
                                      ? AppColors.safeGreenSoft
                                      : AppColors.warningAmberSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  trip.totalAlerts == 0
                                      ? '0 Safety Alerts'
                                      : '${trip.totalAlerts} Alert${trip.totalAlerts > 1 ? 's' : ''}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: trip.totalAlerts == 0
                                        ? const Color(0xFF065F46)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTripTag extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MiniTripTag({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.navyMuted,
          ),
        ),
      ],
    );
  }
}

/// 13 - Trip Details / Trip Summary Screen (Exact match to Image 1 Screen #8!)
class TripDetailsScreen extends StatelessWidget {
  final TripRecord trip;
  final VoidCallback onBack;

  const TripDetailsScreen({
    super.key,
    required this.trip,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: AppColors.pageBackgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Header: <- Trip Summary
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const Expanded(
                      child: Text(
                        'Trip Summary',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Car Hero Banner with Green Checkmark Badge matching Image 1 Screen #8
                      Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: AppColors.softCardShadow,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const CarHeroBanner(
                              height: 150,
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                            ),
                          ),
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.safeGreen,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2.5),
                                boxShadow: AppColors.softCardShadow,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 3-Column Metrics Card: 24.6 km Distance | 32 min Duration | 94% Safe Drive
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _SummaryMetricCol(
                              value: '${trip.distanceKm} km',
                              label: 'Distance',
                            ),
                            Container(width: 1, height: 34, color: AppColors.borderBlueGrey),
                            _SummaryMetricCol(
                              value: '${trip.durationMinutes} min',
                              label: 'Duration',
                            ),
                            Container(width: 1, height: 34, color: AppColors.borderBlueGrey),
                            _SummaryMetricCol(
                              value: '${trip.safetyScore}%',
                              label: 'Safe Drive',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Circular Driving Score 94/100 Card + "Excellent Drive!" pill (Image 1 Screen #8)
                      GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: Column(
                            children: [
                              const Text(
                                'Driving Score',
                                style: TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              DrivingScoreGauge(score: trip.safetyScore),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.safeGreenSoft,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '👍 ${trip.ratingLabel} 👍',
                                  style: const TextStyle(
                                    color: Color(0xFF065F46),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Safety Alerts & Activity Timeline (PDF Section 2.8 & Screen 13)
                      Text(
                        'Safety Activity & Alerts (${trip.events.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navyDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...trip.events.map(
                        (ev) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 17,
                                  backgroundColor: _eventColor(ev.type).withValues(alpha: 0.14),
                                  child: Icon(
                                    _eventIcon(ev.type),
                                    size: 18,
                                    color: _eventColor(ev.type),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              ev.title,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            ev.timeLabel,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        ev.description,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _eventColor(MonitoringStatus type) {
    switch (type) {
      case MonitoringStatus.normal:
        return AppColors.safeGreen;
      case MonitoringStatus.drowsy:
        return AppColors.warningAmber;
      case MonitoringStatus.distracted:
        return AppColors.distractionOrange;
      case MonitoringStatus.accident:
        return AppColors.dangerRed;
    }
  }

  IconData _eventIcon(MonitoringStatus type) {
    switch (type) {
      case MonitoringStatus.normal:
        return Icons.check_circle_rounded;
      case MonitoringStatus.drowsy:
        return Icons.bedtime_rounded;
      case MonitoringStatus.distracted:
        return Icons.remove_red_eye_outlined;
      case MonitoringStatus.accident:
        return Icons.warning_rounded;
    }
  }
}

class _SummaryMetricCol extends StatelessWidget {
  final String value;
  final String label;

  const _SummaryMetricCol({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.navyDark,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
