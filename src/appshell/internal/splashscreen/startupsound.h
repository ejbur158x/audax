/*
 * Audacity: A Digital Audio Editor
 */
#pragma once

namespace au::appshell {
//! Plays the short AUDAX start-up blip without blocking. Uses the platform's
//! own sound API (or a system player on Linux) rather than the audio engine,
//! which is not running yet while the splash screen is up. Fails silently.
void playStartupSound();
}
