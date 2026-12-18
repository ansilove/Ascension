//
//  SVAutoSizingToolbarItem.m
//  Ascension
//
//  Copyright (C) 2010-2015 Stefan Vogt.
//  All rights reserved.
//
//  This source code is licensed under the BSD 3-Clause License.
//  See the file LICENSE for details.
//

#import "SVAutoSizingToolbarItem.h"

@implementation SVAutoSizingToolbarItem

- (NSSize)minSize
{
    // Zero means "not set": let AppKit measure the item view automatically.
    return NSZeroSize;
}

- (void)setMinSize:(NSSize)minSize
{
    // Ignored on purpose; see the header for the rationale.
    (void)minSize;
}

- (NSSize)maxSize
{
    // Zero means "not set": let AppKit measure the item view automatically.
    return NSZeroSize;
}

- (void)setMaxSize:(NSSize)maxSize
{
    // Ignored on purpose; see the header for the rationale.
    (void)maxSize;
}

@end
