import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class DocumentRepository {
  Future<List<PartnerDocument>> getDocuments({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
  });
  Future<PartnerDocument> uploadDocument({
    required DocumentType type,
    required String title,
    required String documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
  });
}

class ApiDocumentRepository implements DocumentRepository {
  final DriverApiRepository _api;

  ApiDocumentRepository(this._api);

  bool _looksLikeImageSource(String value) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isEmpty || trimmed == 'null') return false;
    return trimmed.startsWith('http://') ||
        trimmed.startsWith('https://') ||
        trimmed.startsWith('data:image/') ||
        trimmed.startsWith('/media/') ||
        trimmed.startsWith('media/');
  }

  DocumentStatus _mapStatus(String? status) {
    return switch (status?.toLowerCase()) {
      'approved' || 'verified' || 'active' => DocumentStatus.verified,
      'rejected' => DocumentStatus.rejected,
      'expired' => DocumentStatus.expired,
      _ => DocumentStatus.pending,
    };
  }

  @override
  Future<List<PartnerDocument>> getDocuments({
    dynamic driverId,
    bool isRider = false,
    bool isBlackbuck = false,
    bool isFleetOwner = false,
  }) async {
    final List<PartnerDocument> docs = [];
    String partnerId = driverId?.toString() ?? '';

    try {
      final response = isFleetOwner
          ? await _api.getFleetDocuments(driverId: driverId)
          : (isBlackbuck
              ? await _api.getBlackbuckDocuments(blackbuckId: driverId)
              : (isRider
                  ? await _api.getRiderDocuments(driverId: driverId)
                  : await _api.getDriverDocuments(driverId: driverId)));
      partnerId = response.driverId?.toString() ?? partnerId;
      final docStatus = _mapStatus(response.verificationStatus);

      if (response.drivingLicence.isNotEmpty ||
          response.drivingLicenceDocument.isNotEmpty) {
        final dlIsImage = _looksLikeImageSource(response.drivingLicence);
        final resolvedDlImage = response.drivingLicenceDocument.isNotEmpty
            ? response.drivingLicenceDocument
            : (dlIsImage ? response.drivingLicence : null);
        final resolvedDlNumber = dlIsImage ? '' : response.drivingLicence;
        docs.add(PartnerDocument(
          id: 'dl-$partnerId',
          partnerId: partnerId,
          type: DocumentType.drivingLicense,
          title: 'Driving License',
          documentNumber: resolvedDlNumber,
          status: docStatus,
          frontImageUrl: resolvedDlImage,
          updatedAt: DateTime.now(),
        ));
      }

      if (response.panCard.isNotEmpty || response.panNumber.isNotEmpty) {
        docs.add(PartnerDocument(
          id: 'pan-$partnerId',
          partnerId: partnerId,
          type: DocumentType.panCard,
          title: 'PAN Card',
          documentNumber: response.panNumber,
          status: docStatus,
          frontImageUrl:
              response.panCard.isNotEmpty ? response.panCard : null,
          updatedAt: DateTime.now(),
        ));
      }

      if (response.aadhaarCard.isNotEmpty ||
          response.aadhaarBack.isNotEmpty ||
          response.aadhaarNumber.isNotEmpty) {
        docs.add(PartnerDocument(
          id: 'aadhaar-$partnerId',
          partnerId: partnerId,
          type: DocumentType.aadhaarCard,
          title: 'Aadhaar Card',
          documentNumber: response.aadhaarNumber,
          status: docStatus,
          frontImageUrl:
              response.aadhaarCard.isNotEmpty ? response.aadhaarCard : null,
          backImageUrl:
              response.aadhaarBack.isNotEmpty ? response.aadhaarBack : null,
          updatedAt: DateTime.now(),
        ));
      }

      if (response.idProof.isNotEmpty &&
          response.panCard.isEmpty &&
          response.aadhaarCard.isEmpty) {
        final idIsImage = _looksLikeImageSource(response.idProof);
        docs.add(PartnerDocument(
          id: 'id-$partnerId',
          partnerId: partnerId,
          type: DocumentType.aadhaarCard,
          title: 'Identity Proof',
          documentNumber: idIsImage ? '' : response.idProof,
          status: docStatus,
          frontImageUrl: idIsImage ? response.idProof : null,
          updatedAt: DateTime.now(),
        ));
      }

      for (final v in response.vehiclesDocuments) {
        final vId = (v['id'] ?? v['vehicle_id'] ?? '').toString();
        final vNumber = (v['vehicle_number'] ?? '').toString().trim();
        final rcNumber = (v['rc_book_number'] ?? '').toString().trim();
        final vStatus =
            _mapStatus(v['status']?.toString() ?? response.verificationStatus);

        void addVehicleDoc(
          String? docUrl,
          String prefix,
          DocumentType docType,
          String label, {
          String? fallbackDocNumber,
        }) {
          final clean = docUrl?.trim() ?? '';
          if (clean.isEmpty || clean.toLowerCase() == 'null') return;
          final resolvedDocNum = vNumber.isNotEmpty
              ? vNumber
              : (fallbackDocNumber?.trim() ?? '');
          docs.add(PartnerDocument(
            id: '$prefix-$vId',
            partnerId: partnerId,
            type: docType,
            title: vNumber.isNotEmpty ? '$label ($vNumber)' : label,
            documentNumber: resolvedDocNum,
            status: vStatus,
            frontImageUrl: clean,
            updatedAt: DateTime.now(),
          ));
        }

        addVehicleDoc(
          (v['rc_document'] ??
                  v['rc_book_document'] ??
                  v['rc_document_url'] ??
                  v['rc_image'])
              ?.toString(),
          'rc',
          DocumentType.rcBook,
          'Vehicle RC Book',
          fallbackDocNumber: rcNumber,
        );
        addVehicleDoc(
          v['insurance_document']?.toString(),
          'ins',
          DocumentType.insurancePolicy,
          'Vehicle Insurance',
        );
        addVehicleDoc(
          v['pollution_certificate']?.toString(),
          'puc',
          DocumentType.pollutionCertificate,
          'Pollution Certificate',
        );
      }

      final hasRcDoc = docs.any((d) => d.type == DocumentType.rcBook);
      if (!hasRcDoc && response.rcDocument.isNotEmpty) {
        docs.add(PartnerDocument(
          id: 'rc-$partnerId',
          partnerId: partnerId,
          type: DocumentType.rcBook,
          title: 'Vehicle RC Book',
          documentNumber: response.rcBookNumber,
          status: docStatus,
          frontImageUrl: response.rcDocument,
          updatedAt: DateTime.now(),
        ));
      }
    } catch (_) {}

    return docs;
  }

  @override
  Future<PartnerDocument> uploadDocument({
    required DocumentType type,
    required String title,
    required String documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
  }) async {
    final profile = await _api.getDriverProfile();
    final id = profile.id;
    final payload = <String, dynamic>{};

    if (type == DocumentType.drivingLicense) {
      payload['driving_licence'] = documentNumber;
    } else if (type == DocumentType.aadhaarCard || type == DocumentType.panCard) {
      payload['id_proof'] = documentNumber;
    }

    if (id != null && payload.isNotEmpty) {
      await _api.updateDriverProfile(id, payload);
    }

    return PartnerDocument(
      id: '${type.name}-${id ?? ''}',
      partnerId: id?.toString() ?? '',
      type: type,
      title: title,
      documentNumber: documentNumber,
      status: DocumentStatus.pending,
      issueDate: issueDate,
      expiryDate: expiryDate,
      updatedAt: DateTime.now(),
    );
  }
}
