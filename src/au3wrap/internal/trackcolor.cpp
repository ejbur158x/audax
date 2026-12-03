#include "trackcolor.h"

#include "trackedit/trackedittypes.h"

#include <iterator>

using namespace au::au3;
using namespace au::trackedit;

static const AttachedTrackObjects::RegisteredFactory keyTrackColor{
    [](Track& track) -> std::shared_ptr<TrackColor> { return std::make_shared<TrackColor>(track); }
};

static constexpr auto ColorIndexAttr = "colorindex";

// AUDAX's default track colours: purple, green, orange, green, then purple
// again, so every run of five tracks is orange inside green inside purple.
// Indices into ProjectSceneConfiguration::clipColorInfos().
static constexpr ClipColorIndex VIOLET = 2;
static constexpr ClipColorIndex ORANGE = 5;
static constexpr ClipColorIndex GREEN = 7;
static constexpr ClipColorIndex trackColorPattern[] = { VIOLET, GREEN, ORANGE, GREEN };
static constexpr size_t trackColorPatternLength = std::size(trackColorPattern);

// Position in the pattern of the next track to be coloured
static size_t nextPatternPosition = 0;

TrackColor& TrackColor::Get(Track* track)
{
    return track->AttachedTrackObjects::Get<TrackColor>(keyTrackColor);
}

TrackColor& TrackColor::Get(const Track* track)
{
    return Get(const_cast<Track*>(track));
}

void TrackColor::Init(size_t index)
{
    nextPatternPosition = index % trackColorPatternLength;
}

void TrackColor::CopyTo(Track& track) const
{
    auto& color = Get(&track);
    // Copies (undo states, duplicates) keep their colour without moving the pattern on
    color.SetColorIndex(mColorIndex);
}

TrackColor::TrackColor(Track& track)
    : mTrack{track.shared_from_this()}
{
    auto ntrack = mTrack.lock();
    if (!ntrack) {
        return;
    }

    if (ntrack->GetId() == -1) {
        //Only assign color to newly created tracks
        assignColor();
    }
}

void TrackColor::Reparent(const std::shared_ptr<Track>& parent)
{
    mTrack = parent;
}

void TrackColor::WriteXMLAttributes(XMLWriter& writer) const
{
    writer.WriteAttr(ColorIndexAttr, mColorIndex);
}

bool TrackColor::HandleXMLAttribute(const std::string_view& attr, const XMLAttributeValueView& valueView)
{
    if (attr == ColorIndexAttr) {
        long nValue;
        if (valueView.TryGet(nValue)) {
            mColorIndex = static_cast<ClipColorIndex>(nValue);
        }
        return true;
    }

    return false;
}

ClipColorIndex TrackColor::GetColorIndex() const
{
    return mColorIndex;
}

void TrackColor::SetColorIndex(ClipColorIndex colorIndex)
{
    mColorIndex = colorIndex;
}

void TrackColor::assignColor()
{
    mColorIndex = trackColorPattern[nextPatternPosition];
    nextPatternPosition = (nextPatternPosition + 1) % trackColorPatternLength;
}
