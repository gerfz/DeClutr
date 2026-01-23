import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

class PermissionService {
  static Future<bool> requestPhotoPermission() async {
    // Use photo_manager's permission request which handles platform differences
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth || ps.hasAccess;
  }

  static Future<PermissionStatus> checkPhotoPermission() async {
    // Check storage permission for Android
    if (await Permission.photos.isGranted) {
      return PermissionStatus.granted;
    } else if (await Permission.storage.isGranted) {
      return PermissionStatus.granted;
    }
    return PermissionStatus.denied;
  }

  static Future<bool> openSettings() async {
    return await openAppSettings();
  }

  static Future<bool> isPermissionPermanentlyDenied() async {
    final status = await Permission.photos.status;
    return status.isPermanentlyDenied;
  }
}
