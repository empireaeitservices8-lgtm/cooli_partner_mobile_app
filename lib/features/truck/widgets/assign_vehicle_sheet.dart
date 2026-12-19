import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/cooli_buttons.dart';
import '../../../models/api/api_models.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

/// Shows the Fleet vehicle assignment sheet populated from `GET /api/vehicles/`.
void showFleetAssignVehicleSheet(
  BuildContext context,
  WidgetRef ref,
  Job job,
) {
  final Future<List<VehicleApiModel>> vehiclesFuture =
      ref.read(driverApiRepositoryProvider).getVehicles();

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      int selectedIndex = 0;

      return StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
            child: FutureBuilder<List<VehicleApiModel>>(
              future: vehiclesFuture,
              builder: (ctx, snapshot) {
                final vehicles = snapshot.data ?? const <VehicleApiModel>[];
                final isLoading =
                    snapshot.connectionState == ConnectionState.waiting;
                final safeIndex = vehicles.isEmpty
                    ? 0
                    : selectedIndex.clamp(0, vehicles.length - 1);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      'Assign Vehicle',
                      style: AppTextStyles.titleMedium.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select a vehicle for ${job.loadCode ?? 'this booking'}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (snapshot.hasError || vehicles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            snapshot.hasError
                                ? 'Could not load vehicles.'
                                : 'No vehicles found.',
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: vehicles.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, index) {
                            final v = vehicles[index];
                            final isSelected = index == safeIndex;
                            final number = v.vehicleNumber.trim().isNotEmpty
                                ? v.vehicleNumber.trim()
                                : 'Vehicle #${v.id ?? index + 1}';
                            final details = [
                              if (v.brand.trim().isNotEmpty) v.brand.trim(),
                              if (v.model.trim().isNotEmpty &&
                                  v.model.trim() != v.brand.trim())
                                v.model.trim(),
                            ].join(' ');

                            return InkWell(
                              onTap: () =>
                                  setModalState(() => selectedIndex = index),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.infoLight
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryBlue
                                        : AppColors.cardBorder,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primaryBlue
                                                .withOpacity(0.12)
                                            : AppColors.surfaceMuted,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        Icons.local_shipping_outlined,
                                        size: 20,
                                        color: isSelected
                                            ? AppColors.primaryBlue
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            number,
                                            style: AppTextStyles.body.copyWith(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          if (details.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              details,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  AppTextStyles.caption.copyWith(
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: isSelected
                                          ? AppColors.primaryBlue
                                          : AppColors.textTertiary,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: CooliSecondaryButton(
                            label: 'CANCEL',
                            height: 44,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ),
                        if (!isLoading && vehicles.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: CooliPrimaryButton(
                              label: 'ASSIGN VEHICLE',
                              height: 44,
                              onPressed: () {
                                final chosen = vehicles[safeIndex];
                                final chosenNumber =
                                    chosen.vehicleNumber.trim().isNotEmpty
                                        ? chosen.vehicleNumber.trim()
                                        : 'Vehicle #${chosen.id ?? safeIndex + 1}';
                                ref
                                    .read(fleetAssignedBookingVehiclesProvider
                                        .notifier)
                                    .update((map) => {
                                          ...map,
                                          job.id: chosenNumber,
                                        });
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '✓ Vehicle $chosenNumber assigned',
                                    ),
                                    backgroundColor: AppColors.success,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}
