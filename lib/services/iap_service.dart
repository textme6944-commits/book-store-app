import 'package:flutter/services.dart';

class IapPurchaseResult {
  final String status;
  final String message;
  final String? purchaseData;
  final String? signature;
  final String? store;

  IapPurchaseResult({
    required this.status,
    this.message = '',
    this.purchaseData,
    this.signature,
    this.store,
  });

  bool get isSuccess => status == 'success';
  bool get isCanceled => status == 'canceled';
}

class IapService {
  static const _channel = MethodChannel('book_store/iap');

  Future<String> detectStore() async {
    try {
      final result = await _channel.invokeMethod<String>('detectStore');
      return result ?? 'none';
    } catch (_) {
      return 'none';
    }
  }

  Future<IapPurchaseResult> purchase({
    required String store,
    required String productId,
    String payload = '',
  }) async {
    try {
      final result = await _channel.invokeMethod<Map>('purchase', {
        'store': store,
        'productId': productId,
        'payload': payload,
      });
      if (result == null) {
        return IapPurchaseResult(status: 'failed', message: 'پاسخ نامعتبر از فروشگاه');
      }
      return IapPurchaseResult(
        status: (result['status'] ?? 'failed').toString(),
        message: (result['message'] ?? '').toString(),
        purchaseData: result['purchaseData']?.toString(),
        signature: result['signature']?.toString(),
        store: result['store']?.toString(),
      );
    } on PlatformException catch (e) {
      return IapPurchaseResult(status: 'failed', message: e.message ?? 'خطای پلتفرم');
    } catch (e) {
      return IapPurchaseResult(status: 'failed', message: e.toString());
    }
  }

  Future<List<String>> restorePurchases(String store) async {
    try {
      final result = await _channel.invokeMethod<List>('getPurchases', {
        'store': store,
      });
      if (result == null) return [];
      return result.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  Future<String> savePdfToDownloads({
    required String filePath,
    required String fileName,
  }) async {
    try {
      final result = await _channel.invokeMethod<String>('savePdfToDownloads', {
        'filePath': filePath,
        'fileName': fileName,
      });
      return result ?? 'ذخیره شد';
    } catch (_) {
      return '';
    }
  }
}
