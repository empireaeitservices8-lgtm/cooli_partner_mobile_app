import '../models/models.dart';
import 'api/driver_api_repository.dart';

abstract class DocumentRepository {
  Future<List<PartnerDocument>> getDocuments();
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

  DocumentStatus _mapStatus(String? status) {
    return switch (status?.toLowerCase()) {
      'approved' || 'verified' || 'active' => DocumentStatus.verified,
      'rejected' => DocumentStatus.rejected,
      'expired' => DocumentStatus.expired,
      _ => DocumentStatus.pending,
    };
  }

  @override
  Future<List<PartnerDocument>> getDocuments() async {
    final List<PartnerDocument> docs = [];
    String partnerId = '';
    DocumentStatus profileStatus = DocumentStatus.pending;

    try {
      final profile = await _api.getDriverProfile();
      partnerId = profile.id?.toString() ?? '';
      profileStatus = _mapStatus(profile.verificationStatus);

      if (profile.drivingLicence != null && profile.drivingLicence!.isNotEmpty) {
        docs.add(PartnerDocument(
          id: 'dl-$partnerId',
          partnerId: partnerId,
          type: DocumentType.drivingLicense,
          title: 'Driving License',
          documentNumber: profile.drivingLicence!,
          status: profileStatus,
          updatedAt: DateTime.now(),
        ));
      }

      if (profile.idProof != null && profile.idProof!.isNotEmpty) {
        docs.add(PartnerDocument(
          id: 'id-$partnerId',
          partnerId: partnerId,
          type: DocumentType.aadhaarCard,
          title: 'Identity Proof',
          documentNumber: profile.idProof!,
          status: profileStatus,
          updatedAt: DateTime.now(),
        ));
      }
    } catch (_) {}

    try {
      final vehicles = await _api.getVehicles();
      for (final v in vehicles) {
        final vId = v.id?.toString() ?? '';
        final vStatus = _mapStatus(v.status);
        if (v.rcDocument != null && v.rcDocument!.isNotEmpty) {
          docs.add(PartnerDocument(
            id: 'rc-$vId',
            partnerId: partnerId,
            type: DocumentType.rcBook,
            title: 'Vehicle RC Book (${v.vehicleNumber})',
            documentNumber: v.vehicleNumber,
            status: vStatus,
            frontImageUrl: v.rcDocument,
            updatedAt: DateTime.now(),
          ));
        }
        if (v.insuranceDocument != null && v.insuranceDocument!.isNotEmpty) {
          docs.add(PartnerDocument(
            id: 'ins-$vId',
            partnerId: partnerId,
            type: DocumentType.insurancePolicy,
            title: 'Vehicle Insurance (${v.vehicleNumber})',
            documentNumber: v.vehicleNumber,
            status: vStatus,
            frontImageUrl: v.insuranceDocument,
            updatedAt: DateTime.now(),
          ));
        }
        if (v.pollutionCertificate != null && v.pollutionCertificate!.isNotEmpty) {
          docs.add(PartnerDocument(
            id: 'puc-$vId',
            partnerId: partnerId,
            type: DocumentType.pollutionCertificate,
            title: 'Pollution Certificate (${v.vehicleNumber})',
            documentNumber: v.vehicleNumber,
            status: vStatus,
            frontImageUrl: v.pollutionCertificate,
            updatedAt: DateTime.now(),
          ));
        }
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
