/*
 * Audacity: A Digital Audio Editor
 */
#include "startupsound.h"

#include <QByteArray>

#import <AppKit/AppKit.h>

const QByteArray& au_appshell_startupSoundWav();

void au::appshell::playStartupSound()
{
    const QByteArray& wav = au_appshell_startupSoundWav();
    if (wav.isEmpty()) {
        return;
    }

    // Kept for the whole run so playback is not cut short
    static NSSound* sound = nil;
    if (!sound) {
        NSData* data = [NSData dataWithBytes:wav.constData() length:NSUInteger(wav.size())];
        sound = [[NSSound alloc] initWithData:data];
    }
    [sound play];
}
