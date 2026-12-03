/*
 * Audacity: A Digital Audio Editor
 */
#include "startupsound.h"

#include <QByteArray>
#include <QFile>

#if defined(Q_OS_WIN)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <mmsystem.h>
#elif !defined(Q_OS_MACOS)
#include <QDir>
#include <QProcess>
#include <QProcessEnvironment>
#include <QStandardPaths>
#endif

namespace {
const QByteArray& startupSoundWav()
{
    static const QByteArray data = [] {
        QFile file(QStringLiteral(":/resources/audax-blip.wav"));
        return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
    }();
    return data;
}
}

#if defined(Q_OS_WIN)

void au::appshell::playStartupSound()
{
    const QByteArray& wav = startupSoundWav();
    if (wav.isEmpty()) {
        return;
    }

    // The data stays alive for the whole run, as SND_ASYNC requires
    PlaySoundW(reinterpret_cast<LPCWSTR>(wav.constData()), nullptr, SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
}

#elif !defined(Q_OS_MACOS) // macOS is in startupsound.mm

void au::appshell::playStartupSound()
{
    const QByteArray& wav = startupSoundWav();
    if (wav.isEmpty()) {
        return;
    }

    QString dir = QStandardPaths::writableLocation(QStandardPaths::RuntimeLocation);
    if (dir.isEmpty()) {
        dir = QDir::tempPath();
    }

    const QString path = dir + QStringLiteral("/audax-startup.wav");
    QFile file(path);
    if (file.size() != wav.size()) {
        if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate) || file.write(wav) != wav.size()) {
            return;
        }
        file.close();
    }

    // AppRun points LD_LIBRARY_PATH at the AppImage's bundled libraries, which
    // can break system tools, so give the player the original environment
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    const QString originalLibPath = env.value(QStringLiteral("APPIMAGE_ORIGINAL_LD_LIBRARY_PATH"));
    if (originalLibPath.isEmpty()) {
        env.remove(QStringLiteral("LD_LIBRARY_PATH"));
    } else {
        env.insert(QStringLiteral("LD_LIBRARY_PATH"), originalLibPath);
    }

    // PipeWire, then PulseAudio, then plain ALSA
    const struct {
        const char* program;
        QStringList args;
    } players[] = {
        { "pw-play", { path } },
        { "paplay", { path } },
        { "aplay", { QStringLiteral("-q"), path } },
    };

    for (const auto& player : players) {
        const QString exe = QStandardPaths::findExecutable(QString::fromLatin1(player.program));
        if (exe.isEmpty()) {
            continue;
        }

        QProcess process;
        process.setProgram(exe);
        process.setArguments(player.args);
        process.setProcessEnvironment(env);
        process.setStandardOutputFile(QProcess::nullDevice());
        process.setStandardErrorFile(QProcess::nullDevice());
        if (process.startDetached()) {
            return;
        }
    }
}

#endif

#if defined(Q_OS_MACOS)
// Shared with startupsound.mm
const QByteArray& au_appshell_startupSoundWav()
{
    return startupSoundWav();
}
#endif
