import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/cooli_cards_specialized.dart';
import '../../../core/widgets/dialogs_and_sheets.dart';
import '../../../core/widgets/info_rows.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../models/models.dart';
import '../../../providers/providers.dart';

class DocumentsDashboardScreen extends ConsumerWidget {
  const DocumentsDashboardScreen({super.key});

  bool _isAllowedUploadedDocument(
    PartnerDocument doc, {
    required bool isFleetOwner,
  }) {
    final isAllowedType = isFleetOwner
        ? (doc.type == DocumentType.panCard ||
            doc.type == DocumentType.aadhaarCard ||
            doc.type == DocumentType.drivingLicense ||
            doc.type == DocumentType.rcBook)
        : (doc.type == DocumentType.drivingLicense ||
            doc.type == DocumentType.rcBook);
    if (!isAllowedType) return false;
    final hasNumber = doc.documentNumber.trim().isNotEmpty;
    final hasImage = doc.frontImageUrl != null &&
        doc.frontImageUrl!.trim().isNotEmpty &&
        doc.frontImageUrl!.trim().toLowerCase() != 'null';
    final hasBackImage = doc.backImageUrl != null &&
        doc.backImageUrl!.trim().isNotEmpty &&
        doc.backImageUrl!.trim().toLowerCase() != 'null';
    return hasNumber || hasImage || hasBackImage;
  }

  StatusBadge _buildStatusBadge(DocumentStatus status) {
    switch (status) {
      case DocumentStatus.verified:
        return StatusBadge.verified();
      case DocumentStatus.pending:
        return StatusBadge.pending();
      case DocumentStatus.expired:
        return StatusBadge.expired();
      case DocumentStatus.rejected:
        return StatusBadge.rejected();
    }
  }

  void _showDocumentDetails(BuildContext context, PartnerDocument doc) {
    final resolvedImageUrl = ApiEndpoints.resolveMediaUrl(doc.frontImageUrl);
    CooliBottomSheet.show(
      context,
      title: doc.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                doc.typeName,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _buildStatusBadge(doc.status),
            ],
          ),
          if (doc.documentNumber.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            InfoRow(
              label: 'Document Number',
              value: doc.documentNumber.trim(),
              icon: Icons.badge_outlined,
              isBold: true,
            ),
          ],
          if (resolvedImageUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 260),
                color: AppColors.surfaceMuted,
                child: _buildDocumentImage(resolvedImageUrl),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDocumentImage(String source) {
    if (source.startsWith('data:image/') && source.contains('base64,')) {
      try {
        final base64Part = source.split('base64,').last;
        final bytes = base64Decode(base64Part);
        return Image.memory(
          bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
        );
      } catch (_) {
        return _brokenImagePlaceholder();
      }
    }
    return Image.network(
      source,
      fit: BoxFit.contain,
      loadingBuilder: (ctx, child, progress) {
        if (progress == null) return child;
        return const SizedBox(
          height: 180,
          child: Center(child: CircularProgressIndicator()),
        );
      },
      errorBuilder: (ctx, _, __) => _brokenImagePlaceholder(),
    );
  }

  Widget _brokenImagePlaceholder() {
    return const SizedBox(
      height: 140,
      child: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.textTertiary,
          size: 36,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFleetOwner =
        ref.watch(partnerNotifierProvider).partner.role == PartnerRole.fleetOwner;
    final docState = ref.watch(documentNotifierProvider);
    final docs = docState.documents
        .where((doc) =>
            _isAllowedUploadedDocument(doc, isFleetOwner: isFleetOwner))
        .toList();

    return AppScaffold(
      header: BackHeader(
        title: 'Documents',
        onBack: () => context.pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: docState.isLoading
            ? const LoadingState(message: 'Loading documents...')
            : docs.isEmpty
                ? EmptyState(
                    icon: Icons.description_outlined,
                    title: 'No Documents Found',
                    message: isFleetOwner
                        ? 'No uploaded PAN Card or Aadhaar Card documents found.'
                        : 'No uploaded Driving License or RC Book documents found.',
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      return CooliDocumentCard(
                        document: doc,
                        onUploadOrView: () =>
                            _showDocumentDetails(context, doc),
                      );
                    },
                  ),
      ),
    );
  }
}
