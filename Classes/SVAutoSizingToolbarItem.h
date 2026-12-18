//
//  SVAutoSizingToolbarItem.h
//  Ascension
//
//  Copyright (C) 2010-2015 Stefan Vogt.
//  All rights reserved.
//
//  This source code is licensed under the BSD 3-Clause License.
//  See the file LICENSE for details.
//

#import <Cocoa/Cocoa.h>

// NSToolbarItem subclass that ignores the deprecated minSize/maxSize setters.
// AppKit's own -[NSToolbarItem initWithCoder:] invokes these setters while
// decoding toolbar items from nib archives, which logs runtime-issue faults on
// current macOS versions. Only the setters are overridden: the getters are
// left to AppKit so it still measures the item content (image and label)
// itself instead of computing a zero-sized content area. Overriding the
// getters as well clips the toolbar item's image.
@interface SVAutoSizingToolbarItem : NSToolbarItem

@end
