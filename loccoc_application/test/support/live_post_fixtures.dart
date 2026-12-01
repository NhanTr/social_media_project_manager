import 'dart:typed_data';

import 'package:loccoc_application/core/models/post_models.dart';
import 'package:loccoc_application/core/network/posts_api.dart';
import 'package:loccoc_application/features/composer/composer_adapters.dart';

class SyntheticLargePhotoPicker implements ComposerPhotoPicker {
  SyntheticLargePhotoPicker(this.bytes);
  final Uint8List bytes;

  @override
  Future<Uint8List?> recover() async => null;

  @override
  Future<Uint8List?> pick({required bool camera}) async => bytes;
}

/// Drops only the response after a real successful server commit. The replay
/// must retain the exact upload, media and publication UUID from that request.
class LoseFirstPublishResponseApi extends PostsApi {
  LoseFirstPublishResponseApi(super.api);
  PostModel? committed;

  @override
  Future<PostModel> publish({
    required String clientRequestId,
    required int uploadId,
    required UploadedMedia media,
    required String caption,
    required String filterApplied,
  }) async {
    final result = await super.publish(
      clientRequestId: clientRequestId,
      uploadId: uploadId,
      media: media,
      caption: caption,
      filterApplied: filterApplied,
    );
    if (committed == null) {
      committed = result;
      throw const PostApiException(
        statusCode: 503,
        message: 'Test: response lost after server commit',
      );
    }
    return result;
  }
}
