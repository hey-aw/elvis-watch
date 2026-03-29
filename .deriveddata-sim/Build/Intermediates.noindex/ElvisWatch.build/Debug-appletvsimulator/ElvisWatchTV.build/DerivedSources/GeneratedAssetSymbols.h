#import <Foundation/Foundation.h>

#if __has_attribute(swift_private)
#define AC_SWIFT_PRIVATE __attribute__((swift_private))
#else
#define AC_SWIFT_PRIVATE
#endif

/// The "App Icon - Large/Front/Content" asset catalog image resource.
static NSString * const ACImageNameAppIconLargeFrontContent AC_SWIFT_PRIVATE = @"App Icon - Large/Front/Content";

/// The "App Icon - Large/Back/Content" asset catalog image resource.
static NSString * const ACImageNameAppIconLargeBackContent AC_SWIFT_PRIVATE = @"App Icon - Large/Back/Content";

/// The "App Icon - Small/Back/Content" asset catalog image resource.
static NSString * const ACImageNameAppIconSmallBackContent AC_SWIFT_PRIVATE = @"App Icon - Small/Back/Content";

/// The "App Icon - Small/Front/Content" asset catalog image resource.
static NSString * const ACImageNameAppIconSmallFrontContent AC_SWIFT_PRIVATE = @"App Icon - Small/Front/Content";

/// The "Top Shelf Image" asset catalog image resource.
static NSString * const ACImageNameTopShelfImage AC_SWIFT_PRIVATE = @"Top Shelf Image";

/// The "Top Shelf Image Wide" asset catalog image resource.
static NSString * const ACImageNameTopShelfImageWide AC_SWIFT_PRIVATE = @"Top Shelf Image Wide";

#undef AC_SWIFT_PRIVATE
