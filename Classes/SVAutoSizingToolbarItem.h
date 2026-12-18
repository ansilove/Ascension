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

// NSToolbarItem subclass that overrides the deprecated -minSize/-maxSize
// properties. AppKit's own -[NSToolbarItem initWithCoder:] invokes the
// deprecated setters while decoding toolbar items from nib archives, which
// logs runtime-issue faults on current macOS versions. Overriding the
// properties here keeps the archived values out of the item and lets the
// system measure the item view automatically via constraints, as recommended
// by the deprecation message.
@interface SVAutoSizingToolbarItem : NSToolbarItem

@end
