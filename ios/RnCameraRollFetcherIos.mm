#import "RnCameraRollFetcherIos.h"
#import <React/RCTUtils.h>
#import <Photos/Photos.h>

@implementation RnCameraRollFetcherIos
RCT_EXPORT_MODULE()

NSString *PHAssetErrorCode(NSError *error) {
  if (!error) {
    return @"ERR_UNKNOWN";
  }
  
  if ([error.domain isEqualToString:PHPhotosErrorDomain]) {
    switch (error.code) {
      case 3072: // PHPhotosErrorNotFound
        return @"ERR_RESOURCE_NOT_FOUND";
      case 3300: // PHPhotosErrorCannotWriteToFile
        return @"ERR_DESTINATION_INVALID";
      case 3075: // PHPhotosErrorFileSystemFailure
        return @"ERR_FILE_SYSTEM";
      case 3164: // PHPhotosErrorNetworkAccessRequired
        return @"ERR_NETWORK_REQUIRED";
      case 3073: // PHPhotosErrorUserCancelled
        return @"ERR_OPERATION_CANCELLED";
      default:
        return [NSString stringWithFormat:@"ERR_PHOTOS_%ld", (long)error.code];
    }
  }
  
  // For other domains, fallback to numeric code
  return [NSString stringWithFormat:@"ERR_%ld", (long)error.code];
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params
{
    return std::make_shared<facebook::react::NativeRnCameraRollFetcherIosSpecJSI>(params);
}

- (void)getFileUri:(nonnull NSString *)phUri resolve:(nonnull RCTPromiseResolveBlock)resolve reject:(nonnull RCTPromiseRejectBlock)reject {
  if ([phUri hasPrefix:@"ph://"]) {
      phUri = [phUri substringFromIndex:5]; // remove "ph://"
  }
  PHFetchResult<PHAsset *> *results = [PHAsset fetchAssetsWithLocalIdentifiers:@[phUri] options:nil];
  PHAsset *asset = [results firstObject];
  
  if (!asset) {
      reject(@"ERR_RESOURCE_NOT_FOUND", @"The provided local identifier does not exist.", nil);
      return;
  }
  
  NSArray<PHAssetResource *> *resources = [PHAssetResource assetResourcesForAsset:asset];
  PHAssetResource *resource = nil;
  if (asset.mediaType == PHAssetMediaTypeVideo) {
      for (PHAssetResource *res in resources) {
          if (res.type == PHAssetResourceTypeVideo) {
              resource = res;
              break;
          }
      }
  }
  if (!resource) {
      resource = [resources firstObject];
  }
  
  
  NSString *fileName = resource.originalFilename ?: @"tempAsset";
  NSString *tmpDir = NSTemporaryDirectory();
  NSString *tmpPath = [tmpDir stringByAppendingPathComponent:fileName];
  NSURL *tmpURL = [NSURL fileURLWithPath:tmpPath];
  
  [[NSFileManager defaultManager] removeItemAtURL:tmpURL error:nil];
  
  [[PHAssetResourceManager defaultManager] writeDataForAssetResource:resource
                                                              toFile:tmpURL
                                                             options:nil
                                                   completionHandler:^(NSError * _Nullable error) {
      if (error) {
          NSString *code = PHAssetErrorCode(error);
          reject(code, error.localizedDescription ?: @"Unknown error", error);
      } else {
          resolve(tmpURL.absoluteString);
      }
  }];
}


@end
